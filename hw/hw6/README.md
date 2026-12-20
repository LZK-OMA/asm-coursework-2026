# 作业六：输出日历

## 一、题目要求

![作业六要求](hw6.png)

## 二、文件清单

| 文件 | 说明 |
|---|---|
| `hw6.asm` / `hw6.exe` | 汇编实现（两个代码段、三种传参） |
| `hw6.lst` | MASM 列表文件（含每一条指令的机器码） |
| `hw6.c` / `hw6c.exe` / `hw6.s` | C 源码、GCC 编译的可执行文件及汇编输出 |
| `README.md` | 本文档 |

---

## 三、程序结构：两个代码段

```
STACK1  段   —— 512 字栈空间
DATA    段   —— 提示串、月份名表、每月天数表、各变量
CODE2   段   —— 所有"干活"的过程
CODE1   段   —— 主程序 START + 输入过程 READNUM
```

`CODE2` 里的过程：

| 过程 | 类型 | 作用 |
|---|---|---|
| `ISLEAP` | NEAR | 判断闰年（AX=年 → AX=1/0） |
| `DAYSIN` | NEAR | 求某年某月天数（AX=年, DX=月 → AX=天数） |
| `WKCORE` | NEAR | 核心：算某年某月 1 号是星期几 |
| `WK1` | **FAR** | 寄存器传参 → 调 WKCORE |
| `WK2` | **FAR** | 数据段传参 → 调 WKCORE |
| `WK3` | **FAR** | 栈传参 → 调 WKCORE |
| `PNUM16` | NEAR | 输出 AX 的十进制 |
| `PNUM2` | NEAR | 输出 AX，宽度 2（右对齐） |
| `PRTTEST` | **FAR** | 打印三种传参方式的结果 |
| `PRTCAL` | **FAR** | 打印整张月历 |

`CODE1` 里的过程：

| 过程 | 类型 | 作用 |
|---|---|---|
| `READNUM` | NEAR | BP 为位数上限，AX 返回数值，空行、超长或含非数字时返回 0 |
| `START` | —— | 主流程：输入 → 校验 → 三种方式算星期 → 打印 |

**跨段调用必须用 FAR 过程**，因为 `CODE1` 和 `CODE2` 是两个不同的段，调用时 CS 要跟着变。

---

## 四、日期算法

### 4.1 闰年

```asm
ISLEAP  PROC NEAR
        MOV  CX, AX             ; CX = 年
        MOV  BX, 400
        XOR  DX, DX
        DIV  BX
        CMP  DX, 0
        JE   LEA1               ; 能被 400 整除 -> 闰年
        MOV  AX, CX
        MOV  BX, 100
        XOR  DX, DX
        DIV  BX
        CMP  DX, 0
        JE   LEA0               ; 能被 100 整除但不能被 400 整除 -> 平年
        MOV  AX, CX
        MOV  BX, 4
        XOR  DX, DX
        DIV  BX
        CMP  DX, 0
        JE   LEA1               ; 能被 4 整除 -> 闰年
LEA0:   XOR  AX, AX
        JMP  LEAD
LEA1:   MOV  AX, 1
LEAD:   ...
```

规则：**能被 4 整除且不能被 100 整除，或者能被 400 整除**。1900 年能被 100 整除但不能被 400 整除，是**平年**；2000 年能被 400 整除，是**闰年**。

判断整除时，被除数是 AX 里的年份，每次 DIV 之前清零 DX。这样可以避免把上一次除法的余数算进新的被除数。

### 4.2 每月天数

```asm
MTAB    DB 31,28,31,30,31,30,31,31,30,31,30,31
```

查表 + 闰年 2 月 +1。

### 4.3 星期几

利用一个已知的锚点：**1900 年 1 月 1 日是星期一**。

```
从 1900-01-01 到 (y,m,1) 的总天数 D
星期 = (D + 1) mod 7        ; 0=星期日, 1=星期一, ...
```

