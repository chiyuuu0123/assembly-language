@echo off
if exist DONE.TXT del DONE.TXT
call BUILD.BAT
if not exist BUILD.OK goto fail
OVERFLOW.EXE > DOSOUT.TXT
if errorlevel 1 goto fail
PROBE.EXE > PROBEOUT.TXT
if errorlevel 1 goto fail
DEBUG PROBE.EXE < STEPS.TXT > TRACE.LOG
if errorlevel 1 goto fail
echo DONE > DONE.TXT
exit
:fail
echo FAILED > DONE.TXT
exit
