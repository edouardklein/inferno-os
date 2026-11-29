#include "dat.h"
#include "fns.h"

#if defined(__linux__) && defined(TAIJI_ZX)
#include "interp.h"
#include "isa.h"
#include "ziran_host.h"
#include "ziran_zx_module.h"
#include "zxrunt.h"
#include "draw.h"
#include "drawif.h"
#include "gpu-x11.h"
#include "zxwindow.h"
#include <pthread.h>
#include <time.h>

enum { NativeEvents = 64, NativeTitleBytes = 512, NativeDesktopWindows = 32 };

typedef struct ZxNativeEvent ZxNativeEvent;
struct ZxNativeEvent {
	int field[9]; /* kind, x, y, button, key, modifiers, width, height, text rune */
	vlong millis;
};

typedef struct ZxNativeDesktop ZxNativeDesktop;
struct ZxNativeDesktop {
	int fields[ZxnSnapshotFields];
	struct {
		int fields[ZxnWindowFields];
		char title[NativeTitleBytes + 1];
		char appid[NativeTitleBytes + 1];
	} windows[NativeDesktopWindows];
	int bound;
};

struct ZxNativeWindow {
	pthread_mutex_t lock;
	pthread_cond_t changed;
	ZxNativeRequest request;
	int closed, accepted;
	int opened, nextrow, width, height;
	int id;		/* process id; the manager binds the window image to it */
	ZxNativeEvent events[NativeEvents];
	uint in, out;
	HostField result[9];
	uchar text[UTFmax];
	vlong pointermillis;
	ZxNativeDesktop *desktop;
};

ZxNativeWindow *
zxwindownew(int role)
{
	ZxNativeWindow *window;
	pthread_condattr_t attr;
	int error;

	window = calloc(1, sizeof(*window));
	if(window == nil)
		return nil;
	window->pointermillis = -1;
	if(pthread_mutex_init(&window->lock, nil) != 0){
		free(window);
		return nil;
	}
	if(pthread_condattr_init(&attr) != 0){
		pthread_mutex_destroy(&window->lock);
		free(window);
		return nil;
	}
	error = pthread_condattr_setclock(&attr, CLOCK_MONOTONIC);
	if(error == 0)
		error = pthread_cond_init(&window->changed, &attr);
	pthread_condattr_destroy(&attr);
	if(error != 0){
		pthread_mutex_destroy(&window->lock);
		free(window);
		return nil;
	}
	if(role == ZxnDesktop){
		window->desktop = calloc(1, sizeof(*window->desktop));
		if(window->desktop == nil){
			zxwindowfree(window);
			return nil;
		}
	}
	return window;
}

int
zxwindowdesktop(ZxNativeWindow *window)
{
	return window != nil && window->desktop != nil;
}

void
zxwindowdisconnect(ZxNativeWindow *window)
{
	if(window == nil)
		return;
	pthread_mutex_lock(&window->lock);
	window->closed = 1;
	window->request = (ZxNativeRequest){0};
	window->accepted = 0;
	pthread_cond_broadcast(&window->changed);
	pthread_mutex_unlock(&window->lock);
}

void
zxwindowfree(ZxNativeWindow *window)
{
	if(window == nil)
		return;
	/* Close the GPU key exactly once before the window disappears. */
	zxpaintuntrack(window);
	pthread_cond_destroy(&window->changed);
	pthread_mutex_destroy(&window->lock);
	free(window->desktop);
	free(window);
}

int
zxwindowrequest(ZxNativeWindow *window, ZxNativeRequest *request)
{
	int kind;

	if(window == nil)
		return 0;
	pthread_mutex_lock(&window->lock);
	kind = window->request.kind;
	if(request != nil)
		*request = window->request;
	pthread_mutex_unlock(&window->lock);
	return kind;
}

int
zxwindowreply(ZxNativeWindow *window, int accepted)
{
	int pending;

	if(window == nil)
		return 0;
	pthread_mutex_lock(&window->lock);
	pending = window->request.kind != 0;
	if(pending){
		window->accepted = accepted;
		window->request = (ZxNativeRequest){0};
		pthread_cond_signal(&window->changed);
	}
	pthread_mutex_unlock(&window->lock);
	return pending;
}

