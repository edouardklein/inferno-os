implement Harness;

#
# agent - run OpenAI-compatible agents in isolated Purgatorio namespaces.
#
# Each agent gets a private root made with pctl(NEWNS): /work is a 9P
# mount of a copy of its source tree, /n/llm is a 9P mount of the model
# service, and nothing else of the host is reachable.  The tool loop
# runs inside that namespace; the supervisor stays outside it to copy,
# export and collect results.
#

include "sys.m";
	sys: Sys;
	FD: import Sys;

include "draw.m";

include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;

include "json.m";
	json: JSON;
	JValue: import json;

include "readdir.m";
	readdir: Readdir;

include "keyring.m";
	keyring: Keyring;

include "string.m";
	str: String;

include "arg.m";
	arg: Arg;

include "llm9p.m";
	llm9p: Llm9p;

include "sh.m";
	shmod: Sh;

Harness: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

stderr: ref FD;
verbose := 0;
execseq := 0;
cfgexclude := ".git,node_modules,__pycache__,.cache";
systemprompt := "You are an autonomous coding agent working in a private copy of a directory. " +
	"The copy is mounted at /work; it is the only tree you can see. " +
	"Use the tools to inspect and edit files. Paths are relative to /work. " +
	"Use exec to run Inferno shell commands in /work (there is no /net), and " +
	"edit for targeted text replacement. Do not ask the user questions. When the " +
	"task is complete, reply with a final message that begins with DONE: and " +
	"summarises what you changed.";
toolschema := "[" +
	"{\"type\":\"function\",\"function\":{\"name\":\"read\",\"description\":\"Read a UTF-8 text file under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\",\"description\":\"path relative to /work\"},\"offset\":{\"type\":\"integer\"},\"limit\":{\"type\":\"integer\"}},\"required\":[\"path\"]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"write\",\"description\":\"Create or replace a file under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\"},\"content\":{\"type\":\"string\"}},\"required\":[\"path\",\"content\"]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"list\",\"description\":\"List a directory under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\"}},\"required\":[]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"stat\",\"description\":\"Metadata for a path under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\"}},\"required\":[\"path\"]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"remove\",\"description\":\"Remove a file or empty directory under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\"}},\"required\":[\"path\"]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"search\",\"description\":\"Search for a literal string in files under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\"},\"pattern\":{\"type\":\"string\"}},\"required\":[\"pattern\"]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"edit\",\"description\":\"Replace exact text in a file under the workspace.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"path\":{\"type\":\"string\"},\"old\":{\"type\":\"string\"},\"new\":{\"type\":\"string\"},\"all\":{\"type\":\"boolean\",\"description\":\"replace every occurrence (default true)\"}},\"required\":[\"path\",\"old\",\"new\"]}}}," +
	"{\"type\":\"function\",\"function\":{\"name\":\"exec\",\"description\":\"Run an Inferno shell command in /work and return stdout, stderr and status. The command is killed after timeout seconds.\",\"parameters\":{\"type\":\"object\",\"properties\":{\"cmd\":{\"type\":\"string\"},\"timeout\":{\"type\":\"integer\",\"description\":\"seconds; default 120, max 3600\"}},\"required\":[\"cmd\"]}}}" +
	"]";

A: adt {
	name:	string;
	src:	string;
	task:	string;
	model:	string;
	baseurl:	string;
	apikey:	string;
	steps:	int;
};

Cfg: adt {
	llm:	string;
	model:	string;
	baseurl:	string;
	apikey:	string;
	state:	string;
	outdir:	string;
	steps:	int;
	exclude:	string;
	agents:	list of ref A;
};

State: adt {
	a:	ref A;
	dir:	string;
	root:	string;
	work:	string;
	logfd:	ref FD;
	workfd:	ref FD;
	llmfd:	ref FD;
	disfd:	ref FD;
	libfd:	ref FD;
};

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	stderr = sys->fildes(2);
	modload();

	cfg := ref Cfg("tcp!127.0.0.1!15642", "gpt-4o-mini", "", "", "/tmp/agents", "", 24, cfgexclude, nil);
	selftest := 0;
	onename := "agent";
	onesrc, onetask, conffile, llm9pmod: string;

	arg = load Arg Arg->PATH;
	if(arg == nil)
		fail("cannot load "+Arg->PATH);
	arg->init(args);
	arg->setusage("agent [-v] [-c config] [-s srcdir] [-t task] [-n name] [-l llm] [-m model] [-L llm9p.dis] [-D statedir] [-x steps] [-o outdir] [-S]");
	while((o := arg->opt()) != 0)
		case o {
		'v' => verbose = 1;
		'c' => conffile = arg->earg();
		's' => onesrc = arg->earg();
		't' => onetask = arg->earg();
		'n' => onename = arg->earg();
		'l' => cfg.llm = arg->earg();
		'm' => cfg.model = arg->earg();
		'L' => llm9pmod = arg->earg();
		'D' => cfg.state = arg->earg();
		'x' => cfg.steps = int arg->earg();
		'o' => cfg.outdir = arg->earg();
		'S' => selftest = 1;
		* => arg->usage();
		}
	args = arg->argv();
	arg = nil;

	if(conffile != nil){
		e: ref Cfg;
		err: string;
		(e, err) = readcfg(cfg, conffile);
		if(err != nil)
			fail(err);
		cfg = e;
	}
	if(onesrc != nil || onetask != nil){
		a := ref A(onename, onesrc, onetask, cfg.model, cfg.baseurl, cfg.apikey, cfg.steps);
		cfg.agents = a :: cfg.agents;
	}
	if(cfg.agents == nil)
		fail("no agents: give -s and -t, or a config with [agent name] sections");
	cfgexclude = cfg.exclude;

	loadllm(llm9pmod);

	if(selftest){
		selftestone(cfg);
		return;
	}

	donec := chan of (string, string);
	n := 0;
	for(l := cfg.agents; l != nil; l = tl l){
		spawn runone(cfg, hd l, donec);
		n++;
	}
	for(i := 0; i < n; i++){
		(name, res) := <-donec;
		sys->print("[%s] %s\n", name, res);
	}
}

