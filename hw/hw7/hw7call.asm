;=========================================================
; hw7call.asm  --  作业七配套：近调用 / 远调用的对比演示
;   用 debug 单步(t)跟踪，可以清楚看到：
;     近调用 CALL：SP 减 2（只压 IP），CS 不变
;     远调用 CALL：SP 减 4（先压 CS 再压 IP），CS 改变
;     近返回 RET ：SP 加 2
;     远返回 RETF：SP 加 4
;   编译: masm hw7call.asm;
;         link hw7call;
;=========================================================
STACK1  SEGMENT STACK
        DW 64 DUP(?)
STACK1  ENDS

CODE1   SEGMENT PUBLIC 'CODE'
        ASSUME CS:CODE1, SS:STACK1
START:  MOV  AX, 1234H          ; 0000
        CALL NEARPR             ; 0003  近调用
        MOV  BX, 5678H          ; 0006
        CALL FAR PTR FARPR      ; 0009  远调用（必须显式说明 FAR）
        MOV  AX, 4C00H          ; 000E
        INT  21H                ; 0011
NEARPR  PROC NEAR               ; 0013
        MOV  CX, 1111H
        RET
NEARPR  ENDP
CODE1   ENDS

CODE2   SEGMENT PUBLIC 'CODE2'
        ASSUME CS:CODE2
FARPR   PROC FAR                ; 0000 (在 CODE2 段)
        MOV  DX, 2222H
        RET
FARPR   ENDP
CODE2   ENDS
        END START
