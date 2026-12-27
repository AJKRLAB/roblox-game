"""BALL HUNT - original pixel-art sprite generator.

Generates the pixel grids embedded in src/shared/SpriteData.luau and preview
sheets under docs/media/stage2_art/. Everything here is original code-drawn
pixel art for the project (style target: Reference A); no external images are
copied or used at runtime.

Usage: python tools/art/gen_sprites.py
"""
from __future__ import annotations
import os
import sys
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

W, H = 48, 58

# Palette keys (shared by both teams; palettes are defined per team in Theme.luau)
# . transparent  o outline  f fur  F fur-light  d fur-dark  w white  W white-shade
# s scarf  S scarf-dark  h scarf-highlight  p pink  P pink-dark  k ink/nose
# t tongue  e eye-glint  n nose  m mouth-dark  c cream (ball)
ALL_KEYS = ".ofFdwWsShpPktetnmc"

PALETTES = {
    "Blue": {
        "o": (11, 22, 50),
        "f": (38, 108, 240),
        "F": (96, 168, 255),
        "d": (24, 72, 190),
        "w": (255, 250, 240),
        "W": (214, 224, 240),
        "s": (34, 92, 226),
        "S": (20, 58, 164),
        "h": (110, 176, 255),
        "p": (255, 160, 188),
        "P": (255, 120, 150),
        "k": (12, 18, 38),
        "t": (255, 108, 128),
        "e": (255, 255, 255),
        "n": (58, 28, 44),
        "m": (96, 26, 44),
        "c": (255, 232, 198),
    },
    "Red": {
        "o": (58, 17, 20),
        "f": (255, 88, 54),
        "F": (255, 142, 96),
        "d": (214, 54, 30),
        "w": (255, 250, 240),
        "W": (238, 214, 206),
        "s": (222, 44, 44),
        "S": (160, 26, 32),
        "h": (255, 118, 98),
        "p": (255, 170, 186),
        "P": (255, 126, 146),
        "k": (30, 12, 16),
        "t": (255, 112, 124),
        "e": (255, 255, 255),
        "n": (58, 20, 26),
        "m": (104, 24, 30),
        "c": (255, 232, 198),
    },
}

PALETTE_ORDER = "ofFdwWsShpPktetnmc"


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [["."] * w for _ in range(h)]

    def put(self, x, y, key):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = key

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.g[y][x]
        return "."

    def ellipse(self, cx, cy, rx, ry, key):
        for y in range(self.h):
            for x in range(self.w):
                dx = (x - cx) / max(rx, 0.01)
                dy = (y - cy) / max(ry, 0.01)
                if dx * dx + dy * dy <= 1.0:
                    self.g[y][x] = key

    def rect(self, x0, y0, x1, y1, key):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                if 0 <= x < self.w and 0 <= y < self.h:
                    self.g[y][x] = key

    def rrect(self, x0, y0, x1, y1, r, key):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                cx = min(max(x, x0 + r), x1 - r)
                cy = min(max(y, y0 + r), y1 - r)
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + 0.5:
                    if 0 <= x < self.w and 0 <= y < self.h:
                        self.g[y][x] = key

    def poly(self, pts, key):
        mask = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(mask).polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=255)
        px = mask.load()
        for y in range(self.h):
            for x in range(self.w):
                if px[x, y] > 0:
                    self.g[y][x] = key

    def line(self, pts, width, key):
        mask = Image.new("L", (self.w, self.h), 0)
        d = ImageDraw.Draw(mask)
        ip = [(int(round(x)), int(round(y))) for x, y in pts]
        d.line(ip, fill=255, width=int(width), joint="curve")
        px = mask.load()
        for y in range(self.h):
            for x in range(self.w):
                if px[x, y] > 0:
                    self.g[y][x] = key

    def stamp(self, other, dx=0, dy=0, only_nonempty=True):
        for y in range(other.h):
            for x in range(other.w):
                k = other.g[y][x]
                if k != "." or not only_nonempty:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h:
                        self.g[ny][nx] = k

    def add_silhouette_outline(self, passes=2):
        for _ in range(passes):
            add = []
            for y in range(self.h):
                for x in range(self.w):
                    if self.g[y][x] != ".":
                        continue
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            if dx == 0 and dy == 0:
                                continue
                            nx, ny = x + dx, y + dy
                            if 0 <= nx < self.w and 0 <= ny < self.h and self.g[ny][nx] not in (".", "o"):
                                add.append((x, y))
                                break
                        else:
                            continue
                        break
            for x, y in add:
                self.g[y][x] = "o"

    def rows(self):
        return ["".join(r) for r in self.g]


