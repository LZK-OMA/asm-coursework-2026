	.file	"hw2.c"
	.intel_syntax noprefix
	.text
	.def	__main;	.scl	2;	.type	32;	.endef
	.globl	main
	.def	main;	.scl	2;	.type	32;	.endef
main:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48
	call	__main
	mov	BYTE PTR -9[rbp], 97
	mov	DWORD PTR -4[rbp], 0
	jmp	.L2
.L5:
	mov	DWORD PTR -8[rbp], 0
	jmp	.L3
.L4:
	movsx	eax, BYTE PTR -9[rbp]
	mov	ecx, eax
	call	putchar
	mov	ecx, 32
	call	putchar
	movzx	eax, BYTE PTR -9[rbp]
	add	eax, 1
	mov	BYTE PTR -9[rbp], al
	add	DWORD PTR -8[rbp], 1
.L3:
	cmp	DWORD PTR -8[rbp], 12
	jle	.L4
	mov	ecx, 10
	call	putchar
	add	DWORD PTR -4[rbp], 1
.L2:
	cmp	DWORD PTR -4[rbp], 1
	jle	.L5
	mov	eax, 0
	leave
	ret
	.ident	"GCC: (tdm64-1) 10.3.0"
	.def	putchar;	.scl	2;	.type	32;	.endef
