#include "dat.h"
#include "fns.h"
#include "error.h"
#include "interp.h"
#include "isa.h"
#include "runt.h"
#include "kernel.h"

/*
 * here because Sys_FileIO is not public
 */
extern	int	srvf2c(char*, char*, Sys_FileIO*);

/*
 * System types connected to gc
 */
uchar	FDmap[] = Sys_FD_map;
uchar	FileIOmap[] = Sys_FileIO_map;
void	freeFD(Heap*, int);
void	freeFileIO(Heap*, int);
Type*	TFD;
Type*	TFileIO;

static	uchar	rmap[] = Sys_FileIO_read_map;
static	uchar	wmap[] = Sys_FileIO_write_map;
static	Type*	FioTread;
static	Type*	FioTwrite;
static	uchar	dmap[] = Sys_Dir_map;
static	Type*	Tdir;

typedef struct FD FD;
struct FD
{
	Sys_FD	fd;
	Fgrp*	grp;
};

void
sysinit(void)
{
	TFD = dtype(freeFD, sizeof(FD), FDmap, sizeof(FDmap));
	TFileIO = dtype(freeFileIO, Sys_FileIO_size, FileIOmap, sizeof(FileIOmap));

	/* Support for devsrv.c */
	FioTread = dtype(freeheap, Sys_FileIO_read_size, rmap, sizeof(rmap));
	FioTwrite = dtype(freeheap, Sys_FileIO_write_size, wmap, sizeof(wmap));

	/* Support for dirread */
	Tdir = dtype(freeheap, Sys_Dir_size, dmap, sizeof(dmap));
}

void
freeFD(Heap *h, int swept)
{
	FD *handle;

	USED(swept);

	handle = H2D(FD*, h);

	release();
	if(handle->fd.fd.v >= 0)
		kfgrpclose(handle->grp, handle->fd.fd.v);
	closefgrp(handle->grp);
	acquire();
}

void
freeFileIO(Heap *h, int swept)
{
	Sys_FileIO *fio;

	if(swept)
		return;

	fio = H2D(Sys_FileIO*, h);
	destroy(fio->read.v);
	destroy(fio->write.v);
}

Sys_FD*
mkfd(int fd)
{
	Heap *h;
	Fgrp *fg;
	FD *handle;

	h = heap(TFD);
	handle = H2D(FD*, h);
	handle->fd.fd.v = fd;
	fg = up->env->fgrp;
	handle->grp = fg;
	incref(&fg->r);
	return (Sys_FD*)handle;
}
#define fdchk(x)	((x) == (Sys_FD*)H ? -1 : (x)->fd.v)

void
seterror(char *err, ...)
{
	char *estr;
	va_list arg;

	estr = up->env->errstr;
	va_start(arg, err);
	vseprint(estr, estr+ERRMAX, err, arg);
	va_end(arg);
}

char*
syserr(char *s, char *es, Prog *p)
{
	Osenv *o;

	o = p->osenv;
	kstrcpy(s, o->errstr, es - s);
	return s + strlen(s);
}

void
Sys_millisec(void *fp)
{
	F_Sys_millisec *f;

	f = fp;
	f->ret.v->v = osmillisec();
}

void
Sys_open(void *fp)
{
	int fd;
	F_Sys_open *f;

	f = fp;
	destroy(f->ret.v->v);
	f->ret.v->v = H;
	release();
	fd = kopen(string2c(f->s.v), f->mode.v);
	acquire();
	if(fd == -1)
		return;

	f->ret.v->v = mkfd(fd);
}

typedef MPTR(Sys_FD*) FDPTR;

void
Sys_pipe(void *fp)
{
	Array *a;
	int fd[2];
	FDPTR *sfd;
	F_Sys_pipe *f;

	f = fp;
	f->ret.v->v = -1;

	a = f->fds.v;
	if(a->len < 2)
		return;
	if(kpipe(fd) < 0)
		return;

	sfd = (FDPTR*)a->data;
	destroy(sfd[0].v);
	destroy(sfd[1].v);
	sfd[0].v = H;
	sfd[1].v = H;
	sfd[0].v = mkfd(fd[0]);
	sfd[1].v = mkfd(fd[1]);
	f->ret.v->v = 0;
}

