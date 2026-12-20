;=========================================================
; hw4a.asm  --  作业四(1)：输出九九乘法表
;   要求：至少实现一个过程调用（CALL / RET），过程里要用到
;         主过程的寄存器资源，注意调用前后的保存和恢复
;   编译: masm hw4a.asm;
;         link hw4a.obj;
;   运行: hw4a
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

DATA    SEGMENT
MSG1    DB 'The 9mul9 table:', 0DH, 0AH, '$'
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA, SS:STACK1
START:  MOV AX, DATA
        MOV DS, AX

        MOV DX, OFFSET MSG1
        MOV AH, 09H
        INT 21H

        MOV SI, 9               ; 外层 i：9 递减到 1
ROW:    MOV CX, 1               ; 内层 j：1 递增到 i

COL:    MOV AX, SI              ; 输出 i
        CALL PNUM
        MOV DL, '*'
        MOV AH, 02H
        INT 21H
        MOV AX, CX              ; 输出 j
        CALL PNUM
        MOV DL, '='
        MOV AH, 02H
        INT 21H
        MOV AX, SI
        MUL CX                  ; AX = i * j
        CALL PNUM               ; 输出乘积
        MOV DL, 09H             ; 用制表符对齐
        MOV AH, 02H
        INT 21H

        INC CX
        CMP CX, SI
        JBE COL                 ; j <= i 就继续这一行

        MOV DL, 0DH             ; 一行结束，回车换行
        MOV AH, 02H
        INT 21H
        MOV DL, 0AH
        MOV AH, 02H
        INT 21H

        DEC SI
        JNZ ROW

        MOV AX, 4C00H
        INT 21H

;--------------------------------
; PNUM：把 AX 里的无符号数按十进制输出
;   主程序的内层计数在 CX 中，本过程也要用 CX 统计位数。
;   这里统一保存 AX/BX/CX/DX，外层计数 SI 不会被改动。
;--------------------------------
PNUM:   PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        MOV CX, 0               ; 位数
        MOV BX, 10
P1:     XOR DX, DX
        DIV BX
        PUSH DX
        INC CX
        CMP AX, 0
        JNE P1
P2:     POP DX
        ADD DL, '0'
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
