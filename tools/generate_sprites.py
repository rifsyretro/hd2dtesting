#!/usr/bin/env python3
"""Generate placeholder Disgaea-style 120x192 pixel spritesheets for every generic class."""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image

CELL_W = 120
CELL_H = 192
COLS = 4
ROWS = [
    ("stand", 1),
    ("idle", 4),
    ("walk", 4),
    ("dash", 4),
    ("jump", 4),
    ("damage", 2),
    ("attack", 4),
    ("lift", 2),
    ("throw", 4),
]

# Exact source colors consumed by shaders/palette_swap.gdshader
OUTLINE = (24, 16, 32, 255)
SKIN = (240, 200, 160, 255)
HAIR = (72, 48, 32, 255)
PRIMARY = (58, 106, 212, 255)
SECONDARY = (212, 160, 58, 255)
ACCENT = (224, 64, 96, 255)
METAL = (192, 200, 208, 255)
SHADOW = (48, 36, 56, 255)
WHITE = (248, 248, 240, 255)
DARK = (16, 16, 24, 255)
CLEAR = (0, 0, 0, 0)

ROOT = Path(__file__).resolve().parents[1]
OUT_ROOT = ROOT / "assets" / "sprites" / "classes"

HUMANOIDS = {
    "warrior": dict(body="bulky", hair="short", hat="helm", weapon="sword", cape=False, female=False),
    "valkyrie": dict(body="slim", hair="long", hat="winghelm", weapon="spear", cape=False, female=True),
    "magician": dict(body="robe", hair="short", hat="skullhood", weapon="staff", cape=False, female=False),
    "witch": dict(body="dress", hair="long", hat="witch", weapon="staff", cape=False, female=True),
    "martial_artist": dict(body="gi", hair="short", hat="none", weapon="fist", cape=False, female=False),
    "fight_mistress": dict(body="gi", hair="pony", hat="band", weapon="fist", cape=False, female=True),
    "clergy": dict(body="robe", hair="short", hat="mitre", weapon="spear", cape=False, female=False),
    "cleric": dict(body="dress", hair="long", hat="veil", weapon="bow", cape=False, female=True),
    "thief": dict(body="slim", hair="short", hat="hood", weapon="gun", cape=False, female=True),
    "maid": dict(body="dress", hair="bun", hat="maid", weapon="gun", cape=False, female=True),
    "archer": dict(body="slim", hair="pony", hat="feather", weapon="bow", cape=False, female=True),
    "gunner": dict(body="coat", hair="short", hat="cap", weapon="gun", cape=False, female=False),
    "ninja": dict(body="slim", hair="short", hat="mask", weapon="sword", cape=True, female=False),
    "lady_samurai": dict(body="kimono", hair="long", hat="none", weapon="sword", cape=False, female=True),
    "armor_knight": dict(body="armor", hair="short", hat="fullhelm", weapon="spear", cape=False, female=True),
    "magic_knight": dict(body="armor", hair="long", hat="circlet", weapon="staff", cape=True, female=True),
    "celestial_host": dict(body="robe", hair="short", hat="halo", weapon="sword", cape=False, female=False, wings=True),
    "celestial_hostess": dict(body="dress", hair="long", hat="halo", weapon="bow", cape=False, female=True, wings=True),
    "professor": dict(body="coat", hair="bun", hat="glasses", weapon="staff", cape=False, female=True),
    "wrestler": dict(body="bulky", hair="short", hat="luchador", weapon="fist", cape=False, female=False),
    "pirate": dict(body="coat", hair="short", hat="pirate", weapon="gun", cape=True, female=False),
    "sage": dict(body="robe", hair="long", hat="circlet", weapon="staff", cape=False, female=True),
    "dark_knight": dict(body="armor", hair="short", hat="hornhelm", weapon="sword", cape=True, female=False),
    "kunoichi": dict(body="slim", hair="pony", hat="mask", weapon="sword", cape=True, female=True),
    "sorcerer": dict(body="robe", hair="long", hat="hood", weapon="staff", cape=True, female=True),
    "asagi": dict(body="slim", hair="twin", hat="none", weapon="gun", cape=False, female=True),
}

MONSTERS = {
    "prinny": "prinny",
    "imp": "imp",
    "orc": "orc",
    "rabbit": "rabbit",
    "fairy": "fairy",
    "sludge": "sludge",
    "slumber_cat": "cat",
    "winged_warrior": "moth",
    "undead": "undead",
    "shroom": "shroom",
    "flora_beast": "flora",
    "felynn": "felynn",
    "sea_angel": "seaangel",
    "succubus": "succubus",
    "chimera": "chimera",
    "nether_noble": "noble",
    "bear": "bear",
    "dragon_king": "dragon",
    "nine_tails": "fox",
    "twin_dragon": "twin",
    "horseman": "horse",
}


