#include "mem.h"
#include "armv7.h"

TEXT _start(SB), 1, $0

    /* Set R13 (SP) - this means we can't return to u-boot. */
    MOVW    $(MACHADDR+BY2PG-12),SP /*! stack; 4 bytes for link */

    MOVW    R0,4(R13)           /* store argc */
    MOVW    R1,8(R13)           /* store argv */

/* Should not be needed if not returning to u-boot.
    MOVW    $global_r8(SB),R12
    MOVW    R8,(R12)
*/
    MOVW    $setR12(SB), R12	/* static base (SB) */

/* SVC mode: interrupts disabled */

    MOVW    $(PsrDirq|PsrDfiq|PsrMsvc), R1
    MOVW    R1, CPSR

    /* disable the mmu and L1 caches, invalidate caches and tlb */
    MRC     CpSC, 0, R1, C(CpCONTROL), C(0), CpMainctl
    BIC     $(CpCdcache|CpCicache|CpCpredict|CpCmmu), R1
    MCR     CpSC, 0, R1, C(CpCONTROL), C(0), CpMainctl
    ISB

    /* Set the base of vectors - this isn't the same as high vectors */
    MOVW    $HVECTORS, R1
    MCR     CpSC, 0, R1, C(CpVECS), C(0), 0
    ISB

    /* Enable caches */
    MRC     CpSC, 0, R0, C(CpCONTROL), C(0), CpMainctl
    ORR     $(CpCdcache|CpCicache), R0
    MCR     CpSC, 0, R0, C(CpCONTROL), C(0), CpMainctl
    ISB

    /* Restore R0 (argc) and R1 (argv) before calling main */
    MOVW    4(R13),R0
    MOVW    8(R13),R1

    B      ,main(SB)
dead:
    B       dead
    B       ,0(PC)
    BL      _div(SB)    /* hack to load _div, etc. */

DATA    global_r8+0(SB)/4, $0x12345678;
GLOBL   global_r8(SB), $4
