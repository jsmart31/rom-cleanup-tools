@echo off
setlocal DisableDelayedExpansion

REM Delete duplicate files whose filename ends in " 2" before the extension.
REM Example:
REM   AAAHH!!! Real Monsters (4) [!] 2.zip
REM   AAAHH!!! Real Monsters (4) [!] .zip
REM If both files exist and are exactly the same size, the " 2" copy is deleted.
REM
REM This version is safe for filenames containing !, spaces, parentheses, and brackets.

pushd "%~dp0" || (
    echo ERROR: Could not access "%~dp0"
    pause
    exit /b 1
)

echo Scanning:
echo %CD%
echo.

for %%F in ("* 2.*") do (
    if exist "%%~fF" call :CheckFile "%%~fF"
)

echo.
echo Scan complete.
pause
popd
exit /b

:CheckFile
setlocal DisableDelayedExpansion

set "dup=%~1"
set "dupName=%~n1"
set "dupExt=%~x1"

REM Strip the final two characters: space + 2
call set "baseStem=%%dupName:~0,-2%%"
set "base=%~dp1%baseStem%%dupExt%"

if not exist "%base%" (
    endlocal
    exit /b
)

for %%A in ("%dup%") do set "dupSize=%%~zA"
for %%B in ("%base%") do set "baseSize=%%~zB"

if "%dupSize%"=="%baseSize%" (
    echo DELETE:
    echo   "%dup%"
    echo MATCH:
    echo   "%base%"
    echo SIZE:
    echo   %dupSize% bytes
    echo.
    del /q "%dup%"
) else (
    echo SKIP - different sizes:
    echo   "%dup%"
    echo   "%base%"
    echo.
)

endlocal
exit /b

