#include "u.h"
#include "../port/lib.h"
#include "dat.h"
#include "mem.h"
#include "fns.h"
#include "version.h"
#include "io.h"

#include "../port/uart.h"
PhysUart* physuart[1];

#include "armv7.h"
#include "board.h"

Conf conf;
Mach *m = (Mach*)MACHADDR;
Proc *up = 0;

extern int main_pool_pcnt;
extern int heap_pool_pcnt;
extern int image_pool_pcnt;

void confinit(void)
{
    ulong base = PGROUND((ulong)end);

    /* U-Boot appears to allocate a framebuffer in the DRAM above 0xae000000,
       so set the top of memory just below this. */
    conf.topofmem = MEMORY_TOP;
    conf.base0 = base;

    conf.npage1 = 0;
    conf.npage0 = (conf.topofmem - base)/BY2PG;
    conf.npage = conf.npage0 + conf.npage1;
    conf.ialloc = (((conf.npage*(main_pool_pcnt))/100)/2)*BY2PG;

    conf.nproc = 100 + ((conf.npage*BY2PG)/MB)*5;
    conf.nmach = 1;

    active.machs = 1;
    active.exiting = 0;
}

static void poolsizeinit(void)
{
    ulong nb;
    nb = conf.npage*BY2PG;
    poolsize(mainmem, (nb*main_pool_pcnt)/100, 0);
    poolsize(heapmem, (nb*heap_pool_pcnt)/100, 0);
    poolsize(imagmem, (nb*image_pool_pcnt)/100, 1);
}

void main(int argc, char *argv[])
{
    /* Mach is defined in dat.h, edata and end are in port/lib.h */
    memset(m, 0, sizeof(Mach));
    memset(edata, 0, end-edata);

    quotefmtinstall();
    confinit();
    xinit();                    /* in port/xalloc.c */
    poolinit();                 /* in port/alloc.c */
    poolsizeinit();
    hwinit();                   /* in archmx51.c */
    trapinit();                 /* in trap.c */

    if (argc == 2) {
        ulong addr = strtoul(argv[1], 0, 16);
        serwrite = 0;
        screeninit(addr);       /* in screen.c */
    }

    timersinit();               /* in port/portclock.c */
    clockinit();                /* in clock.c */
    printinit();                /* in port/devcons.c */
    power_init();                /* in power.c */
/*
    print("ARM id %8.8lux\n", getcpuid());
    print("Cache info %8.8lux\n", getcacheinfo());
    print("Board revision %d\n", board_revision());
    print("CPU mode "); dump_flags();
    print("System control %8.8lux\n", getsc());
    print("Instruction set %8.8lux\n", getisac());
*/
    print("\nInferno OS %s Vita Nuova\n", VERSION);

    kbdinit();

    procinit();                 /* in port/proc.c */
    links();                    /* in the generated efikamx.c file */
    chandevreset();

    eve = strdup("inferno");

    userinit();
    schedinit();                /* in port/proc.c and should never return */

    print("to infinite loop\n\n");
    for (;;);
}

void
init0(void)
{
    Osenv *o;
    char buf[2*KNAMELEN];

    up->nerrlab = 0;

    spllo();

    if(waserror())
        panic("init0 %r");

    /* These are o.k. because rootinit is null.
     * Then early kproc's will have a root and dot. */

    o = up->env;
    o->pgrp->slash = namec("#/", Atodir, 0, 0);
    cnameclose(o->pgrp->slash->name);
    o->pgrp->slash->name = newcname("/");
    o->pgrp->dot = cclone(o->pgrp->slash);

    chandevinit();

    if(!waserror()){
        ksetenv("cputype", "arm", 0);
        snprint(buf, sizeof(buf), "arm %s", conffile);
        ksetenv("terminal", buf, 0);
        poperror();
    }

    poperror();

    disinit("/osinit.dis");
}

void
userinit(void)
{
    Proc *p;
    Osenv *o;

    p = newproc();
    o = p->env;

    o->fgrp = newfgrp(nil);
    o->pgrp = newpgrp();
    o->egrp = newegrp();
    kstrdup(&o->user, eve);

    strcpy(p->text, "interp");

    p->fpstate = FPINIT;

    /*    Kernel Stack
        N.B. The -12 for the stack pointer is important.
        4 bytes for gotolabel's return PC */
    p->sched.pc = (ulong)init0;
    p->sched.sp = (ulong)p->kstack+KSTACK-8;

    ready(p);
}

void    segflush(void *p, ulong n)
{
    //print("segflush: %p %8.8lux\n", p, n);
    cachedwbinvse(p,n);
    cacheiinv();
}

void    idlehands(void) { return; }

void    exit(int) { return; }
void    halt(void) { return; }

void    fpinit(void)
{
    /* Enable privileged mode access to coprocessors. */
    setac(getac() | CP11_ENABLE | CP10_ENABLE);
    setnsac(getnsac() | (1 << 11) | (1 << 10));
/*
    print("Coprocessors enabled: ");
    uint cpstate = getac();
    if (cpstate & CP11_ENABLE)
        print("NEON ");
    if (cpstate & CP10_ENABLE)
        print("VFP ");
    print("\n");
    print("NEON status: %8.8ux\n", *(uint *)0x73fd8010);
    print("FPID: %8.8lux\n", getfpsid());
    print("FPEXC: %8.8lux\n", getfpexc());
*/
    setfpexc(Fpenabled);
/*
    print("Access Control %8.8lux\n", getac());
    print("NS Access Control %8.8lux\n", getnsac());
*/
    /* We should perform a check to make sure that FP is enabled and panic
       otherwise. */
}

/* See Plan 9's 9/teg2/vfp3.c and coproc.c for the inspiration behind these: */

typedef void (*saverestfn)(uvlong *);

saverestfn savefns[32] = {
    savefp0, savefp1, savefp2, savefp3, savefp4, savefp5, savefp6, savefp7,
    savefp8, savefp9, savefp10, savefp11, savefp12, savefp13, savefp14, savefp15,
    savefp16, savefp17, savefp18, savefp19, savefp20, savefp21, savefp22, savefp23,
    savefp24, savefp25, savefp26, savefp27, savefp28, savefp29, savefp30, savefp31,
};

saverestfn restfns[32] = {
    restfp0, restfp1, restfp2, restfp3, restfp4, restfp5, restfp6, restfp7,
    restfp8, restfp9, restfp10, restfp11, restfp12, restfp13, restfp14, restfp15,
    restfp16, restfp17, restfp18, restfp19, restfp20, restfp21, restfp22, restfp23,
    restfp24, restfp25, restfp26, restfp27, restfp28, restfp29, restfp30, restfp31,
};

void
FPsave(FPenv *fps)
{
    fps->control = fps->status = getfpscr();

    for (int n = 0; n < 32; n++) {
        int s = splhi();
        savefns[n]((uvlong *)fps->regs[n]);
        splx(s);
        coherence();
    }
}

void
FPrestore(FPenv *fps)
{
    setfpscr(fps->control);

    for (int n = 0; n < 32; n++) {
        int s = splhi();
        restfns[n]((uvlong *)fps->regs[n]);
        coherence();
        splx(s);
    }
}
