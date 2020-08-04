
#include "mem.h"
#include "a7000.h"

/*
    From http://lynxline.com/lab-9-coding-assembler-part/:

    "It works in simple way, setlabel() has pointer to Label as argument (R0
    registry), so initialization 0(R0) puts value of R13/SP into Label.sp, and
    4(R0) puts value of R14/PC into Label.pc; gotolabel() does opposite, taking
    pointer to Label and initialize SP and PC and as result pass control of
    execution."
*/
TEXT setlabel(SB), $-4
	MOVW    R13, 0(R0)
	MOVW    R14, 4(R0)
	MOVW    $0, R0
	RET

TEXT gotolabel(SB), $-4
	MOVW    0(R0), R13
	MOVW    4(R0), R14
	MOVW    $1, R0
	RET

/*
    From http://lynxline.com/lab-9-coding-assembler-part/:

    "getcallerpc() also is very simple, when the function is called, the PC is
    put in stack for return address, so we can extract it as 0(SP):"
*/
TEXT getcallerpc(SB), $-4
	MOVW    0(SP), R0
	RET

TEXT getsp(SB), $-4
	MOVW    SP, R0
	RET

TEXT getpc(SB), $-4
	MOVW    R14, R0
	RET

TEXT getsc(SB), $-4
	MRC     CpSC, 0, R0, C(CpCONTROL), C(0), CpMainctl
	RET

TEXT getcpsr(SB), $-4
	MOVW	CPSR, R0
	RET

TEXT getspsr(SB), $-4
	MOVW	SPSR, R0
	RET

TEXT coherence(SB), $-4
	BARRIERS
	RET

/*
    Routines common to all ports that need a low-level implementation.
    See splhi man page for information about these functions:
*/
TEXT splhi(SB), $-4
	MOVW	CPSR, R0                /* Record old state */
	ORR	$(PsrDirq), R0, R1      /* Disable interupts and */
	MOVW	R1, CPSR                /* set new state */
	RET                             /* Return old state */

TEXT spllo(SB), $-4
	MOVW	CPSR, R0                    /* Record old state */
	BIC	$(PsrDirq|PsrDfiq), R0, R1  /* Enable interrupts and */
	MOVW	R1, CPSR                    /* set new state */
	RET                                 /* Return old state */

TEXT splx(SB), $-4
	MOVW	$(MACHADDR), R6             /* Load address of Mach structure */
	MOVW	R14, (R6)   /* m->splpc */  /* Store the PC of the caller */

TEXT splxpc(SB), $-4
	MOVW	R0, R1                      /* Copy the state supplied */
	MOVW	CPSR, R0                    /* Record the old state */
	MOVW	R1, CPSR                    /* Set the new state (supplied) */
	RET                                 /* Return the old state */

TEXT islo(SB), $-4
	MOVW	CPSR, R0                /* Get the processor state */
	AND	$(PsrDirq), R0          /* Mask the interrupt disable bit */
	EOR	$(PsrDirq), R0          /* Invert it so that zero means disabled */
	RET                             /* Return the state */



TEXT splfhi(SB), 1, $-4
	MOVW	CPSR, R0			/* turn off irqs and fiqs */
	ORR	$(PsrDirq|PsrDfiq), R0, R1
	MOVW	R1, CPSR
	RET

TEXT splflo(SB), $-4
	MOVW	CPSR, R0
	BIC	$(PsrDfiq), R0, R1
	MOVW	R1, CPSR
	RET

TEXT _tas(SB), $-4
	MOVW    R0, R1
	MOVW    $0xDEADDEAD, R2
	SWPW    R2, (R1), R0
	RET

/* Architecture-specific routines */

TEXT getcpuid(SB), $-4
	MRC		CpSC, 0, R0, C(CpID), C(0)
	RET

TEXT _idlehands(SB), $-4
       BARRIERS
       MOVW    CPSR, R3
       BIC     $(PsrDirq|PsrDfiq), R3, R1              /* spllo */
       MOVW    R1, CPSR

       MOVW    $0, R0                          /* wait for interrupt */
       MCR     CpSC, 0, R0, C(CpCACHE), C(CpCACHEintr), CpCACHEwait
       ISB

       MOVW    R3, CPSR                        /* splx */
       RET
