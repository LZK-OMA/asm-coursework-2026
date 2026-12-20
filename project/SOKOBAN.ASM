; ============================================================
; SOKOBAN.ASM  --  8086 / MASM 5.0 / DOS 实模式推箱子游戏
;
; 汇编: MASM 5.0
; 连接: LINK 3.60
; 运行: DOSBox 0.74
;
; 设计要点:
;   1. 静态地图 WALL_MAP / GOAL_MAP 与动态状态 BOX_MAP / 玩家位置分开保存。
;   2. 每关地图由字符行装入，目标点一旦建立就不会被箱子移动破坏。
;   3. 每一步成功移动前保存撤销记录，撤销可恢复玩家、箱子和步数。
;   4. 仅使用 8086 指令；移位次数大于 1 时统一使用 CL。
; ============================================================

VIDEO_SEG       EQU 0B800H
SCREEN_WIDTH    EQU 80
SCREEN_HEIGHT   EQU 25

MAP_COLS        EQU 16
MAP_ROWS        EQU 12
MAP_SIZE        EQU MAP_COLS * MAP_ROWS
MAP_TOP         EQU 3
MAP_LEFT        EQU 2

LEVEL_COUNT     EQU 3
MAX_UNDO        EQU 1024        ; 环形下标使用掩码，容量须是 2 的幂
UNDO_SIZE       EQU 8

ATTR_NORMAL     EQU 07H
ATTR_TITLE      EQU 0EH
ATTR_STATUS     EQU 0FH
ATTR_HINT       EQU 07H
ATTR_WALL       EQU 70H
ATTR_GOAL       EQU 0EH
ATTR_BOX        EQU 0AH
ATTR_BOX_GOAL   EQU 0CH
ATTR_PLAYER     EQU 0FH
ATTR_PLAYER_GOAL EQU 0BH

; ------------------------------------------------------------
; 栈段
; ------------------------------------------------------------
STACK1  SEGMENT STACK 'STACK'
        DW 512 DUP(?)
STACK1  ENDS

; ------------------------------------------------------------
; 数据段
; ------------------------------------------------------------
DATA    SEGMENT

; ---- 视频状态 ----
OLD_MODE        DB 0
EXIT_FLAG       DB 0

; ---- 当前关卡状态 ----
CUR_LEVEL       DB 0
LEVEL_W         DB 0
LEVEL_H         DB 0
PLAYER_R        DB 0
PLAYER_C        DB 0
PLAYER_FOUND    DB 0
BOX_COUNT       DB 0
GOAL_COUNT      DB 0
STEP_COUNT      DW 0
UNDO_DEPTH      DW 0

; ---- 移动与撤销临时变量 ----
DIR_R           DB 0
DIR_C           DB 0
TGT_R           DB 0
TGT_C           DB 0
BOX_NR          DB 0
BOX_NC          DB 0
UNDO_PR         DB 0
UNDO_PC         DB 0
UNDO_FLAG       DB 0
UNDO_BR         DB 0
UNDO_BC         DB 0
UNDO_NR         DB 0
UNDO_NC         DB 0

; ---- 绘制循环临时变量 ----
ROW_INDEX       DB 0
COL_INDEX       DB 0
TXT_ROW         DB 0
TXT_COL         DB 0
TXT_ATTR        DB 0
CHAR_TMP        DB 0

; ---- 静态地图: 1=墙 / 1=目标点 ----
WALL_MAP        DB MAP_SIZE DUP(0)
GOAL_MAP        DB MAP_SIZE DUP(0)

; ---- 动态地图: 1=箱子 ----
BOX_MAP         DB MAP_SIZE DUP(0)

; ---- 撤销栈 ----
; 每条记录 8 字节:
;   +0 玩家旧行  +1 玩家旧列  +2 是否推箱
;   +3 箱子旧行  +4 箱子旧列  +5 箱子新行  +6 箱子新列
UNDO_BUF        DB MAX_UNDO * UNDO_SIZE DUP(0)

; ---- 十进制输出除数表 ----
DEC_DIVS        DW 10000,1000,100,10,1

; ---- 界面文字（DOS 下只使用 ASCII）----
STR_TITLE       DB 'SOKOBAN 8086 - ASSEMBLY COURSE PROJECT',0
STR_LEVEL       DB 'LEVEL ',0
STR_SLASH       DB ' / ',0
STR_STEPS       DB '    STEPS ',0
STR_MOVE        DB 'MOVE: W A S D  or  ARROW KEYS',0
STR_KEYS        DB 'R: RESTART    Z: UNDO    ESC: QUIT',0
STR_HELP        DB 'Push every $ onto a .   Box on goal: *',0
STR_LEGEND      DB '# wall   $ box   . goal   @ player   * box on goal',0
STR_START       DB 'Use WASD or arrows. Good luck!',0
STR_BLOCKED     DB 'Blocked by a wall or box.',0
STR_PUSHBLOCK   DB 'That box cannot be pushed there.',0
STR_UNDOOK      DB 'Last move undone.',0
STR_UNDONONE    DB 'Nothing to undo.',0
STR_RESTART     DB 'Level restarted.',0
STR_MOVED       DB 'Keep going.',0
STR_PUSHED      DB 'Box pushed.',0
STR_WIN         DB 'LEVEL COMPLETE!  ESC to quit, any other key for next level.',0
STR_FINAL       DB 'CONGRATULATIONS!  All levels complete!',0
STR_FINAL2      DB 'Press any key to return to DOS.',0
STR_LOADERR     DB 'LEVEL DATA ERROR - press any key.',0

