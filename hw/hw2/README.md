# 作业二：按要求的格式打印 ASCII 表

## 一、题目要求

![作业二要求](hw2.png)

## 二、文件清单

| 文件 | 说明 |
|---|---|
| `hw2.asm` / `hw2.exe` | 方式一：`loop` 指令 |
| `hw2b.asm` / `hw2b.exe` | 方式二：条件跳转 |
| `hw2.c` / `hw2c.exe` | 方式三：C 语言实现 |
| `hw2.s` | 方式三的汇编输出（`gcc -O0 -S`） |
| `README.md` | 本文档 |

---

## 三、方式一：用 `loop` 指令

```asm
START:  MOV CX, 2               ; 外层计数：2 行
        MOV BL, 'a'             ; BL 存放当前要输出的字母

L1:     PUSH CX                 ; 保存外层计数：LOOP 只认 CX，会把它改掉
        MOV CX, 13              ; 内层计数：每行 13 个字符

L2:     MOV DL, BL              ; 输出当前字母
        MOV AH, 02H
        INT 21H
        MOV DL, ' '             ; 输出空格分隔
        MOV AH, 02H
        INT 21H
        INC BL                  ; 下一个字母
        LOOP L2                 ; CX = CX-1，不为 0 继续

        MOV DL, 0DH             ; 回车
        MOV AH, 02H
        INT 21H
        MOV DL, 0AH             ; 换行
        MOV AH, 02H
        INT 21H

        POP CX                  ; 恢复外层计数
        LOOP L1

        MOV AX, 4C00H
        INT 21H
```

运行结果：

```
C:\WORK\HW\HW2>hw2
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

**关键点：`LOOP` 指令隐含使用 CX**

`LOOP` 的语义是"CX ← CX-1，若 CX≠0 则跳转"，**它的计数器只能是 CX**。而双重循环的内层也要用 CX，于是外层计数就被内层覆盖了。解决办法就是进出内层前后用 `PUSH CX` / `POP CX` 把它存到栈上——这也顺便复习了栈"后进先出"的用法。

---

## 四、方式二：用条件跳转

```asm
START:  MOV BH, 2               ; 外层计数放 BH，不必和 CX 抢
        MOV BL, 'a'

L1:     MOV CX, 13              ; 内层计数
L2:     MOV DL, BL
        MOV AH, 02H
        INT 21H
        MOV DL, ' '
        MOV AH, 02H
        INT 21H
        INC BL
        DEC CX                  ; 手动减一
        JNZ L2                  ; 结果不为 0 就继续

        ... 换行 ...

        DEC BH                  ; 外层计数减一
        JNZ L1
```

运行结果和方式一完全一样。

**两种方式的本质区别**：

| | `LOOP` | `DEC` + `JNZ` |
|---|---|---|
| 计数器 | CX | 能执行 DEC 的通用寄存器，也可用内存单元 |
| 是否影响标志位 | `LOOP` **不影响**标志位 | `DEC` 会改 ZF/SF/OF 等 |
| 双重循环 | 需要另存外层 CX，这里用栈 | 外层 BH、内层 CX |
| 指令字节数 | 2 字节 | 内层 `DEC CX` + `JNZ` 共 3 字节，外层 `DEC BH` + `JNZ` 共 4 字节 |

所以 `LOOP` 更省事，但一旦嵌套就麻烦；用条件跳转多写一条指令，换来的是寄存器的自由。作业四以后的嵌套循环我都倾向于用 `DEC/JNZ`。

---

## 五、方式三：C 语言实现

```c
#include <stdio.h>

int main(void)
{
    int i, j;
    char c = 'a';

    for (i = 0; i < 2; i++) {
        for (j = 0; j < 13; j++) {
            putchar(c);
            putchar(' ');
            c++;
        }
        putchar('\n');
    }
    return 0;
}
```

编译运行（本机没有 16 位 C 编译器，用 gcc 代替；代码是标准 C，Turbo C 2.0 也能编译）：

```
> gcc -O0 -Wall -o hw2c.exe hw2.c
> hw2c.exe
a b c d e f g h i j k l m
n o p q r s t u v w x y z
```

### GCC 生成的汇编代码（Intel 语法）

```asm
main:
	push	rbp                     ; ① 函数序言：保存调用者的栈帧
	mov	rbp, rsp
	sub	rsp, 48                 ;    局部变量、调用预留区及对齐
	call	__main

	mov	BYTE PTR -9[rbp], 97    ; ② c = 'a'（97 = 0x61）
	mov	DWORD PTR -4[rbp], 0    ;    i = 0
	jmp	.L2                     ;    先跳到条件判断（for 的语义）

.L5:                                    ; 外层循环体开始
	mov	DWORD PTR -8[rbp], 0    ;    j = 0
	jmp	.L3

.L4:                                    ; 内层循环体开始
	movsx	eax, BYTE PTR -9[rbp]   ; ③ 取 c，符号扩展成 int
	mov	ecx, eax
	call	putchar                 ;    putchar(c)
	mov	ecx, 32                 ;    32 = 空格
	call	putchar                 ;    putchar(' ')
	movzx	eax, BYTE PTR -9[rbp]   ; ④ 读出 c，准备加 1
	add	eax, 1
	mov	BYTE PTR -9[rbp], al
	add	DWORD PTR -8[rbp], 1    ;    j++
.L3:
	cmp	DWORD PTR -8[rbp], 12   ; ⑤ j < 13 被编译成 j <= 12
	jle	.L4
	mov	ecx, 10                 ;    10 = '\n'
	call	putchar
	add	DWORD PTR -4[rbp], 1    ;    i++
