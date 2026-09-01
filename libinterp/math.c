#include "lib9.h"

#include "interp.h"

#include "isa.h"

#include "runt.h"

#include "raise.h"
#include "mathi.h"
#include "mathmod.h"

static union
{
	double x;
	uvlong u;
} bits64;

static union{
	float x;
	unsigned int u;
} bits32;

void
mathmodinit(void)
{
	builtinmod("$Math", Mathmodtab, Mathmodlen);
	fmtinstall('g', gfltconv);
	fmtinstall('G', gfltconv);
	fmtinstall('e', gfltconv);
	/* fmtinstall('E', gfltconv); */	/* avoid clash with ether address */
	fmtinstall(0x00c9, gfltconv);	/* L'É' */
	fmtinstall('f', gfltconv);
}

void
Math_import_int(void *fp)
{
	F_Math_import_int *f;
	int i, n;
	unsigned int u;
	unsigned char *bp;
	int *x;

	f = fp;
	n = f->x.v->len;
	if(f->b.v->len!=4*n)
		error(exMathia);
	bp = (unsigned char *)(f->b.v->data);
	x = (int*)(f->x.v->data);
	for(i=0; i<n; i++){
		u = *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		x[i] = u;
	}
}

void
Math_import_real32(void *fp)
{
	F_Math_import_int *f;
	int i, n;
	unsigned int u;
	unsigned char *bp;
	double *x;

	f = fp;
	n = f->x.v->len;
	if(f->b.v->len!=4*n)
		error(exMathia);
	bp = (unsigned char *)(f->b.v->data);
	x = (double*)(f->x.v->data);
	for(i=0; i<n; i++){
		u = *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		bits32.u = u;
		x[i] = bits32.x;
	}
}

void
Math_import_real(void *fp)
{
	F_Math_import_int *f;
	int i, n;
	uvlong u;
	unsigned char *bp;
	double *x;

	f = fp;
	n = f->x.v->len;
	if(f->b.v->len!=8*n)
		error(exMathia);
	bp = f->b.v->data;
	x = (double*)(f->x.v->data);
	for(i=0; i<n; i++){
		u = *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		u = (u<<8) | *bp++;
		bits64.u = u;
		x[i] = bits64.x;
	}
}

void
Math_export_int(void *fp)
{
	F_Math_export_int *f;
	int i, n;
	unsigned int u;
	unsigned char *bp;
	int *x;

	f = fp;
	n = f->x.v->len;
	if(f->b.v->len!=4*n)
		error(exMathia);
	bp = (unsigned char *)(f->b.v->data);
	x = (int*)(f->x.v->data);
	for(i=0; i<n; i++){
		u = x[i];
		*bp++ = u>>24;
		*bp++ = u>>16;
		*bp++ = u>>8;
		*bp++ = u;
	}
}

void
Math_export_real32(void *fp)
{
	F_Math_export_int *f;
	int i, n;
	unsigned int u;
	unsigned char *bp;
	double *x;

	f = fp;
	n = f->x.v->len;
	if(f->b.v->len!=4*n)
		error(exMathia);
	bp = (unsigned char *)(f->b.v->data);
	x = (double*)(f->x.v->data);
	for(i=0; i<n; i++){
		bits32.x = x[i];
		u = bits32.u;
		*bp++ = u>>24;
		*bp++ = u>>16;
		*bp++ = u>>8;
		*bp++ = u;
	}
}

void
Math_export_real(void *fp)
{
	F_Math_export_int *f;
	int i, n;
	uvlong u;
	unsigned char *bp;
	double *x;

	f = fp;
	n = f->x.v->len;
	if(f->b.v->len!=8*n)
		error(exMathia);
	bp = (unsigned char *)(f->b.v->data);
	x = (double*)(f->x.v->data);
	for(i=0; i<n; i++){
		bits64.x = x[i];
		u = bits64.u;
		*bp++ = u>>56;
		*bp++ = u>>48;
		*bp++ = u>>40;
		*bp++ = u>>32;
		*bp++ = u>>24;
		*bp++ = u>>16;
		*bp++ = u>>8;
		*bp++ = u;
	}
}


