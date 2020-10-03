#include "gpio.h"
#include "iomux.h"

/* IOMUX controller register addresses used to enable GPIO access: */

/* Pin 25 of gpio2 (MCIMX51, page A-72): */
#define IOMUXC_CAPS         (IOMUXC_BASE + 0x0e0)
#define IOMUXC_CAPS_BITS    0x00000001

/* Pin 3 of gpio1 (MCIMX51, page A-255): */
#define IOMUXC_ALARM        (IOMUXC_BASE + 0x3d0)
#define IOMUXC_ALARM_BITS   0x00000000

/* GPIO controller register addresses for data transfer and direction, plus
   the bit used for each pin: */

/* gpio2, bit 25: */
#define GPIO_CAPS_DR        GPIO2_BASE
#define GPIO_CAPS_DIR       (GPIO2_BASE + 4)
#define GPIO_CAPS_BIT       0x02000000

/* gpio1, bit 3: */
#define GPIO_ALARM_DR       GPIO1_BASE
#define GPIO_ALARM_DIR      (GPIO1_BASE + 4)
#define GPIO_ALARM_BIT      0x00000008

void leds_init(void);
int leds_get_caps(void);
void leds_set_caps(int enable);
int leds_get_alarm(void);
void leds_set_alarm(int enable);