.L2:
	cmp	DWORD PTR -4[rbp], 1    ; ⑥ i < 2 被编译成 i <= 1
	jle	.L5
	mov	eax, 0
	leave                           ; ⑦ 函数收尾：恢复栈帧
	ret
```

注释说明：

1. **函数序言和收尾**（①⑦）。`push rbp` 保存旧的帧指针，`sub rsp,48` 在已有栈上留出空间，`leave` 和 `ret` 恢复栈帧并返回 C 运行库。
2. **变量位置**（②）。本次关闭优化后，i、j、c 的偏移分别是 -4、-8、-9。开启优化后，编译器也可以把变量放在寄存器里。
3. **`c++` 对应三条指令**（④）。`movzx` 取值，`add` 加一，然后把 AL 写回。手写汇编直接用 `INC BL`。
4. **循环上限**（⑤⑥）。整数 j 满足 `j < 13` 等价于 `j <= 12`，所以编译器用 `cmp` 配合 `jle`。
5. **循环结构是"先判断后执行"**：`jmp .L2` 先跳到条件判断，条件成立才进循环体。而汇编里 `LOOP L2` 是**先执行后判断**（do-while 结构）。所以 C 的 `for` 在"一次都不执行"时是安全的，`LOOP` 写法在 CX=0 时会执行 65536 次——这个坑见 6.1。

---

### C 目标文件反汇编与注释

在 Windows 下使用 TDM-GCC 10.3.0（x86-64）。`-S` 生成可读的汇编源文件，`objdump` 从目标文件中读取指令字节。以下命令在本次作业目录执行。

```text
gcc -O0 -Wall -fno-asynchronous-unwind-tables -S -masm=intel hw2.c -o hw2.s
gcc -O0 -Wall -fno-asynchronous-unwind-tables -c hw2.c -o hw2.o
objdump -dr -M intel hw2.o
gcc hw2.o -o hw2c.exe
```

节选中左侧是 .text 内的十六进制偏移，随后是机器码、指令和注释。外部引用由链接器完成重定位。

```text
  38  0f b6 45 f7            movzx eax,BYTE PTR [rbp-0x9]        ; 读出字符 c
  3c  83 c0 01               add eax,0x1                         ; c 加 1
  3f  88 45 f7               mov BYTE PTR [rbp-0x9],al           ; 写回 c
  42  83 45 f8 01            add DWORD PTR [rbp-0x8],0x1         ; 内层 j 加 1
  46  83 7d f8 0c            cmp DWORD PTR [rbp-0x8],0xc         ; 比较 j 与 12
  4a  7e d7                  jle 23 <main+0x23>                  ; j≤12 时继续打印
```

---

## 六、调试过程

### 6.1 忘了保存 CX：程序停不下来

第一版我图省事，内外层都用 CX，没写 `PUSH`/`POP`：

```asm
L1:     MOV CX, 13
L2:     ...
        LOOP L2
        ...
        LOOP L1         ; 此时 CX 已经是 0 了
```

内层结束时 CX=0，外层 `LOOP` 将它减成 FFFFH 并跳回 L1。接下来每轮都会重新装入 13，并在内层结束时再次变成 0，形成死循环。只有单独一个循环从 CX=0 开始，且循环体不重写 CX 时，才会执行 65536 次。

反过来，我试过把 `PUSH CX` 写在 `MOV CX,13` **之后**：

```asm
L1:     MOV CX, 13
        PUSH CX         ; 保存的是内层计数 13，不是外层计数
```

结果同样是死循环：`POP CX` 拿回来的是 13，`LOOP L1` 变成 12，可一进 `L1` 又被 `MOV CX,13` 冲掉了，永远出不去。

**结论**。在内层覆盖 CX 之前保存外层计数，执行外层 LOOP 前恢复它。

### 6.2 每行个数算错：字母少打了两个

把内层计数写成 12 试了一下：

```
a b c d e f g h i j k l
m n o p q r s t u v w x
```

两行 24 个字母，**y 和 z 不见了**——因为外层固定 2 行，12×2=24 < 26。这个实验说明"每行 13 个"不是随便定的：26 = 13×2 刚好整除，所以外层才是 2。

### 6.3 换行要 CR + LF 两个字符

只输出 `0AH`（LF）时，光标会往下走但**不回到行首**，第二行会从上一行的末尾接着打。DOS 的换行必须 `0DH`（回车，回到行首）+ `0AH`（换行）两个字符。这一点在 C 里被 `'\n'` 封装掉了，在汇编里得自己写两条输出。

---

## 七、学习心得

1. **`LOOP` 是把"减一 + 判零 + 跳转"打包成一条指令**，代价是计数器被钉死在 CX 上。理解了这一点，就明白为什么教科书反复强调"双重循环要保护 CX"——不是规矩，是硬件限制。

2. **寄存器是汇编里最稀缺的资源**。C 里 `i`、`j`、`c` 随便定义，编译器负责分配；汇编里我得自己盘算：外层用 BH、内层用 CX、字母用 BL、输出用 DL。写完这个作业再看 C 的反汇编，会发现编译器干的其实就是"寄存器分配"这件苦力活。

3. **`for` 和 `LOOP` 的语义差别**。C 的 `for` 是"先判断"，`LOOP` 是"先执行"，所以 `LOOP` 配 CX=0 会变成 65536 次。后来我写循环都习惯在进入前先确认 CX≠0。

4. **输出一个字符要三条指令**（`MOV DL,xx` / `MOV AH,02H` / `INT 21H`），而屏幕上看到的只是一个小写字母。这让我第一次直观感受到"高级语言一行，机器要干很多活"。
