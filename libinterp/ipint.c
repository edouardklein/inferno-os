#include "lib9.h"
#include "kernel.h"

#include "isa.h"

#include "interp.h"

#include "runt.h"

#include "mp.h"
#include "libsec.h"
#include "pool.h"
#include "ipint.h"
#include "raise.h"

#include "ipintsmod.h"

enum
{
	MaxBigBytes = 1024
};

/* infinite precision integer */
struct IPint
{
	IPints_IPint x;
	mpint*	b;
};

Type	*TIPint;
static uchar IPintmap[] = IPints_IPint_map;

#define	MP(x)	checkIPint((x))

void
ipintsmodinit(void)
{
	/* can be called from modinit, Keyring or Crypt */
	if(TIPint == nil)
		TIPint = dtype(freeIPint, sizeof(IPint), IPintmap, sizeof(IPintmap));
	builtinmod("$IPints", IPintsmodtab, IPintsmodlen);
}

//IPints_IPint*
void*
newIPint(mpint* b)
{
	Heap *h;
	IPint *ip;

	if(b == nil)
		error(exHeap);
	h = heap(TIPint);	/* TO DO: caller might lose other values if heap raises error here */
	ip = H2D(IPint*, h);
	ip->b = b;
	return (IPints_IPint*)ip;
}

mpint*
checkIPint(void *a)
{
	IPints_IPint *v;
	IPint *ip;

	v = a;
	ip = (IPint*)v;
	if(ip == H || ip == nil)
		error(exNilref);
	if(D2H(ip)->t != TIPint)
		error(exType);
	return ip->b;	/* non-nil by construction */
}

void
freeIPint(Heap *h, int swept)
{
	IPint *ip;

	USED(swept);
	ip = H2D(IPint*, h);
	if(ip->b)
		mpfree(ip->b);
	freeheap(h, 0);
}

void
IPint_iptob64z(void *fp)
{
	F_IPint_iptob64 *f;
	mpint *b;
	char buf[MaxBigBytes];	/* TO DO: should allocate these */
	uchar *p;
	int n, o;
	void *v;
	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	b = MP(f->i.v);
	n = (b->top+1)*Dbytes;
	p = malloc(n+1);
	if(p == nil)
		error(exHeap);
	n = mptobe(b, p+1, n, nil);
	if(n < 0){
		free(p);
		return;
	}
	p[0] = 0;
	if(n != 0 && (p[1]&0x80)){
		/* force leading 0 byte for compatibility with older representation */
		o = 0;
		n++;
	}else
		o = 1;
	enc64(buf, sizeof(buf), p+o, n);
	retstr(buf, &f->ret.v->v);
	free(p);
}

void
IPint_iptob64(void *fp)
{
	F_IPint_iptob64 *f;
	char buf[MaxBigBytes];
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	mptoa(MP(f->i.v), 64, buf, sizeof(buf));
	retstr(buf, &f->ret.v->v);
}

void
IPint_iptobytes(void *fp)
{
	F_IPint_iptobytes *f;
	uchar buf[MaxBigBytes];
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	/* TO DO: two's complement or have ipmagtobe? */
	f->ret.v->v = mem2array(buf, mptobe(MP(f->i.v), buf, sizeof(buf), nil));	/* for now we'll ignore sign */
}

void
IPint_iptobebytes(void *fp)
{
	F_IPint_iptobebytes *f;
	uchar buf[MaxBigBytes];
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	f->ret.v->v = mem2array(buf, mptobe(MP(f->i.v), buf, sizeof(buf), nil));
}

void
IPint_iptostr(void *fp)
{
	F_IPint_iptostr *f;
	char buf[MaxBigBytes];
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	mptoa(MP(f->i.v), f->base.v, buf, sizeof(buf));
	retstr(buf, &f->ret.v->v);
}

void
ipinttostr(void *ip, int base, char *buf, int buflen)
{
	mptoa(MP(ip), base, buf, buflen);
}

static IPints_IPint*
strtoipint(String *s, int base)
{
	char *p, *q;
	mpint *b;

	p = string2c(s);
	b = strtomp(p, &q, base, nil);
	if(b == nil)
		return H;
	while(*q == '=')
		q++;
	if(q == p || *q != 0){
		mpfree(b);
		return H;
	}
	return newIPint(b);
}

void
IPint_b64toip(void *fp)
{
	F_IPint_b64toip *f;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	f->ret.v->v = strtoipint(f->str.v, 64);
}

