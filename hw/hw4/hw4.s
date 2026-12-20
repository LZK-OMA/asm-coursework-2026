	.file	"hw4.c"
	.intel_syntax noprefix
	.text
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
	.globl	g_tab
	.data
	.align 32
g_tab:
	.ascii "\7\2\3\4\5\6\7\10\11"
	.ascii "\2\4\7\10\12\14\16\20\22"
	.ascii "\3\6\11\14\17\22\25\30\33"
	.ascii "\4\10\14\20\7\30\34 $"
	.ascii "\5\12\17\24\31\36#(-"
	.ascii "\6\14\22\30\36\7*06"
	.ascii "\7\16\25\34#*18?"
	.ascii "\10\20\30 (08\7H"
	.ascii "\11\22\33$-6?HQ"
	.section .rdata,"dr"
.LC0:
	.ascii "The 9mul9 table:\12\0"
.LC1:
	.ascii "%d*%d=%d\11\0"
.LC2:
	.ascii "\12\0"
	.text
	.globl	show
	.def	show;	.scl	2;	.type	32;	.endef
show:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48
	lea	rcx, .LC0[rip]
	call	printf
	mov	DWORD PTR -4[rbp], 9
	jmp	.L4
.L7:
	mov	DWORD PTR -8[rbp], 1
	jmp	.L5
.L6:
	mov	eax, DWORD PTR -4[rbp]
	imul	eax, DWORD PTR -8[rbp]
	mov	ecx, eax
	mov	edx, DWORD PTR -8[rbp]
	mov	eax, DWORD PTR -4[rbp]
	mov	r9d, ecx
	mov	r8d, edx
	mov	edx, eax
	lea	rcx, .LC1[rip]
	call	printf
	add	DWORD PTR -8[rbp], 1
.L5:
	mov	eax, DWORD PTR -8[rbp]
	cmp	eax, DWORD PTR -4[rbp]
	jle	.L6
	lea	rcx, .LC2[rip]
	call	printf
	sub	DWORD PTR -4[rbp], 1
.L4:
	cmp	DWORD PTR -4[rbp], 0
	jg	.L7
	nop
	nop
	leave
	ret
	.section .rdata,"dr"
.LC3:
	.ascii "x y\12\0"
.LC4:
	.ascii "%d %d\11error\12\0"
.LC5:
	.ascii "local table differs!\12\0"
.LC6:
	.ascii "accomplish!\12\0"
	.text
	.globl	check
	.def	check;	.scl	2;	.type	32;	.endef
check:
	push	rbp
	mov	rbp, rsp
	add	rsp, -128
	movabs	rax, 578437695752307207
	mov	QWORD PTR -96[rbp], rax
	mov	BYTE PTR -88[rbp], 9
	movabs	rax, 1156875391504679938
	mov	QWORD PTR -87[rbp], rax
	mov	BYTE PTR -79[rbp], 18
	movabs	rax, 1735313087256921603
	mov	QWORD PTR -78[rbp], rax
	mov	BYTE PTR -70[rbp], 27
	movabs	rax, 2313750727174653956
	mov	QWORD PTR -69[rbp], rax
	mov	BYTE PTR -61[rbp], 36
	movabs	rax, 2892188478761536005
	mov	QWORD PTR -60[rbp], rax
	mov	BYTE PTR -52[rbp], 45
	movabs	rax, 3470594288676637702
	mov	QWORD PTR -51[rbp], rax
	mov	BYTE PTR -43[rbp], 54
	movabs	rax, 4049063870266150407
	mov	QWORD PTR -42[rbp], rax
	mov	BYTE PTR -34[rbp], 63
	movabs	rax, 520218705856565256
	mov	QWORD PTR -33[rbp], rax
	mov	BYTE PTR -25[rbp], 72
	movabs	rax, 5205939261770764809
	mov	QWORD PTR -24[rbp], rax
	mov	BYTE PTR -16[rbp], 81
	mov	DWORD PTR -12[rbp], 1
	lea	rcx, .LC3[rip]
	call	printf
	mov	DWORD PTR -4[rbp], 0
	jmp	.L9
.L13:
	mov	DWORD PTR -8[rbp], 0
	jmp	.L10
.L12:
	mov	eax, DWORD PTR -8[rbp]
	movsx	rcx, eax
	mov	eax, DWORD PTR -4[rbp]
	movsx	rdx, eax
	mov	rax, rdx
	sal	rax, 3
	add	rax, rdx
	lea	rdx, [rax+rcx]
	lea	rax, g_tab[rip]
	add	rax, rdx
	movzx	eax, BYTE PTR [rax]
	movzx	edx, al
	mov	eax, DWORD PTR -4[rbp]
	lea	ecx, 1[rax]
	mov	eax, DWORD PTR -8[rbp]
	add	eax, 1
	imul	eax, ecx
	cmp	edx, eax
	je	.L11
	mov	eax, DWORD PTR -8[rbp]
	lea	edx, 1[rax]
	mov	eax, DWORD PTR -4[rbp]
	add	eax, 1
	mov	r8d, edx
	mov	edx, eax
	lea	rcx, .LC4[rip]
	call	printf
.L11:
	add	DWORD PTR -8[rbp], 1
.L10:
	cmp	DWORD PTR -8[rbp], 8
	jle	.L12
	add	DWORD PTR -4[rbp], 1
.L9:
	cmp	DWORD PTR -4[rbp], 8
	jle	.L13
	mov	DWORD PTR -4[rbp], 0
	jmp	.L14
.L18:
	mov	DWORD PTR -8[rbp], 0
	jmp	.L15
.L17:
	mov	eax, DWORD PTR -8[rbp]
	movsx	rcx, eax
	mov	eax, DWORD PTR -4[rbp]
	movsx	rdx, eax
	mov	rax, rdx
	sal	rax, 3
	add	rax, rdx
	add	rax, rbp
	add	rax, rcx
	sub	rax, 96
	movzx	ecx, BYTE PTR [rax]
	mov	eax, DWORD PTR -8[rbp]
	movsx	r8, eax
	mov	eax, DWORD PTR -4[rbp]
	movsx	rdx, eax
	mov	rax, rdx
	sal	rax, 3
	add	rax, rdx
	lea	rdx, [rax+r8]
	lea	rax, g_tab[rip]
	add	rax, rdx
	movzx	eax, BYTE PTR [rax]
	cmp	cl, al
	je	.L16
	mov	DWORD PTR -12[rbp], 0
.L16:
	add	DWORD PTR -8[rbp], 1
.L15:
	cmp	DWORD PTR -8[rbp], 8
	jle	.L17
	add	DWORD PTR -4[rbp], 1
.L14:
	cmp	DWORD PTR -4[rbp], 8
	jle	.L18
	cmp	DWORD PTR -12[rbp], 0
	jne	.L19
	lea	rcx, .LC5[rip]
	call	printf
.L19:
	lea	rcx, .LC6[rip]
	call	printf
	nop
	leave
	ret
	.def	__main;	.scl	2;	.type	32;	.endef
	.globl	main
	.def	main;	.scl	2;	.type	32;	.endef
main:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 32
	call	__main
	call	show
	call	check
	mov	eax, 0
	leave
	ret
	.ident	"GCC: (tdm64-1) 10.3.0"
	.def	__mingw_vfprintf;	.scl	2;	.type	32;	.endef