void
Sys_fildes(void *fp)
{
	F_Sys_fildes *f;
	int fd;

	f = fp;
	destroy(f->ret.v->v);
	f->ret.v->v = H;
	release();
	fd = kdup(f->fd.v, -1);
	acquire();
	if(fd == -1)
		return;
	f->ret.v->v = mkfd(fd);
}

void
Sys_dup(void *fp)
{
	F_Sys_dup *f;

	f = fp;
	release();
	f->ret.v->v = kdup(f->old.v, f->new.v);	
	acquire();
}

void
Sys_create(void *fp)
{
	int fd;
	F_Sys_create *f;

	f = fp;
	destroy(f->ret.v->v);
	f->ret.v->v = H;
	release();
	fd = kcreate(string2c(f->s.v), f->mode.v, f->perm.v);
	acquire();
	if(fd == -1)
		return;

	f->ret.v->v = mkfd(fd);
}

void
Sys_remove(void *fp)
{
	F_Sys_remove *f;

	f = fp;
	release();
	f->ret.v->v = kremove(string2c(f->s.v));
	acquire();
}

void
Sys_seek(void *fp)
{
	F_Sys_seek *f;

	f = fp;
	release();
	f->ret.v->v = kseek(fdchk(f->fd.v), f->off.v, f->start.v);
	acquire();
}

void
Sys_unmount(void *fp)
{
	F_Sys_unmount *f;

	f = fp;
	release();
	f->ret.v->v = kunmount(string2c(f->s1.v), string2c(f->s2.v));
	acquire();
}

void
Sys_read(void *fp)
{
	int n;
	F_Sys_read *f;

	f = fp;
	n = f->n.v;
	if(f->buf.v == (Array*)H || n < 0) {
		f->ret.v->v = 0;
		return;		
	}
	if(n > f->buf.v->len)
		n = f->buf.v->len;

	release();
	f->ret.v->v = kread(fdchk(f->fd.v), f->buf.v->data, n);
	acquire();
}

void
Sys_readn(void *fp)
{
	int fd, m, n, t;
	F_Sys_readn *f;

	f = fp;
	n = f->n.v;
	if(f->buf.v == (Array*)H || n < 0) {
		f->ret.v->v = 0;
		return;		
	}
	if(n > f->buf.v->len)
		n = f->buf.v->len;
	fd = fdchk(f->fd.v);

	release();
	for(t = 0; t < n; t += m){
		m = kread(fd, (char*)f->buf.v->data+t, n-t);
		if(m <= 0){
			if(t == 0)
				t = m;
			break;
		}
	}
	f->ret.v->v = t;
	acquire();
}

void
Sys_pread(void *fp)
{
	int n;
	F_Sys_pread *f;

	f = fp;
	n = f->n.v;
	if(f->buf.v == (Array*)H || n < 0) {
		f->ret.v->v = 0;
		return;		
	}
	if(n > f->buf.v->len)
		n = f->buf.v->len;

	release();
	f->ret.v->v = kpread(fdchk(f->fd.v), f->buf.v->data, n, f->off.v);
	acquire();
}

void
Sys_chdir(void *fp)
{
	F_Sys_chdir *f;

	f = fp;
	release();
	f->ret.v->v = kchdir(string2c(f->path.v));
	acquire();
}

void
Sys_write(void *fp)
{
	int n;
	F_Sys_write *f;

	f = fp;
	n = f->n.v;
	if(f->buf.v == (Array*)H || n < 0) {
		f->ret.v->v = 0;
		return;		
	}
	if(n > f->buf.v->len)
		n = f->buf.v->len;

	release();
	f->ret.v->v = kwrite(fdchk(f->fd.v), f->buf.v->data, n);
	acquire();
}

void
Sys_pwrite(void *fp)
{
	int n;
	F_Sys_pwrite *f;

	f = fp;
	n = f->n.v;
	if(f->buf.v == (Array*)H || n < 0) {
		f->ret.v->v = 0;
		return;		
	}
	if(n > f->buf.v->len)
		n = f->buf.v->len;

	release();
	f->ret.v->v = kpwrite(fdchk(f->fd.v), f->buf.v->data, n, f->off.v);
	acquire();
}

