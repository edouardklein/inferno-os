#include <lib9.h>
#include <draw.h>
#include <interp.h>
#include <isa.h>
#include "../libinterp/runt.h"
#include <drawif.h>
#include <prefab.h>


void	icondraw(Prefab_Element*, Image*, Rectangle, int, int);
void	textdraw(Prefab_Element*, Image*, Rectangle, int, int);
void	listdraw(Prefab_Element*, Image*, Rectangle, int, int);
void	outlinehighlight(Prefab_Element*, Image*, Prefab_Compound*, int);
void	texthighlight(Prefab_Element*, Image*, Prefab_Compound*, int);
void	simpleclip(Prefab_Element*, Rectangle);
void	horizontalclip(Prefab_Element*, Rectangle);
void	verticalclip(Prefab_Element*, Rectangle);
void	textscroll(Prefab_Element*, Point, int*);
void	horizontalscroll(Prefab_Element*, Point, int*);
void	verticalscroll(Prefab_Element*, Point, int*);
void	iconscroll(Prefab_Element*, Point, int*);

struct
{
	void	(*draw)(Prefab_Element*, Image*, Rectangle, int, int);
	void	(*highlight)(Prefab_Element*, Image*, Prefab_Compound*, int);
	void	(*clip)(Prefab_Element*, Rectangle);
	void	(*scroll)(Prefab_Element*, Point, int*);
}elemfn[] = {
 /* EIcon */		{ icondraw, outlinehighlight, simpleclip, iconscroll, },
 /* EText */		{ textdraw, texthighlight, simpleclip, textscroll, },
 /* ETitle */		{ textdraw, outlinehighlight, simpleclip, textscroll, },
 /* EHorizontal */	{ listdraw, outlinehighlight, horizontalclip, horizontalscroll, },
 /* EVertical */	{ listdraw, outlinehighlight, verticalclip, verticalscroll, },
 /* ESeparator */	{ icondraw, outlinehighlight, simpleclip, iconscroll, },
};

Point
iconsize(Image *image)
{
	Point dd;

	if(image->repl){
		dd.x = Dx(image->clipr);
		dd.y = Dy(image->clipr);
	}else{
		dd.x = Dx(image->r);
		dd.y = Dy(image->r);
	}
	return dd;
}

void
icondraw(Prefab_Element *elem, Image *i, Rectangle clipr, int clean, int highlight)
{
	Prefab_Style *style;
	Rectangle r;
	Point p;
	PElement *pelem;
	Image *image, *c;
	Point size;

	USED(highlight);
	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	if(!rectclip(&clipr, i->clipr))
		return;
	R2RL(r, elem->r);
	if(!rectclip(&clipr, r))
		return;
	if(elem->image.v == H || elem->mask.v == H || badenviron(elem->environ.v, 0))
		return;
	style = elem->environ.v->style.v;
	if(!clean){
		c = lookupimage(style->elemcolor.v);
		if(c != nil)
			draw(i, clipr, c, nil, clipr.min);
	}
	r.min = pelem->drawpt;
	image = lookupimage(elem->image.v);
	if(image == nil)
		return;
	size = iconsize(image);
	r.max.x = r.min.x + size.x;
	r.max.y = r.min.y + size.y;
	if(rectclip(&r, clipr)){
		p = image->r.min;
		p.x += r.min.x - pelem->drawpt.x;
		p.y += r.min.y - pelem->drawpt.y;
		c = lookupimage(elem->mask.v);
		if(c != nil)
			draw(i, r, image, c, p);
	}
}

void
textdraw(Prefab_Element *elem, Image *i, Rectangle clipr, int clean, int highlight)
{
	Prefab_Style *style;
	Rectangle r;
	PElement *pelem;
	Image *color, *c;
	Font *font;

	USED(highlight);
	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	if(!rectclip(&clipr, i->clipr))
		return;
	R2RL(r, elem->r);
	if(!rectclip(&clipr, r))
		return;
	if(elem->str.v == H || badenviron(elem->environ.v, 0))
		return;
	style = elem->environ.v->style.v;
	font = lookupfont(elem->font.v);
	if(font == nil)
		return;
	if(highlight)
		color = lookupimage(style->highlightcolor.v);
	else
		color = lookupimage(elem->image.v);
	if(!clean){
		c = lookupimage(style->elemcolor.v);
		if(c != nil)
			draw(i, clipr, c, nil, clipr.min);
	}
	if(color != nil)
		_string(i, pelem->drawpt, color, pelem->drawpt, font, string2c(elem->str.v), nil, 1<<24, clipr, nil, pelem->drawpt, SoverD);
}

