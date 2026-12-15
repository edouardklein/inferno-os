/*
 * llm9p -- an OpenAI-compatible chat service as a 9P file tree.
 *
 * The guest (or any 9P client) writes one JSON request to /ask and reads
 * one framed JSON reply.  HTTPS, redirects, chunking and certificates are
 * libcurl's problem; the file protocol is this server's.
 *
 *	/ask		write a request line, read "ok N\n<body>" or "err N\n<why>"
 *	/models		read the backend's GET /models body
 *	/status		read a short description of the configuration
 *	/version	read the server version
 *	/ctl		write "model X", "baseurl URL", "apikey KEY", "timeout N"
 *
 * Request object fields (all optional):
 *	baseurl, apikey, model, messages, tools, temperature, maxtokens
 *
 * Built on libixp (9P server) and libcurl (HTTP/TLS), with cJSON for the
 * request fields.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <netdb.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>

#include <curl/curl.h>
#include <ixp.h>

#include "cJSON.h"

enum {
	Qroot = 0,
	Qask,
	Qmodels,
	Qstatus,
	Qversion,
	Qctl,
	Qmax
};

enum {
	MAXREQ = 16 * 1024 * 1024,
	READWAIT = 300,		/* seconds a read waits for the model */
};

typedef struct Ask Ask;
struct Ask {
	pthread_mutex_t lk;
	pthread_cond_t cv;
	int ref;
	char *req;
	size_t rl, rc;
	char *resp;		/* framed: "ok N\n..." / "err N\n..." */
	size_t rsl;
	int ready, submitted, reading;
};

typedef struct Cfg Cfg;
struct Cfg {
	char *baseurl;
	char *apikey;
	char *model;
	int timeout;
	int mock;
	int verbose;
	int allowany;
	char *allow[32];
	int nallow;
};

static Cfg cfg;
static IxpServer server;
static Ixp9Srv srv;
static pthread_mutex_t cfg_lk = PTHREAD_MUTEX_INITIALIZER;
static unsigned long nreq, nerr;

static void
logmsg(const char *fmt, ...)
{
	va_list ap;

	if(!cfg.verbose)
		return;
	va_start(ap, fmt);
	fprintf(stderr, "llm9p: ");
	vfprintf(stderr, fmt, ap);
	fprintf(stderr, "\n");
	va_end(ap);
}

static char *
xstrdup(const char *s)
{
	char *t = strdup(s ? s : "");

	if(t == NULL) {
		fprintf(stderr, "llm9p: out of memory\n");
		exit(1);
	}
	return t;
}

static char *
setstr(char **p, const char *s)
{
	free(*p);
	*p = xstrdup(s);
	return *p;
}

/* ---------------- request state ---------------- */

static Ask *
ask_new(void)
{
	Ask *a = calloc(1, sizeof *a);

	if(a == NULL)
		return NULL;
	pthread_mutex_init(&a->lk, NULL);
	pthread_cond_init(&a->cv, NULL);
	a->ref = 1;
	return a;
}

static void
ask_incref(Ask *a)
{
	pthread_mutex_lock(&a->lk);
	a->ref++;
	pthread_mutex_unlock(&a->lk);
}

static void
ask_decref(Ask *a)
{
	int dead;

	pthread_mutex_lock(&a->lk);
	dead = --a->ref == 0;
	pthread_mutex_unlock(&a->lk);
	if(!dead)
		return;
	pthread_mutex_destroy(&a->lk);
	pthread_cond_destroy(&a->cv);
	free(a->req);
	free(a->resp);
	free(a);
}

/* ---------------- HTTP ---------------- */

typedef struct Buf Buf;
struct Buf {
	char *p;
	size_t n, cap;
};

static size_t
bufadd(void *data, size_t size, size_t nmemb, void *v)
{
	Buf *b = v;
	size_t n = size * nmemb;
	char *np;

	if(b->n + n + 1 > b->cap) {
		size_t cap = b->cap ? b->cap : 4096;

		while(cap < b->n + n + 1)
			cap *= 2;
		np = realloc(b->p, cap);
		if(np == NULL)
			return 0;
		b->p = np;
		b->cap = cap;
	}
	memcpy(b->p + b->n, data, n);
	b->n += n;
	b->p[b->n] = '\0';
	return n;
}

static char *
joinurl(const char *base, const char *suffix)
{
	size_t n = strlen(base);
	int slash = n > 0 && base[n-1] == '/';

	return ixp_smprint("%s%s%s", base, slash ? "" : "/", suffix);
}

