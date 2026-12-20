# 作业五：递归调用（斐波那契数列）

## 一、题目要求

![作业五要求](hw5.png)

## 二、文件清单

| 文件 | 说明 |
|---|---|
| `hw5.asm` / `hw5.exe` | 递归求斐波那契数 |
| `hw5.c` / `hw5c.exe` / `hw5.s` | C 源码、GCC 编译的可执行文件及汇编输出 |
| `README.md` | 本文档 |

---

## 三、递归调用和记忆表

`FIB` 用 BX 接收 n。`READY` 的前两项为 1，对应 `F(0)=0` 和 `F(1)=1`。每项占 10 字节，因此结果在 `MEM + 10*n`。进入过程先看标记，只有还没算过的项才会继续调用两次 FIB。

```asm
FIB:    PUSH BX
        PUSH CX
        PUSH SI
        CMP  SP, MINSP
        JAE  F1
        MOV  MINSP, SP
F1:     CMP  READY[BX], 0       ; F(0)、F(1) 和已算过的项直接返回
        JNE  FDONE

        DEC  BX
        CALL FIB                ; F(n-1)
        DEC  BX
        CALL FIB                ; F(n-2)
        ADD  BX, 2              ; 恢复本层的 n
        MOV  AX, BX
        MOV  CX, 10
        MUL  CX
        MOV  SI, AX             ; SI = 10*n
        MOV  CX, 5
        CLC                     ; 最低字没有输入进位
ADDLIMB:   MOV  AX, MEM[SI-10]
        ADC  AX, MEM[SI-20]
        MOV  MEM[SI], AX
        LEA  SI, [SI+2]         ; LEA 和 LOOP 都不改 CF
        LOOP ADDLIMB
        MOV  READY[BX], 1

FDONE:  POP  SI
        POP  CX
        POP  BX
        RET
```

在第一次调用前，BX 从 n 减到 n−1。被调过程返回时会恢复 BX，再减 1 就是 n−2。第二次返回后加 2 得到 n。两个结果都在表里，即使计算第二项时改动了 AX，也不会丢失第一项。

例如计算 F(5)，第一次沿 5、4、3、2、1 下降，接着计算 F(0)，回到 F(2) 的调用后写入结果。之后要用的 F(1)、F(2)、F(3) 都可以直接查表。朴素递归求 F(20) 会调用 21891 次，本程序只需 39 次。输入 n≥1 时有 n−1 个需要展开的节点，每个引出两次调用，连同首次调用共 2n−1 次。

## 四、多字运算与十进制输出

| n | F(n) | 表示范围 |
|---|---:|---|
| 24 | 46368 | 16 位无符号数能容纳 |
| 25 | 75025 | 超过 16 位无符号数 |
| 47 | 2971215073 | 32 位无符号数能容纳 |
| 48 | 4807526976 | 超过 32 位无符号数 |
| 93 | 12200160415121876738 | 64 位无符号数能容纳 |
| 94 | 19740274219868223167 | 超过 64 位无符号数 |
| 100 | 354224848179261915075 | 需要 69 位 |

用 5 个 16 位字保存一项，低字放在低地址。记忆表占 101×10 = 1010 字节，另有 101 个字节记录各项是否已算出。`CLC` 先清进位，连续五次 `ADC` 从低字加到高字。移动指针用 `LEA`，循环计数用 `LOOP`，两者都能保留 CF。

`PNUM80` 先复制到 BUF，避免把记忆表中的原数除掉。每次取一位十进制数字的关键循环如下。

```asm
N1:     XOR  DX, DX             ; 每轮只在最高字之前清余数
        MOV  SI, 8
        MOV  CX, 5
N2:     MOV  AX, BUF[SI]
        DIV  BX                 ; DX:AX = 上一字的余数和当前字
        MOV  BUF[SI], AX
        SUB  SI, 2
        LOOP N2
```

一轮从最高字开始，每次把上一字的余数作为 DX，当前字作为 AX。因为余数始终在 0～9 之间，`DIV BX` 的商一定装得下。五个字都处理完，DX 才是整个大数除以 10 的余数。把它压栈，直到商的五个字全为零，再将各位弹出并加上 `'0'` 输出。

## 五、栈空间和单步跟踪

