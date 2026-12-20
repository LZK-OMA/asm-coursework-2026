# 作业三：求和

## 一、题目要求

![作业三要求](hw3.png)

## 二、文件清单

| 文件 | 说明 |
|---|---|
| `hw3a.asm` / `hw3a.exe` | 结果放**寄存器** AX |
| `hw3b.asm` / `hw3b.exe` | 结果放**数据段** `SUM` 单元 |
| `hw3c.asm` / `hw3c.exe` | 栈上累加，使用 `SS:[BP]` |
| `hw3in.asm` / `hw3in.exe` | 输入 n（1~100）再求和输出 |
| `hw3.c` / `sumc.exe` / `hw3.s` | Windows C 源码、GCC 编译的可执行文件及汇编输出（独立命名，避免与 DOS 版 `hw3c.exe` 重名） |
| `README.md` | 本文档 |

运行结果（三个版本都一样）：

```
C:\WORK\HW\HW3>hw3a
5050
```

---

## 三、先看数据范围：为什么必须用 16 位寄存器

`1+2+…+100 = 100×101/2 = 5050`。

| 寄存器宽度 | 能表示的最大无符号数 | 5050 放得下吗 |
|---|---|---|
| 8 位（AL） | 255 | **放不下** |
| 16 位（AX） | 65535 | 放得下 |

我做了个实验，把累加器换成 `AL`：

```asm
START:  XOR AX, AX
        MOV CX, 100
L1:     ADD AL, CL          ; 只加低 8 位
        LOOP L1
        XOR AH, AH
        CALL PRINT
```

输出是：

```
186
```

因为 `5050 = 19×256 + 186`，8 位寄存器只保留低 8 位，高位的 19 被丢掉了。**这就是"结果的数据表示范围"**——累加之前先估计最大值，`n(n+1)/2` 在 n=100 时是 5050，必须用字（word），不能用字节。

（顺带一提：5050 = `13BAH`，一共 13 个二进制位。）

---

## 四、结果放在三个不同位置

### 4.1 放寄存器（`hw3a.asm`）

```asm
START:  XOR AX, AX              ; AX 做累加器
        MOV CX, 100
L1:     ADD AX, CX
        LOOP L1
        CALL PRINT              ; 直接输出 AX
```

最自然、最快，因为结果本来就在寄存器里，不用访存。

### 4.2 放数据段（`hw3b.asm`）

```asm
        MOV CX, 100
L1:     ADD SUM, CX             ; 直接累加到数据段的字单元
        LOOP L1

        MOV AX, SUM             ; 再从内存里读出来输出
        CALL PRINT
```

`SUM DW 0` 定义在数据段。每轮直接读写 SUM，循环结束后用 AX 传给 PRINT。可在 `CALL PRINT` 前查看 DS:0000，两个字节依次是 BA、13。

### 4.3 放栈（`hw3c.asm`）

```asm
START:  PUSH BP
        XOR AX, AX
        PUSH AX                 ; 在栈上分配一个初值为 0 的字
        MOV BP, SP              ; [BP] 默认使用 SS
        MOV CX, 100
L1:     ADD WORD PTR [BP], CX   ; 直接累加到栈上的字
        LOOP L1
        POP AX                  ; 取出最终结果
        POP BP
        CALL PRINT
```

先压入旧 BP 和初值 0，再用 BP 指向栈顶。8086 可以用 BP 间接寻址，默认段为 SS。循环中 `[BP]` 就是部分和，最后用两次 POP 取结果并恢复 BP。

### 4.4 三种位置对比

| 位置 | 访问速度 | 生存期 | 典型用途 |
|---|---|---|---|
| 寄存器 AX | 最快（CPU 内部） | 到被别的指令覆盖为止 | 循环里的累加、计数 |
| 数据段 SUM | 慢（要访存） | 整个程序运行期间 | 全局结果、要多次使用的数据 |
| 栈 | 慢（要访存） | 从 PUSH 到 POP | 过程调用时保护现场、传参 |

---

## 五、十进制输出：除 10 取余 + 栈

屏幕上只能显示 ASCII 字符，`5050` 这个数在内存里是 `13BAH`，必须自己转成 `'5' '0' '5' '0'`：

