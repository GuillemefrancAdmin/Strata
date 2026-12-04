@echo off
title Start Qwen Coder (Strata)
cd /d D:\Github\inferenceEngine\Strata\terminal
echo Starting Qwen3.8-Flash-Next Coder IQ1_M (preset "Coder-1x5060Ti": GPU 1, 128K context)...
echo Any other model on port 8080 is stopped first.
echo.
".venv\Scripts\python.exe" strata.py launch --family coder --model IQ1_M --gpu 1 --context 128k --kv k8v4 --vision cpu --tune skip --access local --port 8080 --save-preset "Coder-1x5060Ti" --restart --no-tui --yes
echo.
pause
