@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo ========================================
echo   Pushing local_toolbox to GitHub
echo   Repo: https://github.com/icheng/dctools
echo ========================================
echo.

git remote get-url origin >nul 2>&1
if errorlevel 1 (
  git remote add origin https://github.com/icheng/dctools.git
)

echo [1/2] Setting branch to main...
git branch -M main

echo [2/2] Pushing...
git push -u origin main

echo.
if errorlevel 1 (
  echo [FAILED] Push did not succeed.
  echo Common causes:
  echo   1. No network / proxy needed - check your VPN
  echo   2. GitHub auth - use Personal Access Token as password
  echo      Settings - Developer settings - Personal access tokens - Generate new token (classic) - check "repo"
  echo   3. Old cached credentials - Control Panel - Credential Manager - Windows Credentials - remove github.com
) else (
  echo [OK] Push succeeded.
  echo Next: open https://github.com/icheng/dctools/actions
  echo       run "Build unsigned IPA (free)" to build the IPA.
)
echo.
pause