```asm
PRINT:  MOV CX, 0               ; CX = 位数
        MOV BX, 10
P1:     XOR DX, DX              ; DIV 用的是 DX:AX，高 16 位必须先清零
        DIV BX                  ; AX = 商，DX = 余数
        PUSH DX                 ; 余数（一位数字）入栈
        INC CX
        CMP AX, 0
        JNE P1
P2:     POP DX                  ; 后进先出，正好先取出最高位
        ADD DL, '0'
        MOV AH, 02H
        INT 21H
        LOOP P2
```

以 5050 为例：

| 轮次 | AX（商） | DX（余数） | 入栈 |
|---|---|---|---|
| 1 | 505 | 0 | 0 |
| 2 | 50 | 5 | 5 |
| 3 | 5 | 0 | 0 |
| 4 | 0 | 5 | 5 |

栈里从底到顶是 `0 5 0 5`，出栈顺序就是 `5 0 5 0`——**正好是高位在前**。这就是为什么用栈：除法得到的余数是"低位先出"，而输出要"高位先出"，栈的后进先出刚好把顺序倒过来。

这里每轮要除的是 AX 中的 16 位商，所以需要把 DX 清零。如果除数是 10，上一轮的余数一定小于 10，保留它会改变被除数，却不会仅因该余数产生商溢出。

---

## 六、输入 1~100 的任意一个数

### 6.1 选哪个输入功能

常用的 INT 21H 键盘输入功能如下。

| 功能号 | 作用 | 特点 |
|---|---|---|
| `01H` | 读一个字符并**回显** | 逐字符读，Ctrl-C 可中断 |
| `07H` / `08H` | 读一个字符**不回显** | 适合读密码 |
| `0AH` | 读一整行到缓冲区 | 有缓冲区格式，自动处理退格 |

我用的是 **01H**：逐字符读，遇到回车（`0DH`）结束，边读边算数值：

```asm
        XOR BX, BX              ; BX = 已经读到的数值
        XOR DI, DI              ; DI = 已经读到的位数

RD:     MOV AH, 01H             ; 01H：读一个字符并回显
        INT 21H
        CMP AL, 0DH             ; 回车表示输入结束
        JE  RDD
        CMP AL, '0'
        JB  SKIP
        CMP AL, '9'
        JA  SKIP
        SUB AL, '0'
        MOV CL, AL
        XOR CH, CH
        MOV AX, BX
        MOV SI, 10
        MUL SI                  ; DX:AX = BX * 10
        ADD AX, CX              ; 加上这一位
        MOV BX, AX
        INC DI
        CMP DI, 3               ; 1~100 最多 3 位
        JA  SKIP
        JMP RD

SKIP:   MOV AH, 01H             ; 读完错误行，避免残留字符进入命令行
        INT 21H
        CMP AL, 0DH
        JNE SKIP
        XOR BX, BX              ; 交给范围检查处理
```

非数字或第 4 位会进入 SKIP，读到回车后将数值置零。空行、0 和大于 100 的值都走 BAD，返回码为 1。

例如输入 `100`：

| 读到 | 这一位的值 | BX 变化 |
|---|---|---|
| `'1'` | 1 | 0×10+1 = 1 |
| `'0'` | 0 | 1×10+0 = 10 |
| `'0'` | 0 | 10×10+0 = 100 |

每读到一位就执行 `value = value*10 + digit`。汇编版只接收最多三位数字。C 版的 `scanf("%d")` 按整数格式读取，允许前导空白和符号，也可能只读出数字前缀。

### 6.2 运行结果

```
C:\WORK\HW\HW3>hw3in
n (1-100): 100
5050

C:\WORK\HW\HW3>hw3in
n (1-100): 7
28

C:\WORK\HW\HW3>hw3in
n (1-100): 200
bad input, need 1-100.
```

（输入 7 得 1+2+…+7 = 28；输入 200 超出范围，走错误分支。）

---

## 七、C 语言实现

```c
#include <stdio.h>

int main(void)
{
    int i, n, sum;

    sum = 0;
    for (i = 1; i <= 100; i++)
        sum += i;
    printf("%d\n", sum);

    printf("n (1-100): ");
    if (scanf("%d", &n) != 1)
        return 1;
    if (n < 1 || n > 100) {
        printf("bad input\n");
        return 1;
    }
    sum = 0;
    for (i = 1; i <= n; i++)
        sum += i;
    printf("%d\n", sum);
    return 0;
}
```