/*
 * Queue one input event for the app. Returns 1 when it was queued, 0 when the
 * window is closed or gone, and -1 when the window's queue is full: the event
 * was not taken, so the caller keeps it and tries again rather than treating a
 * busy app as a dead one. The caller decides whether to retry; this function
 * never blocks, so a busy application cannot stall the window manager.
 */
int
zxwindowinput(ZxNativeWindow *window, int *fields, vlong millis)
{
	ZxNativeEvent *event;
	int queued = 0;

	if(window == nil)
		return 0;
	pthread_mutex_lock(&window->lock);
	if(!window->closed){
		event = nil;
		if(fields[0] == ZX_Move && window->in != window->out &&
		   window->events[(window->in-1) % NativeEvents].field[0] == ZX_Move)
			event = &window->events[(window->in-1) % NativeEvents];
		else if(window->in - window->out < NativeEvents)
			event = &window->events[window->in++ % NativeEvents];
		if(event != nil){
			memmove(event->field, fields, sizeof(event->field));
			event->millis = millis;
			pthread_cond_signal(&window->changed);
			queued = 1;
		}else if(fields[0] != ZX_Move)
			/* Full: not taken. A Move has already been folded above. */
			queued = -1;
	}
	pthread_mutex_unlock(&window->lock);
	return queued;
}

/* The blocked app keeps the borrowed payload alive until the manager replies. */
int
zxwindowsubmit(ZxNativeWindow *window, ZxNativeRequest request)
{
	int accepted;

	pthread_mutex_lock(&window->lock);
	if(window->closed){
		pthread_mutex_unlock(&window->lock);
		return 0;
	}
	window->request = request;
	pthread_mutex_unlock(&window->lock);
	zxnotifyactivity();
	pthread_mutex_lock(&window->lock);
	while(window->request.kind != 0)
		pthread_cond_wait(&window->changed, &window->lock);
	accepted = window->accepted;
	pthread_mutex_unlock(&window->lock);
	return accepted;
}

static int
integer(const HostValue *value)
{
	return value->kind == HOST_INTEGER && value->integer >= INT32_MIN && value->integer <= INT32_MAX;
}

static int
slice(const HostValue *value, const char *type, size_t minimum)
{
	return value->kind == HOST_SLICE && value->type != nil && strcmp(value->type, type) == 0 &&
		value->length >= minimum && (value->length == 0 || value->elements != nil);
}

static int
desktopstring(const HostValue *value, size_t maximum)
{
	return value->kind == HOST_STRING && value->length <= maximum &&
		(value->length == 0 || (value->data != nil && memchr(value->data, 0, value->length) == nil));
}

static void
tobytes(const HostValue *out, char *text)
{
	char buffer[NativeTitleBytes + 1];
	size_t i, limit = out->length < sizeof(buffer) ? out->length : sizeof(buffer);

	utfecpy(buffer, buffer + limit, text);
	for(i = 0; buffer[i] != 0; i++)
		out->elements[i].bits = (uchar)buffer[i];
	out->elements[i].bits = 0;
}

int
zxwindowsnapshot(ZxNativeWindow *window, const HostValue *args)
{
	ZxNativeDesktop *desktop;
	int i, j, count;
	const HostValue *title, *appid, *fields;

	if(!zxwindowdesktop(window) || !slice(args, "[]s32", ZxnSnapshotFields) ||
	   !integer(args[0].elements+1))
		return 0;
	count = args[0].elements[1].integer;
	if(count < 0 || count > NativeDesktopWindows || !slice(args+1, "[]s32", count*ZxnWindowFields) ||
	   !slice(args+2, "[]string", 2*count))
		return 0;
	for(i = 0; i < 2*count; i++)
		if(!desktopstring(args[2].elements+i, NativeTitleBytes))
			return 0;
	pthread_mutex_lock(&window->lock);
	if(window->request.kind != ZxnCapture){
		pthread_mutex_unlock(&window->lock);
		return 0;
	}
	desktop = window->desktop;
	for(i = 0; i < ZxnSnapshotFields; i++)
		desktop->fields[i] = args[0].elements[i].integer;
	for(i = 0; i < count; i++){
		fields = args[1].elements + i*ZxnWindowFields;
		for(j = 0; j < ZxnWindowFields; j++)
			desktop->windows[i].fields[j] = fields[j].integer;
		title = args[2].elements + 2*i;
		appid = title + 1;
		if(title->length != 0)
			memmove(desktop->windows[i].title, title->data, title->length);
		desktop->windows[i].title[title->length] = 0;
		if(appid->length != 0)
			memmove(desktop->windows[i].appid, appid->data, appid->length);
		desktop->windows[i].appid[appid->length] = 0;
	}
	pthread_mutex_unlock(&window->lock);
	return 1;
}

