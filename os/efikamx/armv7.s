
#include "mem.h"
#include "armv7.h"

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

TEXT setsc(SB), $-4
        MRC 15, 0, R1, C1, C0, 0
        ORR R0,R1
        MCR 15, 0, R1, C1, C0, 0
        ISB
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

// Coprocessor access control

TEXT getac(SB), $-4
	MRC     CpSC, 0, R0, C(CpCONTROL), C(0), CpCPaccess
	RET

TEXT setac(SB), $-4
	MCR     CpSC, 0, R0, C(CpCONTROL), C(0), CpCPaccess
	BARRIERS
	RET

TEXT getnsac(SB), $-4
	MRC     CpSC, 0, R0, C(CpCONTROL), C(1), CpCPaccess
	RET

TEXT setnsac(SB), $-4
	MCR     CpSC, 0, R0, C(CpCONTROL), C(1), CpCPaccess
	BARRIERS
	RET

TEXT getisac(SB), $-4
	MRC     CpSC, 0, R0, C(CpID), C(2), 4
	RET

// See splhi man page for information about these functions:

TEXT splhi(SB), $-4
	MOVW	$(MACHADDR), R6
	MOVW	R14, (R6)   /* m->splpc */
	MOVW	CPSR, R0
	ORR		$(PsrDirq), R0, R1
	MOVW	R1, CPSR
	RET

TEXT spllo(SB), $-4
	MOVW	CPSR, R0
	BIC		$(PsrDirq|PsrDfiq), R0, R1
	MOVW	R1, CPSR
	RET

TEXT splx(SB), $-4
	MOVW	$(MACHADDR), R6
	MOVW	R14, (R6)   /* m->splpc */
TEXT splxpc(SB), $-4
	MOVW	R0, R1
	MOVW	CPSR, R0
	MOVW	R1, CPSR
	RET

TEXT splfhi(SB), 1, $-4
	MOVW	$(MACHADDR), R2		/* save caller pc in Mach */
	MOVW	R14, 0(R2)
	MOVW	CPSR, R0			/* turn off irqs and fiqs */
	ORR	$(PsrDirq|PsrDfiq), R0, R1
	MOVW	R1, CPSR
	RET

TEXT islo(SB), $-4
	MOVW	CPSR, R0
	AND		$(PsrDirq), R0
	EOR		$(PsrDirq), R0
	RET

TEXT _tas(SB), $-4
	MOVW    R0, R1
	MOVW    $0xDEADDEAD, R2
	SWPW    R2, (R1), R0
	RET

TEXT getcpuid(SB), $-4
	MRC		CpSC, 0, R0, C(CpID), C(0)
	RET

TEXT getcacheinfo(SB), $-4
	MRC		CpSC, 1, R0, C(CpID), C(0), 0
	RET

TEXT lcycles(SB), $-4
	MRC CpSC, 0, R0, C(CpSPM), C(CpSPMperf), CpSPMcyc
	RET

TEXT get_vectors_base(SB), $-4
    MRC 15, 0, R0, C12, C0, 0
    RET

TEXT set_vectors_base(SB), $-4
    MCR 15, 0, R0, C12, C0, 0
    ISB
    RET

/*
 * drain write buffer
 * writeback and invalidate data cache
 */
TEXT cachedwbinv(SB), 1, $-4
	DSB
	MOVW	$0, R0
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEwbi), CpCACHEall
	RET

/*
 * cachedwbinvse(va, n)
 *   drain write buffer
 *   writeback and invalidate data cache range [va, va+n)
 */
TEXT cachedwbinvse(SB), $-4			/* D writeback+invalidate SE */
	MOVW	R0, R2

	MOVW	CPSR, R3
	CPSID					/* splhi */

	BARRIERS			/* force outstanding stores to cache */
	MOVW	R2, R0
	MOVW	4(FP), R1
	ADD	R0, R1				/* R1 is end address */
	BIC	$(CACHELINESZ-1), R0		/* cache line start */
_dwbinvse:
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEwbi), CpCACHEse
	/* can't have a BARRIER here since it zeroes R0 */
	ADD	$CACHELINESZ, R0
	CMP.S	R0, R1
	BGT	_dwbinvse
_wait:						/* drain write buffer */
	BARRIERS
	/* drain L1 write buffer, also drains L2 eviction buffer on sheeva */
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEwb), CpCACHEwait
	ISB

	MOVW	R3, CPSR			/* splx */
	RET

/*
 * cacheiinvse(va, n)
 *   invalidate instructions cache range [va, va+n)
 */
