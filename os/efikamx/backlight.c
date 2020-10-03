#include "backlight.h"

/* Obtained from U-Boot's board/efikamx/efikamx-lcd.c file. */

void backlight_init(void)
{
    /* Set up the backlight power pin. */
    set_iomux_register((unsigned int *)IOMUXC_BACKLIGHT_PWR_MUX, IOMUXC_BACKLIGHT_PWR_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_BACKLIGHT_PWR_PAD, IOMUXC_BACKLIGHT_PWR_PAD_BITS);
    set_gpio_direction_out((unsigned int *)GPIO_BACKLIGHT_PWR_DIR, GPIO_BACKLIGHT_PWR_BIT);

    /* Set up the backlight pulse width modulator pin to ALT1 mode. */
    set_iomux_register((unsigned int *)IOMUXC_BACKLIGHT_PWM_MUX, 1);

    /* Set up the PWM with the 32 kHz clock, period of 256 (254 + 2) and sample
       of 64. */
    *(unsigned int *)PWM0_CR = PWM0_CLK32;
    *(unsigned int *)PWM0_PR = 254;
    *(unsigned int *)PWM0_SAR = 64;

    /* Start the PWM. */
    *(unsigned int *)PWM0_CR |= PWM0_EN;
}

void backlight_on(void)
{
    write_gpio((unsigned int *)GPIO_BACKLIGHT_PWR_DR, GPIO_BACKLIGHT_PWR_BIT, 0);
}

void backlight_off(void)
{
    write_gpio((unsigned int *)GPIO_BACKLIGHT_PWR_DR, GPIO_BACKLIGHT_PWR_BIT, 1);
}

int backlight_status(void)
{
    return (read_gpio((unsigned int *)GPIO_BACKLIGHT_PWR_DR, GPIO_BACKLIGHT_PWR_BIT) == 0) ? 1 : 0;
}

unsigned int backlight_get_brightness(void)
{
    return *(unsigned int *)PWM0_SAR;
}

void backlight_set_brightness(unsigned int b)
{
    if (b > 255)
        return;

    *(unsigned int *)PWM0_SAR = b;
}
