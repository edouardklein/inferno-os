/*
 * Retained OpenGL presentation and screen composition for Inferno's X11 host.
 * libmemdraw keeps the software path for other formats and masked primitives.
 * Load GL at runtime so headless and X11-only installations keep working.
 */
#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stddef.h>
#include <dlfcn.h>
#include <pthread.h>
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <GL/gl.h>
#include <GL/glx.h>
#include "gpu-x11.h"

static struct {
    void *library;
    Display *display;
    Window window;
    GLXContext context;
    GLuint texture, source, framebuffer;
    int width, height, doublebuffer, initialized;
    int maximum;
    GLXContext (*create)(Display *, XVisualInfo *, GLXContext, Bool);
    Bool (*current)(Display *, GLXDrawable, GLXContext);
    void (*destroy)(Display *, GLXContext);
    int (*config)(Display *, XVisualInfo *, int, int *);
    void (*swap)(Display *, GLXDrawable);
    const GLubyte *(*string)(GLenum);
    GLenum (*error)(void);
    void (*get)(GLenum, GLint *);
    void (*gentextures)(GLsizei, GLuint *);
    void (*deletetextures)(GLsizei, const GLuint *);
    void (*bind)(GLenum, GLuint);
    void (*parameter)(GLenum, GLenum, GLint);
    void (*image)(GLenum, GLint, GLint, GLsizei, GLsizei, GLint, GLenum, GLenum, const void *);
    void (*subimage)(GLenum, GLint, GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, const void *);
    void (*pixelstore)(GLenum, GLint);
    void (*pixeltransfer)(GLenum, GLfloat);
    void (*viewport)(GLint, GLint, GLsizei, GLsizei);
    void (*matrix)(GLenum);
    void (*identity)(void);
    void (*loadmatrix)(const GLfloat *);
    void (*enable)(GLenum);
    void (*disable)(GLenum);
    void (*begin)(GLenum);
    void (*end)(void);
    void (*texcoord)(GLfloat, GLfloat);
    void (*vertex)(GLfloat, GLfloat);
    void (*drawbuffer)(GLenum);
    void (*readbuffer)(GLenum);
    void (*readpixels)(GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, void *);
    void (*color)(GLubyte, GLubyte, GLubyte, GLubyte);
    void (*blend)(GLenum, GLenum);
    void (*blendseparate)(GLenum, GLenum, GLenum, GLenum);
    void (*clearcolor)(GLfloat, GLfloat, GLfloat, GLfloat);
    void (*clear)(GLbitfield);
    void (*enableclient)(GLenum);
    void (*disableclient)(GLenum);
    void (*vertexpointer)(GLint, GLenum, GLsizei, const void *);
    void (*colorpointer)(GLint, GLenum, GLsizei, const void *);
    void (*texcoordpointer)(GLint, GLenum, GLsizei, const void *);
    void (*drawarrays)(GLenum, GLint, GLsizei);
    void (*genframebuffers)(GLsizei, GLuint *);
    void (*deleteframebuffers)(GLsizei, const GLuint *);
    void (*bindframebuffer)(GLenum, GLuint);
    void (*attach)(GLenum, GLenum, GLenum, GLuint, GLint);
    void (*blit)(GLint, GLint, GLint, GLint, GLint, GLint, GLint, GLint, GLbitfield, GLenum);
    GLenum (*status)(GLenum);
    void (*flush)(void);
} gpu;

typedef struct PaintTexture PaintTexture;
typedef struct PaintTarget PaintTarget;
struct PaintTexture {
    int slot, width, height;
    GLuint texture;
    PaintTexture *next;
};
struct PaintTarget {
    const void *key;
    int width, height, back_width, back_height, atlas_side, ready, drawing;
    GLuint texture, framebuffer;
    GLuint back_texture, back_framebuffer;
    PaintTexture *textures;
    PaintTarget *next;
    unsigned long uploads, upload_bytes, draws, vertices, presents, readbacks;
};
static PaintTarget *paint_targets;
static void closepaint(PaintTarget *target, int release_objects);

static PaintTarget *
findpaint(const void *key)
{
    PaintTarget *target;
    if (!key) return NULL;
    for (target = paint_targets; target; target = target->next)
        if (target->key == key) return target;
    return NULL;
}

#define LOAD(field, symbol) do { \
    *(void **)(&gpu.field) = dlsym(gpu.library, symbol); \
    if (!gpu.field) goto failed; \
} while (0)

static int init_x_error;

static int
initerror(Display *display, XErrorEvent *error)
{
    (void)display; (void)error;
    init_x_error = 1;
    return 0;
}

