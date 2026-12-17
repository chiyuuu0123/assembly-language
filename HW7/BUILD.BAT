@echo off
if exist BUILD.OK del BUILD.OK
masm MAIN.ASM,MAIN.OBJ,MAIN.LST; > MAIN.LOG
if errorlevel 1 goto fail
masm INPUT.ASM,INPUT.OBJ,INPUT.LST; > INPUT.LOG
if errorlevel 1 goto fail
masm CALC.ASM,CALC.OBJ,CALC.LST; > CALC.LOG
if errorlevel 1 goto fail
masm DISPLAY.ASM,DISPLAY.OBJ,DISPLAY.LST; > DISPLAY.LOG
if errorlevel 1 goto fail
link MAIN+INPUT+CALC+DISPLAY,CALENDAR.EXE,CALENDAR.MAP; > LINK.LOG
if errorlevel 1 goto fail
masm TRACE.ASM,TRACE.OBJ,TRACE.LST; > TRACEASM.LOG
if errorlevel 1 goto fail
masm TARGETS.ASM,TARGETS.OBJ,TARGETS.LST; > TARGETS.LOG
if errorlevel 1 goto fail
link TRACE+TARGETS,TRACE.EXE,TRACE.MAP; > TRCLINK.LOG
if errorlevel 1 goto fail
echo PASS > BUILD.OK
echo Both programs built successfully.
goto end
:fail
echo Build failed. See the assembly and link logs.
:end
