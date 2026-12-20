;=========================================================
; hw2b.asm  --  作业二：打印 ASCII 表的小写字母部分
;   实现方式二：用条件跳转指令（DEC + JNZ）代替 LOOP
;   好处：计数不再被 LOOP 绑定在 CX 上，外层可以用别的寄存器
;   编译: masm hw2b.asm;
;         link hw2b.obj;
;   运行: hw2b
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

CODE    SEGMENT
        ASSUME CS:CODE
START:  MOV BH, 2               ; 外层计数放 BH，不必和 CX 抢
        MOV BL, 'a'             ; BL 存放当前要输出的字母

L1:     MOV CX, 13              ; 内层计数：每行 13 个字符

L2:     MOV DL, BL              ; 输出当前字母
        MOV AH, 02H
        INT 21H

        MOV DL, ' '             ; 输出空格分隔
        MOV AH, 02H
        INT 21H

        INC BL                  ; 下一个字母
        DEC CX                  ; 手动减一
        JNZ L2                  ; 结果不为 0 就继续（条件跳转）

        MOV DL, 0DH             ; 回车
        MOV AH, 02H
        INT 21H
        MOV DL, 0AH             ; 换行
        MOV AH, 02H
        INT 21H

        DEC BH                  ; 外层计数减一
        JNZ L1

DONE:   MOV AX, 4C00H
        INT 21H
CODE    ENDS
        END START
