# 作业四：乘法指令和过程调用

## 一、题目要求

![作业四要求（一）](hw4-1.jpg)

![作业四要求（二）](hw4-2.jpg)

## 二、文件清单

| 文件 | 说明 |
|---|---|
| `hw4a.asm` / `hw4a.exe` | 输出九九乘法表（含过程调用） |
| `hw4b.asm` / `hw4b.exe` | 九九乘法表纠错 |
| `hw4.c` / `hw4c.exe` / `hw4.s` | C 源码、GCC 编译的可执行文件及汇编输出 |
| `README.md` | 本文档 |

---

## 三、第一部分：输出九九乘法表

### 3.1 双重循环的结构

观察输出规律：第 9 行有 9 个式子，第 8 行有 8 个，……，第 1 行 1 个。所以

- **外层** i 从 9 递减到 1；
- **内层** j 从 1 递增到 i（不是到 9）。

```asm
        MOV SI, 9               ; 外层 i
ROW:    MOV CX, 1               ; 内层 j
COL:    ...
        INC CX
        CMP CX, SI
        JBE COL                 ; j <= i 就继续
        ... 换行 ...
        DEC SI
        JNZ ROW
```

这里外层用 SI、内层用 CX，就不用像作业二那样 `PUSH`/`POP` 保护计数了——**换寄存器是最省事的"保存恢复"**。

### 3.2 乘法指令 `MUL`

```asm
        MOV AX, SI
        MUL CX                  ; DX:AX = AX * CX
```

`MUL` 是**无符号乘法**，规则是：

| 操作数位数 | 被乘数 | 结果 |
|---|---|---|
| 8 位 | AL | AX（16 位） |
| 16 位 | AX | **DX:AX**（32 位） |

所以 16 位乘法**结果在 DX:AX 里**，不是只在 AX 里。九九乘法表最大 9×9=81，DX 一定是 0，但习惯上要知道"乘法结果会占用两个寄存器"。作业八算人均收入时（几百万除以几万）就得特别小心这个。

如果是有符号乘法要用 `IMUL`，两者的机器码不同（`F7 /4` vs `F7 /5`）。

### 3.3 过程调用：`CALL` 和 `RET`

```asm
        MOV AX, SI
        CALL PNUM               ; 调用：把返回地址压栈，跳到 PNUM
        ...
PNUM:   PUSH AX                 ; 过程体
        ...
        RET                     ; 返回：从栈里弹出返回地址，跳回去
```

`CALL` 干了两件事：**把下一条指令的地址（返回地址）压入栈**，然后跳到过程入口。`RET` 就一件事：**从栈里弹出返回地址，跳回去**。所以 `CALL`/`RET` 必须配对，中间用到的栈空间也必须平衡，否则 `RET` 弹出来的就不是返回地址，程序直接飞掉。

### 3.4 寄存器为什么要保存和恢复

`PNUM` 内部要用到 AX（要输出的数）、BX（除数 10）、CX（位数）、DX（余数）。而主过程正拿它们当：

| 寄存器 | 主过程用途 | PNUM 内部用途 |
|---|---|---|
| AX | 乘积 | 被除数/商 |
| BX | —— | 除数 10 |
| CX | **内层计数 j** | 位数计数 |
| DX | —— | 余数 |

主程序用 CX 保存 j，PNUM 用 CX 统计位数，最后的输出循环把 CX 减到 0。如果不恢复，主程序的 INC CX 每轮都会从 0 加到 1。

所以过程的标准开头结尾是：

```asm
PNUM:   PUSH AX                 ; 进入过程：保护现场
        PUSH BX
        PUSH CX
        PUSH DX
        ...                     ; 过程体，随便用
        POP DX                  ; 退出过程：恢复现场（顺序与 PUSH 相反！）
        POP CX
        POP BX
        POP AX
        RET
```

**POP 的顺序必须和 PUSH 完全相反**，因为栈是后进先出。

### 3.5 运行结果

```
C:\WORK\HW\HW4>hw4a
The 9mul9 table:
9*1=9   9*2=18  9*3=27  9*4=36  9*5=45  9*6=54  9*7=63  9*8=72  9*9=81
8*1=8   8*2=16  8*3=24  8*4=32  8*5=40  8*6=48  8*7=56  8*8=64
7*1=7   7*2=14  7*3=21  7*4=28  7*5=35  7*6=42  7*7=49
6*1=6   6*2=12  6*3=18  6*4=24  6*5=30  6*6=36
5*1=5   5*2=10  5*3=15  5*4=20  5*5=25
4*1=4   4*2=8   4*3=12  4*4=16
3*1=3   3*2=6   3*3=9
2*1=2   2*2=4
1*1=1
```