D=0 时得到星期一。到 2099 年 12 月，累计天数已超过 65535，直接存在 16 位 DI 中会回绕。由于 365 除以 7 余 1，平年只需累加 1，闰年累加 2。之后再加当年已经过的完整月份天数，最后统一模 7。DI 至多为 199×2+335=733，远小于 65535。

```asm
YLP:    CMP   SI, BX            ; 整年累加
        JAE   YDN
        MOV   AX, SI
        CALL  ISLEAP
        INC   DI                ; 平年贡献 1 天的星期偏移
        ADD   DI, AX            ; 闰年多一天
        INC   SI
        JMP   YLP
YDN:    MOV   SI, 1
MLP:    CMP   SI, CX            ; 整月累加
        JAE   MDN
        MOV   AX, BX
        MOV   DX, SI
        CALL  DAYSIN
        ADD   DI, AX
        INC   SI
        JMP   MLP
MDN:    MOV   AX, DI
        XOR   DX, DX
        MOV   BX, 7
        DIV   BX
        MOV   AX, DX
        INC   AX
        CMP   AX, 7
        JB    WKD
        SUB   AX, 7
```

---

## 五、三种参数传递方式

### 5.1 寄存器传参（`WK1`）

```asm
; 调用者
        MOV   BX, YR            ; 年放 BX
        MOV   CX, MO            ; 月放 CX
        CALL  WK1

; 过程
WK1     PROC FAR
        CALL  WKCORE
        RET
WK1     ENDP
```

**优点**。被调用者可以直接使用参数，不需要额外从内存取值。
**缺点**：寄存器个数有限（就那么几个），参数一多就不够用；而且寄存器被过程改掉后调用者容易踩坑。

### 5.2 数据段传参（`WK2`）

```asm
; 调用者（参数事先放进 YR / MO 两个变量）
        CALL  WK2

; 过程
WK2     PROC FAR
        PUSH  BX
        PUSH  CX
        MOV   BX, YR
        MOV   CX, MO
        CALL  WKCORE
        POP   CX
        POP   BX
        RET
WK2     ENDP
```

**优点**。用变量或数组保存大量数据，参数数量较少受通用寄存器个数限制。
**缺点**：每次都要访存，慢；而且是**全局变量**，递归或多任务时会互相覆盖。

### 5.3 栈传参（`WK3`）

```asm
; 调用者
        PUSH  MO                ; 先压后一个参数
        PUSH  YR                ; 再压前一个参数
        CALL  WK3

; 过程
WK3     PROC FAR
        PUSH  BP
        MOV   BP, SP
        PUSH  BX
        PUSH  CX
        MOV   BX, [BP+6]        ; 年
        MOV   CX, [BP+8]        ; 月
        CALL  WKCORE
        POP   CX
        POP   BX
        POP   BP
        RET   4                 ; 返回时顺便把 4 字节参数弹掉
WK3     ENDP
```

**栈帧布局**（远调用）：

```
高地址  ┌──────────┐
        │   月     │  [BP+8]
        │   年     │  [BP+6]
        │   CS     │  [BP+4]   ← 远调用比近调用多压了一个 CS
        │   返回IP │  [BP+2]
        │ 旧 BP    │  [BP]     ← BP 指向这里
低地址  └──────────┘  ← 刚执行 MOV BP,SP 时的栈顶
```

**近调用**时只压 IP，参数从 `[BP+4]` 开始；**远调用**多压一个 CS，所以参数从 `[BP+6]` 开始。这个差别很容易记错。

**优点**。参数可以分层保存，适合递归。这里 BP 负责定位本次调用的参数。
**缺点**。参数入栈和读取都要访问内存，调用双方还要约定由谁清理参数。

### 5.4 实测：三种方式结果一致

程序里把三种方式都跑了一遍，并把结果打出来：