在 Windows 下编译 C 版时用 `sumc.exe`，保留 DOS 栈版 `hw3c.exe`。输入 100 时的预期结果如下。

```
> gcc -O0 -Wall -o sumc.exe hw3.c
> sumc.exe
5050
n (1-100): 100
5050
```

### GCC 生成的汇编代码（节选 main）

```asm
main:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48                 ; ① 开栈帧，局部变量都在栈上
	call	__main

	mov	DWORD PTR -8[rbp], 0    ; ② sum = 0      （-8 是 sum）
	mov	DWORD PTR -4[rbp], 1    ;    i = 1        （-4 是 i）
	jmp	.L6                     ;    先判断后循环

.L7:                                    ; 循环体
	mov	eax, DWORD PTR -4[rbp]  ; ③ eax = i
	add	DWORD PTR -8[rbp], eax  ;    sum += i   ← 一条指令直接"内存 += 寄存器"
	add	DWORD PTR -4[rbp], 1    ;    i++
.L6:                                    ; 循环条件
	cmp	DWORD PTR -4[rbp], 100
	jle	.L7
	mov	eax, DWORD PTR -8[rbp]  ; ④ 取 sum 作为 printf 的参数
	mov	edx, eax
	lea	rcx, .LC0[rip]          ;    "%d\n"
	call	printf

	lea	rcx, .LC1[rip]          ; ⑤ printf("n (1-100): ")
	call	printf
	lea	rax, -12[rbp]           ; ⑥ n 的地址（-12 是 n）
	mov	rdx, rax
	lea	rcx, .LC2[rip]          ;    "%d"
	call	scanf
	cmp	eax, 1
	je	.L8
	mov	eax, 1
	jmp	.L14

.L8:                                    ; ⑦ 范围检查 n<1 || n>100
	mov	eax, DWORD PTR -12[rbp]
	test	eax, eax
	jle	.L10
	mov	eax, DWORD PTR -12[rbp]
	cmp	eax, 100
	jle	.L11
.L10:	lea	rcx, .LC3[rip]          ;    "bad input\n"
	call	printf
	mov	eax, 1
	jmp	.L14

.L11:                                   ; ⑧ 第二个求和循环
	mov	DWORD PTR -8[rbp], 0
	mov	DWORD PTR -4[rbp], 1
	jmp	.L12
.L13:	mov	eax, DWORD PTR -4[rbp]
	add	DWORD PTR -8[rbp], eax
	add	DWORD PTR -4[rbp], 1
.L12:	mov	eax, DWORD PTR -12[rbp] ;    上限换成 n
	cmp	DWORD PTR -4[rbp], eax
	jle	.L13
	...
.L14:	leave
	ret
```

注释说明：

1. **三个局部变量全在栈上**（②⑥）：`i` 在 `-4[rbp]`、`sum` 在 `-8[rbp]`、`n` 在 `-12[rbp]`。而我们写汇编时是"`i` 用 CX、`sum` 用 AX、`n` 用 BX"——**C 由编译器分配，汇编由人分配**。
2. **`sum += i` 是"取 i → 加到内存"**（③）：两条指令。汇编里 `ADD AX, CX` 一条就完，因为两个操作数都在寄存器里。
3. **循环是"先判断后执行"**（③→`.L6`）：`jmp .L6` 先跳到 `cmp/jle`，条件成立才进循环体。所以 C 的 `for` 在 `i<=100` 一开始就不成立时，循环体一次也不执行；而汇编的 `LOOP` 是"先执行后判断"，CX=0 时会跑 65536 次。
4. **函数参数**（④⑤⑥）。Win64 下格式串地址放在 RCX，打印整数用 EDX，读取整数则用 RDX 传入 n 的地址。
5. **范围检查**（⑦）。n≤0 时跳到 .L10 报错，正数再与 100 比较，n≤100 才进入 .L11。汇编版按无符号数用 JB 和 JA 检查边界。

---

### C 目标文件反汇编与注释

在 Windows 下使用 TDM-GCC 10.3.0（x86-64）。`-S` 生成可读的汇编源文件，`objdump` 从目标文件中读取指令字节。以下命令在本次作业目录执行。

```text
gcc -O0 -Wall -fno-asynchronous-unwind-tables -S -masm=intel hw3.c -o hw3.s
gcc -O0 -Wall -fno-asynchronous-unwind-tables -c hw3.c -o hw3.o
objdump -dr -M intel hw3.o
gcc hw3.o -o sumc.exe
```

