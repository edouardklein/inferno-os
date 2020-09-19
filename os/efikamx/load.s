#include "mem.h"
#include "armv7.h"

TEXT _start(SB), 1, $0

    /* Set R13 (SP) - this means we can't return to u-boot. */
    MOVW    $(MACHADDR+BY2PG-12),SP /*! stack; 4 bytes for link */

    MOVW    R0,4(R13)           /* store argc */
    MOVW    R1,8(R13)           /* store argv */

    MOVW    $global_r8(SB),R12
    MOVW    R8,(R12)
    MOVW    $setR12(SB), R12	/* static base (SB) */

/* SVC mode: interrupts disabled */

    MOVW    $(PsrDirq|PsrDfiq|PsrMsvc), R1
    MOVW    R1, CPSR

    /* disable the mmu and L1 caches, invalidate caches and tlb */
    MRC     CpSC, 0, R1, C(CpCONTROL), C(0), CpMainctl
    BIC     $(CpCdcache|CpCicache|CpCpredict|CpCmmu), R1
    MCR     CpSC, 0, R1, C(CpCONTROL), C(0), CpMainctl
    ISB

    /* Set high vectors */
    MOVW    $HVECTORS, R1
    MCR     CpSC, 0, R1, C(CpVECS), C(0), 0
    ISB

    /* Restore R0 (argc) and R1 (argv) before calling main */
    MOVW    4(R13),R0
    MOVW    8(R13),R1

    B      ,main(SB)
dead:
    B       dead
    B       ,0(PC)
    BL      _div(SB)    /* hack to load _div, etc. */


TEXT ub_putc(SB), $-4
    MOVM.DB.W [R8,R11,R14],(R13)
    ADD     $4,R13,R11
    SUB     $8,R13

    MOVW    R0,R3
    MOVBU   R3,-5(R11)
    SUB     $5,R11,R3

    MOVW    $2, R0
    MOVW    $0, R1
    MOVW    R3, R2
    MOVW    $global_r8(SB), R8
    MOVW    (R8),R8

    BL      syscall_invoke(SB)

    SUB     $4,R11,R13
    MOVM.IA.W (R13),[R8,R11,R14]
    MOVW    $setR12(SB), R12
    MOVW    R14,PC


TEXT ub_puts(SB), $-4
    MOVM.DB.W [R8,R11,R14],(R13)
    ADD     $4,R13,R11
    SUB     $8,R13

    MOVW    R0,-8(R11)
    MOVW    -8(R11),R3

    MOVW    $4, R0
    MOVW    $0, R1
    MOVW    R3, R2
    MOVW    $global_r8(SB), R8
    MOVW    (R8),R8

    BL      syscall_invoke(SB)

    SUB     $4,R11,R13
    MOVM.IA.W (R13),[R8,R11,R14]
    MOVW    $setR12(SB), R12
    MOVW    R14,PC


TEXT syscall_invoke(SB), $-4
    MOVW    $syscall_ptr(SB),R12
    MOVW    (R12),PC


TEXT usb_kbd_testc(SB), $-4
    MOVM.DB.W [R11,R14],(R13)
    ADD     $4,R13,R11
    SUB     $8,R13

    MOVW    $global_r8(SB), R8
    MOVW    (R8),R8

    BL      usb_kbd_testc_invoke(SB)

    SUB     $4,R11,R13
    MOVM.IA.W (R13),[R11,R14]
    MOVW    $setR12(SB), R12
    MOVW    R14,PC

TEXT usb_kbd_testc_invoke(SB), $-4
    MOVW    $usb_kbd_testc_ptr(SB),R12
    MOVW    (R12),PC


TEXT usb_kbd_getc(SB), $-4
    MOVM.DB.W [R11,R14],(R13)
    ADD     $4,R13,R11
    SUB     $8,R13

    MOVW    $global_r8(SB), R8
    MOVW    (R8),R8

    BL      usb_kbd_getc_invoke(SB)

    SUB     $4,R11,R13
    MOVM.IA.W (R13),[R11,R14]
    MOVW    $setR12(SB), R12
    MOVW    R14,PC

TEXT usb_kbd_getc_invoke(SB), $-4
    MOVW    $usb_kbd_getc_ptr(SB),R12
    MOVW    (R12),PC


TEXT ub_reset(SB), $-4
    MOVM.DB.W [R8,R11,R14],(R13)
    ADD     $4,R13,R11
    SUB     $8,R13

    MOVW    $5, R0
    MOVW    $0, R1
    MOVW    $global_r8(SB), R8
    MOVW    (R8),R8

    BL      syscall_invoke(SB)

    SUB     $4,R11,R13
    MOVM.IA.W (R13),[R8,R11,R14]
    MOVW    $setR12(SB), R12
    MOVW    R14,PC


DATA    syscall_ptr+0(SB)/4, $0xaff79490;
GLOBL   syscall_ptr(SB), $4

DATA    usb_kbd_testc_ptr(SB)/4, $0;
GLOBL   usb_kbd_testc_ptr(SB), $4

DATA    usb_kbd_getc_ptr(SB)/4, $0;
GLOBL   usb_kbd_getc_ptr(SB), $4

DATA    global_r8+0(SB)/4, $0x12345678;
GLOBL   global_r8(SB), $4
