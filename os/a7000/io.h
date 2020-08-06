typedef struct Intregs Intregs;

/* Interrupt control registers at 0x03200000
   [CL-PS7500FE Advance Data Book, p78] */

struct Intregs {
    u32int IOCR;                /* I/O control */
    u32int KBDDAT;              /* Keyboard data */
    u32int KBDCR;               /* Keyboard control */
    u32int IOLINES;             /* General purpose I/O lines */
    u32int IRQSTA;              /* IRQA status */
    u32int IRQRQA;              /* IRQA request/clear */
    u32int IRQMSKA;             /* IRQA mask */
    u32int SUSMODE;             /* Enter SUSPEND mode */
};

#define IRQA_ADDR       0x03200010
#define IRQA_FLYBACK    0x08
#define IRQA_TIMER0     0x20
#define IRQA_TIMER1     0x40

#define IRQB_ADDR       0x03200020
#define IRQB_KEYBD_RX   0x80

#define IRQC_ADDR       0x03200060

#define IRQD_ADDR       0x03200070
#define IRQD_MOUSE_RX   0x01
#define IRQD_MOUSE_TX   0x02

#define SOUND_DMA_ADDR  0x032001F0

struct irqregs {
    u32int status;              /* IRQSTx */
    u32int request;             /* IRQRQx request/clear */
    u32int mask;                /* IRQMSKx */
};

typedef struct irqregs irqregs;

struct ctlregs {
    u32int control;
    u32int status;
};

typedef struct ctlregs ctlregs;

#define ATOD_ADDR       0x032000E0

struct kbdregs
{
    int data;
    u32int control;
};

typedef struct kbdregs kbdregs;

#define KEYBOARD_ADDR   0x03200004
#define KEYBOARD_ENABLE 0x08

struct mouseregs
{
    int data;
    u32int control;
};

typedef struct mouseregs mouseregs;

#define MOUSE_ADDR      0x032000A8
#define MOUSE_ENABLE    0x08

/* Initial DMA address of the cursor image. */
#define CURSINIT        0x032001C4

#define VIDCR           0x032001E0
#define VIDCR_ENABLE    0x20