void
Math_bits32real(void *fp)
{
	F_Math_bits32real *f;

	f = fp;
	bits32.u = f->b.v;
	f->ret.v->v = bits32.x;
}

void
Math_bits64real(void *fp)
{
	F_Math_bits64real *f;

	f = fp;
	bits64.u = f->b.v;
	f->ret.v->v = bits64.x;
}

void
Math_realbits32(void *fp)
{
	F_Math_realbits32 *f;

	f = fp;
	bits32.x = f->x.v;
	f->ret.v->v = bits32.u;
}

void
Math_realbits64(void *fp)
{
	F_Math_realbits64 *f;

	f = fp;
	bits64.x = f->x.v;
	f->ret.v->v = bits64.u;
}


void
Math_getFPcontrol(void *fp)
{
	F_Math_getFPcontrol *f;

	f = fp;

	f->ret.v->v = getFPcontrol();
}

void
Math_getFPstatus(void *fp)
{
	F_Math_getFPstatus *f;

	f = fp;

	f->ret.v->v = getFPstatus();
}

void
Math_finite(void *fp)
{
	F_Math_finite *f;

	f = fp;

	f->ret.v->v = finite(f->x.v);
}

void
Math_ilogb(void *fp)
{
	F_Math_ilogb *f;

	f = fp;

	f->ret.v->v = ilogb(f->x.v);
}

void
Math_isnan(void *fp)
{
	F_Math_isnan *f;

	f = fp;

	f->ret.v->v = isNaN(f->x.v);
}

void
Math_acos(void *fp)
{
	F_Math_acos *f;

	f = fp;

	f->ret.v->v = __ieee754_acos(f->x.v);
}

void
Math_acosh(void *fp)
{
	F_Math_acosh *f;

	f = fp;

	f->ret.v->v = __ieee754_acosh(f->x.v);
}

void
Math_asin(void *fp)
{
	F_Math_asin *f;

	f = fp;

	f->ret.v->v = __ieee754_asin(f->x.v);
}

void
Math_asinh(void *fp)
{
	F_Math_asinh *f;

	f = fp;

	f->ret.v->v = asinh(f->x.v);
}

void
Math_atan(void *fp)
{
	F_Math_atan *f;

	f = fp;

	f->ret.v->v = atan(f->x.v);
}

void
Math_atanh(void *fp)
{
	F_Math_atanh *f;

	f = fp;

	f->ret.v->v = __ieee754_atanh(f->x.v);
}

void
Math_cbrt(void *fp)
{
	F_Math_cbrt *f;

	f = fp;

	f->ret.v->v = cbrt(f->x.v);
}

void
Math_ceil(void *fp)
{
	F_Math_ceil *f;

	f = fp;

	f->ret.v->v = ceil(f->x.v);
}

void
Math_cos(void *fp)
{
	F_Math_cos *f;

	f = fp;

	f->ret.v->v = cos(f->x.v);
}

void
Math_cosh(void *fp)
{
	F_Math_cosh *f;

	f = fp;

	f->ret.v->v = __ieee754_cosh(f->x.v);
}

void
Math_erf(void *fp)
{
	F_Math_erf *f;

	f = fp;

	f->ret.v->v = erf(f->x.v);
}

void
Math_erfc(void *fp)
{
	F_Math_erfc *f;

	f = fp;

	f->ret.v->v = erfc(f->x.v);
}

void
Math_exp(void *fp)
{
	F_Math_exp *f;

	f = fp;

	f->ret.v->v = __ieee754_exp(f->x.v);
}

void
Math_expm1(void *fp)
{
	F_Math_expm1 *f;

	f = fp;

	f->ret.v->v = expm1(f->x.v);
}

void
Math_fabs(void *fp)
{
	F_Math_fabs *f;

	f = fp;

	f->ret.v->v = fabs(f->x.v);
}

