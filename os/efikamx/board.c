#include "board.h"

board_rev board_revision(void)
{
    unsigned int rev = 0;
    rev |= read_gpio_enabled((unsigned int *)GPIO_EIM_CS3_PSR, GPIO_EIM_CS3_BIT);
    rev |= (read_gpio_enabled((unsigned int *)GPIO_EIM_CS4_PSR, GPIO_EIM_CS4_BIT) << 1);
    return rev;
}
