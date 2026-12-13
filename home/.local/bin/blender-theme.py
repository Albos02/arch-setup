"""Apply arch-setup's active palette to Blender's user-interface theme."""

import json
import os
from pathlib import Path

import bpy


config_home = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
palette_path = config_home / "arch-setup/blender-palette.json"
last_stamp = None


def color_value(hex_color, current):
    value = hex_color.lstrip("#")
    rgb = tuple(int(value[index:index + 2], 16) / 255 for index in (0, 2, 4))
    return rgb[: len(current)] if len(current) < 4 else (*rgb, 1.0)


def set_color(target, attribute, value):
    if not hasattr(target, attribute):
        return
    try:
        current = getattr(target, attribute)
        setattr(target, attribute, color_value(value, current))
    except (AttributeError, TypeError, ValueError, RuntimeError):
        pass


def apply_palette(palette):
    if not bpy.context.preferences.themes:
        return
    theme = bpy.context.preferences.themes[0]
    ui = theme.user_interface
    accent_text = palette["accentForeground"]
    colors = {
        "inner": palette["panel"],
        "inner_sel": palette["accent"],
        "outline": palette["accent"],
        "item": palette["accent"],
        "item_sel": palette["accent"],
        "text": palette["foreground"],
        "text_sel": accent_text,
    }
    widgets = (
        "wcol_regular", "wcol_tool", "wcol_radio", "wcol_option", "wcol_toggle",
        "wcol_num", "wcol_numslider", "wcol_tab", "wcol_menu", "wcol_pulldown",
        "wcol_tooltip", "wcol_box", "wcol_scroll", "wcol_progress", "wcol_list_item",
        "wcol_pie_menu", "wcol_toolbar_item",
    )
    for widget_name in widgets:
        widget = getattr(ui, widget_name, None)
        if widget is not None:
            for attribute, value in colors.items():
                set_color(widget, attribute, value)

    space_colors = {
        "back": palette["background"],
        "header": palette["panel"],
        "button": palette["panel"],
        "button_title": palette["foreground"],
        "button_text": palette["foreground"],
        "button_text_hi": palette["accent"],
        "text": palette["foreground"],
        "text_hi": palette["accent"],
        "tab_active": palette["accent"],
        "tab_inactive": palette["panel"],
        "tab_back": palette["background"],
        "tab_outline": palette["accent"],
        "shade1": palette["panel"],
        "shade2": palette["background"],
        "hilite": palette["accent"],
        "grid": palette["muted"],
    }
    for space_name in (
        "view_3d", "image_editor", "node_editor", "graph_editor", "dopesheet_editor",
        "sequence_editor", "console", "text_editor", "properties", "outliner",
        "preferences",
    ):
        space = getattr(theme, space_name, None)
        if space is not None:
            for attribute, value in space_colors.items():
                set_color(space, attribute, value)

    view_3d = getattr(theme, "view_3d", None)
    gradients = getattr(getattr(view_3d, "space", None), "gradients", None)
    if gradients is not None:
        set_color(gradients, "high_gradient", palette["panel"])
        set_color(gradients, "low_gradient", palette["background"])


def refresh_theme():
    global last_stamp
    try:
        stamp = palette_path.stat().st_mtime_ns
        if stamp != last_stamp:
            palette = json.loads(palette_path.read_text(encoding="utf-8"))
            apply_palette(palette)
            last_stamp = stamp
    except (OSError, ValueError, KeyError):
        pass
    return 2.0


bpy.app.timers.register(refresh_theme, first_interval=0.5, persistent=True)
