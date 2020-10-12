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

static void
sdhcinit(void)
{
    sdhc0.base = ESDHC2_BASE;
    sdhc0.voltages = 0;
    sdhc0.sd_version = 0;

    sdhc_init(&sdhc0);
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
/*	sdhc_read(&sdhc0, offset, 
	return readstr(offset, a, n, lbuf);*/
        error(Eperm);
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