用 `09H`（制表符）对齐：DOS 的制表位是每 8 列一个，所以"9*1=9"（5 字符）后面补到第 8 列，"9*2=18"（6 字符）后面补到第 16 列，正好对齐。

---

## 四、第二部分：九九乘法表纠错

### 4.1 数据段

```asm
TABLE   DB  7,  2,  3,  4,  5,  6,  7,  8,  9
        DB  2,  4,  7,  8, 10, 12, 14, 16, 18
        DB  3,  6,  9, 12, 15, 18, 21, 24, 27
        DB  4,  8, 12, 16,  7, 24, 28, 32, 36
        DB  5, 10, 15, 20, 25, 30, 35, 40, 45
        DB  6, 12, 18, 24, 30,  7, 42, 48, 54
        DB  7, 14, 21, 28, 35, 42, 49, 56, 63
        DB  8, 16, 24, 32, 40, 48, 56,  7, 72
        DB  9, 18, 27, 36, 45, 54, 63, 72, 81
```

9 行 × 9 列 = 81 个字节，**按行存放**（第 1 行 9 个，然后第 2 行 9 个……）。所以第 i 行第 j 列（都从 1 开始）在内存里的位置是：

```
地址 = TABLE + (i-1)*9 + (j-1)
```

### 4.2 寻址方式：基址 + 变址

```asm
        XOR BX, BX              ; BX = 行偏移：0, 9, 18, ... 72
        MOV DI, 1               ; DI = 行号 i
ROW:    XOR SI, SI              ; SI = 列偏移：0..8
        MOV BP, 1               ; BP = 列号 j
COL:    MOV AL, TABLE[BX+SI]    ; ← 基址变址寻址
        ...
        ADD BX, 9               ; 换行：行偏移加 9
```

`TABLE[BX+SI]` 是 **基址变址寻址**，物理地址 = `DS × 16 + (TABLE 的偏移 + BX + SI)`。用 BX 存"行偏移"（每次 +9）、SI 存"列偏移"（每次 +1），就不用每格都去乘 9——**乘法在 8086 上很贵，能挪到循环外就挪出去**。

### 4.3 比较和输出

```asm
        MOV AL, TABLE[BX+SI]
        XOR AH, AH
        PUSH AX                 ; 表里的值先存起来
        MOV AX, DI
        MUL BP                  ; AX = i*j  （正确值）
        POP DX                  ; DX = 表里的值
        CMP AX, DX
        JE  NEXT                ; 相等就是对的
        ... 输出 "i j error" ...
```

注意 `MUL` 会覆盖 AX，所以表里的值要先用 `PUSH` 存起来（也可以放别的寄存器，这里顺便复习一下栈）。

### 4.4 运行结果

```
C:\WORK\HW\HW4>hw4b
x y
1 1     error
2 3     error
4 5     error
6 6     error
8 8     error
accomplish!
```

5 处错误分别是：

| 位置 | 表里是 | 应该是 |
|---|---|---|
| 1 行 1 列 | 7 | 1 |
| 2 行 3 列 | 7 | 6 |
| 4 行 5 列 | 7 | 20 |
| 6 行 6 列 | 7 | 36 |
| 8 行 8 列 | 7 | 64 |

**规律：错误值全被改成了 7**，而且都落在对角线附近——出题人显然是用"把某格改成 7"的方式造的错误。

---

## 五、C 语言实现与反汇编

```c
/* 全局表：放在 .data 段 */
unsigned char g_tab[9][9] = { ... };

void show(void)                     /* 输出乘法表 */
{
    int i, j;
    printf("The 9mul9 table:\n");
    for (i = 9; i >= 1; i--) {
        for (j = 1; j <= i; j++)
            printf("%d*%d=%d\t", i, j, i * j);
        printf("\n");
    }
}

void check(void)                    /* 纠错 */
{
    /* 局部表：放在栈上 */
    unsigned char l_tab[9][9] = { ... };
    int i, j, same = 1;
    ...
}
```

### 5.1 `show()` 的 GCC 汇编输出

