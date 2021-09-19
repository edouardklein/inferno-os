#include "u.h"
#include "../../port/lib.h"
#include "../dat.h"
#include "../mem.h"
#include "../fns.h"

#include "../hardware.h"

void power_init(void)
{
    GPIO *c_func = (GPIO *)(GPIO_PORT_C_FUNC | KSEG1);
    GPIO *c_sel = (GPIO *)(GPIO_PORT_C_SEL | KSEG1);
    GPIO *c_dir = (GPIO *)(GPIO_PORT_C_DIR | KSEG1);
    GPIO *c_pull = (GPIO *)(GPIO_PORT_C_PULL | KSEG1);
    /* GPIO/interrupt, GPIO selected, input, pull up/down */
    c_func->clear = GPIO_Charging;
    c_sel->clear = GPIO_Charging;
    c_dir->clear = GPIO_Charging;
    c_pull->clear = GPIO_Charging;

    GPIO *d_func = (GPIO *)(GPIO_PORT_D_FUNC | KSEG1);
    GPIO *d_sel = (GPIO *)(GPIO_PORT_D_SEL | KSEG1);
    GPIO *d_dir = (GPIO *)(GPIO_PORT_D_DIR | KSEG1);
    GPIO *d_pull = (GPIO *)(GPIO_PORT_D_PULL | KSEG1);
    /* GPIO/interrupt function, GPIO selected, direction in, pull up/down */
    d_func->clear = GPIO_Power;
    d_sel->clear = GPIO_Power;
    d_dir->clear = GPIO_Power;
    d_pull->clear = GPIO_Power;

    /* Set the watchdog clock source, target value and initial counter value,
       no clock prescaling */
    Watchdog *wd = (Watchdog *)(WATCHDOG_BASE | KSEG1);
    wd->control = WD_ExtEnable;
    wd->data = 1;
    wd->counter = 0;
}

int power_button_pressed(void)
{
    GPIO *d_pin = (GPIO *)(GPIO_PORT_D_PIN | KSEG1);
    return (d_pin->data & GPIO_Power) ? 0: 1;
}

int power_charging(void)
{
    GPIO *c_pin = (GPIO *)(GPIO_PORT_C_PIN | KSEG1);
    return (c_pin->data & GPIO_Charging) ? 0: 1;
}

/* Called by devcons when "reboot" is sent to /dev/sysctl */
void reboot(void)
{
    /* Enable the watchdog counter, triggering a reboot */
    Watchdog *wd = (Watchdog *)(WATCHDOG_BASE | KSEG1);
    wd->enable = 1;
}

/* Called by devcons when "halt" is sent to /dev/sysctl */
void halt(void)
{
    Hibernate *h = (Hibernate *)(HIB_BASE | KSEG1);
    h->control |= Hibernate_PD;
    spllo();
    for (;;) {}
}
