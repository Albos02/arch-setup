#!/usr/bin/env python3
import os
import subprocess
import sys
import signal

import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, Gdk, GLib

class DragSlider(Gtk.Window):
    def __init__(self, ctrl_type):
        Gtk.Window.__init__(self, type=Gtk.WindowType.POPUP)
        self.ctrl_type = ctrl_type
        self.set_title("drag-slider")
        self.set_decorated(False)
        self.set_keep_above(True)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_resizable(False)
        self.set_accept_focus(False)

        self.set_default_size(240, 44)
        self.set_size_request(240, 44)

        self.current = self._get_value()

        adj = Gtk.Adjustment(value=self.current, lower=0, upper=100, step_increment=1)
        self.scale = Gtk.Scale(orientation=Gtk.Orientation.HORIZONTAL, adjustment=adj)
        self.scale.set_draw_value(False)
        self.scale.set_size_request(220, 36)
        self.scale.set_valign(Gtk.Align.CENTER)
        self.scale.set_halign(Gtk.Align.CENTER)
        self.scale.connect("value-changed", self._on_change)
        self.scale.connect("button-release-event", lambda w, e: Gtk.main_quit())
        self.scale.set_can_focus(False)

        box = Gtk.Box()
        box.pack_start(self.scale, True, True, 0)
        self.add(box)

        self.connect("focus-out-event", lambda w, e: Gtk.main_quit())
        self.connect("button-release-event", lambda w, e: Gtk.main_quit())
        self.connect("key-press-event", lambda w, e: Gtk.main_quit())

        self.show_all()

        display = self.get_display()
        seat = display.get_default_seat()
        device = seat.get_pointer()
        _, rx, ry = device.get_position()

        monitor = display.get_monitor_at_point(rx, ry)
        mg = monitor.get_geometry()
        px = max(mg.x, min(rx - 120, mg.x + mg.width - 240))
        py = max(mg.y, min(ry + 10, mg.y + mg.height - 60))
        self.move(int(px), int(py))

    def _get_value(self):
        try:
            if self.ctrl_type == "volume":
                out = subprocess.check_output(
                    ["pactl", "get-sink-volume", "@DEFAULT_SINK@"],
                    stderr=subprocess.DEVNULL
                ).decode()
                import re
                m = re.search(r'(\d+)%', out)
                if m:
                    return max(0, min(100, int(m.group(1))))
                return 50
            elif self.ctrl_type == "brightness":
                val = int(subprocess.check_output(
                    ["brightnessctl", "get"], stderr=subprocess.DEVNULL
                ).strip())
                mx = int(subprocess.check_output(
                    ["brightnessctl", "max"], stderr=subprocess.DEVNULL
                ).strip())
                return max(0, min(100, val * 100 // mx)) if mx > 0 else 50
        except Exception:
            return 50

    def _set_value(self, val):
        try:
            val = max(0, min(100, int(val)))
            if self.ctrl_type == "volume":
                subprocess.check_call(
                    ["pactl", "set-sink-volume", "@DEFAULT_SINK@", f"{val}%"],
                    stderr=subprocess.DEVNULL
                )
            elif self.ctrl_type == "brightness":
                subprocess.check_call(
                    ["brightnessctl", "set", f"{val}%"],
                    stderr=subprocess.DEVNULL
                )
        except Exception:
            pass

    def _on_change(self, scale):
        val = int(scale.get_value())
        self._set_value(val)


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in ("volume", "brightness"):
        sys.exit(1)

    signal.signal(signal.SIGINT, signal.SIG_DFL)
    w = DragSlider(sys.argv[1])
    Gtk.main()
