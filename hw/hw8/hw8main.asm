;=========================================================
; hw8main.asm  --  作业八：工资计算（主模块）
;   数据段放着 21 年的年份/收入/雇员数；
;   table 段按每年 16 字节的固定格式存放整理后的数据；
;   人均收入 = 收入 / 雇员数（整数除法）
;
;   编译: masm hw8main.asm;
;         masm hw8calc.asm;
;         masm hw8prt.asm;
;         link hw8main+hw8calc+hw8prt;
;=========================================================
STACK1  SEGMENT STACK
        DW 512 DUP(?)
STACK1  ENDS

DATA    SEGMENT PUBLIC 'DATA'
; 21 个年份，每个 4 个字符
YEARS   DB '1975','1976','1977','1978','1979','1980','1981'
        DB '1982','1983','1984','1985','1986','1987','1988'
        DB '1989','1990','1991','1992','1993','1994','1995'

; 21 个总收入，每个是 32 位（dword）
INCOME  DD 16,22,382,1356,2390,8000,16000,24486,50065,97479
        DD 140417,197514,345980,590827,803530,1183000
        DD 1843000,2759000,3753000,4649000,5937000

; 21 个雇员数，每个是 16 位（word）
EMP     DW 3,7,9,13,28,38,130,220,476,778
        DW 1001,1442,2258,2793,4037,5635,8226,11542,14430,15257,17800
DATA    ENDS

; table 段：21 行 x 16 字节
;   +0..3  年份(4 字节 ASCII)
;   +4     空格
;   +5..8  收入(4 字节 dword)
;   +9     空格
;   +A..B  雇员数(2 字节 word)
;   +C     空格
;   +D..E  人均收入(2 字节 word)
;   +F     空格
TABLE   SEGMENT PUBLIC 'TABLESEG'
        DB 21 DUP('year summ ne ?? ')
TABLE   ENDS

        PUBLIC YEARS, INCOME, EMP
        EXTRN CALC:NEAR, PRT:NEAR

CODE    SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE, DS:DATA, ES:TABLE, SS:STACK1

START:  MOV   AX, DATA
        MOV   DS, AX
        MOV   AX, TABLE
        MOV   ES, AX            ; ES 指向 table 段

        CALL  CALC              ; 整理数据并算人均收入
        CALL  PRT               ; 打印整张表

        MOV   AX, 4C00H
        INT   21H
CODE    ENDS
        END START