void
listdraw(Prefab_Element *elem, Image *i, Rectangle clipr, int clean, int highlight)
{
	Prefab_Style *style;
	Prefab_Element *e;
	List *l;
	Rectangle r;
	PElement *pelem;
	Image *c;

	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	if(!rectclip(&clipr, i->clipr))
		return;
	R2RL(r, elem->r);
	if(!rectclip(&clipr, r))
		return;
	if(elem->kids.v == H || badenviron(elem->environ.v, 0))
		return;
	if(pelem->first != elem->kids.v)	/* error? */
		return;
	style = elem->environ.v->style.v;
	if(!clean){
		c = lookupimage(style->elemcolor.v);
		if(c != nil)
			draw(i, clipr, c, nil, clipr.min);
	}
	for(l = pelem->vfirst; l != H; l = l->tail){
		e = *(Prefab_Element**)l->data;
		R2RL(r, e->r);
		if(rectXrect(r, clipr))
			drawelement(e, i, clipr, elem->environ.v == e->environ.v, highlight);
		if(l == pelem->vlast)
			break;
	}
}

void
drawelement(Prefab_Element *elem, Image *i, Rectangle clipr, int clean, int highlight)
{
	PElement *pelem;

	if(elem != H){
		pelem = lookupelement(elem);
		if(pelem == H)
			return;
		(*elemfn[elem->kind.v].draw)(elem, i, clipr, clean, highlight);
		if(!highlight && pelem->highlight!=H)
			(*elemfn[elem->kind.v].highlight)(elem, i, pelem->highlight, 1);
	}
}

void
translateelement(Prefab_Element *elem, Point delta)
{
	PElement *pelem;
	List *l;

	if(elem == H)
		return;
	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	elem->r.min.x.v += delta.x;
	elem->r.min.y.v += delta.y;
	elem->r.max.x.v += delta.x;
	elem->r.max.y.v += delta.y;
	pelem->drawpt.x += delta.x;
	pelem->drawpt.y += delta.y;
	switch(elem->kind.v){
	case EHorizontal:
	case EVertical:
		if(pelem->first != elem->kids.v)
			return;
		for(l = elem->kids.v; l != H; l = l->tail)
			translateelement(*(Prefab_Element**)l->data, delta);
		break;
	}
}

int
fitrect(Rectangle *r, Rectangle sr)
{
	if(r->max.x > sr.max.x){
		r->min.x -= r->max.x - sr.max.x;
		r->max.x = sr.max.x;
	}
	if(r->max.y > sr.max.y){
		r->min.y -= r->max.y - sr.max.y;
		r->max.y = sr.max.y;
	}
	if(r->min.x < sr.min.x){
		r->max.x += sr.min.x - r->min.x;
		r->min.x = sr.min.x;
	}
	if(r->min.y < sr.min.y){
		r->max.y += sr.min.y - r->min.y;
		r->min.y = sr.min.y;
	}
	return rectinrect(*r, sr);
}

void
adjusthorizontal(Prefab_Element *elem, int spacing, int position)
{
	int edx, dx, i, x;
	int nlist;	/* BUG: should precompute */
	List *l;
	PElement *pelem;
	Prefab_Element *e;
	Point p;

	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	if(pelem->first != elem->kids.v)
		return;
	p.y = 0;
	switch(spacing){
	default:	/* shouldn't happen; protected by adjustelement */
	case Adjpack:
		x = elem->r.min.x.v;
		for(l = elem->kids.v; l != H; l = l->tail){
			e = *(Prefab_Element**)l->data;
			p.x = x - e->r.min.x.v;
			translateelement(e, p);
			x += DxL(e->r);
		}
		elem->r.max.x.v = x;
		return;

	case Adjequal:
		dx = 0;
		nlist = 0;
		for(l = elem->kids.v; l != H; l = l->tail){
			e = *(Prefab_Element**)l->data;
			if(dx < DxL(e->r))
				dx = DxL(e->r);
			nlist++;
		}
		elem->r.max.x.v = elem->r.min.x.v+nlist*dx;
		break;

	case Adjfill:
		nlist = 0;
		for(l = elem->kids.v; l != H; l = l->tail)
			nlist++;
		dx = DxL(elem->r)/nlist;
		break;
	}
	i = 0;
	for(l = elem->kids.v; l != H; l = l->tail){
		e = *(Prefab_Element**)l->data;
		edx = DxL(e->r);
		if(position == Adjleft)
			edx = 0;
		else if(position == Adjcenter)
			edx = (dx-edx)/2;
		else	/* right */
			edx = dx-edx;
		p.x = (elem->r.min.x.v+i*dx + edx) - e->r.min.x.v;
		translateelement(e, p);
		i++;
	}
}

