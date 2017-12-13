#include <lib9.h>

uintptr
getcallerpc(void *x)
{
    return __builtin_return_address(1);
}

