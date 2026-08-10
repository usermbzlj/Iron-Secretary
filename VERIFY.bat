@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\validate_mod.ps1" -ModRoot "%~dp0iron_secretary"
echo.
pause

