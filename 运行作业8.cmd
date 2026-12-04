@echo off
cd /d "%~dp0HW8"
if not exist "..\tools\DOSBox\DOSBox.exe" (
    echo DOSBox not found. See ENVIRONMENT.md.
    pause
    exit /b 1
)
start "" "..\tools\DOSBox\DOSBox.exe" -noconsole -conf DOSBOX.CONF -c "mount c ." -c "c:" -c "DEMO.BAT"
call BUILD_C.cmd
if errorlevel 1 (
    pause
    exit /b 1
)
echo === Assignment 8: C reference, Windows x86 ===
WAGE_C.EXE
pause
