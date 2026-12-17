.8086
INCLUDE LAYOUT.INC

TableData SEGMENT PARA PUBLIC 'DATA'
EXTRN Records:BYTE
TableData ENDS

AppCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:AppCode,ES:TableData
EXTRN Div32By16:NEAR
PUBLIC ShowTable,PrintU32

; Only reads records from ES. The DOS console uses four 12-character columns.
ShowTable PROC NEAR
    MOV DI,OFFSET Records
    MOV BP,ROW_COUNT
PrintRecord:
    MOV SI,DI
    MOV CX,4
PrintYear:
    MOV DL,ES:[SI+REC_YEAR]
    CALL PutChar
    INC SI
    LOOP PrintYear
    MOV CX,4
    CALL PadColumn
    MOV AX,ES:[DI+REC_INCOME]
    MOV DX,ES:[DI+REC_INCOME+2]
    CALL PrintU32
    CALL PadColumn
    MOV AX,ES:[DI+REC_EMPLOYEES]
    XOR DX,DX
    CALL PrintU32
    CALL PadColumn
    MOV AX,ES:[DI+REC_AVERAGE]
    XOR DX,DX
    CALL PrintU32
    MOV DL,0DH
    CALL PutChar
    MOV DL,0AH
    CALL PutChar
    ADD DI,ROW_SIZE
    DEC BP
    JNZ PrintRecord
    RET
ShowTable ENDP

; DX:AX is the value. CX returns digit count. Preserves BX, SI, DI and BP.
PrintU32 PROC NEAR
    PUSH BX
    PUSH SI
    XOR SI,SI
    MOV BX,10
ConvertDigit:
    CALL Div32By16
    PUSH CX                ; Remainders arrive from least to most significant.
    INC SI
    OR DX,DX
    JNZ ConvertDigit
    OR AX,AX
    JNZ ConvertDigit
    MOV CX,SI
OutputDigit:
    POP DX
    ADD DL,'0'
    CALL PutChar
    LOOP OutputDigit
    MOV CX,SI
    POP SI
    POP BX
    RET
PrintU32 ENDP

PadColumn PROC NEAR
    NEG CX
    ADD CX,COLUMN_WIDTH
    MOV DL,' '
OutputSpace:
    CALL PutChar
    LOOP OutputSpace
    RET
PadColumn ENDP

PutChar PROC NEAR
    PUSH AX
    MOV AH,02H
    INT 21H
    POP AX
    RET
PutChar ENDP
AppCode ENDS
END