modload()
{
	bufio = load Bufio Bufio->PATH;
	if(bufio == nil)
		fail("cannot load "+Bufio->PATH);
	str = load String String->PATH;
	if(str == nil)
		fail("cannot load "+String->PATH);
	json = load JSON JSON->PATH;
	if(json == nil)
		fail("cannot load "+JSON->PATH);
	json->init(bufio);
	readdir = load Readdir Readdir->PATH;
	if(readdir == nil)
		fail("cannot load "+Readdir->PATH);
	keyring = load Keyring Keyring->PATH;
	if(keyring == nil)
		fail("cannot load "+Keyring->PATH);
}

# Load the Llm9p client.  The image's /dis may not carry it; the
# caller (-L) or the host fallback can name the copy built in the tree.
loadllm(path: string)
{
	if(path != nil)
		llm9p = load Llm9p path;
	if(llm9p == nil)
		llm9p = load Llm9p Llm9p->PATH;
	if(llm9p == nil)
		llm9p = load Llm9p "/n/host/dis/lib/llm9p.dis";
	if(llm9p == nil)
		fail("cannot load "+Llm9p->PATH);
	llm9p->init();
}

fail(s: string)
{
	sys->fprint(stderr, "agent: %s\n", s);
	raise "fail:"+s;
}

# ---------------- configuration ----------------

readcfg(cfg: ref Cfg, path: string): (ref Cfg, string)
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return (nil, sys->sprint("cannot open %s: %r", path));
	b := bufio->fopen(fd, Bufio->OREAD);
	if(b == nil)
		return (nil, sys->sprint("cannot read %s: %r", path));
	cur: ref A;
	for(;;){
		line := b.gets('\n');
		if(line == nil)
			break;
		line = str->drop(chomp(line), " \t");
		if(line == "" || line[0] == '#')
			continue;
		if(line[0] == '['){
			(rest, nil) := str->splitl(line[1:], "]");
			(nil, w) := sys->tokenize(rest, " \t");
			if(w == nil || hd w != "agent" || tl w == nil)
				return (nil, "bad section: "+line);
			cur = ref A(hd tl w, "", "", cfg.model, cfg.baseurl, cfg.apikey, cfg.steps);
			cfg.agents = cur :: cfg.agents;
			continue;
		}
		(k, v) := str->splitl(line, " \t");
		v = str->drop(v, " \t");
		if(cur == nil){
			case k {
			"llm" => cfg.llm = v;
			"model" => cfg.model = v;
			"baseurl" => cfg.baseurl = v;
			"apikey" => cfg.apikey = v;
			"state" => cfg.state = v;
			"outdir" => cfg.outdir = v;
			"steps" => cfg.steps = int v;
			"exclude" => cfg.exclude = v;
			* => return (nil, "unknown setting: "+k);
			}
			continue;
		}
		case k {
		"source" => cur.src = v;
		"task" => cur.task = v;
		"model" => cur.model = v;
		"baseurl" => cur.baseurl = v;
		"apikey" => cur.apikey = v;
		"steps" => cur.steps = int v;
		* => return (nil, "unknown agent setting: "+k);
		}
	}
	b.close();
	# sections were prepended; put them in file order
	rev: list of ref A;
	for(l := cfg.agents; l != nil; l = tl l)
		rev = hd l :: rev;
	cfg.agents = rev;
	for(l = cfg.agents; l != nil; l = tl l){
		a := hd l;
		if(a.src == nil || a.task == nil)
			return (nil, "agent "+a.name+" needs source and task");
		if(a.model == nil)
			a.model = cfg.model;
		if(a.baseurl == nil)
			a.baseurl = cfg.baseurl;
		if(a.apikey == nil)
			a.apikey = cfg.apikey;
		if(a.steps <= 0)
			a.steps = cfg.steps;
	}
	return (cfg, nil);
}

# ---------------- one agent: prepare, run, collect ----------------

runone(cfg: ref Cfg, a: ref A, donec: chan of (string, string))
{
	# This agent's descriptors are its own; closing the supervisor's
	# copies below must not touch another agent.
	sys->pctl(Sys->FORKFD, nil);
	dir: string;
	res, err: string;
	(dir, res, err) = prepare(cfg, a);
	if(err != nil){
		donec <-= (a.name, "prepare failed: "+err);
		return;
	}
	if(cfg.outdir != nil){
		out := cfg.outdir;
		if(len cfg.agents > 1)
			out += "/" + a.name;
		if((err = cpdir(dir+"/work", out)) != nil)
			res += "\ncollect failed: "+err;
		else
			res += "\ncollected to "+out;
	}
	donec <-= (a.name, res);
}

