; Expands inline at assembly time. Does not add a CALL or a RET.
; DOS_TEXT modifies AX, DX. DOS_CHAR takes DL, DOS_CRLF sets DL.
; Both character macros modify AX.
DOS_TEXT MACRO message
    MOV DX,OFFSET message
    MOV AH,09H
    INT 21H
ENDM

DOS_CHAR MACRO
    MOV AH,02H
    INT 21H
ENDM

DOS_CRLF MACRO
    MOV DL,0DH
    DOS_CHAR
    MOV DL,0AH
    DOS_CHAR
ENDM
