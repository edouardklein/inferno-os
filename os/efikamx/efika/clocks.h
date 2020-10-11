/* CCM registers - see MCIMX51 section 7.3.1 for details. */

#define CCM_BASE    0x73fd4000

/* Control and status registers */
#define CCM_CCR     (CCM_BASE)
#define CCM_CCDR    (CCM_BASE + 0x004)
#define CCM_CSR     (CCM_BASE + 0x008)
#define CCM_CCSR    (CCM_BASE + 0x00c)
#define CCM_CACRR   (CCM_BASE + 0x010)

/* Bus clock divider register */
#define CCM_CBCDR   (CCM_BASE + 0x014)

typedef enum _ccm_cbcdr {
    CCM_CBCDR_PERIPH_CLK_SEL = (1 << 25)
} ccm_cbcdr;

/* Bus clock multiplexer register */
#define CCM_CBCMR   (CCM_BASE + 0x018)

typedef enum _ccm_perclk {
    CCM_PERCLK_PRED1_SHIFT = 6,
    CCM_PERCLK_PRED1_MASK  = 0xc0,
    CCM_PERCLK_PRED2_SHIFT = 3,
    CCM_PERCLK_PRED2_MASK  = 0x38,
    CCM_PERCLK_PODF_SHIFT  = 0,
    CCM_PERCLK_PODF_MASK   = 0x07
} ccm_perclk;

/* Low power control register */
#define CCM_CLPCR   (CCM_BASE + 0x054)

/* Clock output source register */
#define CCM_CCOSR   (CCM_BASE + 0x060)

/* Clock gating registers */
#define CCM_CCGR0   (CCM_BASE + 0x068)
#define CCM_CCGR1   (CCM_BASE + 0x06c)
#define CCM_CCGR2   (CCM_BASE + 0x070)
#define CCM_CCGR3   (CCM_BASE + 0x074)
#define CCM_CCGR4   (CCM_BASE + 0x078)
#define CCM_CCGR5   (CCM_BASE + 0x07c)
#define CCM_CCGR6   (CCM_BASE + 0x080)

typedef enum _ccm_clock {
    pll1_sw_clk,
    pll2_sw_clk,
    pll3_sw_clk
} ccm_clock;

void clocks_init(void);
unsigned int clock_freq(ccm_clock clock);
unsigned int clock_periph_frequency(void);
