@echo off
setlocal
cd /d "%~dp0"
set "taskVcVars=%VCVARS32%"
for %%V in (2022 2019) do for %%E in (Community Professional Enterprise BuildTools) do if not defined taskVcVars if exist "%ProgramFiles%\Microsoft Visual Studio\%%V\%%E\VC\Auxiliary\Build\vcvars32.bat" set "taskVcVars=%ProgramFiles%\Microsoft Visual Studio\%%V\%%E\VC\Auxiliary\Build\vcvars32.bat"
for %%V in (2022 2019) do for %%E in (Community Professional Enterprise BuildTools) do if not defined taskVcVars if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\%%V\%%E\VC\Auxiliary\Build\vcvars32.bat" set "taskVcVars=%ProgramFiles(x86)%\Microsoft Visual Studio\%%V\%%E\VC\Auxiliary\Build\vcvars32.bat"
if not defined taskVcVars (
    echo Visual Studio C++ tools not found. Set VCVARS32 to vcvars32.bat.
    exit /b 1
)
call "%taskVcVars%"
if errorlevel 1 exit /b 1
"%VCToolsInstallDir%bin\Hostx86\x86\cl.exe" /nologo /TC /W4 /Od /Oy- /GS- /MT /c /FAs /FaCAL_C.COD /FoCAL_C.OBJ CAL_C.C
if errorlevel 1 exit /b 1
"%VCToolsInstallDir%bin\Hostx86\x86\link.exe" /nologo /OUT:CAL_C.EXE /SUBSYSTEM:CONSOLE /INCREMENTAL:NO /MAP:CAL_C.MAP CAL_C.OBJ
if errorlevel 1 exit /b 1
"%VCToolsInstallDir%bin\Hostx86\x86\dumpbin.exe" /nologo /DISASM:BYTES CAL_C.OBJ > C_RAW.TXT
if errorlevel 1 exit /b 1
"%VCToolsInstallDir%bin\Hostx86\x86\dumpbin.exe" /nologo /RELOCATIONS CAL_C.OBJ > C_RELOC.TXT
if errorlevel 1 exit /b 1
rem Run CHECK.py check to execute the calendar tests.
exit /b %errorlevel%