static int
timezonefile(const char *path, char *text, int maximum)
{
	int fd, n;

	fd = kopen((char*)path, OREAD);
	if(fd < 0)
		return 0;
	n = kread(fd, text, maximum - 1);
	kclose(fd);
	if(n <= 0)
		return 0;
	text[n] = 0;
	return n;
}

static int
guesttimezone(vlong now)
{
	static const char spaces[] = " \t\r\n";
	char text[2049], *save, *standard, *daylight, *start, *end;
	long st, dt;
	int n;

	n = timezonefile("/env/timezone", text, sizeof(text));
	if(n == 0)
		n = timezonefile("/locale/timezone", text, sizeof(text));
	if(n == 0)
		return 0;
	if(text[0] == '/' || text[0] == '#'){
		if(text[n-1] == '\n')
			text[n-1] = 0;
		if(timezonefile(text, text, sizeof(text)) == 0)
			return 0;
	}
	if(strtok_r(text, spaces, &save) == nil || (standard = strtok_r(nil, spaces, &save)) == nil ||
	   strtok_r(nil, spaces, &save) == nil || (daylight = strtok_r(nil, spaces, &save)) == nil)
		return 0;
	st = strtol(standard, nil, 10);
	dt = strtol(daylight, nil, 10);
	if(st < -86400 || st > 86400 || dt < -86400 || dt > 86400)
		return 0;
	now += st;
	while((start = strtok_r(nil, spaces, &save)) != nil && (end = strtok_r(nil, spaces, &save)) != nil)
		if(now >= strtoll(start, nil, 10) && now < strtoll(end, nil, 10))
			return dt;
	return st;
}

