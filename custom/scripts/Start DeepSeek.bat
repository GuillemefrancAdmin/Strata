@echo off
title Start DeepSeek (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
echo Starting DeepSeek V4.1-Flash-1017 IST-DAS 2.00bpw (preset "DeepSeek-1x5060Ti": GPU 1, 8K context)...
echo Any other model on port 8080 is stopped first. Loading takes about 2 minutes.
echo.
".venv\Scripts\python.exe" strata.py launch --preset "DeepSeek-1x5060Ti" --restart --no-tui --yes
echo.
pause