static int
allowed(const char *url)
{
	const char *p, *e;
	char host[256];
	int i, n;

	p = strstr(url, "://");
	if(p == NULL)
		return 0;
	p += 3;
	e = p;
	while(*e && *e != '/' && *e != '?' && *e != '#')
		e++;
	n = e - p;
	if(n > 0 && p[0] == '[') {	/* [::1]:port */
		const char *rb = memchr(p, ']', n);

		if(rb == NULL)
			return 0;
		n = rb - p - 1;
		p++;
	} else {
		const char *colon = memchr(p, ':', n);

		if(colon != NULL)
			n = colon - p;
	}
	if(n <= 0 || n >= (int)sizeof host)
		return 0;
	memcpy(host, p, n);
	host[n] = '\0';
	pthread_mutex_lock(&cfg_lk);
	if(cfg.allowany) {
		pthread_mutex_unlock(&cfg_lk);
		return 1;
	}
	if(strcasecmp(host, "localhost") == 0 || strcmp(host, "127.0.0.1") == 0 ||
	   strcmp(host, "::1") == 0 || strcmp(host, "0.0.0.0") == 0) {
		pthread_mutex_unlock(&cfg_lk);
		return 1;
	}
	for(i = 0; i < cfg.nallow; i++)
		if(strcasecmp(host, cfg.allow[i]) == 0) {
			pthread_mutex_unlock(&cfg_lk);
			return 1;
		}
	pthread_mutex_unlock(&cfg_lk);
	logmsg("refusing host %s", host);
	return 0;
}

/* One HTTP request.  Returns 0 and a malloc'd body on success. */
static int
http(const char *method, const char *url, const char *body,
     const char *apikey, char **outp, size_t *outn, char **errp)
{
	CURL *c;
	CURLcode cc;
	struct curl_slist *hdrs = NULL;
	Buf b = {0};
	long code = 0;
	char *auth = NULL;

	*outp = NULL;
	*outn = 0;
	*errp = NULL;
	if(!allowed(url)) {
		*errp = ixp_smprint("host not allowed: %s", url);
		return -1;
	}
	c = curl_easy_init();
	if(c == NULL) {
		*errp = xstrdup("curl_easy_init failed");
		return -1;
	}
	hdrs = curl_slist_append(hdrs, "Content-Type: application/json");
	hdrs = curl_slist_append(hdrs, "Accept: application/json");
	hdrs = curl_slist_append(hdrs, "User-Agent: llm9p/1");
	if(apikey != NULL && *apikey != '\0') {
		auth = ixp_smprint("Authorization: Bearer %s", apikey);
		hdrs = curl_slist_append(hdrs, auth);
	}
	curl_easy_setopt(c, CURLOPT_URL, url);
	curl_easy_setopt(c, CURLOPT_HTTPHEADER, hdrs);
	curl_easy_setopt(c, CURLOPT_WRITEFUNCTION, bufadd);
	curl_easy_setopt(c, CURLOPT_WRITEDATA, &b);
	curl_easy_setopt(c, CURLOPT_NOSIGNAL, 1L);
	curl_easy_setopt(c, CURLOPT_CONNECTTIMEOUT, 15L);
	curl_easy_setopt(c, CURLOPT_TIMEOUT, (long)cfg.timeout);
	curl_easy_setopt(c, CURLOPT_FOLLOWLOCATION, 1L);
	curl_easy_setopt(c, CURLOPT_MAXREDIRS, 3L);
	curl_easy_setopt(c, CURLOPT_ACCEPT_ENCODING, "");
	if(strcmp(method, "POST") == 0) {
		curl_easy_setopt(c, CURLOPT_POST, 1L);
		curl_easy_setopt(c, CURLOPT_POSTFIELDS, body);
		curl_easy_setopt(c, CURLOPT_POSTFIELDSIZE, (long)strlen(body));
	}
	logmsg("%s %s", method, url);
	cc = curl_easy_perform(c);
	curl_easy_getinfo(c, CURLINFO_RESPONSE_CODE, &code);
	curl_slist_free_all(hdrs);
	curl_easy_cleanup(c);
	free(auth);
	if(cc != CURLE_OK) {
		*errp = ixp_smprint("curl: %s", curl_easy_strerror(cc));
		free(b.p);
		return -1;
	}
	if(code < 200 || code >= 300) {
		char *snippet = b.p ? b.p : "";

		if(strlen(snippet) > 800)
			snippet[800] = '\0';
		*errp = ixp_smprint("HTTP %ld: %s", code, snippet);
		free(b.p);
		return -1;
	}
	if(b.p == NULL)
		b.p = xstrdup("");
	*outp = b.p;
	*outn = b.n;
	return 0;
}

