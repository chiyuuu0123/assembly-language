@echo off
call BUILD.BAT
if not exist BUILD.OK goto end
cls
CALENDAR.EXE
echo.
echo Type CALENDAR to display another month.
:end
