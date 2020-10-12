/* Defined on page 2-2 of MCIMX51 (in the CPU Memory Map). */

#define ESDHC1_BASE 0x70004000
#define ESDHC2_BASE 0x70008000

#define ESDHC1_DMA_BASE 0x1000
#define ESDHC2_DMA_BASE 0x2000

/* See page 31-6 of MCIMX51 for the eSDHC memory map. */

#define ESDHC_DSADDR        0x000
#define ESDHC_BLKATTR       0x004
#define ESDHC_CMDARG        0x008
#define ESDHC_XFERTYP       0x00c
#define ESDHC_CMDRSP0       0x010
#define ESDHC_CMDRSP1       0x014
#define ESDHC_CMDRSP2       0x018
#define ESDHC_CMDRSP3       0x01c
#define ESDHC_DATPORT       0x020
#define ESDHC_PRSSTAT       0x024
#define ESDHC_PROCTL        0x028
#define ESDHC_SYSCTL        0x02c
#define ESDHC_IRQSTAT       0x030
#define ESDHC_IRQSTATEN     0x034
#define ESDHC_IRQSIGEN      0x038
#define ESDHC_AUTOC12ERR    0x03c
#define ESDHC_HOSTCAPBLT    0x040
#define ESDHC_WML           0x044
#define ESDHC_FEVT          0x050
#define ESDHC_ADMAES        0x054
#define ESDHC_ADSADDR       0x058
#define ESDHC_VENDOR        0x0c0
#define ESDHC_HOSTVER       0x0fc

typedef enum _esdhc_host_version {
    ESDHC_V1_0 = 0x00,
    ESDHC_V2_0 = 0x10,
    ESDHC_V2_1 = 0x11,
    ESDHC_V2_2 = 0x12
} esdhc_host_version;

typedef enum _esdhc_voltages {
    ESDHC_VS18 = 1 << 26,
    ESDHC_VS30 = 1 << 25,
    ESDHC_VS33 = 1 << 24
} esdhc_voltages;

typedef enum _esdhc_features {
    ESDHC_SRS   = 1 << 23,
    ESDHC_DMAS  = 1 << 22,
    ESDHC_HSS   = 1 << 21,
    ESDHC_ADMAS = 1 << 20,
} esdhc_features;

typedef enum _esdhc_blkattr {
    ESDHC_BLKCNT_SHIFT  = 16,
    ESDHC_BLKCNT_MASK   = 0xffff0000,
    ESDHC_BLKSIZE_SHIFT = 0,
    ESDHC_BLKSIZE_MASK  = 0x00001fff
} esdhc_blkattr;

typedef enum _esdhc_xfertyp {
    ESDHC_XFERTYP_CMDINX_SHIFT  = 24,
    ESDHC_XFERTYP_CMDINX_MASK   = 0x3f000000,
    ESDHC_XFERTYP_CMDTYP_SHIFT  = 22,
    ESDHC_XFERTYP_CMDTYP_MASK   = 0x00c00000,
    ESDHC_XFERTYP_DPSEL         = 1 << 21,
    ESDHC_XFERTYP_CICEN         = 1 << 20,
    ESDHC_XFERTYP_CCCEN         = 1 << 19,
    ESDHC_XFERTYP_RSPTYP_SHIFT  = 16,
    ESDHC_XFERTYP_RSPTYP_MASK   = 0x00030000,
    ESDHC_XFERTYP_MSBSEL        = 0x20,
    ESDHC_XFERTYP_DTDSEL        = 0x10,
    ESDHC_XFERTYP_AC12EN        = 4,
    ESDHC_XFERTYP_BCEN          = 2,
    ESDHC_XFERTYP_DMAEN         = 1,

    ESDHC_XFERTYP_RESPONSE      = ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_CCCEN

} esdhc_xfertyp;

typedef enum _esdhc_prsstat {
    ESDHC_PRSSTAT_CDIHB     = 1,
    ESDHC_PRSSTAT_CIHB      = 2,
    ESDHC_PRSSTAT_DLA       = 4,
    ESDHC_PRSSTAT_SDSTB     = 8
} esdhc_prsstat;

typedef enum _esdhc_proctl {
    ESDHC_PROCTL_DTW_SHIFT  = 1,
    ESDHC_PROCTL_DTW_MASK   = 0x6
} esdhc_prsstat;

typedef enum _esdhc_sysctl {
    ESDHC_SYSCTL_IPGEN          = 1,
    ESDHC_SYSCTL_HCKEN          = 2,
    ESDHC_SYSCTL_PEREN          = 4,
    ESDHC_SYSCTL_SDCLKEN        = 8,
    ESDHC_SYSCTL_DVS_SHIFT      = 4,
    ESDHC_SYSCTL_DVS_MASK       = 0xf0,
    ESDHC_SYSCTL_SDCLKFS_SHIFT  = 8,
    ESDHC_SYSCTL_SDCLKFS_MASK   = 0xff00,
    ESDHC_SYSCTL_DTOCV_SHIFT    = 16,
    ESDHC_SYSCTL_DTOCV_MASK     = 0xf0000,
    ESDHC_SYSCTL_RSTA           = 0x1000000,
    ESDHC_SYSCTL_RSTC           = 0x2000000,
    ESDHC_SYSCTL_RSTD           = 0x4000000,
    ESDHC_SYSCTL_INITA          = 0x8000000
} esdhc_sysctl;

