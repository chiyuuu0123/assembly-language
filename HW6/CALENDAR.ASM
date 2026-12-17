.8086
CalStack SEGMENT PARA STACK 'STACK'
    DB 200H DUP(?)
CalStack ENDS

CalData SEGMENT PARA PUBLIC 'DATA'
YearPrompt DB 'Please input year (1900-2099): $'
MonthPrompt DB 'Please input month (1-12): $'
BadYear DB 'Invalid year.',0DH,0AH,'$'
BadMonth DB 'Invalid month.',0DH,0AH,'$'
WeekHeader DB 'Su Mo Tu We Th Fr Sa',0DH,0AH,'$'
InBuf DB 10,0,10 DUP(0)
Year DW ?
Month DW ?
MonthDays DB 31,28,31,30,31,30,31,31,30,31,30,31
Names LABEL BYTE
DB 'January  $','February $','March    $','April    $'
DB 'May      $','June     $','July     $','August   $'
DB 'September$','October  $','November $','December $'
CalData ENDS

; MainCode and CalCode are distinct PARA-aligned segments. DS stays in CalData.
MainCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:MainCode,DS:CalData,SS:CalStack
Start:
    MOV AX,CalData
    MOV DS,AX
ReadYear:
    MOV DX,OFFSET YearPrompt
    MOV BX,1900
    MOV CX,2099
    CALL ReadNumber
    JNC YearOK              ; Short inverse branch over a near JMP.
    JMP NEAR PTR RetryYear  ; The error handler is beyond short range.
YearOK:
    MOV Year,AX
ReadMonth:
    MOV DX,OFFSET MonthPrompt
    MOV BX,1
    MOV CX,12
    CALL ReadNumber
    JNC MonthOK
    JMP NEAR PTR RetryMonth
MonthOK:
    MOV Month,AX
    PUSH Year               ; Stack arguments, right to left.
    PUSH Month
    CALL FAR PTR FirstWeekday
    ADD SP,4                ; Caller removes the two argument words.
    MOV DI,AX               ; 0=Sunday, ..., 6=Saturday.
    MOV AX,Year
    MOV BX,Month
    CALL FAR PTR DaysInMonth
    MOV SI,AX
    CALL ShowCalendar       ; Reads Year/Month; uses DI/SI for grid bounds.
    JMP FAR PTR CalendarExit ; Switch CS:IP without pushing a return address.

; DX=prompt, BX=min, CX=max. Returns AX and CF=0, or CF=1 for invalid input.
ReadNumber PROC NEAR
    PUSH SI
    PUSH DI
    PUSH BX
    PUSH CX
    MOV AH,09H
    INT 21H
    MOV BYTE PTR InBuf[1],0
    MOV DX,OFFSET InBuf
    MOV AH,0AH
    INT 21H
    CALL NEWLINE
    XOR CX,CX
    MOV CL,InBuf[1]
    JCXZ ParseBad
    CMP CX,4
    JA ParseBad
    MOV SI,OFFSET InBuf+2
    XOR AX,AX
    MOV DI,10
ParseDigit:
    XOR BX,BX
    MOV BL,[SI]
    SUB BL,'0'
    CMP BL,9
    JA ParseBad
    MUL DI
    ADD AX,BX
    INC SI
    LOOP ParseDigit
    POP CX
    POP BX
    CMP AX,BX
    JB OutOfRange
    CMP AX,CX
    JA OutOfRange
    CLC
    JMP SHORT ParseDone
ParseBad:
    POP CX
    POP BX
OutOfRange:
    STC
ParseDone:
    POP DI
    POP SI
    RET
ReadNumber ENDP

; Print one character (DL), leaving AX intact.
PutChar PROC NEAR
    PUSH AX
    MOV AH,02H
    INT 21H
    POP AX
    RET
PutChar ENDP

; Year/Month in DS, DI=first weekday, SI=days in month.
ShowCalendar PROC NEAR
    CALL NEWLINE
    MOV AX,Year
    CALL PRINT_U16
    MOV DL,' '
    CALL PutChar
    CALL PutChar
    MOV AX,Month
    DEC AX
    MOV BX,10
    MUL BX
    LEA BX,Names
    ADD BX,AX
NameChar:
    MOV DL,[BX]
    CMP DL,' '
    JE NameDone
    CMP DL,'$'
    JE NameDone
    CALL PutChar
    INC BX
    JMP SHORT NameChar
NameDone:
    CALL NEWLINE
    MOV DX,OFFSET WeekHeader
    MOV AH,09H
    INT 21H
    MOV CX,DI
    JCXZ FirstDay
Indent:
    MOV DL,' '
    CALL PutChar
    CALL PutChar
    CALL PutChar
    LOOP Indent
FirstDay:
    MOV BX,1
DayLoop:
    CMP BX,10
    JAE PrintDay
    MOV DL,' '
    CALL PutChar
PrintDay:
    MOV AX,BX
    CALL PRINT_U16
    CMP BX,SI
    JE FinishGrid
    INC BX
    INC DI
    CMP DI,7
    JE WrapWeek
    MOV DL,' '
    CALL PutChar
    JMP SHORT DayLoop
WrapWeek:
    CALL NEWLINE
    XOR DI,DI
    JMP SHORT DayLoop
FinishGrid:
    CALL NEWLINE
    RET
ShowCalendar ENDP
INCLUDE PRINT.INC

RetryYear:
    MOV DX,OFFSET BadYear
    MOV AH,09H
    INT 21H
    JMP NEAR PTR ReadYear
RetryMonth:
    MOV DX,OFFSET BadMonth
    MOV AH,09H
    INT 21H
    JMP NEAR PTR ReadMonth
MainCode ENDS

CalCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:CalCode,DS:CalData,SS:CalStack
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

CalendarExit LABEL FAR
    MOV AX,4C00H
    INT 21H
CalCode ENDS
END Start
