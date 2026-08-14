@echo off
setlocal EnableExtensions EnableDelayedExpansion

REM Scans the directory this BAT file is run from.
REM Deletes files whose name ends in " 2" before the extension
REM ONLY when a corresponding file without " 2" exists
REM and both files have exactly the same size.

pushd "%~dp0"

for %%F in (* 2.*) do (
    set "dup=%%~nxF"
    set "name=%%~nF"
    set "ext=%%~xF"

    REM Remove the trailing " 2" from the filename stem
    set "base=!name:~0,-2!!ext!"

    if exist "!base!" (
        for %%A in ("%%F") do set "dupSize=%%~zA"
        for %%B in ("!base!") do set "baseSize=%%~zB"

        if "!dupSize!"=="!baseSize!" (
            echo Deleting duplicate:
            echo   "%%~nxF"
            echo Matches:
            echo   "!base!"
            echo.
            del /q "%%F"
        )
    )
)

popd
endlocal

