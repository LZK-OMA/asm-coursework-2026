;=========================================================
; hw1.asm  --  作业一：helloworld（传统方式）
;   源码 -> 汇编(masm) -> 链接(link) -> 可执行文件
;   编译: masm hw1.asm;
;         link hw1.obj;
;   运行: hw1
;=========================================================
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

DONE:   MOV AX, 4C00H           ; 4CH 号功能：带返回码结束程序
        INT 21H
CODE    ENDS
        END START