void
Math_floor(void *fp)
{
	F_Math_floor *f;

	f = fp;

	f->ret.v->v = floor(f->x.v);
}

void
Math_j0(void *fp)
{
	F_Math_j0 *f;

	f = fp;

	f->ret.v->v = __ieee754_j0(f->x.v);
}

void
Math_j1(void *fp)
{
	F_Math_j1 *f;

	f = fp;

	f->ret.v->v = __ieee754_j1(f->x.v);
}

void
Math_log(void *fp)
{
	F_Math_log *f;

	f = fp;

	f->ret.v->v = __ieee754_log(f->x.v);
}

void
Math_log10(void *fp)
{
	F_Math_log10 *f;

	f = fp;

	f->ret.v->v = __ieee754_log10(f->x.v);
}

void
Math_log1p(void *fp)
{
	F_Math_log1p *f;

	f = fp;

	f->ret.v->v = log1p(f->x.v);
}

void
Math_rint(void *fp)
{
	F_Math_rint *f;

	f = fp;

	f->ret.v->v = rint(f->x.v);
}

void
Math_sin(void *fp)
{
	F_Math_sin *f;

	f = fp;

	f->ret.v->v = sin(f->x.v);
}

void
Math_sinh(void *fp)
{
	F_Math_sinh *f;

	f = fp;

	f->ret.v->v = __ieee754_sinh(f->x.v);
}

void
Math_sqrt(void *fp)
{
	F_Math_sqrt *f;

	f = fp;

	f->ret.v->v = __ieee754_sqrt(f->x.v);
}

void
Math_tan(void *fp)
{
	F_Math_tan *f;

	f = fp;

	f->ret.v->v = tan(f->x.v);
}

void
Math_tanh(void *fp)
{
	F_Math_tanh *f;

	f = fp;

	f->ret.v->v = tanh(f->x.v);
}

void
Math_y0(void *fp)
{
	F_Math_y0 *f;

	f = fp;

	f->ret.v->v = __ieee754_y0(f->x.v);
}

void
Math_y1(void *fp)
{
	F_Math_y1 *f;

	f = fp;

	f->ret.v->v = __ieee754_y1(f->x.v);
}

void
Math_fdim(void *fp)
{
	F_Math_fdim *f;

	f = fp;

	f->ret.v->v = fdim(f->x.v, f->y.v);
}

void
Math_fmax(void *fp)
{
	F_Math_fmax *f;

	f = fp;

	f->ret.v->v = fmax(f->x.v, f->y.v);
}

void
Math_fmin(void *fp)
{
	F_Math_fmin *f;

	f = fp;

	f->ret.v->v = fmin(f->x.v, f->y.v);
}

void
Math_fmod(void *fp)
{
	F_Math_fmod *f;

	f = fp;

	f->ret.v->v = __ieee754_fmod(f->x.v, f->y.v);
}

void
Math_hypot(void *fp)
{
	F_Math_hypot *f;

	f = fp;

	f->ret.v->v = __ieee754_hypot(f->x.v, f->y.v);
}

void
Math_nextafter(void *fp)
{
	F_Math_nextafter *f;

	f = fp;

	f->ret.v->v = nextafter(f->x.v, f->y.v);
}

void
Math_pow(void *fp)
{
	F_Math_pow *f;

	f = fp;

	f->ret.v->v = __ieee754_pow(f->x.v, f->y.v);
}



void
Math_FPcontrol(void *fp)
{
	F_Math_FPcontrol *f;

	f = fp;

	f->ret.v->v = FPcontrol(f->r.v, f->mask.v);
}

void
Math_FPstatus(void *fp)
{
	F_Math_FPstatus *f;

	f = fp;

	f->ret.v->v = FPstatus(f->r.v, f->mask.v);
}

void
Math_atan2(void *fp)
{
	F_Math_atan2 *f;

	f = fp;

	f->ret.v->v = __ieee754_atan2(f->y.v, f->x.v);
}

