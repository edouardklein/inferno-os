	.file	"getcallerpc-MacOSX-x86_64.s"
    .text
.globl _getcallerpc
_getcallerpc:
	movq	8(%rbp), %rax
	ret
