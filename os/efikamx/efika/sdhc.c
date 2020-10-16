#include    "u.h"
#include    "../port/lib.h"
#include    "mem.h"
#include    "dat.h"
#include    "fns.h"
#include    "../port/error.h"

#include "core.h"
#include "clocks.h"
#include "sdhc.h"

static unsigned int xferinfo[9] = {
    {0x00000 | 0                   | 0},                   /* ESDHC_RESP_NO_RESPONSE */
    {0x20000 | ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_CCCEN}, /* ESDHC_RESP_R1          */
    {0x30000 | ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_CCCEN}, /* ESDHC_RESP_R1b         */
    {0x10000 | 0                   | ESDHC_XFERTYP_CCCEN}, /* ESDHC_RESP_R2          */
    {0x20000 | 0                   | 0},                   /* ESDHC_RESP_R3          */
    {0x20000 | 0                   | 0},                   /* ESDHC_RESP_R4          */
    {0x20000 | ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_CCCEN}, /* ESDHC_RESP_R5          */
    {0x30000 | ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_CCCEN}, /* ESDHC_RESP_R5b         */
    {0x20000 | ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_CCCEN}  /* ESDHC_RESP_R6          */
};

static unsigned int response_types[62] = {
    ESDHC_RESP_NO_RESPONSE,     /* CMD0     ESDHC_CMD_GO_IDLE_STATE */
    ESDHC_RESP_R3,              /*          ESDHC_CMD_SEND_OP_COND */
    ESDHC_RESP_R2,              /*          ESDHC_CMD_ALL_SEND_CID */
    ESDHC_RESP_R6,              /* for SDIO ESDHC_CMD_SEND_RELATIVE_ADDR */
    ESDHC_RESP_NO_RESPONSE,     /*          ESDHC_CMD_SET_DSR */
    ESDHC_RESP_R4,              /*          ESDHC_CMD_IO_SEND_OP_COND */
    ESDHC_RESP_R1,              /* for SDIO ESDHC_CMD_SWITCH_FUNC */
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_SELECT_CARD */
    ESDHC_RESP_R1,              /* CMD8     ESDHC_CMD_SEND_EXT_CSD */
    ESDHC_RESP_R2,              /*          ESDHC_CMD_SEND_CSD */
    ESDHC_RESP_R2,              /*          ESDHC_CMD_SEND_CID */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_READ_DAT_UNTIL_STOP */
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_STOP_TRANSMISSION */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_SEND_STATUS */
    0,                          /* reserved */
    ESDHC_RESP_NO_RESPONSE,     /*          ESDHC_CMD_GO_INACTIVE_STATE */
    ESDHC_RESP_R1,              /* CMD16    ESDHC_CMD_SET_BLOCKLEN */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_READ_SINGLE_BLOCK */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_READ_MULTIPLE_BLOCK */
    0,
    ESDHC_RESP_R1,              /*          ESDHC_CMD_WRITE_DAT_UNTIL_STOP */
    0,
    0,
    0,
    ESDHC_RESP_R1,              /* CMD24    ESDHC_CMD_WRITE_BLOCK */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_WRITE_MULTIPLE_BLOCK */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_PROGRAM_CID */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_PROGRAM_CSD */
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_SET_WRITE_PROT */
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_CLR_WRITE_PROT */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_SEND_WRITE_PROT */
    0,
    ESDHC_RESP_R1,              /* CMD32    ESDHC_CMD_TAG_SECTOR_START */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_TAG_SECTOR_END */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_UNTAG_SECTOR */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_TAG_ERASE_GROUP_START */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_TAG_ERASE_GROUP_END */
    ESDHC_RESP_R1,              /*          ESDHC_CMD_UNTAG_ERASE_GROUP */
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_ERASE */
    ESDHC_RESP_R4,              /*          ESDHC_CMD_FAST_IO */
    ESDHC_RESP_R5,              /* CMD40    ESDHC_CMD_GO_IRQ_STATE */
    ESDHC_RESP_R3,              /*          ESDHC_CMD_SD_APP_OP_COND */
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_LOCK_UNLOCK */
    0,
    0,
    0,
    0,
    0,
    0,                          /* CMD48 is reserved */
    0,
    0,
    0,
    ESDHC_RESP_R5,              /*          ESDHC_CMD_IO_RW_DIRECT */
    ESDHC_RESP_R5,              /*          ESDHC_CMD_IO_RW_EXTENDED */
    0,
    ESDHC_RESP_R1,              /*          ESDHC_CMD_APP_CMD */
    ESDHC_RESP_R1b,             /* CMD56    ESDHC_CMD_GEN_CMD */
    0,
    0,
    0,
    ESDHC_RESP_R1b,             /*          ESDHC_CMD_RW_MULTIPLE_REGISTER */
    ESDHC_RESP_R1b              /* CMD61    ESDHC_CMD_RW_MULTIPLE_BLOCK */
};

