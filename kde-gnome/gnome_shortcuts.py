#!/usr/bin/env python3
"""Apply GNOME-like global shortcuts to KDE Plasma 6 (Wayland).

This uses KGlobalAccel over D-Bus so that shortcuts take effect immediately,
without requiring a logout.  Custom command shortcuts are implemented with
.desktop files carrying X-KDE-GlobalAccel-CommandShortcut=true, which is the
same mechanism the Plasma "Custom Shortcuts" KCM uses.
"""

from __future__ import annotations

import datetime as _dt
import os
import shutil
import subprocess
import sys
from pathlib import Path

import dbus

MOD_META = 0x10000000
MOD_CTRL = 0x04000000
MOD_SHIFT = 0x02000000
MOD_ALT = 0x08000000

SPECIAL_KEYS = {
    "Escape": 0x01000000,
    "Tab": 0x01000001,
    "Backtab": 0x01000002,
    "Backspace": 0x01000003,
    "Return": 0x01000004,
    "Enter": 0x01000004,
    "Insert": 0x01000006,
    "Delete": 0x01000007,
    "Home": 0x01000010,
    "End": 0x01000011,
    "Left": 0x01000012,
    "Up": 0x01000013,
    "Right": 0x01000014,
    "Down": 0x01000015,
    "PageUp": 0x01000016,
    "PageDown": 0x01000017,
    "Space": 0x20,
    "Print": 0x01000009,
    "Meta": 0x01000022,   # Qt::Key_Meta (modifier-only shortcut)
    "Super": 0x01000022,
}
for i in range(1, 13):
    SPECIAL_KEYS[f"F{i}"] = 0x01000030 + (i - 1)

MODIFIERS = {
    "meta": MOD_META,
    "super": MOD_META,
    "win": MOD_META,
    "cmd": MOD_META,
    "ctrl": MOD_CTRL,
    "control": MOD_CTRL,
    "shift": MOD_SHIFT,
    "alt": MOD_ALT,
}


def parse_shortcut(text: str) -> int:
    """Convert e.g. 'Meta+Shift+1' to a Qt key code understood by KGlobalAccel."""
    tokens = [t.strip() for t in text.split("+") if t.strip()]
    if not tokens:
        raise ValueError("empty shortcut")

    # Modifier-only shortcut, e.g. "Meta"
    if len(tokens) == 1 and tokens[0].lower() in MODIFIERS:
        name = tokens[0].lower()
        return {
            "meta": SPECIAL_KEYS["Meta"],
            "super": SPECIAL_KEYS["Meta"],
            "win": SPECIAL_KEYS["Meta"],
            "cmd": SPECIAL_KEYS["Meta"],
            "ctrl": 0x01000021,
            "control": 0x01000021,
            "shift": 0x01000020,
            "alt": 0x01000023,
        }[name]

    mods = 0
    key = None
    for token in tokens:
        low = token.lower()
        if low in MODIFIERS:
            mods |= MODIFIERS[low]
            continue
        if token in SPECIAL_KEYS:
            key = SPECIAL_KEYS[token]
        elif token.upper() in SPECIAL_KEYS:
            key = SPECIAL_KEYS[token.upper()]
        elif len(token) == 1:
            key = ord(token.upper())
        elif token.lower() in ("plus", "+"):
            key = ord("+")
        else:
            raise ValueError(f"unknown key: {token}")
    if key is None:
        raise ValueError(f"no key in shortcut: {text}")
    return mods | key


class ShortcutApplier:
    def __init__(self) -> None:
        bus = dbus.SessionBus()
        obj = bus.get_object("org.kde.kglobalaccel", "/kglobalaccel")
        self.iface = dbus.Interface(obj, "org.kde.KGlobalAccel")
        self.bus = bus

    def set(self, component: str, action: str, shortcut: str | None,
            friendly_component: str | None = None, present: bool = False) -> None:
        aid = [
            component,
            action,
            friendly_component or component,
            friendly_component or action,
        ]
        keys = [] if shortcut is None else [parse_shortcut(shortcut)]
        try:
            if present:
                # SetPresent (2) | NoAutoloading (4): mark the action as present
                # so KGlobalAccel actually grabs the key.  setForeignShortcut()
                # records the key but leaves the action inactive.
                self.iface.setShortcut(aid, keys, 6)
            else:
                self.iface.setForeignShortcut(aid, keys)
        except Exception as exc:  # noqa: BLE001
            print(f"  !! {component} / {action}: {exc}")
            return
        try:
            current = list(self.iface.shortcut(aid))
        except Exception:  # noqa: BLE001
            current = []
        expected = keys
        status = "ok" if current == expected else f"readback={current}"
        print(f"  {component:16s} {action:38s} {shortcut or 'none':18s} [{status}]")

    def register_command(self, desktop_id: str, name: str, exec_cmd: str,
                         icon: str, shortcut: str) -> None:
        app_dir = Path.home() / ".local/share/applications"
        app_dir.mkdir(parents=True, exist_ok=True)
        desktop = app_dir / desktop_id
        desktop.write_text(
            "[Desktop Entry]\n"
            f"Exec={exec_cmd}\n"
            f"Name={name}\n"
            f"Icon={icon}\n"
            "NoDisplay=true\n"
            "StartupNotify=false\n"
            "Type=Application\n"
            "X-KDE-GlobalAccel-CommandShortcut=true\n",
            encoding="utf-8",
        )
        aid = [desktop_id, "_launch", name, name]
        try:
            self.iface.doRegister(aid)
        except Exception:
            # Already registered in this session; set() below still updates
            # the existing action.
            pass
        self.set(desktop_id, "_launch", shortcut, name, present=True)


