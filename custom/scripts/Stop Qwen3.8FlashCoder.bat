@echo off
title Stop Qwen Coder (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
".venv\Scripts\python.exe" strata.py launch --stop --preset "Coder-1x5060Ti"
echo.
pause
