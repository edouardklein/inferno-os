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
    powerinit();                /* in power.c */

    print("\nARM id %8.8lux\n", getcpuid());
    print("Board revision %d\n", board_revision());
    /* Enable privileged mode access to coprocessors. */
    setac(getac() | CP11_ENABLE | CP10_ENABLE);
    {
        print("Coprocessors enabled: ");
        uint cpstate = getac();
        if (cpstate & CP11_ENABLE)
            print("NEON ");
        if (cpstate & CP11_ENABLE)
            print("VFP ");
        print("\n");
        print("NEON status: %8.8ux\n", *(uint *)0x73fd8010);
        print("FPID: %8.8ux\n", getfpsid());
        print("FPEXC: %8.8ux\n", getfpexc());
    }
    print("Inferno OS %s Vita Nuova\n", VERSION);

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

void    segflush(void*, ulong) { return; }
void    idlehands(void) { return; }

void    exit(int) { return; }
void    halt(void) { return; }

void    fpinit(void)
{
    setfpexc(Fpenabled);
}

void    FPsave(void*) {}
void    FPrestore(void*) {}
