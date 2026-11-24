"""Check tokens per second on a running Strata server.

Sends a few prompts, reads the server's own timings and the wall clock, prints
decode (output) and prompt speed, and fails if decode speed is below --min-tps.

    python custom/tools/tps_check.py                      # http://127.0.0.1:8080, 3 runs
    python custom/tools/tps_check.py --min-tps 30 --runs 5 --max-tokens 512

Exit code 0: passed. 1: slower than --min-tps. 2: the server did not answer.
Run it when nothing else is using the server, or the numbers are low.
"""

import argparse
import json
import os
import statistics
import sys
import time
import urllib.error
import urllib.request

PROMPT = (
    "Write a detailed explanation of how a hash map works: hashing, buckets, "
    "collisions, resizing and the cost of each operation. Use plain words."
)


def post(url, body, key, timeout):
    req = urllib.request.Request(
        url, data=json.dumps(body).encode(), method="POST",
        headers={"Content-Type": "application/json"},
    )
    if key:
        req.add_header("Authorization", f"Bearer {key}")
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read())


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--url", default="http://127.0.0.1:8080")
    ap.add_argument("--model", default=None, help="default: the first model the server lists")
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--max-tokens", type=int, default=256)
    ap.add_argument("--min-tps", type=float, default=20.0, help="lowest median decode tokens/s that passes")
    ap.add_argument("--api-key-env", default="STRATA_API_KEY", help="environment variable holding the API key, if any")
    ap.add_argument("--timeout", type=float, default=600)
    a = ap.parse_args()

    root = a.url.rstrip("/")
    key = os.environ.get(a.api_key_env)
    try:
        model = a.model
        if not model:
            req = urllib.request.Request(root + "/v1/models")
            if key:
                req.add_header("Authorization", f"Bearer {key}")
            with urllib.request.urlopen(req, timeout=30) as resp:
                model = json.loads(resp.read())["data"][0]["id"]
        # One short request first so loading and the prompt cache do not count.
        post(root + "/v1/chat/completions",
             {"model": model, "messages": [{"role": "user", "content": "hi"}], "max_tokens": 4},
             key, a.timeout)
    except (urllib.error.URLError, OSError, KeyError, IndexError) as e:
        print(f"FAIL: no answer from {root}: {e}")
        return 2

    print(f"model {model}  server {root}  runs {a.runs}  max tokens {a.max_tokens}")
    decode, prompt, wall = [], [], []
    for i in range(a.runs):
        body = {
            "model": model,
            # A different first line each run so the prompt is not all cached.
            "messages": [{"role": "user", "content": f"Run {i + 1} at {time.time():.0f}. {PROMPT}"}],
            "max_tokens": a.max_tokens,
            "temperature": 0,
        }
        t0 = time.perf_counter()
        r = post(root + "/v1/chat/completions", body, key, a.timeout)
        dt = time.perf_counter() - t0
        n = r.get("usage", {}).get("completion_tokens", 0)
        t = r.get("timings", {})
        d = t.get("predicted_per_second")
        p = t.get("prompt_per_second")
        w = n / dt if dt > 0 else 0.0
        if d is not None:
            decode.append(d)
        if p is not None:
            prompt.append(p)
        wall.append(w)
        drafted = ""
        if t.get("draft_n"):
            drafted = f"  draft accepted {t.get('draft_n_accepted', 0)}/{t['draft_n']}"
        print(f"  run {i + 1}: {n} tokens in {dt:.2f} s  decode {d if d is not None else '-'} tok/s"
              f"  prompt {p if p is not None else '-'} tok/s  wall {w:.1f} tok/s{drafted}")

    speeds = decode or wall  # fall back to the wall clock if the server sends no timings
    med = statistics.median(speeds)
    print(f"median decode {med:.1f} tok/s"
          + (f"  median prompt {statistics.median(prompt):.1f} tok/s" if prompt else "")
          + f"  median wall {statistics.median(wall):.1f} tok/s")
    if med < a.min_tps:
        print(f"FAIL: {med:.1f} tok/s is below the minimum {a.min_tps} tok/s")
        return 1
    print(f"PASS: {med:.1f} tok/s >= {a.min_tps} tok/s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
