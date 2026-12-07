"""mtp_experts_iq4nl.py - re-quantize a Qwen4 MTP runtime's Q8_0 routed experts to IQ4_NL.

The 8 GB path needs the MTP drafter small: the Q8_0 runtime is ~1.9 GiB of VRAM, which
costs the expert cache ~700 slots.  The routed experts are the bulk of it; this keeps the
native layout ([gate | up | down] per expert) and changes both planes to IQ4_NL (ggml
type 20), writing gu_type/d_type 20 in experts.txt.

usage: python mtp_experts_iq4nl.py --rt-in DIR --rt-out DIR
"""
import argparse
import shutil
from pathlib import Path

import numpy as np

KVALUES = np.array([-127, -104, -83, -65, -49, -35, -22, -10,
                    1, 13, 25, 38, 53, 69, 89, 113], dtype=np.float32)
MIDS = 0.5 * (KVALUES[:-1] + KVALUES[1:])


def q8_0_dequant(blob: np.ndarray) -> np.ndarray:
    b = blob.reshape(-1, 34)
    d = b[:, :2].copy().view(np.float16).astype(np.float32)
    return (b[:, 2:].view(np.int8).astype(np.float32) * d).reshape(-1)


def iq4_nl(w: np.ndarray) -> np.ndarray:
    x = w.reshape(-1, 32).astype(np.float32)
    idx = np.abs(x).argmax(axis=1)
    mx = x[np.arange(x.shape[0]), idx][:, None]
    d = mx / np.float32(-127.0)
    for _ in range(2):
        inv = np.where(d != 0, 1.0 / np.where(d != 0, d, 1.0), 0.0)
        q = np.searchsorted(MIDS, x * inv).astype(np.uint8)
        qv = KVALUES[q]
        denom = (qv * qv).sum(axis=1, keepdims=True)
        d = np.where(denom > 0, (x * qv).sum(axis=1, keepdims=True) /
                     np.where(denom > 0, denom, 1.0), 0.0).astype(np.float32)
    d16 = d.astype(np.float16)
    d = d16.astype(np.float32)
    inv = np.where(d != 0, 1.0 / np.where(d != 0, d, 1.0), 0.0)
    q = np.searchsorted(MIDS, x * inv).astype(np.uint8)
    packed = (q[:, :16] | (q[:, 16:] << 4)).astype(np.uint8)
    out = np.empty((x.shape[0], 18), dtype=np.uint8)
    out[:, :2] = d16.view(np.uint8).reshape(-1, 2)
    out[:, 2:] = packed
    return out.reshape(-1)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rt-in", required=True)
    ap.add_argument("--rt-out", required=True)
    a = ap.parse_args()
    src, dst = Path(a.rt_in), Path(a.rt_out)
    fields = {}
    for line in (src / "experts.txt").read_text(encoding="utf-8").splitlines():
        parts = line.split()
        if len(parts) == 2:
            fields[parts[0]] = parts[1]
    assert int(fields["gu_type"]) == 8 and int(fields["d_type"]) == 8, fields
    ne = int(fields["n_expert"])
    blob_in = int(fields["blob_bytes"])
    n_embd, n_ff = int(fields["n_embd"]), int(fields["n_ff"])
    values = blob_in // 34 * 32
    assert values % 3 == 0 and values % 32 == 0, values
    per_proj = values // 3
    blob_out = per_proj // 32 * 18 * 3
    raw = (src / "experts.bin").read_bytes()
    assert len(raw) == ne * blob_in, (len(raw), ne * blob_in)

    dst.mkdir(parents=True, exist_ok=True)
    for name in ("dense.bin", "dense.txt", "draft_vocab.bin"):
        if (src / name).is_file():
            shutil.copy2(src / name, dst / name)

    err = None
    with open(dst / "experts.bin", "wb") as f:
        for e in range(ne):
            chunk = raw[e * blob_in:(e + 1) * blob_in]
            parts = [iq4_nl(q8_0_dequant(np.frombuffer(chunk[p * per_proj // 32 * 34:
                                                             (p + 1) * per_proj // 32 * 34],
                                                        dtype=np.uint8)))
                     for p in range(3)]
            f.write(b"".join(parts))
    (dst / "experts.txt").write_text(
        "format native\n"
        "gu_type 20\n"
        "d_type 20\n"
        f"n_expert {ne}\n"
        f"n_embd {n_embd}\n"
        f"n_ff {n_ff}\n"
        f"blob_bytes {blob_out}\n", encoding="utf-8")
    out_size = (dst / "experts.bin").stat().st_size
    assert out_size == ne * blob_out, (out_size, ne * blob_out)
    print(f"wrote {dst}: experts.bin {out_size} B ({ne} x {blob_out} B IQ4_NL), "
          f"was {len(raw)} B Q8_0")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
