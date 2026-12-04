@echo off
title Stop Qwen3.8 Flash IQ3_S (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
".venv\Scripts\python.exe" strata.py launch --stop --preset "1x5060Ti"
echo.
pause