static void
closegl(void)
{
    int current = gpu.context && gpu.current(gpu.display, gpu.window, gpu.context);
    /* Destroying a lost context releases its GL objects. Always release the
     * host-side target registry, even when that context cannot be rebound. */
    while (paint_targets) closepaint(paint_targets, current);
    if (gpu.context) {
        if (current) {
            if (gpu.framebuffer) gpu.deleteframebuffers(1, &gpu.framebuffer);
            if (gpu.source) gpu.deletetextures(1, &gpu.source);
            if (gpu.texture) gpu.deletetextures(1, &gpu.texture);
            gpu.current(gpu.display, None, NULL);
        }
        gpu.destroy(gpu.display, gpu.context);
    }
    if (gpu.library) dlclose(gpu.library);
    memset(&gpu, 0, sizeof gpu);
}

/* Return -1 only when the caller explicitly required an unavailable renderer. */
static int
initgl(void *display, unsigned long window, unsigned long visual, int width, int height)
{
    const char *mode = getenv("TAIJIOS_GPU");
    const char *renderer;
    XVisualInfo wanted, *info = NULL;
    int count, usegl = 0, maximum = 0;
    int trapped = 0;
    XErrorHandler previous = NULL;
    int required = mode && !strcmp(mode, "required");

    if (mode && (!strcmp(mode, "off") || !strcmp(mode, "0"))) return 0;
    if (mode && strcmp(mode, "auto") && strcmp(mode, "on") &&
        strcmp(mode, "1") && !required) {
        fprintf(stderr, "emu: TAIJIOS_GPU must be auto, on, off or required\n");
        return -1;
    }
    /* GLX registers Xlib display-close callbacks. Their code must remain
     * mapped after our contexts are destroyed, until XCloseDisplay runs. */
    gpu.library = dlopen("libGL.so.1", RTLD_NOW | RTLD_LOCAL | RTLD_NODELETE);
    if (!gpu.library) goto failed;
    LOAD(create, "glXCreateContext");
    LOAD(current, "glXMakeCurrent");
    LOAD(destroy, "glXDestroyContext");
    LOAD(config, "glXGetConfig");
    LOAD(swap, "glXSwapBuffers");
    LOAD(string, "glGetString");
    LOAD(error, "glGetError");
    LOAD(get, "glGetIntegerv");
    LOAD(gentextures, "glGenTextures");
    LOAD(deletetextures, "glDeleteTextures");
    LOAD(bind, "glBindTexture");
    LOAD(parameter, "glTexParameteri");
    LOAD(image, "glTexImage2D");
    LOAD(subimage, "glTexSubImage2D");
    LOAD(pixelstore, "glPixelStorei");
    LOAD(pixeltransfer, "glPixelTransferf");
    LOAD(viewport, "glViewport");
    LOAD(matrix, "glMatrixMode");
    LOAD(identity, "glLoadIdentity");
    LOAD(loadmatrix, "glLoadMatrixf");
    LOAD(enable, "glEnable");
    LOAD(disable, "glDisable");
    LOAD(begin, "glBegin");
    LOAD(end, "glEnd");
    LOAD(texcoord, "glTexCoord2f");
    LOAD(vertex, "glVertex2f");
    LOAD(drawbuffer, "glDrawBuffer");
    LOAD(readbuffer, "glReadBuffer");
    LOAD(readpixels, "glReadPixels");
    LOAD(color, "glColor4ub");
    LOAD(blend, "glBlendFunc");
    LOAD(blendseparate, "glBlendFuncSeparate");
    LOAD(clearcolor, "glClearColor");
    LOAD(clear, "glClear");
    LOAD(enableclient, "glEnableClientState");
    LOAD(disableclient, "glDisableClientState");
    LOAD(vertexpointer, "glVertexPointer");
    LOAD(colorpointer, "glColorPointer");
    LOAD(texcoordpointer, "glTexCoordPointer");
    LOAD(drawarrays, "glDrawArrays");
    LOAD(genframebuffers, "glGenFramebuffers");
    LOAD(deleteframebuffers, "glDeleteFramebuffers");
    LOAD(bindframebuffer, "glBindFramebuffer");
    LOAD(attach, "glFramebufferTexture2D");
    LOAD(blit, "glBlitFramebuffer");
    LOAD(status, "glCheckFramebufferStatus");
    LOAD(flush, "glFlush");
    gpu.display = display;
    gpu.window = window;
    /* Initialization precedes the input/expose threads. Catch GLX protocol
     * failures here so auto mode can still start on an X11-only server. */
    XSync(display, False);
    init_x_error = 0;
    previous = XSetErrorHandler(initerror);
    trapped = 1;
    wanted.visualid = visual;
    info = XGetVisualInfo(display, VisualIDMask, &wanted, &count);
    if (!info || !count || gpu.config(display, info, GLX_USE_GL, &usegl) || !usegl) goto failed;
    gpu.config(display, info, GLX_DOUBLEBUFFER, &gpu.doublebuffer);
    gpu.context = gpu.create(display, info, NULL, True);
    XSync(display, False);
    XFree(info);
    info = NULL;
    if (init_x_error || !gpu.context || !gpu.current(display, window, gpu.context)) goto failed;
    renderer = (const char *)gpu.string(GL_RENDERER);
    if (!renderer) goto failed;
    /* Auto does not mistake Mesa's software renderer for a physical GPU. */
    if (strstr(renderer, "llvmpipe") || strstr(renderer, "softpipe") ||
        strstr(renderer, "Software") || strstr(renderer, "SWR") ||
        strstr(renderer, "SwiftShader") || strstr(renderer, "lavapipe")) {
        if (!mode || !strcmp(mode, "auto") || required) goto failed;
    }
    gpu.get(GL_MAX_TEXTURE_SIZE, &maximum);
    gpu.maximum = maximum;
    if (width <= 0 || height <= 0 || width > maximum || height > maximum) goto failed;
    gpu.width = width;
    gpu.height = height;
    gpu.disable(GL_DITHER);
    gpu.gentextures(1, &gpu.texture);
    gpu.bind(GL_TEXTURE_2D, gpu.texture);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    /* GL_RGB deliberately discards the unused high byte in XRGB frames. */
    gpu.image(GL_TEXTURE_2D, 0, GL_RGB, width, height, 0, GL_BGRA, GL_UNSIGNED_BYTE, NULL);
    if (!gpu.texture || gpu.error() != GL_NO_ERROR) goto failed;
    gpu.genframebuffers(1, &gpu.framebuffer);
    gpu.bindframebuffer(GL_FRAMEBUFFER, gpu.framebuffer);
    gpu.attach(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, gpu.texture, 0);
    if (!gpu.framebuffer || gpu.status(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) goto failed;
    gpu.bindframebuffer(GL_FRAMEBUFFER, 0);
    gpu.gentextures(1, &gpu.source);
    if (!gpu.source || gpu.error() != GL_NO_ERROR) goto failed;
    gpu.current(display, None, NULL);
    XSync(display, False);
    if (init_x_error) goto failed;
    XSetErrorHandler(previous);
    fprintf(stderr, "emu: OpenGL presenter: %s (GPU screen compositor)\n", renderer);
    atexit(taijigpuclose);
    return 1;

failed:
    if (info) XFree(info);
    closegl();
    if (trapped) {
        XSync(display, False);
        XSetErrorHandler(previous);
    }
    if (mode && strcmp(mode, "auto"))
        fprintf(stderr, "emu: OpenGL presenter unavailable%s\n", required ? " (required)" : "; using X11");
    return required ? -1 : 0;
}

static int
presentgl(const unsigned char *pixels, int stride, int left, int top, int right, int bottom)
{
    int ok;
    if (!gpu.context) return 0;
    if (!gpu.current(gpu.display, gpu.window, gpu.context)) return -1;
    gpu.bind(GL_TEXTURE_2D, gpu.texture);
    if (pixels) {
        gpu.pixelstore(GL_UNPACK_ALIGNMENT, 4);
        gpu.pixelstore(GL_UNPACK_ROW_LENGTH, stride / 4);
        if (!gpu.initialized) {
            left = top = 0;
            right = gpu.width;
            bottom = gpu.height;
        }
        gpu.subimage(GL_TEXTURE_2D, 0, left, top, right - left, bottom - top,
                     GL_BGRA, GL_UNSIGNED_BYTE, pixels + top * stride + left * 4);
        gpu.pixelstore(GL_UNPACK_ROW_LENGTH, 0);
    } else if (!gpu.initialized) {
        gpu.current(gpu.display, None, NULL);
        return -1;
    }
    gpu.viewport(0, 0, gpu.width, gpu.height);
    gpu.drawbuffer(gpu.doublebuffer ? GL_BACK : GL_FRONT);
    gpu.disable(GL_DEPTH_TEST);
    gpu.disable(GL_BLEND);
    gpu.enable(GL_TEXTURE_2D);
    gpu.color(255, 255, 255, 255);
    gpu.matrix(GL_PROJECTION);
    gpu.identity();
    gpu.matrix(GL_MODELVIEW);
    gpu.identity();
    /* CPU rows are top-down; map row zero to the top of the window. */
    gpu.begin(GL_QUADS);
    gpu.texcoord(0, 0); gpu.vertex(-1, 1);
    gpu.texcoord(1, 0); gpu.vertex(1, 1);
    gpu.texcoord(1, 1); gpu.vertex(1, -1);
    gpu.texcoord(0, 1); gpu.vertex(-1, -1);
    gpu.end();
    ok = gpu.error() == GL_NO_ERROR;
    if (ok) {
        if (gpu.doublebuffer) gpu.swap(gpu.display, gpu.window);
        else gpu.flush();
        gpu.initialized = 1;
    }
    gpu.current(gpu.display, None, NULL);
    return ok ? 1 : -1;
}

static int
drawgl(const TaijiGpuDraw *draw)
{
    int ok, width = draw->right - draw->left, height = draw->bottom - draw->top;
    GLenum format, storage;
    GLfloat left, top, right, bottom;
    GLfloat u0 = 0, v0 = 0, u1 = 1, v1 = 1;
    PaintTarget *source = findpaint(draw->source_key);
    if (!gpu.context) return 0;
    if (draw->source_key && (!source || !source->ready || width <= 0 || height <= 0 ||
        draw->source_x < 0 || draw->source_y < 0 ||
        draw->source_x > source->width - width || draw->source_y > source->height - height))
        return -1;
    if (!gpu.current(gpu.display, gpu.window, gpu.context)) return -1;
    if (!draw->screen_current || !gpu.initialized) {
        gpu.bind(GL_TEXTURE_2D, gpu.texture);
        gpu.pixelstore(GL_UNPACK_ALIGNMENT, 4);
        gpu.pixelstore(GL_UNPACK_ROW_LENGTH, gpu.width);
        gpu.subimage(GL_TEXTURE_2D, 0, 0, 0, gpu.width, gpu.height,
                     GL_BGRA, GL_UNSIGNED_BYTE, draw->screen);
        gpu.pixelstore(GL_UNPACK_ROW_LENGTH, 0);
    }
    if (source) {
        gpu.bind(GL_TEXTURE_2D, source->texture);
        gpu.enable(GL_TEXTURE_2D);
        gpu.color(255, 255, 255, 255);
        u0 = (GLfloat)draw->source_x / source->width;
        v0 = (GLfloat)draw->source_y / source->height;
        u1 = (GLfloat)(draw->source_x + width) / source->width;
        v1 = (GLfloat)(draw->source_y + height) / source->height;
    } else if (draw->source) {
        format = draw->format == 1 ? GL_RGBA :
                 draw->format == 2 || draw->format == 3 ? GL_BGRA :
                 draw->format == 4 ? GL_BGR : GL_RGB;
        storage = draw->format == 1 || draw->format == 2 ? GL_RGBA : GL_RGB;
        gpu.bind(GL_TEXTURE_2D, gpu.source);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
        gpu.pixelstore(GL_UNPACK_ALIGNMENT, 4);
        gpu.pixelstore(GL_UNPACK_ROW_LENGTH, draw->stride / (draw->format <= 3 ? 4 : 3));
        /* Memimage rows are word-aligned: rounding the row length down to
         * whole pixels and back up to four bytes preserves RGB24 padding. */
        gpu.image(GL_TEXTURE_2D, 0, storage, width, height, 0,
                  format, GL_UNSIGNED_BYTE, draw->source);
        gpu.pixelstore(GL_UNPACK_ROW_LENGTH, 0);
        gpu.enable(GL_TEXTURE_2D);
        gpu.color(255, 255, 255, 255);
    } else {
        gpu.disable(GL_TEXTURE_2D);
        gpu.color(draw->color >> 24, draw->color >> 16, draw->color >> 8, draw->color);
    }
    gpu.bindframebuffer(GL_FRAMEBUFFER, gpu.framebuffer);
    gpu.drawbuffer(GL_COLOR_ATTACHMENT0);
    gpu.viewport(0, 0, gpu.width, gpu.height);
    gpu.disable(GL_DEPTH_TEST);
    /* Inferno's Porter-Duff operators encode SinD, SoutD, DinS and DoutS
     * in bits 3, 1, 2 and 0. The screen has no alpha: Ad is always one, so SoutD
     * contributes zero and SinD contributes the premultiplied source. */
    gpu.enable(GL_BLEND);
    gpu.blend((draw->op & 8) ? GL_ONE : GL_ZERO,
              (draw->op & 5) == 5 ? GL_ONE :
              (draw->op & 4) ? GL_SRC_ALPHA :
              (draw->op & 1) ? GL_ONE_MINUS_SRC_ALPHA : GL_ZERO);
    gpu.matrix(GL_PROJECTION); gpu.identity();
    gpu.matrix(GL_MODELVIEW); gpu.identity();
    /* The texture and guest both keep row zero first. Rendering top-down
     * guest coordinates into the FBO's lower rows also makes readback exact. */
    left = 2.0f * draw->left / gpu.width - 1.0f;
    right = 2.0f * draw->right / gpu.width - 1.0f;
    top = 2.0f * draw->top / gpu.height - 1.0f;
    bottom = 2.0f * draw->bottom / gpu.height - 1.0f;
    gpu.begin(GL_QUADS);
    gpu.texcoord(u0, v0); gpu.vertex(left, top);
    gpu.texcoord(u1, v0); gpu.vertex(right, top);
    gpu.texcoord(u1, v1); gpu.vertex(right, bottom);
    gpu.texcoord(u0, v1); gpu.vertex(left, bottom);
    gpu.end();
    ok = gpu.error() == GL_NO_ERROR;
    gpu.bindframebuffer(GL_FRAMEBUFFER, 0);
    if (ok) gpu.initialized = 1;
    gpu.current(gpu.display, None, NULL);
    return ok ? 1 : -1;
}

static int
readgl(unsigned char *pixels, int stride)
{
    int ok;
    if (!gpu.context || !gpu.initialized ||
        !gpu.current(gpu.display, gpu.window, gpu.context)) return 0;
    gpu.bindframebuffer(GL_FRAMEBUFFER, gpu.framebuffer);
    gpu.readbuffer(GL_COLOR_ATTACHMENT0);
    gpu.pixelstore(GL_PACK_ALIGNMENT, 4);
    gpu.pixelstore(GL_PACK_ROW_LENGTH, stride / 4);
    gpu.readpixels(0, 0, gpu.width, gpu.height, GL_BGRA, GL_UNSIGNED_BYTE, pixels);
    gpu.pixelstore(GL_PACK_ROW_LENGTH, 0);
    ok = gpu.error() == GL_NO_ERROR;
    gpu.bindframebuffer(GL_FRAMEBUFFER, 0);
    gpu.current(gpu.display, None, NULL);
    return ok;
}

static void
closepaint(PaintTarget *target, int release_objects)
{
    PaintTarget **link;
    PaintTexture *texture, *next;
    for (link = &paint_targets; *link && *link != target; link = &(*link)->next) {}
    if (!*link) return;
    *link = target->next;
    for (texture = target->textures; texture; texture = next) {
        next = texture->next;
        if (release_objects && texture->texture) gpu.deletetextures(1, &texture->texture);
        free(texture);
    }
    if (release_objects) {
        if (target->framebuffer) gpu.deleteframebuffers(1, &target->framebuffer);
        if (target->texture) gpu.deletetextures(1, &target->texture);
        if (target->back_framebuffer) gpu.deleteframebuffers(1, &target->back_framebuffer);
        if (target->back_texture) gpu.deletetextures(1, &target->back_texture);
    }
    if (getenv("TAIJIOS_PAINT_DIAGNOSTIC"))
        fprintf(stderr, "emu: GPU paint: %lu draws, %lu vertices, %lu texture uploads (%lu bytes), %lu presents, %lu readbacks\n",
                target->draws, target->vertices, target->uploads, target->upload_bytes,
                target->presents, target->readbacks);
    free(target);
}

static int
openpaint(const void *key, int atlas_side)
{
    PaintTarget *target;
    if (!key || atlas_side <= 0 || atlas_side > gpu.maximum || findpaint(key)) return 0;
    target = calloc(1, sizeof *target);
    if (!target) return 0;
    target->key = key;
    target->atlas_side = atlas_side;
    target->next = paint_targets;
    paint_targets = target;
    return gpu.maximum;
}

static int
texturepaint(PaintTarget *target, int slot, int width, int height,
             int x, int y, int columns, int rows, const unsigned int *pixels)
{
    PaintTexture *texture;
    if (!target || slot < -1 || slot > 4095 || width <= 0 || height <= 0 ||
        width > gpu.maximum || height > gpu.maximum || x < 0 || y < 0 ||
        columns <= 0 || rows <= 0 || columns > width || rows > height ||
        x > width - columns || y > height - rows || !pixels ||
        (slot == -1 && (width != target->atlas_side || height != target->atlas_side))) return 0;
    for (texture = target->textures; texture && texture->slot != slot; texture = texture->next) {}
    if (!texture) {
        texture = calloc(1, sizeof *texture);
        if (!texture) return 0;
        texture->slot = slot;
        texture->next = target->textures;
        target->textures = texture;
        gpu.gentextures(1, &texture->texture);
    }
    gpu.bind(GL_TEXTURE_2D, texture->texture);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    gpu.pixelstore(GL_UNPACK_ALIGNMENT, 4);
    gpu.pixelstore(GL_UNPACK_ROW_LENGTH, 0);
    if (texture->width != width || texture->height != height) {
        gpu.image(GL_TEXTURE_2D, 0, GL_RGBA8, width, height, 0, GL_BGRA, GL_UNSIGNED_BYTE, NULL);
        if (gpu.error() != GL_NO_ERROR) return 0;
        texture->width = width; texture->height = height;
    }
    /* The protocol's numeric ARGB words are independent of host byte order. */
    gpu.subimage(GL_TEXTURE_2D, 0, x, y, columns, rows, GL_BGRA, GL_UNSIGNED_INT_8_8_8_8_REV, pixels);
    if (gpu.error() != GL_NO_ERROR) return 0;
    target->uploads++;
    target->upload_bytes += (unsigned long)columns * rows * 4;
    return 1;
}

static int
resizepaint(PaintTarget *target, int width, int height)
{
    if (width <= 0 || height <= 0 || width > gpu.maximum || height > gpu.maximum) return 0;
    if (target->drawing) return target->back_width == width && target->back_height == height;
    if (!target->back_texture) gpu.gentextures(1, &target->back_texture);
    if (!target->back_framebuffer) gpu.genframebuffers(1, &target->back_framebuffer);
    if (target->back_width != width || target->back_height != height) {
        gpu.bind(GL_TEXTURE_2D, target->back_texture);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
        gpu.image(GL_TEXTURE_2D, 0, GL_RGBA8, width, height, 0, GL_RGBA, GL_UNSIGNED_BYTE, NULL);
        if (gpu.error() != GL_NO_ERROR) return 0;
        target->back_width = width; target->back_height = height;
    }
    gpu.bindframebuffer(GL_FRAMEBUFFER, target->back_framebuffer);
    gpu.attach(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, target->back_texture, 0);
    if (!target->back_texture || !target->back_framebuffer ||
        gpu.status(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE || gpu.error() != GL_NO_ERROR) return 0;
    gpu.drawbuffer(GL_COLOR_ATTACHMENT0);
    /* Keep the last complete frame visible while guest batches arrive. Copy
     * retained pixels on the GPU once, then apply only the damaged triangles. */
    if (target->ready && target->width == width && target->height == height) {
        gpu.bindframebuffer(GL_READ_FRAMEBUFFER, target->framebuffer);
        gpu.readbuffer(GL_COLOR_ATTACHMENT0);
        gpu.blit(0, 0, width, height, 0, 0, width, height, GL_COLOR_BUFFER_BIT, GL_NEAREST);
        gpu.bindframebuffer(GL_FRAMEBUFFER, target->back_framebuffer);
    } else {
        gpu.clearcolor(0, 0, 0, 0);
        gpu.clear(GL_COLOR_BUFFER_BIT);
    }
    if (gpu.error() != GL_NO_ERROR) return 0;
    target->drawing = 1;
    return 1;
}

static int
drawpaint(PaintTarget *target, int width, int height, int slot, int smooth,
          int atlas, const TaijiGpuVertex *vertices, int count)
{
    PaintTexture *texture;
    int index;
    if (!target || !vertices || count <= 0 || count % 3 || count > 1048576 ||
        (atlas ? slot != -1 : slot < 0)) return 0;
    for (texture = target->textures; texture && texture->slot != slot; texture = texture->next) {}
    if (!texture) return 0;
    for (index = 0; index < count; index++)
        if (!isfinite(vertices[index].x) || !isfinite(vertices[index].y) ||
            !isfinite(vertices[index].u) || !isfinite(vertices[index].v)) return 0;
    if (!resizepaint(target, width, height)) return 0;
    gpu.bindframebuffer(GL_FRAMEBUFFER, target->back_framebuffer);
    gpu.drawbuffer(GL_COLOR_ATTACHMENT0);
    gpu.viewport(0, 0, width, height);
    gpu.disable(GL_DEPTH_TEST);
    gpu.disable(GL_CULL_FACE);
    gpu.disable(GL_SCISSOR_TEST);
    gpu.enable(GL_BLEND);
    /* Input textures/colours are straight alpha; the retained render target
     * stores premultiplied RGBA for the ordinary Draw compositor. */
    gpu.blendseparate(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA, GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    gpu.enable(GL_TEXTURE_2D);
    gpu.bind(GL_TEXTURE_2D, texture->texture);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, smooth ? GL_LINEAR : GL_NEAREST);
    gpu.parameter(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, smooth ? GL_LINEAR : GL_NEAREST);
    gpu.matrix(GL_PROJECTION); gpu.identity();
    gpu.matrix(GL_MODELVIEW); gpu.identity();
    /* Transform authored top-down pixels into the FBO's matching row order. */
    gpu.enableclient(GL_VERTEX_ARRAY);
    gpu.enableclient(GL_COLOR_ARRAY);
    gpu.enableclient(GL_TEXTURE_COORD_ARRAY);
    gpu.vertexpointer(2, GL_FLOAT, sizeof *vertices, &vertices[0].x);
    gpu.colorpointer(4, GL_UNSIGNED_BYTE, sizeof *vertices, &vertices[0].r);
    gpu.texcoordpointer(2, GL_FLOAT, sizeof *vertices, &vertices[0].u);
    /* The matrix is supplied explicitly to avoid rewriting or copying vertices. */
    {
        GLfloat matrix[16] = {2.0f / width, 0, 0, 0, 0, 2.0f / height, 0, 0,
                              0, 0, 1, 0, -1, -1, 0, 1};
        gpu.loadmatrix(matrix);
    }
    gpu.drawarrays(GL_TRIANGLES, 0, count);
    gpu.disableclient(GL_TEXTURE_COORD_ARRAY);
    gpu.disableclient(GL_COLOR_ARRAY);
    gpu.disableclient(GL_VERTEX_ARRAY);
    if (gpu.error() != GL_NO_ERROR) return 0;
    target->draws++; target->vertices += count;
    return 1;
}

static int
presentpaint(PaintTarget *target, int width, int height)
{
    GLuint texture, framebuffer;
    int old_width, old_height;
    if (!target || !target->drawing || width != target->back_width || height != target->back_height) return 0;
    gpu.flush();
    if (gpu.error() != GL_NO_ERROR) return 0;
    texture = target->texture; framebuffer = target->framebuffer;
    old_width = target->width; old_height = target->height;
    target->texture = target->back_texture; target->framebuffer = target->back_framebuffer;
    target->width = width; target->height = height;
    target->back_texture = texture; target->back_framebuffer = framebuffer;
    target->back_width = old_width; target->back_height = old_height;
    target->drawing = 0; target->ready = 1;
    target->presents++;
    return 1;
}

static int
readpaint(PaintTarget *target, unsigned char *pixels,
          int width, int height, int stride, int format)
{
    if (!target || !target->ready || !pixels ||
        width != target->width || height != target->height ||
        stride < (long)width * 4 || stride % 4 || format < 1 || format > 3) return 0;
    gpu.bindframebuffer(GL_FRAMEBUFFER, target->framebuffer);
    gpu.readbuffer(GL_COLOR_ATTACHMENT0);
    gpu.pixelstore(GL_PACK_ALIGNMENT, 4);
    gpu.pixelstore(GL_PACK_ROW_LENGTH, stride / 4);
    gpu.readpixels(0, 0, width, height,
                   format == 1 ? GL_RGBA : GL_BGRA, GL_UNSIGNED_BYTE, pixels);
    gpu.pixelstore(GL_PACK_ROW_LENGTH, 0);
    if (gpu.error() != GL_NO_ERROR) return 0;
    target->readbacks++;
    return 1;
}

static int
loadpaint(PaintTarget *target, const unsigned char *pixels,
          int width, int height, int stride, int format)
{
    if (!target || !target->ready || !pixels ||
        width != target->width || height != target->height ||
        stride < (long)width * 4 || stride % 4 || format < 1 || format > 3) return 0;
    gpu.bind(GL_TEXTURE_2D, target->texture);
    gpu.pixelstore(GL_UNPACK_ALIGNMENT, 4);
    gpu.pixelstore(GL_UNPACK_ROW_LENGTH, stride / 4);
    if (format == 3) {
        gpu.pixeltransfer(GL_ALPHA_SCALE, 0);
        gpu.pixeltransfer(GL_ALPHA_BIAS, 1);
    }
    gpu.subimage(GL_TEXTURE_2D, 0, 0, 0, width, height,
                  format == 1 ? GL_RGBA : GL_BGRA, GL_UNSIGNED_BYTE, pixels);
    if (format == 3) {
        gpu.pixeltransfer(GL_ALPHA_SCALE, 1);
        gpu.pixeltransfer(GL_ALPHA_BIAS, 0);
    }
    gpu.pixelstore(GL_UNPACK_ROW_LENGTH, 0);
    if (gpu.error() != GL_NO_ERROR) return 0;
    target->uploads++;
    target->upload_bytes += (unsigned long)width * height * 4;
    return 1;
}

/* GL's loader and drivers need more stack than an ordinary Inferno kproc.
 * The X11 host starts this worker with KPX11. Requests borrow their pixel
 * bytes until completion, while the caller holds the Draw display lock.
 */
static pthread_mutex_t callers = PTHREAD_MUTEX_INITIALIZER;
static pthread_mutex_t requests = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t wake = PTHREAD_COND_INITIALIZER;
static pthread_cond_t done = PTHREAD_COND_INITIALIZER;
static struct {
    int operation, result;
    void *display;
    unsigned long window, visual;
    int width, height, stride, left, top, right, bottom;
    const unsigned char *pixels;
    unsigned char *readback;
    TaijiGpuDraw draw;
    const void *paint_key;
    const unsigned int *paint_pixels;
    const TaijiGpuVertex *vertices;
    int slot, columns, rows, smooth, atlas, count;
} job;

void
taijigpuworker(void *unused)
{
    (void)unused;
    pthread_mutex_lock(&requests);
    for (;;) {
        while (!job.operation) pthread_cond_wait(&wake, &requests);
        if (job.operation == 1)
            job.result = initgl(job.display, job.window, job.visual, job.width, job.height);
        else if (job.operation == 2) {
            XLockDisplay(gpu.display);
            job.result = presentgl(job.pixels, job.stride, job.left, job.top, job.right, job.bottom);
            XUnlockDisplay(gpu.display);
        } else if (job.operation == 4) {
            XLockDisplay(gpu.display);
            job.result = drawgl(&job.draw);
            XUnlockDisplay(gpu.display);
        } else if (job.operation == 5) {
            XLockDisplay(gpu.display);
            job.result = readgl(job.readback, job.stride);
            XUnlockDisplay(gpu.display);
        } else if (job.operation >= 10 && job.operation <= 16) {
            job.result = 0;
            if (gpu.context) {
                XLockDisplay(gpu.display);
                if (gpu.current(gpu.display, gpu.window, gpu.context)) {
                    PaintTarget *target = findpaint(job.paint_key);
                    if (job.operation == 10)
                        job.result = openpaint(job.paint_key, job.width);
                    else if (job.operation == 11)
                        job.result = texturepaint(target, job.slot, job.width, job.height,
                            job.left, job.top, job.columns, job.rows, job.paint_pixels);
                    else if (job.operation == 12)
                        job.result = drawpaint(target, job.width, job.height, job.slot,
                            job.smooth, job.atlas, job.vertices, job.count);
                    else if (job.operation == 13)
                        job.result = presentpaint(target, job.width, job.height);
                    else if (job.operation == 14)
                        job.result = readpaint(target, job.readback,
                            job.width, job.height, job.stride, job.slot);
                    else if (job.operation == 16)
                        job.result = loadpaint(target, job.pixels,
                            job.width, job.height, job.stride, job.slot);
                    else if (target) {
                        closepaint(target, 1);
                        job.result = 1;
                    }
                    gpu.bindframebuffer(GL_FRAMEBUFFER, 0);
                    gpu.current(gpu.display, None, NULL);
                }
                XUnlockDisplay(gpu.display);
            }
        } else {
            closegl();
            job.result = 0;
        }
        job.operation = 0;
        pthread_cond_signal(&done);
    }
}

/* Enter with both locks held; return with both released. */
static int
submit(int operation)
{
    int result;
    job.operation = operation;
    pthread_cond_signal(&wake);
    while (job.operation) pthread_cond_wait(&done, &requests);
    result = job.result;
    pthread_mutex_unlock(&requests);
    pthread_mutex_unlock(&callers);
    return result;
}

int
taijigpuinit(void *display, unsigned long window, unsigned long visual, int width, int height)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.display = display; job.window = window; job.visual = visual;
    job.width = width; job.height = height;
    return submit(1);
}

int
taijigpupresent(const unsigned char *pixels, int stride, int left, int top, int right, int bottom)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.pixels = pixels; job.stride = stride;
    job.left = left; job.top = top; job.right = right; job.bottom = bottom;
    return submit(2);
}