; ---- 关卡数据 ----
; 格式: 宽, 高, 每行以 0 结尾, 最后以 0FFH 结束
;   # 墙   . 目标   $ 箱子   * 箱子在目标上   @ 玩家   + 玩家在目标上
LEVEL_PTRS      DW L1_DATA,L2_DATA,L3_DATA

L1_DATA DB 9,8
        DB '#########',0
        DB '#       #',0
        DB '#  . .  #',0
        DB '#  $ $  #',0
        DB '#   @   #',0
        DB '#  $ .  #',0
        DB '#       #',0
        DB '#########',0
        DB 0FFH

L2_DATA DB 10,9
        DB '##########',0
        DB '#        #',0
        DB '# .    . #',0
        DB '#  $  $  #',0
        DB '#        #',0
        DB '#  $  $  #',0
        DB '# .    . #',0
        DB '#   @    #',0
        DB '##########',0
        DB 0FFH

L3_DATA DB 10,9
        DB '##########',0
        DB '#   #    #',0
        DB '# . # .  #',0
        DB '#  $# $  #',0
        DB '#   #    #',0
        DB '#  $   $ #',0
        DB '# . # .  #',0
        DB '#   # @  #',0
        DB '##########',0
        DB 0FFH

DATA    ENDS

; ------------------------------------------------------------
; 代码段
; ------------------------------------------------------------
CODE    SEGMENT
        ASSUME CS:CODE, DS:DATA, SS:STACK1

; ============================================================
; 主程序
; ============================================================
START:
        MOV AX, DATA
        MOV DS, AX
        MOV ES, AX
        MOV EXIT_FLAG, 0
        MOV CUR_LEVEL, 0

        CALL SaveVideo
        CALL InitVideo
        CALL LoadLevel
        CALL DrawAll

MAIN_LOOP:
        CALL ReadKey
        CMP AL, 1BH
        JE  EXIT_GAME
        CALL HandleKey
        CMP EXIT_FLAG, 0
        JNE EXIT_GAME
        JMP MAIN_LOOP

EXIT_GAME:
        CALL RestoreVideo
        MOV AX, 4C00H
        INT 21H

; ============================================================
; SaveVideo
; 功能: 保存进入游戏前的显示模式。
; 入口: 无
; 出口: OLD_MODE
; 影响: AX, BH（当前显示页）
; ============================================================
SaveVideo PROC
        MOV AH, 0FH
        INT 10H
        MOV OLD_MODE, AL
        RET
SaveVideo ENDP

; ============================================================
; InitVideo
; 功能: 切换到 80x25 彩色文本模式，并隐藏光标。
; 入口: 无
; 出口: 无
; 影响: AX, CX
; ============================================================
InitVideo PROC
        MOV AX, 0003H
        INT 10H
        MOV AH, 01H
        MOV CX, 2000H
        INT 10H
        RET
InitVideo ENDP

; ============================================================
; RestoreVideo
; 功能: 设置可见光标；进入前不是模式 3 时，重新设置原模式号。
;       若进入前就是 80x25 文本模式，则保留最终游戏画面，
;       只把光标放到屏幕底部，便于 DOS 提示符继续输出。
; 入口: OLD_MODE
; 出口: 无
; 影响: AX, BH, CX, DX
; ============================================================
RestoreVideo PROC
        MOV AH, 01H
        MOV CX, 0607H
        INT 10H
        MOV AH, 02H
        MOV BH, 0
        MOV DX, 1600H
        INT 10H
        CMP OLD_MODE, 3
        JE  RV_DONE
        MOV AL, OLD_MODE
        MOV AH, 0
        INT 10H
RV_DONE:
        RET
RestoreVideo ENDP

; ============================================================
; ReadKey
; 功能: 读取一个键。使用 DOS 08H 功能，不回显，并支持重定向
;       输入，便于自动测试；方向键会先返回 00H 再返回扫描码。
; 入口: 无
; 出口: AL=ASCII（扩展键为 0），AH=扫描码（普通键为 0）
; 影响: AX
; ============================================================
ReadKey PROC
        MOV AH, 08H
        INT 21H
        OR  AL, AL
        JNZ RK_NORMAL
        MOV AH, 08H
        INT 21H
        MOV AH, AL
        XOR AL, AL
        RET
RK_NORMAL:
        MOV AH, 0
        RET
ReadKey ENDP

