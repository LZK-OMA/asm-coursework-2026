;=========================================================
; hw8prt.asm  --  作业八：把 table 段打印出来
;   入口：DS = DATA 段，ES = TABLE 段
;   格式：四列起点为第 5、25、45、65 列（从 0 计），左对齐
;=========================================================
        PUBLIC PRT

DATA    SEGMENT PUBLIC 'DATA'
CRLF    DB 0DH, 0AH, '$'
NBUF    DB 12 DUP(0)            ; 数字转字符串的缓冲区（低位在前）
INDENT  DB 5 DUP(32), 36
GAP     DB 16 DUP(32), 36
TMPW    DW 0                    ; DEC32 里的临时单元
DATA    ENDS

CODE    SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE, DS:DATA

;--------------------------------
; DEC32：把 DX:AX 转成十进制串（低位在前）存到 NBUF
;   出口 SI = 位数
;--------------------------------
DEC32   PROC NEAR
        PUSH  AX
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  DI
        MOV   DI, OFFSET NBUF
        MOV   CX, 0
        MOV   BX, 10
D1:     MOV   TMPW, AX          ; 存低字
        MOV   AX, DX
        XOR   DX, DX
        DIV   BX                ; 高字 / 10
        PUSH  AX                ; 商的高字
        MOV   AX, TMPW          ; 低字
        DIV   BX                ; (余数:低字) / 10
        MOV   [DI], DL          ; 这一位的余数
        INC   DI
        INC   CX
        POP   DX                ; DX = 商的高字
        MOV   SI, AX
        OR    SI, DX
        JNZ   D1
        MOV   SI, CX            ; SI = 位数
        POP   DI
        POP   DX
        POP   CX
        POP   BX
        POP   AX
        RET
DEC32   ENDP

;--------------------------------
; PRW：输出 DX:AX，再补空格到 BX 列宽；BX=0 时不补空格
;--------------------------------
PRW     PROC NEAR
        PUSH  AX
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  SI
        PUSH  DI
        CALL  DEC32             ; SI = 位数
        MOV   CX, SI
        MOV   DI, OFFSET NBUF
        ADD   DI, SI
        DEC   DI                ; 指向最高位
PR2:    MOV   DL, [DI]
        ADD   DL, '0'
        MOV   AH, 02H
        INT   21H
        DEC   DI
        LOOP  PR2
        MOV   CX, BX
        SUB   CX, SI
        JLE   PRDONE
PAD:    MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
        LOOP  PAD
PRDONE:
        POP   DI
        POP   SI
        POP   DX
        POP   CX
        POP   BX
        POP   AX
        RET
PRW     ENDP

;--------------------------------
; PRT：打印整张 table
;--------------------------------
PRT     PROC NEAR
        PUSH  AX
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  SI
        PUSH  DI

        ; 仅在标准输出为字符设备时设置彩色文本屏幕
        MOV   AX, 4400H
        MOV   BX, 1
        INT   21H
        JC    READY
        TEST  DL, 80H
        JZ    READY
        MOV   AX, 0003H         ; 80x25，光标回到左上角
        INT   10H
        MOV   AX, 0600H         ; 前 21 行设为黑底亮红字
        MOV   BH, 0CH
        XOR   CX, CX
        MOV   DX, 144FH
        INT   10H
READY:  XOR   SI, SI            ; SI = table 段内偏移
        MOV   CX, 21

RL:     MOV   DX, OFFSET INDENT
        MOV   AH, 09H
        INT   21H
        MOV   DL, ES:[SI]       ; 年份 4 个字符
        MOV   AH, 02H
        INT   21H
        MOV   DL, ES:[SI+1]
        MOV   AH, 02H
        INT   21H
        MOV   DL, ES:[SI+2]
        MOV   AH, 02H
        INT   21H
        MOV   DL, ES:[SI+3]
        MOV   AH, 02H
        INT   21H

        MOV   DX, OFFSET GAP
        MOV   AH, 09H
        INT   21H
        MOV   AX, ES:[SI+5]     ; 收入（32 位）
        MOV   DX, ES:[SI+7]
        MOV   BX, 20
        CALL  PRW

        MOV   AX, ES:[SI+10]    ; 雇员数（16 位）
        XOR   DX, DX
        MOV   BX, 20
        CALL  PRW

        MOV   AX, ES:[SI+13]    ; 人均收入（16 位）
        XOR   DX, DX
        XOR   BX, BX            ; 最后一列无需补空格
        CALL  PRW

        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H

        ADD   SI, 16
        LOOP  RL

        POP   DI
        POP   SI
        POP   DX
        POP   CX
        POP   BX
        POP   AX
        RET
PRT     ENDP

CODE    ENDS
        END
