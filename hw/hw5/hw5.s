	.file	"hw5.c"
	.intel_syntax noprefix
	.text
	.def	scanf;	.scl	3;	.type	32;	.endef
scanf:
	push	rbp
	mov	rbp, rsp
	push	rbx
	sub	rsp, 56
	mov	QWORD PTR 16[rbp], rcx
	mov	QWORD PTR 24[rbp], rdx
	mov	QWORD PTR 32[rbp], r8
	mov	QWORD PTR 40[rbp], r9
	lea	rax, 24[rbp]
	mov	QWORD PTR -32[rbp], rax
	mov	rbx, QWORD PTR -32[rbp]
	mov	ecx, 0
	mov	rax, QWORD PTR __imp___acrt_iob_func[rip]
	call	rax
	mov	r8, rbx
	mov	rdx, QWORD PTR 16[rbp]
	mov	rcx, rax
	call	__mingw_vfscanf
	mov	DWORD PTR -20[rbp], eax
	mov	eax, DWORD PTR -20[rbp]
	mov	rbx, QWORD PTR -8[rbp]
	leave
	ret
	.def	printf;	.scl	3;	.type	32;	.endef
printf:
	push	rbp
	mov	rbp, rsp
	push	rbx
	sub	rsp, 56
	mov	QWORD PTR 16[rbp], rcx
	mov	QWORD PTR 24[rbp], rdx
	mov	QWORD PTR 32[rbp], r8
	mov	QWORD PTR 40[rbp], r9
	lea	rax, 24[rbp]
	mov	QWORD PTR -32[rbp], rax
	mov	rbx, QWORD PTR -32[rbp]
	mov	ecx, 1
	mov	rax, QWORD PTR __imp___acrt_iob_func[rip]
	call	rax
	mov	r8, rbx
	mov	rdx, QWORD PTR 16[rbp]
	mov	rcx, rax
	call	__mingw_vfprintf
	mov	DWORD PTR -20[rbp], eax
	mov	eax, DWORD PTR -20[rbp]
	mov	rbx, QWORD PTR -8[rbp]
	leave
	ret
.lcomm memo,1616,32
.lcomm done,404,32
	.def	fib;	.scl	3;	.type	32;	.endef
fib:
	push	rbp
	mov	rbp, rsp
	and	rsp, -16
	sub	rsp, 64
	mov	DWORD PTR 16[rbp], ecx
	cmp	DWORD PTR 16[rbp], 1
	jg	.L6
	mov	ecx, DWORD PTR 16[rbp]
	movsx	rcx, ecx
	mov	rax, rcx
	sar	rcx, 63
	mov	rdx, rcx
	jmp	.L7
.L6:
	mov	eax, DWORD PTR 16[rbp]
	cdqe
	lea	rdx, 0[0+rax*4]
	lea	rax, done[rip]
	mov	eax, DWORD PTR [rdx+rax]
	test	eax, eax
	je	.L8
	mov	eax, DWORD PTR 16[rbp]
	cdqe
	sal	rax, 4
	mov	rdx, rax
	lea	rax, memo[rip]
	add	rdx, rax
	mov	rax, QWORD PTR [rdx]
	mov	rdx, QWORD PTR 8[rdx]
	jmp	.L7
.L8:
	mov	eax, DWORD PTR 16[rbp]
	sub	eax, 1
	mov	ecx, eax
	call	fib
	movaps	XMMWORD PTR 48[rsp], xmm0
	mov	eax, DWORD PTR 16[rbp]
	sub	eax, 2
	mov	ecx, eax
	call	fib
	movaps	XMMWORD PTR 32[rsp], xmm0
	mov	rax, QWORD PTR 32[rsp]
	mov	rdx, QWORD PTR 40[rsp]
	add	rax, QWORD PTR 48[rsp]
	adc	rdx, QWORD PTR 56[rsp]
	mov	ecx, DWORD PTR 16[rbp]
	movsx	rcx, ecx
	sal	rcx, 4
	mov	r8, rcx
	lea	rcx, memo[rip]
	mov	QWORD PTR [r8+rcx], rax
	mov	QWORD PTR 8[r8+rcx], rdx
	mov	eax, DWORD PTR 16[rbp]
	cdqe
	lea	rdx, 0[0+rax*4]
	lea	rax, done[rip]
	mov	DWORD PTR [rdx+rax], 1
	mov	eax, DWORD PTR 16[rbp]
	cdqe
	sal	rax, 4
	mov	rdx, rax
	lea	rax, memo[rip]
	add	rdx, rax
	mov	rax, QWORD PTR [rdx]
	mov	rdx, QWORD PTR 8[rdx]
.L7:
	mov	QWORD PTR 48[rsp], rax
	mov	QWORD PTR 56[rsp], rdx
	movdqa	xmm0, XMMWORD PTR 48[rsp]
	leave
	ret
	.def	__umodti3;	.scl	2;	.type	32;	.endef
	.def	__udivti3;	.scl	2;	.type	32;	.endef
	.def	print128;	.scl	3;	.type	32;	.endef