; ============================================================
; HandleKey
; 功能: 把按键翻译为移动/重开/撤销动作。
; 入口: AL=ASCII, AH=扫描码
; 出口: 无
; 影响: 调用相关子程序
; ============================================================
HandleKey PROC
        OR  AL, AL
        JNZ HK_ASCII

        CMP AH, 48H
        JE  HK_UP
        CMP AH, 50H
        JE  HK_DOWN
        CMP AH, 4BH
        JE  HK_LEFT
        CMP AH, 4DH
        JE  HK_RIGHT
        RET

HK_ASCII:
        AND AL, 0DFH             ; 小写字母转大写
        CMP AL, 'W'
        JE  HK_UP
        CMP AL, 'A'
        JE  HK_LEFT
        CMP AL, 'S'
        JE  HK_DOWN
        CMP AL, 'D'
        JE  HK_RIGHT
        CMP AL, 'R'
        JE  HK_RESTART
        CMP AL, 'Z'
        JE  HK_UNDO
        RET

HK_UP:
        MOV DIR_R, -1
        MOV DIR_C, 0
        JMP HK_MOVE
HK_DOWN:
        MOV DIR_R, 1
        MOV DIR_C, 0
        JMP HK_MOVE
HK_LEFT:
        MOV DIR_R, 0
        MOV DIR_C, -1
        JMP HK_MOVE
HK_RIGHT:
        MOV DIR_R, 0
        MOV DIR_C, 1
HK_MOVE:
        CALL TryMove
        RET
HK_RESTART:
        CALL RestartLevel
        RET
HK_UNDO:
        CALL UndoMove
        RET
HandleKey ENDP

; ============================================================
; CellOffset
; 功能: 计算地图单元偏移 = row * 16 + col。
; 入口: AX=row, BX=col
; 出口: DI=偏移
; 影响: AX, CX, DI（BX 不变）
; ============================================================
CellOffset PROC
        MOV CL, 4
        SHL AX, CL
        ADD AX, BX
        MOV DI, AX
        RET
CellOffset ENDP

; ============================================================
; LoadLevel
; 功能: 按 CUR_LEVEL 装入关卡；重建静态地图和目标点，
;       重置箱子、玩家、步数和撤销栈。
; 入口: CUR_LEVEL
; 出口: 关卡状态变量
; 影响: 大部分寄存器
; ============================================================
LoadLevel PROC
        PUSH ES
        MOV AX, DS
        MOV ES, AX
        CLD

        MOV DI, OFFSET WALL_MAP
        MOV CX, MAP_SIZE
        XOR AL, AL
        REP STOSB

        MOV DI, OFFSET GOAL_MAP
        MOV CX, MAP_SIZE
        XOR AL, AL
        REP STOSB

        MOV DI, OFFSET BOX_MAP
        MOV CX, MAP_SIZE
        XOR AL, AL
        REP STOSB

        MOV STEP_COUNT, 0
        MOV UNDO_DEPTH, 0
        MOV BOX_COUNT, 0
        MOV GOAL_COUNT, 0
        MOV PLAYER_FOUND, 0

        CMP CUR_LEVEL, LEVEL_COUNT
        JB  LL_LEVEL_OK
        JMP LL_ERROR
LL_LEVEL_OK:

        MOV AL, CUR_LEVEL
        MOV AH, 0
        SHL AX, 1
        MOV BX, AX
        MOV SI, LEVEL_PTRS[BX]

        MOV AL, [SI]
        MOV LEVEL_W, AL
        INC SI
        MOV AL, [SI]
        MOV LEVEL_H, AL
        INC SI

        CMP LEVEL_W, 0
        JNE LL_SIZE1
        JMP LL_ERROR
LL_SIZE1:
        CMP LEVEL_H, 0
        JNE LL_SIZE2
        JMP LL_ERROR
LL_SIZE2:
        CMP LEVEL_W, MAP_COLS
        JBE LL_SIZE3
        JMP LL_ERROR
LL_SIZE3:
        CMP LEVEL_H, MAP_ROWS
        JBE LL_SIZE4
        JMP LL_ERROR
LL_SIZE4:

        MOV ROW_INDEX, 0
LL_ROW_LOOP:
        MOV AL, ROW_INDEX
        CMP AL, LEVEL_H
        JB  LL_ROW_OK
        JMP LL_ROWS_DONE
LL_ROW_OK:
        MOV COL_INDEX, 0

LL_COL_LOOP:
        MOV AL, COL_INDEX
        CMP AL, LEVEL_W
        JB  LL_COL_OK
        JMP LL_ROW_END
LL_COL_OK:

        MOV AL, [SI]
        INC SI
        OR  AL, AL
        JNZ LL_CHAR_OK
        JMP LL_ERROR
