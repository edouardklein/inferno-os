#include "archmx51.h"

void
hwinit(void)
{
    int i;

    /* Use non-secure interrupts. */
    for (i = 0; i < 4; ++i)
        TZIC_INTSEC(i, INSECURE);

    /* Disable all interrupts (0 is disable, 1 is enable). */
    /* See MCIMX51 p57-17. */
    for (i = 0; i < 4; ++i)
        TZIC_ENCLEAR(i, 0);

    /* Set the priorities of all interrupts to 0 (the highest priority). */
    for (i = 0; i < 4; ++i)
        TZIC_PRIORITY(i, 0);

    /* Set the interrupt priority mask. */
    *(unsigned int *)TZIC_PRIOMASK = 0xff;
    /* Set low latency interrupts. */
    *(unsigned int *)TZIC_SYNCCTRL = SYNCCTRL_LOWLATENCY;
    /* Enable non-secure interrupts. */
    *(unsigned int *)TZIC_INTCTRL = (INTCTRL_NSEN_MASK | INTCTRL_NSEN | INTCTRL_EN);
}
