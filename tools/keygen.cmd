@echo off
setlocal
where pwsh.exe >nul 2>&1
if errorlevel 1 (
    echo PowerShell 7.4 or newer is required. Install it from https://aka.ms/powershell and reopen Command Prompt.
    pause
    exit /b 1
)
if "%~1"=="" (
    pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0keygen.ps1"
    if errorlevel 1 (
        pause
        exit /b 1
    )
    pause
    exit /b 0
)
pwsh.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0keygen.ps1" %*
exit /b %errorlevel%
