#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "ureg.h"
#include "a7000.h"
#include "../port/error.h"

static char *trapnames[PsrMask+1] = {
	[ PsrMusr ] "user mode",
	[ PsrMfiq ] "fiq interrupt",
	[ PsrMirq ] "irq interrupt",
	[ PsrMsvc ] "svc/swi exception",
	[ PsrMabt ] "prefetch abort/data abort",
	[ PsrMabt+1 ] "data abort",
	[ PsrMund ] "undefined instruction",
	[ PsrMsys ] "sys trap",
};

char *
trapname(int psr)
{
	char *s;

	s = trapnames[psr & PsrMask];
	if(s == nil)
		s = "Undefined trap";
	return s;
}

enum { Nvec = 8, Fiqenable = 1<<7 }; /* # of vectors */
typedef struct Vpage0 {
	void    (*vectors[Nvec])(void);
	u32int  vtable[Nvec];
} Vpage0;

void
trapinit(void)
{
    Vpage0 *vpage0;

    splhi();

    /* Set up the exception vectors */
    /* Vectors are at 0 on this hardware - see a7000.h for definition. */
    vpage0 = (Vpage0*)LVECTORS;
    memmove(vpage0->vectors, vectors, sizeof(vpage0->vectors));
    memmove(vpage0->vtable,  vtable,  sizeof(vpage0->vtable));

    setr13(PsrMfiq, (u32int*)(FIQSTKTOP));
    setr13(PsrMirq, m->irqstack+nelem(m->irqstack));
    setr13(PsrMabt, m->abtstack+nelem(m->abtstack));
    setr13(PsrMund, m->undstack+nelem(m->undstack));
    setr13(PsrMsys, m->undstack+nelem(m->sysstack));
    coherence();

    /* Disable interrupts */
    irqregs *irqA = (irqregs*)IRQA_ADDR;
    irqA->mask = 0;
    irqregs *irqB = (irqregs*)IRQB_ADDR;
    irqB->mask = 0;
    irqregs *irqC = (irqregs*)IRQC_ADDR;
    irqC->mask = 0;
    irqregs *irqD = (irqregs*)IRQD_ADDR;
    irqD->mask = 0;

    /* Disable analogue to digital interrupts. */
    ctlregs *atod = (ctlregs*)ATOD_ADDR;
    atod->control = 0;

    /* Enable video DMA. */
    *(u32int *)VIDCR |= VIDCR_ENABLE;

    /* Disable sound DMA interrupts. */
    irqregs *dma = (irqregs*)SOUND_DMA_ADDR;
    dma->mask = 0;
}

/*
 * called direct from intr.s to handle fiq interrupt.
 */
void
fiq(Ureg *)
{
/*	Vctl *v;

	v = vfiq;
	if(v == nil)
		panic("unexpected item in bagging area");
	m->intr++;
	m->inidle = 0;
	ureg->pc -= 4;
	coherence();
	v->f(ureg, v->a);
	coherence();*/
}

extern const char hwcursor[128];

/* called by trap to handle irq interrupts. */
static void
irq(Ureg* ureg)
{
    /* Check for the 2 MHz timer interrupt. */
    irqregs *irqA = (irqregs*)IRQA_ADDR;

    if (irqA->request & IRQA_TIMER0) {
        /* Handle the clock tick and clear the timer 0 interrupt. */
        clockintr(ureg, 0);
        irqA->request |= IRQA_TIMER0;
    }

    if (irqA->request & IRQA_FLYBACK) {
        /* Handle the clock tick and clear the timer 0 interrupt. */
        *((u32int *)CURSINIT) = (u32int)hwcursor;
        irqA->request |= IRQA_FLYBACK;
    }

    /* Check for the keyboard interrupt. */
    irqregs *irqB = (irqregs*)IRQB_ADDR;

    if (irqB->request & IRQB_KEYBD_RX) {
        /* Handle the interrupt, which cannot be cleared. */
        kbdintr();
    }

    /* Check for the mouse interrupt. */
    irqregs *irqD = (irqregs*)IRQD_ADDR;

    if (irqD->request & IRQD_MOUSE_RX) {
        /* Handle the interrupt, which cannot be cleared. */
        mouseintr();
    }
}

void
setpanic(void)
{
	spllo();
	consoleprint = 1;
}

static void
sys_trap_error(int type)
{
	char errbuf[ERRMAX];
	sprint(errbuf, "sys: trap: %s\n", trapname(type));
	error(errbuf);
}

