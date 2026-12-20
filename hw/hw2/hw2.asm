;=========================================================
; hw2.asm  --  作业二：打印 ASCII 表的小写字母部分
;   每行 13 个字符，共 2 行
;   实现方式一：用 loop 指令（双重循环，外层 CX 用栈保存）
;   编译: masm hw2.asm;
;         link hw2.obj;
;   运行: hw2
;=========================================================
STACK1  SEGMENT STACK
        DW 256 DUP(?)
STACK1  ENDS

CODE    SEGMENT
        ASSUME CS:CODE
START:  MOV CX, 2               ; 外层计数：2 行
        MOV BL, 'a'             ; BL 存放当前要输出的字母

L1:     PUSH CX                 ; 保存外层计数：LOOP 只认 CX，会把它改掉
        MOV CX, 13              ; 内层计数：每行 13 个字符

L2:     MOV DL, BL              ; 输出当前字母
        MOV AH, 02H
        INT 21H

        MOV DL, ' '             ; 输出一个空格做分隔
        MOV AH, 02H
        INT 21H

        INC BL                  ; 指向下一个字母
        LOOP L2                 ; CX = CX - 1，不为 0 就继续

        MOV DL, 0DH             ; 回车
        MOV AH, 02H
        INT 21H
        MOV DL, 0AH             ; 换行
        MOV AH, 02H
        INT 21H

        POP CX                  ; 恢复外层计数
        LOOP L1

DONE:   MOV AX, 4C00H
        INT 21H
CODE    ENDS
        END START
