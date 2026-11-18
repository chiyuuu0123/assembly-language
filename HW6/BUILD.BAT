@echo off
if exist BUILD.OK del BUILD.OK
masm CALENDAR.ASM,CALENDAR.OBJ,CALENDAR.LST; > ASM.LOG
if errorlevel 1 goto fail
link CALENDAR.OBJ,CALENDAR.EXE,CALENDAR.MAP; > LINK.LOG
if errorlevel 1 goto fail
echo PASS > BUILD.OK
echo Calendar built successfully.
goto end
:fail
echo Build failed. See ASM.LOG or LINK.LOG.
:end
