#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include <draw.h>
#include <memdraw.h>

/* From screen.c: */
extern const char hwcursor[128];
extern unsigned int *vidc20_base;
extern unsigned int cursor_addr;
static int x = 0, y = 0;
extern Memimage *gscreen;

void
mouseintr(void)
{
    static short msg[3];
    static int nb;
    static uchar b[] = {0, 1, 4, 5, 2, 3, 6, 7, 0, 1, 2, 5, 2, 3, 6, 7 };
    int buttons, dx, dy;

    /* Get a byte from the mouse data register ("mouse" is already used in
       port/devpointer.c). */
    mouseregs *mr = (mouseregs *)MOUSE_ADDR;
    int c = mr->data;

    /* 
     *  check byte 0 for consistency
     */
    if(nb==0 && (c&0xc8)!=0x08)
        return;

    msg[nb] = c;
    if(++nb == 3) {
        nb = 0;
        if(msg[0] & 0x10)
            msg[1] |= 0xFF00;
        if(msg[0] & 0x20)
            msg[2] |= 0xFF00;

        buttons = b[(msg[0]&7)];
        dx = msg[1];
        dy = -msg[2];
        x += dx;
        if (x < 0) x = 0;
//        if (x >= gscreen->r.max.x) x = gscreen->r.max.x - 1;
        y += dy;
        if (y < 0) y = 0;
//        if (y >= gscreen->r.max.y) y = gscreen->r.max.y - 1;
        mousetrack(buttons, x - 194, y - 20, 0);
    }
}

void
mouseupdate(void)
{
//    *((unsigned int *)CURSINIT) = 0x8000; // cursor_addr;

    /* Horizontal cursor position */
    *vidc20_base = 0x86000000 | ((x - 17) & 0x3fff);

    /* Vertical start and end positions */
    *vidc20_base = 0x96000000 | (y & 0x1fff);
    *vidc20_base = 0x97000000 | ((y + 32) & 0x1fff);
}

void
mouseinit(void)
{
    /* Enable the mouse in the control register. */
    mouseregs *mr = (mouseregs *)MOUSE_ADDR;
    mr->control |= MOUSE_ENABLE;

    /* Unmask the mouse receive interrupt. */
    irqregs *irqD = (irqregs *)IRQD_ADDR;
    irqD->mask |= IRQD_MOUSE_RX;
}
