# asm-coursework-2026

同济大学软件工程专业《汇编语言》课程作业与课程项目。

全部程序为 **8086 实模式（16 位）汇编**，用 MASM 5.0 汇编、LINK 3.60 链接，在 DOSBox 0.74 的 DOS 环境下运行。

## 目录结构

```
hw/
  hw1/ … hw9/        九次作业，每次一个目录：源码、可执行文件、README
project/             课程项目：多关卡推箱子游戏
  SOKOBAN.ASM        项目源码
  SOKOBAN.EXE        可执行文件
  README.md          项目开发文档
  README.pdf         项目开发文档 PDF 版
  image/             文档配图
```

## 作业一览

| 作业 | 内容 | 主要文件 | 要点 |
|---|---|---|---|
| [hw1](hw/hw1/README.md) | helloworld | `hw1.asm` | 传统 masm/link 方式；`debug -u` 对照机器码；`debug -e` 直接写内存执行 |
| [hw2](hw/hw2/README.md) | 打印 ASCII 表 | `hw2.asm` `hw2b.asm` `hw2.c` | 每行 13 个小写字母，分别用 `loop`、条件跳转、C 实现 |
| [hw3](hw/hw3/README.md) | 求和 | `hw3a/b/c.asm` `hw3in.asm` `hw3.c` | 1+…+100，结果分别放寄存器/数据段/栈；输入 n 再求和；C 实现 |
| [hw4](hw/hw4/README.md) | 乘法指令和过程调用 | `hw4a.asm` `hw4b.asm` `hw4.c` | 九九乘法表（`CALL`/`RET`）+ 查错；C 反汇编对比全局/局部数据 |
| [hw5](hw/hw5/README.md) | 递归调用 | `hw5.asm` `hw5.c` | 递归求斐波那契数；栈空间估算与实测；记忆化 |
| [hw6](hw/hw6/README.md) | 输出日历 | `hw6.asm` `hw6.c` | 过程封装、三种传参方式、两个代码段、条件跳转步长问题 |
| [hw7](hw/hw7/README.md) | 多模块日历 | `hw7main/date/prt.asm` `hw7mac.inc` `hw7call.asm` | 三个源程序 + 宏；对比段内/跨段/跨文件的 `CALL` 机器码，单步跟踪 CS:IP:SP |
| [hw8](hw/hw8/README.md) | 工资计算 | `hw8main/calc/prt.asm` | `table` 段固定格式、32 位除法、右对齐输出；多模块 |
| [hw9](hw/hw9/README.md) | 重写溢出中断 | `hw9.asm` `hw9.c` | 重写 INT 4；用 `INTO` 而非 `JO`；CF/OF、中断向量、C 内联汇编 |

每次作业的 README 里都有题目要求截图、实现思路、关键代码、调试过程和学习心得。

## 课程项目

**基于 8086 汇编语言的多关卡推箱子游戏**（[project/README.md](project/README.md)）

- 80×25 彩色文本模式，直接写 `B800H` 显存
- 3 个关卡，方向键 / WASD 移动，支持连续撤销、重开、退出
- 纯 8086 汇编 + BIOS/DOS 中断

## 编译与运行

环境：DOSBox 0.74 + MASM 5.0 + LINK 3.60 + DEBUG。

```dos
; 单文件作业
masm hw1.asm;
link hw1.obj;
hw1

; 多模块作业（以 hw7 为例）
masm hw7main.asm;
masm hw7date.asm;
masm hw7prt.asm;
link hw7main+hw7date+hw7prt;
hw7main

; 课程项目
cd project
masm SOKOBAN.ASM;
link SOKOBAN.OBJ;
SOKOBAN
```

> 各次作业的 C 语言版本是在 Windows 下用 gcc 编译的（本机没有 16 位 DOS C 编译器），仅用于观察反汇编；汇编部分全部用 MASM 5.0 实测通过。`.OBJ` 是汇编/链接的中间产物，未上传。