static void
unpackdir(Dir *d, Sys_Dir *sd)
{
	retstr(d->name, &sd->name.v);
	retstr(d->uid, &sd->uid.v);
	retstr(d->gid, &sd->gid.v);
	retstr(d->muid, &sd->muid.v);
	sd->qid.path.v = d->qid.path;
	sd->qid.vers.v = d->qid.vers;
	sd->qid.qtype.v = d->qid.type;
	sd->mode.v = d->mode;
	sd->atime.v = d->atime;
	sd->mtime.v = d->mtime;
	sd->length.v = d->length;
	sd->dtype.v = d->type;
	sd->dev.v = d->dev;
}

static Dir*
packdir(Sys_Dir *sd)
{
	char *nm[4], *p;
	int i, n;
	Dir *d;

	nm[0] = string2c(sd->name.v);
	nm[1] = string2c(sd->uid.v);
	nm[2] = string2c(sd->gid.v);
	nm[3] = string2c(sd->muid.v);
	n = 0;
	for(i=0; i<4; i++)
		n += strlen(nm[i])+1;
	d = smalloc(sizeof(*d)+n);
	p = (char*)d+sizeof(*d);
	for(i=0; i<4; i++){
		n = strlen(nm[i])+1;
		memmove(p, nm[i], n);
		nm[i] = p;
		p += n;
	}
	d->name = nm[0];
	d->uid = nm[1];
	d->gid = nm[2];
	d->muid = nm[3];
	d->qid.path = sd->qid.path.v;
	d->qid.vers = sd->qid.vers.v;
	d->qid.type = sd->qid.qtype.v;
	d->mode = sd->mode.v;
	d->atime = sd->atime.v;
	d->mtime = sd->mtime.v;
	d->length = sd->length.v;
	d->type = sd->dtype.v;
	d->dev = sd->dev.v;
	return d;
}

void
Sys_fstat(void *fp)
{
	Dir *d;
	F_Sys_fstat *f;

	f = fp;
	f->ret.v->t0.v = -1;
	release();
	d = kdirfstat(fdchk(f->fd.v));
	acquire();
	if(d == nil)
		return;
	if(waserror() == 0){
		unpackdir(d, &f->ret.v->t1);
		f->ret.v->t0.v = 0;
		poperror();
	}
	free(d);
}

void
Sys_stat(void *fp)
{
	Dir *d;
	F_Sys_stat *f;

	f = fp;
	f->ret.v->t0.v = -1;
	release();
	d = kdirstat(string2c(f->s.v));
	acquire();
	if(d == nil)
		return;
	if(waserror() == 0){
		unpackdir(d, &f->ret.v->t1);
		f->ret.v->t0.v = 0;
		poperror();
	}
	free(d);
}

void
Sys_fd2path(void *fp)
{
	F_Sys_fd2path *f;
	char *s;
	void *r;

	f = fp;
	r = f->ret.v->v;
	f->ret.v->v = H;
	destroy(r);
	release();
	s = kfd2path(fdchk(f->fd.v));
	acquire();
	if(waserror() == 0){
		retstr(s, &f->ret.v->v);
		poperror();
	}
	free(s);
}

void
Sys_mount(void *fp)
{
	F_Sys_mount *f;

	f = fp;
	release();
	f->ret.v->v = kmount(fdchk(f->fd.v), fdchk(f->afd.v), string2c(f->on.v), f->flags.v, string2c(f->spec.v));
	acquire();
}

void
Sys_bind(void *fp)
{
	F_Sys_bind *f;

	f = fp;
	release();
	f->ret.v->v = kbind(string2c(f->s.v), string2c(f->on.v), f->flags.v);
	acquire();
}

void
Sys_wstat(void *fp)
{
	Dir *d;
	F_Sys_wstat *f;

	f = fp;
	d = packdir(&f->d);
	release();
	f->ret.v->v = kdirwstat(string2c(f->s.v), d);
	acquire();
	free(d);
}

void
Sys_fwstat(void *fp)
{
	Dir *d;
	F_Sys_fwstat *f;

	f = fp;
	d = packdir(&f->d);
	release();
	f->ret.v->v = kdirfwstat(fdchk(f->fd.v), d);
	acquire();
	free(d);
}

