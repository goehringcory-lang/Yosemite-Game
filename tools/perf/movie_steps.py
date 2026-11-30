#!/usr/bin/env python3
"""How far the picture moves each frame of a recording, to see jumps.

Reads a Godot --write-movie recording (any ffmpeg-readable video) and, for
each pair of frames, finds how far the scenery moved (phase correlation over
the middle of the picture, away from the HUD). A walk should move a steady
few pixels a frame; a jump is a frame that moves far more than the frames
around it.

  python3 tools/perf/movie_steps.py movie.avi [first-last ...]

Frame ranges (from crossing_probe's CROSS_MOVIE lines, "drawn a-b") limit
it to those walks. Prints each range's biggest kick (a step minus the
median of the steps around it) and the frames where the kick tops 2 px.
Needs ffmpeg and numpy.
"""
import subprocess
import sys

import numpy as np

W, H = 480, 270


def frames(path, first, last):
    cmd = ["ffmpeg", "-loglevel", "error", "-i", path, "-vf",
           f"select='between(n\\,{first}\\,{last})',scale={W}:{H}:flags=area,format=gray",
           "-vsync", "0", "-f", "rawvideo", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    n = len(raw) // (W * H)
    return np.frombuffer(raw[: n * W * H], np.uint8).reshape(n, H, W).astype(np.float32)


def shift(a, b):
    # the middle of the picture: HUD boxes sit at the top right and bottom
    a = a[40:215, 20:330]
    b = b[40:215, 20:330]
    win = np.outer(np.hanning(a.shape[0]), np.hanning(a.shape[1]))
    fa = np.fft.fft2((a - a.mean()) * win)
    fb = np.fft.fft2((b - b.mean()) * win)
    r = fa * np.conj(fb)
    r /= np.abs(r) + 1e-9
    c = np.fft.ifft2(r).real
    y, x = np.unravel_index(np.argmax(c), c.shape)
    if y > c.shape[0] // 2:
        y -= c.shape[0]
    if x > c.shape[1] // 2:
        x -= c.shape[1]
    # back to full-size (1920x1080 recording) pixels
    return np.hypot(x, y) * 4.0


def main():
    path = sys.argv[1]
    ranges = [tuple(int(v) for v in r.split("-")) for r in sys.argv[2:]] or [(0, 100000)]
    for first, last in ranges:
        f = frames(path, first, last)
        steps = [shift(f[i], f[i + 1]) for i in range(len(f) - 1)]
        kicks = []
        for i, s in enumerate(steps):
            around = steps[max(0, i - 6):i] + steps[i + 1:i + 7]
            kicks.append(s - float(np.median(around)) if around else 0.0)
        worst = int(np.argmax(kicks)) if kicks else 0
        print(f"MOVIE {first}-{last}: frames={len(f)} biggest kick {kicks[worst] if kicks else 0:.1f} px at {first + worst + 1}")
        for i, k in enumerate(kicks):
            if k > 2.0:
                print(f"  frame {first + i + 1}: step {steps[i]:.1f} px (kick {k:.1f})")


if __name__ == "__main__":
    main()
