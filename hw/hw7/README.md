# 作业七：多模块实现输出日历

## 一、题目要求

![作业七要求](hw7.png)

## 二、文件清单

| 文件 | 说明 |
|---|---|
| `hw7main.asm` | 主模块：输入 + 调度 |
| `hw7date.asm` | 日期计算模块：`ISLEAP` / `DAYSIN` / `WKCORE` |
| `hw7prt.asm` | 输出模块：`PRTCAL`（CODE 段）+ `PNUM16`/`PNUM2`（CODE2 段） |
| `hw7mac.inc` | 宏定义（`PRINTSTR` / `NEWLINE` / `PUSHALL` / `POPALL`） |
| `hw7call.asm` / `hw7call.exe` | 近调用和远调用单步演示 |
| `hw7main.exe` | 链接产物 |
| `hw7main.lst` / `hw7prt.lst` | MASM 列表文件（含机器码） |
| `README.md` | 本文档 |

编译链接命令：

```
masm hw7main.asm;
masm hw7date.asm;
masm hw7prt.asm;
link hw7main+hw7date+hw7prt;
masm hw7call.asm;
link hw7call;
```

`link` 后面用 `+` 把三个 `.OBJ` 连在一起，生成一个 `HW7MAIN.EXE`。

---

## 三、模块划分

```
hw7main.asm   STACK1 段（栈）
              DATA   段  ←┐
              CODE   段  ←┤ 同名段，链接时合并
hw7date.asm   DATA   段  ←┤
              CODE   段  ←┘
hw7prt.asm    DATA   段  ←┘
              CODE   段  （与上面合并）
              CODE2  段  （独立，不合并）
```

这里的 CODE 和 DATA 各自在三个文件中同名、同类别，并采用 PUBLIC 组合方式，所以 LINK 分别合并它们。仅有同名这一条并不能保证合并，例如 PRIVATE 段就各自独立。

跨模块访问靠两个伪指令：

| 伪指令 | 写在哪 | 作用 |
|---|---|---|
| `PUBLIC 名字` | 定义方 | 把符号"导出"，让别的模块能用 |
| `EXTRN 名字:类型` | 使用方 | "声明"这个符号在别的模块里 |

例如：

```asm
; hw7date.asm —— 定义方
        PUBLIC ISLEAP, DAYSIN, WKCORE

; hw7prt.asm —— 使用方
        EXTRN WKCORE:NEAR, DAYSIN:NEAR
```

数据也一样：

```asm
; hw7main.asm
        PUBLIC CRLF
; hw7prt.asm
        EXTRN CRLF:BYTE
```

`EXTRN` 后的类型应与定义一致。NEAR 调用只压返回 IP，如果被调过程却用 RETF 返回，就会再从栈里多取一个字当作 CS。

---

## 四、宏汇编（Macro）

`hw7mac.inc`：

```asm
PRINTSTR MACRO MSG
         MOV  DX, OFFSET MSG
         MOV  AH, 09H
         INT  21H
         ENDM

NEWLINE  MACRO
         MOV  DX, OFFSET CRLF
         MOV  AH, 09H
         INT  21H
         ENDM

PUSHALL  MACRO
         PUSH AX
         PUSH BX
         PUSH CX
         PUSH DX
         ENDM
```

用的时候就像指令一样：

```asm
        PRINTSTR MSG1
        NEWLINE
        PUSHALL
```

**宏和过程的区别**：

| | 宏（MACRO） | 过程（PROC） |
|---|---|---|
| 展开时机 | **汇编时**做文本替换 | 运行时 `CALL` 跳转 |
| 目标代码 | 每用一次就复制一份 | 只有一份 |
| 调用开销 | 无额外的 CALL/RET，仍需执行展开后的指令 | 需要 CALL/RET 和栈操作 |
| 参数 | 在汇编时替换宏实参 | 运行时通过寄存器或内存传递数值、地址等 |
| 适合 | 短小的固定操作 | 较长的、多次调用的逻辑 |

宏在**多模块**下特别方便：把 `hw7mac.inc` 用 `INCLUDE` 包含进每个模块，大家就都有了同一套"方言"，而不用为每个小操作写一个过程、再 `EXTRN` 一遍。

---

## 五、比较同模块、跨模块和跨段的 CALL

这是本题的重点。用 MASM 的列表文件（`masm /l`）可以看到每一条指令的机器码：

### 5.1 同一个模块内部（段内调用）

```
; HW7MAIN.LST
 0056  E8 0000 R            CALL  READNUM
```