prepare(cfg: ref Cfg, a: ref A): (string, string, string)
{
	if(a.name == nil)
		a.name = "agent";
	dir := cfg.state+"/"+a.name;
	root := dir+"/root";
	work := dir+"/work";
	e: string;
	if((e = mkdirs(root)) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/work")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/n/llm")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/tmp")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/dis")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/lib")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/dev")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/fd")) != nil)
		return (dir, "", e);
	if((e = mkdirs(root+"/env")) != nil)
		return (dir, "", e);
	(oknull, nil) := sys->stat(root+"/dev/null");
	if(oknull < 0)
		sys->create(root+"/dev/null", Sys->OWRITE, 8r666);
	if((e = mkdirs(work)) != nil)
		return (dir, "", e);
	if(verbose)
		sys->print("[%s] copying %s\n", a.name, a.src);
	if((e = cpdir(a.src, work)) != nil)
		return (dir, "", e);
	m: string;
	(m, e) = manifest(work, dir+"/manifest.before");
	if(e != nil)
		return (dir, "", e);

	p := array[2] of ref FD;
	if(sys->pipe(p) < 0)
		return (dir, "", sys->sprint("pipe: %r"));
	spawn exporter(p[1], work);

	llmfd: ref FD;
	if(cfg.llm != nil && cfg.llm[0] == '/'){
		# A service already mounted in the supervisor's namespace,
		# typically /n/llm.  It cannot be carried into the new root,
		# so re-export it over a pipe and mount that instead.
		if(!isdir(cfg.llm))
			return (dir, "", "llm: "+cfg.llm+" is not a mounted directory");
		lp := array[2] of ref FD;
		if(sys->pipe(lp) < 0)
			return (dir, "", sys->sprint("pipe: %r"));
		spawn exporter(lp[1], cfg.llm);
		llmfd = lp[0];
	}else{
		(llmfd, e) = llm9p->connect(cfg.llm);
		if(e != nil)
			return (dir, "", "llm: "+e);
	}

	distool := "/dis";
	libtool := "/lib";
	if(isdir("/n/host/dis"))
		distool = "/n/host/dis";
	if(isdir("/n/host/lib"))
		libtool = "/n/host/lib";
	dp := array[2] of ref FD;
	if(sys->pipe(dp) < 0)
		return (dir, "", sys->sprint("pipe: %r"));
	spawn exporter(dp[1], distool);
	lp := array[2] of ref FD;
	if(sys->pipe(lp) < 0)
		return (dir, "", sys->sprint("pipe: %r"));
	spawn exporter(lp[1], libtool);

	logfd := sys->create(dir+"/transcript.jsonl", Sys->OWRITE|Sys->OTRUNC, 8r600);
	if(logfd == nil)
		return (dir, "", sys->sprint("cannot create transcript: %r"));

	st := ref State(a, dir, root, work, logfd, p[0], llmfd, dp[0], lp[0]);
	done := chan of string;
	mounted := chan of int;
	spawn runner(st, done, mounted);
	# The runner has mounted the workspace and closed its own end.
	# Drop the supervisor's copies so export sees EOF when the agent
	# namespace goes away.
	<-mounted;
	sys->pctl(Sys->NEWFD, 0 :: 1 :: 2 :: logfd.fd :: nil);
	res := <-done;
	sys->fprint(logfd, "\n=== result ===\n%s\n", res);
	writefile(dir+"/result", res);
	return (dir, res, nil);
}

exporter(fd: ref FD, dir: string)
{
	sys->pctl(Sys->NEWFD, fd.fd :: 2 :: nil);
	sys->export(fd, dir, Sys->EXPASYNC);
}

# ---------------- the namespace and the loop ----------------

runner(st: ref State, done: chan of string, mounted: chan of int)
{
	err := enter(st);
	if(err != nil){
		sys->fprint(st.logfd, "namespace: %s\n", err);
		mounted <-= 0;
		done <-= "namespace: "+err;
		return;
	}
	mounted <-= 1;
	logf(st, "namespace ready: root has work, llm, tmp");
	res := loop(st);
	done <-= res;
}

enter(st: ref State): string
{
	if(sys->chdir(st.root) < 0)
		return sys->sprint("chdir %s: %r", st.root);
	if(sys->pctl(Sys->NEWNS, nil) < 0)
		return sys->sprint("pctl NEWNS: %r");
	if(sys->mount(st.workfd, nil, "/work", Sys->MREPL|Sys->MCREATE, nil) < 0)
		return sys->sprint("mount /work: %r");
	if(st.llmfd != nil && sys->mount(st.llmfd, nil, "/n/llm", Sys->MREPL, nil) < 0)
		return sys->sprint("mount /n/llm: %r");
	if(st.disfd != nil && sys->mount(st.disfd, nil, "/dis", Sys->MREPL|Sys->MREADONLY, nil) < 0)
		return sys->sprint("mount /dis: %r");
	if(st.libfd != nil && sys->mount(st.libfd, nil, "/lib", Sys->MREPL|Sys->MREADONLY, nil) < 0)
		return sys->sprint("mount /lib: %r");
	# The shell needs /dev/null, /fd and /env.  Bind them now; NODEVS
	# below would refuse the device attaches.
	if(sys->bind("#c/null", "/dev/null", Sys->MREPL) < 0)
		return sys->sprint("bind /dev/null: %r");
	sys->bind("#d", "/fd", Sys->MREPL);
	sys->bind("#e", "/env", Sys->MREPL);
	# The agent process keeps its fixed tools; the command child opens
	# its private #p wait/ctl and then enters NODEVS itself.
	# From here no # device is attachable except the four pctl(2)
	# exempts: pipe, env, srv and ssl.  NEWENV empties the inherited
	# environment.  Only the descriptors kept by name survive: stdio
	# and the transcript.
	sys->pctl(Sys->NEWENV, nil);
	sys->pctl(Sys->NEWFD, 0 :: 1 :: 2 :: st.logfd.fd :: nil);
	if(sys->chdir("/work") < 0)
		return sys->sprint("chdir /work: %r");
	sys->pctl(Sys->NEWPGRP, nil);
	return nil;
}

