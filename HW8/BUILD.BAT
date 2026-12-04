@echo off
if exist BUILD.OK del BUILD.OK
masm MAIN.ASM,MAIN.OBJ,MAIN.LST; > MAIN.LOG
if errorlevel 1 goto fail
masm DATA.ASM,DATA.OBJ,DATA.LST; > DATA.LOG
if errorlevel 1 goto fail
masm RECORDS.ASM,RECORDS.OBJ,RECORDS.LST; > RECORDS.LOG
if errorlevel 1 goto fail
masm DIVIDE.ASM,DIVIDE.OBJ,DIVIDE.LST; > DIVIDE.LOG
if errorlevel 1 goto fail
masm DISPLAY.ASM,DISPLAY.OBJ,DISPLAY.LST; > DISPLAY.LOG
if errorlevel 1 goto fail
link MAIN+DATA+RECORDS+DIVIDE+DISPLAY,WAGE.EXE,WAGE.MAP; > LINK.LOG
if errorlevel 1 goto fail
masm DIVTEST.ASM,DIVTEST.OBJ,DIVTEST.LST; > DIVTEST.LOG
if errorlevel 1 goto fail
link DIVTEST+DATA+RECORDS+DIVIDE+DISPLAY,DIVTEST.EXE,DIVTEST.MAP; > TESTLINK.LOG
if errorlevel 1 goto fail
echo PASS > BUILD.OK
echo Wage table and division checks built successfully.
goto end
:fail
echo Build failed. See the assembly and link logs.
:end
