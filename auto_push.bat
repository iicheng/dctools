@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion
cd /d "%~dp0"
set "LOG=%~dp0push_result.log"

echo ======================================== > "%LOG%"
echo   Auto-detect proxy and push to GitHub >> "%LOG%"
echo   Time: %date% %time% >> "%LOG%"
echo ======================================== >> "%LOG%"
echo.

echo [1/3] Detecting a working proxy port... >> "%LOG%"
echo   (testing common proxy ports on this machine) >> "%LOG%"

set "FOUND="
for %%p in (7897 7890 7891 7892 7893 1080 1081 10808 10809 10810 8080 8888 3128 8118 9050 9150 33210 2080 10000 4000 4709 10800 20800 7898) do (
  curl -s -o NUL --max-time 3 -x http://127.0.0.1:%%p https://github.com 2>NUL
  if !errorlevel! equ 0 (
    set "FOUND=%%p"
    echo   FOUND working proxy: 127.0.0.1:%%p >> "%LOG%"
    goto :portfound
  )
)

:portfound
if defined FOUND (
  echo [2/3] Configuring git to use proxy 127.0.0.1:!FOUND! >> "%LOG%"
  git config http.proxy http://127.0.0.1:!FOUND!
  git config https.proxy http://127.0.0.1:!FOUND!
) else (
  echo   No proxy port detected. Trying system proxy / direct... >> "%LOG%"
  git config --unset http.proxy 2>NUL
  git config --unset https.proxy 2>NUL
)

echo [3/3] Pushing... >> "%LOG%"
git remote get-url origin >nul 2>&1
if errorlevel 1 git remote add origin https://github.com/iicheng/dctools.git
git branch -M main
git push -u origin main >> "%LOG%" 2>&1
set "RC=%errorlevel%"
echo. >> "%LOG%"
echo EXITCODE=%RC% >> "%LOG%"
if "%RC%"=="0" (
  echo [OK] Push succeeded. >> "%LOG%"
) else (
  echo [FAILED] Push failed. >> "%LOG%"
  echo. >> "%LOG%"
  echo NEXT STEPS: >> "%LOG%"
  echo   1. Make sure your VPN / proxy software is RUNNING >> "%LOG%"
  echo   2. Enable "System Proxy" or "Global Mode" in that software >> "%LOG%"
  echo   3. Run this script again >> "%LOG%"
  echo   4. Or tell WorkBuddy which proxy port your browser uses >> "%LOG%"
)

type "%LOG%"
echo.
echo Result saved to: push_result.log
pause