class Canvas:
    def __init__(self) -> None:
        self.img = Image.new("RGBA", (CELL_W, CELL_H), CLEAR)
        self.px = self.img.load()

    def p(self, x: int, y: int, c) -> None:
        if 0 <= x < CELL_W and 0 <= y < CELL_H and c[3] > 0:
            self.px[x, y] = c

    def rect(self, x: int, y: int, w: int, h: int, c) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.p(xx, yy, c)

    def outline_rect(self, x: int, y: int, w: int, h: int, fill, outline=OUTLINE) -> None:
        self.rect(x, y, w, h, fill)
        for xx in range(x, x + w):
            self.p(xx, y, outline)
            self.p(xx, y + h - 1, outline)
        for yy in range(y, y + h):
            self.p(x, yy, outline)
            self.p(x + w - 1, yy, outline)

    def ellipse(self, cx: int, cy: int, rx: int, ry: int, c) -> None:
        for yy in range(cy - ry, cy + ry + 1):
            for xx in range(cx - rx, cx + rx + 1):
                if rx == 0 or ry == 0:
                    continue
                if ((xx - cx) ** 2) / (rx * rx) + ((yy - cy) ** 2) / (ry * ry) <= 1.05:
                    self.p(xx, yy, c)

    def outlined_ellipse(self, cx: int, cy: int, rx: int, ry: int, fill) -> None:
        self.ellipse(cx, cy, rx + 1, ry + 1, OUTLINE)
        self.ellipse(cx, cy, rx, ry, fill)

    def line(self, x0: int, y0: int, x1: int, y1: int, c, thick: int = 1) -> None:
        dx = abs(x1 - x0)
        dy = -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        x, y = x0, y0
        while True:
            for oy in range(-thick + 1, thick):
                for ox in range(-thick + 1, thick):
                    self.p(x + ox, y + oy, c)
            if x == x1 and y == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x += sx
            if e2 <= dx:
                err += dx
                y += sy


def pose_offset(anim: str, frame: int) -> dict:
    bob = 0
    lean = 0
    arm = 0
    leg = 0
    crouch = 0
    flash = False
    if anim == "idle":
        bob = [0, -1, 0, 1][frame]
    elif anim == "walk":
        bob = [0, -1, 0, -1][frame]
        leg = [-3, 0, 3, 0][frame]
        arm = [3, 0, -3, 0][frame]
    elif anim == "dash":
        lean = 4
        bob = -1
        leg = [-4, -1, 4, 1][frame]
        arm = 4
    elif anim == "jump":
        crouch = [6, 0, -10, 2][frame]
        bob = [2, -8, -14, 0][frame]
    elif anim == "damage":
        lean = -5 if frame == 0 else -2
        flash = frame == 0
        bob = 1
    elif anim == "attack":
        arm = [0, 6, 12, 4][frame]
        lean = [0, 2, 4, 1][frame]
    elif anim == "lift":
        arm = -10
        bob = -2
    elif anim == "throw":
        arm = [-8, -4, 10, 4][frame]
        lean = [0, -2, 5, 1][frame]
    return dict(bob=bob, lean=lean, arm=arm, leg=leg, crouch=crouch, flash=flash)


def draw_weapon(c: Canvas, kind: str, x: int, y: int, facing_back: bool, arm: int) -> None:
    wx = x + (10 if not facing_back else -12)
    wy = y + 8 - arm // 2
    if kind == "sword":
        c.line(wx, wy + 18, wx + 2, wy - 16, METAL, 1)
        c.rect(wx - 3, wy + 16, 8, 3, SECONDARY)
        c.rect(wx, wy + 19, 3, 6, HAIR)
    elif kind == "spear":
        c.line(wx, wy + 28, wx, wy - 28, HAIR, 1)
        c.rect(wx - 2, wy - 34, 5, 8, METAL)
    elif kind == "staff":
        c.line(wx, wy + 26, wx, wy - 24, HAIR, 1)
        c.outlined_ellipse(wx, wy - 28, 5, 5, ACCENT)
    elif kind == "bow":
        c.line(wx, wy - 18, wx + 8, wy, SECONDARY, 1)
        c.line(wx + 8, wy, wx, wy + 18, SECONDARY, 1)
        c.line(wx, wy - 18, wx, wy + 18, WHITE, 1)
    elif kind == "gun":
        c.rect(wx - 2, wy, 16, 5, METAL)
        c.rect(wx + 10, wy - 2, 8, 3, DARK)
        c.rect(wx, wy + 5, 4, 7, HAIR)
    elif kind == "fist":
        c.outlined_ellipse(wx, wy + 6, 5, 5, SKIN)
    elif kind == "axe":
        c.line(wx, wy + 20, wx, wy - 16, HAIR, 1)
        c.rect(wx - 8, wy - 18, 14, 8, METAL)


