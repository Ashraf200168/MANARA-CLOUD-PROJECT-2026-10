@echo off
setlocal
title Manara - Build Android Inquiry Update
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0BUILD-MANARA-BOOK-ROADMAP.ps1" -BuildName 1.6.0 -BuildNumber 9 -ReleaseName Manara-App-v1.6.0-inquiries-arm64.apk
set "BUILD_EXIT=%ERRORLEVEL%"
echo.
if not "%BUILD_EXIT%"=="0" echo Build failed. Keep this window open and share the error.
pause
exit /b %BUILD_EXIT%