void
Math_copysign(void *fp)
{
	F_Math_copysign *f;

	f = fp;

	f->ret.v->v = copysign(f->x.v, f->s.v);
}

void
Math_jn(void *fp)
{
	F_Math_jn *f;

	f = fp;

	f->ret.v->v = __ieee754_jn(f->n.v, f->x.v);
}

void
Math_lgamma(void *fp)
{
	F_Math_lgamma *f;

	f = fp;

	f->ret.v->t1.v = __ieee754_lgamma_r(f->x.v, (int*)&f->ret.v->t0.v);
}

void
Math_modf(void *fp)
{
	F_Math_modf *f;
	double ipart;

	f = fp;

	f->ret.v->t1.v = modf(f->x.v, &ipart);
	f->ret.v->t0.v = ipart;
}

void
Math_pow10(void *fp)
{
	F_Math_pow10 *f;

	f = fp;

	f->ret.v->v = ipow10(f->p.v);
}

void
Math_remainder(void *fp)
{
	F_Math_remainder *f;

	f = fp;

	f->ret.v->v = __ieee754_remainder(f->x.v, f->p.v);
}

void
Math_scalbn(void *fp)
{
	F_Math_scalbn *f;

	f = fp;

	f->ret.v->v = scalbn(f->x.v, f->n.v);
}

void
Math_yn(void *fp)
{
	F_Math_yn *f;

	f = fp;

	f->ret.v->v = __ieee754_yn(f->n.v, f->x.v);
}


/**** sorting real vectors through permutation vector ****/
/* qsort from coma:/usr/jlb/qsort/qsort.dir/qsort.c on 28 Sep '92
 char* has been changed to uchar*, static internal functions.
 specialized to swapping ints (which are 32-bit anyway in limbo).
 converted uchar* to int* (and substituted 1 for es).
*/

static int
cmp(int *u, int *v, double *x)
{
	return ((x[*u]==x[*v])? 0 : ((x[*u]<x[*v])? -1 : 1));
}

#define swap(u, v) {int t = *(u); *(u) = *(v); *(v) = t;}

#define vecswap(u, v, n) if(n>0){	\
    int i = n;				\
    register int *pi = u;		\
    register int *pj = v;		\
    do {				\
        register int t = *pi;		\
        *pi++ = *pj;			\
        *pj++ = t;			\
    } while (--i > 0);			\
}

#define minimum(x, y) ((x)<=(y) ? (x) : (y))

static int *
med3(int *a, int *b, int *c, double *x)
{	return cmp(a, b, x) < 0 ?
		  (cmp(b, c, x) < 0 ? b : (cmp(a, c, x) < 0 ? c : a ) )
		: (cmp(b, c, x) > 0 ? b : (cmp(a, c, x) < 0 ? a : c ) );
}

void
rqsort(int *a, int n, double *x)
{
	int *pa, *pb, *pc, *pd, *pl, *pm, *pn;
	int  d, r;

	if (n < 7) { /* Insertion sort on small arrays */
		for (pm = a + 1; pm < a + n; pm++)
			for (pl = pm; pl > a && cmp(pl-1, pl, x) > 0; pl--)
				swap(pl, pl-1);
		return;
	}
	pm = a + (n/2);
	if (n > 7) {
		pl = a;
		pn = a + (n-1);
		if (n > 40) { /* On big arrays, pseudomedian of 9 */
			d = (n/8);
			pl = med3(pl, pl+d, pl+2*d, x);
			pm = med3(pm-d, pm, pm+d, x);
			pn = med3(pn-2*d, pn-d, pn, x);
		}
		pm = med3(pl, pm, pn, x); /* On mid arrays, med of 3 */
	}
	swap(a, pm); /* On tiny arrays, partition around middle */
	pa = pb = a + 1;
	pc = pd = a + (n-1);
	for (;;) {
		while (pb <= pc && (r = cmp(pb, a, x)) <= 0) {
			if (r == 0) { swap(pa, pb); pa++; }
			pb++;
		}
		while (pb <= pc && (r = cmp(pc, a, x)) >= 0) {
			if (r == 0) { swap(pc, pd); pd--; }
			pc--;
		}
		if (pb > pc) break;
		swap(pb, pc);
		pb++;
		pc--;
	}
	pn = a + n;
	r = minimum(pa-a,  pb-pa);   vecswap(a,  pb-r, r);
	r = minimum(pd-pc, pn-pd-1); vecswap(pb, pn-r, r);
	if ((r = pb-pa) > 1) rqsort(a, r, x);
	if ((r = pd-pc) > 1) rqsort(pn-r, r, x);
}