int
zxnativeshelldesktop(void *context, const char *module, const char *function,
	const HostValue *args, int n, HostValue *result)
{
	extern vlong timeoffset;
	ZxNativeWindow *window = context;
	ZxNativeDesktop *desktop = window->desktop;
	ZxNativeRequest request = {0};
	int regions[ZxnChromeFields], i, index, ok = 0;
	const HostValue *action;
	vlong now;

	USED(module);
	if(strcmp(function, "UnixSeconds") == 0 || strcmp(function, "TimezoneOffsetSeconds") == 0){
		if(n != 0)
			return 0;
		now = (timeoffset + osusectime()) / 1000000;
		if(strcmp(function, "UnixSeconds") == 0)
			*result = (HostValue){.kind = HOST_INTEGER, .type = "s64", .integer = now};
		else
			*result = (HostValue){.kind = HOST_INTEGER, .type = "s32",
				.integer = guesttimezone(now)};
		return 1;
	}
	if(strcmp(function, "Capture") == 0){
		if(n != 1 || !slice(args, "[]s32", ZxnSnapshotFields))
			return 0;
		ok = desktop->bound && zxwindowsubmit(window, (ZxNativeRequest){.kind = ZxnCapture});
		if(ok)
			for(i = 0; i < ZxnSnapshotFields; i++)
				args[0].elements[i].integer = desktop->fields[i];
		*result = (HostValue){.kind = HOST_INTEGER, .type = "s32", .integer = ok ? 0 : -1};
		return 1;
	}
	if(strcmp(function, "BindDesktop") == 0){
		if(n != 0)
			return 0;
		ok = !window->opened;
		if(ok)
			desktop->bound = 1;
	}else if(strcmp(function, "WindowAt") == 0){
		if(n != 4 || !integer(args) || !slice(args+1, "[]s32", ZxnWindowFields) ||
		   !slice(args+2, "[]u8", 1) || !slice(args+3, "[]u8", 1))
			return 0;
		index = args[0].integer;
		if(index >= 0 && index < desktop->fields[1]){
			for(i = 0; i < ZxnWindowFields; i++)
				args[1].elements[i].integer = desktop->windows[index].fields[i];
			tobytes(args+2, desktop->windows[index].title);
			tobytes(args+3, desktop->windows[index].appid);
			ok = 1;
		}
	}else if(strcmp(function, "SetChromeRegions") == 0){
		if(n != 1 || !slice(args, "[]s32", 0) || args->length > ZxnChromeFields || args->length % 4 != 0)
			return 0;
		for(i = 0; i < args->length; i++)
			regions[i] = args[0].elements[i].integer;
		request = (ZxNativeRequest){.kind = ZxnChrome, .regions = regions, .length = args->length};
		ok = window->opened && zxwindowsubmit(window, request);
	}else if(strcmp(function, "DesktopAction") == 0 || strcmp(function, "WindowAction") == 0){
		if(strcmp(function, "DesktopAction") == 0){
			if(n != 2 || !integer(args+1))
				return 0;
			request = (ZxNativeRequest){.kind = ZxnDesktopAction, .flag = args[1].integer};
			action = args;
		}else{
			if(n != 6 || !integer(args) || !integer(args+2) || !integer(args+3) || !integer(args+4) || !integer(args+5))
				return 0;
			request = (ZxNativeRequest){.kind = ZxnWindowAction, .flag = args[0].integer,
				.first = args[2].integer, .rows = args[3].integer, .width = args[4].integer, .height = args[5].integer};
			action = args+1;
		}
		if(window->opened && desktopstring(action, 32) && action->length != 0){
			request.data = action->data;
			request.length = action->length;
			ok = zxwindowsubmit(window, request);
		}
	}else if(strcmp(function, "Launch") == 0){
		if(n != 1 || !integer(args))
			return 0;
	}else if(n != 5 || !integer(args) || !slice(args+1, "[]s32", 1) ||
	   !slice(args+2, "[]u8", 1) || !slice(args+3, "[]u8", 1) || !slice(args+4, "[]u8", 1))
		return 0;
	*result = (HostValue){.kind = HOST_INTEGER, .type = "bool", .integer = ok};
	return 1;
}

static int
surfaceevent(ZxNativeWindow *window, int wait, HostValue *result)
{
	static const char *names[] = {"kind", "x", "y", "button", "key", "modifiers", "width", "height", "text"};
	ZxNativeEvent event = {.millis = -1};
	struct timespec deadline;
	Rune rune;
	int i, status;

	if(wait > 0){
		if(clock_gettime(CLOCK_MONOTONIC, &deadline) != 0)
			return 0;
		deadline.tv_sec += wait / 1000;
		deadline.tv_nsec += (long)(wait % 1000) * 1000000;
		if(deadline.tv_nsec >= 1000000000){
			deadline.tv_sec++;
			deadline.tv_nsec -= 1000000000;
		}
	}
	pthread_mutex_lock(&window->lock);
	while(wait > 0 && !window->closed && window->in == window->out){
		status = pthread_cond_timedwait(&window->changed, &window->lock, &deadline);
		if(status != 0)
			break;
	}
	if(window->closed)
		event.field[0] = ZX_Closed;
	else if(window->in != window->out)
		event = window->events[window->out++ % NativeEvents];
	pthread_mutex_unlock(&window->lock);
	window->pointermillis = event.millis;
	if(event.field[0] != ZX_Closed && (wait > 0 || event.field[0] != ZX_Idle))
		BundleHostRenewSteps();
	for(i = 0; i < 8; i++)
		window->result[i] = (HostField){names[i], {.kind = HOST_INTEGER, .type = "s32", .integer = event.field[i]}};
	rune = event.field[8];
	window->result[8] = (HostField){names[8], {.kind = HOST_STRING, .type = "string", .data = window->text,
		.length = rune == 0 ? 0 : runetochar((char *)window->text, &rune)}};
	result->kind = HOST_RECORD;
	result->fields = window->result;
	result->field_count = nelem(window->result);
	return 1;
}

