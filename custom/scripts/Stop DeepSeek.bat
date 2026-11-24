@echo off
title Stop DeepSeek (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
".venv\Scripts\python.exe" strata.py launch --stop --preset "DeepSeek-1x5060Ti"
echo.
pause
