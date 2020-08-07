#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "ureg.h"

enum {
    SYSTIMERS       = 0x03200040,
    MHz             = 1000000,

    SystimerFreq    = 100,
    MaxPeriod       = SystimerFreq / HZ,
    MinPeriod       = SystimerFreq / (100*HZ),
};

typedef struct Systimers Systimers;

struct Systimers {
        u32int t0_low;                  /* T0low */
        u32int t0_high;                 /* T0high */
        u32int t0_go;                   /* T0GO */
        u32int t0_latch;                /* T0LAT */
        u32int t1_low;                  /* T1low */
        u32int t1_high;                 /* T1high */
        u32int t1_go;                   /* T1GO */
        u32int t1_latch;                /* T1LAT */
};

void
clockintr(Ureg *ureg, void *)
{
    m->ticks++;
    timerintr(ureg, 0);
}

void
clockinit(void)
{
    irqregs *tm = (irqregs*)IRQA_ADDR;

    /* Unmask the 2 MHz timer 0 interrupt. */
    tm->mask |= IRQA_TIMER0;

    Systimers *tn = (Systimers*)SYSTIMERS;
    tn->t0_low = (CLOCKFREQ/HZ) % 256;
    tn->t0_high = (CLOCKFREQ/HZ) / 256;
    tn->t0_go = 1;     /* start the timer by writing an arbitrary value */
}

void
timerset(uvlong next)
{
    Systimers *tn;
    uvlong now;
    long period;

    now = fastticks(nil);
    period = next - now;
    if (period < MinPeriod)
        period = MinPeriod;
    else if (period > MaxPeriod)
        period = MaxPeriod;

    tn = (Systimers*)SYSTIMERS;
    //tn->c3 = (ulong)(now + period);
}

uvlong
fastticks(uvlong *hz)
{
    if(hz)
        *hz = HZ;
    return m->ticks;
}
