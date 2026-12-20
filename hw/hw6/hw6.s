	.file	"hw6.c"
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
	.section .rdata,"dr"
.LC0:
	.ascii "January\0"
.LC1:
	.ascii "February\0"
.LC2:
	.ascii "March\0"
.LC3:
	.ascii "April\0"
.LC4:
	.ascii "May\0"
.LC5:
	.ascii "June\0"
.LC6:
	.ascii "July\0"
.LC7:
	.ascii "August\0"
.LC8:
	.ascii "September\0"
.LC9:
	.ascii "October\0"
.LC10:
	.ascii "November\0"
.LC11:
	.ascii "December\0"
	.data
	.align 32
mon_name:
	.quad	.LC0
	.quad	.LC1
	.quad	.LC2
	.quad	.LC3
	.quad	.LC4
	.quad	.LC5
	.quad	.LC6
	.quad	.LC7
	.quad	.LC8
	.quad	.LC9
	.quad	.LC10
	.quad	.LC11
	.text
	.def	is_leap;	.scl	3;	.type	32;	.endef
is_leap:
	push	rbp
	mov	rbp, rsp
	mov	DWORD PTR 16[rbp], ecx
	mov	edx, DWORD PTR 16[rbp]
	movsx	rax, edx
	imul	rax, rax, 1374389535
	shr	rax, 32
	sar	eax, 7
	mov	ecx, edx
	sar	ecx, 31
	sub	eax, ecx
	imul	ecx, eax, 400
	mov	eax, edx
	sub	eax, ecx
	test	eax, eax
	je	.L6
	mov	eax, DWORD PTR 16[rbp]
	and	eax, 3
	test	eax, eax
	jne	.L7
	mov	edx, DWORD PTR 16[rbp]
	movsx	rax, edx
	imul	rax, rax, 1374389535
	shr	rax, 32
	sar	eax, 5
	mov	ecx, edx
	sar	ecx, 31
	sub	eax, ecx
	imul	ecx, eax, 100
	mov	eax, edx
	sub	eax, ecx
	test	eax, eax
	je	.L7
.L6:
	mov	eax, 1
	jmp	.L9
.L7:
	mov	eax, 0
.L9:
	pop	rbp
	ret
	.def	days_in;	.scl	3;	.type	32;	.endef
days_in:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 32
	mov	DWORD PTR 16[rbp], ecx
	mov	DWORD PTR 24[rbp], edx
	cmp	DWORD PTR 24[rbp], 2
	jne	.L11
	mov	ecx, DWORD PTR 16[rbp]
	call	is_leap
	test	eax, eax
	je	.L11
	mov	eax, 29
	jmp	.L12
.L11:
	mov	eax, DWORD PTR 24[rbp]
	sub	eax, 1
	cdqe
	lea	rdx, 0[0+rax*4]
	lea	rax, t.0[rip]
	mov	eax, DWORD PTR [rdx+rax]
.L12:
	leave
	ret
	.def	weekday;	.scl	3;	.type	32;	.endef
weekday:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48
	mov	DWORD PTR 16[rbp], ecx
	mov	DWORD PTR 24[rbp], edx
	mov	DWORD PTR -4[rbp], 0
	mov	DWORD PTR -8[rbp], 1900
	jmp	.L14
.L15:
	mov	eax, DWORD PTR -8[rbp]
	mov	ecx, eax
	call	is_leap
	add	eax, 365
	add	DWORD PTR -4[rbp], eax
	add	DWORD PTR -8[rbp], 1
.L14:
	mov	eax, DWORD PTR -8[rbp]
	cmp	eax, DWORD PTR 16[rbp]
	jl	.L15
	mov	DWORD PTR -8[rbp], 1
	jmp	.L16
.L17:
	mov	eax, DWORD PTR -8[rbp]
	mov	edx, eax
	mov	ecx, DWORD PTR 16[rbp]
	call	days_in
	add	DWORD PTR -4[rbp], eax
	add	DWORD PTR -8[rbp], 1
.L16:
	mov	eax, DWORD PTR -8[rbp]
	cmp	eax, DWORD PTR 24[rbp]
	jl	.L17
	mov	eax, DWORD PTR -4[rbp]
	lea	edx, 1[rax]
	movsx	rax, edx
	imul	rax, rax, -1840700269
	shr	rax, 32
	add	eax, edx
	sar	eax, 2
	mov	ecx, edx
	sar	ecx, 31
	sub	eax, ecx
	mov	ecx, eax
	sal	ecx, 3
	sub	ecx, eax
	mov	eax, edx
	sub	eax, ecx
	leave
	ret
	.def	__main;	.scl	2;	.type	32;	.endef
	.section .rdata,"dr"
	.align 8