/* ---------------- the chat call ---------------- */

static char *
mockreply(cJSON *messages)
{
	cJSON *msg, *out = cJSON_CreateObject();
	cJSON *choices = cJSON_AddArrayToObject(out, "choices");
	cJSON *ch = cJSON_CreateObject();
	int havetool = 0;

	cJSON_AddItemToArray(choices, ch);
	cJSON_AddStringToObject(ch, "finish_reason", "stop");
	msg = cJSON_AddObjectToObject(ch, "message");
	cJSON_AddStringToObject(msg, "role", "assistant");
	if(messages != NULL && cJSON_IsArray(messages)) {
		int i, n = cJSON_GetArraySize(messages);

		for(i = 0; i < n; i++) {
			cJSON *m = cJSON_GetArrayItem(messages, i);
			cJSON *r = cJSON_GetObjectItem(m, "role");

			if(cJSON_IsString(r) && strcmp(r->valuestring, "tool") == 0)
				havetool = 1;
		}
	}
	if(!havetool) {
		cJSON *tc = cJSON_AddArrayToObject(msg, "tool_calls");
		cJSON *call = cJSON_CreateObject();
		cJSON *fn;

		cJSON_AddItemToArray(tc, call);
		cJSON_AddStringToObject(call, "id", "call_mock_1");
		cJSON_AddStringToObject(call, "type", "function");
		fn = cJSON_AddObjectToObject(call, "function");
		cJSON_AddStringToObject(fn, "name", "write");
		cJSON_AddStringToObject(fn, "arguments",
			"{\"path\":\"notes/MOCK.txt\",\"content\":\"written by the mock model\\n\"}");
		cJSON_AddNullToObject(msg, "content");
	} else {
		cJSON_AddStringToObject(msg, "content", "mock: the tool ran, the workspace is yours\n");
	}
	{
		char *s = cJSON_PrintUnformatted(out);

		cJSON_Delete(out);
		return s;
	}
}

/* Build the wire request and run it.  On success returns a malloc'd body. */
static int
chat(const char *req, char **outp, size_t *outn, char **errp)
{
	cJSON *in = NULL, *out = NULL, *messages, *tools;
	char *base = NULL, *key = NULL, *model = NULL, *url = NULL, *body = NULL;
	int rc = -1;

	*outp = NULL;
	*outn = 0;
	*errp = NULL;
	in = cJSON_Parse(req);
	if(in == NULL) {
		*errp = xstrdup("request is not valid JSON");
		return -1;
	}
	pthread_mutex_lock(&cfg_lk);
	base = xstrdup(cfg.baseurl);
	key = xstrdup(cfg.apikey);
	model = xstrdup(cfg.model);
	pthread_mutex_unlock(&cfg_lk);

	messages = cJSON_GetObjectItem(in, "messages");
	if(!cJSON_IsArray(messages)) {
		*errp = xstrdup("request has no messages array");
		goto out;
	}
	{
		cJSON *v;

		if((v = cJSON_GetObjectItem(in, "baseurl")) && cJSON_IsString(v))
			setstr(&base, v->valuestring);
		if((v = cJSON_GetObjectItem(in, "apikey")) && cJSON_IsString(v))
			setstr(&key, v->valuestring);
		if((v = cJSON_GetObjectItem(in, "model")) && cJSON_IsString(v))
			setstr(&model, v->valuestring);
	}
	if(cfg.mock) {
		char *s = mockreply(messages);

		*outp = s;
		*outn = strlen(s);
		rc = 0;
		goto out;
	}
	out = cJSON_CreateObject();
	cJSON_AddStringToObject(out, "model", model);
	cJSON_AddItemToObject(out, "messages", cJSON_Duplicate(messages, 1));
	tools = cJSON_GetObjectItem(in, "tools");
	if(cJSON_IsArray(tools) && cJSON_GetArraySize(tools) > 0)
		cJSON_AddItemToObject(out, "tools", cJSON_Duplicate(tools, 1));
	{
		cJSON *v;

		if((v = cJSON_GetObjectItem(in, "temperature")) && cJSON_IsNumber(v))
			cJSON_AddNumberToObject(out, "temperature", v->valuedouble);
		if((v = cJSON_GetObjectItem(in, "maxtokens")) && cJSON_IsNumber(v))
			cJSON_AddNumberToObject(out, "max_tokens", v->valueint);
	}
	body = cJSON_PrintUnformatted(out);
	url = joinurl(base, "chat/completions");
	logmsg("ask model=%s bytes=%d", model, (int)strlen(body));
	if(http("POST", url, body, key, outp, outn, errp) < 0) {
		nreq++;
		nerr++;
		goto out;
	}
	nreq++;
	rc = 0;
out:
	cJSON_Delete(in);
	cJSON_Delete(out);
	free(base);
	free(key);
	free(model);
	free(url);
	free(body);
	return rc;
}

