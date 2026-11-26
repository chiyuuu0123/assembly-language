.8086
INCLUDE DOSIO.INC
CalData SEGMENT PARA PUBLIC 'DATA'
InBuf DB 10,0,10 DUP(0)
CalData ENDS
InputCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:InputCode,DS:CalData
PUBLIC ReadNumber
; DX=prompt, BX=min, CX=max. Returns AX and CF=0, or CF=1 for invalid input.
ReadNumber PROC FAR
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
    DOS_CRLF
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
    RETF
ReadNumber ENDP

InputCode ENDS
END
