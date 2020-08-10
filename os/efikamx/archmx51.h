/* MCIMX51 is the MCIMX51 Multimedia Applications Processor Reference Manual */

/* See page 2-3 of MCIMX51 for this constant: */
#define EPIT1               0x73fac000

#define EPIT1CR             0x73fac000
#define EPIT1CR_CLKSRC      0x03000000
#define EPIT1CR_IPG_CLK_32K 0x03000000
#define EPIT1CR_OM          0x00c00000
#define EPIT1CR_OM_TOGGLE   0x00400000
#define EPIT1CR_STOPEN      0x00200000
#define EPIT1CR_WAITEN      0x00080000
#define EPIT1CR_IOVW        0x00020000
#define EPIT1CR_SWR         0x00010000
#define EPIT1CR_RLD         0x00000008
#define EPIT1CR_OCIEN       0x00000004
#define EPIT1CR_ENMOD       0x00000002
#define EPIT1CR_EN          0x00000001

#define EPIT1SR             0x73fac004
#define EPIT1SR_OCIF        0x01

#define EPIT1LR             0x73fac008
#define EPIT1CMPR           0x73fac00c
#define EPIT1CNR            0x73fac010

/* See the TZIC documentation in the MXIMX51 Reference Manual. Also see the
   sys/arm/freescale/imx/tzic.c and im51_tzicreg.h files in FreeBSD. */
#define TZIC_INTCTRL        0xe0000000
#define INTCTRL_NSEN_MASK   0x80000000
#define INTCTRL_NSEN        0x00010000
#define INTCTRL_EN          0x00000001

#define TZIC_PRIOMASK       0xe000000c
#define TZIC_SYNCCTRL       0xe0000010
#define SYNCCTRL_LOWLATENCY 0x0
#define SYNCCTRL_LOWPOWER   0x1

#define TZIC_DSMINT         0xe0000014
#define DSMINT_UPDATES      0
#define DSMINT_NO_UPDATES   1

#define TZIC_INTSEC(i, v)   (*(unsigned int *)(0xe0000080 + (4 * i)) = v)
#define TZIC_ENSET(i, v)    (*(unsigned int *)(0xe0000100 + (4 * i)) = v)
#define TZIC_ENCLEAR(i, v)  (*(unsigned int *)(0xe0000180 + (4 * i)) = v)
#define TZIC_SRCCLEAR(i, v) (*(unsigned int *)(0xe0000280 + (4 * i)) = v)
#define TZIC_PRIORITY(i, v) (*(unsigned int *)(0xe0000400 + (4 * i)) = v)

/* ENSET1 is IRQs 32 to 63, so 40 is bit 8. */
#define TZIC_EPIT_IRQ40     0x00000100

#define SECURE              0
#define INSECURE            0xffffffff

/* See table 29-2, page 29-3 of MCIMX51 for this layout: */
struct EPITimer {
    unsigned int  cr;
    unsigned int  sr;
    unsigned int  lr;
    unsigned int  cmpr;
    unsigned int  cnr;
};
typedef struct EPITimer EPITimer;