static int
dimensions(const HostValue *width, const HostValue *height)
{
	return integer(width) && integer(height) && width->integer > 0 && width->integer <= ZX_Maxside &&
		height->integer > 0 && height->integer <= ZX_Maxside && width->integer * height->integer <= ZX_Maxpixels;
}

static int
frame(ZxNativeWindow *window, const char *function, const HostValue *args, int n)
{
	ZxNativeRequest request = {.kind = ZxnFrame};
	const HostValue *pixels;
	uchar *rgba = nil;
	int i, pixel, ok, whole, packed, staged, stride, expected;
	uint color;

	whole = strcmp(function, "Present") == 0;
	packed = strcmp(function, "PresentRGBStrip") == 0;
	staged = strcmp(function, "PresentOpaqueRows") == 0;
	if(n != (whole ? 3 : 4) || !dimensions(args, args+1) || (!whole && !integer(args+2)))
		return 0;
	request.width = args[0].integer;
	request.height = args[1].integer;
	request.first = whole ? 0 : args[2].integer;
	if(request.first < 0 || request.first >= request.height)
		return 0;
	stride = request.width * (packed ? 1 : 4);
	pixels = args + n - 1;
	expected = (request.height - request.first) * stride;
	if(pixels->length == 0 || pixels->length > expected || pixels->length % stride != 0 ||
	   (whole && pixels->length != expected))
		return 0;
	if(staged && request.first != 0 && (request.first != window->nextrow ||
	   request.width != window->width || request.height != window->height))
		return 0;
	request.rows = pixels->length / stride;
	request.flag = staged ? ZxnStaged : 0;
	if(!staged || request.first + request.rows == request.height)
		request.flag |= ZxnPublish;
	if(packed){
		if(pixels->type == nil || strcmp(pixels->type, "[]u32") != 0 ||
		   !((pixels->kind == HOST_SLICE && pixels->elements != nil) ||
		     (pixels->kind == HOST_BORROWED_SLICE && pixels->data != nil)))
			return 0;
		rgba = malloc(pixels->length * 4);
		if(rgba == nil)
			return 0;
		for(i = 0; i < pixels->length; i++){
			if(pixels->kind == HOST_BORROWED_SLICE)
				memmove(&color, pixels->data + i*4, sizeof(color));
			else
				color = pixels->elements[i].bits;
			pixel = i*4;
			rgba[pixel] = color >> 16;
			rgba[pixel+1] = color >> 8;
			rgba[pixel+2] = color;
			rgba[pixel+3] = 255;
		}
		request.data = rgba;
		request.length = pixels->length * 4;
	}else{
		if(pixels->kind != HOST_STRING || pixels->data == nil)
			return 0;
		if(!whole)
			for(i = 3; i < pixels->length; i += 4)
				if(pixels->data[i] != 255)
					return 0;
		request.data = pixels->data;
		request.length = pixels->length;
	}
	window->nextrow = 0;
	ok = zxwindowsubmit(window, request);
	free(rgba);
	if(ok && (request.flag & ZxnPublish) == 0){
		window->nextrow = request.first + request.rows;
		window->width = request.width;
		window->height = request.height;
	}
	return ok;
}

int
zxnativesurface(void *context, const char *module, const char *function,
	const HostValue *args, int n, HostValue *result)
{
	ZxNativeWindow *window = context;
	int ok;

	USED(module);
	if(strcmp(function, "Event") == 0)
		return n == 1 && integer(args) && surfaceevent(window, args[0].integer, result);
	if(strcmp(function, "PointerMillis") == 0){
		*result = (HostValue){.kind = HOST_INTEGER, .type = "s64", .integer = window->pointermillis};
		return n == 0;
	}
	if(strcmp(function, "Close") == 0 || strcmp(function, "CloseHost") == 0){
		if(n != 0)
			return 0;
		if(window->opened)
			zxwindowsubmit(window, (ZxNativeRequest){.kind = ZxnClose});
		window->opened = 0;
		window->nextrow = 0;
		result->kind = HOST_VOID;
		return 1;
	}
	if(strcmp(function, "Open") == 0){
		ok = !window->opened && (window->desktop == nil || window->desktop->bound) &&
			n == 3 && desktopstring(args, NativeTitleBytes) && dimensions(args+1, args+2) &&
			zxwindowsubmit(window, (ZxNativeRequest){.kind = ZxnOpen, .width = args[1].integer, .height = args[2].integer,
				.data = args[0].data, .length = args[0].length});
		if(ok)
			window->opened = 1;
	}else if(strcmp(function, "SetTitle") == 0){
		ok = window->opened && n == 1 && desktopstring(args, NativeTitleBytes) && zxwindowsubmit(window,
			(ZxNativeRequest){.kind = ZxnTitle, .data = args[0].data, .length = args[0].length});
	}else if(strcmp(function, "SetTasked") == 0){
		ok = window->opened && n == 1 && integer(args) && zxwindowsubmit(window,
			(ZxNativeRequest){.kind = ZxnTask, .flag = args[0].integer != 0});
	}else
		ok = window->opened && frame(window, function, args, n);
	*result = (HostValue){.kind = HOST_INTEGER, .type = "bool", .integer = ok};
	return 1;
}

