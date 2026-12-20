;=========================================================
; hw7main.asm  --  作业七：主模块
;   和 hw7date.asm、hw7prt.asm 一起链接：
;       masm hw7main.asm;
;       masm hw7date.asm;
;       masm hw7prt.asm;
;       link hw7main+hw7date+hw7prt;
;   三个 .OBJ 里同名的 CODE 段会被链接器合并成一个段，
;   所以主模块调 PRTCAL、输出模块调 WKCORE 都是"近调用"。
;=========================================================
INCLUDE hw7mac.inc

STACK1  SEGMENT STACK
        DW 512 DUP(?)
STACK1  ENDS

DATA    SEGMENT PUBLIC 'DATA'
MSG1    DB 'Please input year (1900-2099): $'
MSG2    DB 'Please input month (1-12): $'
MSGERR  DB 0DH, 0AH, 'bad input.', 0DH, 0AH, '$'
CRLF    DB 0DH, 0AH, '$'
YR      DW 0
MO      DW 0
DATA    ENDS

        PUBLIC CRLF
        EXTRN PRTCAL:NEAR

CODE    SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE, DS:DATA, SS:STACK1

;--------------------------------
; READNUM：读一个十进制数
;   入口 BP = 最多几位；出口 AX = 数值
;--------------------------------
READNUM PROC NEAR
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  SI
        PUSH  DI
        MOV   DI, 10
        XOR   BX, BX
        XOR   SI, SI
RN1:    MOV   AH, 01H
        INT   21H
        CMP   AL, 0DH
        JE    RN2
        CMP   AL, 0AH           ; 重定向输入可能在 CR 后带 LF
        JE    RN1
        CMP   AL, '0'
        JB    RNERR
        CMP   AL, '9'
        JA    RNERR
        SUB   AL, '0'
        MOV   CL, AL
        XOR   CH, CH
        INC   SI
        CMP   SI, BP
        JA    RNERR             ; 超长输入不能截取前几位当作有效值
        MOV   AX, BX
        MUL   DI
        ADD   AX, CX
        MOV   BX, AX
        JMP   RN1
RNERR:  XOR   BX, BX            ; 0 不在合法范围内
RNSKIP: MOV   AH, 01H           ; 丢弃错误行的剩余字符
        INT   21H
        CMP   AL, 0DH
        JNE   RNSKIP
RN2:    MOV   AX, BX
        POP   DI
        POP   SI
        POP   DX
        POP   CX
        POP   BX
        RET
READNUM ENDP

START:  MOV   AX, DATA
        MOV   DS, AX

        PRINTSTR MSG1
        MOV   BP, 4
        CALL  READNUM
        MOV   YR, AX
        CMP   AX, 1900
        JB    BAD
        CMP   AX, 2099
        JA    BAD

        NEWLINE
        PRINTSTR MSG2
        MOV   BP, 2
        CALL  READNUM
        MOV   MO, AX
        CMP   AX, 1
        JB    BAD
        CMP   AX, 12
        JA    BAD

        NEWLINE

        MOV   BX, YR
        MOV   CX, MO
        CALL  PRTCAL

        MOV   AX, 4C00H
        INT   21H

BAD:    PRINTSTR MSGERR
        MOV   AX, 4C01H
        INT   21H
CODE    ENDS
        END START
