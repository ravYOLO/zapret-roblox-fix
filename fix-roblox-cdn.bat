@echo off
chcp 65001 > nul

net session >nul 2>&1
if %errorlevel% neq 0 (
    if "%~1"=="" (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    ) else (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -ArgumentList '%*' -Verb RunAs"
    )
    exit /b
)

cd /d "%~dp0"
if /i "%~1"=="revert" (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0utils\fix-roblox-cdn.ps1" -Revert
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0utils\fix-roblox-cdn.ps1"
)

echo.
pause
