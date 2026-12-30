@echo off
rem Double-click to set up profile 2. From a terminal you can add options:
rem   Setup.cmd -Number 3 -Name "Claude Work"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1" %*
echo.
pause