/*
 * zx_surface_gpu: guests render frames on the GPU worker into a target keyed
 * by their real window image. The host stays stateless: every request
 * re-resolves the Draw image through devdraw, textures and vertices are
 * borrowed only for the call, and a present commits the frame through the
 * ordinary window protocol so the screen draw samples the retained texture.
 * Classic windows key targets by their stable ZX_Window; native windows are
 * bound by the manager's BindPaint and keyed by the window itself.
 */
static void
zxpaintbool(HostValue *result, int value)
{
	result->kind = HOST_INTEGER;
	result->type = "bool";
	result->integer = value != 0;
}

static int
zxpaints32(HostValue *result, int value)
{
	result->kind = HOST_INTEGER;
	result->type = "s32";
	result->integer = value;
	return 1;
}

static Image *
zxpaintimageof(ZX_Window *win)
{
	if(win == nil || win->image == nil)
		return nil;
	return lookupimage(win->image);
}

static void *
zxpaintkey(ZX_Window *win)
{
	Image *image;

	image = zxpaintimageof(win);
	if(image == nil)
		return nil;
	return zxpaintimage(image->display->dirno, image->id);
}

static void *
zxpaintbuffer(ZX_Window *win, int width, int height)
{
	Image *image;

	if(width <= 0 || height <= 0 || width > ZX_Maxside ||
	   height > ZX_Maxside || width > ZX_Maxpixels / height)
		return nil;
	image = zxpaintimageof(win);
	if(image == nil || Dx(image->r) != width || Dy(image->r) != height){
		win->width = width;
		win->height = height;
		if(!zxrequest(win, ZX_GpuBuffer))
			return nil;
	}
	return zxpaintkey(win);
}

static int
zxpaintcomponent(const HostValue *value, unsigned char *out)
{
	if(value->kind == HOST_INTEGER && value->integer >= 0 && value->integer <= 255){
		*out = value->integer;
		return 1;
	}
	if(value->kind == HOST_UNSIGNED && value->bits <= 255){
		*out = value->bits;
		return 1;
	}
	return 0;
}

/* PixmapGpuVertex: x, y, u, v real; r, g, b, a integer 0..255. */
static int
zxpaintvertex(const HostValue *record, TaijiGpuVertex *vertex)
{
	const HostField *field;
	int i, seen;

	if(record->kind != HOST_RECORD || record->fields == nil)
		return 0;
	seen = 0;
	for(i = 0; i < (int)record->field_count; i++){
		field = record->fields + i;
		if(strcmp(field->name, "x") == 0 && field->value.kind == HOST_REAL){
			vertex->x = field->value.real;
			seen |= 1;
		}else if(strcmp(field->name, "y") == 0 && field->value.kind == HOST_REAL){
			vertex->y = field->value.real;
			seen |= 2;
		}else if(strcmp(field->name, "r") == 0 && zxpaintcomponent(&field->value, &vertex->r)){
			seen |= 4;
		}else if(strcmp(field->name, "g") == 0 && zxpaintcomponent(&field->value, &vertex->g)){
			seen |= 8;
		}else if(strcmp(field->name, "b") == 0 && zxpaintcomponent(&field->value, &vertex->b)){
			seen |= 16;
		}else if(strcmp(field->name, "a") == 0 && zxpaintcomponent(&field->value, &vertex->a)){
			seen |= 32;
		}else if(strcmp(field->name, "u") == 0 && field->value.kind == HOST_REAL){
			vertex->u = field->value.real;
			seen |= 64;
		}else if(strcmp(field->name, "v") == 0 && field->value.kind == HOST_REAL){
			vertex->v = field->value.real;
			seen |= 128;
		}
	}
	return seen == 255;
}

