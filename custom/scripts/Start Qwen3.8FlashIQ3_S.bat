@echo off
title Start Qwen3.8 Flash IQ3_S (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
echo Starting Qwen3.8-Flash-Next IQ3_S (preset "1x5060Ti": GPU 1, 128K context)...
echo Any other model on port 8080 is stopped first.
echo.
".venv\Scripts\python.exe" strata.py launch --preset "1x5060Ti" --restart --no-tui --yes
echo.
pause
