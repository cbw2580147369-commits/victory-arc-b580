"""Measure a VIctory frame the way dengarIicdk does in VIctory-NVIDIA#1650:
luma 0..255 over the scene, with the FPS strip cut off the top of the client
area, and a count of the dither/blocky patches (8x8 blocks that are flat in
average but noisy inside) so AIR=1.5 and AIR=0.8 frames can be compared.

    python frame-stats.py <png> [<png> ...]
"""
import sys

import numpy as np
from PIL import Image

STRIP = 0.045   # share of the client height taken by the FPS/title overlay


def blocks(luma: np.ndarray, size: int = 8):
    h = (luma.shape[0] // size) * size
    w = (luma.shape[1] // size) * size
    b = luma[:h, :w].reshape(h // size, size, w // size, size).transpose(0, 2, 1, 3)
    return b.reshape(-1, size * size)


def stats(path: str) -> str:
    img = Image.open(path).convert("RGB")
    w, h = img.size
    img = img.crop((0, int(h * STRIP), w, h))
    a = np.asarray(img, dtype=np.float32)
    luma = 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]

    mean = float(luma.mean())
    clipped = float((luma >= 250).mean() * 100)
    crushed = float((luma <= 12).mean() * 100)
    p5, p95 = np.percentile(luma, [5, 95])

    bm = blocks(luma)
    flat = (bm.std(axis=1) < 6) & (bm.mean(axis=1) > 14) & (bm.mean(axis=1) < 90)
    noisy = blocks(luma)
    patch = ((noisy.std(axis=1) > 22) & (noisy.mean(axis=1) > 14) & (noisy.mean(axis=1) < 90)).mean() * 100

    # The left strip: InakiMB reports a vertical seam with the left quarter
    # brighter and more detailed, and ArcLab's B580 notes put a quarter-wide
    # strip of dark blocks on the left. One number either way: the mean of the
    # left quarter against the mean of the rest, and the block share in each.
    quarter = luma.shape[1] // 4
    left, rest = luma[:, :quarter], luma[:, quarter:]
    lb = blocks(left)
    rb = blocks(rest)
    lpatch = ((lb.std(axis=1) > 22) & (lb.mean(axis=1) > 14) & (lb.mean(axis=1) < 90)).mean() * 100
    rpatch = ((rb.std(axis=1) > 22) & (rb.mean(axis=1) > 14) & (rb.mean(axis=1) < 90)).mean() * 100
    seam = float(abs(float(left.mean()) - float(rest.mean())))

    return (f"{path}\n  mean {mean:.1f}  clipped {clipped:.1f}%  crushed {crushed:.1f}%"
            f"  spread {float(p95 - p5):.1f}  dark-noisy blocks {patch:.2f}%"
            f"\n  left quarter {float(left.mean()):.1f} vs rest {float(rest.mean()):.1f}"
            f"  seam {seam:.1f}  blocks left {lpatch:.2f}% rest {rpatch:.2f}%")


if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(stats(p))