```
param test (reg/data/stack): 0 0 0      ← 2026 年 11 月 1 日是星期日
param test (reg/data/stack): 2 2 2      ← 2000 年 2 月 1 日是星期二
param test (reg/data/stack): 1 1 1      ← 1900 年 1 月 1 日是星期一
```

三种方式算出来完全一致，说明传参都正确。

### 5.5 对比总结

| | 寄存器 | 数据段 | 栈 |
|---|---|---|---|
| 参数读取 | 直接取寄存器 | 访问指定内存 | 按 BP 偏移读栈 |
| 空间限制 | 可用寄存器数量 | 数据段容量 | 剩余栈空间 |
| 递归调用 | 可用，按需保存寄存器 | 共用变量需另存 | 每层参数独立 |
| 参数清理 | 无 | 无 | 本例由被调用者 RET 4 清理 |

| 典型用途 | 1~2 个简单参数 | 大块数据、全局配置 | 递归、参数多、可重入 |

---

## 六、段间调用：远调用到底做了什么

MASM 的列表文件（`hw6.lst`）里能直接看到机器码：

```
; CODE2 内部的近调用
 00A0  E8 005A R            CALL  WKCORE

; CODE1 调用 CODE2 的远调用
 0096  9A 00A0 ---- R       CALL  WK1
 009E  9A 00A4 ---- R       CALL  WK2
 00AE  9A 00B4 ---- R       CALL  WK3

```

| 指令 | 机器码 | 长度 | 说明 |
|---|---|---|---|
| 近调用 | `E8` + 16 位**相对位移** | 3 字节 | 只压 IP，CS 不变 |
| 远调用 | `9A` + 16 位**偏移** + 16 位**段** | 5 字节 | 压 CS 和 IP，CS 要变 |
| 近返回 | `C3` | 1 字节 | 弹 IP |
| 远返回 | `CB` | 1 字节 | 弹 IP 和 CS |
| WK3 远返回并清理参数 | `CA 04 00` | 3 字节 | 先弹 IP、CS，再跳过 4 字节参数，SP 共增加 8 |

**关键区别**：

- **近调用**只要"跳多远"（相对位移），因为还在同一个段里，CS 不变；
- 远调用包含目标偏移和段值。列表中的 `----` 需要链接和装载重定位。用 DEBUG 观察某次运行，`0096` 处为 `9A A0 00 8E 07`，目标是 `078E:00A0`。
- 列表中的 `E8 005A R` 显示的是待处理的目标偏移。链接后 `00A0` 处为 `E8 B7 FF`，位移是 `005AH − 00A3H = FFB7H`。`R` 不是指令字节。

运行时栈的变化：

```
近调用：  SP-2 → 压 IP
远调用：  SP-4 → 先压 CS，再压 IP
```

---

## 七、条件跳转的步长问题（-128~+127）

### 7.1 问题

8086 的**条件跳转指令只有 2 字节**：1 字节操作码 + 1 字节**有符号相对位移**，范围是 **-128~+127**。所以条件跳转最多只能跳过 127 个字节。

代码一长就会超。我做了个实验，让 `JE` 跳过 200 个 `NOP`：

```asm
START:  CMP AX, 0
        JE  FAR1
        DB  200 DUP(90H)
FAR1:   MOV AX, 4C00H
        INT 21H
```

MASM 报错：

```
exp9.asm(4): error A2053: Jump out of range by 73 byte(s)
```

（200 字节的间距，减去 127 的上限，还差 73 字节。）

### 7.2 解决办法：取反 + 近跳转

**把条件反过来，跳过一个近跳转，再用近跳转跳到远处**：

```asm
START:  CMP AX, 0
        JNE SKIP                ; 跳过 3 字节的 E9 rel16
        JMP FAR1                ; 近跳转，±32KB 都够
SKIP:   DB  200 DUP(90H)
FAR1:   MOV AX, 4C00H
        INT 21H
```

这样就能汇编通过了。代价是多一条指令、多 3 个字节。

