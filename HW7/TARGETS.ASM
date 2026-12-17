.8086
ProbeCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:ProbeCode
PUBLIC ExternalNear
ExternalNear PROC NEAR
    RET
ExternalNear ENDP
ProbeCode ENDS

OtherCode SEGMENT PARA PUBLIC 'CODE'
ASSUME CS:OtherCode
PUBLIC ExternalFar
ExternalFar PROC FAR
    RETF
ExternalFar ENDP
OtherCode ENDS
END
