.8086
INCLUDE DOSIO.INC
CalData SEGMENT PARA PUBLIC 'DATA'
EXTRN Year:WORD,Month:WORD
WeekHeader DB 'Su Mo Tu We Th Fr Sa',0DH,0AH,'$'
Names LABEL BYTE
DB 'January  $','February $','March    $','April    $'
DB 'May      $','June     $','July     $','August   $'
DB 'September$','October  $','November $','December $'
CalData ENDS
MainCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:MainCode,DS:CalData
PUBLIC ShowCalendar
; Print one character (DL), leaving AX intact.
PutChar PROC NEAR
    PUSH AX
    DOS_CHAR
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
    DOS_TEXT WeekHeader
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

MainCode ENDS
END
