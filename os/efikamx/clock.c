#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "ureg.h"

#include "archmx51.h"

enum {
    SystimerFreq    = 32768,
    MaxPeriod       = SystimerFreq/HZ,
    MinPeriod       = SystimerFreq/(100*HZ)
};

static void
clockintr(Ureg * ureg, void *)
{
    EPITimer *tm = (EPITimer *)EPIT1;

    /* Clear the OCIF bit in EPIT1SR. */
    tm->sr |= EPIT1SR_OCIF;

    m->ticks++;
    //timerintr(ureg, 0);
    hzclock(ureg);
}

void
clockinit(void)
{
    EPITimer *tm = (EPITimer *)EPIT1;

    /* Disable the timer, output modes and interrupts. */
    tm->cr &= ~(EPIT1CR_EN | EPIT1CR_OM) | EPIT1CR_OCIEN;

    /* Reset the clock. */
    tm->cr |= EPIT1CR_SWR;
    while (tm->cr & EPIT1CR_SWR);

    /* Set the clock source */
    tm->cr &= ~EPIT1CR_CLKSRC;
    tm->cr |= EPIT1CR_IPG_CLK_32K;

    /* Set the load register to cause the clock to wrap around to 327 so that
       the 32 kHz timer fires an interrupt every 1 cs. */
    tm->lr = 327;

    /* Enable counter reload and counter overwrite features. */
    tm->cr |= EPIT1CR_RLD | EPIT1CR_IOVW;

    /* Clear the status register (set to clear). */
    tm->sr |= EPIT1SR_OCIF;

    /* Enable the output compare interrupt. */
    tm->cr |= EPIT1CR_OCIEN;

    /* Reset the counter. */
    tm->cr |= EPIT1CR_ENMOD;

    /* Enable the clock */
    tm->cr |= EPIT1CR_EN;

    /* Enable the EPIT IRQ (40). */
    TZIC_ENSET(1, TZIC_EPIT_IRQ40);

    irqenable(&tm->sr, EPIT1SR_OCIF, clockintr, nil);
}

void
clockcheck(void)
{
    return;
}

uvlong
fastticks(uvlong *hz)
{
    if(hz)
        *hz = HZ;
    return m->ticks;
}

void
timerset(uvlong next)
{
    uvlong now;
    long period;

    now = fastticks(nil);
    period = next - now;
    if (period < MinPeriod)
        period = MinPeriod;
    else if (period > MaxPeriod)
        period = MaxPeriod;
}

void mdelay(uint delay)
{
    unsigned int now = *(unsigned int *)EPIT1CNR;
    unsigned int next = now + (32 * delay) + (7 * delay/10);

    if (next > 327) {
        /* Wait until the clock resets - this only works for one reset. */
        next -= 327;
        while (*(unsigned int *)EPIT1CNR > now)
            ;
    }

    while (*(unsigned int *)EPIT1CNR < next)
        ;
}
