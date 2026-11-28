/* Linux X11 renderer; requests borrow pixels until the worker completes. */
#ifndef TAIJIOS_GPU_X11_H
#define TAIJIOS_GPU_X11_H
typedef struct TaijiGpuDraw TaijiGpuDraw;
struct TaijiGpuDraw {
    const unsigned char *screen, *source;
    const void *source_key; /* GPU-backed Memimage; source bytes stay untouched */
    int source_x, source_y;
    int screen_current, stride, format, op;
    int left, top, right, bottom;
    unsigned int color; /* premultiplied RRGGBBAA for a solid source */
};
void taijigpuworker(void *unused);
int taijigpuinit(void *display, unsigned long window, unsigned long visual,
                int width, int height);
int taijigpupresent(const unsigned char *pixels, int stride,
                   int left, int top, int right, int bottom);
int taijigpudraw(const TaijiGpuDraw *draw);
int taijigpuread(unsigned char *pixels, int stride);
void taijigpuclose(void);

/* Typed native paint requests run on the same GL worker as screen composition.
 * All pointers are borrowed until the synchronous call returns. Keys identify
 * actual Draw images; their owner must close them before releasing the image. */
typedef struct TaijiGpuVertex TaijiGpuVertex;
struct TaijiGpuVertex {
    float x, y;
    unsigned char r, g, b, a;
    float u, v;
};
int taijigpupaintopen(const void *key, int atlas_side);
int taijigpupainttexture(const void *key, int slot, int width, int height,
                       int x, int y, int columns, int rows,
                       const unsigned int *pixels);
int taijigpupaintdraw(const void *key, int width, int height, int slot,
                    int smooth, int atlas, const TaijiGpuVertex *vertices, int count);
int taijigpupaintpresent(const void *key, int width, int height);
/* Formats match TaijiGpuDraw: 1 is RGBA; 2/3 are BGRA. Bounds must match. */
int taijigpupaintread(const void *key, unsigned char *pixels,
                     int width, int height, int stride, int format);
int taijigpupaintload(const void *key, const unsigned char *pixels,
                     int width, int height, int stride, int format);
void taijigpupaintclose(const void *key);
#endif
