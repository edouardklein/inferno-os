
TEXT	tramp(SB),$0
	MOVQ	nsp+0(FP), BX		/* new stack */
	MOVQ	fn+8(FP), CX		/* func to exec */
	MOVQ	arg+16(FP),DX

	SUBQ	$0x10, SP		/* new stack */
	PUSHQ	DX
	CALL	*CX
	POPQ	AX

	PUSHQ	$0
	CALL	_exits(SB)
	POPQ	AX
	RET

TEXT	vstack(SB),$0
	MOVQ	arg+0(FP), AX
	MOVQ	ustack(SB), SP
	PUSHQ	AX
	CALL	exectramp(SB)
	POPQ	AX			/* dammit ken! */
	RET

TEXT	FPsave(SB), 1, $0
	MOVQ	fpu+0(FP), AX
	FSTENV	0(AX)
	RET

TEXT	FPrestore(SB), 1, $0
	MOVQ	fpu+0(FP), AX
	FLDENV	0(AX)
	RET