LL_CHAR_OK:
        MOV DL, AL

        MOV AL, ROW_INDEX
        MOV AH, 0
        MOV CL, 4
        SHL AX, CL
        MOV DI, AX
        MOV AL, COL_INDEX
        MOV AH, 0
        ADD DI, AX
        MOV AL, DL

        CMP AL, '#'
        JE  LL_WALL
        CMP AL, '.'
        JE  LL_GOAL
        CMP AL, '$'
        JE  LL_BOX
        CMP AL, '*'
        JE  LL_BOX_GOAL
        CMP AL, '@'
        JE  LL_PLAYER
        CMP AL, '+'
        JE  LL_PLAYER_GOAL
        CMP AL, ' '
        JE  LL_NEXT
        JMP LL_ERROR

LL_WALL:
        MOV BYTE PTR WALL_MAP[DI], 1
        JMP LL_NEXT
LL_GOAL:
        MOV BYTE PTR GOAL_MAP[DI], 1
        INC GOAL_COUNT
        JMP LL_NEXT
LL_BOX:
        MOV BYTE PTR BOX_MAP[DI], 1
        INC BOX_COUNT
        JMP LL_NEXT
LL_BOX_GOAL:
        MOV BYTE PTR BOX_MAP[DI], 1
        MOV BYTE PTR GOAL_MAP[DI], 1
        INC BOX_COUNT
        INC GOAL_COUNT
        JMP LL_NEXT
LL_PLAYER:
        MOV AL, ROW_INDEX
        MOV PLAYER_R, AL
        MOV AL, COL_INDEX
        MOV PLAYER_C, AL
        INC PLAYER_FOUND
        JMP LL_NEXT
LL_PLAYER_GOAL:
        MOV AL, ROW_INDEX
        MOV PLAYER_R, AL
        MOV AL, COL_INDEX
        MOV PLAYER_C, AL
        MOV BYTE PTR GOAL_MAP[DI], 1
        INC GOAL_COUNT
        INC PLAYER_FOUND

LL_NEXT:
        INC COL_INDEX
        JMP LL_COL_LOOP

LL_ROW_END:
        CMP BYTE PTR [SI], 0
        JNE LL_ERROR
        INC SI
        INC ROW_INDEX
        JMP LL_ROW_LOOP

LL_ROWS_DONE:
        CMP BYTE PTR [SI], 0FFH
        JNE LL_ERROR
        CMP PLAYER_FOUND, 1
        JNE LL_ERROR
        MOV AL, BOX_COUNT
        CMP AL, GOAL_COUNT
        JNE LL_ERROR
        OR  AL, AL
        JZ  LL_ERROR

        POP ES
        RET

LL_ERROR:
        POP ES
        MOV SI, OFFSET STR_LOADERR
        CALL DrawMessage
        CALL ReadKey
        CALL RestoreVideo
        MOV AX, 4C01H
        INT 21H
LoadLevel ENDP

; ============================================================
; ScreenOffset
; 功能: 计算文本屏幕偏移 = row * 160 + col * 2。
; 入口: AL=行, BL=列
; 出口: DI=显存偏移
; 影响: AX, BX, CX, DX, DI
; ============================================================
ScreenOffset PROC
        MOV AH, 0
        MOV DX, AX
        MOV CL, 7
        SHL AX, CL              ; row * 128
        MOV CL, 5
        SHL DX, CL              ; row * 32
        ADD AX, DX              ; row * 160
        MOV BH, 0
        SHL BX, 1               ; col * 2
        ADD AX, BX
        MOV DI, AX
        RET
ScreenOffset ENDP

; ============================================================
; ClearScreen
; 功能: 用空格填满整个 80x25 屏幕。
; 入口: 无
; 出口: 无
; 影响: AX, CX, DI, ES 均恢复，DF 清零
; ============================================================
ClearScreen PROC
        PUSH AX
        PUSH CX
        PUSH DI
        PUSH ES
        MOV AX, VIDEO_SEG
        MOV ES, AX
        XOR DI, DI
        MOV AX, 0720H
        MOV CX, 2000
        CLD
        REP STOSW
        POP ES
        POP DI
        POP CX
        POP AX
        RET
ClearScreen ENDP

; ============================================================
; ClearLine
; 功能: 用空格清空一整行。
; 入口: AL=行号
; 出口: 无
; 影响: DX（ScreenOffset），DF 清零；AX, BX, CX, DI, ES 均恢复
; ============================================================
ClearLine PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DI
        PUSH ES
        MOV BL, 0
        CALL ScreenOffset
        MOV AX, VIDEO_SEG
        MOV ES, AX
        MOV AX, 0720H
        MOV CX, SCREEN_WIDTH
        CLD
        REP STOSW
        POP ES
        POP DI
        POP CX
        POP BX
        POP AX
        RET
ClearLine ENDP

; ============================================================
; ClearMapArea
; 功能: 清空 MAP_ROWS x MAP_COLS 的地图显示区域。
; 入口: 无
; 出口: 无
; 影响: DX（ScreenOffset），DF 清零；AX, BX, CX, DI, ES 均恢复
; ============================================================
ClearMapArea PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DI
        PUSH ES
        MOV AX, VIDEO_SEG
        MOV ES, AX
        MOV ROW_INDEX, 0
