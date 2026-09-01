#include <lib9.h>
#include <draw.h>
#include <interp.h>
#include <isa.h>
#include "../libinterp/runt.h"
#include <drawif.h>
#include <prefab.h>
#include <kernel.h>

List*
prefabwrap(void *elem)
{
	List *l;
	Heap *h, *e;

	e = D2H(elem);
	h = nheap(sizeof(List) + sizeof(WORD*));
	h->t = &Tlist;
	Tlist.ref++;
	l = H2D(List*, h);
	l->tail = H;
	l->t = &Tptr;
	Tptr.ref++;
	e->ref++;
	*(WORD**)l->data = elem;
	return l;
}

static
PElement*
elistelement1(Prefab_Environ *e, Prefab_Element *elem, Prefab_Element *new, enum Elementtype kind)
{
	int first;
	PElement *pelem;
	List *atom;

	if(badenviron(e, 0))
		return H;

	gchalt++;
	first = 0;
	if(new == H)
		atom = H;
	else
		atom = prefabwrap(new);
	if(elem == H){
		pelem = mkelement(e, kind);
		elem = &pelem->e;
		pelem->first = H;
		pelem->nkids = 0;
	}else
		pelem = (PElement*)elem;
	if(atom == H)
		goto Return;

	if(elem->kids.v != pelem->first)
		error("list Element has been modified externally");
	if(elem->kids.v == H){
		elem->kids.v = atom;
		pelem->first = atom;
		pelem->last = atom;
		pelem->vfirst = atom;
		pelem->vlast = atom;
		first = 1;
	}
	if(new->kind.v != ESeparator && DxL(elem->r)==0){
		elem->r = new->r;
		pelem->drawpt.x = elem->r.min.x.v;
		pelem->drawpt.y = elem->r.min.y.v;
	}
	pelem->nkids++;
	if(first)
		goto Return;
	pelem->last->tail = atom;
	pelem->last = atom;
	pelem->vlast = atom;
	if(new->kind.v != ESeparator){
		if(kind == EVertical){
			elem->r.max.y.v += DyL(new->r);
			if(elem->r.min.x.v > new->r.min.x.v)
				elem->r.min.x.v = new->r.min.x.v;
			if(elem->r.max.x.v < new->r.max.x.v)
				elem->r.max.x.v = new->r.max.x.v;
		}else{
			elem->r.max.x.v += DxL(new->r);
			if(elem->r.min.y.v > new->r.min.y.v)
				elem->r.min.y.v = new->r.min.y.v;
			if(elem->r.max.y.v < new->r.max.y.v)
				elem->r.max.y.v = new->r.max.y.v;
		}
	}
	pelem->pkind = kind;

    Return:
	gchalt--;
	return pelem;
}

PElement*
elistelement(Prefab_Environ *e, Prefab_Element *new, enum Elementtype kind)
{
	return elistelement1(e, H, new, kind);
}

PElement*
appendelist(Prefab_Element *elem, Prefab_Element *new)
{
	if(elem->kind.v != EVertical && elem->kind.v != EHorizontal){
		kwerrstr("appendelist to non-list");
		return H;
	}
	return elistelement1(elem->environ.v, elem, new, elem->kind.v);
}
