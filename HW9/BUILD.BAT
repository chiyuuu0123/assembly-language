@echo off
if exist BUILD.OK del BUILD.OK
masm PROBE.ASM,PROBE.OBJ,PROBE.LST; > ASM.LOG
if errorlevel 1 goto fail
link PROBE.OBJ,PROBE.EXE,PROBE.MAP; > LINK.LOG
if errorlevel 1 goto fail
echo PASS > BUILD.OK
goto end
:fail
echo Build failed. See ASM.LOG or LINK.LOG.
:end