esdhc_host_version sdhc_host_version(sdhc_interface *sdhc)
{
    return (sdhc_read_reg(sdhc, ESDHC_HOSTVER) >> 8) & 0xff;
}

unsigned int sdhc_read_reg(sdhc_interface *sdhc, unsigned int offset)
{
    /* Be explicit about the type of the resulting address. */
    unsigned int addr = sdhc->base + offset;
    return read_addr(addr);
}

void sdhc_write_reg(sdhc_interface *sdhc, unsigned int offset, unsigned int value)
{
    /* Be explicit about the type of the resulting address. */
    unsigned int addr = sdhc->base + offset;
    write_addr(addr, value);
}

void sdhc_scale_clock(unsigned int clk, unsigned int target, unsigned int *d1,
                      unsigned int *d2)
{
    unsigned int div1 = 1, div2 = 1;
    while ((clk / div1) > (target * 16))
        div1 <<= 1;

    while ((clk / (div1 * div2)) > target)
        div2 += 1;

    (*d1) = div1 >> 1;  /* scale = 1 << SDCLKFS */
    (*d2) = div2 - 1;   /* scale = DVS + 1 */
}

void sdhc_wait_until_clear(sdhc_interface *sdhc, unsigned int reg, unsigned int bit)
{
    while (sdhc_read_reg(sdhc, reg) & bit)
        mdelay(1);
}

void sdhc_wait_until_set(sdhc_interface *sdhc, unsigned int reg, unsigned int bit)
{
    while (!(sdhc_read_reg(sdhc, reg) & bit))
        mdelay(1);
}

void sdhc_set_clock(sdhc_interface *sdhc, unsigned int frequency)
{
    /* Get the peripheral clock frequency. */
    unsigned int freq = clock_periph_frequency();

    /* Disable the clock. */
    sdhc_write_reg(sdhc, ESDHC_SYSCTL, sdhc_read_reg(sdhc, ESDHC_SYSCTL) & ~ESDHC_SYSCTL_SDCLKEN);

    unsigned int sdclkfs, dvs;
    sdhc_scale_clock(freq, frequency, &sdclkfs, &dvs);
    sdhc_write_reg(sdhc, ESDHC_SYSCTL,
                     (sdhc_read_reg(sdhc, ESDHC_SYSCTL) &
                      ~(ESDHC_SYSCTL_DVS_MASK | ESDHC_SYSCTL_SDCLKFS_MASK)) |
                     (sdclkfs << ESDHC_SYSCTL_SDCLKFS_SHIFT) |
                     (dvs << ESDHC_SYSCTL_DVS_SHIFT));

    /* Wait for the clock to become stable again. */
    sdhc_wait_until_set(sdhc, ESDHC_PRSSTAT, ESDHC_PRSSTAT_SDSTB);

    /* Enable the clock again. */
    sdhc_write_reg(sdhc, ESDHC_SYSCTL, sdhc_read_reg(sdhc, ESDHC_SYSCTL) | ESDHC_SYSCTL_SDCLKEN);
}