def draw_tail(c, phase=0, mode="front"):
    """Curly tail on the viewer-left with a white tip."""
    lift = [0, -1, 1, 0][phase % 4]
    sway = [0, -1, 1, 2][phase % 4]
    pts = [(16, 49), (11, 51), (6, 50 + lift), (3 + max(0, sway), 46 + lift), (4 + max(0, sway), 42 + lift)]
    c.line(pts, 5, "f")
    c.line([(16, 50), (11, 52), (7, 51 + lift)], 2, "d")
    # white fluffy tip
    c.ellipse(5 + max(0, sway), 41 + lift, 3.1, 3.2, "w")
    c.ellipse(5 + max(0, sway), 42.5 + lift, 2.2, 1.2, "W")


def draw_feet(c, pose):
    if pose.get("kick"):
        # right foot kicks forward/out while left foot stands
        c.ellipse(17, 52.5, 4.6, 3.3, "w")
        c.ellipse(17, 54.3, 3.6, 1.1, "W")
        c.ellipse(36, 49.5, 5.2, 3.4, "w")
        c.ellipse(36, 51.0, 3.8, 1.1, "W")
    elif pose.get("run"):
        lp = pose["run"] % 4
        left_up = 2 if lp in (1, 2) else 0
        right_up = 2 if lp in (0, 3) else 0
        c.ellipse(17 + (1 if lp in (0, 1) else -1), 52.5 - left_up, 4.3, 3.0, "w")
        c.ellipse(17, 54.2 - left_up, 3.4, 1.0, "W")
        c.ellipse(31 - (1 if lp in (0, 1) else -1), 52.5 - right_up, 4.3, 3.0, "w")
        c.ellipse(31, 54.2 - right_up, 3.4, 1.0, "W")
    else:
        c.ellipse(17.5, 52.5, 4.6, 3.2, "w")
        c.ellipse(17.5, 54.2, 3.5, 1.0, "W")
        c.ellipse(30.5, 52.5, 4.6, 3.2, "w")
        c.ellipse(30.5, 54.2, 3.5, 1.0, "W")


def draw_ball_small(c, cx, cy):
    """Small held rugby ball for Pass frames (cream with navy outline)."""
    c.ellipse(cx, cy, 4.2, 2.8, "o")
    c.ellipse(cx, cy, 3.3, 2.0, "c")
    c.put(cx - 1, cy, "o")
    c.put(cx, cy, "o")
    c.put(cx + 1, cy - 1, "f")
    c.put(cx + 1, cy + 1, "f")


def draw_arms(c, pose, mode):
    pose_arms = pose.get("arms", "down")
    bob = pose.get("bob", 0)
    if pose_arms == "up":
        # both arms raised in a cheer
        c.line([(12, 42), (8, 38), (7, 33)], 5, "f")
        c.line([(36, 42), (40, 38), (41, 33)], 5, "f")
        c.ellipse(7, 31.5, 3.6, 3.4, "w")
        c.ellipse(41, 31.5, 3.6, 3.4, "w")
        c.ellipse(7, 33.2, 2.4, 1.0, "W")
        c.ellipse(41, 33.2, 2.4, 1.0, "W")
    elif pose_arms == "pass":
        # left arm down, right arm forward holding the ball
        c.line([(13, 43), (10, 46)], 5, "f")
        c.ellipse(9.5, 47.5, 3.7, 3.2, "w")
        c.ellipse(9.5, 49.0, 2.4, 1.0, "W")
        c.line([(35, 43), (40, 43)], 5, "f")
        draw_ball_small(c, 42.5, 42.5)
    elif pose_arms == "kick":
        # arms out for balance
        c.line([(13, 42), (8, 43)], 5, "f")
        c.ellipse(7.5, 44.0, 3.6, 3.3, "w")
        c.line([(35, 42), (40, 43)], 5, "f")
        c.ellipse(40.5, 44.0, 3.6, 3.3, "w")
    elif pose_arms == "cheer":
        c.line([(13, 43), (9, 40), (7, 35)], 5, "f")
        c.line([(35, 43), (39, 40), (41, 35)], 5, "f")
        c.ellipse(7, 33.5, 3.5, 3.3, "w")
        c.ellipse(41, 33.5, 3.5, 3.3, "w")
        c.ellipse(7, 35.2, 2.3, 1.0, "W")
        c.ellipse(41, 35.2, 2.3, 1.0, "W")
    else:
        # relaxed arms out at the sides, white mitten paws (Reference A)
        swing = pose.get("arm_swing", 0)
        c.line([(13, 43), (10, 44 + swing)], 5, "f")
        c.ellipse(9.5, 46.5 + swing, 3.8, 3.5, "w")
        c.ellipse(9.5, 48.3 + swing, 2.5, 1.1, "W")
        c.line([(35, 43), (38, 44 - swing)], 5, "f")
        c.ellipse(38.5, 46.5 - swing, 3.8, 3.5, "w")
        c.ellipse(38.5, 48.3 - swing, 2.5, 1.1, "W")


