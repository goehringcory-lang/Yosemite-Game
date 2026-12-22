"""Makes the Windows and macOS app icons from icon.svg.

The art is drawn on a 32x32 grid, so every size is a whole-number copy of it
(the exporter's own scaling would blur it). 16 and 24 are smoothed down.

    python3 tools/build/make_icons.py icon_32.png

where icon_32.png is icon.svg drawn at 32x32 (Godot's
Image.load_svg_from_string(svg, 0.25)). Writes assets/icon/.
"""
import sys
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "icon"


def main() -> None:
    art = Image.open(sys.argv[1]).convert("RGBA")
    assert art.size == (32, 32), art.size

    def at(size: int) -> Image.Image:
        if size % 32 == 0:
            return art.resize((size, size), Image.NEAREST)
        return art.resize((size * 8, size * 8), Image.NEAREST).resize((size, size), Image.LANCZOS)

    sizes = [16, 24, 32, 48, 64, 128, 256]
    images = [at(s) for s in sizes]
    images[-1].save(OUT / "valley_days.ico", sizes=[(s, s) for s in sizes], append_images=images[:-1])
    # macOS draws its own margin poorly for a full square, so leave the
    # margin Apple's icons have (the art at 832 of 1024).
    mac = Image.new("RGBA", (1024, 1024))
    mac.paste(at(832), (96, 96))
    mac.save(OUT / "valley_days_mac.png")


if __name__ == "__main__":
    main()
