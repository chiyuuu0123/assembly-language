@echo off
call BUILD.BAT
if not exist BUILD.OK goto end
cls
CALENDAR.EXE
echo.
echo Type CALENDAR for another month or DEBUG TRACE.EXE for single stepping.
:end