static void
faultarm(Ureg *ureg)
{
	char buf[ERRMAX];

	sprint(buf, "sys: trap: fault pc=%8.8lux", (ulong)ureg->pc);
	if(0){
		iprint("%s\n", buf);

		print("%s\n", buf);
		print("Around PC?: %8.8uX\n", ureg->pc);
		dumparound(ureg->pc);

		dumpregs(ureg);
		for(;;);
	}
	disfault(ureg, buf);
}

Instr BREAK = 0xE6BAD010;
int (*catchdbg)(Ureg *, uint);
#define waslo(sr) (!((sr) & (PsrDirq|PsrDfiq)))

void
trap(Ureg *ureg)
{
	int rem, itype, t;

	if(up != nil)
	    rem = ((char*)ureg)-up->kstack;
	else
            rem = ((char*)ureg)-(char*)m->stack;

	if(ureg->type != PsrMfiq && rem < 256) {
		dumpregs(ureg);
		panic("trap %d stack bytes remaining (%s), "
			  "up=#%8.8lux ureg=#%8.8lux pc=#%8.8ux"
			  ,rem, up?up->text:"", up, ureg, ureg->pc);
		for(;;);
	}

	itype = ureg->type;
	/*	All interrupts/exceptions should be resumed at ureg->pc-4,
		except for Data Abort which resumes at ureg->pc-8. */
	if(itype == PsrMabt+1)
		ureg->pc -= 8;
	else
            ureg->pc -= 4;

	if(up){
		up->pc = ureg->pc;
		up->dbgreg = ureg;
	}

	switch(itype) {
	case PsrMirq:
		t = m->ticks;		/* CPU time per proc */
		up = nil;		/* no process at interrupt level */
		irq(ureg);
                m->inidle = 0;
		up = m->proc;
                /* The number of clock ticks is partly used to determine
                   preemption. */
		preemption(m->ticks - t);
                m->intr++;
		break;

	case PsrMund:
		if(*(ulong*)ureg->pc == BREAK && breakhandler) {
			int s;
			Proc *p;

			p = up;
			s = breakhandler(ureg, p);
			if(s == BrkSched) {
				p->preempted = 0;
				sched();
			} else if(s == BrkNoSched) {
				/* stop it being preempted until next instruction */
				p->preempted = 1;
				if(up)
					up->dbgreg = 0;
				return;
			}
			break;
		}
		if(up == nil) goto faultpanic;
		spllo();
		if(waserror()) {
			if(waslo(ureg->psr) && up->type == Interp)
				disfault(ureg, up->env->errstr);
			setpanic();
			dumpregs(ureg);
			panic("%s", up->env->errstr);
		}
		if(!fpiarm(ureg)) {
			dumpregs(ureg);
			sys_trap_error(ureg->type);
		}
		poperror();
		break;

	case PsrMsvc: /* Jump through 0 or SWI */
		if(waslo(ureg->psr) && up && up->type == Interp) {
			spllo();
			dumpregs(ureg);
			sys_trap_error(ureg->type);
		}
		setpanic();
		dumpregs(ureg);
		panic("SVC/SWI exception");
		break;

	case PsrMabt: /* Prefetch abort */
		if(catchdbg && catchdbg(ureg, 0))
			break;
		/* FALL THROUGH */
	case PsrMabt+1: /* Data abort */
		if(waslo(ureg->psr) && up && up->type == Interp) {
			spllo();
			faultarm(ureg);
		}
		print("Data Abort\n");
		/* FALL THROUGH */

	default:
faultpanic:
		setpanic();
		dumpregs(ureg);
		panic("exception %uX %s\n", ureg->type, trapname(ureg->type));
		break;
	}

	m->inidle = 0;

	splhi();
	if(up)
		up->dbgreg = 0;		/* becomes invalid after return from trap */
}

static void
linkproc(void)
{
	spllo();
	if (waserror())
		print("error() underflow: %r\n");
	else
		(*up->kpfun)(up->arg);
	pexit("end proc", 1);
}

void
kprocchild(Proc *p, void (*func)(void*), void *arg)
{
	p->sched.pc = (ulong)linkproc;
	p->sched.sp = (ulong)p->kstack+KSTACK-8;

	p->kpfun = func;
	p->arg = arg;
}

void
validaddr(void*, ulong, int) {}

void    reboot(void) { return; }
