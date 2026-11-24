# One RTX 5060 Ti: Qwen3.8-Flash-Next against DeepSeek V4.1-Flash-1017

Measured on 2026-11-23, one after another on the same PC: GPU 1 (RTX 5060 Ti 16 GB), Ryzen 9 9950X3D,
62 GB RAM, Windows 11. Qwen engine 0.1.66, DeepSeek engine 0.1.59. GPU 0 was running other work (gemma-audio).
Tool: `custom/tools/model_bench.py`. Each test is 3 answers of 512 tokens (median decode speed, as the server reports
it) plus one prompt of about 3.4K tokens. Raw rows: `bench-local.jsonl`.

| Setup | Decode tok/s | Prompt tok/s |
| --- | ---: | ---: |
| Qwen IQ3_S, 128K, k8v4 + kv-grow, MTP (old preset "1x5060Ti") | 43.9 | 1,008 |
| **Qwen IQ2_XS, same settings (preset "Qwen-1x5060Ti")** | **109–121** | **1,665** |
| DeepSeek 2.00bpw, 8K, Faster, DSpark auto (preset "DeepSeek-1x5060Ti") | 14.2 | 252 |
| DeepSeek, DSpark off | 13.3 | 248 |
| DeepSeek, DSpark on | 13.0 | 249 |

What else was tried:
- DFlash2 drafter for Qwen: this engine does not use it when serving, so MTP stays.
- `--tune quick` on Qwen IQ2_XS: "already fastest", nothing changed.
- `--tune quick` on DeepSeek: the tuner did not finish its test run. It only tries DSpark (tested above by hand)
  and the CPU threads, which are already 16, one per physical core.

Why IQ2_XS is so much faster here: IQ3_S is 55 GB and does not fit in RAM next to everything else, so many
experts are read from the SSD. IQ2_XS is 39 GB. The cost is quality: the docs rate IQ3_S "best" and IQ2_XS
"better". To go back to IQ3_S, use the "1x5060Ti" preset.

DeepSeek on one card keeps only 160 of its 15,744 experts in graphics memory; the rest run on the CPU.
Its context is 8K.