def command_path(name: str) -> str | None:
    return shutil.which(name)


def main() -> int:
    print("== GNOME-like shortcuts for KDE Plasma ==")
    config = Path.home() / ".config/kglobalshortcutsrc"
    if config.exists():
        backup_dir = Path(__file__).resolve().parent / "backups"
        backup_dir.mkdir(exist_ok=True)
        stamp = _dt.datetime.now().strftime("%Y%m%d-%H%M%S")
        shutil.copy2(config, backup_dir / f"kglobalshortcutsrc.{stamp}.bak")
    applier = ShortcutApplier()

    # Free the Meta key from Kickoff and task-manager entries first.
    applier.set("plasmashell", "activate application launcher", "Alt+F1")
    for i in range(1, 10):
        applier.set("plasmashell", f"activate task manager entry {i}", None)
    # Plasma binds Meta+Q to the Activity Switcher by default, which steals
    # Super+Q from KWin's "Window Close"; free it for close-window.
    applier.set("plasmashell", "manage activities", None)

    # Window management (GNOME / reference repo mapping)
    # Caps Lock 已通过 XKB 映射为 F13（见 apply-caps-remap.sh），
    # 不再包含 Super，因此可以安全地把 Overview 绑定回单独的 Super。
    applier.set("kwin", "Overview", "Meta")
    applier.set("kwin", "Window Maximize", "Meta+F")
    applier.set("kwin", "Window Minimize", "Meta+H")
    applier.set("kwin", "Window Close", "Meta+Q")
    applier.set("kwin", "Show Desktop", "Meta+D")
    # Meta+T is used by the tile editor by default; free it for the terminal.
    applier.set("kwin", "Edit Tiles", None)
    applier.set("kwin", "Switch to Previous Desktop", "Meta+PageUp")
    applier.set("kwin", "Switch to Next Desktop", "Meta+PageDown")
    applier.set("kwin", "Switch One Desktop to the Left", "Meta+Ctrl+Left")
    applier.set("kwin", "Switch One Desktop to the Right", "Meta+Ctrl+Right")
    for i in range(1, 5):
        applier.set("kwin", f"Window to Desktop {i}", f"Meta+Shift+{i}")

    # Application shortcuts from the reference repo, adapted to installed apps.
    if command_path("kitty"):
        applier.register_command("gnome-terminal-shortcut.desktop", "Terminal",
                                 "/usr/bin/kitty", "utilities-terminal", "Meta+T")

    # Dolphin / System Settings already register their own _launch actions.
    if command_path("dolphin"):
        applier.set("org.kde.dolphin.desktop", "_launch", "Meta+E", "Dolphin")
    elif command_path("nautilus"):
        applier.register_command("gnome-files-shortcut.desktop", "Files",
                                 "/usr/bin/nautilus", "system-file-manager", "Meta+E")
    if command_path("systemsettings"):
        applier.set("systemsettings.desktop", "_launch", "Meta+I", "System Settings")

    # Meta+B is taken by PowerDevil's battery profile switcher by default;
    # free it for the browser, matching the reference GNOME shortcut set.
    if command_path("microsoft-edge-stable"):
        applier.set("org_kde_powerdevil", "powerProfile", None, "PowerDevil")
        applier.register_command("gnome-browser-shortcut.desktop", "Web Browser",
                                 "/usr/bin/microsoft-edge-stable --start-maximized",
                                 "web-browser", "Meta+B")

    # KDE Spectacle screenshot + annotation, bound to Ctrl+Alt+A.
    spectacle = Path.home() / ".local/bin/spectacle-screenshot"
    if spectacle.exists():
        applier.register_command("spectacle-screenshot.desktop", "Screenshot (Spectacle)",
                                 str(spectacle), "camera-photo", "Ctrl+Alt+A")
    spectacle_edit = Path.home() / ".local/bin/spectacle-screenshot-edit"
    if spectacle_edit.exists():
        applier.register_command("spectacle-screenshot-edit.desktop", "Screenshot + Edit (Spectacle)",
                                 str(spectacle_edit), "camera-photo", "Ctrl+Shift+A")

    # Remove previous screenshot implementations.
    for old_id in ("gnome-screenshot.desktop", "gnome-screenshot-annotate.desktop",
                   "flameshot-screenshot.desktop"):
        try:
            applier.iface.unregister(old_id, "_launch")
        except Exception:
            pass
        (Path.home() / ".local/share/applications" / old_id).unlink(missing_ok=True)

    # Refresh KDE service cache so the new .desktop files are visible to KGlobalAccel
    # on the next login as well.
    subprocess.run(["kbuildsycoca6"], stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL, check=False)
    print("done")
    return 0


if __name__ == "__main__":
    sys.exit(main())
