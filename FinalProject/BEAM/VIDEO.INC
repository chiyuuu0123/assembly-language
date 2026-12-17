; Drawing primitives. DI = 320*y + x. All coordinates are pixels.
SetColors proc near
    mov dx,3C8h
    xor al,al
    out dx,al
    inc dx
    mov si,offset palette
    mov cx,66
writeColor:
    lodsb
    out dx,al
    loop writeColor
    ret
SetColors endp

; Draw a rectangle relative to DI. Preserve DI, BX, CX and AX.
box macro x,y,w,h,color
    push di
    push ax
    push bx
    push cx
    add di,(y)*320+(x)
    mov cx,w
    mov bx,h
    mov al,color
    call Fill
    pop cx
    pop bx
    pop ax
    pop di
endm
Fill proc near
stripe:
    push cx
    push di
    rep stosb
    pop di
    pop cx
    add di,320
    dec bx
    jnz stripe
    ret
Fill endp

; Zero-terminated label at an absolute position. Size 1 or 2.
labelAt macro x,y,txt,color,sz
    mov di,(y)*320+(x)
    mov si,offset txt
    mov ink,color
    mov zoom,sz
    call Print
endm
Print proc near
nextGlyph:
    lodsb
    or al,al
    jz textEnd
    sub al,32
    mov bl,5
    mul bl
    mov bx,ax
    mov cx,5
glyphCol:
    mov dl,font5[bx]
    mov dh,7
    mov al,ink
    push di
glyphRow:
    shr dl,1
    jnc blankBit
    mov es:[di],al
    cmp zoom,1
    je blankBit
    mov es:[di+1],al
    mov es:[di+320],al
    mov es:[di+321],al
blankBit:
    add di,320
    cmp zoom,1
    je singleRow
    add di,320
singleRow:
    dec dh
    jnz glyphRow
    pop di
    xor ax,ax
    mov al,zoom
    add di,ax
    inc bx
    loop glyphCol
    add di,ax
    jmp nextGlyph
textEnd:
    ret
Print endp

; AX / 10 gives quotient AL, remainder AH. Two ASCII digits.
Decimal proc near
    xor ah,ah
    mov bl,10
    div bl
    add ax,3030h
    mov word ptr digits,ax
    ret
Decimal endp

DrawScreen proc near
    mov ax,frame
    mov es,ax
    xor di,di
    xor ax,ax
    mov cx,32000
    rep stosw
    call DrawBoard
    call Panel
    call Present
    ret
DrawScreen endp

Present proc near
    push ds
    mov ax,frame
    mov ds,ax
    mov ax,0A000h
    mov es,ax
    xor di,di
    xor si,si
    mov cx,32000
    rep movsw
    pop ds
    ret
Present endp

DrawBoard proc near
    xor di,di
    box 7,31,202,158,3
    mov di,33*320+9
    mov si,12                  ; first visible cell in 11-wide board
    mov bp,7
drawRow:
    mov cx,9
drawCol:
    call Tile
    inc si
    add di,22
    loop drawCol
    add si,2
    add di,22*320-198
    dec bp
    jnz drawRow
    ret
DrawBoard endp

; Board tile at DS:board[SI]. Preserve loop variables CX, BP, SI, DI.
Tile proc near
    box 0,0,21,21,1
    box 10,10,1,1,4
    mov al,board[si]
    cmp al,'#'
    jne openTile
    box 1,1,19,19,3
    box 1,1,19,2,4
    box 3,5,15,13,2
    box 5,7,2,2,4
    box 14,14,2,2,4
    ret
openTile:
    cmp al,'0'
    jb drawRay
    cmp al,'7'
    ja drawRay
    sub al,'0'
    xor bx,bx
    mov bl,al
    cmp al,selected
    jne regularMirror
    box 0,0,21,21,12
    box 2,2,17,17,15
    jmp drawRay
regularMirror:
    box 2,2,17,17,3
    box 3,3,15,15,2
drawRay:
    mov ah,ray[si]
    test ah,1
    jz noR
    box 10,9,12,3,9
    box 10,10,12,1,13
noR:
    test ah,2
    jz noU
    box 9,0,3,11,9
    box 10,0,1,11,13
noU:
    test ah,4
    jz noL
    box 0,9,11,3,9
    box 0,10,11,1,13
noL:
    test ah,8
    jz noD
    box 9,10,3,12,9
    box 10,10,1,12,13
noD:
    or ah,ah
    jz device
    box 9,9,3,3,13
device:
    cmp al,'.'
    jne special
    ret
special:
    cmp al,'S'
    je emitter
    jmp receiver
emitter:
    box 3,4,12,13,9
    box 5,6,9,9,8
    box 13,7,4,7,11
    box 13,9,4,3,7
    box 7,8,2,5,1
    box 9,9,1,3,1
    box 10,10,1,1,1
    ret
receiver:
    cmp al,'T'
    je targetCell
    jmp reflect
targetCell:
    box 5,2,11,17,18
    box 2,5,17,11,18
    box 4,6,13,9,19
    box 6,4,9,13,19
    box 7,7,7,7,18
    cmp won,0
    je darkCore
    box 7,7,7,7,20
    box 9,9,3,3,7
