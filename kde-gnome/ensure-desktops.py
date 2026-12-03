#!/usr/bin/env python3
"""Ensure KDE has four virtual desktops for GNOME-like workspace shortcuts."""

from __future__ import annotations

import sys

import dbus

TARGET = 4


def main() -> int:
    bus = dbus.SessionBus()
    obj = bus.get_object("org.kde.KWin", "/VirtualDesktopManager")
    iface = dbus.Interface(obj, "org.kde.KWin.VirtualDesktopManager")
    props = dbus.Interface(obj, "org.freedesktop.DBus.Properties")
    count = int(props.Get("org.kde.KWin.VirtualDesktopManager", "count"))
    while count < TARGET:
        iface.createDesktop(count, f"桌面 {count + 1}")
        count += 1
    print(f"virtual desktops: {count}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
