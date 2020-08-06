#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"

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
    print("mouseintr: %d\n", c);

    /* 
     *  check byte 0 for consistency
     */
    if(nb==0 && (c&0xc8)!=0x08)
        return;

    msg[nb] = c;
    if(++nb == 3) {
        print("\r");
        for (int i = 0; i < 3; i++)
            print("%ux ", msg[i]);

        nb = 0;
        if(msg[0] & 0x10)
            msg[1] |= 0xFF00;
        if(msg[0] & 0x20)
            msg[2] |= 0xFF00;

        buttons = b[(msg[0]&7)];
        dx = msg[1];
        dy = -msg[2];
        mousetrack(buttons, dx, dy, 1);
    }
}

void
mouseinit(void)
{
    /* Enable the mouse in the control register. */
    mouseregs *mr= (mouseregs *)MOUSE_ADDR;
    mr->control |= MOUSE_ENABLE;

    /* Unmask the mouse receive interrupt. */
    irqregs *irqD = (irqregs *)IRQD_ADDR;
    irqD->mask |= IRQD_MOUSE_RX;
}