void
adjustvertical(Prefab_Element *elem, int spacing, int position)
{
	int edy, dy, i, y;
	int nlist;	/* BUG: should precompute */
	List *l;
	PElement *pelem;
	Prefab_Element *e;
	Point p;

	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	if(pelem->first != elem->kids.v)
		return;
	p.x = 0;
	switch(spacing){
	default:	/* shouldn't happen; protected by adjustelement */
	case Adjpack:
		y = elem->r.min.y.v;
		for(l = elem->kids.v; l != H; l = l->tail){
			e = *(Prefab_Element**)l->data;
			p.y = y - e->r.min.y.v;
			translateelement(e, p);
			y += DyL(e->r);
		}
		elem->r.max.y.v = y;
		return;

	case Adjequal:
		dy = 0;
		nlist = 0;
		for(l = elem->kids.v; l != H; l = l->tail){
			e = *(Prefab_Element**)l->data;
			if(dy < DyL(e->r))
				dy = DyL(e->r);
			nlist++;
		}
		elem->r.max.y.v = elem->r.min.y.v+nlist*dy;
		break;

	case Adjfill:
		nlist = 0;
		for(l = elem->kids.v; l != H; l = l->tail)
			nlist++;
		dy = DyL(elem->r)/nlist;
		break;
	}
	i = 0;
	for(l = elem->kids.v; l != H; l = l->tail){
		e = *(Prefab_Element**)l->data;
		edy = DyL(e->r);
		if(position == Adjup)
			edy = 0;
		else if(position == Adjcenter)
			edy = (dy-edy)/2;
		else	/* down */
			edy = dy-edy;
		p.y = (elem->r.min.y.v+i*dy + edy) - e->r.min.y.v;
		translateelement(e, p);
		i++;
	}
}

void
adjustelement(Prefab_Element *elem, int spacing, int position)
{
	if(lookupelement(elem) == H)
		return;
	if(spacing<Adjpack || spacing>Adjfill || position<Adjleft || position>Adjdown)
		return;
	switch(elem->kind.v){
	case EVertical:
		adjustvertical(elem, spacing, position);
		break;
	case EHorizontal:
		adjusthorizontal(elem, spacing, position);
		break;
	}
}

void
highlightelement(Prefab_Element *elem, Image *i, Prefab_Compound *comp, int on)
{
	PElement *pelem;

	pelem = lookupelement(elem);
	if(pelem!=H && lookupcompound(comp)!=H){
		if(on)
			pelem->highlight = comp;
		else
			pelem->highlight = H;
		(*elemfn[elem->kind.v].highlight)(elem, i, comp, on);
	}
}

static
int
anytextelements(Prefab_Element *e)
{
	Prefab_Element *t;
	List *l;

	for(l=e->kids.v; l != H; l = l->tail){
		t = *(Prefab_Element**)l->data;
		if(t->kind.v == EText)
			return 1;
	}
	return 0;
}

void
textlisthighlight(Prefab_Element *e, Image *i, Prefab_Compound *c, int on)
{
	Prefab_Element *t;
	List *l;

	for(l = e->kids.v; l!=H; l = l->tail){
		t = *(Prefab_Element**)l->data;
		if(t->kind.v == EText)
			texthighlight(t, i, c, on);
	}
}