print128:
	push	rbp
	mov	rbp, rsp
	push	rbx
	and	rsp, -16
	sub	rsp, 176
	mov	rbx, rcx
	mov	rax, QWORD PTR [rbx]
	mov	rdx, QWORD PTR 8[rbx]
	mov	QWORD PTR 80[rsp], rax
	mov	QWORD PTR 88[rsp], rdx
	mov	DWORD PTR 172[rsp], 0
	mov	rax, QWORD PTR 88[rsp]
	or	rax, QWORD PTR 80[rsp]
	test	rax, rax
	jne	.L12
	mov	ecx, 48
	call	putchar
	jmp	.L9
.L13:
	mov	rax, QWORD PTR 80[rsp]
	mov	rdx, QWORD PTR 88[rsp]
	lea	rcx, 64[rsp]
	lea	r8, 48[rsp]
	mov	QWORD PTR 64[rsp], rax
	mov	QWORD PTR 72[rsp], rdx
	mov	QWORD PTR 48[rsp], 10
	mov	QWORD PTR 56[rsp], 0
	mov	rdx, r8
	call	__umodti3
	movaps	XMMWORD PTR 32[rsp], xmm0
	mov	rax, QWORD PTR 32[rsp]
	mov	rdx, QWORD PTR 40[rsp]
	lea	ecx, 48[rax]
	mov	eax, DWORD PTR 172[rsp]
	lea	edx, 1[rax]
	mov	DWORD PTR 172[rsp], edx
	mov	edx, ecx
	cdqe
	mov	BYTE PTR 96[rsp+rax], dl
	mov	rax, QWORD PTR 80[rsp]
	mov	rdx, QWORD PTR 88[rsp]
	lea	rcx, 64[rsp]
	lea	r8, 48[rsp]
	mov	QWORD PTR 64[rsp], rax
	mov	QWORD PTR 72[rsp], rdx
	mov	QWORD PTR 48[rsp], 10
	mov	QWORD PTR 56[rsp], 0
	mov	rdx, r8
	call	__udivti3
	movaps	XMMWORD PTR 80[rsp], xmm0
.L12:
	mov	rax, QWORD PTR 88[rsp]
	or	rax, QWORD PTR 80[rsp]
	test	rax, rax
	jne	.L13
	jmp	.L14
.L15:
	mov	eax, DWORD PTR 172[rsp]
	cdqe
	movzx	eax, BYTE PTR 96[rsp+rax]
	movsx	eax, al
	mov	ecx, eax
	call	putchar
.L14:
	mov	eax, DWORD PTR 172[rsp]
	lea	edx, -1[rax]
	mov	DWORD PTR 172[rsp], edx
	test	eax, eax
	jg	.L15
.L9:
	mov	rbx, QWORD PTR -8[rbp]
	leave
	ret
	.def	__main;	.scl	2;	.type	32;	.endef
	.section .rdata,"dr"
.LC0:
	.ascii "n (1-100): \0"
.LC1:
	.ascii "%d\0"
.LC2:
	.ascii "bad input, need 1-100.\12\0"
.LC3:
	.ascii "F(n) = \0"
.LC4:
	.ascii "\12\0"
	.text
	.globl	main
	.def	main;	.scl	2;	.type	32;	.endef
main:
	push	rbp
	mov	rbp, rsp
	and	rsp, -16
	sub	rsp, 64
	call	__main
	lea	rcx, .LC0[rip]
	call	printf
	lea	rax, 60[rsp]
	mov	rdx, rax
	lea	rcx, .LC1[rip]
	call	scanf
	cmp	eax, 1
	jne	.L17
	mov	eax, DWORD PTR 60[rsp]
	test	eax, eax
	jle	.L17
	mov	eax, DWORD PTR 60[rsp]
	cmp	eax, 100
	jle	.L18
.L17:
	lea	rcx, .LC2[rip]
	call	printf
	mov	eax, 1
	jmp	.L20
.L18:
	lea	rcx, .LC3[rip]
	call	printf
	mov	eax, DWORD PTR 60[rsp]
	mov	ecx, eax
	call	fib
	movaps	XMMWORD PTR 32[rsp], xmm0
	lea	rax, 32[rsp]
	mov	rcx, rax
	call	print128
	lea	rcx, .LC4[rip]
	call	printf
	mov	eax, 0
.L20:
	leave
	ret
	.ident	"GCC: (tdm64-1) 10.3.0"
	.def	__mingw_vfscanf;	.scl	2;	.type	32;	.endef
	.def	__mingw_vfprintf;	.scl	2;	.type	32;	.endef
	.def	putchar;	.scl	2;	.type	32;	.endef