def draw_body(c, pose, mode):
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)
    # body
    c.ellipse(24 + lean, 45 + bob, 10.5, 8.2, "f")
    # lighter fur belly / shading
    if mode == "front":
        c.ellipse(24 + lean, 46.5 + bob, 5.6, 5.4, "F")
        c.ellipse(24 + lean, 40.5 + bob, 7.5, 1.6, "F")
    else:
        c.ellipse(24 + lean, 45 + bob, 4.0, 6.4, "d")
        c.ellipse(27 + lean, 44 + bob, 3.0, 4.4, "F")


def draw_head(c, pose, mode):
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)
    # ears (outer fur)
    for side in (-1, 1):
        def mx(x):
            return x if side == -1 else 48 - x
        c.poly([(mx(8), 2 + bob), (mx(3), 17 + bob), (mx(20), 14 + bob)], "f")
        c.poly([(mx(8), 2 + bob), (mx(4), 9 + bob), (mx(10), 9 + bob)], "f")
        # inner ear pink
        c.poly([(mx(9), 5 + bob), (mx(6), 13 + bob), (mx(15), 12 + bob)], "p")
        c.poly([(mx(8), 6 + bob), (mx(6), 11 + bob), (mx(11), 11 + bob)], "P")
    # head
    c.ellipse(24 + lean, 22 + bob, 19.2, 13.2, "f")
    # top highlight
    c.ellipse(18 + lean, 13.5 + bob, 7.0, 2.4, "F")
    if mode == "back":
        # back of head: fur shading only, no face
        c.ellipse(24 + lean, 29 + bob, 15.0, 4.6, "d")
        c.ellipse(21 + lean, 18 + bob, 5.0, 3.0, "F")
        c.line([(24 + lean, 13 + bob), (24 + lean, 32 + bob)], 1, "d")
        return
    # cheek tufts (white fluff)
    c.poly([(4 + lean, 24 + bob), (11 + lean, 22 + bob), (12 + lean, 32 + bob), (6 + lean, 31 + bob)], "w")
    c.poly([(44 + lean, 24 + bob), (37 + lean, 22 + bob), (36 + lean, 32 + bob), (42 + lean, 31 + bob)], "w")
    # white muzzle
    c.ellipse(24 + lean, 29 + bob, 12.5, 6.6, "w")
    # white blaze up between the eyes
    c.poly([(24 + lean, 13.5 + bob), (19.5 + lean, 21 + bob), (28.5 + lean, 21 + bob)], "w")
    c.ellipse(24 + lean, 15 + bob, 2.2, 2.2, "w")
    # forehead brow marks
    c.ellipse(16.5 + lean, 16.6 + bob, 3.8, 1.6, "F")
    c.ellipse(31.5 + lean, 16.6 + bob, 3.8, 1.6, "F")
    # cheek shade & blush
    c.ellipse(11 + lean, 29.5 + bob, 2.4, 1.0, "P")
    c.ellipse(37 + lean, 29.5 + bob, 2.4, 1.0, "P")
    # eyes
    if pose.get("eyes") == "happy":
        c.line([(14 + lean, 23 + bob), (17 + lean, 21 + bob), (20 + lean, 23 + bob)], 1, "k")
        c.line([(28 + lean, 23 + bob), (31 + lean, 21 + bob), (34 + lean, 23 + bob)], 1, "k")
    else:
        c.ellipse(17 + lean, 22.5 + bob, 2.9, 3.4, "k")
        c.ellipse(31 + lean, 22.5 + bob, 2.9, 3.4, "k")
        c.ellipse(16.2 + lean, 20.8 + bob, 1.15, 1.25, "e")
        c.ellipse(30.2 + lean, 20.8 + bob, 1.15, 1.25, "e")
    # nose
    c.ellipse(24 + lean, 26.3 + bob, 1.8, 1.2, "n")
    # open smiling mouth with tongue
    c.ellipse(24 + lean, 30.0 + bob, 3.0, 2.5, "m")
    c.ellipse(24 + lean, 31.3 + bob, 1.9, 1.5, "t")
    if pose.get("eyes") == "happy":
        c.ellipse(24 + lean, 30.6 + bob, 2.6, 2.2, "m")
        c.ellipse(24 + lean, 31.8 + bob, 1.7, 1.3, "t")
    # whisker dimples
    c.put(8 + lean, 27 + bob, "W")
    c.put(40 + lean, 27 + bob, "W")