`STACK1 SEGMENT STACK` 中的 `DW 1024 DUP(?)` 预留 2048 字节。链接器把初始栈信息写入 EXE 头，DOS 加载后 SP 为 0800H。每个近调用压入 2 字节返回 IP，进入 FIB 再压入 BX、CX、SI 三个字，每层共 8 字节。两次递归依次执行，最深路径是 n 一直降到 1。

| n | 最低 SP（十六进制） | 递归栈用量 |
|---:|---:|---:|
| 1 | 07F8 | 8 字节 |
| 10 | 07B0 | 80 字节 |
| 47 | 0688 | 376 字节 |
| 100 | 04E0 | 800 字节 |

每层保存寄存器后记录最低 SP。`INITSP − MINSP` 只测量递归期间的用量。输出数字的栈和中断现场也要留空间，因此保留 2 KB。仅分配 512 字节时，第 65 层就会超出预留范围。

### 用 DEBUG 跟踪 n=3

在 `debug hw5.exe` 下用 `g 58` 停在主程序的 CALL，按提示输入 3。用 `t` 进入过程，配合 `g b6`、`g ba`、`g e6` 观察递归调用和返回。以下 IP、SP 均为十六进制。

| 时刻 | IP | SP | 栈顶含义 |
|---|---|---|---|
| 主程序准备调用 | 0058 | 0800 | 初始栈 |
| 进入 F(3) | 00A1 | 07FE | 返回地址 005B |
| 已保存三个寄存器 | 00A4 | 07F8 | SI、CX、BX、返回 IP |
| 进入 F(2) | 00A1 | 07F6 | 返回地址 00B9 |
| 进入 F(1) | 00A1 | 07EE | 返回地址 00B9 |
| F(1) 返回 F(2) | 00B9 | 07F0 | 恢复调用前的 SP |
| F(0) 返回 F(2) | 00BD | 07F0 | 第二次递归返回 |
| F(2) 返回 F(3) | 00B9 | 07F8 | 恢复上一层的 SP |
| F(1) 返回 F(3) | 00BD | 07F8 | 直接取已知项 |
| F(3) 返回主程序 | 005B | 0800 | 栈平衡 |

第一层保存寄存器后，`d ss:7f8 l 8` 读到 `0A 00 03 00 03 00 5B 00`。按小端序读出 SI=000A、CX=0003、BX=0003、返回 IP=005B。最深层保存寄存器后 SP=07E8，差值为 18H，即 24 字节。

## 六、运行结果

```text
n (1-100): 100
F(n) = 354224848179261915075
stack used: 800 bytes
```

逐个输入 1～100，汇编版和 C 版的结果均与独立递推计算相符。汇编版还检查了空行、0、101、负数、混合字符和超过三位的输入，均输出 `bad input, need 1-100.`。

## 七、C 语言实现

```c
#define MAXN 101

static unsigned __int128 memo[MAXN];
static int done[MAXN];

static unsigned __int128 fib(int n)
{
    if (n <= 1)
        return (unsigned __int128)n;
    if (done[n])
        return memo[n];
    memo[n] = fib(n - 1) + fib(n - 2);
    done[n] = 1;
    return memo[n];
}
```

C 语言版使用 GCC 扩展 `unsigned __int128`。输出时用余数依次填入字符数组，再逆序打印。以下为部分实测值。

```
n=10  -> 55
n=47  -> 2971215073
n=93  -> 12200160415121876738
n=100 -> 354224848179261915075
```

### GCC 生成的汇编代码（fib 过程）

```asm
fib:
	push	rbp
	mov	rbp, rsp
	and	rsp, -16
	sub	rsp, 64
	mov	DWORD PTR 16[rbp], ecx   ; ① 参数 n 从 ecx 传进来
	cmp	DWORD PTR 16[rbp], 1     ; ② 递归出口 n <= 1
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
	lea	rdx, 0[0+rax*4]          ; ③ done[n]：int 数组，下标 ×4
	lea	rax, done[rip]
	mov	eax, DWORD PTR [rdx+rax]
	test	eax, eax
	je	.L8                      ; 没算过才继续
	mov	eax, DWORD PTR 16[rbp]
	cdqe
	sal	rax, 4                   ; ④ memo[n]：__int128 每个占 16 字节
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
	call	fib                      ; ⑤ 递归调用 fib(n-1)
	movaps	XMMWORD PTR 48[rsp], xmm0 ; ⑥ 128 位返回值放在 xmm0 里
	mov	eax, DWORD PTR 16[rbp]
	sub	eax, 2
	mov	ecx, eax
	call	fib                      ;    递归调用 fib(n-2)
	movaps	XMMWORD PTR 32[rsp], xmm0
	mov	rax, QWORD PTR 32[rsp]
	mov	rdx, QWORD PTR 40[rsp]
	add	rax, QWORD PTR 48[rsp]   ; ⑦ 低 64 位相加
	adc	rdx, QWORD PTR 56[rsp]   ;    高 64 位带进位相加
```

