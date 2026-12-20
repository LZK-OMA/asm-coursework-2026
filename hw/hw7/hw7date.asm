;=========================================================
; hw7date.asm  --  作业七：日期计算模块
;   对外提供三个过程：ISLEAP / DAYSIN / WKCORE
;   本模块和 hw7main.asm 用同名的 CODE 段，链接后合并成一个段，
;   所以主模块调用它们用的是"近调用"(E8)，不改变 CS。
;=========================================================
DATA    SEGMENT PUBLIC 'DATA'
MTAB    DB 31,28,31,30,31,30,31,31,30,31,30,31
DATA    ENDS

        PUBLIC ISLEAP, DAYSIN, WKCORE

CODE    SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE, DS:DATA

;--------------------------------
; ISLEAP：判断闰年
;   入口 AX = 年，出口 AX = 1(闰) / 0(平)
;--------------------------------
ISLEAP  PROC NEAR
        PUSH  BX
        PUSH  CX
        PUSH  DX
        MOV   CX, AX
        MOV   BX, 400
        XOR   DX, DX
        DIV   BX
        CMP   DX, 0
        JE    LEA1
        MOV   AX, CX
        MOV   BX, 100
        XOR   DX, DX
        DIV   BX
        CMP   DX, 0
        JE    LEA0
        MOV   AX, CX
        MOV   BX, 4
        XOR   DX, DX
        DIV   BX
        CMP   DX, 0
        JE    LEA1
LEA0:   XOR   AX, AX
        JMP   LEAD
LEA1:   MOV   AX, 1
LEAD:   POP   DX
        POP   CX
        POP   BX
        RET
ISLEAP  ENDP

;--------------------------------
; DAYSIN：求某年某月有多少天
;   入口 AX = 年，DX = 月；出口 AX = 天数
;--------------------------------
DAYSIN  PROC NEAR
        PUSH  BX
        PUSH  CX
        PUSH  DX
        MOV   CX, DX
        DEC   CX
        MOV   BX, OFFSET MTAB
        ADD   BX, CX
        MOV   CL, [BX]
        XOR   CH, CH
        CMP   DX, 2
        JNE   DSD
        PUSH  CX
        CALL  ISLEAP
        POP   CX
        ADD   CX, AX
DSD:    MOV   AX, CX
        POP   DX
        POP   CX
        POP   BX
        RET
DAYSIN  ENDP

;--------------------------------
; WKCORE：算某年某月 1 号是星期几
;   入口 BX = 年，CX = 月；出口 AX = 0(星期日)..6
;--------------------------------
WKCORE  PROC NEAR
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  SI
        PUSH  DI
        XOR   DI, DI            ; DI = 星期偏移累计值
        MOV   SI, 1900
YLP:    CMP   SI, BX
        JAE   YDN
        MOV   AX, SI
        CALL  ISLEAP
        INC   DI                ; 365 mod 7 = 1，只累加星期偏移
        ADD   DI, AX
        INC   SI
        JMP   YLP
YDN:    MOV   SI, 1
MLP:    CMP   SI, CX
        JAE   MDN
        MOV   AX, BX
        MOV   DX, SI
        CALL  DAYSIN
        ADD   DI, AX
        INC   SI
        JMP   MLP
MDN:    MOV   AX, DI
        XOR   DX, DX
        MOV   BX, 7
        DIV   BX
        MOV   AX, DX
        INC   AX
        CMP   AX, 7
        JB    WKD
        SUB   AX, 7
WKD:    POP   DI
        POP   SI
        POP   DX
        POP   CX
        POP   BX
        RET
WKCORE  ENDP

CODE    ENDS
        END