void
outlinehighlight(Prefab_Element *e, Image *i, Prefab_Compound *c, int on)
{
	List *l;
	Prefab_Element *t;
	Image *color;
	Rectangle r, r1, r2;
	Point dp;
	int done;

	/* see if we can do it by highlighting just a text element */
	if((e->kind.v == EVertical || e->kind.v == EHorizontal) && e->kids.v != H){
		/* is any child a text element? */
		if(anytextelements(e)){
			textlisthighlight(e, i, c, on);
			return;
		}
		/* grandchild? */
		done = 0;
		for(l=e->kids.v; l != H; l = l->tail){
			t = *(Prefab_Element**)l->data;
			if(t->kind.v == EVertical || t->kind.v == EHorizontal)
				if(anytextelements(t)){
					textlisthighlight(t, i, c, on);
					done = 1;
				}
		}
		if(done)
			return;
	}
	if(on){
		color = lookupimage(e->environ.v->style.v->highlightcolor.v);
		if(color == nil)
			return;
		R2RL(r, e->r);
		/* avoid outlining empty space around images */
		dp = ((PElement*)e)->drawpt;
		if(e->kind.v == EIcon && e->image.v->repl.v == 0 && ptinrect(dp, r)){
			R2RL(r1, e->image.v->r);
			R2RL(r2, e->image.v->clipr);
			if(rectclip(&r1, r2)){
				dp.x += Dx(r1);
				dp.y += Dy(r1);
				if(ptinrect(dp, r))
					r = Rpt(((PElement*)e)->drawpt, dp);
			}
		}
		draw(i, r, color, nil, r.min);
		drawelement(e, i, insetrect(r, 2), Dirty, 1);
	}else{
		drawelement(e, i, IRECT(e->r), Dirty, 0);
		edge(c->environ.v, i, c->r, e->r);
	}
}

void
texthighlight(Prefab_Element *e, Image *i, Prefab_Compound *c, int on)
{
	drawelement(e, i, IRECT(e->r), Clean, on);
	edge(c->environ.v, i, c->r, e->r);
}

void
clipelement(Prefab_Element *elem, Rectangle r)
{
	if(lookupelement(elem) != H)
		(*elemfn[elem->kind.v].clip)(elem, r);
}

void
simpleclip(Prefab_Element *elem, Rectangle r)
{
	RL2R(elem->r, r);
}

void
horizontalclip(Prefab_Element *elem, Rectangle r)
{
	int x;
	List *l;
	Prefab_Element *e;
	PElement *pelem;

	x = r.min.x;
	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	for(l = pelem->vfirst; l!=H && x < r.max.x; l=l->tail){
		e = *(Prefab_Element**)l->data;
		x += DxL(e->r);
	}
	pelem->vlast = l;
	RL2R(elem->r, r);
}

void
verticalclip(Prefab_Element *elem, Rectangle r)
{
	int y;
	List *l;
	Prefab_Element *e;
	PElement *pelem;

	y = r.min.y;
	pelem = lookupelement(elem);
	if(pelem == H)
		return;
	for(l=pelem->vfirst; l != H && y < r.max.y; l = l->tail){
		e = *(Prefab_Element**)l->data;
		y += DyL(e->r);
	}
	pelem->vlast = l;
	RL2R(elem->r, r);
}

void
scrollelement(Prefab_Element *elem, Point d, int *moved)
{
	if(lookupelement(elem) != H)
		(*elemfn[elem->kind.v].scroll)(elem, d, moved);
}

void
textscroll(Prefab_Element *elem, Point d, int *moved)
{
	PElement *pelem;

	pelem = lookupelement(elem);
	if(pelem==H || (d.x==0 && d.y==0))
		return;
	pelem->drawpt = subpt(pelem->drawpt, d);
	*moved = 1;
}

void
iconscroll(Prefab_Element *elem, Point d, int *moved)
{
	Point p;
	Image *i;
	PElement *pelem;

	pelem = lookupelement(elem);
	if(pelem==H || elem->image.v==H || (d.x==0 && d.y==0))
		return;
	i = lookupimage(elem->image.v);
	if(i == nil)
		return;
	p = subpt(pelem->drawpt, d);
	if(i->repl == 0){
		if(p.x+Dx(i->clipr) < elem->r.max.x.v)
			p.x = elem->r.max.x.v - Dx(i->clipr);
		if(p.y+Dy(i->clipr) < elem->r.max.y.v)
			p.y = elem->r.max.y.v - Dy(i->clipr);
		if(p.x > elem->r.min.x.v)
			p.x = elem->r.min.x.v;
		if(p.y > elem->r.min.y.v)
			p.y = elem->r.min.y.v;
	}
	*moved = !eqpt(pelem->drawpt, p);
	pelem->drawpt = p;
}