注释：

1. **参数和返回值**（①⑥）：Win64 约定第一个参数放 `ecx`；而 `__int128` 这种 128 位返回值 gcc 放在 `xmm0` 里，所以每次 `call fib` 之后要 `movaps` 存到栈上。这是 ABI 的细节，不影响我们理解递归。
2. **两次 `call fib`**（⑤）：和汇编里两次 `CALL FIB` 一模一样。**递归在机器层面就是"自己 CALL 自己"**。
3. **进位传递**（⑦）。GCC 先用 ADD 加低 64 位，再用 ADC 加高 64 位。8086 版从清零 CF 开始，循环五次处理 16 位字。
4. **数组寻址**（④）。C 版每项占 16 字节，左移 4 位就得到偏移。汇编版每项占 10 字节，用 MUL 计算偏移。
5. **递归深度**。C 版的栈帧大小随编译器和优化选项变化。8086 版则可以根据 CALL 和 PUSH 精确统计 FIB 使用的字节数。

---

### C 目标文件反汇编与注释

在 Windows 下使用 TDM-GCC 10.3.0（x86-64）。`-S` 生成可读的汇编源文件，`objdump` 从目标文件中读取指令字节。以下命令在本次作业目录执行。

```text
gcc -O0 -Wall -fno-asynchronous-unwind-tables -S -masm=intel hw5.c -o hw5.s
gcc -O0 -Wall -fno-asynchronous-unwind-tables -c hw5.c -o hw5.o
objdump -dr -M intel hw5.o
gcc hw5.o -o hw5c.exe
```

节选中左侧是 .text 内的十六进制偏移，随后是机器码、指令和注释。外部引用由链接器完成重定位。

```text
  ab  83 7d 10 01            cmp DWORD PTR [rbp+0x10],0x1        ; 测试 n 与 1 的关系
  e6  48 c1 e0 04            shl rax,0x4                         ; memo 每项占 16 字节
 10b  e8 8c ff ff ff         call 9c <fib>                       ; 递归计算 F(n−1)
 110  0f 29 44 24 30         movaps XMMWORD PTR [rsp+0x30],xmm0  ; 暂存第一次递归的返回值
 11d  e8 7a ff ff ff         call 9c <fib>                       ; 递归计算 F(n−2)
 131  48 03 44 24 30         add rax,QWORD PTR [rsp+0x30]        ; 低 64 位相加
 136  48 13 54 24 38         adc rdx,QWORD PTR [rsp+0x38]        ; 高 64 位带进位相加
```

---

## 八、调试过程

### 8.1 观察第一次跨字进位

用 n=24 和 25 比较，`F(25) = 46368 + 28657 = 75025`，拆成两个字是 0001H 和 2511H。只看低字会得到 9489。检查 ADC 后的 CF 时，要一直跟到下一轮 ADC。中间即使只用 `ADD SI,2` 移动指针，也会覆盖进位。

### 8.2 检查长除法

在 N2 观察 DX，最高字之前 DX 为零，后面四次 DIV 则要带入上一步的余数。用 n=48、94、100 检查跨越 32 位和 64 位时的输出，并核对末尾的零和各位顺序。

### 8.3 用栈用量交叉验证递归

n=100 时 `0800H − 04E0H = 0320H`，换算为 800 字节。调用次数是 199，最大同时存在的栈帧是 100。看 SP 的变化就能分清这两个量。

## 九、学习心得

这次最容易忽略的是两种相反的处理顺序。多字加法从低字开始，把进位传给高字。长除法从高字开始，把余数传给低字。它们都要让上一轮的结果活到下一轮，只是一个保存在 CF，另一个保存在 DX。

记忆表把重复计算省掉了，第一次递归下降时仍然会同时保留 n 层栈帧。把每层的 8 字节和 DEBUG 里看到的 SP 对起来后，我才清楚为什么要分别估算计算次数和栈空间。