- `E8` = 近调用
- 后面 2 字节是**相对位移**（相对下一条指令跳多远）
- `R` 表示可重定位项。列表显示目标偏移 0000，执行时的位移是 `0000H−0059H=FFA7H`，机器码为 `E8 A7 FF`。
- **只压 IP，CS 不变**，SP 减 2

### 5.2 跨模块，但段名相同（合并成同一个段）

```
; HW7MAIN.LST
 0096  E8 0000 E            CALL  PRTCAL      ← PRTCAL 在 hw7prt.asm 里

; HW7PRT.LST
 000F  E8 0000 E            CALL  WKCORE      ← WKCORE 在 hw7date.asm 里
 0018  E8 0000 E            CALL  DAYSIN
```

机器码还是 `E8`（近调用）！因为三个模块的 `CODE SEGMENT PUBLIC 'CODE'` **段名和类别都相同，链接器把它们拼成了一个段**，所以物理上还在同一个段里。

列表中的 `E` 标明外部符号。用 DEBUG 反汇编链接后的 `hw7main.exe`，在 0096H 处读到 `E8 B7 00`，即由下一条指令的 0099H 加上 00B7H，得到 PRTCAL 的入口 0150H。

### 5.3 跨段（段名不同）

```
; HW7PRT.LST
 0025  9A 0000 ---- R       CALL  PNUM16      ← PNUM16 在 CODE2 段
 006D  9A 0027 ---- R       CALL  PNUM2

; HW6.LST（作业六，CODE1 调 CODE2）
 0096  9A 00A0 ---- R       CALL  WK1
```

- `9A` = **远调用**
- 后面是 **16 位偏移 + 16 位段地址**（共 5 字节）
- `----` 对应需要重定位的段值，链接时安排相对位置，DOS 加载 EXE 时确定运行时段地址。
- **先压 CS 再压 IP，CS 要变**，SP 减 4

### 5.4 返回指令也不一样

| 指令 | 机器码 | 长度 | 弹出什么 | SP 变化 |
|---|---|---|---|---|
| 近返回 `RET` | `C3` | 1 | IP | +2 |
| 远返回 `RETF` | `CB` | 1 | IP、CS | +4 |
| 近返回并清理 4 字节 | `C2 04 00` | 3 | IP 和参数区 | +6 |
| 远返回并清理 4 字节 | `CA 04 00` | 3 | IP、CS 和参数区 | +8 |

在 `HW7PRT.LST` 里能同时看到 `CB`（`PNUM16` 是 FAR 过程）和 `C3`（`PRTCAL` 是 NEAR 过程）。

### 5.5 汇总

| 情况 | 机器码 | 长度 | CS 变吗 | SP 减多少 |
|---|---|---|---|---|
| 一个代码段内 | `E8 rel16` | 3 | 不变 | 2 |
| 多个代码段（同名合并） | `E8 rel16` | 3 | 不变 | 2 |
| 多个代码段（不同名） | `9A off16 seg16` | 5 | **变** | 4 |
| 多个文件（同名段） | `E8 rel16` | 3 | 不变 | 2 |
| 多个文件（不同名段） | `9A off16 seg16` | 5 | **变** | 4 |

**结论**。决定编码的是调用类型和目标段。合并成同一段的不同文件可以近调用。反过来，程序也能对同段的 FAR 过程发起远调用，此时仍会压入 CS，虽然段值没变。`hw7prt.asm` 的 CODE2 段里，PNUM2 调 PNUM16 就是这个例子。

---

## 六、单步跟踪：看 CS、IP、SP 怎么变

配套的 `hw7call.asm` 里有一个近调用和一个远调用：

```asm
CODE1   SEGMENT PUBLIC 'CODE'
START:  MOV  AX, 1234H
        CALL NEARPR             ; 近调用
        MOV  BX, 5678H
        CALL FAR PTR FARPR      ; 远调用
        MOV  AX, 4C00H
        INT  21H
NEARPR  PROC NEAR
        MOV  CX, 1111H
        RET
NEARPR  ENDP
CODE1   ENDS

CODE2   SEGMENT PUBLIC 'CODE2'
FARPR   PROC FAR
        MOV  DX, 2222H
        RET
FARPR   ENDP
CODE2   ENDS
```

用 `debug hw7call.exe` 连续执行 `t`。进入近过程后用 `d ss:7e l 2`，进入远过程后用 `d ss:7c l 4`，记录栈顶。以下数值均为十六进制，实际段值随装载位置变化。

