#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "ureg.h"

#include "power.h"
#include "archmx51.h"

void power_init_gpio(void)
{
    set_iomux_register((unsigned int *)IOMUXC_POWER, IOMUXC_POWER_BITS);
    set_gpio_direction_in((unsigned int *)GPIO_POWER_DIR, GPIO_POWER_BIT);

    set_iomux_register((unsigned int *)IOMUXC_LID, IOMUXC_LID_BITS);
    set_gpio_direction_in((unsigned int *)GPIO_LID_DIR, GPIO_LID_BIT);

    /* Enable daisy-chaining for ALT-4 mode. */
    set_iomux_register((unsigned int *)IOMUXC_GPIO3_IPP_IND_G_IN_1_SELECT_INPUT,
        1);
    set_iomux_register((unsigned int *)IOMUXC_RFKILL_SWITCH, IOMUXC_RFKILL_SWITCH_BITS);
    set_gpio_direction_in((unsigned int *)GPIO_RFKILL_SWITCH_DIR, GPIO_RFKILL_SWITCH_BIT);

    /* Speculative, non-working */
    set_iomux_register((unsigned int *)IOMUXC_POWER_WLAN, IOMUXC_POWER_WLAN_BITS);
    set_gpio_direction_out((unsigned int *)GPIO_WLAN_SHUTDOWN_DIR, GPIO_WLAN_SHUTDOWN_BIT);

    set_iomux_register((unsigned int *)IOMUXC_POWER_BLUETOOTH, IOMUXC_POWER_BLUETOOTH_BITS);
    set_gpio_direction_out((unsigned int *)GPIO_BLUETOOTH_SHUTDOWN_DIR, GPIO_BLUETOOTH_SHUTDOWN_BIT);

    set_iomux_register((unsigned int *)IOMUXC_POWEROFF, IOMUXC_POWEROFF_BITS);
    set_gpio_direction_out((unsigned int *)GPIO_POWEROFF_DIR, GPIO_POWEROFF_BIT);
}

int power_button_pressed(void)
{
    return (read_gpio((unsigned int *)GPIO_POWER_PSR,
                      (unsigned int)GPIO_POWER_BIT) & GPIO_POWER_BIT) == 0;
}

int power_lid_closed(void)
{
    return (read_gpio((unsigned int *)GPIO_LID_PSR,
                      (unsigned int)GPIO_LID_BIT) & GPIO_LID_BIT) == 0;
}

int power_rfkill_pressed(void)
{
    return (read_gpio((unsigned int *)GPIO_RFKILL_SWITCH_PSR,
                      (unsigned int)GPIO_RFKILL_SWITCH_BIT) & GPIO_RFKILL_SWITCH_BIT) != 0;
}

/* Speculative, non-working functions */
void power_wlan(int enable)
{
    write_gpio((unsigned int *)GPIO_WLAN_SHUTDOWN_DR, GPIO_WLAN_SHUTDOWN_BIT, enable);
}

void power_bluetooth(int enable)
{
    write_gpio((unsigned int *)GPIO_BLUETOOTH_SHUTDOWN_DR, GPIO_BLUETOOTH_SHUTDOWN_BIT, enable);
}

void power_off(void)
{
    toggle_gpio((unsigned int *)GPIO_POWEROFF_DR, (unsigned int)GPIO_POWEROFF_BIT);
}

/* Interrupt handler */
static void
powerintr(Ureg * ureg, void *)
{
    USED(ureg);
    /* During development this handler checks for the power button being
       pressed and resets the machine if so. Note that it doesn't clear the
       status flag because the routine is prepended to the IRQ list that
       contains the timer routine, and that routine will only be called if the
       same flag is set. (The two share the EPITTimer interrupt.) */
           
    if (power_button_pressed()) {
        /* Start the watchdog reset timer, causing a reset. */
        *(unsigned short *)WDOG1_WCR = 4;
    }
}

/* Entry point from main */
void power_init(void)
{
    power_init_gpio();

    /* Add another interrupt handler to the EPITimer interrupt. */
    EPITimer *tm = (EPITimer *)EPIT1;
    irqenable(&tm->sr, EPIT1SR_OCIF, powerintr, nil);
}
