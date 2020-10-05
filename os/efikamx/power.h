#include "gpio.h"
#include "iomux.h"

/* GPC registers - see MCIMX51 section 34.2.1 for details. */

/* Interface control and gating registers: */

#define GPC_CNTR    0x73fd8000
#define GPC_PGR     0x73fd8004

/* IOMUX controller register addresses used to enable GPIO access: */

/* MCIMX51, page A-790 */
#define IOMUXC_GPIO3_IPP_IND_G_IN_1_SELECT_INPUT (IOMUXC_BASE + 0x978)

/* Pin 31 of gpio2 (MCIMX51, page A-78): */
#define IOMUXC_POWER        (IOMUXC_BASE + 0x0f8)
#define IOMUXC_POWER_BITS   0x00000001

/* Pin 14 of gpio3 (IOMUXC_SW_MUX_CTL_PAD_CSI1_VSYNC, MCIMX51, page A-255): */
#define IOMUXC_LID          (IOMUXC_BASE + 0x1c4)
#define IOMUXC_LID_BITS     0x00000003

/* Pin 1 of gpio3 (IOMUXC_SW_MUX_CTL_PAD_DI1_PIN12, MCIMX51, page A-182): */
#define IOMUXC_RFKILL_SWITCH        (IOMUXC_BASE + 0x2ac)
#define IOMUXC_RFKILL_SWITCH_BITS   0x00000004

/* Pin 16 of gpio2 (MCIMX51, page A-61): */
#define IOMUXC_POWER_WLAN       (IOMUXC_BASE + 0x0b4)
#define IOMUXC_POWER_WLAN_BITS  0x00000001

/* Pin 11 of gpio2 (MCIMX51, page A-56): */
#define IOMUXC_POWER_BLUETOOTH      (IOMUXC_BASE + 0x0a0)
#define IOMUXC_POWER_BLUETOOTH_BITS 0x00000001

/* Pin 13 of gpio4 (MCIMX51, page A-138): */
#define IOMUXC_POWEROFF         (IOMUXC_BASE + 0x1ec)
#define IOMUXC_POWEROFF_BITS    0x00000003

/* GPIO controller register addresses for data transfer and direction, plus
   the bit used for each pin: */

/* gpio2, bit 31: */
#define GPIO_POWER_DR       GPIO2_BASE
#define GPIO_POWER_DIR      (GPIO2_BASE + 4)
#define GPIO_POWER_PSR      (GPIO2_BASE + 8)
#define GPIO_POWER_BIT      0x80000000

/* gpio3, bit 14: */
#define GPIO_LID_DR         GPIO3_BASE
#define GPIO_LID_DIR        (GPIO3_BASE + 4)
#define GPIO_LID_PSR        (GPIO3_BASE + 8)
#define GPIO_LID_BIT        0x00004000

/* gpio3, bit 1: */
#define GPIO_RFKILL_SWITCH_DR   GPIO3_BASE
#define GPIO_RFKILL_SWITCH_DIR  (GPIO3_BASE + 4)
#define GPIO_RFKILL_SWITCH_PSR  (GPIO3_BASE + 8)
#define GPIO_RFKILL_SWITCH_BIT  0x00000002

/* gpio2, bit 16: */
#define GPIO_WLAN_SHUTDOWN_DR   GPIO2_BASE
#define GPIO_WLAN_SHUTDOWN_DIR  (GPIO2_BASE + 4)
#define GPIO_WLAN_SHUTDOWN_BIT  0x00010000

/* gpio2, bit 11: */
#define GPIO_BLUETOOTH_SHUTDOWN_DR  GPIO2_BASE
#define GPIO_BLUETOOTH_SHUTDOWN_DIR (GPIO2_BASE + 4)
#define GPIO_BLUETOOTH_SHUTDOWN_BIT 0x00000800

/* gpio4, bit 13: */
#define GPIO_POWEROFF_DR    GPIO4_BASE
#define GPIO_POWEROFF_DIR   (GPIO4_BASE + 4)
#define GPIO_POWEROFF_BIT   0x00002000

/* Watchdog Control Register */
#define WDOG1_WCR   0x73f98000

void power_init_gpio(void);
int power_button_pressed(void);
int power_lid_closed(void);
int power_rfkill_pressed(void);

/* Speculative, non-working functions */
void power_wlan(int enable);
void power_bluetooth(int enable);
void power_off(void);

/* Entry point from main */
void power_init(void);