static int
zxpaintopen(const void *key, ZX_Window *classic, HostValue *result,
	const HostValue *args, int n)
{
	void *image;
	int bound, maximum, side;

	image = nil;
	if(n != 1 || !integer(args))
		return zxpaints32(result, 0);
	side = args[0].integer;
	if(classic != nil){
		image = zxpaintbuffer(classic, classic->width, classic->height);
		bound = image != nil;
	}else
		bound = zxpaintbound(key);
	if(side <= 0 || !bound)
		return zxpaints32(result, 0);
	maximum = taijigpupaintopen(key, side);
	if(maximum <= 0)
		return zxpaints32(result, 0);
	if(classic != nil)
		if(!zxpaintbind(key, image)){
			taijigpupaintclose(key);
			return zxpaints32(result, 0);
		}
	return zxpaints32(result, maximum);
}

static int
zxpainttexture(const void *key, HostValue *result, const HostValue *args, int n)
{
	unsigned int *copied;
	const unsigned int *pixels;
	const HostValue *slice;
	int columns, height, ok, rows, slot, width, x, y;
	size_t i;

	if(n != 8 || !integer(args) || !integer(args+1) || !integer(args+2) ||
	   !integer(args+3) || !integer(args+4) || !integer(args+5) || !integer(args+6))
		return zxpaintbool(result, 0), 1;
	slot = args[0].integer;
	width = args[1].integer;
	height = args[2].integer;
	x = args[3].integer;
	y = args[4].integer;
	columns = args[5].integer;
	rows = args[6].integer;
	slice = args + 7;
	if(width <= 0 || height <= 0 || columns <= 0 || rows <= 0 ||
	   columns > 32768 || rows > 32768 ||
	   !(slice->kind == HOST_SLICE || slice->kind == HOST_BORROWED_SLICE) ||
	   slice->type == nil || strcmp(slice->type, "[]u32") != 0 ||
	   slice->length < (size_t)columns * (size_t)rows)
		return zxpaintbool(result, 0), 1;
	copied = nil;
	if(slice->kind == HOST_BORROWED_SLICE){
		if(slice->data == nil)
			return zxpaintbool(result, 0), 1;
		pixels = (const unsigned int *)slice->data;
	}else{
		if(slice->elements == nil)
			return zxpaintbool(result, 0), 1;
		for(i = 0; i < slice->length; i++)
			if(slice->elements[i].kind != HOST_UNSIGNED)
				return zxpaintbool(result, 0), 1;
		copied = malloc(slice->length * sizeof(unsigned int));
		if(copied == nil)
			return zxpaintbool(result, 0), 1;
		for(i = 0; i < slice->length; i++)
			copied[i] = (unsigned int)slice->elements[i].bits;
		pixels = copied;
	}
	ok = key != nil && taijigpupainttexture(key, slot, width, height,
		x, y, columns, rows, pixels);
	free(copied);
	zxpaintbool(result, ok);
	return 1;
}

