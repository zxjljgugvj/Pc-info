@echo off
setlocal
title UDP File Receiver
    echo ==========================================
    echo       RECEIVE FILE VIA PLAYIT UDP
    echo ==========================================
echo Received files will be saved to:
echo %~dp0received
echo.
python "%~dp0receive.py"
pause
