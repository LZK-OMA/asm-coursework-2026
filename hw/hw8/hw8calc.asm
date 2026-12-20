;=========================================================
; hw8calc.asm  --  作业八：把数据整理进 table 段并算人均收入
;   入口：DS = DATA 段，ES = TABLE 段
;=========================================================
        EXTRN YEARS:BYTE, INCOME:DWORD, EMP:WORD
        PUBLIC CALC

CODE    SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE            ; 数据都通过 EXTRN 的符号访问，DS 由主模块设好

CALC    PROC NEAR
        PUSH  AX
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  SI
        PUSH  BP
        PUSH  DI

        MOV   SI, OFFSET YEARS  ; SI -> 年份数组
        MOV   BP, OFFSET INCOME ; BP -> 收入数组（用 DS: 前缀访问）
        MOV   BX, OFFSET EMP    ; BX -> 雇员数组
        XOR   DI, DI            ; DI = table 段内偏移
        MOV   CX, 21

CL1:    MOV   AL, [SI]          ; 复制 4 个字节的年份
        MOV   ES:[DI], AL
        MOV   AL, [SI+1]
        MOV   ES:[DI+1], AL
        MOV   AL, [SI+2]
        MOV   ES:[DI+2], AL
        MOV   AL, [SI+3]
        MOV   ES:[DI+3], AL

        MOV   AX, DS:[BP]       ; 收入：4 个字节（低字、高字）
        MOV   ES:[DI+5], AX
        MOV   AX, DS:[BP+2]
        MOV   ES:[DI+7], AX

        MOV   AX, [BX]          ; 雇员数：2 个字节
        MOV   ES:[DI+10], AX

        ; ---- 人均收入 = 收入 / 雇员数 ----
        ; DIV 除的是 DX:AX，所以先把 32 位收入装进 DX:AX
        ; 注意：必须保证 DX < 除数，否则商超过 65535 会触发除法溢出
        MOV   AX, DS:[BP]
        MOV   DX, DS:[BP+2]
        DIV   WORD PTR [BX]     ; AX = 商（人均收入），DX = 余数
        MOV   ES:[DI+13], AX

        ADD   SI, 4             ; 年份指针 +4
        ADD   BP, 4             ; 收入指针 +4
        ADD   BX, 2             ; 雇员指针 +2
        ADD   DI, 16            ; table 内偏移 +16
        LOOP  CL1

        POP   DI
        POP   BP
        POP   SI
        POP   DX
        POP   CX
        POP   BX
        POP   AX
        RET
CALC    ENDP

CODE    ENDS
        END
