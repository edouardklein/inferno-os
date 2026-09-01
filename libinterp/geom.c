#include "lib9.h"

#include "interp.h"

#include "isa.h"

#include "draw.h"

#include "runt.h"

#include "raise.h"

void
Point_add(void *fp)
{
	F_Point_add *f;
	Draw_Point *ret;

	f = fp;

	ret = f->ret.v;
	ret->x.v = f->p.x.v + f->q.x.v;
	ret->y.v = f->p.y.v + f->q.y.v;
}

void
Point_sub(void *fp)
{
	F_Point_sub *f;
	Draw_Point *ret;

	f = fp;

	ret = f->ret.v;
	ret->x.v = f->p.x.v - f->q.x.v;
	ret->y.v = f->p.y.v - f->q.y.v;
}

void
Point_mul(void *fp)
{
	F_Point_mul *f;
	Draw_Point *ret;

	f = fp;

	ret = f->ret.v;
	ret->x.v = f->p.x.v * f->i.v;
	ret->y.v = f->p.y.v * f->i.v;
}

void
Point_div(void *fp)
{
	F_Point_div *f;
	Draw_Point *ret;

	f = fp;

	if(f->i.v == 0)
		error(exZdiv);
	ret = f->ret.v;
	ret->x.v = f->p.x.v / f->i.v;
	ret->y.v = f->p.y.v / f->i.v;
}

void
Point_eq(void *fp)
{
	F_Point_eq *f;

	f = fp;
	f->ret.v->v = f->p.x.v == f->q.x.v && f->p.y.v == f->q.y.v;
}

void
Point_in(void *fp)
{
	F_Point_in *f;

	f = fp;
	f->ret.v->v = f->p.x.v >= f->r.min.x.v && f->p.x.v < f->r.max.x.v &&
	       f->p.y.v >= f->r.min.y.v && f->p.y.v < f->r.max.y.v;
}

void
Rect_canon(void *fp)
{
	F_Rect_canon *f;
	Draw_Rect *ret;
	WORD t;

	f = fp;

	ret = f->ret.v;
	if(f->r.max.x.v < f->r.min.x.v){
		t = f->r.max.x.v;
		ret->max.x.v = f->r.min.x.v;
		ret->min.x.v = t;
	}else{
		t = f->r.max.x.v;
		ret->min.x.v = f->r.min.x.v;
		ret->max.x.v = t;
	}
	if(f->r.max.y.v < f->r.min.y.v){
		t = f->r.max.y.v;
		ret->max.y.v = f->r.min.y.v;
		ret->min.y.v = t;
	}else{
		t = f->r.max.y.v;
		ret->min.y.v = f->r.min.y.v;
		ret->max.y.v = t;
	}
}

void
Rect_combine(void *fp)
{
	F_Rect_combine *f;
	Draw_Rect *ret;

	f = fp;
	ret = f->ret.v;
	*ret = f->r;
	if(f->r.min.x.v > f->s.min.x.v)
		ret->min.x.v = f->s.min.x.v;
	if(f->r.min.y.v > f->s.min.y.v)
		ret->min.y.v = f->s.min.y.v;
	if(f->r.max.x.v < f->s.max.x.v)
		ret->max.x.v = f->s.max.x.v;
	if(f->r.max.y.v < f->s.max.y.v)
		ret->max.y.v = f->s.max.y.v;
}

void
Rect_eq(void *fp)
{
	F_Rect_eq *f;

	f = fp;

	f->ret.v->v = f->r.min.x.v == f->s.min.x.v
		&& f->r.max.x.v == f->s.max.x.v
		&& f->r.min.y.v == f->s.min.y.v
		&& f->r.max.y.v == f->s.max.y.v;
}

void
Rect_Xrect(void *fp)
{
	F_Rect_Xrect *f;

	f = fp;

	f->ret.v->v = f->r.min.x.v < f->s.max.x.v
		&& f->s.min.x.v < f->r.max.x.v
		&& f->r.min.y.v < f->s.max.y.v
		&& f->s.min.y.v < f->r.max.y.v;
}