CMA_ROW:
        MOV AL, ROW_INDEX
        ADD AL, MAP_TOP
        MOV BL, MAP_LEFT
        CALL ScreenOffset
        MOV AX, 0720H
        MOV CX, MAP_COLS
        CLD
        REP STOSW
        INC ROW_INDEX
        CMP ROW_INDEX, MAP_ROWS
        JB  CMA_ROW
        POP ES
        POP DI
        POP CX
        POP BX
        POP AX
        RET
ClearMapArea ENDP

; ============================================================
; PrintChar
; 功能: 在当前文本光标处输出一个字符并右移光标。
; 入口: AL=字符
; 出口: TXT_COL 加 1
; 影响: CHAR_TMP；AX, BX, CX, DX, DI, ES 均恢复
; ============================================================
PrintChar PROC
        PUSH AX
        MOV CHAR_TMP, AL
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH DI
        PUSH ES
        MOV AL, TXT_ROW
        MOV BL, TXT_COL
        CALL ScreenOffset
        MOV DX, VIDEO_SEG
        MOV ES, DX
        MOV AL, CHAR_TMP
        MOV AH, TXT_ATTR
        MOV ES:[DI], AX
        INC TXT_COL
        POP ES
        POP DI
        POP DX
        POP CX
        POP BX
        POP AX
        RET
PrintChar ENDP

; ============================================================
; PrintZ
; 功能: 输出以 0 结尾的字符串。
; 入口: SI=字符串首地址
; 出口: TXT_COL 前进
; 影响: SI 指向结尾的 0；AX, BX, DI, ES 均恢复
; ============================================================
PrintZ PROC
        PUSH AX
        PUSH BX
        PUSH DI
        PUSH ES
PZ_LOOP:
        MOV AL, [SI]
        OR  AL, AL
        JZ  PZ_DONE
        CALL PrintChar
        INC SI
        JMP PZ_LOOP
PZ_DONE:
        POP ES
        POP DI
        POP BX
        POP AX
        RET
PrintZ ENDP

; ============================================================
; PrintDec5
; 功能: 以 5 位十进制输出 AX（不足补前导 0）。
; 入口: AX=无符号数
; 出口: 屏幕字符
; 影响: AX, BX, CX, DX, DI 均恢复
; ============================================================
PrintDec5 PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH DI
        MOV BX, AX
        MOV DI, OFFSET DEC_DIVS
        MOV CX, 5
PD5_LOOP:
        MOV AX, BX
        XOR DX, DX
        DIV WORD PTR [DI]
        PUSH DX
        ADD AL, '0'
        CALL PrintChar
        POP DX
        MOV BX, DX
        ADD DI, 2
        LOOP PD5_LOOP
        POP DI
        POP DX
        POP CX
        POP BX
        POP AX
        RET
PrintDec5 ENDP

; ============================================================
; DrawStatus
; 功能: 绘制 "LEVEL n / 3    STEPS 00000"。
; 入口: CUR_LEVEL, STEP_COUNT
; 出口: 无
; 影响: AX, BX, CX, DX, SI, DI
; ============================================================
DrawStatus PROC
        MOV AL, 1
        CALL ClearLine
        MOV TXT_ROW, 1
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_STATUS
        MOV SI, OFFSET STR_LEVEL
        CALL PrintZ
        MOV AL, CUR_LEVEL
        ADD AL, '1'
        CALL PrintChar
        MOV SI, OFFSET STR_SLASH
        CALL PrintZ
        MOV AL, LEVEL_COUNT
        ADD AL, '0'
        CALL PrintChar
        MOV SI, OFFSET STR_STEPS
        CALL PrintZ
        MOV AX, STEP_COUNT
        CALL PrintDec5
        RET
DrawStatus ENDP

; ============================================================
; DrawMessage
; 功能: 清空消息行并显示 SI 指向的字符串。
; 入口: SI=字符串
; 出口: 无
; 影响: AX, BX, CX, DX, SI, DI
; ============================================================
DrawMessage PROC
        PUSH SI
        MOV AL, 19
        CALL ClearLine
        POP SI
        MOV TXT_ROW, 19
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_HINT
        CALL PrintZ
        RET
DrawMessage ENDP

; ============================================================
; DrawMap
; 功能: 根据静态地图和动态状态重绘地图区域。
;       墙/目标来自 WALL_MAP/GOAL_MAP；箱子来自 BOX_MAP；
;       玩家位置来自 PLAYER_R/PLAYER_C。
; 入口: 关卡状态变量
; 出口: 屏幕地图
; 影响: ROW_INDEX, COL_INDEX；AX, BX, CX, DX, SI, DI, ES 均恢复，DF 清零
; ============================================================
DrawMap PROC
        PUSH AX
        PUSH BX
        PUSH CX
        PUSH DX
        PUSH SI
        PUSH DI
        PUSH ES

        CALL ClearMapArea
        MOV AX, VIDEO_SEG
        MOV ES, AX
        MOV ROW_INDEX, 0