TEXT cacheiinvse(SB), 1, $-4
	MOVW	R0, R1		/* DSB clears R0 */
	DSB
	MOVW	n+4(FP), R2
	ADD	R1, R2
	SUB	$1, R2
	BIC	$(CACHELINESZ-1), R1
	BIC	$(CACHELINESZ-1), R2
	MCRR(CpSC, 0, 2, 1, CpCACHERANGEinvi)
	RET

/*
 * cachedwbse(va, n)
 *   drain write buffer
 *   writeback data cache range [va, va+n)
 */
TEXT cachedwbse(SB), 1, $-4
	MOVW	R0, R1		/* DSB clears R0 */
	DSB
	MOVW	n+4(FP), R2
	ADD	R1, R2
	BIC	$(CACHELINESZ-1), R1
	BIC	$(CACHELINESZ-1), R2
	MCRR(CpSC, 0, 2, 1, CpCACHERANGEdwb)
	RET

/*
 * cachedinvse(va, n)
 *   drain write buffer
 *   invalidate data cache range [va, va+n)
 */
TEXT cachedinvse(SB), 1, $-4
        MOVW    R0, R1          /* DSB clears R0 */
        DSB
        MOVW    n+4(FP), R2
        ADD     R1, R2
        SUB     $1, R2
        BIC     $(CACHELINESZ-1), R1
        BIC     $(CACHELINESZ-1), R2
        // MCRR coproc=p15, op=0, rd=2, rn=1, crm=6
        MCRR(CpSC, 0, 2, 1, CpCACHERANGEinvd)
        RET

/*
 * drain write buffer and prefetch buffer
 * writeback and invalidate data cache
 * invalidate instruction cache
 */
TEXT cacheuwbinv(SB), 1, $-4
	BARRIERS
	MOVW	$0, R0
        //      15           7           14             0
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEwbi), CpCACHEall
        //      15           7           5               0
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEinvi), CpCACHEall
	RET

/*
 * invalidate instruction cache
 */
TEXT cacheiinv(SB), 1, $-4
	MOVW	$0, R0
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEinvi), CpCACHEall
	RET

/*
 * invalidate tlb
 */
TEXT mmuinvalidate(SB), 1, $-4
	MOVW	$0, R0
	MCR	CpSC, 0, R0, C(CpTLB), C(CpTLBinvu), CpTLBinv
	BARRIERS
	RET

/*
 * mmuinvalidateaddr(va)
 *   invalidate tlb entry for virtual page address va, ASID 0
 */
TEXT mmuinvalidateaddr(SB), 1, $-4
	MCR	CpSC, 0, R0, C(CpTLB), C(CpTLBinvu), CpTLBinvse
	BARRIERS
	RET

TEXT _idlehands(SB), $-4
	BARRIERS
	MOVW	CPSR, R3
	BIC	$(PsrDirq|PsrDfiq), R3, R1		/* spllo */
	MOVW	R1, CPSR

	MOVW	$0, R0				/* wait for interrupt */
	MCR	CpSC, 0, R0, C(CpCACHE), C(CpCACHEintr), CpCACHEwait
	ISB

	MOVW	R3, CPSR			/* splx */
	RET

/* Floating point */

#define VMRS(fp, cpu) WORD $(0xeef00a10 | (fp)<<16 | (cpu)<<12) /* FP to ARM */
#define VMSR(cpu, fp) WORD $(0xeee00a10 | (fp)<<16 | (cpu)<<12) /* ARM to FP */


TEXT getfpsid(SB), $-4
    VMRS(FPSID, 0)      /* FP ctrl register 0 (FPSID) to R0 */
    RET

TEXT getfpexc(SB), $-4
    VMRS(FPEXC, 0)      /* FP ctrl register 8 (FPEXC) to R0 */
    RET

TEXT setfpexc(SB), $-4
    VMSR(0, FPEXC)      /* R0 to FP ctrl register 8 (FPEXC) */
    RET

TEXT getfpscr(SB), $-4
    VMRS(FPSCR, 0)      /* R0 to FPSCR */
    RET

TEXT setfpscr(SB), $-4
    VMSR(0, FPSCR)      /* R0 to FPSCR */
    RET

#define VSTR(fp) WORD $(0xed000000 | (fp & 0xf) << 12 | (fp & 0x10) << 18 | (CpDFP << 8))
#define VLDR(fp) WORD $(0xed100000 | (fp & 0xf) << 12 | (fp & 0x10) << 18 | (CpDFP << 8))

TEXT savefp0(SB), $-4
    VSTR(0)
    RET

