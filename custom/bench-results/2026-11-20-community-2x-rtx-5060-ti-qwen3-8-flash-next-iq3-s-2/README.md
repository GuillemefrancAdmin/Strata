# Community benchmark on NVIDIA GeForce RTX 5060 Ti + NVIDIA GeForce RTX 5060 Ti

Measured on 2026-11-20 with `tools/strata_bench.py` (suite 1, 3 runs per test, medians with ranges). Speeds are the engine's own timings; first-token times are measured by the client over HTTP. Speed only: no correctness check was run.

## Hardware and software

- GPU and VRAM: NVIDIA GeForce RTX 5060 Ti + NVIDIA GeForce RTX 5060 Ti, 32 GiB VRAM
- CPU: AMD Ryzen 9 9950X3D 16-Core Processor (16 cores, 32 threads); installed RAM: 61.6 GiB; storage: Samsung SSD 990 PRO 2TB SSD/NVMe; Corsair MP700 PRO SSD/NVMe
- OS: Windows 11 (10.0.26300); GPU driver: 610.88; CUDA (driver supports up to): 13.3; engine built for CUDA 13.0
- Strata: project 0.1.53, commit 46c152a1; engine 0.1.52
- GPU detail (after the run, near idle): power_limit_w=180.00, power_draw_w=51.11, pcie=gen5 x8, pstate=P1, temp_c=60
- GPU detail (after the run, near idle): power_limit_w=180.00, power_draw_w=91.79, pcie=gen5 x8, pstate=P1, temp_c=50
- Background workloads: not recorded (GPU power limit/draw read above)

## Model and configuration

- Model and quantization: qwen3.8-flash-next-iq3_s
- Context: 131072 tokens; parallel slots: 1
- Settings: the install's own configuration, unchanged; thinking off for the suite; temperature 0

```text
strata.exe --pack iq3_s --native Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00001-of-00002.gguf --ple-gguf Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00002-of-00002.gguf --expert-profile expert-profile.bin --expert-cache auto --prefill auto --spec 4 --mtp rt --max-context 131072 --kv int8 --vision --pcie-frac 0.00 --spec-min-p 0.70 --adapt-every 1 --adapt-swaps 160 --adapt-decay 0.97
```

## Method

Run by `python tools/strata_bench.py` against the HTTP API of a Strata server (started by the benchmark from the install configuration); model loading is not timed. One warm-up chat and a 1K prompt are discarded first. Every prompt starts with a unique tag, so the conversation cache cannot help the fresh-prompt tests.

- short chat: the three questions of `tools/ab_engine.py`, up to 100 new tokens, 3 runs
- 4K / 16K prompts: generated word lists sized by a calibration request, 24 new tokens, 3 fresh prompts each
- agent session: system prompt and four tools, then 5 turns that each add about 1500 words of a project file and continue from the model's own earlier answers (the way agent clients resend a conversation), 64 new tokens per turn, 3 sessions; the cache numbers come from the answer's usage (`cached_tokens`) and timings (`prompt_n`)
- concurrency (when run): N requests sent at the same moment, total tokens over the wall time of the burst, latency over all requests

## Results

| Configuration | Actual prompt tokens | Reused tokens | Generated tokens | Runs | Prompt tok/s median and range | Decode tok/s median and range | TTFT seconds median and range |
| --- | ---: | ---: | ---: | ---: | --- | --- | --- |
| short chat | 46 (43-51) | 0 | 100 (100-100) | 9 | not measured | 74.7 (69.9-93.6) | 0.33 (0.28-0.36) |
| 4K prompt, fresh | 4019 (4019-4019) | 0 (0-0) | 24 cap | 3 | 1194.9 (1193.3-1197.2) | not measured | 3.40 (3.39-3.41) |
| 16K prompt, fresh | 16058 (16058-16058) | 0 (0-0) | 24 cap | 3 | 1881.3 (1879.8-1883.5) | not measured | 8.58 (8.58-8.59) |
| agent session, follow-up turns | 12933 (12916-12943) at the last turn | see below | up to 64 | 3 | see below | 93.6 (78.4-109.5) | 2.73 (2.13-3.09) |

Ranges are the lowest and highest of the runs; `Runs` counts requests that returned a token.

### Agent session (conversation cache)

Cache hit over the follow-up turns: 69.3 % (69.3-69.5); earlier-turn tokens read again per session: 73 (4-73) (earlier turns that the cache did not hold; the 12063 (12063-12064) new tokens of the files are read once); first turn (nothing cached) first token: 1.67 s (1.65-1.71).

| Turn (run 1) | Prompt tokens | Reused | Read | Prompt tok/s | First token (s) | Decode tok/s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 609 | 0 | 609 | 378.7 | 1.648 | 70.0 |
| 1 | 3360 | 633 | 2727 | 1007.6 | 2.752 | 78.4 |
| 2 | 4893 | 3423 | 1470 | 693.0 | 2.172 | 85.0 |
| 3 | 8137 | 4886 | 3251 | 1078.0 | 3.066 | 85.8 |
| 4 | 10206 | 8201 | 2005 | 844.2 | 2.422 | 85.0 |
| 5 | 12916 | 10233 | 2683 | 977.9 | 2.784 | 85.7 |

Per-request data: `results.json`. Engine log lines from the start: `engine-log-excerpt.txt` (when this run started the server).

## Correctness and limitations

Not measured: this is a speed suite. The conversation uses the model's own replies, so token counts differ a little between runs. Machine details come from the server, `nvidia-smi`/`rocm-smi` and the OS; background load is not recorded. Total time of the suite: 115 s.
