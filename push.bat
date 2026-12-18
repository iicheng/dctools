@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "LOG=%~dp0push_result.log"

echo ======================================== > "%LOG%"
echo   Pushing local_toolbox to GitHub >> "%LOG%"
echo   Time: %date% %time% >> "%LOG%"
echo ======================================== >> "%LOG%"
echo. >> "%LOG%"

git remote get-url origin >nul 2>&1
if errorlevel 1 git remote add origin https://github.com/iicheng/dctools.git

git branch -M main

echo [1/2] Setting branch to main... >> "%LOG%"
echo [2/2] Pushing (force, overwrite remote web-uploaded files)... >> "%LOG%"
git push -f -u origin main >> "%LOG%" 2>&1
set "RC=%errorlevel%"
echo. >> "%LOG%"
echo EXITCODE=%RC% >> "%LOG%"
if "%RC%"=="0" (
  echo [OK] Push succeeded. >> "%LOG%"
) else (
  echo [FAILED] Push failed. >> "%LOG%"
  echo Possible causes: >> "%LOG%"
  echo   1. Network / proxy - check your VPN >> "%LOG%"
  echo   2. GitHub auth - use Personal Access Token as password >> "%LOG%"
  echo   3. Old cached credentials - remove github.com in Credential Manager >> "%LOG%"
)

type "%LOG%"
echo.
echo Result saved to: push_result.log
echo (Keep this window open, or just check the log file.)
pause
