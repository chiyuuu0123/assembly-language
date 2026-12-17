@echo off
setlocal
cd /d "%~dp0BEAM" || exit /b 1
if not exist "BEAM.EXE" (
    echo BEAM.EXE is missing. Extract the entire project before running.
    pause
    exit /b 1
)

set "DOSBOX=%~dp0..\tools\DOSBox\DOSBox.exe"
if exist "%DOSBOX%" goto play
set "DOSBOX=%ProgramFiles(x86)%\DOSBox-0.74-3\DOSBox.exe"
if exist "%DOSBOX%" goto play
set "DOSBOX=%ProgramFiles%\DOSBox-0.74-3\DOSBox.exe"
if exist "%DOSBOX%" goto play
set "DOSBOX=%ProgramFiles%\DOSBox Staging\dosbox.exe"
if exist "%DOSBOX%" goto play
for %%I in (dosbox.exe) do set "DOSBOX=%%~$PATH:I"
if defined DOSBOX goto play
echo DOSBox not found. See FinalProject\README.md.
echo You can also drag BEAM\BEAM.EXE onto DOSBox.exe.
pause
exit /b 1

:play
"%DOSBOX%" -c "mount c ." -c "c:" -c "BEAM.EXE" -c "exit"
exit /b %errorlevel%
