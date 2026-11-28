@echo off
setlocal
title VIctory launcher
cd /d "%~dp0"

rem New base (VIctory-NVIDIA tree) + PR #546. This is the configuration that works:
rem   launch-victory-play.ps1  = upstream's own recipe (victory play --series-s)
rem   launch-victory.ps1       = the old tree only, kept for reference
if /i "%~1"=="old" (
  shift
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0launch-victory.ps1" %*
  goto :end
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0launch-victory-play.ps1" ^
  -Extra "VICTORY_MESH_REST=bind","VICTORY_TEXTURE_ROOM_PERCENT=60" %*
echo.
echo   Finished. Read the README if it came up black: the tree, the two patches and the
echo   memory setting all have to be in place.
pause
:end