@echo off
title Stop Qwen (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
".venv\Scripts\python.exe" strata.py launch --stop --preset "Qwen-1x5060Ti"
echo.
pause
