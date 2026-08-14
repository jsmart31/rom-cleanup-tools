@echo off
setlocal EnableExtensions DisableDelayedExpansion
title ROM Cleanup - Fast Batch

if /I not "%~1"=="__RUN__" (
    start "ROM Cleanup - Fast Batch" cmd.exe /k ""%~f0" __RUN__"
    exit /b
)

cd /d "%~dp0"
if errorlevel 1 (
    echo ERROR: Could not access "%~dp0"
    goto :END
)

set "INDEX=%TEMP%\rom_index_%RANDOM%_%RANDOM%.txt"
set "SORTED=%INDEX%.sorted"
set "DELETE_LIST=%TEMP%\rom_delete_%RANDOM%_%RANDOM%.txt"

type nul > "%INDEX%"
type nul > "%DELETE_LIST%"

echo.
echo ============================================================
echo ROM Cleanup - FAST PURE BATCH
echo ============================================================
echo Folder:
echo %CD%
echo.
echo Building index...
echo.

rem ------------------------------------------------------------
rem PASS 1: Build one index line per ZIP
rem Format:
rem key|rank|size|filename
rem ------------------------------------------------------------
for /f "delims=" %%F in ('dir /b /a-d "*.zip" 2^>nul') do call :INDEXFILE "%%F"

echo Sorting index...
sort "%INDEX%" > "%SORTED%"

echo Evaluating groups...
call :PROCESS_SORTED

rem ------------------------------------------------------------
rem PASS 2: Exact same-size trailing " 2" duplicates
rem ------------------------------------------------------------
echo Checking exact trailing-2 duplicates...
for /f "delims=" %%F in ('dir /b /a-d "* 2.zip" 2^>nul') do call :CHECK2 "%%F"

sort "%DELETE_LIST%" /unique > "%DELETE_LIST%.tmp"
move /y "%DELETE_LIST%.tmp" "%DELETE_LIST%" >nul 2>&1

for %%Z in ("%DELETE_LIST%") do set "LISTSIZE=%%~zZ"

if "%LISTSIZE%"=="0" (
    echo.
    echo No files matched the cleanup rules.
    goto :CLEANUP
)

echo.
echo ============================================================
echo Files selected for deletion:
echo ============================================================
echo.
type "%DELETE_LIST%"
echo.
echo Nothing has been deleted yet.
echo.
set /p "ANSWER=Type YES exactly to delete these files: "

if /I not "%ANSWER%"=="YES" (
    echo.
    echo Cancelled. No files were deleted.
    goto :CLEANUP
)

echo.
echo Deleting...
echo.

for /f "usebackq delims=" %%D in ("%DELETE_LIST%") do (
    if exist "%%D" (
        echo Deleting: %%~nxD
        del /q "%%D"
    )
)

echo.
echo Cleanup complete.
goto :CLEANUP


:INDEXFILE
setlocal DisableDelayedExpansion
set "FILE=%~1"
set "STEM=%~n1"
set "SIZE=%~z1"

call :COREKEY "%STEM%"
set "KEY=%RETKEY%"

call :RANK "%STEM%"
set "RANK=%RETRANK%"

>>"%INDEX%" echo %KEY%^|%RANK%^|%SIZE%^|%FILE%
endlocal
exit /b


:COREKEY
setlocal DisableDelayedExpansion
set "K=%~1"

rem Treat underscores as spaces.
set "K=%K:_= %"

rem Core title = everything before first "(" or "[".
for /f "tokens=1 delims=(" %%A in ("%K%") do set "K=%%A"
for /f "tokens=1 delims=[" %%A in ("%K%") do set "K=%%A"

rem Normalize separators/punctuation and spaces.
set "K=%K: =%"
set "K=%K:-=%"
set "K=%K:.=%"
set "K=%K:,=%"
set "K=%K:'=%"

endlocal & set "RETKEY=%K%"
exit /b


:RANK
setlocal DisableDelayedExpansion
set "S=%~1"
set /a R=0