unsigned int sdhc_send_command(sdhc_interface *sdhc, unsigned int command,
                               unsigned int arg, void *data)
{
    USED(data);
/*    if (command == ESDHC_CMD_READ_MULTIPLE_BLOCK) {
        ub_puts("Send command ");
        console_uint(command, 0);
        ub_puts(" arg ");
        console_uint(arg, 0);
    }
*/
    /* Wait for the command inhibit bits to be cleared. */
    sdhc_wait_until_clear(sdhc, ESDHC_PRSSTAT, ESDHC_PRSSTAT_CIHB | ESDHC_PRSSTAT_CDIHB);

    /* Wait for the data line active bit to be cleared. */
    sdhc_wait_until_clear(sdhc, ESDHC_PRSSTAT, ESDHC_PRSSTAT_DLA);

    mdelay(1);

    /* Set the command arguments. */
    sdhc_write_reg(sdhc, ESDHC_CMDARG, arg);

    /* Set the transfer type. */
    unsigned int xfertyp = (command << ESDHC_XFERTYP_CMDINX_SHIFT);

    /* Also set DMAEN when reading or writing data using internal DMA (see
       section 31.5.1 of the MCIMX51 guide). */
    if (sdhc->dma) xfertyp |= ESDHC_XFERTYP_DMAEN;

    switch (command) {
    case ESDHC_CMD_READ_SINGLE_BLOCK:
        xfertyp |= ESDHC_XFERTYP_DPSEL |
                   ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_DTDSEL;
        break;
    case ESDHC_CMD_READ_MULTIPLE_BLOCK:
        xfertyp |= ESDHC_XFERTYP_DPSEL |
                   ESDHC_XFERTYP_CICEN | ESDHC_XFERTYP_DTDSEL |
                   ESDHC_XFERTYP_MSBSEL | ESDHC_XFERTYP_AC12EN |
                   ESDHC_XFERTYP_BCEN;
        break;
    default:
        ;
    }

    /* Mask IRQs. */
    sdhc_write_reg(sdhc, ESDHC_IRQSIGEN, 0);

    /* Enable DMA, transaction complete and timeout status reporting. */
    sdhc_write_reg(sdhc, ESDHC_IRQSTATEN,
        sdhc_read_reg(sdhc, ESDHC_IRQSTATEN) | ESDHC_IRQSTAT_FINISHED
                                             | ESDHC_IRQSTAT_CC);

    /* Clear the status bits. */
    sdhc_write_reg(sdhc, ESDHC_IRQSTAT, ESDHC_IRQSTAT_ALL);

    unsigned int resp = response_types[command];
    xfertyp |= xferinfo[resp];
/*
    if (command == ESDHC_CMD_READ_MULTIPLE_BLOCK) {
        ub_puts(" xfertyp = ");
        console_uint(xfertyp, 0);
    }
*/
    sdhc_write_reg(sdhc, ESDHC_XFERTYP, xfertyp);

    /* Wait for the command to be sent or time out. */
    sdhc_wait_until_set(sdhc, ESDHC_IRQSTAT, ESDHC_IRQSTAT_CC | ESDHC_IRQSTAT_CTOE);

/*
    if (command == ESDHC_CMD_READ_MULTIPLE_BLOCK) {
        ub_puts(" irqstat = ");
        console_uint(irqstat, 1);
    }
*/

    unsigned int irqstat = sdhc_read_reg(sdhc, ESDHC_IRQSTAT);
    return irqstat & ESDHC_IRQSTAT_CTOE;
}

unsigned int sdhc_go_idle(sdhc_interface *sdhc)
{
    return sdhc_send_command(sdhc, ESDHC_CMD_GO_IDLE_STATE, 0, 0);
}

unsigned int sdhc_send_if_cond(sdhc_interface *sdhc)
{
    /* Read the host capabilities to find the range of supported voltages. */

    int vs18 = ((sdhc_read_reg(sdhc, ESDHC_HOSTCAPBLT) & ESDHC_VS18) != 0) ? 1 : 0;
    int vs30 = ((sdhc_read_reg(sdhc, ESDHC_HOSTCAPBLT) & ESDHC_VS30) != 0) ? 1 : 0;
    int vs33 = ((sdhc_read_reg(sdhc, ESDHC_HOSTCAPBLT) & ESDHC_VS33) != 0) ? 1 : 0;

    /* Record the voltages reported by the host controller in the format used
       by the Operation Conditions Register (OCR). */
    sdhc->voltages = 0;
    sdhc->voltages |= (vs18 != 0) ? ESDHC_VDD_165_195 : 0;
    sdhc->voltages |= (vs30 != 0) ? (ESDHC_VDD_29_30 | ESDHC_VDD_30_31) : 0;
    sdhc->voltages |= (vs33 != 0) ? (ESDHC_VDD_32_33 | ESDHC_VDD_33_34) : 0;

    unsigned int arg = ((vs30 || vs33) != 0) ? 0x1aa : 0x0aa;

    /* This command expects an R7 response but it seems that the R1 response
       we check for via the response_types array is compatible. */

    unsigned int result = sdhc_send_command(sdhc, ESDHC_SD_CMD_SEND_IF_COND, arg, 0);
    unsigned int response = sdhc_read_reg(sdhc, ESDHC_CMDRSP0);

    /* If the command produced an error then report it. */
    if (result)
        return result;

    /* Return, indicating a failure. This is something U-Boot does at this point. */
    if (response & 0xff != 0xaa)
        return ~0;

    /* Record that the card uses version 2 of the standard. */
    sdhc->sd_version = 2;

    return 0;
}