void
taijigpuclose(void)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    (void)submit(3);
}

int
taijigpudraw(const TaijiGpuDraw *draw)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.draw = *draw;
    return submit(4);
}

int
taijigpuread(unsigned char *pixels, int stride)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.readback = pixels; job.stride = stride;
    return submit(5);
}

int
taijigpupaintopen(const void *key, int atlas_side)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key; job.width = atlas_side;
    return submit(10);
}

int
taijigpupainttexture(const void *key, int slot, int width, int height,
                    int x, int y, int columns, int rows, const unsigned int *pixels)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key; job.slot = slot;
    job.width = width; job.height = height;
    job.left = x; job.top = y; job.columns = columns; job.rows = rows;
    job.paint_pixels = pixels;
    return submit(11);
}

int
taijigpupaintdraw(const void *key, int width, int height, int slot,
                 int smooth, int atlas, const TaijiGpuVertex *vertices, int count)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key; job.slot = slot;
    job.width = width; job.height = height; job.smooth = smooth; job.atlas = atlas;
    job.vertices = vertices; job.count = count;
    return submit(12);
}

int
taijigpupaintpresent(const void *key, int width, int height)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key; job.width = width; job.height = height;
    return submit(13);
}

int
taijigpupaintread(const void *key, unsigned char *pixels,
                 int width, int height, int stride, int format)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key; job.readback = pixels; job.stride = stride;
    job.width = width; job.height = height; job.slot = format;
    return submit(14);
}

int
taijigpupaintload(const void *key, const unsigned char *pixels,
                 int width, int height, int stride, int format)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key; job.pixels = pixels; job.stride = stride;
    job.width = width; job.height = height; job.slot = format;
    return submit(16);
}

void
taijigpupaintclose(const void *key)
{
    pthread_mutex_lock(&callers);
    pthread_mutex_lock(&requests);
    job.paint_key = key;
    (void)submit(15);
}