loop(st: ref State): string
{
	msgs: list of string;
	msgs = obj("role", "system", "content", systemprompt) :: nil;
	msgs = obj("role", "user", "content", st.a.task) :: msgs;

	final := "";
	for(step := 0; step < st.a.steps; step++){
		req := buildreq(st.a, msgs, toolschema);
		logf(st, sys->sprint("step %d request %d bytes", step, len req));
		(resp, err) := llm9p->ask("/n/llm", req);
		if(err != nil)
			return "model error at step "+string step+": "+err;
		sys->fprint(st.logfd, "{\"step\":%d,\"response\":%s}\n", step, resp);

		(jv, perr) := json->readjson(bufio->aopen(array of byte resp));
		if(jv == nil)
			return "bad model reply: "+perr;
		ca := jarray(jv.get("choices"));
		if(ca == nil || len ca == 0)
			return "model reply has no choices";
		msg := ca[0].get("message");
		if(msg == nil)
			return "model reply has no message";

		tcs := jarray(msg.get("tool_calls"));
		if(tcs != nil && len tcs > 0){
			msgs = msg.text() :: msgs;
			for(i := 0; i < len tcs; i++){
				id := jgetstr(tcs[i], "id");
				fnobj := tcs[i].get("function");
				fname := jgetstr(fnobj, "name");
				args := jgetstr(fnobj, "arguments");
				result := runtool(fname, args);
				logf(st, "tool "+fname+": "+firstline(result));
				msgs = toolmsg(id, result) :: msgs;
			}
			continue;
		}
		final = jgetstr(msg, "content");
		if(final == "")
			final = "(the model returned no text)";
		msgs = msg.text() :: msgs;
		break;
	}
	if(final == "")
		final = "DONE: step limit ("+string st.a.steps+") reached";
	return final;
}

buildreq(a: ref A, msgs: list of string, tools: string): string
{
	rev: list of string;
	for(l := msgs; l != nil; l = tl l)
		rev = hd l :: rev;
	s := "[";
	for(l = rev; l != nil; l = tl l){
		s += hd l;
		if(tl l != nil)
			s += ",";
	}
	s += "]";
	r := "{\"model\":"+jstr(a.model)+",\"messages\":"+s;
	if(a.baseurl != nil && a.baseurl != "")
		r += ",\"baseurl\":"+jstr(a.baseurl);
	if(a.apikey != nil && a.apikey != "")
		r += ",\"apikey\":"+jstr(a.apikey);
	r += ",\"temperature\":0.1,\"tools\":"+tools+"}";
	return r;
}

# ---------------- tools ----------------

runtool(name, args: string): string
{
	jv: ref JValue;
	if(args != nil && args != ""){
		junk: string;
		(jv, junk) = json->readjson(bufio->aopen(array of byte args));
		if(jv == nil)
			return "error: tool arguments are not valid JSON";
	}
	(rel, err) := cleanpath(jgetstr(jv, "path"));
	if(err != nil)
		return "error: "+err;
	full := "/work";
	if(rel != "")
		full += "/"+rel;
	case name {
	"read" =>
		return toolread(full, jgetint(jv, "offset", 0), jgetint(jv, "limit", 65536));
	"write" =>
		return toolwrite(full, jgetstr(jv, "content"));
	"list" =>
		return toollist(full);
	"stat" =>
		return toolstat(full);
	"remove" =>
		if(sys->remove(full) < 0)
			return "error: "+sys->sprint("%r");
		return "removed "+rel;
	"search" =>
		return toolsearch(full, jgetstr(jv, "pattern"));
	"exec" =>
		return runexec(jgetstr(jv, "cmd"), jgetint(jv, "timeout", 120));
	"edit" =>
		return runedit(full, jgetstr(jv, "old"), jgetstr(jv, "new"), jgetbool(jv, "all", 1));
	* =>
		return "error: unknown tool "+name;
	}
}

cleanpath(p: string): (string, string)
{
	if(p == nil || p == "" || p == ".")
		return ("", nil);
	if(p[0] == '/')
		return ("", "absolute paths are not allowed");
	parts: list of string;
	(nil, toks) := sys->tokenize(p, "/");
	for(; toks != nil; toks = tl toks){
		s := hd toks;
		if(s == "" || s == ".")
			continue;
		if(s == "..")
			return ("", ".. is not allowed");
		parts = s :: parts;
	}
	rev: list of string;
	for(l := parts; l != nil; l = tl l)
		rev = hd l :: rev;
	out := "";
	for(l = rev; l != nil; l = tl l){
		if(out != "")
			out += "/";
		out += hd l;
	}
	return (out, nil);
}

