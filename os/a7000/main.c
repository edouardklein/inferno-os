#include "u.h"
#include "../port/lib.h"
#include "dat.h"
#include "mem.h"
#include "fns.h"
#include "version.h"
#include "a7000.h"

#include "../port/uart.h"
PhysUart* physuart[1];

Conf conf;
Mach *m = (Mach*)MACHADDR;
Proc *up = 0;
static unsigned int screen_addr;
static unsigned int screen_end;
static unsigned int screen_width = 800;
static unsigned int screen_height = 600;
static unsigned int screen_depth = 16;
unsigned int *vidc20_base;

extern int main_pool_pcnt;
extern int heap_pool_pcnt;
extern int image_pool_pcnt;

/*
    Architecture and boot OS specific function to get the framebuffer address
    and size under RISC OS.
*/
void get_screen_info(void)
{
    unsigned int src[4] = {148, 149, 150, -1};
    unsigned int dest[4] = {0, 0, 0, 0};

    getvduvars(src, dest);
    serwrite = 0;

    screen_addr = dest[0];
    screen_end = screen_addr + dest[2];

    screen_width = readmodevar(11) + 1;
    screen_height = readmodevar(12) + 1;
    screen_depth = 1 << readmodevar(9);

    vidc20_base = readvidc20baseaddr();

    /* Set two cursor palette entries (5 and 6, but not 7). */
    *vidc20_base = 0x50ffffff;
    *vidc20_base = 0x60000000;
}

void showcpsr(void)
{
    unsigned int c = getcpsr();
    print("CPSR: %ux : ", c);
    if (c & 0x80) print("I");
    if (c & 0x40) print("F");
    switch (c & 0x0f) {
    case 0x00:
        print(" USR"); break;
    case 0x01:
        print(" FIQ"); break;
    case 0x02:
        print(" IRQ"); break;
    case 0x03:
        print(" SVC"); break;
    default:
        print("?");
    }

    if (c & 0x10)
        print("32\n");
    else
        print("26\n");
}

void confinit(void)
{
    ulong base;
    conf.topofmem = 0x8000 + 23*MB;

    /* Put the base after */
    base = PGROUND((ulong)end);
    conf.base0 = base;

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
}

static void poolsizeinit(void)
{
    ulong nb;
    nb = conf.npage*BY2PG;
    poolsize(mainmem, (nb*main_pool_pcnt)/100, 0);
    poolsize(heapmem, (nb*heap_pool_pcnt)/100, 0);
    poolsize(imagmem, (nb*image_pool_pcnt)/100, 1);
}

/*
    This function is executed in user mode because it relies on RISC OS to
    provide framebuffer information via an SWI call.
*/
void pre_main(void)
{
    get_screen_info();
}

/*
    The main function is entered in 32-bit supervisor mode with both FIQ and
    IRQ interrupts disabled.
*/
void main(int, char *[])
{
    memset(m, 0, sizeof(Mach));
    memset(edata, 0, end-edata);

    quotefmtinstall();
    confinit();
    xinit();
    /* in port/xalloc.c */
    poolinit();
    /* in port/alloc.c */
    poolsizeinit();

    /* Initialise the screen before traps to provide better visual feedback on
       booting progress. See screen.c for the function. */
    screeninit(screen_addr, screen_width, screen_height, screen_depth);
    trapinit();
    /* in trap.c */
    timersinit();
    /* in port/portclock.c */
    clockinit();
    /* in clock.c */
    printinit();
    /* in port/devcons.c */

    print("\nARM id %8.8lux\n", getcpuid());
    print("Inferno OS %s Vita Nuova\n", VERSION);
/*
    showcpsr();
    print("CpCONTROL: %x\n", getsc());
*/

    kbdinit();

    procinit();
    /* in port/proc.c */
    links();
    /* in the generated efikamx.c file */
    chandevreset();

    eve = strdup("inferno");

    userinit();
    schedinit();
    /* in port/proc.c and should never return */

    print("to infinite loop\n");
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

void
idlehands(void) {
	m->inidle = 1;
	_idlehands();
}

void    exit(int) { return; }
void    halt(void) { return; }

void    clockcheck(void) { return; }

void    fpinit(void) {}
void    FPsave(void*) {}
void    FPrestore(void*) {}

void    uartputs(char*, int) {}
