.8086
AppCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:AppCode
PUBLIC Div32By16

; DX:AX / BX -> quotient DX:AX and remainder CX. Preserves BX, SI, DI, BP.
; CF=1 if BX=0. No DIV is executed with a zero divisor or an oversized quotient.
Div32By16 PROC NEAR
    OR BX,BX
    JZ ZeroDivisor
    PUSH SI
    PUSH AX                ; Save the dividend's low word.
    MOV AX,DX
    XOR DX,DX
    DIV BX                 ; High quotient in AX, remainder in DX.
    MOV SI,AX
    POP AX
    DIV BX                 ; Remainder:low-word, so high word < divisor.
    MOV CX,DX
    MOV DX,SI
    POP SI
    CLC
    RET
ZeroDivisor:
    STC
    RET
Div32By16 ENDP
AppCode ENDS
END
