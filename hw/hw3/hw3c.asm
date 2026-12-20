;=========================================================
; hw3c.asm  --  作业三(1)：1+2+...+100，结果放在栈里
;   编译: masm hw3c.asm;
;         link hw3c.obj;
;   运行: hw3c
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

CODE    SEGMENT
        ASSUME CS:CODE, SS:STACK1
START:  PUSH BP
        XOR AX, AX
        PUSH AX                 ; 在栈上分配一个初值为 0 的字
        MOV BP, SP              ; [BP] 默认使用 SS
        MOV CX, 100
L1:     ADD WORD PTR [BP], CX   ; 直接累加到栈上的字
        LOOP L1
        POP AX                  ; 取出最终结果
        POP BP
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
