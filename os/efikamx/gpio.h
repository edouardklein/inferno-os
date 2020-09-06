#define GPIO1_BASE          0x73f84000
#define GPIO2_BASE          0x73f88000
#define GPIO3_BASE          0x73f8c000
#define GPIO4_BASE          0x73f90000

void set_gpio_direction_in(unsigned int *reg, unsigned int bit);
void set_gpio_direction_out(unsigned int *reg, unsigned int bit);
unsigned int read_gpio(unsigned int *reg, unsigned int bit);
unsigned int read_gpio_enabled(unsigned int *reg, unsigned int bit);
void write_gpio(unsigned int *reg, unsigned int bit, int enable);
void toggle_gpio(unsigned int *reg, unsigned int bit);
void power_init_gpio();