static void *
ask_worker(void *v)
{
	Ask *a = v;
	char *body = NULL, *err = NULL;
	size_t n = 0;

	if(chat(a->req, &body, &n, &err) < 0) {
		const char *e = err ? err : "unknown error";
		size_t el = strlen(e);

		free(a->resp);
		a->resp = malloc(el + 64);
		if(a->resp != NULL) {
			int k = sprintf(a->resp, "err %lu\n", (unsigned long)el);

			memcpy(a->resp + k, e, el);
			a->rsl = k + el;
		}
		free(err);
		logmsg("ask failed: %s", e);
	} else {
		free(a->resp);
		a->resp = malloc(n + 64);
		if(a->resp != NULL) {
			int k = sprintf(a->resp, "ok %lu\n", (unsigned long)n);

			memcpy(a->resp + k, body, n);
			a->rsl = k + n;
		}
		free(body);
	}
	pthread_mutex_lock(&a->lk);
	a->ready = 1;
	pthread_cond_broadcast(&a->cv);
	pthread_mutex_unlock(&a->lk);
	ask_decref(a);
	return NULL;
}

/* A read that arrives before the model answered: wait here, answer from
 * this thread, so the server loop keeps serving other connections. */
static void *
read_worker(void *v)
{
	Ixp9Req *r = v;
	Ask *a = r->fid->aux;
	uint off = r->ifcall.tread.offset, cnt = r->ifcall.tread.count;
	struct timespec ts;
	int n;

	clock_gettime(CLOCK_REALTIME, &ts);
	ts.tv_sec += READWAIT;
	pthread_mutex_lock(&a->lk);
	while(!a->ready) {
		if(pthread_cond_timedwait(&a->cv, &a->lk, &ts) == ETIMEDOUT)
			break;
	}
	if(!a->ready) {
		a->reading = 0;
		pthread_mutex_unlock(&a->lk);
		ask_decref(a);
		ixp_respond(r, "model did not answer in time");
		return NULL;
	}
	if(off >= a->rsl)
		n = 0;
	else {
		n = a->rsl - off;
		if(n > (int)cnt)
			n = cnt;
	}
	if(n > 0) {
		r->ofcall.rread.data = ixp_emalloc(n);
		memcpy(r->ofcall.rread.data, a->resp + off, n);
	}
	r->ofcall.rread.count = n;
	a->reading = 0;
	pthread_mutex_unlock(&a->lk);
	ixp_respond(r, NULL);
	ask_decref(a);
	return NULL;
}

/* ---------------- 9P handlers ---------------- */

static int
qidtype(int path)
{
	return path == Qroot ? P9_QTDIR : 0;
}

static uint32_t
qperm(int path)
{
	switch(path) {
	case Qroot: return 0555 | P9_DMDIR;
	case Qask: return 0666;
	case Qctl: return 0222;
	default: return 0444;
	}
}

static const char *
qname(int path)
{
	switch(path) {
	case Qroot: return "/";
	case Qask: return "ask";
	case Qmodels: return "models";
	case Qstatus: return "status";
	case Qversion: return "version";
	case Qctl: return "ctl";
	}
	return "?";
}

static int
lookupname(const char *s)
{
	if(strcmp(s, "ask") == 0) return Qask;
	if(strcmp(s, "models") == 0) return Qmodels;
	if(strcmp(s, "status") == 0) return Qstatus;
	if(strcmp(s, "version") == 0) return Qversion;
	if(strcmp(s, "ctl") == 0) return Qctl;
	return -1;
}

static void
r_attach(Ixp9Req *r)
{
	r->fid->qid = (IxpQid){ .path = Qroot, .version = 0, .type = P9_QTDIR };
	r->ofcall.rattach.qid = r->fid->qid;
	ixp_respond(r, NULL);
}

