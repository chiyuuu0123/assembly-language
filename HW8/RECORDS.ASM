.8086
INCLUDE LAYOUT.INC

SourceData SEGMENT PARA PUBLIC 'DATA'
EXTRN Years:BYTE,Incomes:DWORD,Employees:WORD
SourceData ENDS

TableData SEGMENT PARA PUBLIC 'DATA'
EXTRN Records:BYTE
TableData ENDS

AppCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:AppCode,DS:SourceData,ES:TableData
EXTRN Div32By16:NEAR
PUBLIC BuildTable

; Input DS=source segment and ES=table segment. CF=1 on invalid row.
BuildTable PROC NEAR
    XOR SI,SI              ; Byte offset for both four-byte arrays.
    MOV DI,OFFSET Records
    MOV BP,ROW_COUNT
NextRecord:
    MOV AX,WORD PTR Years[SI]
    MOV ES:[DI+REC_YEAR],AX
    MOV AX,WORD PTR Years[SI+2]
    MOV ES:[DI+REC_YEAR+2],AX
    MOV AX,WORD PTR Incomes[SI]
    MOV DX,WORD PTR Incomes[SI+2]
    MOV ES:[DI+REC_INCOME],AX
    MOV ES:[DI+REC_INCOME+2],DX
    MOV BX,SI
    SHR BX,1               ; Employee array uses two bytes per entry.
    MOV BX,Employees[BX]
    MOV ES:[DI+REC_EMPLOYEES],BX
    CALL Div32By16
    JC InvalidRecord
    OR DX,DX               ; Check that the quotient fits the table word.
    JNZ InvalidRecord
    MOV ES:[DI+REC_AVERAGE],AX
    ADD SI,4
    ADD DI,ROW_SIZE
    DEC BP
    JNZ NextRecord
    CLC
    RET
InvalidRecord:
    STC
    RET
BuildTable ENDP
AppCode ENDS
END
