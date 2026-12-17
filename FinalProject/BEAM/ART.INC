; VGA DAC triplets (0..63). The art is generated from these colors and shapes.
palette db 3,5,10, 5,9,16, 7,13,21, 10,18,28
        db 15,24,34, 31,41,49, 49,56,61, 61,63,63
        db 9,56,51, 7,34,35, 4,19,24, 20,61,62
        db 63,47,13, 63,60,37, 40,24,8, 18,15,12
        db 63,25,26, 34,12,18, 37,32,62, 17,14,36
        db 35,62,32, 10,28,24
; Five columns per glyph, top pixel in bit zero. ASCII 32 to 90, slots 60 and 62 draw left and right arrows.
font5 db 0,0,0,0,0, 0,0,95,0,0, 0,7,0,7,0, 20,127,20,127,20
    db 36,42,127,42,18, 99,19,8,100,99, 54,73,85,34,80, 0,0,7,0,0
    db 0,28,34,65,0, 0,65,34,28,0, 20,8,62,8,20, 8,8,62,8,8
    db 0,64,48,0,0, 8,8,8,8,8, 0,96,96,0,0, 64,48,8,6,1
    db 62,81,73,69,62, 0,66,127,64,0, 98,81,73,73,70, 34,65,73,73,54
    db 24,20,18,127,16, 39,69,69,69,57, 62,73,73,73,50, 1,113,9,5,3
    db 54,73,73,73,54, 38,73,73,73,62, 0,54,54,0,0, 0,64,54,0,0
    db 8,28,42,8,8, 20,20,20,20,20, 8,8,42,28,8, 2,1,81,9,6
    db 62,65,93,85,30
    db 126,9,9,9,126, 127,73,73,73,54, 62,65,65,65,34, 127,65,65,34,28
    db 127,73,73,73,65, 127,9,9,9,1, 62,65,73,73,122, 127,8,8,8,127
    db 0,65,127,65,0, 32,64,65,63,1, 127,8,20,34,65, 127,64,64,64,64
    db 127,2,12,2,127, 127,4,8,16,127, 62,65,65,65,62, 127,9,9,9,6
    db 62,65,81,33,94, 127,9,25,41,70, 38,73,73,73,50, 1,1,127,1,1
    db 63,64,64,64,63, 15,48,64,48,15, 127,32,24,32,127
    db 99,20,8,20,99, 3,4,120,4,3, 97,81,73,69,67
ink db ?
zoom db ?
titleA db 'BEAM',0
titleB db 'RELAY',0
stageTxt db 'STAGE 0',0
names dw offset n1,offset n2,offset n3,offset n4
      dw offset n5,offset n6,offset n7,offset n8
n1 db 'FIRST LIGHT',0
n2 db 'DOGLEG',0
n3 db 'UPLINK',0
n4 db 'SWITCHBACK',0
n5 db 'OVERPASS',0
n6 db 'FOLDBACK',0
n7 db 'PARALLAX',0
n8 db 'DEEP SPACE',0
tMoves db 'TURNS',0
tLeft db 'MIN',0
digits db '00',0
tLive db 'OFFLINE',0
tWon db 'LINKED',0
tFull db 'UNDO / RESET',0
tNext db 'ENTER  NEXT',0
tBack db 'ENTER  FIRST',0
tAll db 'ALL LINKED',0
tHelp db 60,' ',62,'  SELECT',0
tTurn db 'SPC  ROTATE',0
tHint db 'H    HINT',0
tUndo db 'U    UNDO',0
tRest db 'R    RESET',0
tBottom db '1-8  STAGE     TAB  SELECT     ESC  EXIT',0
tFinish db 'ENTER  END',0
introTitle db 'BEAM RELAY',0
endTitle db 'ALL LINKED',0
mission db 'GUIDE THE BEAM TO THE RECEIVER',0
completed db '08 / 08   STATIONS ONLINE',0
tPlay db 'ENTER  START',0
tAgain db 'ENTER  REPLAY',0
credit db 'ZHANG GUOXIONG   /   2352875',0
tStagePick db '1-8  SELECT STAGE      ESC  EXIT',0
starMap dw 3214,4518,5480,4020,2230,6320,6030,8391,9550,15647
        dw 14108,19380,17502,18540,22057,21183,24830,23977,26740
        dw 27310,29735,31481,32359,32859,28005,29723,31581,20941
