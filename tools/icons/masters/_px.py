"""A tiny pixel canvas for drawing masters in code, in palette names
("granite3", "bark0", ...; see tools/art32/palette.py). The rim is added by
icon_set.py, so masters are drawn without one, inside 12x12."""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "art32"))
import palette as P  # noqa: E402

NAMED = {"%s%d" % (r, s): rgb for (r, s), rgb in zip(P.RAMP_OF, P.COLORS)}


class Canvas:
    def __init__(self, w: int = 12, h: int = 12) -> None:
        self.a = np.zeros((h, w, 4), np.uint8)

    def px(self, x: int, y: int, name: str | None) -> None:
        h, w = self.a.shape[:2]
        if 0 <= x < w and 0 <= y < h:
            if name is None:
                self.a[y, x] = 0
            else:
                self.a[y, x, :3] = NAMED[name]
                self.a[y, x, 3] = 255

    def rect(self, x: int, y: int, w: int, h: int, name: str | None) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, name)

    def hline(self, x0: int, x1: int, y: int, name: str) -> None:
        for x in range(min(x0, x1), max(x0, x1) + 1):
            self.px(x, y, name)

    def vline(self, x: int, y0: int, y1: int, name: str) -> None:
        for y in range(min(y0, y1), max(y0, y1) + 1):
            self.px(x, y, name)

    def grid(self, x: int, y: int, rows: list[str], legend: dict[str, str]) -> None:
        for dy, row in enumerate(rows):
            for dx, ch in enumerate(row):
                if ch not in ". ":
                    self.px(x + dx, y + dy, legend[ch])

    def done(self) -> np.ndarray:
        return self.a
