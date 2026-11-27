@echo off
setlocal
title VIctory launcher
cd /d "%~dp0"

if not exist "%~dp0config.ps1" (
  echo.
  echo   scripts\config.ps1 is missing.
  echo.
  echo   Copy the example and edit the paths:
  echo       copy "%~dp0config.example.ps1" "%~dp0config.ps1"
  echo       notepad "%~dp0config.ps1"
  echo.
  pause
  exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0launch-victory.ps1" %*
echo.
echo   Finished. If a game window is still open it keeps running until the driver gives up.
pause