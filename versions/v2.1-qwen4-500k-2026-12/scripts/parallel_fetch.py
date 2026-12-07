"""parallel_fetch.py - resume a large HTTP file with N parallel Range requests.

Some mirrors throttle one connection after a burst.  This keeps the bytes already on
disk (sequential prefix) and fetches the rest in parts, then appends them in order.

usage: python parallel_fetch.py --url URL --out FILE --total BYTES [--parts 8]
"""
import argparse
import os
import sys
import threading
import time
import urllib.request
from pathlib import Path


def fetch(url: str, start: int, end: int, dest: Path, idx: int, errors: list) -> None:
    for attempt in range(8):
        try:
            req = urllib.request.Request(url, headers={
                "Range": f"bytes={start}-{end}",
                "User-Agent": "Mozilla/5.0",
            })
            with urllib.request.urlopen(req, timeout=120) as r:
                if r.status != 206:
                    raise RuntimeError(f"part {idx}: status {r.status}, not 206")
                have = dest.stat().st_size if dest.exists() else 0
                if have > end - start + 1:
                    have = 0
                mode = "ab" if have else "wb"
                with open(dest, mode) as f:
                    left = end - start + 1 - have
                    while left > 0:
                        chunk = r.read(min(4 << 20, left))
                        if not chunk:
                            break
                        f.write(chunk)
                        left -= len(chunk)
                if dest.stat().st_size == end - start + 1:
                    print(f"part {idx}: {dest.stat().st_size} bytes ok", flush=True)
                    return
        except Exception as e:  # noqa: BLE001
            print(f"part {idx} attempt {attempt + 1}: {e}", flush=True)
            time.sleep(2 + attempt * 2)
    errors.append(idx)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--total", type=int, required=True)
    ap.add_argument("--parts", type=int, default=8)
    a = ap.parse_args()
    out = Path(a.out)
    start = out.stat().st_size if out.exists() else 0
    if start >= a.total:
        print(f"already complete: {start} bytes")
        return 0
    print(f"resume at {start} of {a.total}, {a.parts} parts", flush=True)
    span = a.total - start
    step = (span + a.parts - 1) // a.parts
    parts = []
    errors: list = []
    threads = []
    for i in range(a.parts):
        s = start + i * step
        e = min(a.total - 1, s + step - 1)
        if s > e:
            break
        dest = out.with_name(out.name + f".part{i}")
        if dest.exists() and dest.stat().st_size == e - s + 1:
            parts.append((s, e, dest))
            continue
        if dest.exists():
            dest.unlink()
        parts.append((s, e, dest))
        t = threading.Thread(target=fetch, args=(a.url, s, e, dest, i, errors), daemon=True)
        t.start()
        threads.append(t)
    for t in threads:
        t.join()
    if errors:
        print(f"failed parts: {errors}")
        return 1
    with open(out, "ab") as f:
        for s, e, dest in parts:
            with open(dest, "rb") as g:
                while True:
                    chunk = g.read(8 << 20)
                    if not chunk:
                        break
                    f.write(chunk)
            dest.unlink()
    print(f"done: {out.stat().st_size} bytes", flush=True)
    return 0 if out.stat().st_size == a.total else 1


if __name__ == "__main__":
    sys.exit(main())
