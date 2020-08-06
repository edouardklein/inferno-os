#include "mem.h"
#include "a7000.h"

TEXT _start(SB), 1, $-4

    /* Set R13 (SP) */
    MOVW    $(MACHADDR+BY2PG-12),SP /*! stack; 4 bytes for link */

    MOVW    $setR12(SB), R12	/* static base (SB) */

    MOVM.DB.W [R12,R14],(R13)
    BL      ,pre_main(SB)
    MOVM.IA.W (R13),[R12,R14]

    /* OS_EnterOS */
    SWI     ,0x16

    MOVW    CPSR, R6
    BIC     $PsrFlags, R6
    ORR     $(PsrDirq|PsrDfiq|PsrMsvc), R6
    MOVW    R6, CPSR

/* No-op: let the mode change take effect */
    MOVW    R2, R2
    MOVW    R2, R2

    /* The internal co-pro control register is write-only. Set the bits we need
       to enter 32-bit program and data modes, MMU on, but cache and write
       buffer disabled.
    MOVW    $(0x640|CpCdspace|CpCpspace|CpCmmu), R1
    MCR     15, 0, R1, C1, C0, 0 */

    /* Set R13 (SP) again */
    MOVW    $(MACHADDR+BY2PG-12),SP /*! stack; 4 bytes for link */
    MOVW    R0,4(R13)           /* store argc */
    MOVW    R1,8(R13)           /* store argv */

    /* disable the mmu and L1 caches, invalidate caches and tlb */
/*
    MRC     CpSC, 0, R1, C(CpCONTROL), C(0), CpMainctl
    BIC     $(CpCdcache|CpCicache|CpCpredict|CpCmmu), R1
    MCR     CpSC, 0, R1, C(CpCONTROL), C(0), CpMainctl
    ISB
*/
    B      ,main(SB)
dead:
    B       dead
    B       ,0(PC)
    BL      _div(SB)    /* hack to load _div, etc. */


/* Debugging and initialisation functions using RISC OS SWI calls */

/* Display the character passed in the low byte of R0. */

TEXT _putc(SB), $0
    AND     $0xff,R0
    SWI     ,0
    RET

/* With codes passed in an array at the address passed in R0, return the
   corresponding values in the array passed in R1. */

TEXT getvduvars(SB), $-4
    MOVM.DB.W [R0,R1],(R13)
    MOVW    16(R13),R1
    SWI     ,0x31

    MOVM.IA.W (R13),[R0,R1]
    MOVW    R14,PC

/* Reads the variable passed as an argument and returns the corresponding value. */

TEXT readmodevar(SB), $-4
    MOVM.DB.W [R1-R2],(R13)
    MOVW    R0,R1
    MOVW    $-1,R0
    SWI     ,0x35

    MOVW    R2,R0
    MOVM.IA.W (R13),[R1-R2]
    MOVW    R14,PC

/* Reads the base address of the VIDC20 controller.
   See PRM 5a-70 (OS_Memory 9) for details. */

TEXT readvidc20baseaddr(SB), $-4
    MOVM.DB.W [R1-R2],(R13)
    MOVW    $9,R0
    MOVW    $0x300,R1           /* VIDC20 base address */
    SWI     ,0x68

    MOVW    R1,R0
    MOVM.IA.W (R13),[R1-R2]
    MOVW    R14,PC