```asm
show:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48
	lea	rcx, .LC0[rip]          ; ① 取字符串地址（RIP 相对）
	call	printf
	mov	DWORD PTR -4[rbp], 9    ;    i = 9
	jmp	.L4
.L7:                                    ; 外层循环体
	mov	DWORD PTR -8[rbp], 1    ;    j = 1
	jmp	.L5
.L6:                                    ; 内层循环体
	mov	eax, DWORD PTR -4[rbp]  ; ② eax = i
	imul	eax, DWORD PTR -8[rbp]  ;    eax = i * j
	mov	ecx, eax                ;    暂存乘积，稍后送入 R9D
	mov	edx, DWORD PTR -8[rbp]  ;    暂存 j，稍后送入 R8D
	mov	eax, DWORD PTR -4[rbp]  ;    暂存 i，稍后送入 EDX
	mov	r9d, ecx
	mov	r8d, edx
	mov	edx, eax
	lea	rcx, .LC1[rip]          ;    "%d*%d=%d\t"
	call	printf
	add	DWORD PTR -8[rbp], 1    ;    j++
.L5:
	mov	eax, DWORD PTR -8[rbp]
	cmp	eax, DWORD PTR -4[rbp]  ; ③ j <= i ?
	jle	.L6
	...
	sub	DWORD PTR -4[rbp], 1    ;    i--
.L4:
	cmp	DWORD PTR -4[rbp], 0
	jg	.L7                     ;    i > 0 继续
```

注释：

1. **参数用 `rcx/rdx/r8/r9` 传**（Win64 调用约定），所以 `printf` 的四个参数要挨个往这四个寄存器里搬。
2. **`imul` 一条指令算出 i*j**。我们写汇编时用 `MUL`（无符号），编译器看到 `int` 是有符号的，就用 `IMUL`。两者结果一样，机器码不同。
3. **判断 `j <= i`**。先将 j 装入 EAX，再执行 `cmp eax, DWORD PTR -4[rbp]`，比较寄存器与内存。普通 CMP 不能同时使用两个内存操作数。

### 5.2 全局表 vs 局部表（本题重点）

**全局表 `g_tab`**：编译器把它放进 `.data` 段，访问时用 **RIP 相对寻址**：

```asm
	mov	eax, DWORD PTR -8[rbp]  ; j
	movsx	rcx, eax
	mov	eax, DWORD PTR -4[rbp]  ; i
	movsx	rdx, eax
	mov	rax, rdx
	sal	rax, 3                  ; ④ i * 8
	add	rax, rdx                ;    i * 8 + i = i * 9
	lea	rdx, [rax+rcx]          ;    i*9 + j
	lea	rax, g_tab[rip]         ; ⑤ 取 g_tab 的地址
	add	rax, rdx                ;    算出 &g_tab[i][j]
	movzx	eax, BYTE PTR [rax]     ;    取这一格的值
```

**局部表 `l_tab`**：分配在栈上，而且**初值直接编进了指令里**：

```asm
check:
	push	rbp
	mov	rbp, rsp
	add	rsp, -128               ; ⑥ 一次开 128 字节栈空间
	movabs	rax, 578437695752307207 ; ⑦ 8 个字节的初值打包成一个 64 位立即数
	mov	QWORD PTR -96[rbp], rax ;    一次写 8 个字节
	mov	BYTE PTR -88[rbp], 9
	movabs	rax, 1156875391504679938
	mov	QWORD PTR -87[rbp], rax
	...
```

**两者的区别**：

| | 全局 `g_tab` | 局部 `l_tab` |
|---|---|---|
| 存放位置 | `.data` 数据段 | 当前栈帧（`add rsp,-128`） |
| 初值在哪 | 在数据段里，程序加载时就在 | **在指令里**（`movabs` 的立即数） |
| 访问方式 | `lea rax, g_tab[rip]` + 偏移 | `[rbp-96]` 这类栈帧偏移 |
| 生存期 | 整个程序 | 函数返回就没了 |
| 每次调用开销 | 0（加载时已就绪） | 每次进函数都要重新写一遍 81 个字节 |
| 多次调用 | 共用一份，只读访问不产生写冲突 | 每次调用独立分配 |

本次关闭优化后，局部数组的 81 个字节由指令写入栈中。全局数组只初始化一次，若在函数中修改它，后一次调用就会读到前一次留下的值。

### 5.3 `i*9` 是怎么变成 `sal + add` 的

```asm
	sal	rax, 3          ; i * 8
	add	rax, rdx        ; i * 8 + i = i * 9
```

这里的 `sal` 加 `add` 在 x86-64 上实现 i×9。8086 版沿行扫描，每换一行用 `ADD BX,9` 更新行首偏移，两种写法都避免了逐格做乘 9 的运算。

---

### C 目标文件反汇编与注释

在 Windows 下使用 TDM-GCC 10.3.0（x86-64）。`-S` 生成可读的汇编源文件，`objdump` 从目标文件中读取指令字节。以下命令在本次作业目录执行。

```text
gcc -O0 -Wall -fno-asynchronous-unwind-tables -S -masm=intel hw4.c -o hw4.s
gcc -O0 -Wall -fno-asynchronous-unwind-tables -c hw4.c -o hw4.o
objdump -dr -M intel hw4.o
gcc hw4.o -o hw4c.exe
```

节选中左侧是 .text 内的十六进制偏移，随后是机器码、指令和注释。外部引用由链接器完成重定位。

