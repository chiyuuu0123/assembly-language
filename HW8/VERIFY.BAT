@echo off
if exist DONE.TXT del DONE.TXT
call BUILD.BAT
if not exist BUILD.OK goto fail
WAGE.EXE > DOSOUT.TXT
if errorlevel 1 goto fail
DIVTEST.EXE > DIVOUT.TXT
if errorlevel 1 goto fail
DEBUG WAGE.EXE < DUMP.TXT > TABLE.LOG
if errorlevel 1 goto fail
echo DONE > DONE.TXT
exit
:fail
echo FAILED > DONE.TXT
exit