rem US region gets top preference.
echo(%S%| findstr /I /L /C:"(U)" >nul
if not errorlevel 1 set /a R+=1000

rem Good / patched-good markers.
echo(%S%| findstr /I /L /C:"[!p]" >nul
if not errorlevel 1 set /a R+=90

echo(%S%| findstr /I /L /C:"[!]" >nul
if not errorlevel 1 set /a R+=70

rem Cleaner base dumps beat program/revision variants.
echo(%S%| findstr /I /L /C:"(PRG" >nul
if not errorlevel 1 set /a R-=250

echo(%S%| findstr /I /L /C:"(REV" >nul
if not errorlevel 1 set /a R-=200

rem Lower-priority region / special variants.
echo(%S%| findstr /I /L /C:"(VS)" >nul
if not errorlevel 1 set /a R-=500

echo(%S%| findstr /I /L /C:"(Unl)" >nul
if not errorlevel 1 set /a R-=450

echo(%S%| findstr /I /L /C:"(J)" >nul
if not errorlevel 1 set /a R-=400

echo(%S%| findstr /I /L /C:"(E)" >nul
if not errorlevel 1 set /a R-=300

echo(%S%| findstr /I /L /C:"(F)" >nul
if not errorlevel 1 set /a R-=300

echo(%S%| findstr /I /L /C:"(G)" >nul
if not errorlevel 1 set /a R-=300

echo(%S%| findstr /I /L /C:"[T+" >nul
if not errorlevel 1 set /a R-=100

echo(%S%| findstr /I /L /C:"[T-" >nul
if not errorlevel 1 set /a R-=100

endlocal & set "RETRANK=%R%"
exit /b


:PROCESS_SORTED
setlocal EnableExtensions DisableDelayedExpansion
set "CURRENTKEY="
set "BESTFILE="
set "BESTRANK=-999999"

for /f "usebackq tokens=1,2,3,* delims=|" %%A in ("%SORTED%") do (
    call :HANDLELINE "%%A" "%%B" "%%C" "%%D"
)

call :FLUSHGROUP
endlocal
exit /b


:HANDLELINE
setlocal DisableDelayedExpansion
set "KEY=%~1"
set "RANK=%~2"
set "SIZE=%~3"
set "FILE=%~4"

if not defined CURRENTKEY (
    endlocal & (
        set "CURRENTKEY=%KEY%"
        set "BESTFILE=%FILE%"
        set "BESTRANK=%RANK%"
        set "GROUPFILES=%FILE%"
        set "GROUPRANKS=%RANK%"
    )
    exit /b
)

if /I not "%CURRENTKEY%"=="%KEY%" (
    endlocal
    call :FLUSHGROUP
    set "CURRENTKEY=%KEY%"
    set "BESTFILE=%FILE%"
    set "BESTRANK=%RANK%"
    set "GROUPFILES=%FILE%"
    set "GROUPRANKS=%RANK%"
    exit /b
)

rem Same normalized title group.
if %RANK% GTR %BESTRANK% (
    set "NEWBEST=1"
) else (
    set "NEWBEST=0"
)

endlocal & (
    set "GROUPFILES=%GROUPFILES%|||%FILE%"
    set "GROUPRANKS=%GROUPRANKS%|||%RANK%"
    if "%NEWBEST%"=="1" (
        set "BESTFILE=%FILE%"
        set "BESTRANK=%RANK%"
    )
)
exit /b


:FLUSHGROUP
if not defined CURRENTKEY exit /b

setlocal EnableDelayedExpansion
set "FILES=!GROUPFILES!"
set "RANKS=!GROUPRANKS!"

:FLUSH_LOOP
for /f "tokens=1,* delims=|" %%A in ("!FILES!") do (
    set "F=%%A"
    set "RESTF=%%B"
)

for /f "tokens=1,* delims=|" %%A in ("!RANKS!") do (
    set "R=%%A"
    set "RESTR=%%B"
)

if defined F (
    if /I not "!F!"=="!BESTFILE!" (
        if !R! LSS !BESTRANK! (
            >>"%DELETE_LIST%" echo %CD%\!F!
        )
    )
)

if defined RESTF (
    set "FILES=!RESTF!"
    set "RANKS=!RESTR!"
    goto :FLUSH_LOOP
)

endlocal
set "CURRENTKEY="
set "BESTFILE="
set "BESTRANK=-999999"
set "GROUPFILES="
set "GROUPRANKS="
exit /b


:CHECK2
setlocal DisableDelayedExpansion
set "DUP=%~1"
set "STEM=%~n1"
set "EXT=%~x1"
set "DSIZE=%~z1"

set "LAST2=%STEM:~-2%"
if not "%LAST2%"==" 2" (
    endlocal
    exit /b
)

set "BASE=%STEM:~0,-2%"
set "PARTNER=%BASE%%EXT%"

if not exist "%PARTNER%" (
    endlocal
    exit /b
)

for %%P in ("%PARTNER%") do set "PSIZE=%%~zP"

if "%DSIZE%"=="%PSIZE%" (
    >>"%DELETE_LIST%" echo %CD%\%DUP%
)

endlocal
exit /b


:CLEANUP
del /q "%INDEX%" >nul 2>&1
del /q "%SORTED%" >nul 2>&1
del /q "%DELETE_LIST%" >nul 2>&1
goto :END


:END
echo.
echo Press any key to close.
pause >nul
exit

