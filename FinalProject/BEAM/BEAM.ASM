; BEAM RELAY - 8086, DOS MZ. Build with: jwasm -0 -mz BEAM.ASM
; DS = game data. ES = draw buffer except while copying memory.
.8086
stk segment para stack 'STACK'
    db 1024 dup (?)
stk ends

frame segment para public 'FAR_DATA'
    db 64000 dup (?)
frame ends

game segment para public 'DATA'
include MAPS.INC
modeFlag    db 1                ; 1 = title, 0 = board, 2 = finale
stage       db 0                ; 0..7
solved      db 0                ; one bit per completed stage, this session
mirrors     db ?
state       db ?                ; 0 = /, 1 = backslash, bit i = mirror i
selected    db ?
moves       db ?
history     db 99 dup (?)       ; only the id is needed for undo
board       db 99 dup (?)       ; 9 x 11, outer wall included
sourcePos   dw ?
bitTab      db 1,2,4,8,16,32,64,128
delta       dw 1,-11,-1,11     ; R U L D
ray         db 99 dup (?)       ; low four bits = lit half-lines R U L D
painting    db ?
won         db ?
answers     db 256 dup (?)
answerCount dw ?
remaining   db ?
bestDiff    db ?
include ART.INC
game ends

code segment para public 'CODE'
assume cs:code, ds:game, ss:stk
start:
    mov ax,game
    mov ds,ax
    cld
    mov ax,13h
    int 10h
    call SetColors
splash:
    call ShowCover
    jmp waitKey
reload:
    mov modeFlag,0
    call LoadLevel
changed:
    call Analyze
redraw:
    call DrawScreen
waitKey:
    xor ah,ah
    int 16h
    cmp al,27
    jne checkStage
    mov ax,3
    int 10h
    mov ax,4C00h
    int 21h
checkStage:
    cmp modeFlag,0
    je stageKey
    cmp al,13
    je newGame
    cmp al,'1'
    jb waitKey
    cmp al,'8'
    ja waitKey
    mov solved,0               ; selecting from the cover starts a new run
    jmp stageKey
newGame:
    mov solved,0
    mov stage,0
    jmp reload
stageKey:
    cmp al,'1'
    jb commands
    cmp al,'8'
    ja commands
    sub al,'1'
    mov stage,al
    jmp reload
commands:
    cmp ah,4Bh
    je previous
    cmp ah,4Dh
    je advance
    cmp al,9
    je advance
    cmp al,13
    je nextLevel
    cmp al,' '
    je rotate
    or al,20h
    cmp al,'r'
    je reload
    cmp al,'u'
    je undoMove
    cmp al,'h'
    jne ignored
    jmp giveHint
ignored:
    jmp waitKey
previous:
    cmp selected,0
    jne goLeft
    mov al,mirrors
    mov selected,al
goLeft:
    dec selected
    jmp redraw
advance:
    inc selected
    mov al,selected
    cmp al,mirrors
    jb selectionReady
    mov selected,0
selectionReady:
    jmp redraw
nextLevel:
    cmp won,0
    je ignored
    cmp solved,255
    jne proceed
    mov modeFlag,2
    jmp splash
proceed:
    inc stage
    and stage,7
    jmp reload
rotate:
    cmp won,1
    je ignored
    cmp moves,99
    jae ignored
    xor bx,bx
    mov bl,moves
    mov al,selected
    mov history[bx],al
    inc moves
    jmp toggle
undoMove:
    cmp moves,0
    jne popMove
    jmp waitKey
popMove:
    dec moves
    xor bx,bx
    mov bl,moves
    mov al,history[bx]
    mov selected,al
toggle:
    mov bl,al
    mov al,bitTab[bx]
    xor state,al
    jmp changed
giveHint:
    mov al,bestDiff
    or al,al
    jnz findBit
    jmp waitKey
findBit:
    xor bl,bl
bitLoop:
    shr al,1
    jc bitReady
    inc bl
    jmp bitLoop
bitReady:
    mov selected,bl
    jmp redraw

; Copy one fixed-size record. Test all 2^n states once per load.
LoadLevel proc near
    push ds
    pop es
    mov al,stage
    mov bl,101
    mul bl
    mov si,offset levels
    add si,ax
    lodsb
    mov mirrors,al
    lodsb
    mov state,al
    mov di,offset board
    mov cx,99
    rep movsb
    mov di,offset board
    mov al,'S'
    mov cx,99
    repne scasb
    sub di,offset board
    dec di
    mov sourcePos,di
    mov selected,0
    mov moves,0
    mov painting,0
    mov answerCount,0
    mov cl,mirrors
    mov bp,1
    shl bp,cl
    xor di,di
trial:
    mov ax,di
    call Trace
    jnc miss
    mov bx,answerCount
    mov ax,di
    mov answers[bx],al
    inc answerCount
miss:
    inc di
    cmp di,bp
    jb trial
    ret
LoadLevel endp

; AL = mirror state. Return CF=1 on T. Preserves BP, DI.
; DL = direction, DH = trial bits. SI is always a board index.
Trace proc near
    mov dh,al
    xor dl,dl
    mov si,sourcePos
    xor bx,bx
    mov cx,252                 ; 63 cells x 4 directions
rayStep:
    mov bl,dl
    cmp painting,0
    je moveRay
    mov al,bitTab[bx]
    or ray[si],al              ; outgoing half
moveRay:
    shl bx,1
    add si,delta[bx]
    mov al,board[si]
    cmp al,'#'
    je rayMiss
    cmp al,'S'
    je rayMiss
    cmp painting,0
    je inspect
    mov bl,dl
    xor bl,2                   ; opposite direction
    mov ah,bitTab[bx]
    or ray[si],ah              ; incoming half, retain earlier crossings
inspect:
    cmp al,'T'
    je rayHit
    cmp al,'.'
    je keepGoing
    sub al,'0'
    mov bl,al
    test dh,bitTab[bx]
    jnz backMirror
    xor dl,1                   ; / : R <-> U, L <-> D
    jmp keepGoing
backMirror:
    xor dl,3                   ; backslash : R <-> D, L <-> U
keepGoing:
    loop rayStep
rayMiss:
    clc
    ret
rayHit:
    stc
    ret
Trace endp

; Rebuild the current ray. Minimize popcount(state XOR answer).
Analyze proc near
    push ds
    pop es
    xor ax,ax
    mov di,offset ray
    mov cx,99
    rep stosb
    mov painting,1
    mov won,0
    mov al,state
    call Trace
    jnc measure
    mov won,1
    xor bx,bx
    mov bl,stage
    mov al,bitTab[bx]
    or solved,al
measure:
    mov remaining,9
    xor si,si
eachAnswer:
    mov al,answers[si]
    xor al,state
    mov ah,al
    xor bl,bl
countBits:
    shr al,1
    adc bl,0                   ; shifted-out bit is in CF
    or al,al
    jnz countBits
    cmp bl,remaining
    jae later
    mov remaining,bl
    mov bestDiff,ah
later:
    inc si
    cmp si,answerCount
    jb eachAnswer
    ret
Analyze endp

include VIDEO.INC
code ends
end start
