@echo off
setlocal
where pwsh.exe >nul 2>&1
if errorlevel 1 (
    echo PowerShell 7.4 or newer is required. https://aka.ms/powershell
    pause
    exit /b 1
)
pwsh.exe -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Licensing-Center.ps1"
if errorlevel 1 (
    pause
    exit /b 1
)
