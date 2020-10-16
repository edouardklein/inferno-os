#include "esdhc.h"
#include "gpio.h"
#include "iomux.h"

/* Configuration as in U-Boot's board/efikamx/efikamx.c: */

/* Pin 27 of gpio2 (IOMUXC_SW_MUX_CTL_PAD_EIM_CS2, MCIMX51, page A-74 */
#define IOMUXC_SDHC_CD_MUX      (IOMUXC_BASE + 0x00e8)
/* Software Input On Field (SION) | ALT0 */
#define IOMUXC_SDHC_CD_MUX_BITS IOMUXC_SION
/* Pin 27 of gpio2 (IOMUXC_SW_PAD_CTL_PAD_EIM_CS2, MCIMX51, page A-316 */
#define IOMUXC_SDHC_CD_PAD      (IOMUXC_BASE + 0x047c)
#define IOMUXC_SDHC_CD_PAD_BITS (PAD_CTL_DRV_HIGH | PAD_CTL_HYS_ENABLE | PAD_CTL_PUE_KEEPER | PAD_CTL_100K_PU | PAD_CTL_ODE_OPENDRAIN_NONE | PAD_CTL_PKE_ENABLE | PAD_CTL_SRE_FAST)

#define GPIO_SDHC_CD_DR     (GPIO2_BASE)
#define GPIO_SDHC_CD_DIR    (GPIO2_BASE + 4)
#define GPIO_SDHC_CD_PWR    (GPIO2_BASE + 8)
#define GPIO_SDHC_CD_BIT    0x08000000

/* Pin 1 of gpio1 (IOMUXC_SW_MUX_CTL_PAD_GPIO1_1, MCIMX51, page A-247 */
#define IOMUXC_SDHC_WP_MUX          (IOMUXC_BASE + 0x03b0)
/* Software Input On Field (SION) | ALT0 */
#define IOMUXC_SDHC_WP_MUX_BITS     IOMUXC_SION
/* Pin 1 of gpio1 (IOMUXC_SW_PAD_CTL_PAD_GPIO1_1, MCIMX51, page A-661 */
#define IOMUXC_SDHC_WP_PAD          (IOMUXC_BASE + 0x07b8)
#define IOMUXC_SDHC_WP_PAD_BITS     (PAD_CTL_DRV_HIGH | PAD_CTL_HYS_ENABLE | PAD_CTL_100K_PU | PAD_CTL_ODE_OPENDRAIN_NONE | PAD_CTL_SRE_FAST)

#define GPIO_SDHC_WP_DR   (GPIO1_BASE)
#define GPIO_SDHC_WP_DIR  (GPIO1_BASE + 4)
#define GPIO_SDHC_WP_PWR  (GPIO1_BASE + 8)
#define GPIO_SDHC_WP_BIT  0x08000000

#define IOMUXC_PAD_SD1_BITS \
    (PAD_CTL_PUE_KEEPER | PAD_CTL_PKE_ENABLE | PAD_CTL_DRV_HIGH | \
     PAD_CTL_47K_PU | PAD_CTL_SRE_FAST)

/* (IOMUXC_SW_MUX_CTL_PAD_SD1_CMD, MCIMX51, page A-240) */
#define IOMUXC_SD1_CMD_MUX          (IOMUXC_BASE + 0x0394)
/* Software Input On Field (SION) | ALT0 */
#define IOMUXC_SD1_CMD_MUX_BITS     IOMUXC_SION
/* (IOMUXC_SW_PAD_CTL_PAD_SD1_CMD, MCIMX51, page A-647) */
#define IOMUXC_SD1_CMD_PAD          (IOMUXC_BASE + 0x079c)
#define IOMUXC_SD1_CMD_PAD_BITS     IOMUXC_PAD_SD1_BITS

