@echo off
call BUILD.BAT
if not exist BUILD.OK goto end
cls
WAGE.EXE
echo.
echo Type WAGE to display the table again.
:end
