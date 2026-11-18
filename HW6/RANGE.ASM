; Intentionally rejected by MASM 5 on 8086. Run only as a range test.
.8086
.MODEL SMALL
.CODE
START:
    JZ TARGET
    DB 130 DUP(90H)
TARGET:
    RET
END START
