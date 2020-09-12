
#include "mem.h"
#include "armv7.h"

TEXT setr13(SB), $-4
    MOVW    4(FP), R1
    MOVW    CPSR, R2
    BIC     $PsrMask, R2, R3
    ORR     R0, R3
    MOVW    R3, CPSR        /* switch to new mode */
    MOVW    SP, R0          /* return old sp */
    MOVW    R1, SP          /* install new one */
    MOVW    R2, CPSR        /* switch back to old mode */
    RET

TEXT vectors(SB), $-4
    MOVW    0x18(PC), PC    /* reset */
    MOVW    0x18(PC), PC    /* undefined */
    MOVW    0x18(PC), PC    /* SWI */
    MOVW    0x18(PC), PC    /* prefetch abort */
    MOVW    0x18(PC), PC    /* data abort */
    MOVW    0x18(PC), PC    /* reserved */
    MOVW    0x18(PC), PC    /* IRQ */
    MOVW    0x18(PC), PC    /* FIQ */

TEXT vtable(SB), $-4
    WORD    $_vsvc(SB)      /* reset, in svc mode already */
    WORD    $_vund(SB)      /* undefined, switch to svc mode */
    WORD    $_vsvc(SB)      /* swi, in svc mode already */
    WORD    $_vpab(SB)      /* prefetch abort, switch to svc mode */
    WORD    $_vdab(SB)      /* data abort, switch to svc mode */
    WORD    $_vsvc(SB)      /* reserved */
    WORD    $_virq(SB)      /* IRQ, switch to svc mode */
    WORD    $_vfiq(SB)      /* FIQ, switch to svc mode */

TEXT _vsvc(SB), $-4
    MOVW.W      R14, -4(SP)
    MOVW        CPSR, R14
    MOVW.W      R14, -4(SP)
    BIC         $PsrMask, R14
    ORR         $(PsrDirq|PsrDfiq|PsrMsvc), R14
    MOVW        R14, CPSR
    MOVW        $PsrMsvc, R14
    MOVW.W      R14, -4(SP)
    B           _vsaveu

TEXT _vund(SB), $-4
    MOVM.IA     [R0-R3], (SP)
    MOVW        $PsrMund, R0
    B           _vswitch

TEXT _vpab(SB), $-4
    MOVM.IA     [R0-R3], (R13)
    MOVW        $PsrMabt, R0
    B           _vswitch

TEXT _vdab(SB), $-4
    MOVM.IA     [R0-R3], (R13)
    MOVW        $(PsrMabt+1), R0
    B           _vswitch

TEXT _vfiq(SB), $-4                 /* FIQ */
    MOVM.IA     [R0-R3], (R13)
    MOVW        $PsrMfiq, R0
    B           _vswitch

TEXT _virq(SB), $-4                 /* IRQ */
    MOVM.IA     [R0-R3], (R13)      /* Save R0-R3 via R13_irq */
                                    /* without updating R13_irq */
    MOVW        $PsrMirq, R0

_vswitch:                           /* Switch to SVC32 */

    MOVW    SPSR, R1                /* Keep the saved CPSR, */
    MOVW    R14, R2                 /* return address and */
    MOVW    R13, R3                 /* the R13_irq stack pointer */

    MOVW    CPSR, R14               /* switch to SVC32 mode with */
    BIC     $PsrMask, R14           /* interrupts disabled */
    ORR     $(PsrDirq|PsrDfiq|PsrMsvc), R14
    MOVW    R14, CPSR

    MOVW    R0, R0
    MOVW    R0, R0

    MOVM.DB.W [R0-R2], (R13)    /* Save exception mode, SPSR_irq and return
                                   address in R13_svc */

    /* R13_svc now points to [type, SPSR_irq, pc (return address)] */

    MOVM.IA (R3), [R0-R3]       /* Restore the original R0-R3 from R13_irq */

_vsaveu:                            /* Save Registers */

    /* Save kernel level registers. */
    MOVM.DB [R0-R14], (R13)         /* Save registers without writeback */
    SUB     $(15*4), R13            /* R13_svc now points to saved R0 */

    /* R13_svc now points to [r0-r14, type, SPSR_irq, PC (return address)]
       which is represented by the Ureg struct in include/ureg.h */

    MOVW    $setR12(SB), R12        /* Load the kernel's SB (static base) */

    MOVW    R13, R0                 /* first arg is pointer to Ureg */
    SUB     $(4*2), R13             /* space for argument+link (for debugger) */
    MOVW    $0xdeaddead, R11        /* marker */

    BL      trap(SB)

    ADD     $(4*17), R13            /* Make R13_svc point to ureg->type */

    /* R13_svc now points to [type, SPSR_irq, PC (return address)] */

    MOVW    4(R13), R0              /* Restore SPSR_irq and */
    MOVW    R0, SPSR                /* apply it to SPSR_svc */

    MOVM.DB (R13), [R0-R14]         /* Restore registers without writeback */

    ADD     $(4*2), R13             /* Pop past ureg->{type+psr} to PC */
    RFE                             /* MOVM.IA.S.W (R13), [R15] */
                                    /* (see 5l/asm.c case 41) */
