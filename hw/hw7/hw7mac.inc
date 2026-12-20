;=========================================================
; hw7mac.inc  --  作业七用到的宏
;   宏和过程的区别：宏是"文本替换"，汇编时把代码原样展开，
;   没有 CALL/RET 的开销，但每用一次代码就多一份。
;=========================================================

; 输出以 '$' 结尾的字符串
PRINTSTR MACRO MSG
         MOV  DX, OFFSET MSG
         MOV  AH, 09H
         INT  21H
         ENDM

; 输出回车换行（CRLF 由包含本文件的模块提供）
NEWLINE  MACRO
         MOV  DX, OFFSET CRLF
         MOV  AH, 09H
         INT  21H
         ENDM

; 保护/恢复四个通用寄存器
PUSHALL  MACRO
         PUSH AX
         PUSH BX
         PUSH CX
         PUSH DX
         ENDM

POPALL   MACRO
         POP  DX
         POP  CX
         POP  BX
         POP  AX
         ENDM