DM_ROW:
        MOV AL, ROW_INDEX
        CMP AL, LEVEL_H
        JB  DM_ROW_OK
        JMP DM_DONE
DM_ROW_OK:

        MOV AH, 0
        MOV CL, 4
        SHL AX, CL
        MOV SI, AX

        MOV AL, ROW_INDEX
        ADD AL, MAP_TOP
        MOV BL, MAP_LEFT
        CALL ScreenOffset

        MOV COL_INDEX, 0
DM_COL:
        MOV AL, COL_INDEX
        CMP AL, LEVEL_W
        JAE DM_NEXT_ROW

        MOV BL, COL_INDEX
        MOV BH, 0
        ADD BX, SI

        MOV AL, ' '
        MOV AH, ATTR_NORMAL

        CMP BYTE PTR WALL_MAP[BX], 0
        JNE DM_WALL
        CMP BYTE PTR BOX_MAP[BX], 0
        JNE DM_BOX

        MOV AL, ROW_INDEX
        CMP AL, PLAYER_R
        JNE DM_GOAL_CHECK
        MOV AL, COL_INDEX
        CMP AL, PLAYER_C
        JNE DM_GOAL_CHECK

        CMP BYTE PTR GOAL_MAP[BX], 0
        JE  DM_PLAYER
        MOV AL, '+'
        MOV AH, ATTR_PLAYER_GOAL
        JMP DM_PUT
DM_PLAYER:
        MOV AL, '@'
        MOV AH, ATTR_PLAYER
        JMP DM_PUT

DM_GOAL_CHECK:
        CMP BYTE PTR GOAL_MAP[BX], 0
        JNE DM_GOAL
        MOV AL, ' '
        MOV AH, ATTR_NORMAL
        JMP DM_PUT
DM_GOAL:
        MOV AL, '.'
        MOV AH, ATTR_GOAL
        JMP DM_PUT

DM_WALL:
        MOV AL, '#'
        MOV AH, ATTR_WALL
        JMP DM_PUT

DM_BOX:
        CMP BYTE PTR GOAL_MAP[BX], 0
        JE  DM_BOX_PLAIN
        MOV AL, '*'
        MOV AH, ATTR_BOX_GOAL
        JMP DM_PUT
DM_BOX_PLAIN:
        MOV AL, '$'
        MOV AH, ATTR_BOX

DM_PUT:
        MOV ES:[DI], AX
        ADD DI, 2
        INC COL_INDEX
        JMP DM_COL

DM_NEXT_ROW:
        INC ROW_INDEX
        JMP DM_ROW

DM_DONE:
        POP ES
        POP DI
        POP SI
        POP DX
        POP CX
        POP BX
        POP AX
        RET
DrawMap ENDP

; ============================================================
; DrawAll
; 功能: 绘制标题、状态、操作提示、地图和初始消息。
; 入口: 关卡状态变量
; 出口: 完整游戏画面
; 影响: AX, BX, CX, DX, SI, DI
; ============================================================
DrawAll PROC
        CALL ClearScreen

        MOV TXT_ROW, 0
        MOV TXT_COL, 21
        MOV TXT_ATTR, ATTR_TITLE
        MOV SI, OFFSET STR_TITLE
        CALL PrintZ

        CALL DrawStatus

        MOV TXT_ROW, 16
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_HINT
        MOV SI, OFFSET STR_MOVE
        CALL PrintZ

        MOV TXT_ROW, 17
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_HINT
        MOV SI, OFFSET STR_KEYS
        CALL PrintZ

        MOV TXT_ROW, 18
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_HINT
        MOV SI, OFFSET STR_HELP
        CALL PrintZ

        MOV TXT_ROW, 20
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_HINT
        MOV SI, OFFSET STR_LEGEND
        CALL PrintZ

        CALL DrawMap

        MOV SI, OFFSET STR_START
        CALL DrawMessage
        RET
DrawAll ENDP

; ============================================================
; PushUndo
; 功能: 把本次移动前的状态压入撤销栈。
; 入口: STEP_COUNT, UNDO_DEPTH, UNDO_PR/PC/FLAG/BR/BC/NR/NC
; 出口: 保存本步记录；深度最多 MAX_UNDO，满时覆盖最早的一步
; 影响: AX, CX, DI
; ============================================================
PushUndo PROC
        ; TryMove 在计步前调用。低 10 位等于当前步数对 1024 取余。
        MOV AX, STEP_COUNT
        AND AX, MAX_UNDO-1
        MOV CL, 3
        SHL AX, CL
        MOV DI, OFFSET UNDO_BUF
        ADD DI, AX

        MOV AL, UNDO_PR
        MOV [DI+0], AL
        MOV AL, UNDO_PC
        MOV [DI+1], AL
        MOV AL, UNDO_FLAG
        MOV [DI+2], AL
        MOV AL, UNDO_BR
        MOV [DI+3], AL
        MOV AL, UNDO_BC
        MOV [DI+4], AL
        MOV AL, UNDO_NR
        MOV [DI+5], AL
        MOV AL, UNDO_NC
        MOV [DI+6], AL

        CMP UNDO_DEPTH, MAX_UNDO
        JAE PU_DONE
        INC UNDO_DEPTH
