@echo off
setlocal
cd /d "%~dp0"
set "taskWatcom=%WATCOM%"
if not defined taskWatcom for %%D in ("..\tools\Watcom") do set "taskWatcom=%%~fD"
if not exist "%taskWatcom%\binnt64\wcl.exe" if not exist "%taskWatcom%\binnt\wcl.exe" if not defined WATCOM for %%D in ("..\..\tools\Watcom") do set "taskWatcom=%%~fD"
set "taskBin=%taskWatcom%\binnt64"
if not exist "%taskBin%\wcl.exe" set "taskBin=%taskWatcom%\binnt"
if not exist "%taskBin%\wcl.exe" (
    echo Open Watcom not found. See ENVIRONMENT.md or set WATCOM.
    exit /b 1
)
set "WATCOM=%taskWatcom%"
set "PATH=%taskBin%;%PATH%"
set "INCLUDE=%WATCOM%\h"
"%taskBin%\wcl.exe" -bt=dos -0 -ms -od -s -w4 -we -fe=OVERFLOW.EXE -fm=OVERFLOW.MAP OVERFLOW.C
if errorlevel 1 exit /b 1
"%taskBin%\wdis.exe" -l=C_RAW.TXT OVERFLOW.OBJ
exit /b %errorlevel%
