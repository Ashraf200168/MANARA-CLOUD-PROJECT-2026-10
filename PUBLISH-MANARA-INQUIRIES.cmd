@echo off
setlocal
title Manara - Publish Inquiry Update
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0PUBLISH-MANARA-INQUIRIES.ps1"
set "DEPLOY_EXIT=%ERRORLEVEL%"
echo.
if not "%DEPLOY_EXIT%"=="0" echo Deployment did not complete. Keep this window open and share only the error, not passwords or keys.
pause
exit /b %DEPLOY_EXIT%