**注意**：`JMP` 本身**没有** 127 字节的限制，因为：

| 跳转类型 | 机器码 | 位移范围 |
|---|---|---|
| 短跳转 `JMP SHORT` | `EB` + 1 字节 | -128 ~ +127 |
| 近跳转 `JMP` | `E9` + 2 字节 | -32768 ~ +32767（段内） |
| 远跳转 `JMP FAR` | `EA` + 4 字节 | 任意段 |
| 条件跳转 `Jcc` | `7x` + 1 字节 | **只有 -128 ~ +127** |

所以"条件跳转超范围"的标准解法就是"条件取反 + 近跳转"。

### 7.3 短跳转、近跳转、远跳转的区别

| | 短跳转 | 近跳转 | 远跳转 |
|---|---|---|---|
| 机器码 | `EB rel8` / `7x rel8` | `E9 rel16` / `E8 rel16` | `EA off16 seg16` / `9A off16 seg16` |
| 长度 | 2 字节 | 3 字节 | 5 字节 |
| 目标 | 同段，−128～+127 | 同段，16 位相对位移 | 段地址和偏移共同指定 |
| 改 CS 吗 | 不改 | 不改 | **改** |
| 谁用 | 条件跳转、小循环 | 过程调用、大循环 | 跨段调用 |

---

## 八、运行结果

```
C:\WORK\HW\HW6>hw6
Please input year (1900-2099): 2026
Please input month (1-12): 11
param test (reg/data/stack): 0 0 0

2026  November
Su Mo Tu We Th Fr Sa
 1  2  3  4  5  6  7
 8  9 10 11 12 13 14
15 16 17 18 19 20 21
22 23 24 25 26 27 28
29 30
```

闰年验证（2000 年 2 月有 29 天，1 号是星期二）：

```
2000  February
Su Mo Tu We Th Fr Sa
       1  2  3  4  5
 6  7  8  9 10 11 12
13 14 15 16 17 18 19
20 21 22 23 24 25 26
27 28 29
```

1900 年不是闰年（能被 100 整除但不能被 400 整除），1 月 1 日是星期一：

```
1900  January
Su Mo Tu We Th Fr Sa
    1  2  3  4  5  6
 7  8  9 10 11 12 13
...
```

### 范围验证

按星期日开头的顺序，逐月比对了 1900 年 1 月至 2099 年 12 月的 2400 张月历。汇编版的三种传参结果一致，汇编版和 C 版的月份名、首日位置、日期和换行均与 Python `calendar` 的结果相符。例如 2099 年 12 月 1 日是星期二，三种传参方式都输出 2。

汇编输入按回车结束。遇到超长输入或非数字时，READNUM 读完该行并返回 0，随后由主程序报告 `bad input.`。测试了 1899、2100、20000、19x00 和月份 0、13、120、−1 及空行。

---

## 九、C 语言实现

```c
static int is_leap(int y)
{
    return (y % 400 == 0) || (y % 4 == 0 && y % 100 != 0);
}

static int days_in(int y, int m)
{
    static const int t[12] = { 31,28,31,30,31,30,31,31,30,31,30,31 };
    if (m == 2 && is_leap(y))
        return 29;
    return t[m - 1];
}

static int weekday(int y, int m)        /* 0 = 星期日 */
{
    int d = 0, i;
    for (i = 1900; i < y; i++)
        d += 365 + is_leap(i);
    for (i = 1; i < m; i++)
        d += days_in(y, i);
    return (d + 1) % 7;
}
```

### GCC 生成的汇编代码（weekday 过程）

