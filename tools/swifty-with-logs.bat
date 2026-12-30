@echo off
rem Swiftify, a spotify player for desktop
rem Copyright (C) 2026  shred0s
rem Copyright (C) 2026  ImAlekz (modified for Swifty)
rem
rem This program is free software: you can redistribute it and/or modify
rem it under the terms of the GNU General Public License as published by
rem the Free Software Foundation, either version 3 of the License, or
rem (at your option) any later version.
rem
rem This program is distributed in the hope that it will be useful,
rem but WITHOUT ANY WARRANTY; without even the implied warranty of
rem MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
rem GNU General Public License for more details.
rem
rem You should have received a copy of the GNU General Public License
rem along with this program.  If not, see <https://www.gnu.org/licenses/>.

setlocal EnableExtensions
title Swifty (Logging Mode)

set "APP_EXE=%~dp0bin\swifty.exe"
if not exist "%APP_EXE%" set "APP_EXE=%~dp0swifty.exe"
if not exist "%APP_EXE%" (
    echo Could not find swifty.exe next to this script or in bin\.
    echo.
    pause
    exit /b 1
)

set "LOG_DIR=%LOCALAPPDATA%\cache\Swifty\logs"
set "LOG_FILE=%LOG_DIR%\swifty.log"

tasklist /FI "IMAGENAME eq swifty.exe" /NH 2>nul | find /I "swifty.exe" >nul
if not errorlevel 1 (
    echo Swifty is already running ^(it may be minimized in the system tray^).
    echo Quit the running Swifty instance first so a fresh logged session can start.
    echo.
    choice /C YN /M "Close the running Swifty instance now and continue"
    if errorlevel 2 (
        echo Cancelled. Quit Swifty from the system tray and run this script again.
        echo.
        pause
        exit /b 1
    )
    taskkill /IM swifty.exe >nul 2>&1
    timeout /t 2 /nobreak >nul
    tasklist /FI "IMAGENAME eq swifty.exe" /NH 2>nul | find /I "swifty.exe" >nul
    if not errorlevel 1 (
        taskkill /F /IM swifty.exe >nul 2>&1
        timeout /t 1 /nobreak >nul
    )
    echo.
)

set "SWIFTY_LOG=1"
echo Starting Swifty with logging enabled...
echo Log file: %LOG_FILE%
echo Close Swifty (or reproduce the crash) to finish.
echo ============================================================
echo.

"%APP_EXE%" --log %*
set "EXIT_CODE=%ERRORLEVEL%"

echo.
echo ============================================================
if "%EXIT_CODE%"=="0" (
    echo Swifty exited normally ^(exit code 0^).
) else (
    echo Swifty exited with error / crash code %EXIT_CODE%.
)

if exist "%LOG_FILE%" (
    echo Log file saved to:
    echo   %LOG_FILE%
    echo.
    choice /C YN /M "Open the logs folder in Explorer"
    if errorlevel 1 if not errorlevel 2 (
        start "" explorer.exe /select,"%LOG_FILE%"
    )
) else (
    echo No log file was created at:
    echo   %LOG_FILE%
    echo If Swifty crashed before starting up, copy any error shown above.
    echo.
    pause
)

endlocal & exit /b %EXIT_CODE%
