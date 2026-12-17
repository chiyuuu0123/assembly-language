; Controlled CALL/RET samples. Each target consists of a single return.
.8086
EXTRN ExternalFar:FAR
ProbeStack SEGMENT PARA STACK 'STACK'
    DB 200H DUP(?)
ProbeStack ENDS

ProbeCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:ProbeCode,SS:ProbeStack
EXTRN ExternalNear:NEAR
Start:
    CALL LocalNear
    CALL FAR PTR LocalFar
    CALL NEAR PTR ExternalNear
    CALL FAR PTR ExternalFar
    MOV AX,4C00H
    INT 21H
LocalNear PROC NEAR
    RET
LocalNear ENDP
ProbeCode ENDS

OtherCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:OtherCode
LocalFar PROC FAR
    RETF
LocalFar ENDP
OtherCode ENDS
END Start
