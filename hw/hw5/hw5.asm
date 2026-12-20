;=========================================================
; hw5.asm  --  作业五：递归求斐波那契数列
;   F(0)=0, F(1)=1, F(n)=F(n-1)+F(n-2)
;   输入 n（1~100），递归求 F(n) 并输出
;   编译: masm hw5.asm;
;         link hw5.obj;
;   运行: hw5
;
;   每项由 5 个字组成，低字在前。用记忆表避免重复递归。
;   输入 100 时递归最多用 800 字节，栈段预留 2KB。
;=========================================================
STACK1  SEGMENT STACK
        DW 1024 DUP(?)          ; 2KB 栈空间
STACK1  ENDS

DATA    SEGMENT
PROMPT  DB 'n (1-100): $'
MSG2    DB 'F(n) = $'
MSGSTK  DB 'stack used: $'
MSGBYTE DB ' bytes', 0DH, 0AH, '$'
MSGERR  DB 'bad input, need 1-100.', 0DH, 0AH, '$'
CRLF    DB 0DH, 0AH, '$'

; MEM[n] 的字节偏移为 n*10。前两项分别是 0 和 1。
MEM     DW 5 DUP(0), 1, 4 DUP(0), 495 DUP(0)
READY   DB 1,1,99 DUP(0)
BUF     DW 5 DUP(0)             ; 十进制转换用的副本
MINSP   DW 0FFFFH               ; 递归过程中出现过的最低 SP
INITSP  DW 0                    ; 主程序开始时的 SP
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA, SS:STACK1
START:  MOV AX, DATA
        MOV DS, AX
        MOV INITSP, SP          ; 记下栈顶，后面算"用了多少栈"

        MOV DX, OFFSET PROMPT
        MOV AH, 09H
        INT 21H

        ; ---- 读入 n（逐字符，遇回车结束）----
        XOR BX, BX
        XOR DI, DI
RD:     MOV AH, 01H
        INT 21H
        CMP AL, 0DH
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
        MUL SI
        ADD AX, CX
        MOV BX, AX
        INC DI
        CMP DI, 3
        JA  SKIP
        JMP RD
SKIP:   MOV AH, 01H             ; 读完错误行，避免残留字符进入命令行
        INT 21H
        CMP AL, 0DH
        JNE SKIP
        XOR BX, BX              ; 交给范围检查处理
RDD:    MOV DX, OFFSET CRLF
        MOV AH, 09H
        INT 21H

        CMP BX, 1
        JB  BAD
        CMP BX, 100
        JA  BAD

        CALL FIB                ; 入口 BX = n，结果写入 MEM
        MOV DX, OFFSET MSG2
        MOV AH, 09H
        INT 21H
        MOV AX, BX
        MOV CX, 10
        MUL CX
        MOV SI, AX
        CALL PNUM80
        MOV DX, OFFSET CRLF
        MOV AH, 09H
        INT 21H

        ; ---- 报告栈用量 ----
        MOV DX, OFFSET MSGSTK
        MOV AH, 09H
        INT 21H
        MOV AX, INITSP
        SUB AX, MINSP           ; 用了多少字节
        CALL PNUM16
        MOV DX, OFFSET MSGBYTE
        MOV AH, 09H
        INT 21H
        JMP EXIT

BAD:    MOV DX, OFFSET MSGERR
        MOV AH, 09H
        INT 21H
        MOV AX, 4C01H
        INT 21H

EXIT:   MOV AX, 4C00H
        INT 21H

;--------------------------------
; FIB：BX = n。近调用返回地址和 BX、CX、SI 共占 8 字节。
; 返回后 BX 不变，结果在 MEM[n*10] 开始的 5 个字中。
FIB:    PUSH BX
        PUSH CX
        PUSH SI
        CMP  SP, MINSP
        JAE  F1
        MOV  MINSP, SP
F1:     CMP  READY[BX], 0       ; F(0)、F(1) 和已算过的项直接返回
        JNE  FDONE

        DEC  BX
        CALL FIB                ; F(n-1)
        DEC  BX
        CALL FIB                ; F(n-2)
        ADD  BX, 2              ; 恢复本层的 n
        MOV  AX, BX
        MOV  CX, 10
        MUL  CX
        MOV  SI, AX             ; SI = 10*n
        MOV  CX, 5
        CLC                     ; 最低字没有输入进位
ADDLIMB:   MOV  AX, MEM[SI-10]
        ADC  AX, MEM[SI-20]
        MOV  MEM[SI], AX
        LEA  SI, [SI+2]         ; LEA 和 LOOP 都不改 CF
        LOOP ADDLIMB
        MOV  READY[BX], 1

FDONE:  POP  SI
        POP  CX
        POP  BX
        RET

;--------------------------------
; PNUM80：从最高字开始长除以 10，余数依次压栈，最后倒序输出
;--------------------------------
PNUM80: PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI
        PUSH DI
        XOR  DI, DI
        MOV  CX, 5
COPYW:  MOV  AX, MEM[SI]
        MOV  BUF[DI], AX
        ADD  SI, 2
        ADD  DI, 2
        LOOP COPYW

        XOR  DI, DI             ; 十进制位数
        MOV  BX, 10
N1:     XOR  DX, DX             ; 每轮只在最高字之前清余数
        MOV  SI, 8
        MOV  CX, 5
N2:     MOV  AX, BUF[SI]
        DIV  BX                 ; DX:AX = 上一字的余数和当前字
        MOV  BUF[SI], AX
        SUB  SI, 2
        LOOP N2
        PUSH DX
        INC  DI
        MOV  AX, BUF
        OR   AX, BUF[2]
        OR   AX, BUF[4]
        OR   AX, BUF[6]
        OR   AX, BUF[8]
        JNZ  N1                 ; 商还有非零字
N3:     POP  DX
        ADD  DL, '0'
        MOV  AH, 02H
        INT  21H
        DEC  DI
        JNZ  N3
        POP  DI
        POP  SI
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET

;--------------------------------
; PNUM16：输出 AX 的十进制（无符号 16 位）
;--------------------------------
PNUM16: PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        MOV  CX, 0
        MOV  BX, 10
M1:     XOR  DX, DX
        DIV  BX
        PUSH DX
        INC  CX
        CMP  AX, 0
        JNE  M1
M2:     POP  DX
        ADD  DL, '0'
        MOV  AH, 02H
        INT 21H
        LOOP M2
        POP  DX
        POP  CX
        POP  BX
        POP  AX
        RET
CODE    ENDS
        END START