static void
r_walk(Ixp9Req *r)
{
	IxpFid *nf = r->newfid;
	int path, i;

	if(r->ifcall.twalk.nwname == 0) {
		nf->qid = r->fid->qid;
		nf->aux = r->fid->aux;
		if(nf->aux != NULL)
			ask_incref(nf->aux);
		r->ofcall.rwalk.nwqid = 0;
		ixp_respond(r, NULL);
		return;
	}
	path = r->fid->qid.path;
	for(i = 0; i < r->ifcall.twalk.nwname; i++) {
		if(path != Qroot) {
			if(i == 0) {
				ixp_respond(r, "not a directory");
				return;
			}
			break;
		}
		path = lookupname(r->ifcall.twalk.wname[i]);
		if(path < 0) {
			if(i == 0) {
				ixp_respond(r, "file does not exist");
				return;
			}
			break;
		}
		nf->qid = (IxpQid){ .path = path, .version = 0, .type = qidtype(path) };
		r->ofcall.rwalk.wqid[i] = nf->qid;
	}
	r->ofcall.rwalk.nwqid = i;
	if(i > 0 && path == Qask) {
		nf->aux = ask_new();
		if(nf->aux == NULL) {
			ixp_respond(r, "out of memory");
			return;
		}
	}
	ixp_respond(r, NULL);
}

static void
r_open(Ixp9Req *r)
{
	int path = r->fid->qid.path;
	uint mode = r->ifcall.topen.mode;

	if(path != Qroot) {
		uint perm = qperm(path);

		if((mode & 3) == P9_OREAD && (perm & 0400) == 0) {
			ixp_respond(r, "permission denied");
			return;
		}
		if((mode & 3) != P9_OREAD && (perm & 0200) == 0) {
			ixp_respond(r, "permission denied");
			return;
		}
	}
	if(path == Qask && r->fid->aux == NULL) {
		r->fid->aux = ask_new();
		if(r->fid->aux == NULL) {
			ixp_respond(r, "out of memory");
			return;
		}
	}
	r->ofcall.ropen.qid = r->fid->qid;
	r->ofcall.ropen.iounit = 0;
	ixp_respond(r, NULL);
}

static void
r_clunk(Ixp9Req *r)
{
	if(r->fid->aux != NULL) {
		ask_decref(r->fid->aux);
		r->fid->aux = NULL;
	}
	ixp_respond(r, NULL);
}

static void
freefid(IxpFid *f)
{
	if(f->aux != NULL) {
		ask_decref(f->aux);
		f->aux = NULL;
	}
}

static void
r_create(Ixp9Req *r)
{
	ixp_respond(r, "permission denied");
}

static void
r_remove(Ixp9Req *r)
{
	ixp_respond(r, "permission denied");
}

static void
r_wstat(Ixp9Req *r)
{
	ixp_respond(r, "permission denied");
}

static void
stattext(IxpStat *st, int path)
{
	memset(st, 0, sizeof *st);
	st->qid.path = path;
	st->qid.type = qidtype(path);
	st->mode = qperm(path);
	st->atime = st->mtime = (uint32_t)time(NULL);
	st->length = 0;
	st->name = (char*)qname(path);
	st->uid = st->gid = st->muid = "llm9p";
}

static void
r_stat(Ixp9Req *r)
{
	IxpStat st;
	IxpMsg msg;
	char *buf;
	uint n;

	stattext(&st, r->fid->qid.path);
	n = ixp_sizeof_stat(&st);
	buf = calloc(1, n);
	if(buf == NULL) {
		ixp_respond(r, "out of memory");
		return;
	}
	msg = ixp_message(buf, n, MsgPack);
	ixp_pstat(&msg, &st);
	r->ofcall.rstat.nstat = n;
	r->ofcall.rstat.stat = (uint8_t*)buf;
	ixp_respond(r, NULL);
}

static uint
dirread(Ixp9Req *r)
{
	IxpMsg msg;
	IxpStat st;
	char *buf, *out;
	uint size = r->ifcall.tread.count, off = r->ifcall.tread.offset;
	uint total, n;
	int i;

	if(size > 8192)
		size = 8192;
	buf = calloc(1, 8192);
	if(buf == NULL)
		return 0;
	msg = ixp_message(buf, 8192, MsgPack);
	for(i = Qask; i < Qmax; i++) {
		stattext(&st, i);
		if(msg.pos - msg.data + (int)ixp_sizeof_stat(&st) > 8192)
			break;
		ixp_pstat(&msg, &st);
	}
	total = msg.pos - msg.data;
	if(off >= total) {
		free(buf);
		r->ofcall.rread.count = 0;
		return 0;
	}
	n = total - off;
	if(n > size)
		n = size;
	out = ixp_emalloc(n);
	memcpy(out, buf + off, n);
	free(buf);
	r->ofcall.rread.data = out;
	r->ofcall.rread.count = n;
	return n;
}