unsigned int sdhc_send_op_cond(sdhc_interface *sdhc)
{
    /* As in U-Boot, use a timeout to prevent hanging. */
    unsigned int timeout = 10;
    unsigned int response;

    do {
        unsigned int result;
        result = sdhc_send_command(sdhc, ESDHC_CMD_APP_CMD, 0, 0);
        if (result)
            return result;

        /* Report the voltages supported by the host controller and set the
           Host Capacity Support (HCS) bit if the SD version in use allows it.
           Both of these appear to be necessary. */
        unsigned int arg = sdhc->voltages & 0xff8000;
        if (sdhc->sd_version == 2) arg |= ESDHC_OCR_HCS;

        result = sdhc_send_command(sdhc, ESDHC_CMD_SD_APP_OP_COND, arg, 0);
        response = sdhc_read_reg(sdhc, ESDHC_CMDRSP0);
        if (result)
            return result;

        mdelay(1);
        timeout--;

    } while (((response & ESDHC_OCR_BUSY) == 0) && (timeout > 0));

    if (timeout == 0)
        return ~0;

    return 0;
}

unsigned int read_csd(unsigned int a[], unsigned int first, unsigned int last)
{
    unsigned int v = 0;

    /* The controller only gives us bits 8...127 in bits 0...119. */
    first -= 8;
    last -= 8;
    unsigned int l = last - first + 1;
    unsigned int mask;

    if (l == 32)
        mask = 0xffffffff;
    else
        mask = (1 << l) - 1;

    unsigned int i0 = first / 32;
    unsigned int j = first % 32;
    unsigned int i1 = last / 32;

    v = (a[i0] >> j) & mask;
    
    if (i0 != i1) {
        /* Append the rest of the field from the next word. */
        unsigned int s = 32 - j;
        mask = mask >> s;
        unsigned int v1 = a[i1] & mask;
        v |= (v1 << s);
    }

    return v;
}

unsigned int sdhc_identify_cards(sdhc_interface *sdhc)
{
    for (;;) {
        unsigned int err;

        /* Request the card identification number (CID), returning if the
           command times out. */
        err = sdhc_send_command(sdhc, ESDHC_CMD_ALL_SEND_CID, 0, 0);
        if (err) break;

        /* Keep the CID for future use. */
        sdhc->cid[0] = sdhc_read_reg(sdhc, ESDHC_CMDRSP0);
        sdhc->cid[1] = sdhc_read_reg(sdhc, ESDHC_CMDRSP1);
        sdhc->cid[2] = sdhc_read_reg(sdhc, ESDHC_CMDRSP2);
        sdhc->cid[3] = sdhc_read_reg(sdhc, ESDHC_CMDRSP3);

        /* https://www.cameramemoryspeed.com/sd-memory-card-faq/reading-sd-card-cid-serial-psn-internal-numbers/ */
/*        print("man=%ud\n", sdhc->cid[3] >> 16);
        print("oemid=%ux\n", sdhc->cid[3] & 0xffff);
        print("name=");
        unsigned int v = sdhc->cid[2];
        for (int i = 24; i >= 0; i -= 8)
            print("%c", (v >> i) & 0xff);

        print("%c\n", sdhc->cid[1] >> 24);*/

        /* Request the Relative Card Address (RCA) and keep it for future
           reference. */
        err = sdhc_send_command(sdhc, ESDHC_CMD_SEND_RELATIVE_ADDR, 0, 0);
        if (err) return 1;

        sdhc->rca = (sdhc_read_reg(sdhc, ESDHC_CMDRSP0) >> 16) & 0xffff;
    }

    /* Indicate success. */
    return 0;
}