def draw_humanoid(spec: dict, anim: str, frame: int, back: bool) -> Image.Image:
    c = Canvas()
    o = pose_offset(anim, frame)
    cx = 60 + o["lean"]
    feet = 176 + o["crouch"]
    bob = o["bob"]
    skin = WHITE if o["flash"] else SKIN
    body = spec["body"]
    female = spec.get("female", False)

    # shadowless sprite; engine draws ground ellipse
    hip_y = feet - 38 + bob
    torso_h = 34 if body != "bulky" else 38
    torso_w = 28 if body == "bulky" else (22 if body in ("slim", "gi") else 26)
    if body == "armor":
        torso_w = 30
    torso_x = cx - torso_w // 2
    torso_y = hip_y - torso_h

    # legs
    leg_w = 8 if body != "bulky" else 10
    left_leg_x = cx - 12 + (o["leg"] if o["leg"] < 0 else 0)
    right_leg_x = cx + 4 + (o["leg"] if o["leg"] > 0 else 0)
    leg_color = PRIMARY if body != "armor" else METAL
    if body == "dress" or body == "kimono":
        c.outline_rect(cx - 16, hip_y - 2, 32, 28, PRIMARY)
        c.rect(cx - 14, hip_y + 20, 10, 16, SHADOW)
        c.rect(cx + 4, hip_y + 20, 10, 16, SHADOW)
    else:
        c.outline_rect(left_leg_x, hip_y, leg_w, 36 - o["crouch"] // 2, leg_color)
        c.outline_rect(right_leg_x, hip_y, leg_w, 36 - o["crouch"] // 2, leg_color)
        c.rect(left_leg_x, feet - 6, leg_w + 2, 6, DARK)
        c.rect(right_leg_x, feet - 6, leg_w + 2, 6, DARK)

    # cape / wings behind
    if spec.get("cape"):
        c.outline_rect(cx - 20, torso_y + 4, 10 if not back else 40, 40, ACCENT)
    if spec.get("wings"):
        c.outlined_ellipse(cx - 28, torso_y + 16, 16, 10, WHITE)
        c.outlined_ellipse(cx + 28, torso_y + 16, 16, 10, WHITE)

    # torso
    fill = PRIMARY
    if body == "robe":
        fill = SECONDARY
        c.outline_rect(torso_x - 4, torso_y, torso_w + 8, torso_h + 18, fill)
    elif body == "armor":
        fill = METAL
        c.outline_rect(torso_x, torso_y, torso_w, torso_h, fill)
        c.rect(torso_x + 4, torso_y + 6, torso_w - 8, 8, PRIMARY)
    elif body == "gi":
        fill = WHITE
        c.outline_rect(torso_x, torso_y, torso_w, torso_h, fill)
        c.rect(cx - 2, torso_y, 4, torso_h, ACCENT)
    elif body == "coat":
        fill = PRIMARY
        c.outline_rect(torso_x - 2, torso_y, torso_w + 4, torso_h + 10, fill)
        c.rect(cx - 3, torso_y, 6, torso_h + 10, SECONDARY)
    else:
        c.outline_rect(torso_x, torso_y, torso_w, torso_h, fill)
        if female:
            c.rect(torso_x + 3, torso_y + torso_h - 6, torso_w - 6, 4, ACCENT)

    # arms
    arm_y = torso_y + 6 - o["arm"] // 3
    c.outline_rect(torso_x - 8, arm_y, 8, 22, skin if body != "armor" else METAL)
    c.outline_rect(torso_x + torso_w, arm_y - o["arm"] // 2, 8, 22, skin if body != "armor" else METAL)

    # head
    head_y = torso_y - 18 + bob // 2
    c.outlined_ellipse(cx, head_y, 13, 14, skin)
    if not back:
        c.rect(cx - 6, head_y - 2, 3, 3, DARK)
        c.rect(cx + 4, head_y - 2, 3, 3, DARK)
        c.rect(cx - 2, head_y + 6, 5, 2, ACCENT)
    else:
        c.ellipse(cx, head_y + 2, 10, 10, HAIR)

    # hair / hats
    hair = spec["hair"]
    hat = spec["hat"]
    if hair == "long":
        c.outlined_ellipse(cx, head_y - 4, 15, 12, HAIR)
        c.rect(cx - 16, head_y, 6, 28, HAIR)
        c.rect(cx + 10, head_y, 6, 28, HAIR)
    elif hair == "pony":
        c.outlined_ellipse(cx, head_y - 6, 14, 10, HAIR)
        c.rect(cx + (10 if not back else -16), head_y, 6, 24, HAIR)
    elif hair == "twin":
        c.outlined_ellipse(cx, head_y - 6, 14, 10, HAIR)
        c.rect(cx - 20, head_y - 2, 7, 26, HAIR)
        c.rect(cx + 13, head_y - 2, 7, 26, HAIR)
    elif hair == "bun":
        c.outlined_ellipse(cx, head_y - 6, 14, 10, HAIR)
        c.outlined_ellipse(cx, head_y - 18, 6, 6, HAIR)
    else:
        c.outlined_ellipse(cx, head_y - 6, 14, 10, HAIR)

    if hat == "helm":
        c.outline_rect(cx - 14, head_y - 16, 28, 14, METAL)
        c.rect(cx - 4, head_y - 22, 8, 8, ACCENT)
    elif hat == "winghelm":
        c.outline_rect(cx - 14, head_y - 14, 28, 12, METAL)
        c.rect(cx - 22, head_y - 12, 8, 6, WHITE)
        c.rect(cx + 14, head_y - 12, 8, 6, WHITE)
    elif hat == "skullhood":
        c.outlined_ellipse(cx, head_y - 2, 16, 16, WHITE)
        if not back:
            c.rect(cx - 6, head_y - 2, 3, 4, DARK)
            c.rect(cx + 4, head_y - 2, 3, 4, DARK)
    elif hat == "witch":
        c.outline_rect(cx - 18, head_y - 10, 36, 6, PRIMARY)
        c.line(cx, head_y - 10, cx + 4, head_y - 36, PRIMARY, 3)
    elif hat == "mitre":
        c.outline_rect(cx - 10, head_y - 28, 20, 20, WHITE)
        c.rect(cx - 2, head_y - 24, 4, 12, ACCENT)
    elif hat == "veil":
        c.outlined_ellipse(cx, head_y - 4, 16, 14, WHITE)
    elif hat == "hood":
        c.outlined_ellipse(cx, head_y - 2, 16, 16, PRIMARY)
        if not back:
            c.rect(cx - 6, head_y - 1, 3, 3, DARK)
            c.rect(cx + 4, head_y - 1, 3, 3, DARK)
    elif hat == "maid":
        c.rect(cx - 12, head_y - 16, 24, 6, WHITE)
    elif hat == "feather":
        c.line(cx + 8, head_y - 10, cx + 18, head_y - 26, ACCENT, 1)
    elif hat == "cap":
        c.outline_rect(cx - 14, head_y - 14, 28, 8, PRIMARY)
        c.rect(cx + 8, head_y - 10, 12, 4, PRIMARY)
    elif hat == "mask":
        if not back:
            c.rect(cx - 12, head_y - 4, 24, 8, PRIMARY)
            c.rect(cx - 6, head_y - 2, 3, 3, WHITE)
            c.rect(cx + 4, head_y - 2, 3, 3, WHITE)
    elif hat == "fullhelm":
        c.outlined_ellipse(cx, head_y, 15, 16, METAL)
        if not back:
            c.rect(cx - 8, head_y - 2, 16, 4, DARK)
    elif hat == "circlet":
        c.rect(cx - 12, head_y - 12, 24, 3, SECONDARY)
    elif hat == "halo":
        c.outlined_ellipse(cx, head_y - 22, 12, 4, SECONDARY)
    elif hat == "glasses":
        if not back:
            c.rect(cx - 10, head_y - 3, 8, 5, METAL)
            c.rect(cx + 2, head_y - 3, 8, 5, METAL)
    elif hat == "luchador":
        c.outlined_ellipse(cx, head_y, 15, 16, ACCENT)
        if not back:
            c.rect(cx - 8, head_y - 2, 5, 4, WHITE)
            c.rect(cx + 3, head_y - 2, 5, 4, WHITE)
    elif hat == "pirate":
        c.outline_rect(cx - 16, head_y - 16, 32, 10, DARK)
        c.rect(cx - 6, head_y - 14, 12, 6, WHITE)
    elif hat == "hornhelm":
        c.outlined_ellipse(cx, head_y, 15, 16, SHADOW)
        c.line(cx - 12, head_y - 8, cx - 20, head_y - 24, METAL, 1)
        c.line(cx + 12, head_y - 8, cx + 20, head_y - 24, METAL, 1)
    elif hat == "band":
        c.rect(cx - 13, head_y - 8, 26, 4, ACCENT)

    weapon = spec["weapon"]
    if anim == "lift":
        c.outlined_ellipse(cx, torso_y - 28, 10, 10, SECONDARY)
    else:
        draw_weapon(c, weapon, cx, torso_y, back, o["arm"])
    return c.img


def draw_monster(kind: str, anim: str, frame: int, back: bool) -> Image.Image:
    c = Canvas()
    o = pose_offset(anim, frame)
    cx = 60 + o["lean"]
    feet = 176 + o["crouch"]
    bob = o["bob"]
    flash = WHITE if o["flash"] else None

    def body_col(default):
        return flash or default

    if kind == "prinny":
        c.outlined_ellipse(cx, feet - 50 + bob, 28, 36, body_col(PRIMARY))
        c.outlined_ellipse(cx, feet - 78 + bob, 22, 20, body_col(WHITE))
        if not back:
            c.rect(cx - 10, feet - 82 + bob, 6, 8, DARK)
            c.rect(cx + 5, feet - 82 + bob, 6, 8, DARK)
            c.rect(cx - 4, feet - 68 + bob, 8, 4, ACCENT)
        c.rect(cx - 8, feet - 16, 6, 16, SECONDARY)  # peg
        c.outline_rect(cx + 4, feet - 18, 12, 8, DARK)
        c.outlined_ellipse(cx + 26, feet - 70 + bob, 8, 8, SECONDARY)  # pack
        c.line(cx - 20, feet - 70 + bob, cx - 34, feet - 50 + bob - o["arm"], PRIMARY, 2)
        c.line(cx + 20, feet - 70 + bob, cx + 34, feet - 50 + bob + o["arm"], PRIMARY, 2)
    elif kind == "imp":
        c.outlined_ellipse(cx, feet - 46 + bob, 18, 22, body_col(ACCENT))
        c.outlined_ellipse(cx, feet - 74 + bob, 14, 14, body_col(ACCENT))
        c.line(cx - 10, feet - 86 + bob, cx - 18, feet - 102 + bob, SECONDARY, 1)
        c.line(cx + 10, feet - 86 + bob, cx + 18, feet - 102 + bob, SECONDARY, 1)
        c.outlined_ellipse(cx - 26, feet - 60 + bob, 14, 8, SHADOW)
        c.outlined_ellipse(cx + 26, feet - 60 + bob, 14, 8, SHADOW)
        if not back:
            c.rect(cx - 6, feet - 76 + bob, 3, 3, WHITE)
            c.rect(cx + 4, feet - 76 + bob, 3, 3, WHITE)
        draw_weapon(c, "gun", cx, feet - 60 + bob, back, o["arm"])
    elif kind == "orc":
        c.outline_rect(cx - 22, feet - 70 + bob, 44, 40, body_col(PRIMARY))
        c.outlined_ellipse(cx, feet - 86 + bob, 18, 16, body_col(PRIMARY))
        c.rect(cx - 16, feet - 30, 12, 28, SHADOW)
        c.rect(cx + 4, feet - 30, 12, 28, SHADOW)
        if not back:
            c.rect(cx - 8, feet - 88 + bob, 4, 4, WHITE)
            c.rect(cx + 5, feet - 88 + bob, 4, 4, WHITE)
            c.rect(cx - 10, feet - 78 + bob, 6, 8, WHITE)  # tusks
            c.rect(cx + 5, feet - 78 + bob, 6, 8, WHITE)
        draw_weapon(c, "axe", cx, feet - 70 + bob, back, o["arm"])
    elif kind == "rabbit":
        c.outlined_ellipse(cx, feet - 48 + bob, 20, 26, body_col(WHITE))
        c.outlined_ellipse(cx, feet - 78 + bob, 16, 14, body_col(WHITE))
        c.outlined_ellipse(cx - 10, feet - 108 + bob, 6, 20, body_col(WHITE))
        c.outlined_ellipse(cx + 10, feet - 108 + bob, 6, 20, body_col(WHITE))
        c.ellipse(cx - 10, feet - 108 + bob, 3, 14, ACCENT)
        c.ellipse(cx + 10, feet - 108 + bob, 3, 14, ACCENT)
        if not back:
            c.rect(cx - 7, feet - 80 + bob, 3, 3, DARK)
            c.rect(cx + 5, feet - 80 + bob, 3, 3, DARK)
        draw_weapon(c, "sword", cx, feet - 56 + bob, back, o["arm"])
    elif kind == "fairy":
        c.outlined_ellipse(cx, feet - 70 + bob, 10, 14, body_col(SECONDARY))
        c.outlined_ellipse(cx, feet - 90 + bob, 10, 10, body_col(SKIN))
        c.outlined_ellipse(cx - 18, feet - 78 + bob, 12, 8, WHITE)
        c.outlined_ellipse(cx + 18, feet - 78 + bob, 12, 8, WHITE)
        if not back:
            c.rect(cx - 4, feet - 92 + bob, 2, 2, DARK)
            c.rect(cx + 3, feet - 92 + bob, 2, 2, DARK)
        draw_weapon(c, "staff", cx, feet - 74 + bob, back, o["arm"])
    elif kind == "sludge":
        wobble = [0, 2, 0, -2][frame % 4]
        c.outlined_ellipse(cx, feet - 28 + bob, 32 + wobble, 22, body_col(PRIMARY))
        c.outlined_ellipse(cx, feet - 48 + bob, 22, 16, body_col(PRIMARY))
        if not back:
            c.rect(cx - 8, feet - 52 + bob, 5, 6, WHITE)
            c.rect(cx + 4, feet - 52 + bob, 5, 6, WHITE)
            c.rect(cx - 6, feet - 50 + bob, 2, 3, DARK)
            c.rect(cx + 6, feet - 50 + bob, 2, 3, DARK)
    elif kind == "cat":
        c.outlined_ellipse(cx, feet - 40 + bob, 24, 18, body_col(SECONDARY))
        c.outlined_ellipse(cx, feet - 64 + bob, 16, 14, body_col(SECONDARY))
        c.line(cx - 12, feet - 74 + bob, cx - 18, feet - 92 + bob, SECONDARY, 2)
        c.line(cx + 12, feet - 74 + bob, cx + 18, feet - 92 + bob, SECONDARY, 2)
        c.line(cx + 20, feet - 40 + bob, cx + 38, feet - 56 + bob, SECONDARY, 2)
        if not back:
            c.rect(cx - 7, feet - 66 + bob, 3, 3, DARK)
            c.rect(cx + 5, feet - 66 + bob, 3, 3, DARK)
        draw_weapon(c, "bow", cx, feet - 50 + bob, back, o["arm"])
    elif kind == "moth":
        c.outlined_ellipse(cx, feet - 56 + bob, 12, 28, body_col(SHADOW))
        c.outlined_ellipse(cx - 28, feet - 60 + bob, 22, 16, body_col(ACCENT))
        c.outlined_ellipse(cx + 28, feet - 60 + bob, 22, 16, body_col(ACCENT))
        c.outlined_ellipse(cx, feet - 88 + bob, 10, 10, body_col(WHITE))
        if not back:
            c.rect(cx - 4, feet - 90 + bob, 3, 3, DARK)
            c.rect(cx + 3, feet - 90 + bob, 3, 3, DARK)
        draw_weapon(c, "spear", cx, feet - 60 + bob, back, o["arm"])
    elif kind == "undead":
        c.outline_rect(cx - 16, feet - 70 + bob, 32, 40, body_col(PRIMARY))
        c.outlined_ellipse(cx, feet - 86 + bob, 14, 14, body_col(WHITE))
        c.rect(cx - 10, feet - 30, 8, 28, SHADOW)
        c.rect(cx + 2, feet - 30, 8, 28, SHADOW)
        if not back:
            c.rect(cx - 7, feet - 88 + bob, 4, 4, DARK)
            c.rect(cx + 4, feet - 88 + bob, 4, 4, DARK)
            c.rect(cx - 4, feet - 78 + bob, 8, 2, DARK)
    elif kind == "shroom":
        c.outline_rect(cx - 10, feet - 50 + bob, 20, 40, body_col(WHITE))
        c.outlined_ellipse(cx, feet - 70 + bob, 30, 18, body_col(ACCENT))
        c.ellipse(cx - 10, feet - 74 + bob, 4, 3, WHITE)
        c.ellipse(cx + 8, feet - 68 + bob, 5, 4, WHITE)
        if not back:
            c.rect(cx - 5, feet - 46 + bob, 3, 3, DARK)
            c.rect(cx + 3, feet - 46 + bob, 3, 3, DARK)
        draw_weapon(c, "bow", cx, feet - 50 + bob, back, o["arm"])
    elif kind == "flora":
        c.outline_rect(cx - 8, feet - 56 + bob, 16, 46, body_col(PRIMARY))
        c.outlined_ellipse(cx, feet - 78 + bob, 22, 16, body_col(ACCENT))
        c.outlined_ellipse(cx - 20, feet - 60 + bob, 10, 6, PRIMARY)
        c.outlined_ellipse(cx + 20, feet - 60 + bob, 10, 6, PRIMARY)
        if not back:
            c.rect(cx - 6, feet - 80 + bob, 3, 3, DARK)
            c.rect(cx + 4, feet - 80 + bob, 3, 3, DARK)
        draw_weapon(c, "gun", cx, feet - 60 + bob, back, o["arm"])
    elif kind == "felynn":
        c.outlined_ellipse(cx, feet - 46 + bob, 18, 22, body_col(SECONDARY))
        c.outlined_ellipse(cx, feet - 74 + bob, 14, 13, body_col(SECONDARY))
        c.line(cx - 10, feet - 84 + bob, cx - 16, feet - 100 + bob, SECONDARY, 2)
        c.line(cx + 10, feet - 84 + bob, cx + 16, feet - 100 + bob, SECONDARY, 2)
        c.line(cx + 16, feet - 40 + bob, cx + 34, feet - 28 + bob, SECONDARY, 2)
        if not back:
            c.rect(cx - 6, feet - 76 + bob, 3, 3, DARK)
            c.rect(cx + 4, feet - 76 + bob, 3, 3, DARK)
        draw_weapon(c, "axe", cx, feet - 54 + bob, back, o["arm"])
    elif kind == "seaangel":
        c.outlined_ellipse(cx, feet - 60 + bob, 16, 28, body_col(WHITE))
        c.outlined_ellipse(cx, feet - 92 + bob, 12, 12, body_col(SKIN))
        c.outlined_ellipse(cx - 24, feet - 70 + bob, 16, 8, PRIMARY)
        c.outlined_ellipse(cx + 24, feet - 70 + bob, 16, 8, PRIMARY)
        if not back:
            c.rect(cx - 5, feet - 94 + bob, 3, 3, DARK)
            c.rect(cx + 3, feet - 94 + bob, 3, 3, DARK)
        draw_weapon(c, "staff", cx, feet - 70 + bob, back, o["arm"])
    elif kind == "succubus":
        c.outlined_ellipse(cx, feet - 50 + bob, 16, 24, body_col(ACCENT))
        c.outlined_ellipse(cx, feet - 80 + bob, 13, 13, body_col(SKIN))
        c.outlined_ellipse(cx - 26, feet - 64 + bob, 16, 10, SHADOW)
        c.outlined_ellipse(cx + 26, feet - 64 + bob, 16, 10, SHADOW)
        c.line(cx - 8, feet - 90 + bob, cx - 14, feet - 104 + bob, DARK, 1)
        c.line(cx + 8, feet - 90 + bob, cx + 14, feet - 104 + bob, DARK, 1)
        if not back:
            c.rect(cx - 6, feet - 82 + bob, 3, 3, DARK)
            c.rect(cx + 4, feet - 82 + bob, 3, 3, DARK)
        draw_weapon(c, "gun", cx, feet - 58 + bob, back, o["arm"])
    elif kind == "chimera":
        c.outlined_ellipse(cx, feet - 48 + bob, 26, 22, body_col(SECONDARY))
        c.outlined_ellipse(cx - 12, feet - 76 + bob, 12, 12, body_col(HAIR))
        c.outlined_ellipse(cx + 12, feet - 76 + bob, 12, 12, body_col(PRIMARY))
        c.outlined_ellipse(cx, feet - 90 + bob, 10, 10, body_col(ACCENT))
        if not back:
            c.rect(cx - 16, feet - 78 + bob, 3, 3, DARK)
            c.rect(cx + 10, feet - 78 + bob, 3, 3, DARK)
        draw_weapon(c, "spear", cx, feet - 56 + bob, back, o["arm"])
    elif kind == "noble":
        c.outline_rect(cx - 20, feet - 74 + bob, 40, 44, body_col(SHADOW))
        c.outlined_ellipse(cx, feet - 90 + bob, 16, 14, body_col(HAIR))
        c.line(cx - 12, feet - 100 + bob, cx - 20, feet - 116 + bob, METAL, 1)
        c.line(cx + 12, feet - 100 + bob, cx + 20, feet - 116 + bob, METAL, 1)
        c.rect(cx - 14, feet - 30, 10, 28, DARK)
        c.rect(cx + 4, feet - 30, 10, 28, DARK)
        if not back:
            c.rect(cx - 7, feet - 92 + bob, 4, 3, ACCENT)
            c.rect(cx + 4, feet - 92 + bob, 4, 3, ACCENT)
        draw_weapon(c, "bow", cx, feet - 70 + bob, back, o["arm"])
    elif kind == "bear":
        c.outlined_ellipse(cx, feet - 50 + bob, 30, 28, body_col(HAIR))
        c.outlined_ellipse(cx, feet - 84 + bob, 18, 16, body_col(HAIR))
        c.outlined_ellipse(cx - 14, feet - 98 + bob, 6, 6, body_col(HAIR))
        c.outlined_ellipse(cx + 14, feet - 98 + bob, 6, 6, body_col(HAIR))
        if not back:
            c.rect(cx - 8, feet - 86 + bob, 4, 4, DARK)
            c.rect(cx + 5, feet - 86 + bob, 4, 4, DARK)
            c.ellipse(cx, feet - 78 + bob, 5, 3, SECONDARY)
    elif kind == "dragon":
        c.outlined_ellipse(cx, feet - 52 + bob, 28, 24, body_col(ACCENT))
        c.outlined_ellipse(cx + 16, feet - 80 + bob, 16, 14, body_col(ACCENT))
        c.outlined_ellipse(cx - 24, feet - 64 + bob, 16, 10, SECONDARY)
        c.line(cx - 20, feet - 40 + bob, cx - 40, feet - 24 + bob, ACCENT, 2)
        if not back:
            c.rect(cx + 18, feet - 82 + bob, 4, 4, WHITE)
        draw_weapon(c, "axe", cx, feet - 56 + bob, back, o["arm"])
    elif kind == "fox":
        c.outlined_ellipse(cx, feet - 46 + bob, 18, 20, body_col(SECONDARY))
        c.outlined_ellipse(cx, feet - 72 + bob, 14, 12, body_col(SECONDARY))
        c.line(cx - 8, feet - 80 + bob, cx - 14, feet - 98 + bob, SECONDARY, 2)
        c.line(cx + 8, feet - 80 + bob, cx + 14, feet - 98 + bob, SECONDARY, 2)
        for i, dx in enumerate((-24, -12, 0, 12, 24)):
            c.outlined_ellipse(cx + dx, feet - 36 + bob - (i % 2) * 6, 6, 16, body_col(WHITE if i % 2 == 0 else SECONDARY))
        if not back:
            c.rect(cx - 6, feet - 74 + bob, 3, 3, DARK)
            c.rect(cx + 4, feet - 74 + bob, 3, 3, DARK)
        draw_weapon(c, "staff", cx, feet - 54 + bob, back, o["arm"])
    elif kind == "twin":
        c.outlined_ellipse(cx, feet - 50 + bob, 26, 22, body_col(PRIMARY))
        c.outlined_ellipse(cx - 16, feet - 78 + bob, 12, 12, body_col(PRIMARY))
        c.outlined_ellipse(cx + 16, feet - 78 + bob, 12, 12, body_col(ACCENT))
        if not back:
            c.rect(cx - 18, feet - 80 + bob, 3, 3, WHITE)
            c.rect(cx + 14, feet - 80 + bob, 3, 3, WHITE)
        draw_weapon(c, "sword", cx, feet - 56 + bob, back, o["arm"])
    elif kind == "horse":
        c.outlined_ellipse(cx, feet - 44 + bob, 30, 18, body_col(SHADOW))
        c.outline_rect(cx - 8, feet - 80 + bob, 16, 30, body_col(METAL))
        c.outlined_ellipse(cx + 22, feet - 58 + bob, 12, 10, body_col(SHADOW))
        c.rect(cx - 22, feet - 28, 8, 26, DARK)
        c.rect(cx + 10, feet - 28, 8, 26, DARK)
        if not back:
            c.rect(cx - 3, feet - 74 + bob, 3, 3, DARK)
        draw_weapon(c, "spear", cx, feet - 70 + bob, back, o["arm"])
    else:
        c.outlined_ellipse(cx, feet - 50, 20, 30, PRIMARY)
    return c.img


def build_sheet(class_id: str, back: bool) -> Image.Image:
    sheet = Image.new("RGBA", (CELL_W * COLS, CELL_H * len(ROWS)), CLEAR)
    human = HUMANOIDS.get(class_id)
    monster = MONSTERS.get(class_id)
    for row, (anim, frames) in enumerate(ROWS):
        for col in range(COLS):
            frame = min(col, frames - 1)
            if human:
                cell = draw_humanoid(human, anim, frame, back)
            else:
                cell = draw_monster(monster, anim, frame, back)
            sheet.paste(cell, (col * CELL_W, row * CELL_H), cell)
    return sheet


def main() -> None:
    catalog = list(HUMANOIDS) + list(MONSTERS)
    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    skipped = 0
    for class_id in catalog:
        dest = OUT_ROOT / class_id
        dest.mkdir(parents=True, exist_ok=True)
        meta_path = dest / "sheet.json"
        if meta_path.exists():
            try:
                existing = json.loads(meta_path.read_text())
            except json.JSONDecodeError:
                existing = {}
            if str(existing.get("color_mode", "")).strip().lower() == "full_color":
                print("skip full_color", class_id)
                skipped += 1
                continue
        build_sheet(class_id, False).save(dest / "front_dl.png")
        build_sheet(class_id, True).save(dest / "back_ul.png")
        meta = {
            "class_id": class_id,
            "cell_w": CELL_W,
            "cell_h": CELL_H,
            "columns": COLS,
            "rows": [{"name": n, "frames": f} for n, f in ROWS],
            "directions": ["front_dl", "back_ul"],
            "color_mode": "indexed",
        }
        meta_path.write_text(json.dumps(meta, indent=2) + "\n")
        print("wrote", class_id)
    print("generated", len(catalog) - skipped, "classes;", skipped, "full_color sheets preserved")


if __name__ == "__main__":
    main()
