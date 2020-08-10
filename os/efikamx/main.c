#include "u.h"
#include "../port/lib.h"
#include "dat.h"
#include "mem.h"
#include "fns.h"
#include "version.h"
#include "io.h"

#include "../port/uart.h"
PhysUart* physuart[1];

Conf conf;
Mach *m = (Mach*)MACHADDR;
Proc *up = 0;

extern int main_pool_pcnt;
extern int heap_pool_pcnt;
extern int image_pool_pcnt;

void confinit(void)
{
    ulong base;
    conf.topofmem = 0x97000000;

    base = PGROUND((ulong)end);
    conf.base0 = base;

    console_puts("end=");
    console_uint((unsigned int)end, 0);
    console_puts(" base=");
    console_uint(base, 1);
    conf.npage1 = 0;
    conf.npage0 = (conf.topofmem - base)/BY2PG;
    conf.npage = conf.npage0 + conf.npage1;
    conf.ialloc = (((conf.npage*(main_pool_pcnt))/100)/2)*BY2PG;

    conf.nproc = 100 + ((conf.npage*BY2PG)/MB)*5;
    conf.nmach = 1;

    active.machs = 1;
    active.exiting = 0;

    /*print("Conf: top=%lud, npage0=%lud, ialloc=%lud, nproc=%lud\n",
            conf.topofmem, conf.npage0,
            conf.ialloc, conf.nproc);*/
    console_puts("Conf: top="); console_uint(conf.topofmem, 0);
    console_puts(", npage0="); console_uint(conf.npage0, 0);
    console_puts(", ialloc="); console_uint(conf.ialloc, 0);
    console_puts(", nproc="); console_uint(conf.nproc, 1);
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
/*
    console_puts("Entered main() at ");
    console_addr(&main, 0);
    console_puts(" with SP=");
    console_addr((void *)getsp(), 1);

    console_puts("Clearing Mach at: ");
*/
    memset(m, 0, sizeof(Mach));
/*
    console_addr((char *)m,        0); console_puts("-");
    console_addr((char *)(m+1),    1);

    console_puts("Clearing edata: ");
*/
    memset(edata, 0, end-edata);
/*
    console_addr((char *)&edata,    0); console_puts("-");
    console_addr((char *)&end,    1);
*/

    serwrite = &console_serputs;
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
    } else {
        console_puts("Incorrect number of boot arguments supplied.\n"
                     "Not initialising screen or keyboard.\n");
    }

    timersinit();               /* in port/portclock.c */
    clockinit();                /* in clock.c */
    printinit();                /* in port/devcons.c */

    print("\nARM id %8.8lux\n", getcpuid());
    print("Inferno OS %s Vita Nuova\n", VERSION);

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

void    fpinit(void) {}
void    FPsave(void*) {}
void    FPrestore(void*) {}