toolread(full: string, off, limit: int): string
{
	fd := sys->open(full, Sys->OREAD);
	if(fd == nil)
		return "error: "+sys->sprint("%r");
	if(off > 0)
		sys->seek(fd, big off, Sys->SEEKSTART);
	if(limit <= 0 || limit > 262144)
		limit = 262144;
	buf := array[limit] of byte;
	n := sys->read(fd, buf, limit);
	if(n < 0)
		return "error: "+sys->sprint("%r");
	s := string buf[0:n];
	if(n == limit){
		more := sys->read(fd, buf, 1);
		if(more > 0)
			s += "\n[truncated at "+string limit+" bytes]\n";
	}
	return s;
}

toolwrite(full, content: string): string
{
	slash := 0;
	for(i := 0; i < len full; i++)
		if(full[i] == '/')
			slash = i;
	dir := full[0:slash];
	if(dir != "" && dir != "/work"){
		e := mkdirs(dir);
		if(e != nil)
			return "error: "+e;
	}
	fd := sys->create(full, Sys->OWRITE|Sys->OTRUNC, 8r644);
	if(fd == nil)
		return "error: "+sys->sprint("%r");
	a := array of byte content;
	tot := 0;
	while(tot < len a){
		n := sys->write(fd, a[tot:], len a - tot);
		if(n <= 0)
			return "error: "+sys->sprint("%r");
		tot += n;
	}
	return "wrote "+string tot+" bytes to "+full[6:];
}

toollist(full: string): string
{
	(d, n) := readdir->init(full, Readdir->NAME);
	if(d == nil){
		if(n < 0)
			return "error: "+sys->sprint("%r");
		return "(empty)\n";
	}
	s := "";
	for(i := 0; i < len d; i++){
		if(d[i].name == "." || d[i].name == "..")
			continue;
		if(d[i].mode & Sys->DMDIR)
			s += d[i].name+"/\n";
		else
			s += d[i].name+"\t"+string d[i].length+"\n";
	}
	if(s == "")
		s = "(empty)\n";
	return s;
}

toolstat(full: string): string
{
	(ok, d) := sys->stat(full);
	if(ok < 0)
		return "error: "+sys->sprint("%r");
	return sys->sprint("%s mode=%uo size=%bd mtime=%d\n", d.name, d.mode, d.length, d.mtime);
}

toolsearch(full, pat: string): string
{
	if(pat == "")
		return "error: empty pattern";
	(ok, d) := sys->stat(full);
	if(ok < 0)
		return "error: "+sys->sprint("%r");
	if(d.mode & Sys->DMDIR)
		return searchdir(full, pat);
	return searchfile(full, pat);
}

searchdir(dir, pat: string): string
{
	(d, n) := readdir->init(dir, Readdir->NAME);
	if(d == nil){
		if(n < 0)
			return "";
		return "";
	}
	s := "";
	for(i := 0; i < len d && len s < 65536; i++){
		nm := d[i].name;
		if(nm == "." || nm == "..")
			continue;
		p := dir+"/"+nm;
		if(d[i].mode & Sys->DMDIR)
			s += searchdir(p, pat);
		else
			s += searchfile(p, pat);
	}
	return s;
}

searchfile(path, pat: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return "";
	b := bufio->fopen(fd, Bufio->OREAD);
	if(b == nil)
		return "";
	s := "";
	ln := 0;
	for(;;){
		line := b.gets('\n');
		if(line == nil)
			break;
		ln++;
		(nil, bb) := str->splitstrl(line, pat);
		if(bb != nil)
			s += path+":"+string ln+": "+chomp(line)+"\n";
		if(len s > 65536)
			break;
	}
	b.close();
	return s;
}

# ---------------- shell and editor ----------------

runexec(cmd: string, timeoutsec: int): string
{
	if(cmd == nil || cmd == "")
		return "error: empty command";
	if(timeoutsec <= 0)
		timeoutsec = 120;
	if(timeoutsec > 3600)
		timeoutsec = 3600;
	if(shmod == nil){
		shmod = load Sh Sh->PATH;
		if(shmod == nil)
			return "error: cannot load "+Sh->PATH;
	}
	pid := sys->pctl(0, nil);
	execseq++;
	op := "/tmp/.exec-"+string pid+"-"+string execseq+".out";
	ep := "/tmp/.exec-"+string pid+"-"+string execseq+".err";
	pidc := chan[1] of int;
	done := chan[1] of string;
	spawn execchild(cmd, op, ep, pidc, done);
	child := <-pidc;
	ctl := sys->open("#p/"+string child+"/ctl", Sys->OWRITE);
	if(child <= 0)
		return "error: cannot start the command";

	tc := chan[1] of int;
	spawn timerproc(timeoutsec*1000, tc);
	st := "";
	timedout := 0;
	alt {
	s := <-done =>
		st = s;
	<-tc =>
		timedout = 1;
	}
	killed := "none";
	if(timedout){
		if(ctl != nil){
			# killtree also kills descendants that changed pgrp.
			if(sys->write(ctl, array of byte "killtree", 8) == 8)
				killed = "killtree";
			else if(sys->write(ctl, array of byte "killgrp", 7) == 7)
				killed = "killgrp";
		}
		grace := chan[1] of int;
		spawn timerproc(3000, grace);
		alt {
		s := <-done =>
			st = s;
		<-grace =>
			st = "killed";
		}
	}
	o := slurp(op);
	e := slurp(ep);
	sys->remove(op);
	sys->remove(ep);
	r := "";
	if(timedout)
		r += "timeout after "+string timeoutsec+"s (process group "+string child+" killed with "+killed+")\n";
	r += "status: ";
	if(st == nil || st == "")
		r += "0";
	else
		r += st;
	r += "\n--- stdout ---\n"+trunc(o, 65536);
	if(e != nil && e != "")
		r += "--- stderr ---\n"+trunc(e, 65536);
	return r;
}