void
horizontalscroll(Prefab_Element *elem, Point d, int *moved)
{
	List *l;
	Prefab_Element *e;
	PElement *pelem;

	pelem = lookupelement(elem);
	if(pelem==H || elem->kids.v == H || (d.x == 0 && d.y == 0))
		return;
	for(l=pelem->first; l!=H; l=l->tail){
		e = *(Prefab_Element**)l->data;
		translateelement(e, d);
	}
	for(l=pelem->first; l!=H; l=l->tail){
		e = *(Prefab_Element**)l->data;
		if(e->r.max.x.v > elem->r.min.x.v)
			break;
	}
	pelem->vfirst = l;
	pelem->vlast = l;
	for(; l!=H; l=l->tail){
		e = *(Prefab_Element**)l->data;
		pelem->vlast = l;
		if(e->r.min.x.v >= elem->r.max.x.v)
			break;
	}
	*moved = 1;
}

void
verticalscroll(Prefab_Element *elem, Point d, int *moved)
{
	List *l;
	Prefab_Element *e;
	PElement *pelem;

	pelem = lookupelement(elem);
	if(pelem==H || elem->kids.v == H || (d.x == 0 && d.y == 0))
		return;
	for(l=pelem->first; l!=H; l=l->tail){
		e = *(Prefab_Element**)l->data;
		translateelement(e, d);
	}
	for(l=pelem->first; l!=H; l=l->tail){
		e = *(Prefab_Element**)l->data;
		if(e->r.max.y.v > elem->r.min.y.v)
			break;
	}
	pelem->vfirst = l;
	pelem->vlast = l;
	for(; l!=H; l=l->tail){
		e = *(Prefab_Element**)l->data;
		pelem->vlast = l;
		if(e->r.min.y.v >= elem->r.max.y.v)
			break;
	}
	*moved = 1;
}

/*
 * Make e visible within list.  Return value is whether any change was made;
 * if so, must redraw (BUG: should probably do this here)
 */
int
showelement(Prefab_Element *list, Prefab_Element *e)
{
	Point p;
	Prefab_Element *h, *t;
	PElement *plist;
	int moved;

	p.x = p.y = 0;
	if(list->kids.v == H)
		return 0;
	plist = lookupelement(list);
	if(plist == H)
		return 0;
	h = *(Prefab_Element**)plist->first->data;
	t = *(Prefab_Element**)plist->last->data;
	if(list->kind.v == EHorizontal){
		p.x = (list->r.min.x.v + DxL(list->r) / 2) - e->r.min.x.v;
		if(e->r.min.x.v < list->r.min.x.v){	/* scroll to right */
			if(e->r.max.x.v + p.x > list->r.max.x.v)
				p.x = list->r.min.x.v - e->r.min.x.v;
			if(h->r.min.x.v + p.x > list->r.min.x.v)
				p.x = list->r.min.x.v - h->r.min.x.v;
		}else if(e->r.max.x.v > list->r.max.x.v){	/* scroll to left */
			if(e->r.min.x.v + p.x < list->r.min.x.v)
				p.x = list->r.min.x.v - e->r.min.x.v;
			if(t->r.max.x.v + p.x < list->r.max.x.v)
				p.x = list->r.max.x.v - t->r.max.x.v;
		}else
			return 0;
	}else if(list->kind.v == EVertical){
		p.y = (list->r.min.y.v + DyL(list->r)/2) - e->r.min.y.v;
		if(e->r.min.y.v < list->r.min.y.v){	/* scroll towards bottom */
			if(e->r.max.y.v + p.y > list->r.max.y.v)
				p.y = list->r.min.y.v - e->r.min.y.v;
			if(h->r.min.y.v + p.y > list->r.min.y.v)
				p.y = list->r.min.y.v - h->r.min.y.v;
		}else if(e->r.max.y.v > list->r.max.y.v){	/* scroll towards top */
			if(e->r.min.y.v + p.y < list->r.min.y.v)
				p.y = list->r.min.y.v - e->r.min.y.v;
			if(t->r.max.y.v + p.y < list->r.max.y.v)
				p.y = list->r.max.y.v - t->r.max.y.v;
		}else
			return 0;
	}else
		return 0;
	if(p.x!=0 || p.y!=0){
		scrollelement(list, p, &moved);
		return 1;
	}
	return 0;
}

PElement*
mkelement(Prefab_Environ *env, enum Elementtype t)
{
	Heap *h;
	PElement *p;

	h = heapz(TElement);
	p = H2D(PElement*, h);
	p->highlight = H;
	p->first = H;
	p->last = H;
	p->vfirst = H;
	p->vlast = H;
	p->nkids = 1;
	p->pkind = t;
	p->e.kind.v = t;
	p->e.environ.v = env;
	D2H(env)->ref++;
	return p;
}
