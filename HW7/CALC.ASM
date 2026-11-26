.8086
CalData SEGMENT PARA PUBLIC 'DATA'
MonthDays DB 31,28,31,30,31,30,31,31,30,31,30,31
CalData ENDS
CalCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:CalCode,DS:CalData
PUBLIC FirstWeekday,DaysInMonth
; Reg args: AX=year, BX=month. AX=days. Preserves BX, CX, DX, SI, DI, BP.
DaysInMonth PROC FAR
    PUSH BX
    PUSH CX
    PUSH DX
    MOV CL,MonthDays[BX-1]
    CMP BX,2
    JNE DaysDone
    MOV BX,4
    XOR DX,DX
    DIV BX
    OR DX,DX
    JNZ DaysDone
    ; Only 1900 and 2000 are century years in the allowed range.
    CMP AX,475              ; 1900 / 4. Year 1900 is not a leap year.
    JE DaysDone
    INC CL
DaysDone:
    XOR AX,AX
    MOV AL,CL
    POP DX
    POP CX
    POP BX
    RETF
DaysInMonth ENDP

; Far stack frame: [BP+6]=month, [BP+8]=year after saved BP and IP:CS.
; Returns AX=weekday. Preserves BX, CX, DX, SI, DI and BP.
FirstWeekday PROC FAR
    PUSH BP
    MOV BP,SP
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    MOV AX,[BP+8]
    MOV SI,AX
    SUB SI,1899             ; 1900-01-01 was Monday; 365 mod 7 = 1.
    DEC AX
    MOV CX,AX               ; Last completed year.
    MOV BX,4
    XOR DX,DX
    DIV BX
    ADD SI,AX
    MOV AX,CX
    MOV BX,100
    XOR DX,DX
    DIV BX
    SUB SI,AX
    MOV AX,CX
    MOV BX,400
    XOR DX,DX
    DIV BX
    ADD SI,AX
    SUB SI,460              ; Leap years through 1899.
    MOV BX,1
PriorMonth:
    CMP BX,[BP+6]
    JAE WeekdayMod
    MOV AX,[BP+8]
    CALL FAR PTR DaysInMonth
    ADD SI,AX
    INC BX
    JMP SHORT PriorMonth
WeekdayMod:
    MOV AX,SI
    MOV BX,7
    XOR DX,DX
    DIV BX
    MOV AX,DX
    POP SI
    POP DX
    POP CX
    POP BX
    POP BP
    RETF
FirstWeekday ENDP

CalCode ENDS
END