void
IPint_bytestoip(void *fp)
{
	F_IPint_bytestoip *f;
	mpint *b;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	if(f->buf.v == H)
		error(exNilref);

	b = betomp(f->buf.v->data, f->buf.v->len, nil);	/* for now we'll ignore sign */
	f->ret.v->v = newIPint(b);
}

void
IPint_bebytestoip(void *fp)
{
	F_IPint_bebytestoip *f;
	mpint *b;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	if(f->mag.v == H)
		error(exNilref);

	b = betomp(f->mag.v->data, f->mag.v->len, nil);
	f->ret.v->v = newIPint(b);
}

void
IPint_strtoip(void *fp)
{
	F_IPint_strtoip *f;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	f->ret.v->v = strtoipint(f->str.v, f->base.v);
}

/* create a random integer */
void
IPint_random(void *fp)
{
	F_IPint_random *f;
	mpint *b;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	release();
	b = mprand(f->nbits.v, genrandom, nil);
	acquire();
	f->ret.v->v = newIPint(b);
}

/* number of bits in number */
void
IPint_bits(void *fp)
{
	F_IPint_bits *f;
	int n;

	f = fp;
	f->ret.v->v = 0;
	if(f->i.v == H)
		return;

	n = mpsignif(MP(f->i.v));
	if(n == 0)
		n = 1;	/* compatibility */
	f->ret.v->v = n;
}

/* create a new IP from an int */
void
IPint_inttoip(void *fp)
{
	F_IPint_inttoip *f;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	f->ret.v->v = newIPint(itomp(f->i.v, nil));
}

void
IPint_iptoint(void *fp)
{
	F_IPint_iptoint *f;

	f = fp;
	f->ret.v->v = 0;
	if(f->i.v == H)
		return;
	f->ret.v->v = mptoi(MP(f->i.v));
}

/* modular exponentiation */
void
IPint_expmod(void *fp)
{
	F_IPint_expmod *f;
	mpint *ret, *mod, *base, *exp;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	base = MP(f->base.v);
	exp = MP(f->exp.v);
	if(f->mod.v != H)
		mod = MP(f->mod.v);
	else
		mod = nil;
	ret = mpnew(0);
	if(ret != nil)
		mpexp(base, exp, mod, ret);
	f->ret.v->v = newIPint(ret);
}

/* multiplicative inverse */
void
IPint_invert(void *fp)
{
	F_IPint_invert *f;
	mpint *ret;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	ret = mpnew(0);
	if(ret != nil)
		mpinvert(MP(f->base.v), MP(f->mod.v), ret);
	f->ret.v->v = newIPint(ret);
}

/* basic math */
void
IPint_add(void *fp)
{
	F_IPint_add *f;
	mpint *i1, *i2, *ret;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpadd(i1, i2, ret);

	f->ret.v->v = newIPint(ret);
}
void
IPint_sub(void *fp)
{
	F_IPint_sub *f;
	mpint *i1, *i2, *ret;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpsub(i1, i2, ret);

	f->ret.v->v = newIPint(ret);
}
void
IPint_mul(void *fp)
{
	F_IPint_mul *f;
	mpint *i1, *i2, *ret;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpmul(i1, i2, ret);

	f->ret.v->v = newIPint(ret);
}
void
IPint_div(void *fp)
{
	F_IPint_div *f;
	mpint *i1, *i2, *quo, *rem;
	void *v;

	f = fp;
	v = f->ret.v->t0.v;
	f->ret.v->t0.v = H;
	destroy(v);
	v = f->ret.v->t1.v;
	f->ret.v->t1.v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	quo = mpnew(0);
	if(quo == nil)
		error(exHeap);
	rem = mpnew(0);
	if(rem == nil){
		mpfree(quo);
		error(exHeap);
	}
	mpdiv(i1, i2, quo, rem);

	f->ret.v->t0.v = newIPint(quo);
	f->ret.v->t1.v = newIPint(rem);
}
void
IPint_mod(void *fp)
{
	F_IPint_mod *f;
	mpint *i1, *i2, *ret;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpmod(i1, i2, ret);

	f->ret.v->v = newIPint(ret);
}
void
IPint_neg(void *fp)
{
	F_IPint_neg *f;
	mpint *ret;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	ret = mpcopy(MP(f->i.v));
	if(ret == nil)
		error(exHeap);
	ret->sign = -ret->sign;

	f->ret.v->v = newIPint(ret);
}

/* copy */
void
IPint_copy(void *fp)
{
	F_IPint_copy *f;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	f->ret.v->v = newIPint(mpcopy(MP(f->i.v)));
}


/* equality */
void
IPint_eq(void *fp)
{
	F_IPint_eq *f;

	f = fp;
	f->ret.v->v = mpcmp(MP(f->i1.v), MP(f->i2.v)) == 0;
}

