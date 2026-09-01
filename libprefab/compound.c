#include <lib9.h>
#include <draw.h>
#include <interp.h>
#include <isa.h>
#include "../libinterp/runt.h"
#include <drawif.h>
#include <prefab.h>

extern void queuerefresh(Image *i, Rectangle r, Reffn reffn, void *refptr);

Draw_Rect
edgerect(Prefab_Environ *e, Draw_Point p, Draw_Rect *rin)
{
	Draw_Rect r;
	Screen *s;

	r.min.x.v = p.x.v;
	r.min.y.v = p.y.v;
	r.max.x.v = p.x.v + 1 + DxL(*rin) + 1;
	r.max.y.v = p.y.v + 1 + DyL(*rin) + 1;
	/* outer box computed; now make sure it's all visible */
	s = lookupscreen(e->screen.v);
	if(s != nil)
		fitrect((Rectangle*)&r, s->display->image->r);

	rin->min.x.v = r.min.x.v + 1;
	rin->min.y.v = r.min.y.v + 1;
	rin->max.x.v = r.max.x.v - 1;
	rin->max.y.v = r.max.y.v - 1;

	return r;
}

/*
 * Draw edge around r.
 * Assume geometry has already been clipped and adjusted.
 */
void
edge(Prefab_Environ *e, Image *box, Draw_Rect dr, Draw_Rect dclipr)
{
	Rectangle r, r1, clipr;
	Image *ec;
	Screen *s;

	R2RL(r, dr);
	R2RL(clipr, dclipr);
	r.min.x -= 1;
	r.min.y -= 1;
	r.max.x += 1;
	r.max.y += 1;
	s = lookupscreen(e->screen.v);
	if(s == nil)
		return;
	ec = lookupimage(e->style.v->edgecolor.v);
	if(ec == nil)
		return;

	r1 = r;
	r1.min.y++;
	r1.max.y = r1.min.y+2;
	r1.max.x = r1.min.x+2*(r1.max.x-r1.min.x)/3;
	if(rectclip(&r1, clipr))
		draw(box, r1, ec, nil, r1.min);
	r1 = r;
	r1.min.x++;
	r1.max.x = r1.min.x+2;
	r1.max.y = r1.min.y+2*(r1.max.y-r1.min.y)/3;
	if(rectclip(&r1, clipr))
		draw(box, r1, ec, nil, r1.min);
	r1=r;
	r1.min.x = r1.max.x-1;
	if(rectclip(&r1, clipr))
		draw(box, r1, ec, nil, r1.min);
	r1=r;
	r1.min.y = r1.max.y-1;
	if(rectclip(&r1, clipr))
		draw(box, r1, ec, nil, r1.min);
	r1 = r;
	r1.max.y = r1.min.y+1;
	if(rectclip(&r1, clipr))
		draw(box, r1, ec, nil, r1.min);
	r1=r;
	r1.max.x = r1.min.x+1;
	if(rectclip(&r1, clipr))
		draw(box, r1, ec, nil, r1.min);
}

void
redrawcompound(Image *i, Rectangle clipr, Prefab_Compound *c)
{
	Rectangle r1, rt, r;
	int l, len;
	Prefab_Style *s;
	Image *elemcolor, *edgecolor;
	List *list;
	Font *font;
	Prefab_Element *e;

	if(c==H || badenviron(c->environ.v, 0))
		return;
	
	r = clipr;
	s = c->environ.v->style.v;
	elemcolor = lookupimage(s->elemcolor.v);
	edgecolor = lookupimage(s->edgecolor.v);
	if(elemcolor==nil || edgecolor==nil)
		return;
	draw(i, r, elemcolor, nil, r.min);
	if(lookupelement(c->title.v) != H){
		R2RL(rt, c->title.v->r);
		if(c->title.v->environ.v != H && c->title.v->environ.v->style.v != H && rectXrect(r, rt)){
			drawelement(c->title.v, i, r, c->environ.v == c->title.v->environ.v, 0);
			r1.min.x = c->r.min.x.v;
			r1.min.y = c->title.v->r.max.y.v;
			s = c->title.v->environ.v->style.v;
			len = 0;
			switch(c->title.v->kind.v){
			case ETitle:
				font = lookupfont(s->titlefont.v);
				if(font != nil)
					len = 2 + 1 + stringwidth(font, string2c(c->title.v->str.v));
				break;
			case EVertical:
				font = lookupfont(s->titlefont.v);
				if(font != nil)
					for(list = c->title.v->kids.v; list != H; list = list->tail){
						e = *(Prefab_Element**)list->data;
						l = stringwidth(font, string2c(e->str.v));
						if(l > len)
							len = l;
					}
				len += 2+1;
				break;
			default: 
				len = r1.min.x + 2 * DxL(c->r) / 3;
			}
			r1.max.x = r1.min.x + len;
			r1.max.y = r1.min.y+1;
			draw(i, r1, edgecolor, nil, r.min);
			r.min.y = r1.max.y;
		}
	}
	if(c->contents.v != H)
		drawelement(c->contents.v, i, r, c->environ.v == c->contents.v->environ.v, 0);
	edge(c->environ.v, i, c->r, DRECT(clipr));
}

void
refreshcompound(Image *i, Rectangle r, void *ptr)
{
	Prefab_Compound *c;

	c = ptr;
	if(c == nil)
		return;
	if(i == nil){	/* called from flushimage */
		i = lookupimage(c->image.v);
		if(i  == nil)
			return;
	}
	redrawcompound(i, r, c);
}

void
localrefreshcompound(Memimage *mi, Rectangle r, void *ptr)
{
	Prefab_Compound *c;
	Image *i;

	USED(mi);	/* can't do anything with this, but it's part of the memlayer interface */
	c = ptr;
	if(c == nil)
		return;
	i = lookupimage(c->image.v);
	if(i == nil)
		return;
	queuerefresh(i, r, refreshcompound, ptr);
}

void
drawcompound(Prefab_Compound *c)
{
	Image *i;

	if(c==H || c->image.v == H)
		return;
	i = lookupimage(c->image.v);
	redrawcompound(i, insetrect(IRECT(c->r), -1), c);
	if(i->display->local && i->refptr==nil)
		if(drawlsetrefresh(i->display->dataqid, i->id, localrefreshcompound, c) <= 0)
			fprint(2, "drawcompound: can't set refresh\n");
	i->refptr = c;	/* can now be refreshed */
}
