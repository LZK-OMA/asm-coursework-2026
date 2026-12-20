	.file	"hw3.c"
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
	.def	__main;	.scl	2;	.type	32;	.endef
	.section .rdata,"dr"
.LC0:
	.ascii "%d\12\0"
.LC1:
	.ascii "n (1-100): \0"
.LC2:
	.ascii "%d\0"
.LC3:
	.ascii "bad input\12\0"
	.text
	.globl	main
	.def	main;	.scl	2;	.type	32;	.endef
main:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48
	call	__main
	mov	DWORD PTR -8[rbp], 0
	mov	DWORD PTR -4[rbp], 1
	jmp	.L6
.L7:
	mov	eax, DWORD PTR -4[rbp]
	add	DWORD PTR -8[rbp], eax
	add	DWORD PTR -4[rbp], 1
.L6:
	cmp	DWORD PTR -4[rbp], 100
	jle	.L7
	mov	eax, DWORD PTR -8[rbp]
	mov	edx, eax
	lea	rcx, .LC0[rip]
	call	printf
	lea	rcx, .LC1[rip]
	call	printf
	lea	rax, -12[rbp]
	mov	rdx, rax
	lea	rcx, .LC2[rip]
	call	scanf
	cmp	eax, 1
	je	.L8
	mov	eax, 1
	jmp	.L14
.L8:
	mov	eax, DWORD PTR -12[rbp]
	test	eax, eax
	jle	.L10
	mov	eax, DWORD PTR -12[rbp]
	cmp	eax, 100
	jle	.L11
.L10:
	lea	rcx, .LC3[rip]
	call	printf
	mov	eax, 1
	jmp	.L14
.L11:
	mov	DWORD PTR -8[rbp], 0
	mov	DWORD PTR -4[rbp], 1
	jmp	.L12
.L13:
	mov	eax, DWORD PTR -4[rbp]
	add	DWORD PTR -8[rbp], eax
	add	DWORD PTR -4[rbp], 1
.L12:
	mov	eax, DWORD PTR -12[rbp]
	cmp	DWORD PTR -4[rbp], eax
	jle	.L13
	mov	eax, DWORD PTR -8[rbp]
	mov	edx, eax
	lea	rcx, .LC0[rip]
	call	printf
	mov	eax, 0
.L14:
	leave
	ret
	.ident	"GCC: (tdm64-1) 10.3.0"
	.def	__mingw_vfscanf;	.scl	2;	.type	32;	.endef
	.def	__mingw_vfprintf;	.scl	2;	.type	32;	.endef
