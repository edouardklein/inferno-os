#include "gpio.h"
#include "iomux.h"

/* Pin 28 of gpio2 (IOMUXC_SW_MUX_CTL_PAD_EIM_CS3, MCIMX51, page A-75) */
#define IOMUXC_MUX_EIM_CS3      (IOMUXC_BASE + 0x00ec)
#define IOMUXC_MUX_EIM_CS3_BITS 0x00000001
/* Pin 28 of gpio2 (IOMUXC_SW_PAD_CTL_PAD_EIM_CS3, MCIMX51, page A-318) */
#define IOMUXC_PAD_EIM_CS3      (IOMUXC_BASE + 0x0480)
#define IOMUXC_PAD_EIM_CS3_BITS PAD_CTL_100K_PU

#define GPIO_EIM_CS3_DR     (GPIO2_BASE)
#define GPIO_EIM_CS3_DIR    (GPIO2_BASE + 4)
#define GPIO_EIM_CS3_PSR    (GPIO2_BASE + 8)
#define GPIO_EIM_CS3_BIT    0x10000000

/* Pin 29 of gpio2 (IOMUXC_SW_MUX_CTL_PAD_EIM_CS4, MCIMX51, page A-76) */
#define IOMUXC_MUX_EIM_CS4      (IOMUXC_BASE + 0x00f0)
#define IOMUXC_MUX_EIM_CS4_BITS 0x00000001
/* Pin 29 of gpio2 (IOMUXC_SW_PAD_CTL_PAD_EIM_CS3, MCIMX51, page A-320) */
#define IOMUXC_PAD_EIM_CS4      (IOMUXC_BASE + 0x0484)
#define IOMUXC_PAD_EIM_CS4_BITS PAD_CTL_100K_PU

#define GPIO_EIM_CS4_DR     (GPIO2_BASE)
#define GPIO_EIM_CS4_DIR    (GPIO2_BASE + 4)
#define GPIO_EIM_CS4_PSR    (GPIO2_BASE + 8)
#define GPIO_EIM_CS4_BIT    0x20000000

typedef enum _board_rev {
    BOARD_REV_13 = 0x01,
    BOARD_REV_20 = 0x02
} board_rev;

board_rev board_revision(void);
