@echo off
title Start Strata
cd /d D:\Github\inferenceEngine\Strata\terminal
echo Starting Strata (Qwen3.8-Flash-Next, GPU 1, 128K context)...
echo.
".venv\Scripts\python.exe" strata.py launch --preset "1x5060Ti" --no-tui
echo.
pause