```text
  77  0f af 45 f8            imul eax,DWORD PTR [rbp-0x8]        ; show 中计算 i*j
  cf  48 89 45 a0            mov QWORD PTR [rbp-0x60],rax        ; check 中写入局部表第一行的前 8 字节
 19b  48 c1 e0 03            shl rax,0x3                         ; 行下标乘 8
 19f  48 01 d0               add rax,rdx                         ; 再加 i 得 9*i
 1a2  48 8d 14 08            lea rdx,[rax+rcx*1]                 ; 加上列下标 j
 1a6  48 8d 05 00 00 00 00   lea rax,[rip+0x0]                   ; 全局表首址，链接器修正 .data 引用
 1ad  48 01 d0               add rax,rdx                         ; 加上元素偏移
 1b0  0f b6 00               movzx eax,BYTE PTR [rax]            ; 无符号读取一个表项
 1c2  0f af c1               imul eax,ecx                        ; 计算 (i+1)*(j+1)
 1c5  39 c2                  cmp edx,eax                         ; 比较表中值与乘积
```

---

## 六、调试过程

### 6.1 `TITLE` 是 MASM 的保留字

我一开始把表头字符串的标号写成 `TITLE`：

```asm
DATA    SEGMENT
TITLE   DB 'The 9mul9 table:', 0DH, 0AH, '$'
DATA    ENDS
```

汇编报错：

```
hw4a.asm(22): error A2009: Symbol not defined: TITLE
```

`TITLE` 是 MASM 的**伪指令**（用来给列表文件加标题），不能当标号用。改成 `MSG1` 就好了。

**教训**：`TITLE`、`END`、`SEGMENT`、`ASSUME`、`BYTE`、`WORD`、`PTR` 这些都是保留字，标号要避开。

### 6.2 文件带 BOM，MASM 报 A4001

我用脚本改源文件时不小心存成了"带 BOM 的 UTF-8"，文件开头多了三个字节 `EF BB BF`。MASM 把它们当成了指令的一部分：

```
hw4a.asm(1): warning A4001: Extra characters on line
```

BOM 可能干扰老版本 MASM 对第一行的解析。源码用无 BOM 的 UTF-8 保存，中文只写在注释里。

**结论**：`.asm` 源文件必须存成 **ANSI 或 无 BOM 的 UTF-8**。

### 6.3 过程不保护 CX，程序死循环

我把 `PNUM` 里的 `PUSH CX` / `POP CX` 去掉试了一下，程序一跑就**停不下来**，DOSBox 只能强制关掉。

PNUM 输出结束时 CX=0。若不恢复它，输出 i 之后 j 就会被清零，后面取到的列号和乘积都是 0，最后 INC CX 又得到 1，于是一直留在第一行。

要保护的是调用后还需要、且会被过程改写的值。这里 PNUM 用到 CX，主程序还要靠它继续循环，所以用一对 PUSH CX 和 POP CX 保存与恢复。

### 6.4 `MUL` 之后 DX 被改掉了

`hw4b` 中 `MUL BP` 把积写到 DX:AX，原先暂存在 DX 的表值就会丢失。本题乘积不超过 81，DX 恒为 0。先把表值压栈，乘法后 POP 到 DX，就能正确比较。

8086 的字乘除法会使用 DX 和 AX。字节乘除法只使用 AX，其中字节除法的商在 AL，余数在 AH。

---

## 七、学习心得

1. **`CALL`/`RET` 的本质就是"压返回地址 / 弹返回地址"**。理解这一点之后，`RET` 弹出错误地址导致程序飞掉、`PUSH` 和 `POP` 不配对导致 `RET` 跑到别处，这些 bug 就都能想明白了。

2. **"保存和恢复"不是形式主义**。以前写过程觉得 PUSH/POP 一堆很啰嗦，6.3 那个死循环让我彻底服气：少写一对 `PUSH CX`/`POP CX`，程序就永远出不来。判断要不要保存的标准就一句话——**调用者之后还要不要用**。

3. **`MUL` 的结果在 DX:AX**，这个细节在九九乘法表里看不出来（结果最大 81），但在作业八里"总收入除以雇员数"时会非常关键，因为那是 32 位除以 16 位。

4. **数据放全局还是局部，编译出来的代码完全不一样**。全局表在 `.data` 里等着你，局部表每次进函数都要把初值一条条写进栈。以前写 C 从不关心变量定义在哪，现在知道这直接决定了程序的大小和速度。

5. **数组下标和地址有关**。连续扫描时，我可以直接维护当前行首的偏移。用 `TABLE[BX+SI]` 时，只需确认 BX 每行加 9，SI 每行从 0 开始。