/* compare */
void
IPint_cmp(void *fp)
{
	F_IPint_eq *f;

	f = fp;
	f->ret.v->v = mpcmp(MP(f->i1.v), MP(f->i2.v));
}

/* shifts */
void
IPint_shl(void *fp)
{
	F_IPint_shl *f;
	mpint *ret, *i;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i = MP(f->i.v);
	ret = mpnew(0);
	if(ret != nil)
		mpleft(i, f->n.v, ret);
	f->ret.v->v = newIPint(ret);
}
void
IPint_shr(void *fp)
{
	F_IPint_shr *f;
	mpint *ret, *i;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i = MP(f->i.v);
	ret = mpnew(0);
	if(ret != nil)
		mpright(i, f->n.v, ret);
	f->ret.v->v = newIPint(ret);
}

/* bits */
void
IPint_and(void *fp)
{
	F_IPint_and *f;
	mpint *ret, *i1, *i2;
	void *v;
print("IPint_and fp 0x%p\n", fp);

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpand(i1, i2, ret);
	f->ret.v->v = newIPint(ret);
}

void
IPint_ori(void *fp)
{
	F_IPint_ori *f;
	mpint *ret, *i1, *i2;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpor(i1, i2, ret);
	f->ret.v->v = newIPint(ret);
}

void
IPint_xor(void *fp)
{
	F_IPint_xor *f;
	mpint *ret, *i1, *i2;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	i2 = MP(f->i2.v);
	ret = mpnew(0);
	if(ret != nil)
		mpxor(i1, i2, ret);
	f->ret.v->v = newIPint(ret);
}

void
IPint_not(void *fp)
{
	F_IPint_not *f;
	mpint *ret, *i1;
	void *v;

	f = fp;
	v = f->ret.v->v;
	f->ret.v->v = H;
	destroy(v);

	i1 = MP(f->i1.v);
	ret = mpnew(0);
	if(ret != nil)
		mpnot(i1, ret);
	f->ret.v->v = newIPint(ret);
}

/*
 * primes
 */

void
IPints_probably_prime(void *fp)
{
	F_IPints_probably_prime *f;

	f = fp;
	release();
	f->ret.v->v = probably_prime(checkIPint(f->n.v), f->nrep.v);
	acquire();
}

void
IPints_genprime(void *fp)
{
	F_IPints_genprime *f;
	mpint *p;
	void *r;

	f = fp;
	r = f->ret.v->v;
	f->ret.v->v = H;
	destroy(r);
	p = mpnew(0);
	release();
	genprime(p, f->nbits.v, f->nrep.v);
	acquire();
	f->ret.v->v = newIPint(p);
}

void
IPints_genstrongprime(void *fp)
{
	F_IPints_genstrongprime *f;
	mpint *p;
	void *r;

	f = fp;
	r = f->ret.v->v;
	f->ret.v->v = H;
	destroy(r);
	p = mpnew(0);
	release();
	genstrongprime(p, f->nbits.v, f->nrep.v);
	acquire();
	f->ret.v->v = newIPint(p);
}

void
IPints_gensafeprime(void *fp)
{
	F_IPints_gensafeprime *f;
	mpint *p, *alpha;
	void *v;

	f = fp;
	v = f->ret.v->t0.v;
	f->ret.v->t0.v = H;
	destroy(v);
	v = f->ret.v->t1.v;
	f->ret.v->t1.v = H;
	destroy(v);

	p = mpnew(0);
	alpha = mpnew(0);
	release();
	gensafeprime(p, alpha, f->nbits.v, f->nrep.v);
	acquire();
	f->ret.v->t0.v = newIPint(p);
	f->ret.v->t1.v = newIPint(alpha);
}

void
IPints_DSAprimes(void *fp)
{
	F_IPints_DSAprimes *f;
	mpint *p, *q;
	Heap *h;
	void *v;

	f = fp;
	v = f->ret.v->t0.v;
	f->ret.v->t0.v = H;
	destroy(v);
	v = f->ret.v->t1.v;
	f->ret.v->t1.v = H;
	destroy(v);
	v = f->ret.v->t2.v;
	f->ret.v->t2.v = H;
	destroy(v);

	h = heaparray(&Tbyte, SHA1dlen);
	f->ret.v->t2.v = H2D(Array*, h);

	p = mpnew(0);
	q = mpnew(0);
	release();
	DSAprimes(q, p, f->ret.v->t2.v->data);
	acquire();
	f->ret.v->t0.v = newIPint(q);
	f->ret.v->t1.v = newIPint(p);
}