def draw_scarf(c, pose, mode):
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)
    # wrapped scarf band
    c.rrect(9 + lean, 34 + bob, 39 + lean, 42 + bob, 4, "s")
    # top highlight and bottom shade
    c.ellipse(20 + lean, 36.3 + bob, 7.5, 1.4, "h")
    c.rrect(11 + lean, 40 + bob, 37 + lean, 42 + bob, 1, "S")
    # hanging scarf end
    if mode == "front":
        c.rrect(32 + lean, 39 + bob, 38 + lean, 46 + bob, 2, "s")
        c.rect(34 + lean, 42 + bob, 36 + lean, 45 + bob, "S")
        c.put(33 + lean, 44 + bob, "h")
    else:
        # knot and two little tails at the back
        c.ellipse(24 + lean, 38 + bob, 4.2, 3.0, "S")
        c.rrect(22 + lean, 39 + bob, 27 + lean, 47 + bob, 2, "s")
        c.rect(24 + lean, 42 + bob, 25 + lean, 46 + bob, "h")
        c.put(26 + lean, 45 + bob, "S")


def draw_cat(mode="front", pose=None):
    pose = pose or {}
    c = Canvas(W, H)
    # tail behind
    draw_tail(c, pose.get("tail", 0), mode)
    # feet
    draw_feet(c, pose)
    # arms behind scarf? draw body then arms
    draw_body(c, pose, mode)
    draw_arms(c, pose, mode)
    draw_head(c, pose, mode)
    draw_scarf(c, pose, mode)
    # inner silhouette outline (not applied where already outline)
    c.add_silhouette_outline(2)
    return c


# ------------------------------------------------------------------ frames ----

def build_cat_frames():
    """Return dict: name -> Canvas for both views."""
    frames = {}
    actions = {
        "Idle": [
            {"tail": 0},
            {"tail": 1, "bob": 0},
            {"tail": 0, "arm_swing": 1},
        ],
        "Run": [
            {"run": 0, "arm_swing": 1, "tail": 1, "lean": 1},
            {"run": 1, "arm_swing": -1, "tail": 2, "bob": -1, "lean": 1},
            {"run": 2, "arm_swing": 1, "tail": 3, "lean": 1},
            {"run": 3, "arm_swing": -1, "tail": 0, "bob": -1, "lean": 1},
        ],
        "Kick": [
            {"arms": "kick", "kick": True, "tail": 2, "lean": 1, "run": 1},
            {"arms": "kick", "kick": True, "tail": 1, "lean": 2, "bob": -1},
            {"arms": "down", "tail": 0, "lean": 1, "arm_swing": 1},
        ],
        "Pass": [
            {"arms": "pass", "tail": 0},
            {"arms": "pass", "tail": 1, "lean": 1},
            {"arms": "pass", "tail": 2, "lean": 1, "bob": -1},
        ],
        "Celebrate": [
            {"arms": "up", "eyes": "happy", "tail": 1},
            {"arms": "cheer", "eyes": "happy", "tail": 2, "bob": -1},
            {"arms": "up", "eyes": "happy", "tail": 3, "lean": 1},
        ],
    }
    for action, poses in actions.items():
        # pad to 6 for the sheet? keep authored count
        for mode in ("front", "back"):
            for i, pose in enumerate(poses):
                frames[f"{action}_{mode}_{i + 1}"] = draw_cat(mode, pose)
    return frames


# -------------------------------------------------------------------- ball ----

def build_ball_frames():
    """Rugby ball pixel sprites: tilted ~40 degrees (as in Reference A)."""
    frames = {}
    w, h = 40, 34
    for name, ang_deg, flip in (("Tilt", -38, False), ("TiltAlt", -52, False), ("Spin", -20, False)):
        c = Canvas(w, h)
        ang = ang_deg * 3.14159265 / 180.0
        ca, sa = __import__("math").cos(ang), __import__("math").sin(ang)
        cx, cy = w / 2.0, h / 2.0
        a, b = 15.0, 8.0
        for y in range(h):
            for x in range(w):
                dx, dy = x - cx, y - cy
                u = dx * ca + dy * sa
                v = -dx * sa + dy * ca
                if (u / a) ** 2 + (v / b) ** 2 <= 1.0:
                    # base cream with shading along lower edge v>0
                    key = "c"
                    if v > b * 0.45:
                        key = "n"  # placeholder remapped below
                    c.g[y][x] = key
        # build with explicit ball palette keys: C cream, T tan, S seam orange, L lace blue, O outline
        c = Canvas(w, h)
        for y in range(h):
            for x in range(w):
                dx, dy = x - cx, y - cy
                u = dx * ca + dy * sa
                v = -dx * sa + dy * ca
                if (u / a) ** 2 + (v / b) ** 2 <= 1.0:
                    key = "C"
                    if v > b * 0.35:
                        key = "T"
                    if v > b * 0.15 and v > 1.2 * (abs(u) - a * 0.15):
                        key = "S"
                    if v > b * 0.62:
                        key = "T"
                    c.g[y][x] = key
        # upper-left highlight
        for y in range(h):
            for x in range(w):
                dx, dy = x - cx, y - cy
                u = dx * ca + dy * sa
                v = -dx * sa + dy * ca
                if c.g[y][x] == "C" and -b * 0.62 < v < -b * 0.25 and -a * 0.62 < u < a * 0.2:
                    c.g[y][x] = "H"
        # navy laces across the top (short cross bars along the centre line)
        for i in range(7):
            u = -a * 0.42 + i * (a * 0.84 / 6.0)
            for k in range(-3, 4):
                v = -b * 0.28 + k
                if k == 0 or abs(k) == 2:
                    for wdt in (-1, 0):
                        x = cx + (u + wdt) * ca - v * sa
                        y = cy + (u + wdt) * sa + v * ca
                        c.put(round(x), round(y), "L")
        # outline 2 passes
        for _ in range(2):
            add = []
            for y in range(h):
                for x in range(w):
                    if c.g[y][x] != ".":
                        continue
                    for dy2 in (-1, 0, 1):
                        for dx2 in (-1, 0, 1):
                            nx, ny = x + dx2, y + dy2
                            if 0 <= nx < w and 0 <= ny < h and c.g[ny][nx] in "CTSHL":
                                add.append((x, y))
                                break
                        else:
                            continue
                        break
            for x, y in add:
                c.g[y][x] = "O"
        frames[name] = c
    return frames


