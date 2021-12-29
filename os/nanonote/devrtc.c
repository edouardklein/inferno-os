/*
 *  RTC device file
 */
#include    "u.h"
#include    "../port/lib.h"
#include    "mem.h"
#include    "dat.h"
#include    "fns.h"
#include    "../port/error.h"

#include "hardware.h"

enum{
    Qdir,
    Qrtc,
};

static
Dirtab rtctab[]={
    ".",    {Qdir, 0, QTDIR}, 0, 0555, /* entry for "." must be first if devgen used */
    "rtc",  {Qrtc, 0},       0, 0666,
};

static void
rtcinit(void)
{
    /* Propagate the RTC clock by clearing the appropriate bit */
    *(ulong*)(CGU_CLKGR | KSEG1) &= ~CGU_RTC;
}

static Chan*
rtcattach(char* spec)
{
    return devattach('r', spec);
}

static Walkqid*
rtcwalk(Chan *c, Chan *nc, char **name, int nname)
{
    return devwalk(c, nc, name, nname, rtctab, nelem(rtctab), devgen);
}

static int
rtcstat(Chan* c, uchar *db, int n)
{
    return devstat(c, db, n, rtctab, nelem(rtctab), devgen);
}

static Chan*
rtcopen(Chan* c, int omode)
{
    return devopen(c, omode, rtctab, nelem(rtctab), devgen);
}

static void
rtcclose(Chan* c)
{
    USED(c);
}

static long
rtcread(Chan* c, void* a, long n, vlong offset)
{
    RTC *rtc = (RTC *)(RTC_BASE | KSEG1);
    int v;
    switch((ulong)c->qid.path){
    case Qdir:
        return devdirread(c, a, n, rtctab, nelem(rtctab), devgen);
    case Qrtc:
	return readnum(offset, a, n, rtc->second, NUMSIZE);
    default:
        n=0;
        break;
    }
    return n;
}

static long
rtcwrite(Chan* c, void* a, long n, vlong offset)
{
    USED(a, offset);
/*    Cmdbuf *cb; */

    switch((ulong)c->qid.path){
    case Qrtc:
    default:
        error(Ebadusefd);
    }
    return n;
}

static void
rtcpower(int /* on */)
{
/*    if (on)
        boottime = RTCREG->rcnr - TK2SEC(MACHP(0)->ticks);
    else
        RTCREG->rcnr = seconds();*/
}

Dev rtcdevtab = {     /* defaults in dev.c */
    'r',
    "rtc",

    devreset,
    rtcinit,
    devshutdown,
    rtcattach,
    rtcwalk,
    rtcstat,
    rtcopen,
    devcreate,
    rtcclose,
    rtcread,
    devbread,
    rtcwrite,
    devbwrite,
    devremove,
    devwstat
};
