#include "leds.h"

void leds_init()
{
    set_iomux_register((unsigned int *)IOMUXC_CAPS, IOMUXC_CAPS_BITS);
    set_gpio_direction_out((unsigned int *)GPIO_CAPS_DIR, GPIO_CAPS_BIT);

    set_iomux_register((unsigned int *)IOMUXC_ALARM, IOMUXC_ALARM_BITS);
    set_gpio_direction_out((unsigned int *)GPIO_ALARM_DIR, GPIO_ALARM_BIT);

    leds_set_caps(0);
    leds_set_alarm(0);
}

int leds_get_caps(void)
{
    return read_gpio_enabled((unsigned int *)GPIO_CAPS_DR, GPIO_CAPS_BIT);
}

void leds_set_caps(int enable)
{
    write_gpio((unsigned int *)GPIO_CAPS_DR, GPIO_CAPS_BIT, enable);
}

int leds_get_alarm(void)
{
    return 1 - read_gpio_enabled((unsigned int *)GPIO_ALARM_DR, GPIO_ALARM_BIT);
}

void leds_set_alarm(int enable)
{
    write_gpio((unsigned int *)GPIO_ALARM_DR, GPIO_ALARM_BIT, 1 - enable);
}