void
Sys_print(void *fp)
{
	int n;
	Prog *p;
	Chan *c;
	char buf[1024], *b = buf;
	F_Sys_print *f;
	f = fp;
	c = up->env->fgrp->fd[1];
	if(c == nil)
		return;
	p = currun();

	release();
	n = xprint(p, f, &f->vargs, f->s.v, buf, sizeof(buf));
	if (n >= sizeof(buf)-UTFmax-2)
		n = bigxprint(p, f, &f->vargs, f->s.v, &b, sizeof(buf));
	f->ret.v->v = kwrite(1, b, n);
	if (b != buf)
		free(b);
	acquire();
}

void
Sys_fprint(void *fp)
{
	int n;
	Prog *p;
	char buf[1024], *b = buf;
	F_Sys_fprint *f;

	f = fp;
	p = currun();
	release();
	n = xprint(p, f, &f->vargs.v, f->s.v, buf, sizeof(buf));
	if (n >= sizeof(buf)-UTFmax-2)
		n = bigxprint(p, f, &f->vargs.v, f->s.v, &b, sizeof(buf));
	f->ret.v->v = kwrite(fdchk(f->fd.v), b, n);
	if (b != buf)
		free(b);
	acquire();
}

void
Sys_werrstr(void *fp)
{
	F_Sys_werrstr *f;

	f = fp;
	f->ret.v->v = 0;
	kstrcpy(up->env->errstr, string2c(f->s.v), ERRMAX);
}

void
Sys_dial(void *fp)
{
	int cfd;
	char dir[NETPATHLEN], *a, *l;
	F_Sys_dial *f;

	f = fp;
	a = string2c(f->addr.v);
	l = string2c(f->local.v);
	release();
	f->ret.v->t0.v = kdial(a, l, dir, &cfd);
	acquire();
	destroy(f->ret.v->t1.dfd.v);
	f->ret.v->t1.dfd.v = H;
	destroy(f->ret.v->t1.cfd.v);
	f->ret.v->t1.cfd.v = H;
	if(f->ret.v->t0.v == -1)
		return;

	f->ret.v->t1.dfd.v = mkfd(f->ret.v->t0.v);
	f->ret.v->t0.v = 0;
	f->ret.v->t1.cfd.v = mkfd(cfd);
	retstr(dir, &f->ret.v->t1.dir.v);
}

void
Sys_announce(void *fp)
{
	char dir[NETPATHLEN], *a;
	F_Sys_announce *f;

	f = fp;
	a = string2c(f->addr.v);
	release();
	f->ret.v->t0.v = kannounce(a, dir);
	acquire();
	destroy(f->ret.v->t1.dfd.v);
	f->ret.v->t1.dfd.v = H;
	destroy(f->ret.v->t1.cfd.v);
	f->ret.v->t1.cfd.v = H;
	if(f->ret.v->t0.v == -1)
		return;

	f->ret.v->t1.cfd.v = mkfd(f->ret.v->t0.v);
	f->ret.v->t0.v = 0;
	retstr(dir, &f->ret.v->t1.dir.v);
}

void
Sys_listen(void *fp)
{
	F_Sys_listen *f;
	char dir[NETPATHLEN], *d;

	f = fp;
	d = string2c(f->c.dir.v);
	release();
	f->ret.v->t0.v = klisten(d, dir);
	acquire();

	destroy(f->ret.v->t1.dfd.v);
	f->ret.v->t1.dfd.v = H;
	destroy(f->ret.v->t1.cfd.v);
	f->ret.v->t1.cfd.v = H;
	if(f->ret.v->t0.v == -1)
		return;

	f->ret.v->t1.cfd.v = mkfd(f->ret.v->t0.v);
	f->ret.v->t0.v = 0;
	retstr(dir, &f->ret.v->t1.dir.v);
}

void
Sys_sleep(void *fp)
{
	F_Sys_sleep *f;

	f = fp;
	release();
	if(f->period.v > 0){
		if(waserror()){
			acquire();
			error("");
		}
		osenter();
		f->ret.v->v = limbosleep(f->period.v);
		osleave();
		poperror();
	}
	acquire();
}

