# Community benchmark on NVIDIA GeForce RTX 5060 Ti + NVIDIA GeForce RTX 5060 Ti

Measured on 2026-11-20 with `tools/strata_bench.py` (suite 1, 3 runs per test, medians with ranges). Speeds are the engine's own timings; first-token times are measured by the client over HTTP. Speed only: no correctness check was run.

## Hardware and software

- GPU and VRAM: NVIDIA GeForce RTX 5060 Ti + NVIDIA GeForce RTX 5060 Ti, 32 GiB VRAM
- CPU: AMD Ryzen 9 9950X3D 16-Core Processor (16 cores, 32 threads); installed RAM: 61.6 GiB; storage: Samsung SSD 990 PRO 2TB SSD/NVMe; Corsair MP700 PRO SSD/NVMe
- OS: Windows 11 (10.0.26300); GPU driver: 610.88; CUDA (driver supports up to): 13.3; engine built for CUDA 13.0
- Strata: project 0.1.53, commit 46c152a1; engine 0.1.52
- GPU detail (after the run, near idle): power_limit_w=180.00, power_draw_w=53.65, pcie=gen5 x8, pstate=P1, temp_c=58
- GPU detail (after the run, near idle): power_limit_w=180.00, power_draw_w=93.09, pcie=gen5 x8, pstate=P1, temp_c=50
- Background workloads: not recorded (GPU power limit/draw read above)

## Model and configuration

- Model and quantization: qwen3.8-flash-next-iq3_s
- Context: 65536 tokens; parallel slots: 1
- Settings: the install's own configuration, unchanged; thinking off for the suite; temperature 0

```text
strata.exe --pack iq3_s --native Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00001-of-00002.gguf --ple-gguf Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00002-of-00002.gguf --expert-profile expert-profile.bin --expert-cache auto --prefill auto --spec 4 --mtp rt --max-context 65536 --kv int8 --vision --pcie-frac 0.35 --spec-min-p 0.70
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
| short chat | 46 (43-51) | 0 | 100 (100-100) | 9 | not measured | 79.0 (74.4-104.7) | 0.33 (0.27-0.36) |
| 4K prompt, fresh | 4019 (4019-4019) | 0 (0-0) | 24 cap | 3 | 1214.4 (1188.5-1215.5) | not measured | 3.36 (3.33-3.40) |
| 16K prompt, fresh | 16058 (16058-16058) | 0 (0-0) | 24 cap | 3 | 1872.6 (1871.6-1881.0) | not measured | 8.61 (8.57-8.61) |
| agent session, follow-up turns | 12940 (12918-12957) at the last turn | see below | up to 64 | 3 | see below | 88.5 (80.8-96.3) | 2.69 (2.07-2.98) |

Ranges are the lowest and highest of the runs; `Runs` counts requests that returned a token.

### Agent session (conversation cache)

Cache hit over the follow-up turns: 69.3 % (69.3-69.4); earlier-turn tokens read again per session: 73 (3-73) (earlier turns that the cache did not hold; the 12063 (12063-12066) new tokens of the files are read once); first turn (nothing cached) first token: 1.62 s (1.58-1.67).

| Turn (run 1) | Prompt tokens | Reused | Read | Prompt tok/s | First token (s) | Decode tok/s |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 609 | 0 | 609 | 396.4 | 1.583 | 80.5 |
| 1 | 3364 | 634 | 2730 | 1023.1 | 2.701 | 83.4 |
| 2 | 4897 | 3428 | 1469 | 716.4 | 2.092 | 87.4 |
| 3 | 8141 | 4890 | 3251 | 1107.5 | 2.983 | 95.3 |
| 4 | 10210 | 8204 | 2006 | 860.1 | 2.368 | 93.6 |
| 5 | 12957 | 10274 | 2683 | 1010.9 | 2.695 | 88.2 |

Per-request data: `results.json`. Engine log lines from the start: `engine-log-excerpt.txt` (when this run started the server).

## Correctness and limitations

Not measured: this is a speed suite. The conversation uses the model's own replies, so token counts differ a little between runs. Machine details come from the server, `nvidia-smi`/`rocm-smi` and the OS; background load is not recorded. Total time of the suite: 114 s.
