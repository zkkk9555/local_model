"""mtp_dense_q4_0.py - shrink a Qwen4 MTP runtime's dense embedding/head to Q4_0.

The Q8_0 token_embd.weight and output.weight are 540 MiB each (vocab 248,320 x 2048).
The engine's drafter reads both; on an 8 GB card that is most of the MTP's VRAM.  This
rewrites dense.bin with those two tensors as Q4_0 (the draft dense loader accepts
q8_0/q4_0/bf16), keeping every other tensor byte for byte.

usage: python mtp_dense_q4_0.py --rt-in DIR --rt-out DIR [--only name,name]
"""
import argparse
import shutil
from pathlib import Path

import numpy as np

TARGETS = ("token_embd.weight", "output.weight")


def q8_0_dequant(blob: np.ndarray) -> np.ndarray:
    b = blob.reshape(-1, 34)
    d = b[:, :2].copy().view(np.float16).astype(np.float32)
    return (b[:, 2:].view(np.int8).astype(np.float32) * d).reshape(-1)


def q4_0(w: np.ndarray) -> np.ndarray:
    x = w.reshape(-1, 32).astype(np.float32)
    idx = np.abs(x).argmax(axis=1)
    mx = x[np.arange(x.shape[0]), idx][:, None]
    d = mx / -8.0
    inv = np.where(d != 0, 1.0 / np.where(d != 0, d, 1.0), 0.0)
    q = np.minimum(15, np.trunc(x * inv + 8.5)).astype(np.uint8)
    packed = (q[:, :16] | (q[:, 16:] << 4)).astype(np.uint8)
    out = np.empty((x.shape[0], 18), dtype=np.uint8)
    out[:, :2] = d.astype(np.float16).view(np.uint8).reshape(-1, 2)
    out[:, 2:] = packed
    return out.reshape(-1)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rt-in", required=True)
    ap.add_argument("--rt-out", required=True)
    ap.add_argument("--only", default=",".join(TARGETS))
    a = ap.parse_args()
    targets = {s for s in a.only.split(",") if s}
    src, dst = Path(a.rt_in), Path(a.rt_out)
    dst.mkdir(parents=True, exist_ok=True)
    for name in ("dense.bin", "dense.txt", "experts.bin", "experts.txt", "draft_vocab.bin"):
        if (src / name).is_file():
            shutil.copy2(src / name, dst / name)
    raw = (src / "dense.bin").read_bytes()
    lines = []
    for line in (src / "dense.txt").read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        name, kind, rows, cols, off, nbytes = line.split()
        rows, cols, off, nbytes = int(rows), int(cols), int(off), int(nbytes)
        blob = raw[off:off + nbytes]
        if name in targets and kind == "q8_0":
            assert nbytes == rows * (cols // 32 * 34), (name, nbytes)
            x = q8_0_dequant(np.frombuffer(blob, dtype=np.uint8))
            out = q4_0(x)
            assert out.size == rows * (cols // 32 * 18)
            lines.append((name, "q4_0", rows, cols, out.tobytes()))
            print(f"{name}: {nbytes} -> {out.size} B Q4_0")
        else:
            lines.append((name, kind, rows, cols, blob))
    off = 0
    with open(dst / "dense.bin", "wb") as f:
        meta = []
        for name, kind, rows, cols, blob in lines:
            pad = (-off) % 256
            if pad:
                f.write(b"\0" * pad)
                off += pad
            f.write(blob)
            meta.append(f"{name} {kind} {rows} {cols} {off} {len(blob)}")
            off += len(blob)
    (dst / "dense.txt").write_text("\n".join(meta) + "\n", encoding="utf-8")
    print(f"wrote {dst}: dense.bin {off} B, was {len(raw)} B")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