timerproc(ms: int, c: chan of int)
{
	sys->sleep(ms);
	c <-= 1;
}

execchild(cmd, op, ep: string, pidc: chan of int, done: chan of string)
{
	# Private descriptor group first: dup below must not change the
	# agent's own stdout/stderr.
	sys->pctl(Sys->FORKFD, nil);
	# Group leader: the parent kills this pid's group on timeout.
	pid := sys->pctl(Sys->NEWPGRP, nil);
	pidc <-= pid;
	# Open this process's wait before NODEVS.  The agent opens ctl
	# for the same pid when it needs to kill the group.
	wfd := sys->open("#p/"+string pid+"/wait", Sys->OREAD);
	if(wfd == nil){
		done <-= "open #p/"+string pid+"/wait: "+sys->sprint("%r");
		return;
	}
	out := sys->create(op, Sys->OWRITE|Sys->OTRUNC, 8r600);
	err := sys->create(ep, Sys->OWRITE|Sys->OTRUNC, 8r600);
	nul := sys->open("/dev/null", Sys->OREAD);
	if(out == nil || err == nil || nul == nil){
		done <-= "setup: "+sys->sprint("%r");
		return;
	}
	if(sys->dup(out.fd, 1) < 0 || sys->dup(err.fd, 2) < 0 ||
	   sys->dup(nul.fd, 0) < 0){
		done <-= "dup: "+sys->sprint("%r");
		return;
	}
	# The command gets a private copy of the namespace before NODEVS:
	# NODEVS is a property of the namespace group, and the child must not
	# take the agent's own #p away.
	if(sys->pctl(Sys->FORKNS, nil) < 0){
		done <-= "forkns: "+sys->sprint("%r");
		return;
	}
	sys->pctl(Sys->NEWFD, 0 :: 1 :: 2 :: wfd.fd :: nil);
	sys->pctl(Sys->NODEVS, nil);
	if(sys->chdir("/work") < 0){
		done <-= sys->sprint("chdir /work: %r");
		return;
	}
	st: string;
	{
		# The new environment is empty; give the shell a path.  The
		# shell waits for its children through wfd, not /prog.
		st = shmod->systemfd(nil, "path=/dis; "+cmd, wfd);
	} exception e {
	"fail:*" =>
		st = e;
	* =>
		st = "exception";
	}
	done <-= st;
}

trunc(s: string, n: int): string
{
	if(s == nil)
		return "";
	if(len s <= n)
		return s;
	return s[0:n]+"\n[truncated]\n";
}

runedit(full, old, new: string, all: int): string
{
	if(old == nil || old == "")
		return "error: empty old text";
	if(new == nil)
		new = "";
	s := slurp(full);
	if(s == nil)
		return "error: "+sys->sprint("cannot read %s: %r", full);
	(t, n) := replaceall(s, old, new, all);
	if(n == 0)
		return "error: old text not found";
	(ok, d) := sys->stat(full);
	mode := 8r644;
	if(ok >= 0)
		mode = d.mode & 8r777;
	fd := sys->create(full, Sys->OWRITE|Sys->OTRUNC, mode);
	if(fd == nil)
		return "error: "+sys->sprint("%r");
	a := array of byte t;
	w := 0;
	while(w < len a){
		k := sys->write(fd, a[w:], len a - w);
		if(k <= 0)
			return "error: "+sys->sprint("%r");
		w += k;
	}
	return "replaced "+string n+" occurrence(s) in "+full[6:];
}

replaceall(s, old, new: string, all: int): (string, int)
{
	out := "";
	rest := s;
	n := 0;
	for(;;){
		(a, b) := str->splitstrl(rest, old);
		if(b == nil){
			out += a;
			break;
		}
		out += a + new;
		rest = b[len old:];
		n++;
		if(!all){
			out += rest;
			break;
		}
	}
	return (out, n);
}

# ---------------- namespace self test ----------------