unsigned int sdhc_send_csd(sdhc_interface *sdhc)
{
    unsigned int err;
    err = sdhc_send_command(sdhc, ESDHC_CMD_SEND_CSD, sdhc->rca << 16, 0);
    if (err) return err;

    /* Keep the CSD for future use. */
    sdhc->csd[0] = sdhc_read_reg(sdhc, ESDHC_CMDRSP0);
    sdhc->csd[1] = sdhc_read_reg(sdhc, ESDHC_CMDRSP1);
    sdhc->csd[2] = sdhc_read_reg(sdhc, ESDHC_CMDRSP2);
    sdhc->csd[3] = sdhc_read_reg(sdhc, ESDHC_CMDRSP3);

    /* Indicate success. */
    return 0;
}

unsigned int sdhc_set_block_length(sdhc_interface *sdhc)
{
    return sdhc_send_command(sdhc, ESDHC_CMD_SET_BLOCKLEN, sdhc->blocklen, 0);
}

static sdhc_interface *sdhc_selected;

unsigned int sdhc_select_card(sdhc_interface *sdhc)
{
    if (sdhc_selected == sdhc)
        return 0;

    unsigned int err = sdhc_send_command(sdhc, ESDHC_CMD_SELECT_CARD, sdhc->rca << 16, 0);
    if (!err)
        sdhc_selected = sdhc;
    else
        return err;

    /* Set the block length. */
    sdhc->blocklen = 512;
    return sdhc_set_block_length(sdhc);
}

unsigned int sdhc_read_blocks(sdhc_interface *sdhc, unsigned long card_addr,
                              void *mem_addr, unsigned long sectors)
{
    /* Set the eSDHC block size. */
    sdhc_write_reg(sdhc, ESDHC_BLKATTR, ((sectors & 0xffff) << ESDHC_BLKCNT_SHIFT) | sdhc->blocklen);

    /* Set the destination address in memory. */
    sdhc_write_reg(sdhc, ESDHC_DSADDR, (unsigned int)mem_addr);

    /* Disable the buffer read ready bit. */
    /* sdhc_write_reg(sdhc, ESDHC_IRQSTATEN, sdhc_read_reg(sdhc, ESDHC_IRQSTATEN) & ~ESDHC_IRQSTATEN_BRRSEN); */

    if (sectors == 1)
        return sdhc_send_command(sdhc, ESDHC_CMD_READ_SINGLE_BLOCK, (unsigned int)card_addr, 0);
    else
        return sdhc_send_command(sdhc, ESDHC_CMD_READ_MULTIPLE_BLOCK, (unsigned int)card_addr, 0);
}