void
Sys_stream(void *fp)
{
	Prog *p;
	uchar *buf;
	int src, dst;
	F_Sys_stream *f;
	int nbytes, t, n;

	f = fp;
	buf = malloc(f->bufsiz.v);
	if(buf == nil) {
		kwerrstr(Enomem);
		f->ret.v->v = -1;
		return;
	}

	src = fdchk(f->src.v);
	dst = fdchk(f->dst.v);

	p = currun();

	release();
	t = 0;
	nbytes = 0;
	while(p->kill == nil) {
		n = kread(src, buf+t, f->bufsiz.v-t);
		if(n <= 0)
			break;
		t += n;
		if(t >= f->bufsiz.v) {
			if(kwrite(dst, buf, t) != t) {
				t = 0;
				break;
			}

			nbytes += t;
			t = 0;
		}
	}
	if(t != 0) {
		kwrite(dst, buf, t);
		nbytes += t;
	}
	acquire();
	free(buf);
	f->ret.v->v = nbytes;
}

void
Sys_export(void *fp)
{
	F_Sys_export *f;

	f = fp;
	release();
	f->ret.v->v = export(fdchk(f->c.v), string2c(f->dir.v), f->flag.v&Sys_EXPASYNC);
	acquire();
}

void
Sys_file2chan(void *fp)
{
	int r;
	Heap *h;
	Channel *c;
	Sys_FileIO *fio;
	F_Sys_file2chan *f;
	void *sv;

	h = heap(TFileIO);

	fio = H2D(Sys_FileIO*, h);

	c = cnewc(FioTread, movtmp, 16);
	fio->read.v = c;

	c = cnewc(FioTwrite, movtmp, 16);
	fio->write.v = c;

	f = fp;
	sv = f->ret.v->v;
	f->ret.v->v = fio;
	destroy(sv);

	release();
	r = srvf2c(string2c(f->dir.v), string2c(f->file.v), fio);
	acquire();
	if(r == -1) {
		f->ret.v->v = H;
		destroy(fio);
	}
}

enum
{
	/* the following pctl calls can block and must release the virtual machine */
	BlockingPctl=	Sys_NEWFD|Sys_FORKFD|Sys_NEWNS|Sys_FORKNS|Sys_NEWENV|Sys_FORKENV
};

void
Sys_pctl(void *fp)
{
	int fd;
	Prog *p;
	List *l;
	Chan *c;
	volatile struct {Pgrp *np;} np;
	Pgrp *opg;
	Chan *dot;
	Osenv *o;
	F_Sys_pctl *f;
	Fgrp *fg, *ofg, *nfg;
	volatile struct {Egrp *ne;} ne;
	Egrp *oe;

	f = fp;

	p = currun();
	if(f->flags.v & BlockingPctl)
		release();

	np.np = nil;
	ne.ne = nil;
	if(waserror()) {
		closepgrp(np.np);
		closeegrp(ne.ne);
		if(f->flags.v & BlockingPctl)
			acquire();
		f->ret.v->v = -1;
		return;
	}

	o = p->osenv;
	if(f->flags.v & Sys_NEWFD) {
		ofg = o->fgrp;
		nfg = newfgrp(ofg);
		lock(&ofg->l);
		/* file descriptors to preserve */
		for(l = f->movefd.v; l != H; l = l->tail) {
			fd = *(int*)l->data;
			if(fd >= 0 && fd <= ofg->maxfd) {
				c = ofg->fd[fd];
				if(c != nil && fd < nfg->nfd && nfg->fd[fd] == nil) {
					incref(&c->r);
					nfg->fd[fd] = c;
					if(nfg->maxfd < fd)
						nfg->maxfd = fd;
				}
			}
		}
		unlock(&ofg->l);
		o->fgrp = nfg;
		closefgrp(ofg);
	}
	else
	if(f->flags.v & Sys_FORKFD) {
		ofg = o->fgrp;
		fg = dupfgrp(ofg);
		/* file descriptors to close */
		for(l = f->movefd.v; l != H; l = l->tail)
			kclose(*(int*)l->data);
		o->fgrp = fg;
		closefgrp(ofg);
	}

	if(f->flags.v & Sys_NEWNS) {
		np.np = newpgrp();
		dot = o->pgrp->dot;
		np.np->dot = cclone(dot);
		np.np->slash = cclone(dot);
		cnameclose(np.np->slash->name);
		np.np->slash->name = newcname("/");
		np.np->nodevs = o->pgrp->nodevs;
		opg = o->pgrp;
		o->pgrp = np.np;
		np.np = nil;
		closepgrp(opg);
	}
	else
	if(f->flags.v & Sys_FORKNS) {
		np.np = newpgrp();
		pgrpcpy(np.np, o->pgrp);
		opg = o->pgrp;
		o->pgrp = np.np;
		np.np = nil;
		closepgrp(opg);
	}

	if(f->flags.v & Sys_NEWENV) {
		oe = o->egrp;
		o->egrp = newegrp();
		closeegrp(oe);
	}
	else
	if(f->flags.v & Sys_FORKENV) {
		ne.ne = newegrp();
		egrpcpy(ne.ne, o->egrp);
		oe = o->egrp;
		o->egrp = ne.ne;
		ne.ne = nil;
		closeegrp(oe);
	}

	if(f->flags.v & Sys_NEWPGRP)
		newgrp(p);

	if(f->flags.v & Sys_NODEVS)
		o->pgrp->nodevs = 1;

	poperror();

	if(f->flags.v & BlockingPctl)
		acquire();

	f->ret.v->v = p->pid;
}

