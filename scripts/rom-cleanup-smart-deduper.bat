@echo off
setlocal EnableExtensions DisableDelayedExpansion
title ROM Cleanup - Region and Variant Deduper

cd /d "%~dp0" || goto :STARTFAIL

set "LIST=%TEMP%\rom_cleanup_%RANDOM%_%RANDOM%.txt"
type nul > "%LIST%"

echo.
echo ============================================================
echo ROM Cleanup - PREVIEW MODE
echo ============================================================
echo Folder:
echo %CD%
echo.
echo Rules:
echo   - Prefer (U) over other region / VS / Unl variants
echo   - Prefer [!] or [!p] when otherwise comparable
echo   - Penalize PRG / REV variants versus a cleaner (U) dump
echo   - Treat underscores, spaces, punctuation and tag suffixes
echo     as equivalent when building the core game title
echo   - Delete " 2.zip" only when its non-2 partner exists and
echo     is exactly the same size
echo.
echo No files are deleted until you type YES.
echo.

for %%F in (*.zip) do (
    if exist "%%~fF" call :EVALUATE "%%~fF"
)

sort "%LIST%" /unique > "%LIST%.tmp"
move /y "%LIST%.tmp" "%LIST%" >nul 2>&1

for %%Z in ("%LIST%") do set "LISTSIZE=%%~zZ"
if "%LISTSIZE%"=="0" goto :NOTHING

echo Files selected for deletion:
echo.
type "%LIST%"
echo.
echo ============================================================
set /p "ANSWER=Type YES exactly to delete the files above: "

if /I not "%ANSWER%"=="YES" goto :CANCEL

echo.
echo Deleting...
echo.

for /f "usebackq delims=" %%D in ("%LIST%") do (
    if exist "%%D" (
        echo Deleting: %%~nxD
        del /q "%%D"
    )
)

del /q "%LIST%" >nul 2>&1

echo.
echo Cleanup complete.
echo.
pause
exit /b 0


:EVALUATE
setlocal DisableDelayedExpansion
set "A_FULL=%~1"
set "A_STEM=%~n1"
set "A_EXT=%~x1"
set "A_SIZE=%~z1"

rem ------------------------------------------------------------
rem Special rule: trailing " 2"
rem Delete only if exact non-2 partner exists and byte size matches.
rem ------------------------------------------------------------
call :TRAILING2 "%A_FULL%"
if "%TRAIL2DELETE%"=="1" (
    >>"%LIST%" echo %A_FULL%
    endlocal
    exit /b
)

call :MAKEKEY "%A_STEM%"
set "A_KEY=%RETKEY%"

call :SCORE "%A_STEM%"
set "A_SCORE=%RETSCORE%"

rem Compare this file against every other ZIP in this directory.
for %%G in (*.zip) do (
    if /I not "%%~fG"=="%A_FULL%" call :COMPARE "%A_FULL%" "%%~fG" "%A_KEY%" "%A_SCORE%"
)

endlocal
exit /b


:COMPARE
setlocal DisableDelayedExpansion
set "A_FULL=%~1"
set "B_FULL=%~2"
set "A_KEY=%~3"
set "A_SCORE=%~4"
set "B_STEM=%~n2"

call :MAKEKEY "%B_STEM%"
set "B_KEY=%RETKEY%"

if /I not "%A_KEY%"=="%B_KEY%" (
    endlocal
    exit /b
)

call :SCORE "%B_STEM%"
set "B_SCORE=%RETSCORE%"

rem Delete A only if B is clearly preferred.
if %B_SCORE% GTR %A_SCORE% (
    >>"%LIST%" echo %A_FULL%
)

endlocal
exit /b


:TRAILING2
setlocal DisableDelayedExpansion
set "T_FULL=%~1"
set "T_DIR=%~dp1"
set "T_STEM=%~n1"
set "T_EXT=%~x1"
set "T_SIZE=%~z1"
set "T_DELETE=0"

rem Determine whether the stem ends in space+2.
set "T_LAST2=%T_STEM:~-2%"
if not "%T_LAST2%"==" 2" (
    endlocal & set "TRAIL2DELETE=0"
    exit /b
)

