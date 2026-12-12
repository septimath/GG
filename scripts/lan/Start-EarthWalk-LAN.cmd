@echo off
setlocal
cd /d "%~dp0"
if not exist "%~dp0node.exe" (
  echo Extract all files from EarthWalk-LAN.zip into one folder first.
  pause
  exit /b 1
)
"%~dp0node.exe" "%~dp0server.mjs"
if errorlevel 1 pause
