@echo off
setlocal EnableExtensions
chcp 65001 >nul

set "PROJECT_ROOT=%~dp0"
title PC Info

if not exist "%PROJECT_ROOT%config.jsonc" (
    echo [ERROR] config.jsonc was not found next to this launcher.
    pause
    exit /b 1
)

where fastfetch >nul 2>&1
if not errorlevel 1 goto :launch

echo Fastfetch was not found. Installing it with Windows Package Manager...
where winget >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Windows Package Manager ^(winget^) is not available.
    echo Install Fastfetch manually from https://github.com/fastfetch-cli/fastfetch
    echo Then ensure that fastfetch is available in PATH and start this file again.
    pause
    exit /b 1
)

winget install fastfetch --source winget --accept-package-agreements --accept-source-agreements
if errorlevel 1 (
    echo [ERROR] Fastfetch could not be installed.
    echo Check your Internet connection and run this file again.
    pause
    exit /b 1
)

rem WinGet portable applications are exposed here immediately after installation.
set "PATH=%LOCALAPPDATA%\Microsoft\WinGet\Links;%PATH%"
where fastfetch >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Fastfetch was installed, but it is not available in this window yet.
    echo Close this window, open PC-Info.bat again, and it will start normally.
    pause
    exit /b 1
)

:launch
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%PROJECT_ROOT%scripts\pc-info.ps1"
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo PC Info ended with code %EXIT_CODE%.
    pause
)

exit /b %EXIT_CODE%
