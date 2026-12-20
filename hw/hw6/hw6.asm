;=========================================================
; hw6.asm  --  作业六：输出日历
;   输入年份(1900~2099)和月份(1~12)，输出该月月历
;   特点：
;     1. 功能封装为过程，过程中使用寄存器
;     2. 同一个功能用"寄存器 / 数据段 / 栈"三种方式传参
;     3. 用两个代码段 CODE1 / CODE2，段间用远调用(CALL FAR)
;   编译: masm hw6.asm;
;         link hw6.obj;
;   运行: hw6
;=========================================================
STACK1  SEGMENT STACK
        DW 512 DUP(?)
STACK1  ENDS

DATA    SEGMENT
MSG1    DB 'Please input year (1900-2099): $'
MSG2    DB 'Please input month (1-12): $'
MSGERR  DB 0DH, 0AH, 'bad input.', 0DH, 0AH, '$'
MSGP    DB 'param test (reg/data/stack): $'
CRLF    DB 0DH, 0AH, '$'
SP2     DB '  $'
SP3     DB '   $'
WEEK    DB 'Su Mo Tu We Th Fr Sa', 0DH, 0AH, '$'

; 12 个月名，每个固定 10 字节（9 个字符 + '$'），方便用 (m-1)*10 寻址
MONTHS  DB 'January  $'
        DB 'February $'
        DB 'March    $'
        DB 'April    $'
        DB 'May      $'
        DB 'June     $'
        DB 'July     $'
        DB 'August   $'
        DB 'September$'
        DB 'October  $'
        DB 'November $'
        DB 'December $'

MTAB    DB 31,28,31,30,31,30,31,31,30,31,30,31
YR      DW 0
MO      DW 0
W1      DW 0
W2      DW 0
W3      DW 0
WKSAV   DW 0
DATA    ENDS

;=========================================================
; CODE2：所有"干活"的过程都放这个段
;=========================================================
CODE2   SEGMENT
        ASSUME CS:CODE2, DS:DATA, SS:STACK1

;--------------------------------
; ISLEAP：判断闰年
;   入口 AX = 年，出口 AX = 1(闰) / 0(平)
;--------------------------------
ISLEAP  PROC NEAR
        PUSH BX
        PUSH CX
        PUSH DX
        MOV  CX, AX
        MOV  BX, 400
        XOR  DX, DX
        DIV  BX
        CMP  DX, 0
        JE   LEA1               ; 能被 400 整除 -> 闰年
        MOV  AX, CX
        MOV  BX, 100
        XOR  DX, DX
        DIV  BX
        CMP  DX, 0
        JE   LEA0               ; 能被 100 整除但不能被 400 整除 -> 平年
        MOV  AX, CX
        MOV  BX, 4
        XOR  DX, DX
        DIV  BX
        CMP  DX, 0
        JE   LEA1
LEA0:   XOR  AX, AX
        JMP  LEAD
LEA1:   MOV  AX, 1
LEAD:   POP  DX
        POP  CX
        POP  BX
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
        CALL  ISLEAP            ; AX 里还是年
        POP   CX
        ADD   CX, AX            ; 闰年 2 月 29 天
DSD:    MOV   AX, CX
        POP   DX
        POP   CX
        POP   BX
        RET
DAYSIN  ENDP

;--------------------------------
; WKCORE：核心算法
;   入口 BX = 年，CX = 月；出口 AX = 星期(0=星期日)
;   做法：从 1900-01-01（星期一）起数天数，再 mod 7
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
        DIV   BX                ; DX = 天数 mod 7
        MOV   AX, DX
        INC   AX                ; 1900-01-01 是星期一，所以 +1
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

;--------------------------------
; WK1：寄存器传参（段间调用）
;   入口 BX = 年，CX = 月；出口 AX = 星期
;--------------------------------
WK1     PROC FAR
        CALL  WKCORE
        RET
WK1     ENDP

;--------------------------------
; WK2：数据段传参（段间调用）
;   参数放在 YR / MO 两个变量里
;--------------------------------
WK2     PROC FAR
        PUSH  BX
        PUSH  CX
        MOV   BX, YR
        MOV   CX, MO
        CALL  WKCORE
        POP   CX
        POP   BX
        RET
WK2     ENDP

;--------------------------------
; WK3：栈传参（段间调用）
;   调用者 PUSH 月、PUSH 年，返回后由 RET 4 清栈
;   远调用压了 IP 和 CS 共 4 字节，所以参数从 [BP+6] 开始
;--------------------------------
WK3     PROC FAR
        PUSH  BP
        MOV   BP, SP
        PUSH  BX
        PUSH  CX
        MOV   BX, [BP+6]        ; 年
        MOV   CX, [BP+8]        ; 月
        CALL  WKCORE
        POP   CX
        POP   BX
        POP   BP
        RET   4
WK3     ENDP

;--------------------------------
; PNUM16：输出 AX 的十进制
;--------------------------------
PNUM16  PROC NEAR
        PUSH  AX
        PUSH  BX
        PUSH  CX
        PUSH  DX
        MOV   CX, 0
        MOV   BX, 10
N1:     XOR   DX, DX
        DIV   BX
        PUSH  DX
        INC   CX
        CMP   AX, 0
        JNE   N1
N2:     POP   DX
        ADD   DL, '0'
        MOV   AH, 02H
        INT   21H
        LOOP  N2
        POP   DX
        POP   CX
        POP   BX
        POP   AX
        RET
