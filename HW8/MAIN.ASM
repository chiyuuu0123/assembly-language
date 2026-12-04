.8086

AppStack SEGMENT PARA STACK 'STACK'
    DB 200H DUP(?)
AppStack ENDS

SourceData SEGMENT PARA PUBLIC 'DATA'
    BadTable DB 'Invalid table: zero employees or average exceeds one word.',0DH,0AH,'$'
SourceData ENDS

TableData SEGMENT PARA PUBLIC 'DATA'
TableData ENDS

AppCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:AppCode,DS:SourceData,ES:TableData,SS:AppStack
EXTRN BuildTable:NEAR,ShowTable:NEAR
Start:
    MOV AX,SourceData
    MOV DS,AX
    MOV AX,TableData
    MOV ES,AX
    CALL BuildTable
TableReady:
    JC BadInput
    CALL ShowTable
    MOV AX,4C00H
    INT 21H
BadInput:
    MOV DX,OFFSET BadTable
    MOV AH,09H
    INT 21H
    MOV AX,4C01H
    INT 21H
AppCode ENDS
END Start
