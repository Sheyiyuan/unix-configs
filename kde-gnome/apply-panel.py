#!/usr/bin/env python3
"""Turn the Plasma panel into a GNOME-style top bar.

Layout: [Activities / App Grid] [spacer] [clock] [spacer] [system tray]
"""

from __future__ import annotations

import datetime as _dt
import shutil
import sys
from pathlib import Path

import dbus

SCRIPT_DIR = Path(__file__).resolve().parent
PANEL_JS = SCRIPT_DIR / "panel-gnome.js"


def main() -> int:
    appletsrc = Path.home() / ".config/plasma-org.kde.plasma.desktop-appletsrc"
    backup_dir = SCRIPT_DIR / "backups"
    backup_dir.mkdir(exist_ok=True)
    if appletsrc.exists():
        stamp = _dt.datetime.now().strftime("%Y%m%d-%H%M%S")
        shutil.copy2(appletsrc, backup_dir / f"plasma-appletsrc.{stamp}.bak")

    bus = dbus.SessionBus()
    obj = bus.get_object("org.kde.plasmashell", "/PlasmaShell")
    iface = dbus.Interface(obj, "org.kde.PlasmaShell")
    result = iface.evaluateScript(PANEL_JS.read_text(encoding="utf-8"))
    print(result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
