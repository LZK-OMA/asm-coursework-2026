;=========================================================
; hw3in.asm  --  作业三(2)：输入 1~100 的任意一个数，求和并输出
;   用 INT 21H 的 01H 号功能逐字符读入，边读边算出数值
;   编译: masm hw3in.asm;
;         link hw3in.obj;
;   运行: hw3in
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

DATA    SEGMENT
PROMPT  DB 'n (1-100): $'
CRLF    DB 0DH, 0AH, '$'
ERRMSG  DB 'bad input, need 1-100.', 0DH, 0AH, '$'
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA, SS:STACK1
START:  MOV AX, DATA
        MOV DS, AX

        MOV DX, OFFSET PROMPT
        MOV AH, 09H
        INT 21H

        XOR BX, BX              ; BX = 已经读到的数值
        XOR DI, DI              ; DI = 已经读到的位数

RD:     MOV AH, 01H             ; 01H：读一个字符并回显
        INT 21H
        CMP AL, 0DH             ; 回车表示输入结束
        JE  RDD
        CMP AL, '0'
        JB  SKIP
        CMP AL, '9'
        JA  SKIP
        SUB AL, '0'
        MOV CL, AL
        XOR CH, CH
        MOV AX, BX
        MOV SI, 10
        MUL SI                  ; DX:AX = BX * 10
        ADD AX, CX              ; 加上这一位
        MOV BX, AX
        INC DI
        CMP DI, 3               ; 1~100 最多 3 位
        JA  SKIP
        JMP RD

SKIP:   MOV AH, 01H             ; 读完错误行，避免残留字符进入命令行
        INT 21H
        CMP AL, 0DH
        JNE SKIP
        XOR BX, BX              ; 交给范围检查处理
RDD:    MOV DX, OFFSET CRLF     ; 自己补一个回车换行
        MOV AH, 09H
        INT 21H

        MOV AX, BX
        CMP AX, 1               ; 范围检查：1 <= n <= 100
        JB  BAD
        CMP AX, 100
        JA  BAD

        MOV CX, AX              ; CX = n
        XOR AX, AX              ; AX = 累加和
S1:     ADD AX, CX
        LOOP S1

        CALL PRINT
        MOV DX, OFFSET CRLF
        MOV AH, 09H
        INT 21H
        JMP EXIT

BAD:    MOV DX, OFFSET ERRMSG
        MOV AH, 09H
        INT 21H
        MOV AX, 4C01H
        INT 21H

EXIT:   MOV AX, 4C00H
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
