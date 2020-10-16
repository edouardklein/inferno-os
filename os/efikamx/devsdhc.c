/*
 *  SDHC device file
 */
#include    "u.h"
#include    "../port/lib.h"
#include    "mem.h"
#include    "dat.h"
#include    "fns.h"
#include    "../port/error.h"

#include "sdhc.h"

extern void* memcpy(void*, void*, ulong);

enum{
    Qdir,
    Qctl,
    Qdata,
    Qinfo,
};

static
Dirtab sdhctab[]={
    ".",    {Qdir, 0,   QTDIR}, 0, 0555, /* entry for "." must be first if devgen used */
    "ctl",  {Qctl, 0},  0, 0666,
    "data", {Qdata, 0}, 0, 0666,
    "info", {Qinfo, 0}, 0, 0444,
};

/* Use a static instance for now. */
static sdhc_interface sdhc0;

static char *sdhc_scratch;

static long sdhcread_sectors(sdhc_interface *sdhc, void* a, long n, vlong offset)
{
    print("a=%ud n=%ld offset=%lld\n", a, n, offset);

    vlong within = offset % sdhc->sector_size;
    long bytes_read = 0;

    if (within != 0) {
        /* Read the sector containing the start of the data. */
        if (sdhc_read(sdhc, (unsigned long)(offset / sdhc->sector_size), sdhc_scratch, 1) != 0)
            return -1;

        /* Copy at most n bytes. */
        bytes_read = sdhc->sector_size - offset;
        if (n < bytes_read)
            bytes_read = n;

        /* Copy the initial data into the buffer. */
        memcpy(a, sdhc_scratch + within, bytes_read);
        n -= bytes_read;
        a = (void *)((uint)a + bytes_read);
        offset += bytes_read;
    }

    if (n == 0)
        return bytes_read;

    /* The offset should be at the start of a sector. */
    vlong first_sector = offset / sdhc->sector_size;
    /* The last sector contains the last byte to read. */
    vlong last_sector = (offset + n - 1) / sdhc->sector_size;
    /* Calculate the sectors to read, ignoring the last one. */
    uvlong sectors = last_sector - first_sector;

    /* If the last byte is at the end of a sector then include the last sector. */
    if ((n % sdhc->sector_size) == 0)
        sectors++;

    /* Copy a whole number of sectors. */
    if (sectors > 0) {
        if (sdhc_read(sdhc, first_sector, a, sectors) != 0)
            return -1;
        a = (void *)((uint)a + (sectors * sdhc->sector_size));
        n -= sectors * sdhc->sector_size;
        bytes_read += sectors * sdhc->sector_size;
    }

    if (n > 0) {
        /* Read a whole sector. */
        if (sdhc_read(sdhc, last_sector, sdhc_scratch, 1) != 0)
            return -1;

        /* Copy n bytes into the buffer. */
        memcpy(a, sdhc_scratch, n);
        bytes_read += n;
    }

    return bytes_read;
}

/* Device API functions */

static void
sdhcinit(void)
{
    sdhc0.base = ESDHC2_BASE;
    sdhc0.voltages = 0;
    sdhc0.sd_version = 0;
    sdhc0.bus_width = 0;

    if (sdhc_init(&sdhc0) == 0) {
        sdhc_scratch = malloc(sdhc0.sector_size);
        if (sdhc_scratch == nil)
            error(Enomem);
    } else
        error("cannot init SD card");
}

static Chan*
sdhcattach(char* spec)
{
    return devattach('S', spec);
}

static Walkqid*
sdhcwalk(Chan *c, Chan *nc, char **name, int nname)
{
    return devwalk(c, nc, name, nname, sdhctab, nelem(sdhctab), devgen);
}

static int
sdhcstat(Chan* c, uchar *db, int n)
{
    return devstat(c, db, n, sdhctab, nelem(sdhctab), devgen);
}

static Chan*
sdhcopen(Chan* c, int omode)
{
    return devopen(c, omode, sdhctab, nelem(sdhctab), devgen);
}

static void
sdhcclose(Chan* c)
{
    USED(c);
}

static long
sdhcread(Chan* c, void* a, long n, vlong offset)
{
    char lbuf[94];
    long bytes_read;

    switch((ulong)c->qid.path){
    case Qdir:
        return devdirread(c, a, n, sdhctab, nelem(sdhctab), devgen);
    case Qinfo:
        snprint(lbuf, 12, "version %ux\n", (unsigned int)sdhc_host_version(&sdhc0) + 0x10);
        snprint(lbuf + 11, 38, "cid %8.8ux%8.8ux%8.8ux%8.8ux\n",
            sdhc0.cid[3], sdhc0.cid[2], sdhc0.cid[1], sdhc0.cid[0]);
        snprint(lbuf + 48, 38, "csd %8.8ux%8.8ux%8.8ux%8.8ux\n",
            sdhc0.csd[3], sdhc0.csd[2], sdhc0.csd[1], sdhc0.csd[0]);
        snprint(lbuf + 85, 9, "rca %4.4ux", sdhc0.rca);

        return readstr(offset, a, n, lbuf);
    case Qctl:
        error(Eperm);
    case Qdata:
        bytes_read = sdhcread_sectors(&sdhc0, a, n, offset);
        if (bytes_read == -1)
            error(Eio);
        return bytes_read;
    default:
        n=0;
        break;
    }
    return n;
}

static long
sdhcwrite(Chan* c, void* a, long n, vlong offset)
{
    USED(c, a, n, offset);
    error(Eperm);
    return 0;
}

Dev sdhcdevtab = {     /* defaults in dev.c */
    'S',
    "sdhc",

    devreset,
    sdhcinit,
    devshutdown,
    sdhcattach,
    sdhcwalk,
    sdhcstat,
    sdhcopen,
    devcreate,
    sdhcclose,
    sdhcread,
    devbread,
    sdhcwrite,
    devbwrite,
    devremove,
    devwstat,
};
