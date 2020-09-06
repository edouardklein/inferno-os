#define IOMUXC_BASE 0x73fa8000

/* From U-Boot's arch/arm/include/asm/arch-mx5/iomux.h: */

typedef enum iomux_pad_config {
    PAD_CTL_SRE_SLOW = 0x0 << 0,            /* Slow slew rate */
    PAD_CTL_SRE_FAST = 0x1 << 0,            /* Fast slew rate */
    PAD_CTL_DRV_LOW = 0x0 << 1,             /* Low drive strength */
    PAD_CTL_DRV_MEDIUM = 0x1 << 1,          /* Medium drive strength */
    PAD_CTL_DRV_HIGH = 0x2 << 1,            /* High drive strength */
    PAD_CTL_DRV_MAX = 0x3 << 1,             /* Max drive strength */
    PAD_CTL_ODE_OPENDRAIN_NONE = 0x0 << 3,  /* Opendrain disable */
    PAD_CTL_ODE_OPENDRAIN_ENABLE = 0x1 << 3,/* Opendrain enable */
    PAD_CTL_100K_PD = 0x0 << 4,             /* 100Kohm pulldown */
    PAD_CTL_47K_PU = 0x1 << 4,              /* 47Kohm pullup */
    PAD_CTL_100K_PU = 0x2 << 4,             /* 100Kohm pullup */
    PAD_CTL_22K_PU = 0x3 << 4,              /* 22Kohm pullup */
    PAD_CTL_PUE_KEEPER = 0x0 << 6,          /* enable pulldown */
    PAD_CTL_PUE_PULL = 0x1 << 6,            /* enable pullup */
    PAD_CTL_PKE_NONE = 0x0 << 7,            /* Disable pullup/pulldown */
    PAD_CTL_PKE_ENABLE = 0x1 << 7,          /* Enable pullup/pulldown */
    PAD_CTL_HYS_NONE = 0x0 << 8,            /* Hysteresis disabled */
    PAD_CTL_HYS_ENABLE = 0x1 << 8,          /* Hysteresis enabled */
    PAD_CTL_DDR_INPUT_CMOS = 0x0 << 9,      /* DDR input CMOS */
    PAD_CTL_DDR_INPUT_DDR = 0x1 << 9,       /* DDR input DDR */
    PAD_CTL_DRV_VOT_LOW = 0x1 << 13,        /* Low voltage mode */
    PAD_CTL_DRV_VOT_HIGH = 0x0 << 13,       /* High voltage mode */
} iomux_pad_config_t;

#define IOMUXC_SION 0x10

void set_iomux_register(unsigned int *reg, unsigned int value);
