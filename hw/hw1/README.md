# 作业一：helloworld

## 一、题目要求

![作业一要求](hw1.jpg)

## 二、环境

- DOSBox 0.74 + MASM 5.0 + LINK 3.60 + DEBUG
- DOS 路径：`C:\WORK\HW\HW1`

## 三、文件清单

| 文件 | 说明 |
|---|---|
| `hw1.asm` | 方式一的源代码 |
| `hw1.exe` | 方式一汇编链接得到的可执行文件 |
| `README.md` | 本文档（含方式二 `debug -e` 的完整操作记录） |

---

## 四、方式一：传统汇编 → 链接

### 4.1 源代码

```asm
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

DATA    SEGMENT
MSG     DB 'Hello, World!', 0DH, 0AH, '$'
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA
START:  MOV AX, DATA            ; 数据段段基址 -> DS
        MOV DS, AX
        MOV DX, OFFSET MSG      ; DS:DX 指向字符串首址
        MOV AH, 09H             ; 09H 号功能：输出以 '$' 结尾的字符串
        INT 21H
DONE:   MOV AX, 4C00H
        INT 21H
CODE    ENDS
        END START
```

三个段各有分工：

- **STACK1**：栈段。不写它 `link` 会警告 `L4021: no stack segment`（见 6.2）。
- **DATA**：数据段，存放要输出的字符串。
- **CODE**：代码段，`ASSUME` 只是告诉汇编器"我打算让 DS 指向 DATA"，它并不真的装载段寄存器，所以入口处必须自己 `MOV DS, AX`。

字符串末尾的 `0DH, 0AH` 是回车换行，`'$'` 是 09H 号功能的结束标志——**没有 `$` 它不会停**（见 6.3）。

### 4.2 汇编与链接

```
C:\WORK\HW\HW1>masm hw1.asm;
Microsoft (R) Macro Assembler Version 5.00
Copyright (C) Microsoft Corp 1981-1985, 1987.  All rights reserved.

  51694 + 464818 Bytes symbol space free

      0 Warning Errors
      0 Severe  Errors

C:\WORK\HW\HW1>link hw1.obj;
Microsoft (R) Overlay Linker  Version 3.60
Copyright (C) Microsoft Corp 1983-1987.  All rights reserved.
```

`masm hw1.asm;` 后面那个**分号**很关键：它表示"后面问的 Object/List/Cross-reference 三个文件名全用默认值"，不加就会停在 `Object filename [HW1.OBJ]:` 等你敲回车。

运行：

```
C:\WORK\HW\HW1>hw1
Hello, World!
```

### 4.3 用 `debug -u` 反汇编

```
C:\WORK\HW\HW1>debug hw1.exe
-u 0 20
0970:0000 B86F09            MOV     AX,096F
0970:0003 8ED8              MOV     DS,AX
0970:0005 BA0000            MOV     DX,0000
0970:0008 B409              MOV     AH,09
0970:000A CD21              INT     21
0970:000C B8004C            MOV     AX,4C00
0970:000F CD21              INT     21
0970:0011 0000              ADD     [BX+SI],AL
...
-q
```

逐条对照机器码和源码：

| 偏移 | 机器码 | 反汇编 | 对应源码 | 机器码怎么来的 |
|---|---|---|---|---|
| 0000 | `B8 6F 09` | `MOV AX,096F` | `MOV AX, DATA` | `B8+寄存器号` 是"立即数送 AX"，后面 2 字节是立即数，**低位在前**（6F 09 = 096F） |
| 0003 | `8E D8` | `MOV DS,AX` | `MOV DS, AX` | `8E` 是"送段寄存器"，`D8`=`11 011 000`：mod=11、reg=011(DS)、rm=000(AX) |
| 0005 | `BA 00 00` | `MOV DX,0000` | `MOV DX, OFFSET MSG` | `BA` 是"立即数送 DX"。**偏移是 0000 不是错**：MSG 是数据段的第一个字节，段内偏移就是 0 |
| 0008 | `B4 09` | `MOV AH,09` | `MOV AH, 09H` | `B4` 是"立即数送 AH"，1 字节立即数 |
| 000A | `CD 21` | `INT 21` | `INT 21H` | `CD` 是软中断，后面跟中断号 |
| 000C | `B8 00 4C` | `MOV AX,4C00` | `MOV AX, 4C00H` | 同 0000，立即数 `4C00` 低字节 00 在前 |
| 000F | `CD 21` | `INT 21` | `INT 21H` | 同 000A |

几个观察：

1. 7 条指令共占 11H（17）字节。标号只用于确定地址，注释不生成机器码。
2. **段基址 `096F` 每次运行都可能变**（DOS 按当时的内存空闲情况加载 EXE），但**段内偏移是固定的**——这正是"段地址:偏移地址"的意义：程序里只写死偏移，段基址由 DOS 在装载时填。
3. `ADD [BX+SI],AL` 那几行不是我们的代码，是 `u` 命令按顺序往下反汇编到了代码段末尾的空白区（全 00），属于正常现象。

---

## 五、方式二：用 `debug -e` 直接写内存执行

