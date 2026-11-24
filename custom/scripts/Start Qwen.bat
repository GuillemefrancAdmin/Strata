@echo off
title Start Qwen (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
echo Starting Qwen3.8-Flash-Next IQ2_XS (preset "Qwen-1x5060Ti": GPU 1, 128K context)...
echo Any other model on port 8080 is stopped first.
echo.
".venv\Scripts\python.exe" strata.py launch --preset "Qwen-1x5060Ti" --restart --no-tui --yes
echo.
pause
