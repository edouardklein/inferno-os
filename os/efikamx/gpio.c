void set_gpio_direction_in(unsigned int *reg, unsigned int bit)
{
    unsigned int previous = *reg;
    *reg = previous & ~bit;
}

void set_gpio_direction_out(unsigned int *reg, unsigned int bit)
{
    unsigned int previous = *reg;
    *reg = previous | bit;
}

unsigned int read_gpio(unsigned int *reg, unsigned int bit)
{
    return *reg & bit;
}

unsigned int read_gpio_enabled(unsigned int *reg, unsigned int bit)
{
    return (*reg & bit) == bit ? 1 : 0;
}

void write_gpio(unsigned int *reg, unsigned int bit, int enable)
{
    if (enable)
        *reg = *reg | bit;
    else
        *reg = *reg & ~bit;
}

void toggle_gpio(unsigned int *reg, unsigned int bit)
{
    unsigned int previous = *reg;
    *reg = previous ^ bit;
}
