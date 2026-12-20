;=========================================================
; hw3a.asm  --  作业三(1)：1+2+...+100，结果放在寄存器里
;   编译: masm hw3a.asm;
;         link hw3a.obj;
;   运行: hw3a
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

CODE    SEGMENT
        ASSUME CS:CODE
START:  XOR AX, AX              ; AX 做累加器（结果就放在这个寄存器里）
        MOV CX, 100             ; 加 100 次

L1:     ADD AX, CX              ; AX = AX + CX
        LOOP L1                 ; CX 从 100 递减到 1

        CALL PRINT              ; 输出 AX 的十进制形式

        MOV DL, 0DH             ; 回车换行
        MOV AH, 02H
        INT 21H
        MOV DL, 0AH
        MOV AH, 02H
        INT 21H

        MOV AX, 4C00H
        INT 21H

;--------------------------------
; PRINT：把 AX 里的无符号数按十进制输出
;   思路：反复除以 10，余数依次入栈，最后出栈输出
;--------------------------------
PRINT:  PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        MOV CX, 0               ; CX = 位数
        MOV BX, 10
P1:     XOR DX, DX              ; DIV 用的是 DX:AX，先把高 16 位清零
        DIV BX                  ; AX = 商，DX = 余数
        PUSH DX                 ; 余数（一位数字）入栈
        INC CX
        CMP AX, 0
        JNE P1
P2:     POP DX                  ; 后进先出，正好把高位先取出来
        ADD DL, '0'             ; 数字 -> ASCII
        MOV AH, 02H
        INT 21H
        LOOP P2
        POP DX
        POP CX
        POP BX
        POP AX
        RET
CODE    ENDS
        END START