darkCore:
    ret
reflect:
    push di
    push cx
    mov dl,bitTab[bx]
    mov dh,11
    cmp bl,selected
    jne lineColor
    mov dh,13
lineColor:
    mov bx,321
    add di,4*320+4
    test state,dl
    jnz diagonal
    mov bx,319
    add di,12
diagonal:
    mov cx,13
drawGlass:
    mov es:[di-1],dh
    mov byte ptr es:[di],7
    mov es:[di+1],dh
    add di,bx
    loop drawGlass
    pop cx
    pop di
    ret
Tile endp

Panel proc near
    xor di,di
    box 9,17,5,5,8
    box 14,12,5,5,8
    box 19,7,5,5,8
    box 20,18,4,4,12
    labelAt 32,8,titleA,7,2
    labelAt 89,8,titleB,8,2
    mov di,11*320+216
    xor bx,bx
progress:
    mov al,bitTab[bx]
    test solved,al
    jz unfinished
    box 0,0,9,7,8
    jmp marker
unfinished:
    box 0,0,9,7,3
marker:
    cmp bl,stage
    jne skipMark
    box 0,9,9,2,12
skipMark:
    add di,12
    inc bl
    cmp bl,8
    jb progress
    xor di,di
    box 216,31,96,158,1
    box 224,63,80,1,3
    box 224,115,80,1,3
    mov al,stage
    add al,'1'
    mov stageTxt[6],al
    labelAt 224,38,stageTxt,8,1
    xor bx,bx
    mov bl,stage
    shl bx,1
    mov si,names[bx]
    mov di,50*320+224
    mov ink,7
    call Print
    labelAt 224,70,tMoves,5,1
    labelAt 271,70,tLeft,5,1
    mov al,moves
    call Decimal
    labelAt 224,81,digits,7,2
    mov al,remaining
    call Decimal
    labelAt 271,81,digits,12,2
    cmp won,0
    je stillPlaying
    cmp solved,255
    jne linked
    labelAt 224,102,tAll,20,1
    labelAt 224,123,tFinish,12,1
    jmp commonHelp
linked:
    labelAt 224,102,tWon,20,1
showEnter:
    cmp stage,7
    jne showNext
    labelAt 224,123,tBack,12,1
    jmp commonHelp
showNext:
    labelAt 224,123,tNext,12,1
    jmp commonHelp
stillPlaying:
    cmp moves,99
    jb showLive
    labelAt 224,102,tFull,16,1
    jmp showKeys
showLive:
    labelAt 224,102,tLive,16,1
showKeys:
    labelAt 224,123,tHelp,6,1
    labelAt 224,135,tTurn,12,1
    labelAt 224,147,tHint,8,1
commonHelp:
    labelAt 224,159,tUndo,6,1
    labelAt 224,171,tRest,6,1
    labelAt 42,192,tBottom,5,1
    ret
Panel endp

; Title and finale share a hand-drawn relay between two mountain stations.
ShowCover proc near
    mov ax,frame
    mov es,ax
    xor di,di
    xor ax,ax
    mov cx,32000
    rep stosw
    mov si,offset starMap
    mov cx,27
stars:
    lodsw
    mov di,ax
    mov byte ptr es:[di],5
    loop stars
    mov di,320*73+244
    mov al,3
    mov cx,47
    call Peak
    mov di,320*82+102
    mov al,2
    mov cx,38
    call Peak
    mov di,320*88+178
    mov al,1
    mov cx,32
    call Peak
    mov di,320*92+60
    mov al,4
    mov cx,28
    call Peak
    mov di,320*96+272
    mov al,4
    mov cx,24
    call Peak
    xor di,di
    box 0,120,320,1,4
    box 36,103,8,17,3
    box 34,96,12,10,8
    box 38,99,6,4,7
    box 44,100,94,2,8
    box 136,75,2,27,8
    box 136,75,141,2,8
    box 273,79,7,31,3
    box 268,71,17,10,18
    box 271,68,11,16,18
    box 272,72,9,8,19
    box 274,74,5,4,20
    mov di,320*69+143
    mov cx,14
glass:
    mov byte ptr es:[di],13
    mov byte ptr es:[di+1],7
    mov byte ptr es:[di+8320],13
    mov byte ptr es:[di+8321],7
    add di,319
    loop glass
    xor di,di
    box 109,132,102,22,8
    cmp modeFlag,1
    je opening
    labelAt 101,24,endTitle,20,2
    labelAt 86,48,completed,6,1
    labelAt 122,139,tAgain,0,1
    jmp bottomLine
opening:
    labelAt 101,24,introTitle,7,2
    labelAt 71,48,mission,6,1
    labelAt 125,139,tPlay,0,1
bottomLine:
    labelAt 65,163,tStagePick,6,1
    labelAt 77,184,credit,5,1
    call Present
    ret
ShowCover endp

; One triangle. DI is the summit, CX the height, AL the color.
Peak proc near
    mov bx,1
slope:
    push cx
    push di
    mov cx,bx
    rep stosb
    pop di
    add di,319
    add bx,2
    pop cx
    loop slope
    ret
Peak endp
