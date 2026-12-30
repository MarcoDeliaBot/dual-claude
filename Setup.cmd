@echo off
rem Double-click to open the installation window. From a terminal you can add
rem options instead: Setup.cmd -Number 3 -Name "Claude Work" -Frame
if not "%~1"=="" goto options
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0scripts\Setup-Window.ps1"
if errorlevel 1 pause
exit /b
:options
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Install.ps1" %*
echo.
pause