void
Rect_clip(void *fp)
{
	F_Rect_clip *f;
	Draw_Rect *r, *s, *ret;

	f = fp;

	r = &f->r;
	s = &f->s;
	ret = &f->ret.v->t0;

	/*
	 * Expand rectXrect() in line for speed
	 */
	if(!(r->min.x.v < s->max.x.v && s->min.x.v < r->max.x.v
	&& r->min.y.v < s->max.y.v && s->min.y.v < r->max.y.v)){
		*ret = *r;
		f->ret.v->t1.v = 0;
		return;
	}

	/* They must overlap */
	if(r->min.x.v < s->min.x.v)
		ret->min.x.v = s->min.x.v;
	else
		ret->min.x.v = r->min.x.v;
	if(r->min.y.v < s->min.y.v)
		ret->min.y.v = s->min.y.v;
	else
		ret->min.y.v = r->min.y.v;
	if(r->max.x.v > s->max.x.v)
		ret->max.x.v = s->max.x.v;
	else
		ret->max.x.v = r->max.x.v;
	if(r->max.y.v > s->max.y.v)
		ret->max.y.v = s->max.y.v;
	else
		ret->max.y.v = r->max.y.v;
	f->ret.v->t1.v = 1;
}

void
Rect_inrect(void *fp)
{
	F_Rect_inrect *f;

	f = fp;

	f->ret.v->v = f->s.min.x.v <= f->r.min.x.v
		&& f->r.max.x.v <= f->s.max.x.v
		&& f->s.min.y.v <= f->r.min.y.v
		&& f->r.max.y.v <= f->s.max.y.v;
}

void
Rect_contains(void *fp)
{
	F_Rect_contains *f;
	WORD x, y;

	f = fp;

	x = f->p.x.v;
	y = f->p.y.v;
	f->ret.v->v = x >= f->r.min.x.v && x < f->r.max.x.v
		&& y >= f->r.min.y.v && y < f->r.max.y.v;
}

void
Rect_addpt(void *fp)
{
	F_Rect_addpt *f;
	Draw_Rect *ret;
	WORD n;

	f = fp;

	ret = f->ret.v;
	n = f->p.x.v;
	ret->min.x.v = f->r.min.x.v + n;
	ret->max.x.v = f->r.max.x.v + n;
	n = f->p.y.v;
	ret->min.y.v = f->r.min.y.v + n;
	ret->max.y.v = f->r.max.y.v + n;
}

void
Rect_subpt(void *fp)
{
	WORD n;
	F_Rect_subpt *f;
	Draw_Rect *ret;

	f = fp;

	ret = f->ret.v;
	n = f->p.x.v;
	ret->min.x.v = f->r.min.x.v - n;
	ret->max.x.v = f->r.max.x.v - n;
	n = f->p.y.v;
	ret->min.y.v = f->r.min.y.v - n;
	ret->max.y.v = f->r.max.y.v - n;
}

void
Rect_inset(void *fp)
{
	WORD n;
	Draw_Rect *ret;
	F_Rect_inset *f;

	f = fp;

	ret = f->ret.v;
	n = f->n.v;
	ret->min.x.v = f->r.min.x.v + n;
	ret->min.y.v = f->r.min.y.v + n;
	ret->max.x.v = f->r.max.x.v - n;
	ret->max.y.v = f->r.max.y.v - n;
}

void
Rect_dx(void *fp)
{
	F_Rect_dx *f;

	f = fp;

	f->ret.v->v = f->r.max.x.v-f->r.min.x.v;
}

void
Rect_dy(void *fp)
{
	F_Rect_dy *f;

	f = fp;

	f->ret.v->v = f->r.max.y.v-f->r.min.y.v;
}

void
Rect_size(void *fp)
{
	F_Rect_size *f;
	Draw_Point *ret;

	f = fp;

	ret = f->ret.v;
	ret->x.v = f->r.max.x.v-f->r.min.x.v;
	ret->y.v = f->r.max.y.v-f->r.min.y.v;
}