直接启动 `debug`，代码和字符串都用 `e` 写入。这里利用空载 DEBUG 初始的 CS 和 DS 指向同一段，指令从 0100H 开始，字符串紧跟在指令后。

### 5.1 完整操作记录

```
C:\WORK\HW\HW1>debug
-e 100 ba 0c 01 b4 09 cd 21 b8 00 4c cd 21
-e 10c "Hello, World!" 0d 0a 24
-u 100 10b
0723:0100 BA0C01            MOV     DX,010C
0723:0103 B409              MOV     AH,09
0723:0105 CD21              INT     21
0723:0107 B8004C            MOV     AX,4C00
0723:010A CD21              INT     21
-g=100
Hello, World!

Program terminated normally (0000)
-q

```

要点：

- 第一条 `e` 写入 12 字节机器码。第二条 `e` 写入字符串、回车、换行和结束符 24H。
- `u 100 10b` 只反汇编刚写入的五条指令。检查 `BA 0C 01`，确认 DX 指向 010CH。
- `g=100` 指定入口，程序通过 `INT 21H` 的 4CH 功能返回。段值随装载环境变化。

### 5.2 内存里的样子

```
偏移    机器码            指令
0100    BA 0C 01          MOV  DX,010C
0103    B4 09             MOV  AH,09
0105    CD 21             INT  21
0107    B8 00 4C          MOV  AX,4C00
010A    CD 21             INT  21
010C    48 65 6C 6C 6F ... 'Hello, World!',0DH,0AH,'$'
```

前面五条指令长 3+2+2+3+2 = 12 字节，占 0100H～010BH。因此把数据紧接着放在 010CH，地址按小端顺序写成 `0C 01`。如果另选一块空闲区域存字符串，也要相应调整 DX。

### 5.3 两种方式的对比

| | 方式一（masm/link） | 方式二（debug -e） |
|---|---|---|
| 是否产生文件 | 产生 `.OBJ` / `.EXE` | 不产生，全在内存里 |
| 地址怎么来 | 汇编器算偏移，DOS 装载时定段基址 | 全部手算 |
| 退出 debug 后 | 程序还在磁盘上 | 内存内容丢失，要重新敲 |
| 适合 | 真正写程序 | 验证一小段指令、临时试验 |

---

## 六、调试过程

### 6.1 段寄存器不能直接送立即数

第一版我写的是 `MOV DS, DATA`，MASM 直接报错：

```
exp1.asm(6): error A2056: Immediate mode illegal
```

原因：8086 的 `MOV` 指令**没有任何一条能把立即数直接送进段寄存器**，必须借通用寄存器中转：

```asm
MOV AX, DATA
MOV DS, AX
```

`A2056: Immediate mode illegal` 这个错误以后见到就可以直接往这个方向想。

### 6.2 不写栈段会警告 L4021

把 `STACK1` 段删掉再链接：

```
LINK : warning L4021: no stack segment
```

LINK 即使报警告也可能生成 EXE。DOS 加载 EXE 时从文件头取得初始 SS 和 SP，不能依赖缺少栈段的程序拥有足够的栈空间。这里即使没有显式 PUSH，INT 也需要压栈。

### 6.3 字符串结尾的 `$` 不能少

09H 号功能是"输出字符串直到遇到 `$`"，它**不知道字符串有多长**。如果 `MSG` 末尾漏了 `'$'`，程序会把数据段后面所有的字节一直打到屏幕上，直到内存里偶然出现一个 `$`（ASCII 24H）为止——屏幕上就是一片乱码。这是 09H 和后来的 21H/40H（带长度）最本质的区别。

### 6.4 `MOV DX,0000` 一开始以为写错了

`MSG` 是 DATA 段的第一个字节，所以 `OFFSET MSG` 等于 0。例中的 `096F:0000` 是逻辑地址，物理地址为 `096FH × 10H + 0000H = 096F0H`。`ASSUME` 说明段寄存器与段的对应关系，运行时仍要装载 DS。

---

## 七、学习心得

1. **汇编器和链接器各管一段**。MASM 只负责"源码 → 目标码"，它算的是**段内偏移**；段基址是 DOS 装载 EXE 时才确定的，所以同一个 EXE 每次运行的段地址都可能不同（这次是 096F，下次可能是别的）。理解这一点，`MOV DX,0000` 就不再奇怪了。

2. 把 `debug` 的 `u` 命令结果和源码逐条对照，能看出 7 条指令如何占用 17 个字节。尤其是 `BA 00 00`，后两个零表示偏移量。

3. **手写 `debug -e` 让我第一次被迫自己算地址**。方式一里 `OFFSET MSG` 是自动的，方式二里得数出"前面 12 字节，所以字符串放 10C"。数错一次就会覆盖掉 `INT 21`，程序直接跑飞——这种"地址就是数字"的感觉，是高级语言里永远体会不到的。

4. **`INT 21H` 是 DOS 留给程序的门**。09H 输出字符串、4CH 结束程序，每个功能号背后都是一段系统代码。这也为后面作业九"自己写中断服务程序"埋了伏笔：我们现在是**调用**别人的中断，以后要**替换**别人的中断。