int sdhc_init(sdhc_interface *sdhc)
{
    unsigned int err;

    /* Collect some information about the host interface. */
    unsigned int cap = sdhc_read_reg(sdhc, ESDHC_HOSTCAPBLT);
    sdhc->hss = (cap & ESDHC_HSS) ? 1 : 0;
    sdhc->dma = (cap & ESDHC_DMAS) ? 1 : 0;

    /* Set up the eSDHC pins. */

    /* These two pins are configured to be GPIO input pin, even though it
       doesn't look like the iomux has been configured to use the correct ALT
       mode for that.
       However, U-Boot does use the appropriate macro to build constants to use
       for these pins (see _MXC_BUILD_GPIO_PIN in the
       arch/arm/include/asm/arch-mx5/mx5x_pins.h file). */

    /* Card detect pin */
    set_iomux_register((unsigned int *)IOMUXC_SDHC_CD_MUX, IOMUXC_SDHC_CD_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SDHC_CD_PAD, IOMUXC_SDHC_CD_PAD_BITS);
    set_gpio_direction_in((unsigned int *)GPIO_SDHC_CD_DIR, GPIO_SDHC_CD_BIT);

    /* Write protect pin? */
    set_iomux_register((unsigned int *)IOMUXC_SDHC_WP_MUX, IOMUXC_SDHC_WP_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SDHC_WP_PAD, IOMUXC_SDHC_WP_PAD_BITS);
    set_gpio_direction_in((unsigned int *)GPIO_SDHC_WP_DIR, GPIO_SDHC_WP_BIT);

    /* CMD, CLK, DATA0, DATA1, DATA2, DATA3 */
    set_iomux_register((unsigned int *)IOMUXC_SD1_CMD_MUX, IOMUXC_SD1_CMD_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_CMD_PAD, IOMUXC_SD1_CMD_PAD_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_CLK_MUX, IOMUXC_SD1_CLK_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_CLK_PAD, IOMUXC_SD1_CLK_PAD_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA0_MUX, IOMUXC_SD1_DATA0_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA0_PAD, IOMUXC_SD1_DATA0_PAD_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA1_MUX, IOMUXC_SD1_DATA1_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA1_PAD, IOMUXC_SD1_DATA1_PAD_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA2_MUX, IOMUXC_SD1_DATA2_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA2_PAD, IOMUXC_SD1_DATA2_PAD_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA3_MUX, IOMUXC_SD1_DATA3_MUX_BITS);
    set_iomux_register((unsigned int *)IOMUXC_SD1_DATA3_PAD, IOMUXC_SD1_DATA3_PAD_BITS);

    /* There is also another card slot on the ESDHC interface in the Smartbook. */

    /* Reset the interface. */
    sdhc_write_reg(sdhc, ESDHC_SYSCTL, sdhc_read_reg(sdhc, ESDHC_SYSCTL) | ESDHC_SYSCTL_RSTA);
    sdhc_wait_until_clear(sdhc, ESDHC_SYSCTL, ESDHC_SYSCTL_RSTA);

    /* Configure the eSDHC registers. */

    /* Set the read and write burst lengths to 8, and the watermark levels to 16. */
    sdhc_write_reg(sdhc, ESDHC_WML, (8 << 24) | (16 << 16) | (8 << 8) | (16 << 0));

    /* Change the SD clock to 400 kHz to initialise communication. */
    sdhc_set_clock(sdhc, 400000);

    /* Initialise the card (SDCLKEN must be set for this to work - page 31-89).
       This sends 80 clock pulses to the card. */
    sdhc_write_reg(sdhc, ESDHC_SYSCTL, sdhc_read_reg(sdhc, ESDHC_SYSCTL) | ESDHC_SYSCTL_INITA);
    sdhc_wait_until_clear(sdhc, ESDHC_SYSCTL, ESDHC_SYSCTL_INITA);

    /* Reset the card to the idle state. */
    sdhc_go_idle(sdhc);

    /* Negotiate the interface conditions (voltage range) and test for SD
       version 2. */
    err = sdhc_send_if_cond(sdhc);
    if (err) return err;

    /* Negotiate the operating conditions. */
    err = sdhc_send_op_cond(sdhc);
    if (err) return err;

    /* Request the card identification number (CID) and Relative Card Address
       (RCA) for each card. */
    err = sdhc_identify_cards(sdhc);
    if (err) return err;

    /* We verify that we can obtain the same CID as the one stored in the
       sdhc structure for the RCA also stored there. */
    sdhc_send_command(sdhc, ESDHC_CMD_SEND_CID, sdhc->rca << 16, 0);
    for (int i = 0; i < 4; i++) {
        if (sdhc_read_reg(sdhc, ESDHC_CMDRSP0 + (i * 4)) != sdhc->cid[i])
            return 0;
    }

    /* Get the Card-Specific Data (CSD). */
    err = sdhc_send_csd(sdhc);
    if (err) return err;

    sdhc->sector_size = 1 << read_csd(sdhc->csd, 80, 83);
    print("sector size = %ud\n", sdhc->sector_size);
    print("CSD structure = %ud\n", read_csd(sdhc->csd, 126, 127));
    print("speed = %ud\n", read_csd(sdhc->csd, 96, 103));

    /* Change the SD clock to 50 MHz for high capacity cards (we use the SD
       version as a proxy for this) and 25 MHz for all others.
    if (sdhc->sd_version == 2 && sdhc->hss)
        sdhc_set_clock(sdhc, 50000000);
    else
        sdhc_set_clock(sdhc, 25000000); */

    return 0;
}

unsigned int sdhc_read(sdhc_interface *sdhc, unsigned long card_addr,
                       void *mem_addr, unsigned long sectors)
{
    unsigned int err;
    print("sdhc_read %lud %lud %lud\n", card_addr, mem_addr, sectors);

    /* Select the card. */
    err = sdhc_select_card(sdhc);
    if (err) return err;

    /* Read data. */
    err = sdhc_read_blocks(sdhc, card_addr, mem_addr, sectors);
    if (err) return err;

    /* Wait for a complete transfer or a DMA error. */
    sdhc_wait_until_set(sdhc, ESDHC_IRQSTAT, ESDHC_IRQSTAT_FINISHED);

    if (sdhc_read_reg(sdhc, ESDHC_IRQSTAT) & ESDHC_IRQSTAT_DMAE)
        return 1;

    return 0;
}