static void
readreply(Ixp9Req *r, char *s)
{
	uint off = r->ifcall.tread.offset, cnt = r->ifcall.tread.count;
	size_t n = s ? strlen(s) : 0;
	uint k;

	if(off >= n) {
		free(s);
		ixp_respond(r, NULL);
		return;
	}
	k = n - off;
	if(k > cnt)
		k = cnt;
	r->ofcall.rread.data = ixp_emalloc(k);
	memcpy(r->ofcall.rread.data, s + off, k);
	r->ofcall.rread.count = k;
	free(s);
	ixp_respond(r, NULL);
}

static void
r_read(Ixp9Req *r)
{
	int path = r->fid->qid.path;
	Ask *a;
	pthread_t t;

	if(path == Qroot) {
		dirread(r);
		ixp_respond(r, NULL);
		return;
	}
	if(path == Qask) {
		a = r->fid->aux;
		if(a == NULL) {
			ixp_respond(r, "no request");
			return;
		}
		pthread_mutex_lock(&a->lk);
		if(a->ready) {
			uint off = r->ifcall.tread.offset, cnt = r->ifcall.tread.count;
			uint k = 0;

			if(off < a->rsl) {
				k = a->rsl - off;
				if(k > cnt)
					k = cnt;
				r->ofcall.rread.data = ixp_emalloc(k);
				memcpy(r->ofcall.rread.data, a->resp + off, k);
			}
			r->ofcall.rread.count = k;
			pthread_mutex_unlock(&a->lk);
			ixp_respond(r, NULL);
			return;
		}
		if(a->reading) {
			pthread_mutex_unlock(&a->lk);
			ixp_respond(r, "read already pending");
			return;
		}
		a->reading = 1;
		a->ref++;
		pthread_mutex_unlock(&a->lk);
		if(pthread_create(&t, NULL, read_worker, r) != 0) {
			pthread_mutex_lock(&a->lk);
			a->reading = 0;
			a->ref--;
			pthread_mutex_unlock(&a->lk);
			ixp_respond(r, "cannot start reader");
		}
		return;
	}
	switch(path) {
	case Qversion:
		readreply(r, xstrdup("llm9p 0.1\n"));
		break;
	case Qstatus:
		{
			char *s = NULL;

			pthread_mutex_lock(&cfg_lk);
			s = ixp_smprint("baseurl %s\nmodel %s\nmock %d\nrequests %lu errors %lu\n",
				cfg.baseurl, cfg.model, cfg.mock, nreq, nerr);
			pthread_mutex_unlock(&cfg_lk);
			readreply(r, s);
		}
		break;
	case Qmodels:
		{
			char *body = NULL, *err = NULL, *s;
			size_t n;
			char *base, *key, *url;

			pthread_mutex_lock(&cfg_lk);
			base = xstrdup(cfg.baseurl);
			key = xstrdup(cfg.apikey);
			pthread_mutex_unlock(&cfg_lk);
			url = joinurl(base, "models");
			if(http("GET", url, NULL, key, &body, &n, &err) < 0) {
				s = ixp_smprint("error: %s\n", err ? err : "unknown");
				free(err);
			} else {
				s = xstrdup(body);
				free(body);
			}
			free(base);
			free(key);
			free(url);
			readreply(r, s);
		}
		break;
	default:
		ixp_respond(r, "not readable");
		break;
	}
}

static void
ctl(Ixp9Req *r, char *line)
{
	char *cmd, *arg, *p;

	while(*line == ' ' || *line == '\t')
		line++;
	p = line;
	while(*p && *p != ' ' && *p != '\t')
		p++;
	if(*p) {
		*p++ = '\0';
		while(*p == ' ' || *p == '\t')
			p++;
	}
	cmd = line;
	arg = p;
	pthread_mutex_lock(&cfg_lk);
	if(strcmp(cmd, "model") == 0)
		setstr(&cfg.model, arg);
	else if(strcmp(cmd, "baseurl") == 0)
		setstr(&cfg.baseurl, arg);
	else if(strcmp(cmd, "apikey") == 0)
		setstr(&cfg.apikey, arg);
	else if(strcmp(cmd, "timeout") == 0)
		cfg.timeout = atoi(arg);
	else {
		pthread_mutex_unlock(&cfg_lk);
		ixp_respond(r, "unknown ctl command");
		return;
	}
	pthread_mutex_unlock(&cfg_lk);
	ixp_respond(r, NULL);
}

