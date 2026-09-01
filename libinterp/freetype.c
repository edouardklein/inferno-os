#include <lib9.h>
#include <kernel.h>

#include "interp.h"

#include "isa.h"

#include "runt.h"

#include "raise.h"
#include "freetypemod.h"
#include "freetype.h"


typedef struct Face Face;
struct Face {
	Freetype_Face	freetypeface;		/* limbo part */
	FTface		ftface;			/* private parts */
};

Type*	TMatrix;
Type*	TVector;
Type*	TFace;
Type*	TGlyph;

static uchar	Matrixmap[] = Freetype_Matrix_map;
static uchar	Vectormap[] = Freetype_Vector_map;
static uchar	Facemap[] = Freetype_Face_map;
static uchar	Glyphmap[] = Freetype_Glyph_map;

static void		freeface(Heap*, int);
static Face*	ckface(Freetype_Face*);

void
freetypemodinit(void)
{
	builtinmod("$Freetype", Freetypemodtab, Freetypemodlen);
	TMatrix = dtype(freeheap, sizeof(Freetype_Matrix), Matrixmap, sizeof(Matrixmap));
	TVector = dtype(freeheap, sizeof(Freetype_Vector), Vectormap, sizeof(Vectormap));
	TFace = dtype(freeface, sizeof(Face), Facemap, sizeof(Facemap));
	TGlyph = dtype(freeheap, sizeof(Freetype_Glyph), Glyphmap, sizeof(Glyphmap));
}

void
Face_haschar(void *fp)
{
	F_Face_haschar *f = fp;
	Face *face;

	f->ret.v->v = 0;
	face = ckface(f->face.v);
	release();
	f->ret.v->v = fthaschar(face->ftface, f->c.v);
	acquire();
}

void
Face_loadglyph(void *fp)
{
	F_Face_loadglyph *f = fp;
	Heap *h;
	Face *face;
	Freetype_Glyph *g;
	FTglyph ftg;
	int n, i, s1bpr, s2bpr;
	char *err;

	face = ckface(f->face.v);

	destroy(f->ret.v->v);
	f->ret.v->v = H;

	release();
	err = ftloadglyph(face->ftface, f->c.v, &ftg);
	acquire();
	if (err != nil) {
		kwerrstr(err);
		return;
	}

	h = heap(TGlyph);
	if (h == H) {
		kwerrstr(exNomem);
		return;
	}
	g = H2D(Freetype_Glyph*, h);
	n = ftg.width*ftg.height;
	h = heaparray(&Tbyte, n);
	if (h == H) {
		destroy(g);
		kwerrstr(exNomem);
		return;
	}
	g->bitmap.v = H2D(Array*, h);
	g->top.v = ftg.top;
	g->left.v = ftg.left;
	g->height.v = ftg.height;
	g->width.v = ftg.width;
	g->advance.x.v = ftg.advx;
	g->advance.y.v = ftg.advy;

	s1bpr = ftg.width;
	s2bpr = ftg.bpr;
	for (i = 0; i < ftg.height; i++)
		memcpy(g->bitmap.v->data+(i*s1bpr), ftg.bitmap+(i*s2bpr), s1bpr);
	f->ret.v->v = g;
}

void
Freetype_newface(void *fp)
{
	F_Freetype_newface *f = fp;
	Heap *h;
	Face *face;
	Freetype_Face *limboface;
	FTfaceinfo finfo;
	char *path;
	char *err;

	destroy(f->ret.v->v);
	f->ret.v->v = H;

	h = heapz(TFace);
	if (h == H) {
		kwerrstr(exNomem);
		return;
	}

	face = H2D(Face*, h);
	limboface = (Freetype_Face*)face;
	f->ret.v->v = limboface;
	path = strdup(string2c(f->path.v));	/* string2c() can call error() */
	release();
	err = ftnewface(path, f->index.v, &face->ftface, &finfo);
	acquire();
	free(path);
	if (err != nil) {
		f->ret.v->v = H;
		destroy(face);
		kwerrstr(err);
		return;
	}
	limboface->nfaces.v = finfo.nfaces;
	limboface->index.v = finfo.index;
	limboface->style.v = finfo.style;
	limboface->height.v = finfo.height;
	limboface->ascent.v = finfo.ascent;
	limboface->familyname.v = c2string(finfo.familyname, strlen(finfo.familyname));
	limboface->stylename.v = c2string(finfo.stylename, strlen(finfo.stylename));
	f->ret.v->v = limboface;
}

void
Freetype_newmemface(void *fp)
{
	F_Freetype_newmemface *f = fp;

	destroy(f->ret.v->v);
	f->ret.v->v = H;

	kwerrstr("not implemented");
}

void
Face_setcharsize(void *fp)
{
	F_Face_setcharsize *f = fp;
	Face *face;
	Freetype_Face *limboface;
	FTfaceinfo finfo;
	char *err;

	face = ckface(f->face.v);
	limboface = (Freetype_Face*)face;
	release();
	err = ftsetcharsize(face->ftface, f->pts.v, f->hdpi.v, f->vdpi.v, &finfo);
	acquire();
	if (err == nil) {
		limboface->height.v = finfo.height;
		limboface->ascent.v = finfo.ascent;
	}
	retstr(err, &f->ret.v->v);
}

void
Face_settransform(void *fp)
{
	F_Face_settransform *f = fp;
	FTmatrix *m = nil;
	FTvector *v = nil;
	Face *face;

	face = ckface(f->face.v);

	/*
	 * ftsettransform() has no error return
	 * we have one for consistency - but always nil for now
	 */
	destroy(f->ret.v->v);
	f->ret.v->v = H;

	if (f->m.v != H)
		m = (FTmatrix*)(f->m.v);
	if (f->v.v != H)
		v = (FTvector*)(f->v.v);
	release();
	ftsettransform(face->ftface, m, v);
	acquire();
}

static void
freeface(Heap *h, int swept)
{
	Face *face = H2D(Face*, h);

	if (!swept) {
		destroy(face->freetypeface.familyname.v);
		destroy(face->freetypeface.stylename.v);
	}
	release();
	ftdoneface(face->ftface);
	acquire();
	memset(&face->ftface, 0, sizeof(face->ftface));
}

static Face*
ckface(Freetype_Face *face)
{
	if (face == nil || face == H)
		error("nil Face");
	if (D2H(face)->t != TFace)
		error(exType);
	return (Face*)face;
}

