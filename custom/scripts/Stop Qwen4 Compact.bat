@echo off
title Stop Qwen4 Compact (Strata)
set "STRATA_CLI=%LOCALAPPDATA%\Strata\terminal\current\bin\strata.cmd"
if not exist "%STRATA_CLI%" (
    echo Strata Terminal was not found at "%STRATA_CLI%".
    pause
    exit /b 1
)
call "%STRATA_CLI%" launch --stop --preset "Qwen4-Compact-1x5060Ti"
if errorlevel 1 echo Strata could not stop Qwen4 Compact. See the message above.
echo.
pause