selftestone(cfg: ref Cfg)
{
	a := hd cfg.agents;
	if(a.src == nil)
		a.src = "/tmp/agents/selftest-src";
	dir := cfg.state+"/"+a.name;
	root := dir+"/root";
	work := dir+"/work";
	e: string;
	if((e = mkdirs(root+"/work")) != nil || (e = mkdirs(root+"/n/llm")) != nil ||
	   (e = mkdirs(root+"/tmp")) != nil || (e = mkdirs(root+"/dis")) != nil ||
	   (e = mkdirs(root+"/lib")) != nil || (e = mkdirs(root+"/dev")) != nil ||
	   (e = mkdirs(root+"/fd")) != nil || (e = mkdirs(root+"/env")) != nil ||
	   (e = mkdirs(work)) != nil)
		fail(e);
	(oknull, nil) := sys->stat(root+"/dev/null");
	if(oknull < 0)
		sys->create(root+"/dev/null", Sys->OWRITE, 8r666);
	cpdir(a.src, work);
	p := array[2] of ref FD;
	if(sys->pipe(p) < 0)
		fail(sys->sprint("pipe: %r"));
	spawn exporter(p[1], work);
	distool := "/dis";
	libtool := "/lib";
	if(isdir("/n/host/dis"))
		distool = "/n/host/dis";
	if(isdir("/n/host/lib"))
		libtool = "/n/host/lib";
	dp := array[2] of ref FD;
	if(sys->pipe(dp) < 0)
		fail(sys->sprint("pipe: %r"));
	spawn exporter(dp[1], distool);
	lp := array[2] of ref FD;
	if(sys->pipe(lp) < 0)
		fail(sys->sprint("pipe: %r"));
	spawn exporter(lp[1], libtool);
	logfd := sys->create(dir+"/selftest.log", Sys->OWRITE|Sys->OTRUNC, 8r600);
	if(logfd == nil)
		fail(sys->sprint("log: %r"));
	st := ref State(a, dir, root, work, logfd, p[0], nil, dp[0], lp[0]);
	if((e = enter(st)) != nil)
		fail(e);
	sys->print("selftest: namespace root listing:\n");
	(d, nil) := readdir->init("/", Readdir->NAME);
	for(i := 0; d != nil && i < len d; i++)
		sys->print("  /%s\n", d[i].name);
	probe("/net");
	probe("/net/tcp");
	probe("/prog");
	probe("/n/host");
	probe("/dis/sh.dis");
	probe("/lib/ndb/local");
	probe("/work/../../etc/passwd");
	fd := sys->create("/work/PROBE", Sys->OWRITE, 8r644);
	if(fd == nil)
		sys->print("selftest: write /work/PROBE FAILED: %r\n");
	else
		sys->print("selftest: write /work/PROBE ok\n");
	fd = sys->create("/dis/AGENT-WRITE", Sys->OWRITE, 8r644);
	if(fd == nil)
		sys->print("selftest: /dis is read-only: %r\n");
	else
		sys->print("selftest: /dis is writable (kernel MREADONLY not enforced)\n");
	mkdirs("/tmp/mro-src");
	mkdirs("/tmp/mro-mnt");
	writefile("/tmp/mro-src/file", "x\n");
	if(sys->bind("/tmp/mro-src", "/tmp/mro-mnt", Sys->MREPL|Sys->MREADONLY) < 0)
		sys->print("selftest: MREADONLY bind failed: %r\n");
	else {
		fd = sys->open("/tmp/mro-mnt/file", Sys->OWRITE);
		if(fd == nil)
			sys->print("selftest: MREADONLY enforced (write denied)\n");
		else
			sys->print("selftest: MREADONLY not enforced by this kernel\n");
	}
	sys->print("selftest exec: %s\n", runtool("exec", "{\"cmd\":\"echo shell-ok; pwd; ls\"}"));
	sys->print("selftest child #I: %s\n", runtool("exec", "{\"cmd\":\"ls '#I'\"}"));
	sys->print("selftest timeout: %s\n", runtool("exec", "{\"cmd\":\"sleep 5\",\"timeout\":1}"));
	toolwrite("/work/EDIT.txt", "alpha beta alpha\n");
	sys->print("selftest mount walk: %s\n", runtool("exec", "{\"cmd\":\"cd /n/llm; cd ..; pwd\"}"));
	sys->print("selftest edit: %s\n", runtool("edit", "{\"path\":\"EDIT.txt\",\"old\":\"alpha\",\"new\":\"gamma\"}"));
	sys->print("selftest edited: %s\n", toolread("/work/EDIT.txt", 0, 4096));
	sys->print("selftest: done\n");
}

probe(path: string)
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		sys->print("  %-24s denied (%r)\n", path);
	else
		sys->print("  %-24s opened\n", path);
}

# ---------------- files ----------------

isdir(path: string): int
{
	(ok, d) := sys->stat(path);
	return ok >= 0 && (d.mode & Sys->DMDIR) != 0;
}

mkdirs(path: string): string
{
	if(path == "" || path == "/")
		return nil;
	(ok, d) := sys->stat(path);
	if(ok >= 0){
		if(d.mode & Sys->DMDIR)
			return nil;
		return path+" exists and is not a directory";
	}
	i := len path - 1;
	while(i > 0 && path[i] != '/')
		i--;
	if(i > 0){
		e := mkdirs(path[0:i]);
		if(e != nil)
			return e;
	}
	fd := sys->create(path, Sys->OREAD, Sys->DMDIR|8r755);
	if(fd == nil){
		(ok, d) = sys->stat(path);
		if(ok < 0 || (d.mode & Sys->DMDIR) == 0)
			return sys->sprint("create %s: %r", path);
	}
	return nil;
}

cpdir(src, dst: string): string
{
	(ok, d) := sys->stat(src);
	if(ok < 0)
		return sys->sprint("stat %s: %r", src);
	if((d.mode & Sys->DMDIR) == 0)
		return src+" is not a directory";
	(e0) := mkdirs(dst);
	if(e0 != nil)
		return e0;
	(dirs, n) := readdir->init(src, Readdir->NAME);
	if(dirs == nil){
		if(n < 0)
			return sys->sprint("read %s: %r", src);
		return nil;
	}
	for(i := 0; i < len dirs; i++){
		nm := dirs[i].name;
		if(nm == "." || nm == ".." || skipname(nm))
			continue;
		s := src+"/"+nm;
		t := dst+"/"+nm;
		if(dirs[i].mode & Sys->DMDIR){
			e := cpdir(s, t);
			if(e != nil && verbose)
				sys->fprint(stderr, "agent: %s\n", e);
		}else{
			e := cpfile(s, t, dirs[i]);
			if(e != nil && verbose)
				sys->fprint(stderr, "agent: %s\n", e);
		}
	}
	return nil;
}