PU_DONE:
        RET
PushUndo ENDP

; ============================================================
; UndoMove
; 功能: 撤销最近一次成功移动；恢复玩家、箱子并回退步数。
; 入口: UNDO_DEPTH, STEP_COUNT
; 出口: 更新游戏状态并重绘
; 影响: AX, BX, CX, DX, SI, DI
; ============================================================
UndoMove PROC
        CMP UNDO_DEPTH, 0
        JE  UM_NONE
        DEC UNDO_DEPTH
        ; 先回退步数，再用与 PushUndo 相同的公式定位最后一次写入。
        ; 空栈只看深度，16 位步数从 0 回退到 65535 时仍可正确撤销。
        DEC STEP_COUNT
        MOV AX, STEP_COUNT
        AND AX, MAX_UNDO-1
        MOV CL, 3
        SHL AX, CL
        MOV SI, OFFSET UNDO_BUF
        ADD SI, AX

        MOV AL, [SI+0]
        MOV PLAYER_R, AL
        MOV AL, [SI+1]
        MOV PLAYER_C, AL

        CMP BYTE PTR [SI+2], 0
        JE  UM_NO_BOX

        MOV AL, [SI+5]
        MOV AH, 0
        MOV BL, [SI+6]
        MOV BH, 0
        CALL CellOffset
        MOV BYTE PTR BOX_MAP[DI], 0

        MOV AL, [SI+3]
        MOV AH, 0
        MOV BL, [SI+4]
        MOV BH, 0
        CALL CellOffset
        MOV BYTE PTR BOX_MAP[DI], 1

UM_NO_BOX:
        CALL DrawMap
        CALL DrawStatus
        MOV SI, OFFSET STR_UNDOOK
        CALL DrawMessage
        RET

UM_NONE:
        MOV SI, OFFSET STR_UNDONONE
        CALL DrawMessage
        RET
UndoMove ENDP

; ============================================================
; CheckWin
; 功能: 检查是否所有箱子都在目标点上。
; 入口: BOX_MAP, GOAL_MAP
; 出口: AL=1 胜利，AL=0 未胜利
; 影响: AX, BX, CX
; ============================================================
CheckWin PROC
        MOV BX, 0
        MOV CX, MAP_SIZE
CW_LOOP:
        CMP BYTE PTR BOX_MAP[BX], 0
        JE  CW_NEXT
        CMP BYTE PTR GOAL_MAP[BX], 0
        JE  CW_NO
CW_NEXT:
        INC BX
        LOOP CW_LOOP
        MOV AL, 1
        RET
CW_NO:
        XOR AL, AL
        RET
CheckWin ENDP

; ============================================================
; TryMove
; 功能: 尝试向 DIR_R/DIR_C 方向移动；处理撞墙、推箱、计步、
;       撤销记录、重绘和胜利判定。
; 入口: DIR_R, DIR_C
; 出口: 更新状态或显示失败消息
; 影响: 大部分寄存器
; ============================================================
TryMove PROC
        MOV AL, PLAYER_R
        ADD AL, DIR_R
        MOV TGT_R, AL
        MOV AL, PLAYER_C
        ADD AL, DIR_C
        MOV TGT_C, AL

        MOV AL, TGT_R
        CMP AL, LEVEL_H
        JB  TM_R1_OK
        JMP TM_BLOCKED_WALL
TM_R1_OK:
        MOV AL, TGT_C
        CMP AL, LEVEL_W
        JB  TM_C1_OK
        JMP TM_BLOCKED_WALL
TM_C1_OK:

        MOV AL, TGT_R
        MOV AH, 0
        MOV BL, TGT_C
        MOV BH, 0
        CALL CellOffset

        CMP BYTE PTR WALL_MAP[DI], 0
        JE  TM_WALL1_OK
        JMP TM_BLOCKED_WALL
TM_WALL1_OK:
        CMP BYTE PTR BOX_MAP[DI], 0
        JNE TM_TRY_PUSH
        JMP TM_MOVE_FREE

; ---- 目标格有箱子，尝试推动 ----
TM_TRY_PUSH:
        MOV AL, TGT_R
        ADD AL, DIR_R
        MOV BOX_NR, AL
        MOV AL, TGT_C
        ADD AL, DIR_C
        MOV BOX_NC, AL

        MOV AL, BOX_NR
        CMP AL, LEVEL_H
        JB  TM_R2_OK
        JMP TM_BLOCKED_BOX
TM_R2_OK:
        MOV AL, BOX_NC
        CMP AL, LEVEL_W
        JB  TM_C2_OK
        JMP TM_BLOCKED_BOX