static void
r_write(Ixp9Req *r)
{
	int path = r->fid->qid.path;
	uint off = r->ifcall.twrite.offset, n = r->ifcall.twrite.count;
	char *data = r->ifcall.twrite.data;
	Ask *a;

	if(path == Qctl) {
		char *s = malloc(n + 1);

		if(s == NULL) {
			ixp_respond(r, "out of memory");
			return;
		}
		memcpy(s, data, n);
		s[n] = '\0';
		while(n > 0 && (s[n-1] == '\n' || s[n-1] == '\r'))
			s[--n] = '\0';
		ctl(r, s);
		free(s);
		return;
	}
	if(path != Qask) {
		ixp_respond(r, "not writable");
		return;
	}
	a = r->fid->aux;
	if(a == NULL) {
		ixp_respond(r, "no request fid");
		return;
	}
	pthread_mutex_lock(&a->lk);
	if(a->submitted) {
		pthread_mutex_unlock(&a->lk);
		ixp_respond(r, "request already submitted");
		return;
	}
	if(off != a->rl) {
		pthread_mutex_unlock(&a->lk);
		ixp_respond(r, "write out of order");
		return;
	}
	if(a->rl + n > MAXREQ) {
		pthread_mutex_unlock(&a->lk);
		ixp_respond(r, "request too large");
		return;
	}
	if(a->rl + n + 1 > a->rc) {
		size_t cap = a->rc ? a->rc : 8192;
		char *np;

		while(cap < a->rl + n + 1)
			cap *= 2;
		np = realloc(a->req, cap);
		if(np == NULL) {
			pthread_mutex_unlock(&a->lk);
			ixp_respond(r, "out of memory");
			return;
		}
		a->req = np;
		a->rc = cap;
	}
	memcpy(a->req + a->rl, data, n);
	a->rl += n;
	a->req[a->rl] = '\0';
	/* A newline terminates the request.  JSON text this client sends
	 * carries none, so the last byte is the submit signal. */
	if(n > 0 && data[n-1] == '\n') {
		pthread_t t;

		a->req[--a->rl] = '\0';
		a->submitted = 1;
		a->ref++;
		if(pthread_create(&t, NULL, ask_worker, a) != 0) {
			a->submitted = 0;
			a->ref--;
			pthread_mutex_unlock(&a->lk);
			ixp_respond(r, "cannot start model call");
			return;
		}
		pthread_detach(t);
	}
	pthread_mutex_unlock(&a->lk);
	r->ofcall.rwrite.count = n;
	ixp_respond(r, NULL);
}

/* ---------------- listeners ---------------- */

static void *
acceptloop(void *v)
{
	int lfd = (int)(intptr_t)v;

	for(;;) {
		int fd = accept(lfd, NULL, NULL);

		if(fd < 0) {
			if(errno == EINTR)
				continue;
			perror("llm9p: accept");
			return NULL;
		}
		ixp_serve9conn_fd(&server, fd, &srv);
	}
	return NULL;
}

static void *
serverloop(void *v)
{
	ixp_serverloop((IxpServer*)v);
	return NULL;
}

static int
unixlisten(const char *path)
{
	struct sockaddr_un un;
	int fd;

	if(strlen(path) >= sizeof un.sun_path) {
		fprintf(stderr, "llm9p: unix path too long: %s\n", path);
		return -1;
	}
	fd = socket(AF_UNIX, SOCK_STREAM, 0);
	if(fd < 0)
		return -1;
	memset(&un, 0, sizeof un);
	un.sun_family = AF_UNIX;
	strcpy(un.sun_path, path);
	unlink(path);
	if(bind(fd, (struct sockaddr*)&un, sizeof un) < 0 || listen(fd, 16) < 0) {
		perror("llm9p: unix listen");
		close(fd);
		return -1;
	}
	chmod(path, 0660);
	return fd;
}

static int
tcplisten(const char *host, const char *port)
{
	struct addrinfo hints, *res, *ai;
	int fd = -1;

	memset(&hints, 0, sizeof hints);
	hints.ai_family = AF_UNSPEC;
	hints.ai_socktype = SOCK_STREAM;
	hints.ai_flags = AI_PASSIVE;
	if(getaddrinfo(host, port, &hints, &res) != 0) {
		fprintf(stderr, "llm9p: cannot resolve %s!%s\n", host, port);
		return -1;
	}
	for(ai = res; ai != NULL; ai = ai->ai_next) {
		int one = 1;

		fd = socket(ai->ai_family, ai->ai_socktype, ai->ai_protocol);
		if(fd < 0) {
			perror("llm9p: socket");
			continue;
		}
		setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
		if(bind(fd, ai->ai_addr, ai->ai_addrlen) == 0 && listen(fd, 16) == 0)
			break;
		perror("llm9p: bind/listen");
		close(fd);
		fd = -1;
	}
	freeaddrinfo(res);
	return fd;
}