```asm
weekday:
	push	rbp
	mov	rbp, rsp
	sub	rsp, 48
	mov	DWORD PTR 16[rbp], ecx   ; ① 参数 y（ecx）、m（edx）
	mov	DWORD PTR 24[rbp], edx
	mov	DWORD PTR -4[rbp], 0     ;    d = 0
	mov	DWORD PTR -8[rbp], 1900  ;    i = 1900
	jmp	.L14
.L15:                                   ; 整年累加的循环体
	mov	eax, DWORD PTR -8[rbp]
	mov	ecx, eax
	call	is_leap                 ; ② 调用 is_leap(i)
	add	eax, 365
	add	DWORD PTR -4[rbp], eax  ;    d += 365 + is_leap(i)
	add	DWORD PTR -8[rbp], 1    ;    i++
.L14:
	mov	eax, DWORD PTR -8[rbp]
	cmp	eax, DWORD PTR 16[rbp]  ; ③ i < y ?
	jl	.L15
	mov	DWORD PTR -8[rbp], 1    ;    i = 1
	jmp	.L16
.L17:                                   ; 整月累加的循环体
	mov	eax, DWORD PTR -8[rbp]
	mov	edx, eax
	mov	ecx, DWORD PTR 16[rbp]
	call	days_in                 ; ④ 调用 days_in(y, i)
	add	DWORD PTR -4[rbp], eax
	add	DWORD PTR -8[rbp], 1
.L16:
	mov	eax, DWORD PTR -8[rbp]
	cmp	eax, DWORD PTR 24[rbp]
	jl	.L17
	mov	eax, DWORD PTR -4[rbp]
	...
```

注释：

1. **参数和局部变量**（①）。y、m 经 ECX、EDX 传入后写入 `16[rbp]`、`24[rbp]`。d 和 i 分别位于 `-4[rbp]`、`-8[rbp]`。
2. **`call is_leap`**（②④）：C 里一句 `is_leap(i)`，编译出来就是 `call`。这和汇编里的 `CALL ISLEAP` 完全一样，只不过 C 的参数走 `ecx`，返回值走 `eax`。
3. **两个循环都是"先判断后执行"**（③）：`jmp .L14` 先跳到条件，不满足就一次都不执行。而汇编里我写的是 `CMP/JAE` 在循环体之前——结构其实一样，只是汇编里没有 `for` 这种语法糖。
4. **累加范围**。本机 GCC 的 int 为 32 位，可以累加真实总天数。8086 版的 DI 只有 16 位，所以整年只累加等价的星期偏移。两种方法对 7 取余后的结果相同。
5. **C 里没有"段"的概念**：所有函数、全局变量、字符串都放在编译器安排的段里，程序员不用管 `ASSUME`、不用管远调用近调用。**代价是失去了对内存布局的控制**——而汇编里我可以精确决定哪个过程放哪个段、用近调用还是远调用。

---

### C 目标文件反汇编与注释

在 Windows 下使用 TDM-GCC 10.3.0（x86-64）。`-S` 生成可读的汇编源文件，`objdump` 从目标文件中读取指令字节。以下命令在本次作业目录执行。

```text
gcc -O0 -Wall -fno-asynchronous-unwind-tables -S -masm=intel hw6.c -o hw6.s
gcc -O0 -Wall -fno-asynchronous-unwind-tables -c hw6.c -o hw6.o
objdump -dr -M intel hw6.o
gcc hw6.o -o hw6c.exe
```

节选中左侧是 .text 内的十六进制偏移，随后是机器码、指令和注释。外部引用由链接器完成重定位。

```text
 170  e8 27 ff ff ff         call 9c <is_leap>                   ; 调用 is_leap
 175  05 6d 01 00 00         add eax,0x16d                       ; 加 365，得到本年天数
 17a  01 45 fc               add DWORD PTR [rbp-0x4],eax         ; 计入 d
 184  3b 45 10               cmp eax,DWORD PTR [rbp+0x10]        ; 比较 i 与 y
 19a  e8 6b ff ff ff         call 10a <days_in>                  ; 调用 days_in
 19f  01 45 fc               add DWORD PTR [rbp-0x4],eax         ; 计入 d
 1a9  3b 45 18               cmp eax,DWORD PTR [rbp+0x18]        ; 比较 i 与 m
 1b1  8d 50 01               lea edx,[rax+0x1]                   ; 为星期一的基准加 1
```

