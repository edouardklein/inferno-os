#include "u.h"
#include "../port/lib.h"
#include "mem.h"
#include "dat.h"
#include "fns.h"
#include "io.h"
#include "ureg.h"
#include "armv7.h"
#include "archmx51.h"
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

int isvalid_wa(void *v) { return (ulong)v < conf.topofmem && !((ulong)v & 3); }
int isvalid_va(void *v) { return (ulong)v < conf.topofmem; }

enum { Nvec = 8, Fiqenable = 1<<7 }; /* # of vectors */
typedef struct Vpage0 {
	void    (*vectors[Nvec])(void);
	u32int  vtable[Nvec];
} Vpage0;

typedef struct Vctl Vctl;

struct Vctl {
	Vctl	*next;
	u32int	*reg;
	u32int	mask;
	void	(*f)(Ureg*, void*);
	void	*a;
};
static Vctl *vctl, *vfiq;

void
trapinit(void)
{
    /* Interrupts were switched off and vectors placed high in load.s. */

    Vpage0 *vpage0;

    /* set up the exception vectors */
    vpage0 = (Vpage0*)HVECTORS;
    memmove(vpage0->vectors, vectors, sizeof(vpage0->vectors));
    memmove(vpage0->vtable,  vtable,  sizeof(vpage0->vtable));

    setr13(PsrMfiq, (u32int*)(FIQSTKTOP));
    setr13(PsrMirq, m->irqstack+nelem(m->irqstack));
    setr13(PsrMabt, m->abtstack+nelem(m->abtstack));
    setr13(PsrMund, m->undstack+nelem(m->undstack));
    setr13(PsrMsys, m->undstack+nelem(m->sysstack));
    coherence();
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

void
irqenable(u32int *reg, u32int mask, void (*f)(Ureg*, void*), void* a)
{
    Vctl *v;

    v = (Vctl*)malloc(sizeof(Vctl));
    if(v == nil)
        panic("irqenable: no mem");

    v->reg = reg;
    v->mask = mask;
    v->f = f;
    v->a = a;

    v->next = vctl;
    vctl = v;

//    print("Enabled IRQ reg=%ux mask=%ux\n", reg, mask);
}

/* called by trap to handle irq interrupts. */
static void
irq(Ureg* ureg)
{
    Vctl *v;
    for(v = vctl; v; v = v->next) {
//      print("reg(%ux)=%ux mask=%ux\n", v->reg, *v->reg, v->mask);
        if(*v->reg & v->mask) {
            coherence();
            v->f(ureg, v->a);
            coherence();
        }
    }

    /* Clear the interrupt sources. */
    for (int i = 0; i < 4; ++i)
        TZIC_SRCCLEAR(i, 0xffffffff);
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
		dumpregs(ureg);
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
                print("Undefined %d\n", waserror());
		if(waserror()) {
			if(waslo(ureg->psr) && up->type == Interp)
				disfault(ureg, up->env->errstr);
			setpanic();
			dumpregs(ureg);
			panic("%s", up->env->errstr);
		}
		if(!fpiarm(ureg)) {
                        print("FP failed\n");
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
