@echo off
title Stop Strata
cd /d D:\Github\inferenceEngine\Strata\terminal
".venv\Scripts\python.exe" strata.py launch --stop --preset "1x5060Ti"
echo.
pause
