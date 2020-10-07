#include "gpio.h"
#include "iomux.h"
#include "pwm.h"

/* Pin 12 of gpio4 (IOMUXC_SW_MUX_CTL_PAD_CSI2_D19, MCIMX51, page A-136) */
#define IOMUXC_BACKLIGHT_PWR_MUX        (IOMUXC_BASE + 0x01e8)
#define IOMUXC_BACKLIGHT_PWR_MUX_BITS   0x00000003
/* Pin 12 of gpio4 (IOMUXC_SW_PAD_CTL_PAD_CSI2_D19, MCIMX51, page A-453) */
#define IOMUXC_BACKLIGHT_PWR_PAD        (IOMUXC_BASE + 0x05d8)
#define IOMUXC_BACKLIGHT_PWR_PAD_BITS   (PAD_CTL_SRE_FAST | PAD_CTL_DRV_HIGH | PAD_CTL_PKE_ENABLE)

#define GPIO_BACKLIGHT_PWR_DR   GPIO4_BASE
#define GPIO_BACKLIGHT_PWR_DIR  (GPIO4_BASE + 4)
#define GPIO_BACKLIGHT_PWR_BIT  0x00001000

/* PWM0 of pwm1 - ALT1 (IOMUXC_SW_MUX_CTL_PAD_GPIO1_2, MCIMX51, page A-254) */
#define IOMUXC_BACKLIGHT_PWM_MUX        (IOMUXC_BASE + 0x03cc)

void backlight_init(void);
void backlight_on(void);
void backlight_off(void);
int backlight_status(void);
unsigned int backlight_get_brightness(void);
void backlight_set_brightness(unsigned int b);