| 时刻 | CS:IP | SP | 当前指令或栈顶 |
|---|---|---|---|
| 近调用前 | 0744:0003 | 0080 | `E8 0D 00` |
| 进入 NEARPR | 0744:0013 | 007E | `06 00` |
| 近返回前 | 0744:0016 | 007E | `C3` |
| 近返回后 | 0744:0006 | 0080 | `MOV BX,5678` |
| 远调用前 | 0744:0009 | 0080 | `9A 00 00 46 07` |
| 进入 FARPR | 0746:0000 | 007C | `0E 00 44 07` |
| 远返回前 | 0746:0003 | 007C | `CB` |
| 远返回后 | 0744:000E | 0080 | `MOV AX,4C00` |

近调用只保存返回 IP=0006H。远调用先压 CS=0744H，再压 IP=000EH，因此从低地址开始读到的是 `0E 00 44 07`。RETF 依次弹回 IP 和 CS，SP 恢复到 0080H。

---

## 七、运行结果

```
C:\WORK\HW\HW7>hw7main
Please input year (1900-2099): 2026
Please input month (1-12): 11

2026  November
Su Mo Tu We Th Fr Sa
 1  2  3  4  5  6  7
 8  9 10 11 12 13 14
15 16 17 18 19 20 21
22 23 24 25 26 27 28
29 30
```

月历部分与作业六相同。主模块调用 PRTCAL，不再额外打印三种传参的对照行。WKCORE 按平年加 1、闰年加 2 累计星期偏移，再累加本年整月天数，避免 DI 回绕。1900～2099 年共 2400 个月的输出逐月与 Python `calendar` 一致。输入年份最多四位、月份最多两位，包含非数字、超长、空行或越界都报告输入错误。

---

## 八、调试过程

### 8.1 向前引用 FAR 过程

`hw7call.asm` 里 `CALL FARPR` 报错：

```
hw7call.asm(21): error A2071: Forward needs override or FAR
```

原因：`FARPR` 定义在后面的 `CODE2` 段里，汇编到 `CALL` 这一行时还不知道它是 NEAR 还是 FAR。必须显式写：

```asm
        CALL FAR PTR FARPR
```

**教训**：跨段的调用，要么把被调用的过程写在前面，要么在调用处写 `FAR PTR`，要么用 `EXTRN xxx:FAR` 声明。

### 8.2 用 PUBLIC 合并同名段

把程序拆成三个文件后，PRTCAL 的调用仍是 E8。检查三个文件的段声明，可以看到它们的名称、类别和 PUBLIC 组合方式都相同。

```asm
; 三个文件里都写
CODE    SEGMENT PUBLIC 'CODE'
```

所以主程序可以对声明为 NEAR 的 PRTCAL 使用近调用。

反过来，`hw7prt.asm` 里的 `CODE2 SEGMENT PUBLIC 'CODE2'` 名字不同，就不会合并，主程序（或 CODE 段里的过程）调用它才是远调用 `9A`。

判断调用方式时要同时检查段的组合方式、过程声明和实际机器码。

### 8.3 `EXTRN` 忘了写类型

日期模块导出 WKCORE 和 DAYSIN，输出模块用 `EXTRN WKCORE:NEAR, DAYSIN:NEAR` 声明。主模块只需要导入 PRTCAL。

CRLF 用 DB 定义，所以外部声明为 `EXTRN CRLF:BYTE`。`OFFSET CRLF` 只取偏移，不能靠这条指令判断声明宽度是否正确。

### 8.4 `RET 4` 和远调用的偏移

作业六里 `WK3` 用 `[BP+6]` 取第一个参数，是因为**远调用压了 IP 和 CS 共 4 字节**。如果误写成近调用的 `[BP+4]`，取到的就是 CS 而不是参数，算出来的日期完全不对。这次多模块里 `PRTCAL` 是近调用，就没有这个问题——**同一个偏移在不同调用方式下含义不同，这是最容易错的地方**。

---

## 九、学习心得

1. **多模块的本质是"符号的导出和导入"**。`PUBLIC` 说"我这里有"，`EXTRN` 说"我需要别处的"。链接器负责把两边的地址对上。这和高层语言的"声明 vs 定义"是同一个道理，只是汇编里要自己写类型。

2. **跨文件也能近调用**。读列表时我先找 E8 或 9A，再去对照 NEAR、FAR 和段声明。文件数量本身不能说明返回地址占几个字。

3. **远调用的代价很具体**：多 2 字节机器码、多压一个 CS、多 2 字节栈、还要多一次重定位。所以能合并到一个段就合并，实在放不下（超过 64KB）才分段。

4. **宏的代价在代码长度上**。PRINTSTR 每次展开都生成三条指令，省去 CALL 和 RET。PUSHALL 本身仍会压入四个寄存器，需要 POPALL 配对。

5. **单步跟踪能把返回地址看清楚**。近调用时栈顶只有 0006H。远调用多出了一个 0744H，恰好是调用者的 CS。两次返回后 SP 都是 0080H。