void
Math_sort(void*fp)
{
	F_Math_sort *f;
	int	i, pilen, xlen, *p;

	f = fp;

	/* check that permutation contents are in [0,n-1] !!! */
	p = (int*) (f->pi.v->data);
	pilen = f->pi.v->len;
	xlen = f->x.v->len - 1;

	for(i = 0; i < pilen; i++) {
		if((*p < 0) || (xlen < *p))
			error(exMathia);
		p++;
	}

	rqsort( (int*)(f->pi.v->data), f->pi.v->len, (double*)(f->x.v->data));
}


/************ BLAS ***************/

void
Math_dot(void *fp)
{
	F_Math_dot *f;

	f = fp;
	if(f->x.v->len!=f->y.v->len)
		error(exMathia);	/* incompatible lengths */
	f->ret.v->v = dot(f->x.v->len, (double*)(f->x.v->data), (double*)(f->y.v->data));
}

void
Math_iamax(void *fp)
{
	F_Math_iamax *f;

	f = fp;

	f->ret.v->v = iamax(f->x.v->len, (double*)(f->x.v->data));
}

void
Math_norm2(void *fp)
{
	F_Math_norm2 *f;

	f = fp;

	f->ret.v->v = norm2(f->x.v->len, (double*)(f->x.v->data));
}

void
Math_norm1(void *fp)
{
	F_Math_norm1 *f;

	f = fp;

	f->ret.v->v = norm1(f->x.v->len, (double*)(f->x.v->data));
}

void
Math_gemm(void *fp)
{
	F_Math_gemm *f = fp;
	int nrowa, ncola, nrowb, ncolb, mn, ld, m, n;
	double *adata = 0, *bdata = 0, *cdata;
	int nota = f->transa.v == 'N';
	int notb = f->transb.v == 'N';
	if(nota){
		nrowa = f->m.v;
		ncola = f->k.v;
	}else{
		nrowa = f->k.v;
		ncola = f->m.v;
	}
	if(notb){
		nrowb = f->k.v;
		ncolb = f->n.v;
	}else{
		nrowb = f->n.v;
		ncolb = f->k.v;
	}
	if(     (!nota && f->transa.v != 'C' && f->transa.v != 'T') ||
		(!notb && f->transb.v != 'C' && f->transb.v != 'T') ||
		(f->m.v < 0 || f->n.v < 0 || f->k.v < 0) ){
		error(exMathia);
	}
	if(f->a.v != H){
		mn = f->a.v->len;
		adata = (double*)(f->a.v->data);
		ld = f->lda.v;
		if(ld<nrowa || ld*(ncola-1)>mn)
			error(exBounds);
	}
	if(f->b.v != H){
		mn = f->b.v->len;
		ld = f->ldb.v;
		bdata = (double*)(f->b.v->data);
		if(ld<nrowb || ld*(ncolb-1)>mn)
			error(exBounds);
	}
	m = f->m.v;
	n = f->n.v;
	mn = f->c.v->len;
	cdata = (double*)(f->c.v->data);
	ld = f->ldc.v;
	if(ld<m || ld*(n-1)>mn)
		error(exBounds);

	gemm(f->transa.v, f->transb.v, f->m.v, f->n.v, f->k.v, f->alpha.v,
		adata, f->lda.v, bdata, f->ldb.v, f->beta.v, cdata, f->ldc.v);
}
