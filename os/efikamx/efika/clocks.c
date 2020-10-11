#include "core.h"
#include "clocks.h"

void clocks_init(void)
{
    /* Configure PERCLK according to MCIMX51, page 7-85. */

    /* Gate the clocks as in U-Boot's arch/arm/cpu/armv7/mx5/lowlevel_init.S file. */
}

/* For simplicity, return the default frequency of each clock. */

unsigned int clock_freq(ccm_clock clock)
{
    switch (clock) {
    case pll1_sw_clk:
        return 800000000;
    case pll2_sw_clk:
        return 665000000;
    case pll3_sw_clk:
        return 216000000;
    default:
        break;
    }
    return 0;
}

unsigned int clock_periph_frequency(void)
{
    /* By default, the pll2_sw_clk is being used to supply the peripherals
       (see the default value of bit 25 of the CBCDR register - page 7-21)
       so ensure that its frequency is divided to produce an appropriate
       frequency for the SDHC interface. */
    unsigned int cbcdr = read_addr(CCM_CBCDR);

    if ((cbcdr & CCM_CBCDR_PERIPH_CLK_SEL) != 0)
        return 0;

    unsigned int freq = clock_freq(pll2_sw_clk);
    freq = freq / (((cbcdr & CCM_PERCLK_PRED1_MASK) >> CCM_PERCLK_PRED1_SHIFT) + 1);
    freq = freq / (((cbcdr & CCM_PERCLK_PRED2_MASK) >> CCM_PERCLK_PRED2_SHIFT) + 1);
    return freq / (((cbcdr & CCM_PERCLK_PODF_MASK) >> CCM_PERCLK_PODF_SHIFT) + 1);
}
