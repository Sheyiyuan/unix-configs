#!/usr/bin/env python3
"""Patch built-in window/tray icons for Cursor and Web UI favicons for DSH.

Because modern Electron/Chromium apps push their own bundled icons via
xdg_toplevel_icon_v1 / _NET_WM_ICON / StatusNotifierItem (overriding .desktop
and hicolor icons), this script replaces the plaintext icon assets inside:
  - /opt/cursor/ (Cursor window & tray PNGs)
  - /usr/lib/node_modules/@deepseek-ai/dsh/.../dsh-web-frontend/dist/ (DSH favicons)
"""

from __future__ import annotations

import argparse
import base64
import io
from pathlib import Path
from PIL import Image, ImageDraw

PADDING_RATIO = 0.08
RADIUS_RATIO = 0.22


def make_squircle(src_path: Path, size: int, padding_ratio: float = PADDING_RATIO, notify_dot: bool = False) -> Image.Image:
    supersample = 4
    hi = size * supersample
    pad = round(hi * padding_ratio)
    inner = hi - pad * 2
    radius = round(inner * RADIUS_RATIO)

    src = Image.open(src_path).convert("RGBA").resize((inner, inner), Image.Resampling.LANCZOS)

    mask = Image.new("L", (inner, inner), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((0, 0, inner - 1, inner - 1), radius=radius, fill=255)

    canvas = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    canvas.paste(src, (pad, pad), mask)

    if notify_dot:
        dot_draw = ImageDraw.Draw(canvas)
        r = max(4, round(hi * 0.16))
        cx = hi - r - round(hi * 0.04)
        cy = r + round(hi * 0.04)
        ring = max(2, round(hi * 0.04))
        dot_draw.ellipse((cx - r - ring, cy - r - ring, cx + r + ring, cy + r + ring), fill=(255, 255, 255, 255))
        dot_draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 79, 94, 255))

    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def make_embedded_svg(png_img: Image.Image) -> str:
    buf = io.BytesIO()
    png_img.save(buf, format="PNG", optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    w, h = png_img.size
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}">'
        f'<image width="{w}" height="{h}" href="data:image/png;base64,{b64}"/>'
        f"</svg>\n"
    )


def patch_cursor(src_icon: Path, cursor_root: Path) -> None:
    if not cursor_root.is_dir():
        print(f"跳过 Cursor: 未找到 {cursor_root}")
        return

    window_targets = [
        (cursor_root / "co.anysphere.cursor.png", 256),
        (cursor_root / "code.png", 1024),
        (cursor_root / "usr/share/cursor/resources/app/resources/linux/code.png", 1024),
    ]
    for target, size in window_targets:
        if target.parent.is_dir():
            make_squircle(src_icon, size, padding_ratio=PADDING_RATIO).save(target, "PNG")
            print(f"已替换 Cursor 窗口图标: {target} ({size}x{size})")

    linux_dir = cursor_root / "usr/share/cursor/resources/app/resources/linux"
    if linux_dir.is_dir():
        tray_sizes = {
            "trayTemplate": [(None, 32), (16, 16), (22, 22), (24, 24), (32, 32), (48, 48)],
            "trayTemplateDark": [(None, 32), (16, 16), (22, 22), (24, 24), (32, 32), (48, 48)],
            "trayNotifyWhite": [(None, 32), (16, 16), (22, 22), (24, 24), (32, 32), (48, 48)],
            "trayNotifyDark": [(None, 32), (16, 16), (22, 22), (24, 24), (32, 32), (48, 48)],
        }
        count = 0
        for prefix, specs in tray_sizes.items():
            notify = "Notify" in prefix
            for suffix, size in specs:
                fname = f"{prefix}.png" if suffix is None else f"{prefix}-{suffix}.png"
                target = linux_dir / fname
                if target.exists():
                    # Minimal padding (0.02) keeps small 16-32px tray icons sharp and legible
                    make_squircle(src_icon, size, padding_ratio=0.02, notify_dot=notify).save(target, "PNG")
                    count += 1
        print(f"已替换 Cursor 托盘图标: {count} 个文件 ({linux_dir})")


def patch_dsh(src_icon: Path, dsh_dist: Path) -> None:
    if not dsh_dist.is_dir():
        print(f"跳过 DSH: 未找到 {dsh_dist}")
        return

    svg_text = make_embedded_svg(make_squircle(src_icon, 256, padding_ratio=0.04))
    for svg_name in ("favicon.svg", "favicon-dark.svg"):
        target = dsh_dist / svg_name
        target.write_text(svg_text, encoding="utf-8")
        print(f"已替换 DSH Favicon: {target}")

    png_targets = [
        ("apple-touch-icon.png", 180, 0.04),
        ("icon-192.png", 192, 0.04),
        ("icon-512.png", 512, 0.04),
        ("icon-maskable-512.png", 512, 0.0),
    ]
    for name, size, pad in png_targets:
        target = dsh_dist / name
        if pad == 0.0:
            Image.open(src_icon).convert("RGBA").resize((size, size), Image.Resampling.LANCZOS).save(target, "PNG")
        else:
            make_squircle(src_icon, size, padding_ratio=pad).save(target, "PNG")
        print(f"已替换 DSH PWA 图标: {target} ({size}x{size})")


def main() -> None:
    parser = argparse.ArgumentParser(description="Patch built-in Cursor & DSH icons.")
    parser.add_argument("--cursor-only", action="store_true")
    parser.add_argument("--dsh-only", action="store_true")
    parser.add_argument("--cursor-root", type=Path, default=Path("/opt/cursor"))
    parser.add_argument(
        "--dsh-dist",
        type=Path,
        default=Path("/usr/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-web-frontend/dist"),
    )
    args = parser.parse_args()

    src_dir = Path(__file__).resolve().parent / "src"
    if not args.dsh_only:
        patch_cursor(src_dir / "cursor.png", args.cursor_root)
    if not args.cursor_only:
        patch_dsh(src_dir / "dsh.png", args.dsh_dist)


if __name__ == "__main__":
    main()
