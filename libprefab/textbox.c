#include <lib9.h>
#include <draw.h>
#include <interp.h>
#include <isa.h>
#include "../libinterp/runt.h"
#include <drawif.h>
#include <prefab.h>

PCompound*
layoutbox(Prefab_Environ *e, Draw_Rect rr, String *titletext, List *texttext)
{
	Draw_Rect er, r, lr;
	PCompound *pc;
	Prefab_Compound *c;
	PElement *title, *text;
	Image *disp;
	Draw_Image *ddisp;
	Screen *screen;
	Heap *h;
	Rectangle t;
	int wid, w;
	Point p, pt;

	screen = lookupscreen(e->screen.v);
	if(screen == nil)
		return H;

	gchalt++;
	wid = DxL(rr);
	P2PL(p, rr.min);
	title = H;
	text = H;
	if(texttext != H){
		er.min.x.v = 0;
		er.min.y.v = 0;
		er.max.x.v = wid-5;
		er.max.y.v = DyL(rr);
		text = layoutelement(e, texttext, er, EText);
		if(text == H){
			gchalt--;
			return H;
		}
		if(wid <= 0)
			wid = DxL(text->e.r)+5;
	}
	if(titletext != H){
		/* see how wide title wants to be */
		memset(&er, 0, sizeof er);
		title = textelement(e, titletext, er, ETitle);
		if(title == H){
    Errtitle:
			destroy(text);
			gchalt--;
			return H;
		}
		w = 2+1+3+DxL(title->e.r)+1;
		/* if title is wider than text, adjust wid accordingly */
		if(text!=0 && DxL(text->e.r)<w){
			if(DxL(text->e.r) < 100){	/* narrow text; don't let title get too wide */
				if(w > 250+5)
					w = 250+5;
				wid = w;
			}
			destroy(title);
			er.min.x.v = 0;
			er.min.y.v = 0;
			er.max.x.v = wid - 5;
			er.max.y.v = 0;
			title = textelement(e, titletext, er, ETitle);
			if(title == H)
				goto Errtitle;
		}
		if(wid <= 0)
			wid = DxL(title->e.r)+5;
	}

	h = heapz(TCompound);
	pc = H2D(PCompound*, h);
	c = &pc->c;
	c->title.v = (Prefab_Element*)title;
	c->contents.v = (Prefab_Element*)text;
	/* now can just destroy c to clean up */

	r.min = DPOINT(p);
	r.max.x.v = r.min.x.v + wid;
	r.max.y.v = p.y + 2 + 1 + (1+1);
	if(title != H)
		r.max.y.v += title->nkids * e->style.v->titlefont.v->height.v + 1;
	if(text != H)
		r.max.y.v += DyL(text->e.r);

	er = edgerect(e, DPOINT(p), &r);

	R2RL(t, er);
	disp = allocwindow(screen, t, Refbackup /*refreshcompound*/, DWhite);
	if(disp == nil){
    Err:
		destroy(c);
		gchalt--;
		return H;
	}
	if((ddisp=mkdrawimage(disp, e->screen.v, e->screen.v->display.v, nil)) == H){
		freeimage(disp);
		goto Err;
	}

	lr = r;
	if(title != H){
		pt.x = r.min.x.v + 3;
		pt.y = r.min.y.v + 3;
		translateelement(&title->e, pt);
		lr.min.y.v = title->e.r.max.y.v + 1;
	}

	if(text != H)
		translateelement((Prefab_Element*)text, subpt(IPOINT(lr.min), IPOINT(text->e.r.min)));

	c->r = r;
	c->environ.v = e;
	c->image.v = ddisp;
	D2H(e)->ref++;
	pc->display = screen->display;
	gchalt--;
	return pc;

}

PCompound*
textbox(Prefab_Environ *e, Draw_Rect rr, String *titletext, String *texttext)
{
	PCompound *pc;
	List *l;

	l = listoflayout(e->style.v, texttext, EText);
	pc = layoutbox(e, rr, titletext, l);
	free(l);
	return pc;
}
