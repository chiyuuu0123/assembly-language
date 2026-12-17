.8086
TestStack SEGMENT PARA STACK 'STACK'
    DB 200H DUP(?)
TestStack ENDS

SourceData SEGMENT PARA PUBLIC 'DATA'
EXTRN Incomes:DWORD,Employees:WORD
Passed DB 'PASS: division and table boundary cases',0DH,0AH,'$'
Failed DB 'FAIL: division or table boundary case',0DH,0AH,'$'
SourceData ENDS
TableData SEGMENT PARA PUBLIC 'DATA'
TableData ENDS

AppCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:AppCode,DS:SourceData,ES:TableData,SS:TestStack
EXTRN Div32By16:NEAR,BuildTable:NEAR,PrintU32:NEAR
Start:
    MOV AX,SourceData
    MOV DS,AX
    MOV AX,TableData
    MOV ES,AX

    MOV AX,0FFFFH
    MOV DX,AX
    MOV BX,10
    CALL Div32By16
    JC Bad
    CMP DX,1999H
    JNE Bad
    CMP AX,9999H
    JNE Bad
    CMP CX,5
    JNE Bad

    ; 65535^2 / 65535 = 65535, the largest storable average.
    MOV WORD PTR Incomes,1
    MOV WORD PTR Incomes+2,0FFFEH
    MOV Employees,0FFFFH
    CALL BuildTable
    JC Bad
    CMP WORD PTR ES:[0DH],0FFFFH
    JNE Bad

    ; (2^32 - 1) / 65535 = 65537, which cannot fit the average field.
    MOV WORD PTR Incomes,0FFFFH
    MOV WORD PTR Incomes+2,0FFFFH
    CALL BuildTable
    JNC Bad
    MOV Employees,0
    CALL BuildTable
    JNC Bad

    MOV AX,0FFFFH
    MOV DX,AX
    CALL PrintU32
    MOV DL,0DH
    MOV AH,02H
    INT 21H
    MOV DL,0AH
    MOV AH,02H
    INT 21H
    MOV DX,OFFSET Passed
    MOV AH,09H
    INT 21H
    MOV AX,4C00H
    INT 21H
Bad:
    MOV DX,OFFSET Failed
    MOV AH,09H
    INT 21H
    MOV AX,4C01H
    INT 21H
AppCode ENDS
END Start