set "T_BASE=%T_STEM:~0,-2%"
set "T_PARTNER=%T_DIR%%T_BASE%%T_EXT%"

if not exist "%T_PARTNER%" (
    endlocal & set "TRAIL2DELETE=0"
    exit /b
)

for %%P in ("%T_PARTNER%") do set "P_SIZE=%%~zP"

if "%T_SIZE%"=="%P_SIZE%" set "T_DELETE=1"

endlocal & set "TRAIL2DELETE=%T_DELETE%"
exit /b


:MAKEKEY
setlocal DisableDelayedExpansion
set "K=%~1"

rem Strip variant/tag suffixes from the first "(" or "[" onward.
for /f "tokens=1 delims=(" %%A in ("%K%") do set "K=%%~A"
for /f "tokens=1 delims=[" %%A in ("%K%") do set "K=%%~A"

rem Normalize common filename separators/punctuation.
set "K=%K: =%"
set "K=%K:_=%"
set "K=%K:-=%"
set "K=.%K%"
set "K=%K:.=%"
set "K=%K:,=%"
set "K=%K:'=%"
set "K=%K:&=%"
set "K=%K:!=%"
set "K=%K:+=%"
set "K=%K:~=%"

endlocal & set "RETKEY=%K%"
exit /b


:SCORE
setlocal DisableDelayedExpansion
set "S=%~1"
set /a SCORE=0

rem ------------------------------------------------------------
rem Preference weights.
rem Higher score wins inside the same normalized-title group.
rem ------------------------------------------------------------

call :HASTAG "%S%" "(U)"
if "%TAGFOUND%"=="1" set /a SCORE+=1000

call :HASTAG "%S%" "[!p]"
if "%TAGFOUND%"=="1" set /a SCORE+=80

call :HASTAG "%S%" "[!]"
if "%TAGFOUND%"=="1" set /a SCORE+=60

call :HASTAG "%S%" "(PRG"
if "%TAGFOUND%"=="1" set /a SCORE-=300

call :HASTAG "%S%" "(REV"
if "%TAGFOUND%"=="1" set /a SCORE-=250

call :HASTAG "%S%" "(VS)"
if "%TAGFOUND%"=="1" set /a SCORE-=500

call :HASTAG "%S%" "(UNL)"
if "%TAGFOUND%"=="1" set /a SCORE-=450

call :HASTAG "%S%" "(J)"
if "%TAGFOUND%"=="1" set /a SCORE-=400

call :HASTAG "%S%" "(E)"
if "%TAGFOUND%"=="1" set /a SCORE-=300

call :HASTAG "%S%" "(F)"
if "%TAGFOUND%"=="1" set /a SCORE-=300

call :HASTAG "%S%" "(G)"
if "%TAGFOUND%"=="1" set /a SCORE-=300

call :HASTAG "%S%" "[T+"
if "%TAGFOUND%"=="1" set /a SCORE-=100

call :HASTAG "%S%" "[T-"
if "%TAGFOUND%"=="1" set /a SCORE-=100

endlocal & set "RETSCORE=%SCORE%"
exit /b


:HASTAG
setlocal DisableDelayedExpansion
set "HAY=%~1"
set "NEEDLE=%~2"
set "TEST=%HAY%"
call set "TEST=%%TEST:%NEEDLE%=%%"

if /I "%TEST%"=="%HAY%" (
    endlocal & set "TAGFOUND=0"
) else (
    endlocal & set "TAGFOUND=1"
)
exit /b


:NOTHING
del /q "%LIST%" >nul 2>&1
echo No files matched the cleanup rules.
echo.
pause
exit /b 0


:CANCEL
del /q "%LIST%" >nul 2>&1
echo.
echo Cancelled. No files were deleted.
echo.
pause
exit /b 0


:STARTFAIL
echo.
echo ERROR: Could not access the folder containing this BAT file.
echo.
echo BAT location:
echo "%~dp0"
echo.
pause
exit /b 1

