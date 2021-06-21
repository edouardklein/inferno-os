#include "u.h"
#include "mem.h"
#include "../hardware.h"

enum {
    Backlight_Default = 70,
    Backlight_Min = 55,
    Backlight_Max = 90
};

static uchar backlight_brightness;

void backlight_spi_send(ushort value)
{
    GPIO *c_data = (GPIO *)(GPIO_PORT_C_DATA | KSEG1);
    ushort mask = 0x8000;

    /* Initialise pin levels - CS and CLK high, DAT low */
    c_data->set = GPIO_C_LCD_CS;
    c_data->set = GPIO_C_LCD_CLK;
    c_data->clear = GPIO_C_LCD_DAT;

    /* Enter the transmission state */
    c_data->clear = GPIO_C_LCD_CS;

    /* Clock data using the clock and data outputs */
    for (int bit = 0; bit < 16; bit++)
    {
        c_data->clear = GPIO_C_LCD_CLK;

        if (value & mask)
            c_data->set = GPIO_C_LCD_DAT;
        else
            c_data->clear = GPIO_C_LCD_DAT;

        c_data->set = GPIO_C_LCD_CLK;
        mask >>= 1;
    }

    c_data->set = GPIO_C_LCD_CS;
}

void backlight_set_duty(uchar value)
{
    uchar duty = ((value - Backlight_Min) / 5) << 3;

    /* R05h: GRB=0 (reset); PWM_DUTY=duty; SHDB2=1, SHDB1=1 (power-related);
             STB=0 (standby) */
    backlight_spi_send(0x0516 | duty);
    /* R05h: GRB=1 (normal operation); ... */
    backlight_spi_send(0x0546 | duty);
    /* R07h: HBLK=141 (horizontal blanking period from start of hsync pulse to
             data start) */
    backlight_spi_send(0x078d);
    /* R13h: IN_SEL=1 (alignment mode) */
    backlight_spi_send(0x1301);
    /* R05h: ...; STB=1 (not standby) */
    backlight_spi_send(0x0547 | duty);
}

uchar backlight_get_brightness(void)
{
    return backlight_brightness;
}

void backlight_set_brightness(int brightness)
{
    if (brightness < 0)
        brightness = 0;
    else if (brightness > 255)
        brightness = 255;

    backlight_brightness = brightness;
    backlight_spi_send(0x0300 | brightness);
}

void backlight_init(void)
{
    /* Set up LCD SPI pin directions */
    GPIO *c_dir = (GPIO *)(GPIO_PORT_C_DIR | KSEG1);
    GPIO *c_data = (GPIO *)(GPIO_PORT_C_DATA | KSEG1);
    c_dir->set = GPIO_C_LCD_CS | GPIO_C_LCD_DAT | GPIO_C_LCD_CLK;
    c_data->clear = GPIO_C_LCD_CS | GPIO_C_LCD_DAT | GPIO_C_LCD_CLK;

    GPIO *c_pull = (GPIO *)(GPIO_PORT_C_FUNC | KSEG1);
    c_pull->clear = GPIO_C_LCD_CS | GPIO_C_LCD_DAT | GPIO_C_LCD_CLK;

    backlight_set_duty(Backlight_Default);
    backlight_set_brightness(Backlight_Default);
}

void backlight_shutdown(void)
{
    /* R05h: GRB=1 (normal operation); SHDB2=1, SHDB1=1 (power-related);
             STB=0 (standby) */
    backlight_spi_send(0x0546);
}