static int
zxpaintdraw(const void *key, HostValue *result, const HostValue *args, int n)
{
	TaijiGpuVertex *vertices;
	const HostValue *slice;
	int atlas, count, height, i, ok, slot, smooth, width;

	if(n != 6 || !integer(args) || !integer(args+1) || !integer(args+2) ||
	   args[3].kind != HOST_INTEGER || args[3].type == nil ||
	   strcmp(args[3].type, "bool") != 0 ||
	   args[4].kind != HOST_INTEGER || args[4].type == nil ||
	   strcmp(args[4].type, "bool") != 0)
		return zxpaintbool(result, 0), 1;
	width = args[0].integer;
	height = args[1].integer;
	slot = args[2].integer;
	smooth = args[3].integer != 0;
	atlas = args[4].integer != 0;
	slice = args + 5;
	if(width <= 0 || height <= 0 || slice->kind != HOST_SLICE ||
	   slice->elements == nil || slice->length % 3 != 0 ||
	   slice->length == 0 || slice->length > 1048576)
		return zxpaintbool(result, 0), 1;
	count = slice->length;
	vertices = malloc(count * sizeof(TaijiGpuVertex));
	if(vertices == nil)
		return zxpaintbool(result, 0), 1;
	ok = 1;
	for(i = 0; i < count; i++)
		if(!zxpaintvertex(slice->elements + i, vertices + i)){
			ok = 0;
			break;
		}
	ok = ok && key != nil && zxpaintprepare(key) &&
		taijigpupaintdraw(key, width, height, slot, smooth, atlas,
			vertices, count);
	free(vertices);
	zxpaintbool(result, ok);
	return 1;
}

static int
zxpaintpresent(const void *key, ZX_Window *classic, ZxNativeWindow *native,
	HostValue *result, const HostValue *args, int n)
{
	void *image;
	int height, ok, width;

	if(n != 2 || !integer(args) || !integer(args+1))
		return zxpaintbool(result, 0), 1;
	width = args[0].integer;
	height = args[1].integer;
	ok = key != nil && width > 0 && height > 0 &&
		taijigpupaintpresent(key, width, height);
	if(ok && classic != nil){
		/* Keep the previously presented image bound while composing a resize. */
		image = zxpaintbuffer(classic, width, height);
		ok = image != nil && zxpaintbind(key, image);
	}
	if(ok){
		/* Publish before the recomposite so the manager's screen draw of
		 * this exact image samples the retained texture, never CPU bytes. */
		zxpaintmarkpresent(key);
		if(classic != nil)
			ok = zxrequest(classic, ZX_PresentGpu);
		else
			ok = zxwindowsubmit(native,
				(ZxNativeRequest){.kind = ZxnGpuFrame, .width = width, .height = height});
	}
	zxpaintbool(result, ok);
	return 1;
}

static int
zxpaintclose(const void *key, HostValue *result)
{
	/* Release the GPU surface but keep the binding for a reopen. */
	zxpaintrelease(key);
	result->kind = HOST_VOID;
	return 1;
}

static int
zxpaintrequest(const void *key, ZX_Window *classic, ZxNativeWindow *native,
	const char *function, const HostValue *args, int n, HostValue *result)
{
	if(strcmp(function, "PaintOpen") == 0)
		return zxpaintopen(key, classic, result, args, n);
	if(strcmp(function, "PaintTexture") == 0)
		return zxpainttexture(key, result, args, n);
	if(strcmp(function, "PaintDraw") == 0)
		return zxpaintdraw(key, result, args, n);
	if(strcmp(function, "PaintPresent") == 0)
		return zxpaintpresent(key, classic, native, result, args, n);
	if(strcmp(function, "PaintClose") == 0)
		return zxpaintclose(key, result);
	return 0;
}

int
zxpaintsurface(void *context, const char *module, const char *function,
	const HostValue *args, int n, HostValue *result)
{
	ZX_Window *win = context;
	int ok;

	USED(module);
	if(win == nil)
		return 0;
	acquire();
	if(waserror()){
		release();
		return 0;
	}
	if(strcmp(function, "PaintClose") == 0){
		zxpaintclose(win, result);
		ok = 1;
	}else
		ok = zxpaintrequest(win, win, nil, function, args, n, result);
	poperror();
	release();
	return ok;
}

int
zxpaintnativesurface(void *context, const char *module, const char *function,
	const HostValue *args, int n, HostValue *result)
{
	ZxNativeWindow *window = context;

	USED(module);
	if(window == nil)
		return 0;
	if(strcmp(function, "PaintClose") == 0){
		zxpaintclose(window, result);
		return 1;
	}
	if(window->id <= 0 || !zxpaintbound(window))
		return 0;
	return zxpaintrequest(window, nil, window, function, args, n, result);
}

void
zxwindowsetid(ZxNativeWindow *window, int id)
{
	if(window != nil)
		window->id = id;
}
#endif
