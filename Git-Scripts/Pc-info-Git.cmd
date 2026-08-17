@echo off
setlocal EnableExtensions
title PC-Info - Git Manager

rem Always work from the PC-Info project root.
set "PROJECT_DIR=%~dp0.."
pushd "%PROJECT_DIR%" >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Cannot open the PC-Info project folder.
    pause
    exit /b 1
)

rem Make sure this is actually a Git repository.
if not exist ".git" (
    echo [ERROR] This folder is not a Git repository.
    echo.
    echo Expected Git repository:
    echo %CD%
    echo.
    echo Run this script from a cloned/initialized PC-Info repository.
    pause
    popd
    exit /b 1
)

:MENU
cls
echo ==========================================
echo           PC-Info - Git Manager
echo ==========================================
echo.
echo   1. Upload changes to GitHub
echo   2. Download changes from GitHub
echo   3. Show Git status
echo   4. Show remote repository
echo   5. Open PC-Info on GitHub
echo   0. Exit
echo.
choice /C 123450 /N /M "Choose an action: "

if errorlevel 6 goto :END
if errorlevel 5 goto :OPEN
if errorlevel 4 goto :REMOTE
if errorlevel 3 goto :STATUS
if errorlevel 2 goto :DOWNLOAD
if errorlevel 1 goto :UPLOAD
goto :MENU

:UPLOAD
cls
echo ==========================================
echo        Uploading PC-Info changes
echo ==========================================
echo.

call :CHECK_REMOTE
if errorlevel 1 goto :ERROR

echo Current changes:
git status --short
echo.

git diff --quiet
git diff --cached --quiet
if not errorlevel 1 (
    rem The staged diff is empty; continue to check for untracked/unstaged files.
)

git add -A
if errorlevel 1 goto :ERROR

git diff --cached --quiet
if not errorlevel 1 (
    echo No changes to commit.
    echo.
    echo Checking whether GitHub is already up to date...
    git push
    if errorlevel 1 goto :ERROR
    echo.
    echo Done.
    pause
    goto :MENU
)

echo.
set "MESSAGE="
set /P "MESSAGE=Commit message (Enter = Update PC-Info): "
if not defined MESSAGE set "MESSAGE=Update PC-Info"

git commit -m "%MESSAGE%"
if errorlevel 1 goto :ERROR

echo.
echo Pushing to:
git remote get-url origin
echo.

git push origin main
if errorlevel 1 (
    echo.
    echo [ERROR] Push failed.
    echo If GitHub has commits that are not local, do NOT use force push.
    echo Use the Download option first, resolve any conflicts, then upload again.
    pause
    goto :MENU
)

echo.
echo ==========================================
echo   Successfully uploaded PC-Info!
echo ==========================================
pause
goto :MENU

:DOWNLOAD
cls
echo ==========================================
echo        Downloading PC-Info changes
echo ==========================================
echo.

call :CHECK_REMOTE
if errorlevel 1 goto :ERROR

git pull --ff-only origin main
if errorlevel 1 (
    echo.
    echo [ERROR] Fast-forward update was not possible.
    echo Your local and GitHub histories may have diverged.
    echo No changes were force-applied.
    pause
    goto :MENU
)

echo.
echo PC-Info is up to date.
pause
goto :MENU

:STATUS
cls
echo ==========================================
echo             Git Status
echo ==========================================
echo.
git status -sb
echo.
echo Recent commits:
git log --oneline --decorate -5
echo.
pause
goto :MENU

:REMOTE
cls
echo ==========================================
echo          Remote Repository
echo ==========================================
echo.
git remote -v
echo.
pause
goto :MENU

:OPEN
start "" "https://github.com/zxjljgugvj/PC-Info"
goto :MENU

:CHECK_REMOTE
set "REMOTE_URL="
for /f "delims=" %%A in ('git remote get-url origin 2^>nul') do set "REMOTE_URL=%%A"

if not defined REMOTE_URL (
    echo [ERROR] No GitHub remote named "origin" is configured.
    exit /b 1
)

echo Connected remote:
echo %REMOTE_URL%
echo.

echo %REMOTE_URL% | findstr /I /C:"github.com/zxjljgugvj/PC-Info" >nul
if errorlevel 1 (
    echo [ERROR] The remote is NOT the PC-Info repository.
    echo Expected:
    echo https://github.com/zxjljgugvj/PC-Info.git
    echo.
    echo Current:
    echo %REMOTE_URL%
    exit /b 1
)

exit /b 0

:ERROR
echo.
echo [ERROR] Git could not finish this action.
echo Read the message above.
pause
goto :MENU

:END
popd
endlocal
exit /b 0
