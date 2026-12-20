;=========================================================
; hw4b.asm  --  作业四(2)：九九乘法表纠错
;   数据段里预置了一张 9*9 表，其中若干格被改错了；
;   逐格和 i*j 比较，把错的格子（行号 列号）打出来
;   编译: masm hw4b.asm;
;         link hw4b.obj;
;   运行: hw4b
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

DATA    SEGMENT
; 9 行 x 9 列，每行 9 个字节，按行存放
TABLE   DB  7,  2,  3,  4,  5,  6,  7,  8,  9
        DB  2,  4,  7,  8, 10, 12, 14, 16, 18
        DB  3,  6,  9, 12, 15, 18, 21, 24, 27
        DB  4,  8, 12, 16,  7, 24, 28, 32, 36
        DB  5, 10, 15, 20, 25, 30, 35, 40, 45
        DB  6, 12, 18, 24, 30,  7, 42, 48, 54
        DB  7, 14, 21, 28, 35, 42, 49, 56, 63
        DB  8, 16, 24, 32, 40, 48, 56,  7, 72
        DB  9, 18, 27, 36, 45, 54, 63, 72, 81

HEAD    DB 'x y', 0DH, 0AH, '$'
EMSG    DB 'error', 0DH, 0AH, '$'
OKMSG   DB 'accomplish!', 0DH, 0AH, '$'
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA, SS:STACK1
START:  MOV AX, DATA
        MOV DS, AX

        MOV DX, OFFSET HEAD
        MOV AH, 09H
        INT 21H

        XOR BX, BX              ; BX = 行首在 TABLE 里的偏移（0,9,18,...）
        MOV DI, 1               ; DI = 行号 i

ROW:    XOR SI, SI              ; SI = 列偏移 0..8
        MOV BP, 1               ; BP = 列号 j

COL:    MOV AL, TABLE[BX+SI]    ; 基址+变址寻址：取出表里这一格
        XOR AH, AH
        PUSH AX                 ; 先存起来，下面 MUL 要用 AX
        MOV AX, DI
        MUL BP                  ; AX = i * j
        POP DX                  ; DX = 表里的值
        CMP AX, DX
        JE  NEXT                ; 相等就是对的，跳过

        MOV AX, DI              ; 输出行号
        CALL PNUM
        MOV DL, ' '
        MOV AH, 02H
        INT 21H
        MOV AX, BP              ; 输出列号
        CALL PNUM
        MOV DL, 09H
        MOV AH, 02H
        INT 21H
        MOV DX, OFFSET EMSG
        MOV AH, 09H
        INT 21H

NEXT:   INC SI
        INC BP
        CMP BP, 9
        JBE COL                 ; j 从 1 到 9

        ADD BX, 9               ; 下一行行首
        INC DI
        CMP DI, 9
        JBE ROW                 ; i 从 1 到 9

        MOV DX, OFFSET OKMSG
        MOV AH, 09H
        INT 21H

        MOV AX, 4C00H
        INT 21H

;--------------------------------
; PNUM：把 AX 里的无符号数按十进制输出
;   保存并恢复 AX/BX/CX/DX，保证主过程的
;   BX(行偏移)、CX、DX 不被破坏
;--------------------------------
PNUM:   PUSH AX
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