.LC12:
	.ascii "Please input year (1900-2099): \0"
.LC13:
	.ascii "%d\0"
.LC14:
	.ascii "bad input.\12\0"
.LC15:
	.ascii "Please input month (1-12): \0"
.LC16:
	.ascii "\12%d  %s\12\0"
.LC17:
	.ascii "Su Mo Tu We Th Fr Sa\12\0"
.LC18:
	.ascii "   \0"
.LC19:
	.ascii "%2d \0"
.LC20:
	.ascii "\12\0"
	.text
	.globl	main
	.def	main;	.scl	2;	.type	32;	.endef
main:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 64
	call	__main
	lea	rcx, .LC12[rip]
	call	printf
	lea	rax, -16[rbp]
	mov	rdx, rax
	lea	rcx, .LC13[rip]
	call	scanf
	cmp	eax, 1
	jne	.L20
	mov	eax, DWORD PTR -16[rbp]
	cmp	eax, 1899
	jle	.L20
	mov	eax, DWORD PTR -16[rbp]
	cmp	eax, 2099
	jle	.L21
.L20:
	lea	rcx, .LC14[rip]
	call	printf
	mov	eax, 1
	jmp	.L31
.L21:
	lea	rcx, .LC15[rip]
	call	printf
	lea	rax, -20[rbp]
	mov	rdx, rax
	lea	rcx, .LC13[rip]
	call	scanf
	cmp	eax, 1
	jne	.L23
	mov	eax, DWORD PTR -20[rbp]
	test	eax, eax
	jle	.L23
	mov	eax, DWORD PTR -20[rbp]
	cmp	eax, 12
	jle	.L24
.L23:
	lea	rcx, .LC14[rip]
	call	printf
	mov	eax, 1
	jmp	.L31
.L24:
	mov	edx, DWORD PTR -20[rbp]
	mov	eax, DWORD PTR -16[rbp]
	mov	ecx, eax
	call	weekday
	mov	DWORD PTR -12[rbp], eax
	mov	eax, DWORD PTR -20[rbp]
	sub	eax, 1
	cdqe
	lea	rdx, 0[0+rax*8]
	lea	rax, mon_name[rip]
	mov	rdx, QWORD PTR [rdx+rax]
	mov	eax, DWORD PTR -16[rbp]
	mov	r8, rdx
	mov	edx, eax
	lea	rcx, .LC16[rip]
	call	printf
	lea	rcx, .LC17[rip]
	call	printf
	mov	DWORD PTR -4[rbp], 0
	jmp	.L25
.L26:
	lea	rcx, .LC18[rip]
	call	printf
	add	DWORD PTR -4[rbp], 1
.L25:
	mov	eax, DWORD PTR -4[rbp]
	cmp	eax, DWORD PTR -12[rbp]
	jl	.L26
	mov	eax, DWORD PTR -12[rbp]
	mov	DWORD PTR -8[rbp], eax
	mov	DWORD PTR -4[rbp], 1
	jmp	.L27
.L29:
	mov	eax, DWORD PTR -4[rbp]
	mov	edx, eax
	lea	rcx, .LC19[rip]
	call	printf
	add	DWORD PTR -8[rbp], 1
	cmp	DWORD PTR -8[rbp], 7
	jne	.L28
	lea	rcx, .LC20[rip]
	call	printf
	mov	DWORD PTR -8[rbp], 0
.L28:
	add	DWORD PTR -4[rbp], 1
.L27:
	mov	edx, DWORD PTR -20[rbp]
	mov	eax, DWORD PTR -16[rbp]
	mov	ecx, eax
	call	days_in
	cmp	DWORD PTR -4[rbp], eax
	jle	.L29
	cmp	DWORD PTR -8[rbp], 0
	je	.L30
	lea	rcx, .LC20[rip]
	call	printf
.L30:
	mov	eax, 0
.L31:
	leave
	ret
	.section .rdata,"dr"
	.align 32
t.0:
	.long	31
	.long	28
	.long	31
	.long	30
	.long	31
	.long	30
	.long	31
	.long	31
	.long	30
	.long	31
	.long	30
	.long	31
	.ident	"GCC: (tdm64-1) 10.3.0"
	.def	__mingw_vfscanf;	.scl	2;	.type	32;	.endef
	.def	__mingw_vfprintf;	.scl	2;	.type	32;	.endef