void
Sys_dirread(void *fp)
{

	Dir *b;
	int i, n;
	Heap *h;
	uchar *d;
	void *r;
	F_Sys_dirread *f;

	f = fp;
	f->ret.v->t0.v = -1;
	r = f->ret.v->t1.v;
	f->ret.v->t1.v = H;
	destroy(r);
	release();
	n = kdirread(fdchk(f->fd.v), &b);
	acquire();
	if(n <= 0) {
		f->ret.v->t0.v = n;
		free(b);
		return;
	}
	if(waserror()){
		free(b);
		return;
	}
	h = heaparray(Tdir, n);
	poperror();
	d = H2D(Array*, h)->data;
	for(i = 0; i < n; i++) {
		unpackdir(b+i, (Sys_Dir*)d);
		d += Sys_Dir_size;
	}
	f->ret.v->t0.v = n;
	f->ret.v->t1.v = H2D(Array*, h);
	free(b);
}

void
Sys_fauth(void *fp)
{
	int fd;
	F_Sys_fauth *f;
	void *r;

	f = fp;
	r = f->ret.v->v;
	f->ret.v->v = H;
	destroy(r);
	release();
	fd = kfauth(fdchk(f->fd.v), string2c(f->aname.v));
	acquire();
	if(fd >= 0)
		f->ret.v->v = mkfd(fd);
}

void
Sys_fversion(void *fp)
{
	void *r;
	F_Sys_fversion *f;
	int n;
	char buf[20], *s;

	f = fp;
	f->ret.v->t0.v = -1;
	r = f->ret.v->t1.v;
	f->ret.v->t1.v = H;
	destroy(r);
	s = string2c(f->version.v);
	n = strlen(s);
	if(n >= sizeof(buf)-1)
		n = sizeof(buf)-1;
	memmove(buf, s, n);
	buf[n] = 0;
	release();
	n = kfversion(fdchk(f->fd.v), f->msize.v, buf, sizeof(buf));
	acquire();
	if(n >= 0){
		f->ret.v->t0.v = f->msize.v;
		retnstr(buf, n, &f->ret.v->t1.v);
	}
}

void
Sys_iounit(void *fp)
{
	F_Sys_iounit *f;

	f = fp;
	release();
	f->ret.v->v = kiounit(fdchk(f->fd.v));
	acquire();
}

void
ccom(Progq **cl, Prog *p)
{
	volatile struct {Progq **cl;} vcl;

	cqadd(cl, p);
	vcl.cl = cl;
	if(waserror()) {
		if(p->ptr != nil) {	/* no killcomm */
			cqdelp(vcl.cl, p);
			p->ptr = nil;
		}
		nexterror();
	}
	cblock(p);
	poperror();
}

void
crecv(Channel *c, void *ip)
{
	Prog *p;
	REG rsav;

	if(c->send->prog == nil && c->size == 0) {
		p = currun();
		p->ptr = ip;
		ccom(&c->recv, p);
		return;
	}

	rsav = R;
	R.s = &c;
	R.d = ip;
	irecv();
	R = rsav;
}

void
csend(Channel *c, void *ip)
{
 	Prog *p;
	REG rsav;

	if(c->recv->prog == nil && (c->buf == H || c->size == c->buf->len)) {
		p = currun();
		p->ptr = ip;
		ccom(&c->send, p);
		return;
	}

	rsav = R;
	R.s = ip;
	R.d = &c;
	isend();
	R = rsav;
}