PNUM16  ENDP

;--------------------------------
; PNUM2：输出 AX，宽度 2（右对齐，个位数前面补空格）
;--------------------------------
PNUM2   PROC NEAR
        PUSH  BX
        PUSH  DX
        MOV   BX, AX            ; 先把要输出的数存起来
        CMP   AX, 10
        JAE   P2A
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
P2A:    MOV   AX, BX            ; 输出空格时 AX 被改过，这里恢复
        CALL  PNUM16
        POP   DX
        POP   BX
        RET
PNUM2   ENDP

;--------------------------------
; PRTTEST：把三种传参方式算出来的结果打出来
;--------------------------------
PRTTEST PROC FAR
        PUSH  AX
        PUSH  DX
        MOV   DX, OFFSET MSGP
        MOV   AH, 09H
        INT   21H
        MOV   AX, W1
        CALL  PNUM16
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
        MOV   AX, W2
        CALL  PNUM16
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
        MOV   AX, W3
        CALL  PNUM16
        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H
        POP   DX
        POP   AX
        RET
PRTTEST ENDP

;--------------------------------
; PRTCAL：打印整张月历
;   入口 BX = 年，CX = 月
;--------------------------------
PRTCAL  PROC FAR
        PUSH  BP
        MOV   BP, SP
        PUSH  AX
        PUSH  BX
        PUSH  CX
        PUSH  DX
        PUSH  SI
        PUSH  DI
        MOV   SI, BX            ; SI = 年
        MOV   DI, CX            ; DI = 月

        MOV   BX, SI            ; 先算 1 号是星期几
        MOV   CX, DI
        CALL  WKCORE
        MOV   WKSAV, AX         ; 存进内存，后面 DOS 调用会改寄存器

        MOV   AX, SI            ; 再算本月天数
        MOV   DX, DI
        CALL  DAYSIN
        MOV   CX, AX            ; CX = 本月天数

        MOV   DX, OFFSET CRLF   ; 先空一行
        MOV   AH, 09H
        INT   21H

        MOV   AX, SI            ; 输出年份
        CALL  PNUM16
        MOV   DX, OFFSET SP2    ; 两个空格
        MOV   AH, 09H
        INT   21H

        MOV   AX, DI            ; 输出月份名
        DEC   AX
        MOV   BX, 10
        MUL   BX
        MOV   BX, OFFSET MONTHS
        ADD   BX, AX
        MOV   DX, BX
        MOV   AH, 09H
        INT   21H

        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H
        MOV   DX, OFFSET WEEK   ; 星期表头
        MOV   AH, 09H
        INT   21H

        MOV   BX, WKSAV         ; 先补上 1 号前面的空格
BLLP:   CMP   BX, 0
        JE    BLD
        PUSH  BX
        MOV   DX, OFFSET SP3
        MOV   AH, 09H
        INT   21H
        POP   BX
        DEC   BX
        JMP   BLLP
BLD:    MOV   SI, 1             ; SI = 日
        MOV   DI, WKSAV         ; DI = 当前列

DAYLP:  MOV   AX, SI
        CALL  PNUM2
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
        INC   DI
        CMP   DI, 7
        JNE   DNEXT
        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H
        XOR   DI, DI
DNEXT:  INC   SI
        CMP   SI, CX
        JBE   DAYLP

        CMP   DI, 0             ; 最后一行没换行就补一个
        JE    PDONE
        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H
PDONE:  POP   DI
        POP   SI
        POP   DX
        POP   CX
        POP   BX
        POP   AX
        POP   BP
        RET
PRTCAL  ENDP

CODE2   ENDS

;=========================================================
; CODE1：主程序，负责输入和调度
;=========================================================
CODE1   SEGMENT
        ASSUME CS:CODE1, DS:DATA, SS:STACK1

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
        XOR   BX, BX            ; BX = 数值
        XOR   SI, SI            ; SI = 位数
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
        MUL   DI                ; AX = BX*10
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

        MOV   DX, OFFSET MSG1
        MOV   AH, 09H
        INT   21H
        MOV   BP, 4
        CALL  READNUM
        MOV   YR, AX
        CMP   AX, 1900
        JB    BAD
        CMP   AX, 2099
        JA    BAD

        MOV   DX, OFFSET CRLF
        MOV   AH, 09H
        INT   21H
        MOV   DX, OFFSET MSG2
        MOV   AH, 09H
        INT   21H
        MOV   BP, 2
        CALL  READNUM
        MOV   MO, AX
        CMP   AX, 1
        JB    BAD
        CMP   AX, 12
        JA    BAD

        MOV   DX, OFFSET CRLF   ; 输入完补一个换行（01H 只回显 CR 不回显 LF）
        MOV   AH, 09H
        INT   21H

        MOV   BX, YR            ; 方式一：寄存器传参
        MOV   CX, MO
        CALL  WK1
        MOV   W1, AX

        CALL  WK2               ; 方式二：数据段传参
        MOV   W2, AX

        PUSH  MO                ; 方式三：栈传参
        PUSH  YR
        CALL  WK3
        MOV   W3, AX

        CALL  PRTTEST

        MOV   BX, YR
        MOV   CX, MO
        CALL  PRTCAL

        MOV   AX, 4C00H
        INT   21H

BAD:    MOV   DX, OFFSET MSGERR
        MOV   AH, 09H
        INT   21H
        MOV   AX, 4C01H
        INT   21H
CODE1   ENDS
        END START
