;=========================================================
; hw3b.asm  --  作业三(1)：1+2+...+100，结果放在数据段里
;   编译: masm hw3b.asm;
;         link hw3b.obj;
;   运行: hw3b
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

DATA    SEGMENT
SUM     DW 0                    ; 结果就存在这个字单元里
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA
START:  MOV AX, DATA
        MOV DS, AX

        MOV CX, 100
L1:     ADD SUM, CX             ; 直接累加到数据段的字单元
        LOOP L1

        MOV AX, SUM             ; 再从内存里读出来输出
        CALL PRINT

        MOV DL, 0DH
        MOV AH, 02H
        INT 21H
        MOV DL, 0AH
        MOV AH, 02H
        INT 21H

        MOV AX, 4C00H
        INT 21H

;--------------------------------
; PRINT：把 AX 里的无符号数按十进制输出
;--------------------------------
PRINT:  PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        MOV CX, 0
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
