#!/usr/bin/env python3
"""Fast region screenshot for KDE Wayland.

Flow:
  slurp (lightweight layer-shell selector)
    -> KWin ScreenShot2.CaptureArea
    -> ImageMagick PNG
    -> wl-copy

No Spectacle process, editor, notification, or file save is involved. This is
the quick Ctrl+Alt+A path; Ctrl+Shift+A still uses Spectacle for annotation.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import dbus
from dbus.types import UnixFd


def find_binary(name: str) -> str | None:
    for candidate in (shutil.which(name), str(Path.home() / ".local/bin" / name)):
        if candidate and os.access(candidate, os.X_OK):
            return candidate
    return None


def select_region() -> tuple[int, int, int, int] | None:
    slurp = find_binary("slurp")
    if not slurp:
        print("slurp not found; run install-slurp.sh first", file=sys.stderr)
        return None
    proc = subprocess.run(
        [
            slurp,
            "-b", "00000066",
            "-c", "ffffffff",
            "-s", "3584e4aa",
            "-w", "1",
            "-f", "%x %y %w %h",
        ],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        return None
    parts = proc.stdout.strip().split()
    if len(parts) != 4:
        return None
    try:
        x, y, w, h = map(int, parts)
    except ValueError:
        return None
    if w < 5 or h < 5:
        return None
    return x, y, w, h


def capture_area(x: int, y: int, w: int, h: int) -> tuple[bytes, int, int, int, int] | None:
    rfd, wfd = os.pipe()
    bus = dbus.SessionBus()
    obj = bus.get_object("org.kde.KWin", "/org/kde/KWin/ScreenShot2")
    iface = dbus.Interface(obj, "org.kde.KWin.ScreenShot2")
    try:
        meta = iface.CaptureArea(
            x, y, w, h,
            {"include-cursor": False, "native-resolution": True},
            UnixFd(wfd),
        )
    except dbus.exceptions.DBusException as exc:
        print(exc, file=sys.stderr)
        os.close(rfd)
        try:
            os.close(wfd)
        except OSError:
            pass
        return None
    try:
        os.close(wfd)
    except OSError:
        pass

    data = bytearray()
    while True:
        chunk = os.read(rfd, 1 << 20)
        if not chunk:
            break
        data.extend(chunk)
    os.close(rfd)
    width = int(meta["width"])
    height = int(meta["height"])
    stride = int(meta["stride"])
    if len(data) < stride * height:
        return None
    return bytes(data), width, height, stride, int(meta["format"])


def main() -> int:
    args = sys.argv[1:]
    if len(args) == 5 and args[0] == "--region":
        try:
            region = tuple(map(int, args[1:]))
        except ValueError:
            return 1
    else:
        region = select_region()
    if region is None:
        return 1

    shot = capture_area(*region)
    if shot is None:
        return 1
    raw, width, height, stride, fmt = shot

    wl_copy = find_binary("wl-copy")
    if not wl_copy:
        print("wl-copy not found; run install-wl-clipboard.sh first", file=sys.stderr)
        return 1
    magick = shutil.which("magick") or shutil.which("convert")
    if not magick:
        print("ImageMagick not found", file=sys.stderr)
        return 1

    tmpdir = Path(tempfile.mkdtemp(prefix="fast-shot-"))
    raw_path = tmpdir / "shot.raw"
    png_path = tmpdir / "shot.png"
    try:
        raw_path.write_bytes(raw)
        # KWin returns QImage::Format_RGBX8888 (16) for SDR screenshots:
        # byte order is R,G,B,X.  Using bgra: here swaps red/blue.
        pixel_format = "rgba" if fmt in (16, 17, 18) else "bgra"
        subprocess.run(
            [
                magick,
                "-size", f"{stride // 4}x{height}",
                "-depth", "8",
                f"{pixel_format}:{raw_path}",
                "-alpha", "off",
                "-colorspace", "sRGB",
                "-crop", f"{width}x{height}+0+0",
                "+repage",
                "-strip",
                "-define", "png:color-type=2",
                str(png_path),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        with png_path.open("rb") as fh:
            subprocess.run([wl_copy, "-t", "image/png"], stdin=fh, check=True)
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