/* (IOMUXC_SW_MUX_CTL_PAD_SD1_CLK, MCIMX51, page A-241) */
#define IOMUXC_SD1_CLK_MUX          (IOMUXC_BASE + 0x0398)
/* Software Input On Field (SION) | ALT0 */
#define IOMUXC_SD1_CLK_MUX_BITS     IOMUXC_SION
/* (IOMUXC_SW_PAD_CTL_PAD_SD1_CLK, MCIMX51, page A-649) */
#define IOMUXC_SD1_CLK_PAD          (IOMUXC_BASE + 0x07a0)
#define IOMUXC_SD1_CLK_PAD_BITS     IOMUXC_PAD_SD1_BITS

/* (IOMUXC_SW_MUX_CTL_PAD_SD1_DATA0, MCIMX51, page A-242) */
#define IOMUXC_SD1_DATA0_MUX        (IOMUXC_BASE + 0x039c)
/* ALT0 */
#define IOMUXC_SD1_DATA0_MUX_BITS   0x0
/* (IOMUXC_SW_PAD_CTL_PAD_SD1_DATA0, MCIMX51, page A-651) */
#define IOMUXC_SD1_DATA0_PAD        (IOMUXC_BASE + 0x07a4)
#define IOMUXC_SD1_DATA0_PAD_BITS   IOMUXC_PAD_SD1_BITS

/* (IOMUXC_SW_MUX_CTL_PAD_SD1_DATA1, MCIMX51, page A-243) */
#define IOMUXC_SD1_DATA1_MUX        (IOMUXC_BASE + 0x03a0)
/* ALT0 */
#define IOMUXC_SD1_DATA1_MUX_BITS   0x0
/* (IOMUXC_SW_PAD_CTL_PAD_SD1_DATA1, MCIMX51, page A-653) */
#define IOMUXC_SD1_DATA1_PAD        (IOMUXC_BASE + 0x07a8)
#define IOMUXC_SD1_DATA1_PAD_BITS   IOMUXC_PAD_SD1_BITS

/* (IOMUXC_SW_MUX_CTL_PAD_SD1_DATA2, MCIMX51, page A-244) */
#define IOMUXC_SD1_DATA2_MUX        (IOMUXC_BASE + 0x03a4)
/* ALT0 */
#define IOMUXC_SD1_DATA2_MUX_BITS   0x0
/* (IOMUXC_SW_PAD_CTL_PAD_SD1_DATA2, MCIMX51, page A-655) */
#define IOMUXC_SD1_DATA2_PAD        (IOMUXC_BASE + 0x07ac)
#define IOMUXC_SD1_DATA2_PAD_BITS   IOMUXC_PAD_SD1_BITS

/* (IOMUXC_SW_MUX_CTL_PAD_SD1_DATA3, MCIMX51, page A-245) */
#define IOMUXC_SD1_DATA3_MUX        (IOMUXC_BASE + 0x03a8)
/* ALT0 */
#define IOMUXC_SD1_DATA3_MUX_BITS   0x0
/* (IOMUXC_SW_PAD_CTL_PAD_SD1_DATA3, MCIMX51, page A-657) */
#define IOMUXC_SD1_DATA3_PAD        (IOMUXC_BASE + 0x07b0)
#define IOMUXC_SD1_DATA3_PAD_BITS   IOMUXC_PAD_SD1_BITS

typedef struct {
    unsigned int base;
    unsigned int sd_version;
    unsigned int voltages;
    unsigned int hss;
    unsigned int dma;
    unsigned int cid[4];
    unsigned int csd[4];
    unsigned int rca;
    unsigned int selected;
    unsigned int blocklen;
    unsigned int sector_size;
} sdhc_interface;

sdhc_interface *sdhc_open_interface(unsigned int base);
int sdhc_init(sdhc_interface *sdhc);
esdhc_host_version sdhc_host_version(sdhc_interface *sdhc);

unsigned int sdhc_read_reg(sdhc_interface *sdhc, unsigned int offset);
void sdhc_write_reg(sdhc_interface *sdhc, unsigned int offset,
                    unsigned int value);

unsigned int sdhc_read(sdhc_interface *sdhc, unsigned long card_addr,
                       void *mem_addr, unsigned long sectors);
