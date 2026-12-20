;=========================================================
; hw9.asm  --  作业九：重写溢出中断服务程序（INT 4）
;
;   要点：
;     1. 用 INT 21H 的 35H/25H 号功能保存、安装 4 号中断向量
;     2. 新处理程序用 IRET 返回（不能是 RET！）
;     3. 不用 JO / JNO，改用 INTO 指令：OF=1 时自动进入 INT 4
;     4. 演示 CF（无符号溢出）和 OF（有符号溢出）是两回事
;
;   编译: masm hw9.asm;
;         link hw9.obj;
;   运行: hw9
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

DATA    SEGMENT
OLDIP   DW 0                    ; 原来的 4 号中断向量
OLDCS   DW 0
FLAG1   DW 0
FLAG2   DW 0
HIT     DB 0                    ; 中断程序只置位
HIT1    DB 0
MSG1    DB 'case 1: 0FFh + 1  -> ', 0
MSG2    DB 'case 2: 7Fh  + 1  -> ', 0
MSGCF   DB '  CF=', 0
MSGOF   DB '  OF=', 0
MSGNO   DB 'INTO: no interrupt', 0DH, 0AH, 0
MSGYES  DB 'INTO: returned from INT 4 handler', 0DH, 0AH, 0
MSGISR  DB '  >>> signed overflow detected!', 0DH, 0AH, 0
MSGDONE DB 0DH, 0AH, 'vector restored, bye.', 0DH, 0AH, 0
CRLF    DB 0DH, 0AH, 0
DATA    ENDS

CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA, SS:STACK1

START:  MOV AX, DATA
        MOV DS, AX

        ; ---- 1. 保存原来的 4 号中断向量 ----
        MOV AX, 3504H           ; 35H：取中断向量，返回 ES:BX
        INT 21H
        MOV OLDIP, BX
        MOV OLDCS, ES

        ; ---- 2. 安装新的 4 号中断向量 ----
        PUSH DS
        MOV DX, OFFSET NEW4     ; DX = 处理程序偏移
        MOV AX, CS              ; NEW4 就在本代码段里，CS 就是它的段
        MOV DS, AX
        MOV AX, 2504H           ; 25H：设置中断向量，DS:DX
        INT 21H
        POP DS

        ; 记录运算标志。PUSHF 和 POP 到内存均不改变 OF。
        MOV AL, 0FFH
        ADD AL, 1               ; AL = 00h，CF=1，OF=0
        PUSHF
        POP FLAG1
        INTO
        MOV AL, HIT
        MOV HIT1, AL

        MOV HIT, 0
        MOV AL, 7FH
        ADD AL, 1               ; AL = 80h，CF=0，OF=1
        PUSHF
        POP FLAG2
        INTO

        ; ---- 3. 恢复原来的中断向量 ----
        PUSH DS
        MOV DX, OLDIP
        MOV AX, OLDCS
        MOV DS, AX
        MOV AX, 2504H
        INT 21H
        POP DS

        ; 向量已恢复，再调用 DOS 输出两次实验的实测值
        MOV DX, OFFSET MSG1
        MOV BX, FLAG1
        MOV CL, HIT1
        CALL SHOWF
        MOV DX, OFFSET MSG2
        MOV BX, FLAG2
        MOV CL, HIT
        CALL SHOWF
        MOV DX, OFFSET MSGDONE
        CALL PSTR

        MOV AX, 4C00H
        INT 21H

;--------------------------------
; PSTR：输出 DX 指向的、以 0 结尾的字符串
;   （不用 09H 的 '$' 约定，改用手写循环，顺便复习串输出）
;--------------------------------
PSTR    PROC NEAR
        PUSH AX
        PUSH DX
        PUSH SI
        MOV SI, DX
PS1:    MOV DL, [SI]
        CMP DL, 0
        JE  PS2
        MOV AH, 02H
        INT 21H
        INC SI
        JMP PS1
PS2:    POP SI
        POP DX
        POP AX
        RET
PSTR    ENDP

;--------------------------------
; SHOWF：DX 指向标题，BX = ADD 后的 FLAGS，CL = 中断标记
;--------------------------------
SHOWF   PROC NEAR
        PUSH AX
        PUSH DX
        CALL PSTR
        MOV DX, OFFSET MSGCF
        CALL PSTR
        MOV AL, BL
        AND AL, 01H             ; bit0 = CF
        ADD AL, '0'
        MOV DL, AL
        MOV AH, 02H
        INT 21H

        MOV DX, OFFSET MSGOF
        CALL PSTR
        MOV AX, BX
        AND AX, 0800H           ; bit11 = OF
        JZ  SF0
        MOV DL, '1'
        JMP SF1
SF0:    MOV DL, '0'
SF1:    MOV AH, 02H
        INT 21H

        MOV DX, OFFSET CRLF
        CALL PSTR
        MOV DX, OFFSET MSGNO
        CMP CL, 0
        JE  REPORT
        MOV DX, OFFSET MSGISR
        CALL PSTR
        MOV DX, OFFSET MSGYES
REPORT: CALL PSTR
        POP DX
        POP AX
        RET
SHOWF   ENDP

;--------------------------------
; NEW4：新的 4 号中断服务程序
;   入口：由 CPU 在 INTO 时压入 FLAGS、CS、IP
;   出口：必须用 IRET 返回（弹回 IP、CS、FLAGS）
;--------------------------------
NEW4    PROC FAR
        PUSH AX
        PUSH DS
        MOV AX, DATA            ; 中断里 DS 不一定还指着我们的数据段
        MOV DS, AX
        MOV HIT, 1              ; 不在中断里调用 DOS
        POP DS
        POP AX
        IRET
NEW4    ENDP

CODE    ENDS
        END START