TEXT savefp1(SB), $-4
    VSTR(1)
    RET

TEXT savefp2(SB), $-4
    VSTR(2)
    RET

TEXT savefp3(SB), $-4
    VSTR(3)
    RET

TEXT savefp4(SB), $-4
    VSTR(4)
    RET

TEXT savefp5(SB), $-4
    VSTR(5)
    RET

TEXT savefp6(SB), $-4
    VSTR(6)
    RET

TEXT savefp7(SB), $-4
    VSTR(7)
    RET

TEXT savefp8(SB), $-4
    VSTR(8)
    RET

TEXT savefp9(SB), $-4
    VSTR(9)
    RET

TEXT savefp10(SB), $-4
    VSTR(10)
    RET

TEXT savefp11(SB), $-4
    VSTR(11)
    RET

TEXT savefp12(SB), $-4
    VSTR(12)
    RET

TEXT savefp13(SB), $-4
    VSTR(13)
    RET

TEXT savefp14(SB), $-4
    VSTR(14)
    RET

TEXT savefp15(SB), $-4
    VSTR(15)
    RET

TEXT savefp16(SB), $-4
    VSTR(16)
    RET

TEXT savefp17(SB), $-4
    VSTR(17)
    RET

TEXT savefp18(SB), $-4
    VSTR(18)
    RET

TEXT savefp19(SB), $-4
    VSTR(19)
    RET

TEXT savefp20(SB), $-4
    VSTR(20)
    RET

TEXT savefp21(SB), $-4
    VSTR(21)
    RET

TEXT savefp22(SB), $-4
    VSTR(22)
    RET

TEXT savefp23(SB), $-4
    VSTR(23)
    RET

TEXT savefp24(SB), $-4
    VSTR(24)
    RET

TEXT savefp25(SB), $-4
    VSTR(25)
    RET

TEXT savefp26(SB), $-4
    VSTR(26)
    RET

TEXT savefp27(SB), $-4
    VSTR(27)
    RET

TEXT savefp28(SB), $-4
    VSTR(28)
    RET

TEXT savefp29(SB), $-4
    VSTR(29)
    RET

TEXT savefp30(SB), $-4
    VSTR(30)
    RET

TEXT savefp31(SB), $-4
    VSTR(31)
    RET

TEXT restfp0(SB), $-4
    VLDR(0)
    RET

TEXT restfp1(SB), $-4
    VLDR(1)
    RET

TEXT restfp2(SB), $-4
    VLDR(2)
    RET

TEXT restfp3(SB), $-4
    VLDR(3)
    RET

TEXT restfp4(SB), $-4
    VLDR(4)
    RET

TEXT restfp5(SB), $-4
    VLDR(5)
    RET

TEXT restfp6(SB), $-4
    VLDR(6)
    RET

TEXT restfp7(SB), $-4
    VLDR(7)
    RET

TEXT restfp8(SB), $-4
    VLDR(8)
    RET

TEXT restfp9(SB), $-4
    VLDR(9)
    RET

TEXT restfp10(SB), $-4
    VLDR(10)
    RET

TEXT restfp11(SB), $-4
    VLDR(11)
    RET

TEXT restfp12(SB), $-4
    VLDR(12)
    RET

TEXT restfp13(SB), $-4
    VLDR(13)
    RET

TEXT restfp14(SB), $-4
    VLDR(14)
    RET

TEXT restfp15(SB), $-4
    VLDR(15)
    RET

TEXT restfp16(SB), $-4
    VLDR(16)
    RET

TEXT restfp17(SB), $-4
    VLDR(17)
    RET

TEXT restfp18(SB), $-4
    VLDR(18)
    RET

TEXT restfp19(SB), $-4
    VLDR(19)
    RET

TEXT restfp20(SB), $-4
    VLDR(20)
    RET

TEXT restfp21(SB), $-4
    VLDR(21)
    RET

TEXT restfp22(SB), $-4
    VLDR(22)
    RET

TEXT restfp23(SB), $-4
    VLDR(23)
    RET

TEXT restfp24(SB), $-4
    VLDR(24)
    RET

TEXT restfp25(SB), $-4
    VLDR(25)
    RET

TEXT restfp26(SB), $-4
    VLDR(26)
    RET

TEXT restfp27(SB), $-4
    VLDR(27)
    RET

TEXT restfp28(SB), $-4
    VLDR(28)
    RET

TEXT restfp29(SB), $-4
    VLDR(29)
    RET

TEXT restfp30(SB), $-4
    VLDR(30)
    RET

TEXT restfp31(SB), $-4
    VLDR(31)
    RET
