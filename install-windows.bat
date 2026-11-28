@echo off
setlocal EnableExtensions
title CRACK - 8 Hotbar Slots Installer
color 07

set "SCRIPT_DIR=%~dp0"
set "PS1=%SCRIPT_DIR%install-windows.ps1"

if not exist "%PS1%" (
    echo.
    echo ERROR: install-windows.ps1 was not found next to this file.
    echo Expected: "%PS1%"
    echo.
    echo Extract the whole zip, then run install-windows.bat from that folder.
    echo.
    pause
    exit /b 1
)

set "PS=powershell.exe"
where powershell.exe >nul 2>&1
if errorlevel 1 (
    where pwsh.exe >nul 2>&1
    if not errorlevel 1 set "PS=pwsh.exe"
)

if /i "%PS%"=="powershell.exe" (
    where powershell.exe >nul 2>&1
    if errorlevel 1 (
        echo.
        echo ERROR: PowerShell was not found on this system.
        echo.
        pause
        exit /b 1
    )
)

echo ============================================
echo   CRACK - 8 Hotbar Slots installer
echo ============================================
echo.
echo This will copy BepInEx and the plugin into the CRACK game folder.
echo On Windows no launch option is needed; any old BepInEx/Proton launch
echo option will be cleared.
echo.
echo If the game is installed under Program Files, close this window,
echo right-click install-windows.bat, and choose "Run as administrator".
echo.
echo Log file: %TEMP%\CrackHotbar8-install.log
echo.

"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%PS1%" %*
set "RC=%ERRORLEVEL%"

echo.
echo --------------------------------------------
if "%RC%"=="0" (
    echo Installation finished.
) else (
    echo Installation failed with exit code %RC%.
    echo See the log above and: %TEMP%\CrackHotbar8-install.log
)
echo --------------------------------------------
echo.
pause
exit /b %RC%