static int
addlistener(const char *a)
{
	int fd;
	pthread_t t;

	if(strncmp(a, "unix!", 5) == 0)
		fd = unixlisten(a + 5);
	else if(strncmp(a, "tcp!", 4) == 0) {
		char *s = xstrdup(a + 4), *bang = strrchr(s, '!');

		if(bang == NULL) {
			fprintf(stderr, "llm9p: tcp address is tcp!host!port\n");
			free(s);
			return -1;
		}
		*bang++ = '\0';
		fd = tcplisten(s, bang);
		free(s);
	} else
		fd = unixlisten(a);
	if(fd < 0)
		return -1;
	if(pthread_create(&t, NULL, acceptloop, (void*)(intptr_t)fd) != 0) {
		close(fd);
		return -1;
	}
	pthread_detach(t);
	logmsg("listening on %s", a);
	return 0;
}

/* ---------------- main ---------------- */

static void
usage(void)
{
	fprintf(stderr, "usage: llm9p -l tcp!127.0.0.1!5640 | -l unix!/tmp/llm9p.sock\n"
		"\t[-b baseurl] [-k apikey] [-m model] [-t timeout]\n"
		"\t[--allow-host h]... [--allow-any] [--mock] [-v]\n");
	exit(2);
}

static char *
envdup(const char *a, const char *b, const char *def)
{
	const char *v = getenv(a);

	if(v == NULL || *v == '\0')
		v = getenv(b);
	return xstrdup(v && *v ? v : def);
}

int
main(int argc, char **argv)
{
	int i;

	curl_global_init(CURL_GLOBAL_DEFAULT);
	cfg.baseurl = envdup("LLM9P_BASEURL", "OPENAI_BASE_URL", "https://api.openai.com/v1");
	cfg.apikey = envdup("LLM9P_APIKEY", "OPENAI_API_KEY", "");
	cfg.model = envdup("LLM9P_MODEL", "OPENAI_MODEL", "gpt-4o-mini");
	cfg.timeout = 120;
	for(i = 1; i < argc; i++) {
		if(strcmp(argv[i], "-l") == 0 && i+1 < argc)
			i++;
		else if(strcmp(argv[i], "-b") == 0 && i+1 < argc)
			setstr(&cfg.baseurl, argv[++i]);
		else if(strcmp(argv[i], "-k") == 0 && i+1 < argc)
			setstr(&cfg.apikey, argv[++i]);
		else if(strcmp(argv[i], "-m") == 0 && i+1 < argc)
			setstr(&cfg.model, argv[++i]);
		else if(strcmp(argv[i], "-t") == 0 && i+1 < argc)
			cfg.timeout = atoi(argv[++i]);
		else if(strcmp(argv[i], "--allow-host") == 0 && i+1 < argc) {
			if(cfg.nallow < (int)(sizeof cfg.allow / sizeof cfg.allow[0]))
				cfg.allow[cfg.nallow++] = xstrdup(argv[++i]);
		} else if(strcmp(argv[i], "--allow-any") == 0)
			cfg.allowany = 1;
		else if(strcmp(argv[i], "--mock") == 0)
			cfg.mock = 1;
		else if(strcmp(argv[i], "-v") == 0)
			cfg.verbose = 1;
		else
			usage();
	}
	memset(&srv, 0, sizeof srv);
	srv.attach = r_attach;
	srv.walk = r_walk;
	srv.open = r_open;
	srv.clunk = r_clunk;
	srv.create = r_create;
	srv.remove = r_remove;
	srv.stat = r_stat;
	srv.read = r_read;
	srv.write = r_write;
	srv.wstat = r_wstat;
	srv.freefid = freefid;

	{
		pthread_t t;
		int n = 0;

		for(i = 1; i < argc; i++)
			if(strcmp(argv[i], "-l") == 0 && i+1 < argc) {
				if(addlistener(argv[++i]) < 0)
					fprintf(stderr, "llm9p: cannot listen on %s\n", argv[i]);
				else
					n++;
			}
		if(n == 0) {
			if(addlistener("tcp!127.0.0.1!5640") < 0) {
				fprintf(stderr, "llm9p: no listener\n");
				return 1;
			}
		}
		if(pthread_create(&t, NULL, serverloop, &server) != 0) {
			fprintf(stderr, "llm9p: cannot start server loop\n");
			return 1;
		}
	}
	{
		sigset_t set;

		sigemptyset(&set);
		sigaddset(&set, SIGINT);
		sigaddset(&set, SIGTERM);
		pthread_sigmask(SIG_BLOCK, &set, NULL);
		for(;;)
			sigsuspend(&set);
	}
	return 0;
}
