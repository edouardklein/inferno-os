	.file	"asm-Linux-amd64.S"
	.text

/*
 * umult(ulong m1, ulong m2, ulong *hi)
 */

	.type	umult,@function
	.global	umult
umult:
	movq 	%rdx, %r11 	// temporarily store hi
	movq	%rdi, %rax
	mulq	%rsi		// lo in rax, hi in rdx
	movq	%rdx, (%r11)
	retq


	.type	FPsave,@function
	.global	FPsave
FPsave:
	fstenv	(%rdi)
	retq

	.type	FPrestore,@function
	.global	FPrestore
FPrestore:
	fldenv	(%rdi)
	retq

	.type	_tas,@function
	.globl	_tas
_tas:
	movq	$1, %rax
	movq	%rdi, %rcx
	xchgq	%rax, (%rcx)
	retq
