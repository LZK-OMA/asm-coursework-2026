;=========================================================
; hw7prt.asm  --  作业七：输出模块
;   CODE  段（与主模块同名，链接后合并）：PRTCAL
;   CODE2 段（独立）：PNUM16 / PNUM2
;   所以 PRTCAL 调 PNUM16 是"远调用"(9A)，会改变 CS；
;   而主模块调 PRTCAL 是"近调用"(E8)，不改 CS。
;=========================================================
INCLUDE hw7mac.inc

        EXTRN CRLF:BYTE
        EXTRN WKCORE:NEAR, DAYSIN:NEAR
        PUBLIC PRTCAL, PNUM16, PNUM2

DATA    SEGMENT PUBLIC 'DATA'
SP2     DB '  $'
SP3     DB '   $'
WEEK    DB 'Su Mo Tu We Th Fr Sa', 0DH, 0AH, '$'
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
DATA    ENDS

;---------------------------------------------------------
; CODE2：独立的代码段，只放输出数字的小过程
;---------------------------------------------------------
CODE2   SEGMENT PUBLIC 'CODE2'
        ASSUME CS:CODE2, DS:DATA

; PNUM16：输出 AX 的十进制
PNUM16  PROC FAR
        PUSHALL
        PUSH  SI
        MOV   SI, 0
        MOV   BX, 10
N1:     XOR   DX, DX
        DIV   BX
        PUSH  DX
        INC   SI
        CMP   AX, 0
        JNE   N1
N2:     POP   DX
        ADD   DL, '0'
        MOV   AH, 02H
        INT   21H
        DEC   SI
        JNZ   N2
        POP   SI
        POPALL
        RET
PNUM16  ENDP

; PNUM2：输出 AX，宽度 2（个位数前面补空格）
PNUM2   PROC FAR
        PUSH  BX
        PUSH  DX
        MOV   BX, AX
        CMP   AX, 10
        JAE   P2A
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
P2A:    MOV   AX, BX
        CALL  PNUM16
        POP   DX
        POP   BX
        RET
PNUM2   ENDP

CODE2   ENDS

;---------------------------------------------------------
; CODE：与主模块合并的代码段
;---------------------------------------------------------
CODE    SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE, DS:DATA

;--------------------------------
; PRTCAL：打印整张月历
;   入口 BX = 年，CX = 月
;--------------------------------
PRTCAL  PROC NEAR
        PUSH  BP
        PUSHALL
        PUSH  SI
        PUSH  DI
        MOV   SI, BX            ; SI = 年
        MOV   DI, CX            ; DI = 月

        MOV   BX, SI            ; 算 1 号是星期几
        MOV   CX, DI
        CALL  WKCORE
        MOV   BP, AX            ; BP 暂存起始星期

        MOV   AX, SI            ; 求本月天数
        MOV   DX, DI
        CALL  DAYSIN
        PUSH  AX                ; 栈上暂存本月天数

        NEWLINE
        MOV   AX, SI            ; 年份
        CALL  PNUM16
        PRINTSTR SP2
        MOV   AX, DI            ; 月份名
        DEC   AX
        MOV   BX, 10
        MUL   BX
        MOV   BX, OFFSET MONTHS
        ADD   BX, AX
        MOV   DX, BX
        MOV   AH, 09H
        INT   21H
        NEWLINE
        PRINTSTR WEEK

        MOV   BX, BP            ; 补 1 号前面的空格
BLLP:   CMP   BX, 0
        JE    BLD
        PUSH  BX
        PRINTSTR SP3
        POP   BX
        DEC   BX
        JMP   BLLP
BLD:    POP   CX                ; CX = 本月天数
        MOV   SI, 1             ; SI = 日
        MOV   DI, BP            ; DI = 当前列

DAYLP:  MOV   AX, SI
        CALL  PNUM2
        MOV   DL, ' '
        MOV   AH, 02H
        INT   21H
        INC   DI
        CMP   DI, 7
        JNE   DNEXT
        NEWLINE
        XOR   DI, DI
DNEXT:  INC   SI
        CMP   SI, CX
        JBE   DAYLP

        CMP   DI, 0
        JE    PDONE
        NEWLINE
PDONE:  POP   DI
        POP   SI
        POPALL
        POP   BP
        RET
PRTCAL  ENDP

CODE    ENDS
        END
