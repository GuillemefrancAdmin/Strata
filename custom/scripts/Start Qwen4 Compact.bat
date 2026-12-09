@echo off
title Start Qwen4 Compact (Strata)
set "STRATA_CLI=%LOCALAPPDATA%\Strata\terminal\current\bin\strata.cmd"
if not exist "%STRATA_CLI%" (
    echo Strata Terminal was not found at "%STRATA_CLI%".
    pause
    exit /b 1
)
echo Starting Qwen4-35B-A3B Compact (GPU 1, 250K context)...
echo The NVIDIA engine will be downloaded on first start if needed.
echo Another model on port 8080 will not be stopped automatically.
echo.
call "%STRATA_CLI%" launch --family qwen4-35b-a3b --model Compact --gpu 1 --context 250k --ple q4 --vision on --tune skip --access local --port 8080 --save-preset "Qwen4-Compact-1x5060Ti" --no-tui --yes
if errorlevel 1 echo Strata could not start Qwen4 Compact. See the message above.
echo.
pause
