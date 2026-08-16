@echo off
setlocal
title UDP File Sender via playit

REM === Saved playit address ===
set "HOST=change it"
set "PORT=1286"

if "%~1"=="" (
    echo.
    echo ==========================================
    echo       SEND FILE VIA PLAYIT UDP
    echo ==========================================
    echo.
    echo Drag a file onto this BAT file.
    echo.
    pause
    exit /b 1
)

if not exist "%~1" (
    echo File not found!
    pause
    exit /b 1
)

echo.
echo ==========================================
echo       UDP FILE TRANSFER
echo ==========================================
echo.
echo File: %~nx1
echo Server: %HOST%:%PORT%
echo.
echo Starting transfer...
echo.

python "%~dp0send.py" "%~1" "%HOST%" "%PORT%"

echo.
pause