---

## 十、调试过程

### 10.1 个位数日期打印成 "544"

第一次运行时，1~9 号全部打印成了 `544`：

```
 544  544  544  544  544  544  544
```

查了半天，问题在 `PNUM2`（输出宽度 2 的过程）：

```asm
PNUM2:  PUSH  AX
        CMP   AX, 10
        JAE   P2A
        MOV   DL, ' '
        MOV   AH, 02H        ; ← 这里把 AH 改成了 02H！
        INT   21H
P2A:    CALL  PNUM16         ; ← AX 已经变成 0220H 了
```

假设 AX 原为 0001H，`MOV DL,20H` 只改 DL，`MOV AH,02H` 使 AX 变成 0201H。在本次 DOS 环境下，输出空格后 AL 还会得到 20H，于是 AX 变成 0220H，打印出来就是 544。

**修复**：把要输出的数先存到别的寄存器，输出空格之后再恢复：

```asm
PNUM2:  PUSH  BX
        MOV   BX, AX            ; 先存起来
        CMP   AX, 10
        JAE   P2A
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
P2A:    MOV   AX, BX            ; 恢复
        CALL  PNUM16
```

给 AH 装入功能号已经改变了原数的高字节，DOS 服务还可能改写 AL。因此在输出空格之前要保存完整的 AX。

### 10.2 输入完月份，提示语和日历挤在一行

用 `01H` 读字符时，DOS 只回显字符本身，**回车符只回显 CR（光标回行首）不回显 LF（换行）**。所以输入完月份后光标停在行首，紧接着输出的 `param test...` 就把提示语那行盖掉了。

**修复**：输入结束后自己补一个 `CRLF`：

```asm
        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H
```

### 10.3 月份名表必须等长

一开始我用 `DB 'January$', 'February$', ...`，各串长度不一样，没法用 `(m-1)*n` 算地址。改成**每个固定 10 字节**（9 个字符 + `'$'`）：

```asm
MONTHS  DB 'January  $'
        DB 'February $'
        ...
        DB 'September$'
```

这样 `地址 = MONTHS + (m-1)*10`，一条 `MUL` 就搞定。**这是"用空间换寻址简单"的典型做法**，作业八的 table 段也是同一个思路。

### 10.4 条件跳转超范围

8086 的条件跳转按下一条指令的位置计算距离。向前超过 127 字节或向后超过 128 字节时，可用第七节的反向条件跳转配合近跳转。

---

## 十一、学习心得

1. **远调用和近调用的区别，看机器码最清楚**。`E8` 后面跟的是"跳多远"（相对位移），`9A` 后面跟的是"跳到哪个段的哪个偏移"（绝对地址）。远调用多压一个 CS，所以栈帧里的参数偏移也要多算 2。这些细节在 C 里完全被隐藏了。

2. **传参方式与递归**。寄存器传参时可以在每层保存现场，栈传参能直接保留各层参数。共用数据段变量时，我得留意下一次调用是否会覆盖上一层的数据。

3. **条件跳转的 127 字节限制是硬约束**。以前写 C 从没想过"if 语句能跳多远"，在汇编里这是实实在在的字节数。解决办法（条件取反 + 近跳转）也很"汇编"——用一条无条件的近跳转去覆盖条件跳转够不着的地方。

4. **先保存要打印的值**。用 AH 指定功能号时，原来 AX 中的数就已经变了。PNUM2 先把数保存在 BX 中，再输出前导空格。

5. **C 的反汇编让我看到高级是怎么来的**。`for` 循环、函数调用、数组下标，在 C 里都是一行，编译出来都是 `cmp/jl`、`call`、`imul`。汇编里我得一行行写，但也因此知道每一步在干什么——**这正是学汇编的意义：知道 C 背后发生了什么**。