节选中左侧是 .text 内的十六进制偏移，随后是机器码、指令和注释。外部引用由链接器完成重定位。

```text
  b9  8b 45 fc               mov eax,DWORD PTR [rbp-0x4]         ; 取 i
  bc  01 45 f8               add DWORD PTR [rbp-0x8],eax         ; sum += i
  bf  83 45 fc 01            add DWORD PTR [rbp-0x4],0x1         ; i 加 1
  c3  83 7d fc 64            cmp DWORD PTR [rbp-0x4],0x64        ; 比较 i 与 100
  c7  7e f0                  jle b9 <main+0x1d>                  ; i≤100 时回到循环体
 13a  01 45 f8               add DWORD PTR [rbp-0x8],eax         ; 输入 n 后的第二个累加循环
 144  39 45 fc               cmp DWORD PTR [rbp-0x4],eax         ; 比较 i 与 n
 147  7e ee                  jle 137 <main+0x9b>                 ; i≤n 时继续累加
```

---

## 八、调试过程

### 8.1 用 8 位累加器，结果是 186

见第三节。写的时候图省事用了 `ADD AL, CL`，输出 186 而不是 5050。查了一下 `5050 - 19*256 = 186`，才反应过来是**高位被截断**。这件事让我以后写累加都先估一下最大值。

### 8.2 一开始用 0AH 读输入，换行不对

最初我用 `0AH`（读整行到缓冲区）读输入，程序是这样的：

```asm
        MOV DX, OFFSET BUF
        MOV AH, 0AH
        INT 21H
```

手动在 DOSBox 窗口里敲没问题，但用重定向输入（`runin` 工具喂文件）测试时，屏幕变成了：

```
5050-100): 100
```

也就是结果 `5050` 把提示语 `n (1` 覆盖掉了。原因是：`0AH` 回显输入时只回显了回车（`0DH`，光标回到行首）而**没有回显换行（`0AH`）**，于是紧接着输出的 `5050` 从第 0 列开始，把提示语盖掉了。

改成 `01H` 逐字符读、读完自己补一个 `CRLF` 之后，两种方式的行为就一致了。这算是"重定向输入"暴露出来的一个坑：**交互式看着正常的程序，输入一换来源就露馅**。

### 8.3 `DIV` 之前忘了清 DX

`PRINT` 过程里，第一版写的是：

```asm
P1:     DIV BX
```

例如把 5050 除以 10，先得到 505 余 0，再得到 50 余 5。第三轮要算 50÷10，若不清 DX，就会算成 (5×65536+50)÷10，商变成 32773，后续拆位也就错了。

**结论**。做 16 位数除以 16 位数时先把被除数零扩展到 DX:AX。对于真正的 32 位被除数，应保留高字。无符号字除法要求除数非零且 DX 小于除数。

### 8.4 `LOOP` 和 CX=0

如果 CX=0 时直接进入 S1，第一次 LOOP 会把它减到 FFFFH，循环体总共执行 65536 次。所以求和前要排除 n=0。逐个输入 1～100，结果均与 `n(n+1)/2` 相同。

---

## 九、学习心得

1. **"结果放哪里"不是随便选的**。寄存器最快但会被覆盖，数据段能长期保存但要访存，栈适合临时保护现场。作业四开始写过程调用后，这个区别会变得非常具体——过程里改了主过程要用的寄存器，就得靠 `PUSH`/`POP` 保命。

2. **十进制输出要处理顺序**。除以 10 先得到个位。作业三用栈反转顺序，工资表则用缓冲区从后往前读。

3. **`INT 21H` 的功能表要会查**。同样是读键盘，01H/07H/08H/0AH 的行为各不相同（回显与否、是否按行、有没有缓冲区）。选错了功能号，程序在交互环境下可能看着没问题，换个输入来源就出错——8.2 那次就是这么踩的。

4. **C 的反汇编让我看懂了编译器在干什么**。`sum += i` 在 C 里一行，编译出来是"取 i 到 eax、加到内存"；`printf("%d")` 一行，背后是几十条除法和输出指令。以前觉得 C 很"高级"，现在知道高级的东西最后都要落到 `ADD`、`DIV`、`INT` 这些指令上。
