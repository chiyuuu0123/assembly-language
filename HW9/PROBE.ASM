.8086
.MODEL SMALL
.STACK 200H
.DATA
OldIP DW ?
OldCS DW ?
PassMsg DB 'PASS: INTO invoked ISR once and vector 4 was restored.',13,10,'$'
FailMsg DB 'FAIL: incorrect ISR count or vector not restored.',13,10,'$'
.CODE
Start:
    MOV AX,@DATA
    MOV DS,AX
    MOV AX,3504H
    INT 21H
    MOV OldIP,BX
    MOV OldCS,ES

    PUSH DS
    PUSH CS
    POP DS
    MOV DX,OFFSET OverflowISR
    MOV AX,2504H
    INT 21H
    POP DS

    MOV AX,7FFFH
    ADD AX,1
ObserveInto:
    INTO
ObserveResume:
    MOV DX,OldIP
    MOV AX,OldCS
    PUSH DS
    MOV DS,AX
    MOV AX,2504H
    INT 21H
    POP DS

    MOV AX,3504H
    INT 21H
    CMP BX,OldIP
    JNE Failed
    MOV AX,ES
    CMP AX,OldCS
    JNE Failed
    CMP BYTE PTR CS:Hits,1
    JNE Failed
    MOV DX,OFFSET PassMsg
    MOV AH,09H
    INT 21H
    MOV AX,4C00H
    INT 21H
Failed:
    MOV DX,OFFSET FailMsg
    MOV AH,09H
    INT 21H
    MOV AX,4C01H
    INT 21H

OverflowISR PROC FAR
    INC BYTE PTR CS:Hits
    IRET
OverflowISR ENDP
Hits DB 0
END Start