typedef enum _esdhc_irqstat {
    ESDHC_IRQSTAT_DMAE          = 0x10000000,
    ESDHC_IRQSTAT_CTOE          = 0x10000,
    ESDHC_IRQSTAT_DINT          = 8,
    ESDHC_IRQSTAT_TC            = 2,
    ESDHC_IRQSTAT_CC            = 1,

    ESDHC_IRQSTAT_ERRMASK       = ESDHC_IRQSTAT_DMAE | ESDHC_IRQSTAT_CTOE,
    ESDHC_IRQSTAT_FINISHED      = ESDHC_IRQSTAT_ERRMASK | ESDHC_IRQSTAT_TC,
    ESDHC_IRQSTAT_ALL           = 0x117f01ff
} esdhc_irqstat;

typedef enum _esdhc_irqstaten {
    ESDHC_IRQSTATEN_BRRSEN      = 0x20,
    ESDHC_IRQSTATEN_A12ESEN     = 0x01000000
} esdhc_irqstaten;

typedef enum _esdhc_commands {
    ESDHC_CMD_GO_IDLE_STATE         = 0,
    ESDHC_CMD_SEND_OP_COND          = 1,
    ESDHC_CMD_ALL_SEND_CID          = 2,
    ESDHC_CMD_SEND_RELATIVE_ADDR    = 3,
    ESDHC_CMD_SET_DSR               = 4,
    ESDHC_CMD_IO_SEND_OP_COND       = 5,
    ESDHC_CMD_SWITCH_FUNC           = 6,
    ESDHC_CMD_SELECT_CARD           = 7,
    ESDHC_CMD_SEND_EXT_CSD          = 8,
    ESDHC_CMD_SEND_CSD              = 9,
    ESDHC_CMD_SEND_CID              = 10,
    ESDHC_CMD_READ_DAT_UNTIL_STOP   = 11,
    ESDHC_CMD_STOP_TRANSMISSION     = 12,
    ESDHC_CMD_SEND_STATUS           = 13,
    ESDHC_CMD_GO_INACTIVE_STATE     = 15,
    ESDHC_CMD_SET_BLOCKLEN          = 16,
    ESDHC_CMD_READ_SINGLE_BLOCK     = 17,
    ESDHC_CMD_READ_MULTIPLE_BLOCK   = 18,
    ESDHC_CMD_WRITE_DAT_UNTIL_STOP  = 20,
    ESDHC_CMD_WRITE_BLOCK           = 24,
    ESDHC_CMD_WRITE_MULTIPLE_BLOCK  = 25,
    ESDHC_CMD_PROGRAM_CID           = 26,
    ESDHC_CMD_PROGRAM_CSD           = 27,
    ESDHC_CMD_SET_WRITE_PROT        = 28,
    ESDHC_CMD_CLR_WRITE_PROT        = 29,
    ESDHC_CMD_SEND_WRITE_PROT       = 30,
    ESDHC_CMD_TAG_SECTOR_START      = 32,
    ESDHC_CMD_TAG_SECTOR_END        = 33,
    ESDHC_CMD_UNTAG_SECTOR          = 34,
    ESDHC_CMD_TAG_ERASE_GROUP_START = 35,
    ESDHC_CMD_TAG_ERASE_GROUP_END   = 36,
    ESDHC_CMD_UNTAG_ERASE_GROUP     = 37,
    ESDHC_CMD_ERASE                 = 38,
    ESDHC_CMD_FAST_IO               = 39,
    ESDHC_CMD_GO_IRQ_STATE          = 40,
    ESDHC_CMD_SD_APP_OP_COND        = 41,
    ESDHC_CMD_LOCK_UNLOCK           = 42,
    ESDHC_CMD_IO_RW_DIRECT          = 52,
    ESDHC_CMD_IO_RW_EXTENDED        = 53,
    ESDHC_CMD_APP_CMD               = 55,
    ESDHC_CMD_GEN_CMD               = 56,
    ESDHC_CMD_RW_MULTIPLE_REGISTER  = 60,
    ESDHC_CMD_RW_MULTIPLE_BLOCK     = 61
} esdhc_commands;

typedef enum _esdhc_responses {
    ESDHC_RESP_NO_RESPONSE = 0,
    ESDHC_RESP_R1,
    ESDHC_RESP_R1b,
    ESDHC_RESP_R2,
    ESDHC_RESP_R3,
    ESDHC_RESP_R4,
    ESDHC_RESP_R5,
    ESDHC_RESP_R5b,
    ESDHC_RESP_R6
} esdhc_responses;

/* As defined in U-Boot's include/mmc.h: */
#define ESDHC_SD_CMD_SEND_IF_COND   8
#define ESDHC_OCR_BUSY              0x80000000
#define ESDHC_OCR_HCS               0x40000000
#define ESDHC_OCR_VOLTAGE_MASK      0x007fff80
#define ESDHC_OCR_ACCESS_MODE       0x60000000

#define ESDHC_VDD_165_195   0x00000080
#define ESDHC_VDD_29_30     0x00020000
#define ESDHC_VDD_30_31     0x00040000
#define ESDHC_VDD_32_33     0x00100000
#define ESDHC_VDD_33_34     0x00200000
