"""Sinh sprite sheet riêng cho 5 NPC trong Làng Bồ Câu (384x384, 6x6 ô 64x64).

Trước đây NPC dùng chung 5 sprite nhân vật người chơi (player.png, player_ranger.png...)
nên trong game cứ thấy nhân vật người chơi đứng khắp làng. Script này vẽ 5 bộ sprite
RIÊNG cho NPC (mũ/nón, râu, tóc bím, áo choàng, đèn mỏ...) từ bộ khung pixel-art gốc,
tô màu theo từng NPC và thêm viền đen đồng bộ.

Chạy:  python tools/gen_npc_sprites.py
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src", "assets")
BASE = os.path.join(SRC, "player.png")

CELL = 64
FRAME_POS = {
    # view: (cot, hang, x0, y0, rong, cao) cat tu player.png roi dan vao o 64x64
    "front": (0, 0, 22, 6, 20, 44),
    "side":  (0, 1, 21, 6, 24, 44),
    "back":  (0, 2, 21, 6, 24, 44),
}

OUTLINE = (24, 20, 37, 255)  # #181425

# Vai tro mau tren sprite goc -> mau goc (hex)
ROLE_OF = {
    "181425": "OUTLINE",
    "002255": "HAIR_SHAD", "0047aa": "HAIR_BASE", "006be0": "HAIR_LIT", "3399ff": "HAIR_SPEC",
    "145599": "SHIRT_SHAD", "1c75fd": "SHIRT_BASE", "4da0ff": "SHIRT_LIT", "85c2ff": "SHIRT_SPEC",
    "2d1452": "PANTS_SHAD", "4d2689": "PANTS_BASE", "7342bf": "PANTS_LIT",
    "b87852": "SKIN_SHAD", "e6aa82": "SKIN_BASE", "f9ceaa": "SKIN_LIT",
    "e38c76": "SKIN_RED", "b56852": "SKIN_DARK",
    "6e4326": "LEATHER_BASE", "a36c40": "LEATHER_LIT", "382113": "LEATHER_DARK",
    "3b2518": "LEATHER_DARK2", "ffd166": "GOLD", "ffffff": "WHITE",
}


def hex_rgb(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def mix(a, b, t):
    return tuple(int(round(a[i] * (1.0 - t) + b[i] * t)) for i in range(3)) + (255,)


def mul(a, k):
    return tuple(max(0, min(255, int(round(a[i] * k)))) for i in range(3)) + (255,)


def tones(base_hex):
    base = hex_rgb(base_hex)
    return {
        "SHAD": mul(base, 0.60),
        "BASE": base,
        "LIT": mix(base, (255, 255, 255, 255), 0.20),
        "SPEC": mix(base, (255, 255, 255, 255), 0.40),
    }


def build_palette(hair, shirt, pants, leather=None, gold=None):
    pal = {"OUTLINE": OUTLINE}
    h = tones(hair); s = tones(shirt); p = tones(pants)
    pal.update({"HAIR_SHAD": h["SHAD"], "HAIR_BASE": h["BASE"], "HAIR_LIT": h["LIT"], "HAIR_SPEC": h["SPEC"]})
    pal.update({"SHIRT_SHAD": s["SHAD"], "SHIRT_BASE": s["BASE"], "SHIRT_LIT": s["LIT"], "SHIRT_SPEC": s["SPEC"]})
    pal.update({"PANTS_SHAD": p["SHAD"], "PANTS_BASE": p["BASE"], "PANTS_LIT": p["LIT"]})
    l = tones(leather or "6e4326")
    pal.update({"LEATHER_BASE": l["BASE"], "LEATHER_LIT": l["LIT"], "LEATHER_DARK": l["SHAD"], "LEATHER_DARK2": l["SHAD"]})
    pal["GOLD"] = hex_rgb(gold or "ffd166")
    pal["WHITE"] = (255, 255, 255, 255)
    return pal


# --- Cac hinh ve them (toa do trong o 64x64) --------------------------------
def rect(img, x0, y0, x1, y1, col):
    px = img.load()
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < img.width and 0 <= y < img.height:
                px[x, y] = col


def hline(img, x0, x1, y, col):
    rect(img, x0, y, x1, y, col)


def dot(img, pts, col):
    px = img.load()
    for (x, y) in pts:
        if 0 <= x < img.width and 0 <= y < img.height:
            px[x, y] = col


def add_outline(img):
    """Them vien den 4-huong quanh moi diem anh duc mau (khong de len pixel da co)."""
    px = img.load()
    w, h = img.size
    src = img.copy().load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0 and src[nx, ny][:3] != OUTLINE[:3]:
                    px[x, y] = OUTLINE
                    break


def base_frame(view):
    """Cat khung nhan vat goc (chua to mau) va tra ve Image 64x64 dat dung vi tri."""
    sheet = Image.open(BASE).convert("RGBA")
    c, r, x0, y0, w, h = FRAME_POS[view]
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    crop = sheet.crop((c * CELL + x0, r * CELL + y0, c * CELL + x0 + w, r * CELL + y0 + h))
    cell.paste(crop, (x0, y0))
    return cell


def recolor(img, pal):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            role = ROLE_OF.get("%02x%02x%02x" % (r, g, b))
            if role and role in pal:
                px[x, y] = pal[role]
            elif role is None:
                # mau la (da, vien...) giu nguyen
                pass
    return img


# --- Nap nhan vat (overlay) cho tung NPC ------------------------------------
# Moi ham nhan (img, view, pal, C) voi C la bang mau phu cua NPC.
def ov_elder(img, view, pal, C):
    hair_l, hair_m, hair_s = C["beard_l"], C["beard"], C["beard_s"]
    wood, wood_l, wood_d = C["wood"], C["wood_l"], C["wood_d"]
    if view == "front":
        # Rau dai trang phu nguc
        rect(img, 29, 20, 35, 20, hair_m)
        rect(img, 28, 21, 36, 21, hair_l)
        rect(img, 27, 22, 37, 23, hair_l)
        rect(img, 28, 24, 36, 24, hair_m)
        rect(img, 29, 25, 35, 25, hair_m)
        rect(img, 30, 26, 34, 26, hair_l)
        rect(img, 31, 27, 33, 27, hair_m)
        rect(img, 32, 28, 32, 28, hair_l)
        dot(img, [(27, 22), (27, 23), (36, 25), (30, 26), (29, 25)], hair_s)
        # Gay truc ben phai
        rect(img, 43, 11, 44, 47, wood)
        rect(img, 43, 12, 43, 46, wood_l)
        rect(img, 42, 9, 45, 10, wood_d)
        rect(img, 42, 11, 42, 12, wood_d)
        rect(img, 45, 11, 45, 12, wood_d)
    elif view == "side":
        # Rau dai phia truoc mat (nhin sang phai)
        rect(img, 34, 20, 39, 20, hair_m)
        rect(img, 33, 21, 40, 22, hair_l)
        rect(img, 34, 23, 40, 24, hair_m)
        rect(img, 35, 25, 39, 26, hair_l)
        rect(img, 36, 27, 38, 28, hair_m)
        rect(img, 37, 29, 37, 29, hair_l)
        dot(img, [(40, 23), (40, 24), (39, 26)], hair_s)
        # Gay truc phia truoc
        rect(img, 45, 11, 46, 47, wood)
        rect(img, 45, 12, 45, 46, wood_l)
        rect(img, 44, 9, 47, 10, wood_d)
    else:
        # Nhin tu sau: chi thay gay truc
        rect(img, 43, 11, 44, 47, wood)
        rect(img, 43, 12, 43, 46, wood_l)
        rect(img, 42, 9, 45, 10, wood_d)


def ov_gunsmith(img, view, pal, C):
    hat, hat_l, hat_d, band = C["hat"], C["hat_l"], C["hat_d"], C["band"]
    if view == "front":
        # Mu vanh rong
        rect(img, 27, 3, 37, 4, hat)
        rect(img, 26, 5, 38, 7, hat)
        rect(img, 28, 4, 36, 6, hat_l)
        rect(img, 27, 8, 37, 8, band)
        rect(img, 21, 9, 43, 10, hat)
        rect(img, 22, 9, 42, 9, hat_l)
        hline(img, 21, 43, 10, hat_d)
        # Rau mep bac
        rect(img, 29, 20, 31, 20, C["stache"])
        rect(img, 33, 20, 35, 20, C["stache"])
        dot(img, [(32, 20)], C["skin"])
        # Dan vang tren dai da cheo
        dot(img, [(28, 24), (30, 26), (32, 28), (34, 30)], C["gold"])
    elif view == "side":
        rect(img, 28, 3, 38, 4, hat)
        rect(img, 27, 5, 39, 7, hat)
        rect(img, 29, 4, 37, 6, hat_l)
        rect(img, 28, 8, 38, 8, band)
        rect(img, 24, 9, 43, 10, hat)
        rect(img, 25, 9, 42, 9, hat_l)
        hline(img, 24, 43, 10, hat_d)
        # Rau mep nhin nghieng
        rect(img, 36, 20, 40, 20, C["stache"])
    else:
        rect(img, 27, 3, 37, 4, hat)
        rect(img, 26, 5, 38, 7, hat)
        rect(img, 28, 4, 36, 6, hat_l)
        rect(img, 27, 8, 37, 8, band)
        rect(img, 21, 9, 43, 10, hat)
        rect(img, 22, 9, 42, 9, hat_l)
        hline(img, 21, 43, 10, hat_d)
        # Dai dan vong qua lung
        hline(img, 26, 38, 27, C["band"])
        dot(img, [(28, 27), (32, 27), (36, 27)], C["gold"])


def ov_ranger(img, view, pal, C):
    hat, hat_l, hat_d, band, feather = C["hat"], C["hat_l"], C["hat_d"], C["band"], C["feather"]
    braid, braid_d, tie = C["braid"], C["braid_d"], C["tie"]
    if view == "front":
        rect(img, 27, 3, 37, 4, hat)
        rect(img, 26, 5, 38, 7, hat)
        rect(img, 28, 4, 36, 6, hat_l)
        rect(img, 27, 8, 37, 8, band)
        rect(img, 21, 9, 43, 10, hat)
        rect(img, 22, 9, 42, 9, hat_l)
        hline(img, 21, 43, 10, hat_d)
        # Long chim vang cam ben phai mu
        dot(img, [(41, 6), (42, 5), (43, 4), (44, 3)], feather)
        dot(img, [(41, 7)], band)
        # Bim toc dai vuot vai trai
        rect(img, 25, 21, 27, 31, braid)
        dot(img, [(26, 23), (25, 26), (27, 29)], braid_d)
        rect(img, 25, 32, 27, 32, tie)
        rect(img, 26, 33, 26, 34, braid_d)
    elif view == "side":
        rect(img, 28, 3, 38, 4, hat)
        rect(img, 27, 5, 39, 7, hat)
        rect(img, 29, 4, 37, 6, hat_l)
        rect(img, 28, 8, 38, 8, band)
        rect(img, 24, 9, 43, 10, hat)
        rect(img, 25, 9, 42, 9, hat_l)
        hline(img, 24, 43, 10, hat_d)
        dot(img, [(41, 6), (42, 5), (43, 4)], feather)
        # Bim toc phia sau
        rect(img, 24, 20, 26, 31, braid)
        dot(img, [(25, 23), (24, 27), (26, 29)], braid_d)
        rect(img, 24, 32, 26, 32, tie)
    else:
        rect(img, 27, 3, 37, 4, hat)
        rect(img, 26, 5, 38, 7, hat)
        rect(img, 28, 4, 36, 6, hat_l)
        rect(img, 27, 8, 37, 8, band)
        rect(img, 21, 9, 43, 10, hat)
        rect(img, 22, 9, 42, 9, hat_l)
        hline(img, 21, 43, 10, hat_d)
        # Bim toc dai sau lung
        rect(img, 31, 19, 33, 32, braid)
        dot(img, [(32, 22), (31, 25), (33, 28), (32, 31)], braid_d)
        rect(img, 31, 33, 33, 33, tie)
        rect(img, 32, 34, 32, 35, braid_d)


def ov_miner(img, view, pal, C):
    hat, hat_l, hat_d, lamp, lamp_c = C["hat"], C["hat_l"], C["hat_d"], C["lamp"], C["lamp_c"]
    if view == "front":
        # Non cung mau vang + den
        rect(img, 28, 3, 36, 3, hat_l)
        rect(img, 26, 4, 38, 8, hat)
        rect(img, 27, 4, 37, 5, hat_l)
        hline(img, 26, 38, 8, hat_d)
        rect(img, 22, 9, 42, 10, hat)
        rect(img, 23, 9, 41, 9, hat_l)
        hline(img, 22, 42, 10, hat_d)
        # Den gan truoc tran
        rect(img, 30, 6, 34, 8, lamp)
        rect(img, 31, 6, 33, 7, lamp_c)
        # Rau mep den
        rect(img, 29, 20, 31, 20, C["stache"])
        rect(img, 33, 20, 35, 20, C["stache"])
        # Quai den toc
        dot(img, [(40, 34), (41, 35)], C["wood_l"])
    elif view == "side":
        rect(img, 29, 3, 37, 3, hat_l)
        rect(img, 27, 4, 39, 8, hat)
        rect(img, 28, 4, 38, 5, hat_l)
        hline(img, 27, 39, 8, hat_d)
        rect(img, 23, 9, 43, 10, hat)
        rect(img, 24, 9, 42, 9, hat_l)
        hline(img, 23, 43, 10, hat_d)
        # Den phia truoc mu
        rect(img, 36, 6, 39, 8, lamp)
        rect(img, 37, 6, 38, 7, lamp_c)
        rect(img, 36, 20, 40, 20, C["stache"])
    else:
        rect(img, 28, 3, 36, 3, hat_l)
        rect(img, 26, 4, 38, 8, hat)
        rect(img, 27, 4, 37, 5, hat_l)
        hline(img, 26, 38, 8, hat_d)
        rect(img, 22, 9, 42, 10, hat)
        rect(img, 23, 9, 41, 9, hat_l)
        hline(img, 22, 42, 10, hat_d)
        # Quai den vong sau lung
        dot(img, [(40, 34), (41, 35)], C["wood_l"])


def ov_arctic(img, view, pal, C):
    fur, fur_l, fur_d, scarf, scarf_d = C["fur"], C["fur_l"], C["fur_d"], C["scarf"], C["scarf_d"]
    if view == "front":
        # Mu tai long bao quanh dau, chua khuon mat o giua
        rect(img, 26, 5, 38, 5, fur_l)
        rect(img, 24, 6, 40, 10, fur)
        rect(img, 25, 6, 39, 7, fur_l)
        rect(img, 23, 10, 26, 22, fur)
        rect(img, 38, 10, 41, 22, fur)
        dot(img, [(24, 10), (24, 15), (24, 20), (40, 10), (40, 15), (40, 20),
                  (27, 6), (32, 6), (37, 6), (25, 8), (39, 8)], fur_l)
        dot(img, [(23, 13), (23, 18), (41, 13), (41, 18), (26, 10), (38, 10)], fur_d)
        # Kha an quang do
        rect(img, 27, 22, 37, 23, scarf)
        hline(img, 28, 36, 24, scarf)
        dot(img, [(27, 24), (37, 24), (32, 24)], scarf_d)
    elif view == "side":
        rect(img, 27, 5, 39, 5, fur_l)
        rect(img, 25, 6, 41, 10, fur)
        rect(img, 26, 6, 40, 7, fur_l)
        rect(img, 23, 10, 27, 22, fur)
        rect(img, 40, 10, 42, 17, fur)
        dot(img, [(24, 10), (24, 15), (24, 20), (41, 11), (41, 14), (28, 6), (34, 6), (39, 6)], fur_l)
        dot(img, [(23, 13), (23, 18), (42, 12), (42, 16)], fur_d)
        rect(img, 29, 22, 40, 23, scarf)
        hline(img, 30, 39, 24, scarf)
        dot(img, [(29, 24), (34, 24), (39, 24)], scarf_d)
    else:
        # Nhin tu sau: mu tai long trum kin dau
        rect(img, 26, 5, 38, 5, fur_l)
        rect(img, 24, 6, 40, 10, fur)
        rect(img, 25, 6, 39, 7, fur_l)
        rect(img, 23, 10, 41, 21, fur)
        rect(img, 26, 10, 38, 19, fur_l)
        rect(img, 27, 12, 37, 17, fur)
        dot(img, [(24, 10), (24, 15), (24, 20), (40, 10), (40, 15), (40, 20),
                  (27, 6), (32, 6), (37, 6)], fur_l)
        dot(img, [(23, 13), (23, 18), (41, 13), (41, 18)], fur_d)
        rect(img, 26, 22, 38, 23, scarf)
        hline(img, 27, 37, 24, scarf)
        dot(img, [(26, 24), (32, 24), (38, 24)], scarf_d)


NPCS = {
    "npc_elder": {
        "palette": dict(hair="d8d2c4", shirt="8a3b3b", pants="4a3a2a", leather="6e4326"),
        "extra": {"beard": hex_rgb("e6e0d4"), "beard_l": hex_rgb("f5f1e8"), "beard_s": hex_rgb("bfb8a6"),
                  "wood": hex_rgb("6e4326"), "wood_l": hex_rgb("9a6a3c"), "wood_d": hex_rgb("3d2414")},
        "overlay": ov_elder,
    },
    "npc_gunsmith": {
        "palette": dict(hair="b8bcc4", shirt="4a4f57", pants="4a3524", leather="5a3a22"),
        "extra": {"hat": hex_rgb("7a4a26"), "hat_l": hex_rgb("a06a3a"), "hat_d": hex_rgb("4a2c16"),
                  "band": hex_rgb("2f1c10"), "stache": hex_rgb("c8ccd2"), "skin": hex_rgb("e6aa82"),
                  "gold": hex_rgb("f0c040")},
        "overlay": ov_gunsmith,
    },
    "npc_ranger": {
        "palette": dict(hair="3b2416", shirt="2e7d46", pants="5a4630", leather="6e4326"),
        "extra": {"hat": hex_rgb("2f6b3d"), "hat_l": hex_rgb("3f8a50"), "hat_d": hex_rgb("1f4a2a"),
                  "band": hex_rgb("d9a441"), "feather": hex_rgb("f0d050"),
                  "braid": hex_rgb("4a2c1a"), "braid_d": hex_rgb("2e1a0e"), "tie": hex_rgb("d9a441")},
        "overlay": ov_ranger,
    },
    "npc_miner": {
        "palette": dict(hair="2a2622", shirt="c8642e", pants="3d5670", leather="6e4326"),
        "extra": {"hat": hex_rgb("e0a52a"), "hat_l": hex_rgb("f2c04a"), "hat_d": hex_rgb("a8751a"),
                  "lamp": hex_rgb("ffe9a0"), "lamp_c": hex_rgb("ffffff"),
                  "stache": hex_rgb("2a2622"), "wood_l": hex_rgb("9a6a3c")},
        "overlay": ov_miner,
    },
    "npc_arctic": {
        "palette": dict(hair="d9b25a", shirt="7d94a8", pants="3a4a5a", leather="5a3a22"),
        "extra": {"fur": hex_rgb("8a6a48"), "fur_l": hex_rgb("c9a878"), "fur_d": hex_rgb("5c432c"),
                  "scarf": hex_rgb("c2452e"), "scarf_d": hex_rgb("8a2c1c")},
        "overlay": ov_arctic,
    },
}


def make_sheet(name, spec):
    pal = build_palette(**spec["palette"])
    C = spec["extra"]
    sheet = Image.new("RGBA", (CELL * 6, CELL * 6), (0, 0, 0, 0))
    for view, (col, row) in (("front", (0, 0)), ("side", (0, 1)), ("back", (0, 2))):
        cell = base_frame(view)
        recolor(cell, pal)
        spec["overlay"](cell, view, pal, C)
        add_outline(cell)
        sheet.paste(cell, (col * CELL, row * CELL))
    out = os.path.join(SRC, name + ".png")
    sheet.save(out)
    print("saved", out, sheet.size)


if __name__ == "__main__":
    for n, sp in NPCS.items():
        make_sheet(n, sp)
