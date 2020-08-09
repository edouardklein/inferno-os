#include "u.h"
#include "io.h"

void console_putc(int c)
{
    ub_putc((char)c);
}

void console_puts(char *s)
{
    ub_puts(s);
}

void console_serputs(char *s, int n)
{
    while(*s != 0 && n-- >=0) {
        if (*s == '\n')
            console_putc('\r');
        console_putc(*s++);
    }
}

void console_addr(void *a, int nl)
{
    static char s[16] = "0123456789abcdef";

    int shift;
    unsigned int addr = (unsigned int)a;

    for (shift = 28; shift >= 0; shift -= 4) {
        unsigned int v = (addr >> shift) & 0x0f;
        ub_putc(s[v]);
    }

    if (nl) {
        ub_putc(13);
        ub_putc(10);
    }
}

void console_uint(unsigned int i, int nl)
{
    console_addr((void *)i, nl);
}