BALL_PALETTE = {
    "O": (11, 22, 50),
    "C": (255, 233, 198),
    "H": (255, 248, 228),
    "T": (236, 196, 148),
    "S": (240, 138, 46),
    "L": (78, 108, 168),
}


def render(canvas, palette, scale=8, bg=(112, 190, 98)):
    w, h = canvas.w, canvas.h
    im = Image.new("RGBA", (w, h), bg + (255,) if len(bg) == 3 else bg)
    px = im.load()
    for y in range(h):
        for x in range(w):
            k = canvas.g[y][x]
            if k in palette:
                r, g, b = palette[k][:3]
                a = palette[k][3] if len(palette[k]) > 3 else 255
                px[x, y] = (r, g, b, a) if a == 255 else bg[:3] + (255,) if False else (r, g, b, a)
    if scale != 1:
        im = im.resize((w * scale, h * scale), Image.NEAREST)
    return im


def contact_sheet(frames, names, palette, scale=6, cols=4, bg=(112, 190, 98), labels=None):
    imgs = [render(frames[n], palette, scale, bg) for n in names]
    w, h = imgs[0].size
    rows = (len(imgs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * w, rows * h), bg)
    for i, im in enumerate(imgs):
        sheet.paste(im.convert("RGB"), ((i % cols) * w, (i // cols) * h))
    return sheet



# ---------------------------------------------------------------- icons ------

ICON_PALETTE = {
    "O": (10, 22, 50),
    "B": (38, 108, 240),
    "b": (110, 180, 255),
    "D": (20, 60, 160),
    "R": (235, 66, 62),
    "Q": (255, 130, 110),
    "r": (170, 34, 38),
    "W": (255, 250, 240),
    "w": (214, 222, 236),
    "G": (255, 201, 64),
    "g": (214, 140, 28),
    "Y": (255, 236, 150),
    "N": (87, 201, 74),
    "n": (40, 140, 60),
    "M": (168, 242, 132),
    "y": (176, 188, 210),
    "Z": (88, 102, 130),
    "P": (255, 160, 188),
    "C": (255, 233, 198),
    "H": (255, 248, 228),
    "T": (236, 196, 148),
    "S": (240, 138, 46),
    "L": (78, 108, 168),
    "A": (150, 190, 255),
    "K": (14, 18, 34),
}


def _finalize_icon(c):
    c.add_silhouette_outline(1)
    for y in range(c.h):
        for x in range(c.w):
            if c.g[y][x] == "o":
                c.g[y][x] = "O"
    return c


def _cat_face(fur, light, dark):
    c = Canvas(24, 24)
    # ears
    for side in (-1, 1):
        def mx(x):
            return x if side == -1 else 24 - x
        c.poly([(mx(6), 2), (mx(2), 12), (mx(11), 9)], fur)
        c.poly([(mx(6), 4), (mx(4), 10), (mx(9), 8)], "P")
    c.ellipse(12, 14, 8.8, 7.2, fur)
    c.ellipse(8.5, 9.5, 3.4, 1.3, light)
    # white muzzle/cheeks + blaze
    c.ellipse(12, 15.8, 6.8, 4.4, "W")
    c.poly([(12, 7.5), (9.3, 12.5), (14.7, 12.5)], "W")
    c.ellipse(6.2, 16, 1.2, 0.8, "P")
    c.ellipse(17.8, 16, 1.2, 0.8, "P")
    # eyes
    c.ellipse(8.7, 13.2, 1.55, 1.9, "K")
    c.ellipse(15.3, 13.2, 1.55, 1.9, "K")
    c.ellipse(8.2, 12.5, 0.55, 0.6, "W")
    c.ellipse(14.8, 12.5, 0.55, 0.6, "W")
    # nose + mouth
    c.ellipse(12, 15.2, 1.1, 0.8, "K")
    c.ellipse(12, 17.3, 1.9, 1.4, "K")
    c.ellipse(12, 18.1, 1.0, 0.75, "P")
    # dark shade along bottom for depth
    c.rrect(5, 19, 18, 21, 1, dark) if False else None
    return _finalize_icon(c)


def build_icons():
    icons = {}
    icons["cat_face_blue"] = _cat_face("B", "b", "D")
    icons["cat_face_red"] = _cat_face("R", "Q", "r")

    # Paw print
    c = Canvas(16, 16)
    c.ellipse(8, 10.4, 4.4, 3.4, "B")
    c.ellipse(3.4, 6.4, 1.9, 1.9, "B")
    c.ellipse(6.5, 3.6, 1.9, 1.9, "B")
    c.ellipse(9.5, 3.6, 1.9, 1.9, "B")
    c.ellipse(12.6, 6.4, 1.9, 1.9, "B")
    c.ellipse(7, 9.8, 1.8, 1.2, "b")
    c.ellipse(5.9, 3.4, 0.7, 0.7, "b")
    c.ellipse(8.9, 3.4, 0.7, 0.7, "b")
    icons["paw"] = _finalize_icon(c)

    # Paw colour variants (logo paw mark + white paw for teal action buttons)
    def _paw_variant(main, hi):
        c = Canvas(16, 16)
        c.ellipse(8, 10.4, 4.4, 3.4, main)
        c.ellipse(3.4, 6.4, 1.9, 1.9, main)
        c.ellipse(6.5, 3.6, 1.9, 1.9, main)
        c.ellipse(9.5, 3.6, 1.9, 1.9, main)
        c.ellipse(12.6, 6.4, 1.9, 1.9, main)
        c.ellipse(7, 9.8, 1.8, 1.2, hi)
        c.ellipse(5.9, 3.4, 0.7, 0.7, hi)
        c.ellipse(8.9, 3.4, 0.7, 0.7, hi)
        return _finalize_icon(c)

    icons["paw_red"] = _paw_variant("R", "Q")
    icons["paw_white"] = _paw_variant("W", "w")

    # Trophy
    c = Canvas(16, 16)
    c.rrect(3, 2, 12, 8, 2, "G")
    c.ellipse(2.6, 4.2, 1.8, 2.2, "G")
    c.ellipse(13.4, 4.2, 1.8, 2.2, "G")
    c.ellipse(2.6, 4.2, 0.9, 1.2, "g")
    c.ellipse(13.4, 4.2, 0.9, 1.2, "g")
    c.rrect(6, 8, 9, 11, 1, "G")
    c.rrect(4, 12, 11, 14, 1, "g")
    c.rect(5, 3, 6, 5, "Y")
    c.ellipse(8, 5.5, 1.6, 1.6, "Y")
    icons["trophy"] = _finalize_icon(c)

    # Star
    c = Canvas(16, 16)
    import math as _m
    pts = []
    for i in range(10):
        ang = -_m.pi / 2 + i * _m.pi / 5
        r = 6.6 if i % 2 == 0 else 3.0
        pts.append((8 + _m.cos(ang) * r, 8.4 + _m.sin(ang) * r))
    c.poly(pts, "G")
    c.ellipse(6.6, 6.4, 1.2, 1.1, "Y")
    icons["star"] = _finalize_icon(c)

    # Gear
    c = Canvas(16, 16)
    c.ellipse(8, 8, 5.0, 5.0, "y")
    for i in range(8):
        ang = i * _m.pi / 4
        tx = 8 + _m.cos(ang) * 5.6
        ty = 8 + _m.sin(ang) * 5.6
        c.rrect(tx - 1.3, ty - 1.3, tx + 1.3, ty + 1.3, 0.6, "y")
    c.ellipse(8, 8, 3.7, 3.7, "Z")
    c.ellipse(8, 8, 2.2, 2.2, "y")
    c.ellipse(8, 8, 1.1, 1.1, "O")
    c.ellipse(6.6, 6.2, 1.1, 0.8, "W")
    icons["gear"] = _finalize_icon(c)

    # Play
    c = Canvas(16, 16)
    c.poly([(4, 2), (4, 13), (13.5, 8)], "N")
    c.poly([(5.2, 4), (5.2, 11), (10.6, 8)], "M")
    icons["play"] = _finalize_icon(c)

    # Pause
    c = Canvas(16, 16)
    c.rrect(3, 2, 6, 12, 1, "B")
    c.rrect(9, 2, 12, 12, 1, "B")
    c.rect(4, 3, 4, 9, "b")
    c.rect(10, 3, 10, 9, "b")
    icons["pause"] = _finalize_icon(c)

    # Back arrow
    c = Canvas(16, 16)
    c.poly([(2, 8), (7, 3), (7, 6), (14, 6), (14, 10), (7, 10), (7, 13)], "W")
    c.rect(7, 9, 14, 10, "w")
    icons["back"] = _finalize_icon(c)

    # Profile / user
    c = Canvas(16, 16)
    c.ellipse(8, 5.2, 3.2, 3.2, "B")
    c.ellipse(7.2, 4.4, 1.3, 1.2, "b")
    c.ellipse(8, 13.2, 5.4, 3.4, "B")
    c.ellipse(6.4, 12.2, 1.8, 1.2, "b")
    icons["profile"] = _finalize_icon(c)

    # Clock / stopwatch
    c = Canvas(16, 16)
    c.rect(7, 1, 8, 3, "y")
    c.rect(10, 2, 12, 3, "y")
    c.ellipse(8, 9, 5.6, 5.6, "b")
    c.ellipse(8, 9, 4.3, 4.3, "D")
    c.line([(8, 9), (8, 5.6)], 1, "W")
    c.line([(8, 9), (10.8, 10.2)], 1, "W")
    icons["clock"] = _finalize_icon(c)

    # Cart
    c = Canvas(16, 16)
    c.line([(1, 3), (3.5, 3), (5, 10)], 1, "W")
    c.poly([(3.5, 4.5), (14.2, 4.5), (12.4, 10), (4.6, 10)], "W")
    c.poly([(4.6, 8), (13.2, 8), (12.4, 10), (4.6, 10)], "w")
    c.ellipse(5.2, 12.6, 1.5, 1.5, "b")
    c.ellipse(11.4, 12.6, 1.5, 1.5, "b")
    icons["cart"] = _finalize_icon(c)

    # Gold 8-point burst (goal / celebrate effect)
    c = Canvas(20, 20)
    pts = []
    for i in range(16):
        ang = -_m.pi / 2 + i * _m.pi / 8
        r = 9.2 if i % 2 == 0 else 3.4
        pts.append((10 + _m.cos(ang) * r, 10 + _m.sin(ang) * r))
    c.poly(pts, "G")
    c.ellipse(10, 10, 2.6, 2.6, "Y")
    icons["burst"] = _finalize_icon(c)

    # Dust puff (white cloud)
    c = Canvas(16, 12)
    c.ellipse(5, 7.6, 3.4, 2.8, "W")
    c.ellipse(9, 6.6, 3.8, 3.2, "W")
    c.ellipse(12, 8.2, 2.6, 2.2, "W")
    c.ellipse(8, 9, 5.5, 2.2, "W")
    c.ellipse(7, 9.6, 4.2, 1.2, "w")
    icons["dust"] = _finalize_icon(c)

    # Speed streak (light blue lines)
    c = Canvas(24, 8)
    c.rrect(1, 1, 20, 2, 0.5, "A")
    c.rrect(5, 4, 22, 5, 0.5, "b")
    c.rrect(2, 6, 14, 7, 0.5, "A")
    icons["streak"] = c

    # Diamond sparkle
    c = Canvas(9, 9)
    c.poly([(4.5, 0.5), (6.2, 4.5), (4.5, 8.5), (2.8, 4.5)], "A")
    c.ellipse(4.5, 4.5, 1.0, 1.0, "W")
    icons["sparkle"] = c

    # Ball icon reuses the tilted rugby ball art
    icons["ball"] = None  # filled from ball frames in emitter
    return icons


def _luau_string_rows(rows, indent="\t\t\t"):
    out = []
    for r in rows:
        out.append(indent + '"' + r + '",')
    return "\n".join(out)


def emit_luau(frames, ball, icons, out_path):
    lines = []
    lines.append("--!strict")
    lines.append("-- BALL HUNT — generated original pixel-art sprite data (tools/art/gen_sprites.py).")
    lines.append("-- Grids are pure data (no Roblox APIs) so Lune tests can verify them.")
    lines.append("-- Keys: . transparent; other characters index the palette for that sprite.")
    lines.append("local SpriteData = {}")
    lines.append("")
    lines.append("SpriteData.CatGrid = { Width = %d, Height = %d }" % (W, H))
    lines.append("SpriteData.BallGrid = { Width = 40, Height = 34 }")
    lines.append("")
    lines.append("SpriteData.CatActions = {")
    lines.append("\tIdle = { frames = 3, fps = 2.6, loop = true },")
    lines.append("\tRun = { frames = 4, fps = 10, loop = true },")
    lines.append("\tKick = { frames = 3, fps = 11, loop = false, hold = 0.3 },")
    lines.append("\tPass = { frames = 3, fps = 11, loop = false, hold = 0.26 },")
    lines.append("\tCelebrate = { frames = 3, fps = 5.5, loop = false, hold = 1.1 },")
    lines.append("}")
    lines.append("")
    lines.append("local function rgb(r, g, b)")
    lines.append("\treturn { r = r, g = g, b = b }")
    lines.append("end")
    lines.append("")
    lines.append("SpriteData.CatPalettes = {")
    for team in ("Blue", "Red"):
        lines.append("\t%s = {" % team)
        pal = PALETTES[team]
        for key in PALETTE_ORDER:
            r, g, b = pal[key][:3]
            lines.append("\t\t%s = rgb(%d, %d, %d)," % (key, r, g, b))
        lines.append("\t},")
    lines.append("}")
    lines.append("")
    lines.append("SpriteData.BallPalette = {")
    for key, (r, g, b) in BALL_PALETTE.items():
        lines.append("\t%s = rgb(%d, %d, %d)," % (key, r, g, b))
    lines.append("}")
    lines.append("")
    lines.append("SpriteData.IconPalette = {")
    for key, (r, g, b) in ICON_PALETTE.items():
        lines.append("\t%s = rgb(%d, %d, %d)," % (key, r, g, b))
    lines.append("}")
    lines.append("")
    lines.append("SpriteData.CatFrames = {")
    for name in sorted(frames.keys()):
        lines.append("\t%s = {" % name)
        lines.append(_luau_string_rows(frames[name].rows()))
        lines.append("\t},")
    lines.append("}")
    lines.append("")
    lines.append("SpriteData.BallFrames = {")
    for name in sorted(ball.keys()):
        lines.append("\t%s = {" % name)
        lines.append(_luau_string_rows(ball[name].rows()))
        lines.append("\t},")
    lines.append("}")
    lines.append("")
    lines.append("SpriteData.IconFrames = {")
    for name in sorted(icons.keys()):
        canvas = icons[name]
        if canvas is None:
            canvas = ball["Tilt"]
        lines.append("\t%s = {" % name)
        lines.append(_luau_string_rows(canvas.rows()))
        lines.append("\t},")
    lines.append("}")
    lines.append("")
    lines.append("return SpriteData")
    lines.append("")
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def main():
    frames = build_cat_frames()
    ball = build_ball_frames()
    outdir = os.path.join(ROOT, "docs", "media", "stage2_art")
    os.makedirs(outdir, exist_ok=True)
    names = list(frames.keys())
    for team in ("Blue", "Red"):
        sheet = contact_sheet(frames, names, PALETTES[team], scale=4, cols=8, bg=(104, 186, 96))
        sheet.save(os.path.join(outdir, f"preview_{team.lower()}_frames.png"))
    # hero preview: front idle blue + red + ball
    hero = Image.new("RGB", (48 * 9 * 2 + 40 * 7 + 60, 58 * 9 + 40), (104, 186, 96))
    b = render(frames["Idle_front_1"], PALETTES["Blue"], 9)
    r = render(frames["Idle_front_1"], PALETTES["Red"], 9)
    hero.paste(b.convert("RGB"), (10, 20))
    hero.paste(r.convert("RGB"), (48 * 9 + 20, 20))
    bl = render(ball["Tilt"], BALL_PALETTE, 8)
    hero.paste(bl.convert("RGB"), (48 * 9 * 2 + 30, 140))
    hero.save(os.path.join(outdir, "preview_hero.png"))
    # back view preview
    hero2 = Image.new("RGB", (48 * 9 * 2 + 40, 58 * 9 + 40), (104, 186, 96))
    hero2.paste(render(frames["Idle_back_1"], PALETTES["Blue"], 9).convert("RGB"), (10, 20))
    hero2.paste(render(frames["Idle_back_1"], PALETTES["Red"], 9).convert("RGB"), (48 * 9 + 20, 20))
    hero2.save(os.path.join(outdir, "preview_back.png"))
    rows = build_cat_frames()["Idle_front_1"].rows()
    print("frames:", len(frames), "idle rows", len(rows), "cols", len(rows[0]))
    print("saved previews to", outdir)

    icons = build_icons()
    # Icon preview sheet
    palette = dict(ICON_PALETTE)
    icon_names = [n for n in sorted(icons.keys()) if n != "ball"]
    cell = 20 * 6
    cols = 6
    rowsN = (len(icon_names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rowsN * cell), (16, 34, 70))
    for i, name in enumerate(icon_names):
        c = icons[name]
        sprite = render(c, palette, 6, (16, 34, 70))
        ox = (i % cols) * cell + (cell - sprite.width) // 2
        oy = (i // cols) * cell + (cell - sprite.height) // 2
        sheet.paste(sprite.convert("RGB"), (ox, oy))
    sheet.save(os.path.join(outdir, "preview_icons.png"))

    # Emit the Luau data module consumed by the game.
    out_path = os.path.join(ROOT, "src", "shared", "SpriteData.luau")
    emit_luau(frames, ball, icons, out_path)
    print("emitted", out_path)


if __name__ == "__main__":
    main()
