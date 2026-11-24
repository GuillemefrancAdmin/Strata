"""Same-day speed comparison of whatever Strata is serving.

Decode: N answers of --max-tokens tokens (median of the server's own timings).
Prompt: one ~4K-token prompt (fits DeepSeek's 8K context), prompt tok/s.
Appends one JSON line to --out with the label, so runs can be compared.

    python custom/tools/model_bench.py --label "qwen iq3_s 128k mtp" --out bench-local.jsonl
"""

import argparse
import json
import os
import statistics
import time
import urllib.request

PROMPT = (
    "Write a detailed explanation of how a hash map works: hashing, buckets, "
    "collisions, resizing and the cost of each operation. Use plain words."
)
FILLER = (
    "A cache keeps recently used data close to the processor so that the next read is fast. "
    "When the cache is full, an eviction policy chooses which entry to drop. "
)


def post(root, body, key, timeout=1800):
    req = urllib.request.Request(root + "/v1/chat/completions", data=json.dumps(body).encode(),
                                 method="POST", headers={"Content-Type": "application/json"})
    if key:
        req.add_header("Authorization", f"Bearer {key}")
    t0 = time.perf_counter()
    with urllib.request.urlopen(req, timeout=timeout) as r:
        out = json.loads(r.read())
    return out, time.perf_counter() - t0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", default="http://127.0.0.1:8080")
    ap.add_argument("--label", required=True)
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--max-tokens", type=int, default=512)
    ap.add_argument("--prompt-words", type=int, default=3000, help="~4K tokens")
    ap.add_argument("--out", default="bench-local.jsonl")
    ap.add_argument("--api-key-env", default="STRATA_API_KEY")
    a = ap.parse_args()
    root, key = a.url.rstrip("/"), os.environ.get(a.api_key_env)

    req = urllib.request.Request(root + "/v1/models")
    if key:
        req.add_header("Authorization", f"Bearer {key}")
    model = json.loads(urllib.request.urlopen(req, timeout=30).read())["data"][0]["id"]
    post(root, {"model": model, "messages": [{"role": "user", "content": "hi"}], "max_tokens": 8}, key)

    dec, wall, acc = [], [], []
    for i in range(a.runs):
        r, dt = post(root, {"model": model, "temperature": 0, "max_tokens": a.max_tokens,
                            "messages": [{"role": "user", "content": f"Run {i + 1} at {time.time():.0f}. {PROMPT}"}]}, key)
        n = r.get("usage", {}).get("completion_tokens", 0)
        t = r.get("timings", {})
        if t.get("predicted_per_second"):
            dec.append(t["predicted_per_second"])
        wall.append(n / dt)
        if t.get("draft_n"):
            acc.append(t.get("draft_n_accepted", 0) / t["draft_n"])
        print(f"  decode run {i + 1}: {n} tok, {dt:.1f} s, decode {t.get('predicted_per_second')}, wall {n / dt:.1f}")

    words = FILLER.split()
    text = " ".join((words * (a.prompt_words // len(words) + 1))[: a.prompt_words])
    r, dt = post(root, {"model": model, "temperature": 0, "max_tokens": 16,
                        "messages": [{"role": "user", "content": f"{time.time():.0f} {text}\n\nSummarise the text above in one line."}]}, key)
    t = r.get("timings", {})
    ptok = r.get("usage", {}).get("prompt_tokens")
    pps = t.get("prompt_per_second")
    print(f"  prompt: {ptok} tok, {dt:.1f} s, prompt {pps} tok/s")

    row = {"time": time.strftime("%Y-%m-%d %H:%M:%S"), "label": a.label, "model": model,
           "decode_median": round(statistics.median(dec or wall), 1), "decode_runs": dec,
           "wall_median": round(statistics.median(wall), 1),
           "draft_accept": round(statistics.mean(acc), 3) if acc else None,
           "prompt_tokens": ptok, "prompt_tps": pps, "prompt_wall_s": round(dt, 1)}
    print(json.dumps(row))
    with open(a.out, "a", encoding="utf-8") as f:
        f.write(json.dumps(row) + "\n")


if __name__ == "__main__":
    main()
