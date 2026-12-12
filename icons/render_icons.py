#!/usr/bin/env python3
"""Render full-bleed square source icons into rounded-squircle hicolor PNGs."""

from pathlib import Path
import sys
from PIL import Image, ImageDraw

SIZES = (32, 48, 64, 128, 256, 512)
PADDING_RATIO = 0.08
RADIUS_RATIO = 0.22


def make_squircle_icon(src_path: Path, size: int) -> Image.Image:
    supersample = 4
    hi = size * supersample
    pad = round(hi * PADDING_RATIO)
    inner = hi - pad * 2
    radius = round(inner * RADIUS_RATIO)

    src = Image.open(src_path).convert("RGBA").resize((inner, inner), Image.Resampling.LANCZOS)

    mask = Image.new("L", (inner, inner), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((0, 0, inner - 1, inner - 1), radius=radius, fill=255)

    canvas = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    canvas.paste(src, (pad, pad), mask)
    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def main() -> None:
    if len(sys.argv) < 3:
        raise SystemExit("Usage: render_icons.py <src_dir> <hicolor_dir> [icon_names...]")

    src_dir = Path(sys.argv[1])
    hicolor_dir = Path(sys.argv[2])
    names = sys.argv[3:] if len(sys.argv) > 3 else ["dsh", "chatgpt", "cursor", "antigravity", "claude-code"]

    for name in names:
        src_path = src_dir / f"{name}.png"
        if not src_path.is_file():
            print(f"跳过: 未找到 {src_path}", file=sys.stderr)
            continue
        for size in SIZES:
            out_dir = hicolor_dir / f"{size}x{size}" / "apps"
            out_dir.mkdir(parents=True, exist_ok=True)
            out_path = out_dir / f"{name}.png"
            make_squircle_icon(src_path, size).save(out_path, "PNG")
        print(f"已安装图标: {name} ({', '.join(str(s) for s in SIZES)})")


if __name__ == "__main__":
    main()