TM_C2_OK:

        MOV AL, BOX_NR
        MOV AH, 0
        MOV BL, BOX_NC
        MOV BH, 0
        CALL CellOffset

        CMP BYTE PTR WALL_MAP[DI], 0
        JE  TM_WALL2_OK
        JMP TM_BLOCKED_BOX
TM_WALL2_OK:
        CMP BYTE PTR BOX_MAP[DI], 0
        JE  TM_BOX2_OK
        JMP TM_BLOCKED_BOX
TM_BOX2_OK:

        MOV AL, PLAYER_R
        MOV UNDO_PR, AL
        MOV AL, PLAYER_C
        MOV UNDO_PC, AL
        MOV UNDO_FLAG, 1
        MOV AL, TGT_R
        MOV UNDO_BR, AL
        MOV AL, TGT_C
        MOV UNDO_BC, AL
        MOV AL, BOX_NR
        MOV UNDO_NR, AL
        MOV AL, BOX_NC
        MOV UNDO_NC, AL
        CALL PushUndo

        MOV AL, TGT_R
        MOV AH, 0
        MOV BL, TGT_C
        MOV BH, 0
        CALL CellOffset
        MOV BYTE PTR BOX_MAP[DI], 0

        MOV AL, BOX_NR
        MOV AH, 0
        MOV BL, BOX_NC
        MOV BH, 0
        CALL CellOffset
        MOV BYTE PTR BOX_MAP[DI], 1

        MOV AL, TGT_R
        MOV PLAYER_R, AL
        MOV AL, TGT_C
        MOV PLAYER_C, AL
        INC STEP_COUNT

        CALL DrawMap
        CALL DrawStatus
        CALL CheckWin
        CMP AL, 1
        JE  TM_WIN

        MOV SI, OFFSET STR_PUSHED
        CALL DrawMessage
        JMP TM_DONE

; ---- 目标格为空地 ----
TM_MOVE_FREE:
        MOV AL, PLAYER_R
        MOV UNDO_PR, AL
        MOV AL, PLAYER_C
        MOV UNDO_PC, AL
        MOV UNDO_FLAG, 0
        MOV UNDO_BR, 0
        MOV UNDO_BC, 0
        MOV UNDO_NR, 0
        MOV UNDO_NC, 0
        CALL PushUndo

        MOV AL, TGT_R
        MOV PLAYER_R, AL
        MOV AL, TGT_C
        MOV PLAYER_C, AL
        INC STEP_COUNT

        CALL DrawMap
        CALL DrawStatus
        MOV SI, OFFSET STR_MOVED
        CALL DrawMessage
        JMP TM_DONE

TM_BLOCKED_WALL:
        MOV SI, OFFSET STR_BLOCKED
        CALL DrawMessage
        JMP TM_DONE

TM_BLOCKED_BOX:
        MOV SI, OFFSET STR_PUSHBLOCK
        CALL DrawMessage
        JMP TM_DONE

TM_WIN:
        CALL LevelComplete

TM_DONE:
        RET
TryMove ENDP

; ============================================================
; RestartLevel
; 功能: 重新装入当前关卡，清空步数和撤销栈。
; 入口: CUR_LEVEL
; 出口: 初始关卡画面
; 影响: 大部分寄存器
; ============================================================
RestartLevel PROC
        CALL LoadLevel
        CALL DrawAll
        MOV SI, OFFSET STR_RESTART
        CALL DrawMessage
        RET
RestartLevel ENDP

; ============================================================
; LevelComplete
; 功能: 处理通关。非最后一关等待按键后进入下一关；
;       最后一关显示总通关界面，等待按键后返回 DOS。
; 入口: CUR_LEVEL
; 出口: 更新关卡或 EXIT_FLAG
; 影响: AX, BX, CX, DX, SI, DI（进入下一关时调用 LoadLevel）
; ============================================================
LevelComplete PROC
        MOV AL, CUR_LEVEL
        INC AL
        CMP AL, LEVEL_COUNT
        JAE LC_FINAL

        MOV SI, OFFSET STR_WIN
        CALL DrawMessage
        CALL ReadKey
        CMP AL, 1BH
        JE  LC_EXIT

        MOV AL, CUR_LEVEL
        INC AL
        MOV CUR_LEVEL, AL
        CALL LoadLevel
        CALL DrawAll
        RET

LC_FINAL:
        MOV AL, 19
        CALL ClearLine
        MOV TXT_ROW, 19
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_TITLE
        MOV SI, OFFSET STR_FINAL
        CALL PrintZ

        MOV AL, 20
        CALL ClearLine
        MOV TXT_ROW, 20
        MOV TXT_COL, 2
        MOV TXT_ATTR, ATTR_STATUS
        MOV SI, OFFSET STR_FINAL2
        CALL PrintZ

        CALL ReadKey
        MOV EXIT_FLAG, 1
        RET

LC_EXIT:
        MOV EXIT_FLAG, 1
        RET
LevelComplete ENDP

CODE    ENDS
        END START