cpfile(src, dst: string, d: ref Sys->Dir): string
{
	sfd := sys->open(src, Sys->OREAD);
	if(sfd == nil)
		return sys->sprint("open %s: %r", src);
	dfd := sys->create(dst, Sys->OWRITE|Sys->OTRUNC, d.mode & 8r777);
	if(dfd == nil)
		return sys->sprint("create %s: %r", dst);
	if(sys->stream(sfd, dfd, 32768) < 0)
		return sys->sprint("copy %s: %r", src);
	return nil;
}

skipname(n: string): int
{
	(nil, l) := sys->tokenize(cfgexclude, ",");
	for(; l != nil; l = tl l)
		if(n == hd l)
			return 1;
	return 0;
}

manifest(dir, out: string): (string, string)
{
	s, e: string;
	(s, e) = manifestdir(dir, "", "");
	if(e != nil)
		return ("", e);
	fd := sys->create(out, Sys->OWRITE|Sys->OTRUNC, 8r600);
	if(fd == nil)
		return ("", sys->sprint("create %s: %r", out));
	if(sys->write(fd, array of byte s, len s) != len s)
		return ("", sys->sprint("write %s: %r", out));
	return (s, nil);
}

manifestdir(dir, rel, acc: string): (string, string)
{
	(d, n) := readdir->init(dir, Readdir->NAME);
	if(d == nil){
		if(n < 0)
			return (acc, sys->sprint("read %s: %r", dir));
		return (acc, nil);
	}
	for(i := 0; i < len d; i++){
		nm := d[i].name;
		if(nm == "." || nm == "..")
			continue;
		r := nm;
		if(rel != "")
			r = rel+"/"+nm;
		p := dir+"/"+nm;
		if(d[i].mode & Sys->DMDIR){
			e: string;
			(acc, e) = manifestdir(p, r, acc);
			if(e != nil)
				return (acc, e);
		}else{
			acc += sha1file(p)+" "+string d[i].length+" "+r+"\n";
		}
	}
	return (acc, nil);
}

sha1file(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return "????????";
	buf := array[8192] of byte;
	st: ref Keyring->DigestState;
	for(;;){
		n := sys->read(fd, buf, len buf);
		if(n <= 0)
			break;
		st = keyring->sha1(buf, n, nil, st);
	}
	dig := array[Keyring->SHA1dlen] of byte;
	keyring->sha1(nil, 0, dig, st);
	s := "";
	for(i := 0; i < len dig; i++)
		s += sys->sprint("%.2x", int dig[i]);
	return s;
}

slurp(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return nil;
	b := bufio->fopen(fd, Bufio->OREAD);
	if(b == nil)
		return nil;
	s := "";
	buf := array[4096] of byte;
	for(;;){
		n := b.read(buf, len buf);
		if(n <= 0)
			break;
		s += string buf[0:n];
	}
	b.close();
	if(s == "")
		return nil;
	return s;
}

writefile(path, s: string)
{
	fd := sys->create(path, Sys->OWRITE|Sys->OTRUNC, 8r644);
	if(fd != nil)
		sys->write(fd, array of byte s, len s);
}

logf(st: ref State, s: string)
{
	sys->fprint(st.logfd, "%s\n", s);
}

# ---------------- JSON helpers ----------------

jstr(s: string): string
{
	out := "\"";
	for(i := 0; i < len s; i++){
		c := s[i];
		case c {
		'"' => out += "\\\"";
		'\\' => out += "\\\\";
		'\n' => out += "\\n";
		'\r' => out += "\\r";
		'\t' => out += "\\t";
		* =>
			if(c < 16r20)
				out += sys->sprint("\\u%.4x", c);
			else
				out += s[i:i+1];
		}
	}
	return out+"\"";
}

obj(k1, v1, k2, v2: string): string
{
	return "{"+jstr(k1)+":"+jstr(v1)+","+jstr(k2)+":"+jstr(v2)+"}";
}

toolmsg(id, content: string): string
{
	return "{\"role\":\"tool\",\"tool_call_id\":"+jstr(id)+",\"content\":"+jstr(content)+"}";
}

jgetstr(o: ref JValue, k: string): string
{
	if(o == nil)
		return "";
	v := o.get(k);
	if(v == nil)
		return "";
	pick vv := v {
	String =>
		return vv.s;
	* =>
		return "";
	}
}

jgetint(o: ref JValue, k: string, def: int): int
{
	if(o == nil)
		return def;
	v := o.get(k);
	if(v == nil)
		return def;
	pick vv := v {
	Int =>
		return int vv.value;
	Real =>
		return int vv.value;
	* =>
		return def;
	}
}

jgetbool(o: ref JValue, k: string, def: int): int
{
	if(o == nil)
		return def;
	v := o.get(k);
	if(v == nil)
		return def;
	pick vv := v {
	True =>
		return 1;
	False =>
		return 0;
	* =>
		return def;
	}
}

jarray(v: ref JValue): array of ref JValue
{
	if(v == nil)
		return nil;
	pick vv := v {
	Array =>
		return vv.a;
	* =>
		return nil;
	}
}

chomp(s: string): string
{
	(a, nil) := str->splitl(s, "\n\r");
	return a;
}

firstline(s: string): string
{
	(a, nil) := str->splitl(s, "\n");
	return a;
}
