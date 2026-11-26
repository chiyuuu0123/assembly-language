.8086
INCLUDE DOSIO.INC
EXTRN ReadNumber:FAR,FirstWeekday:FAR,DaysInMonth:FAR
CalStack SEGMENT PARA STACK 'STACK'
    DB 200H DUP(?)
CalStack ENDS
CalData SEGMENT PARA PUBLIC 'DATA'
PUBLIC Year,Month
YearPrompt DB 'Please input year (1900-2099): $'
MonthPrompt DB 'Please input month (1-12): $'
BadYear DB 'Invalid year.',0DH,0AH,'$'
BadMonth DB 'Invalid month.',0DH,0AH,'$'
Year DW ?
Month DW ?
CalData ENDS
MainCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:MainCode,DS:CalData,SS:CalStack
EXTRN ShowCalendar:NEAR
Start:
    MOV AX,CalData
    MOV DS,AX
ReadYear:
    MOV DX,OFFSET YearPrompt
    MOV BX,1900
    MOV CX,2099
    CALL FAR PTR ReadNumber
    JNC YearOK              ; Short inverse branch over a near JMP.
    JMP NEAR PTR RetryYear  ; Explicit near branch to the retry handler.
YearOK:
    MOV Year,AX
ReadMonth:
    MOV DX,OFFSET MonthPrompt
    MOV BX,1
    MOV CX,12
    CALL FAR PTR ReadNumber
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
    CALL NEAR PTR ShowCalendar       ; Reads Year/Month; uses DI/SI for grid bounds.
    MOV AX,4C00H
    INT 21H

RetryYear:
    DOS_TEXT BadYear
    JMP NEAR PTR ReadYear
RetryMonth:
    DOS_TEXT BadMonth
    JMP NEAR PTR ReadMonth
MainCode ENDS
END Start
