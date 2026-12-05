"""Sinh sprite pixel-art cho Primal Lands.

Tat ca sprite duoc ve o nua do phan giai roi phong 2x bang NEAREST
de khop style voi tree.png / player.png hien co (pixel 2px, vien den).

Chay:  python tools/gen_sprites.py
"""

import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src", "assets")

# --- Palette lay tu asset goc -------------------------------------------------
BLACK = (0, 0, 0, 255)
G_LIGHT = (118, 197, 120, 255)
G_MID = (102, 173, 105, 255)
G_DARK = (85, 144, 86, 255)
G_DEEP = (53, 135, 86, 255)
WOOD_L = (168, 122, 82, 255)
WOOD_M = (140, 98, 64, 255)
WOOD_D = (104, 71, 46, 255)
STONE_L = (168, 168, 176, 255)
STONE_M = (128, 128, 138, 255)
STONE_D = (92, 92, 102, 255)
BERRY = (206, 62, 74, 255)
BERRY_D = (152, 38, 52, 255)
FLAME_Y = (255, 226, 120, 255)
FLAME_O = (245, 150, 52, 255)
FLAME_R = (214, 84, 40, 255)
ASH = (86, 78, 74, 255)
WHITE = (255, 255, 255, 255)
# lá cây trồng: ngả vàng để tách khỏi màu xanh của rừng
LEAF_L = (176, 208, 104, 255)
LEAF_M = (140, 176, 78, 255)
LEAF_D = (104, 138, 58, 255)


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(img, color=BLACK, diagonal=False):
    """Ve vien 1px quanh vung co alpha > 0."""
    a = img.split()[3]
    mask = a.point(lambda v: 255 if v > 0 else 0)
    grown = Image.new("L", img.size, 0)
    px = mask.load()
    gp = grown.load()
    w, h = img.size
    offsets = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    if diagonal:
        offsets += [(-1, -1), (1, -1), (-1, 1), (1, 1)]
    for y in range(h):
        for x in range(w):
            if px[x, y]:
                continue
            for dx, dy in offsets:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and px[nx, ny]:
                    gp[x, y] = 255
                    break
    out = img.copy()
    out.paste(Image.new("RGBA", img.size, color), (0, 0), grown)
    out.alpha_composite(img)
    return out


def scale2(img):
    return img.resize((img.width * 2, img.height * 2), Image.NEAREST)


def save(img, name):
    scale2(img).save(os.path.join(OUT, name))
    print("  ->", name, scale2(img).size)


# --- Tung sprite --------------------------------------------------------------

def make_rock():
    """Da lon: khoi tron, sang tren - toi duoi, co vet nut."""
    im = new(30, 22)
    d = ImageDraw.Draw(im)
    # lop toi (nen) -> lop giua de lo van toi o day
    d.ellipse([1, 7, 28, 21], fill=STONE_D)
    d.ellipse([1, 4, 28, 18], fill=STONE_M)
    d.ellipse([4, 5, 19, 14], fill=STONE_L)
    d.ellipse([7, 6, 12, 10], fill=(194, 194, 202, 255))
    # vet nut
    d.line([17, 8, 21, 13, 19, 17], fill=STONE_D, width=1)
    d.line([8, 12, 11, 14], fill=STONE_D, width=1)
    return outline(im, diagonal=True)


def make_bush():
    """Bui cay co qua do."""
    im = new(30, 26)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 6, 28, 25], fill=G_DARK)
    d.ellipse([3, 2, 20, 17], fill=G_MID)
    d.ellipse([6, 4, 15, 12], fill=G_LIGHT)
    d.ellipse([17, 5, 27, 16], fill=G_MID)
    for bx, by in [(7, 15), (14, 18), (21, 13), (11, 10), (19, 19)]:
        d.ellipse([bx, by, bx + 3, by + 3], fill=BERRY)
        d.point((bx + 1, by + 1), fill=BERRY_D)
    return outline(im, diagonal=True)


def make_stump():
    im = new(24, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 5, 20, 15], fill=WOOD_M)
    d.rectangle([3, 11, 20, 15], fill=WOOD_D)
    d.rectangle([3, 5, 5, 14], fill=WOOD_L)
    d.ellipse([3, 1, 20, 9], fill=WOOD_L)
    d.ellipse([7, 3, 16, 7], fill=WOOD_M)
    d.ellipse([10, 4, 13, 6], fill=WOOD_L)
    return outline(im, diagonal=True)


def make_log():
    im = new(17, 11)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 3, 15, 9], fill=WOOD_M)
    d.rectangle([1, 7, 15, 9], fill=WOOD_D)
    d.rectangle([2, 4, 14, 4], fill=WOOD_L)
    d.ellipse([0, 2, 5, 10], fill=WOOD_L)
    d.ellipse([1, 4, 4, 8], fill=WOOD_M)
    return outline(im, diagonal=True)


def make_stone_item():
    im = new(13, 11)
    d = ImageDraw.Draw(im)
    d.polygon([(3, 1), (10, 2), (12, 7), (7, 10), (1, 7)], fill=STONE_M)
    d.polygon([(3, 2), (9, 3), (9, 6), (4, 6)], fill=STONE_L)
    d.polygon([(1, 7), (7, 10), (12, 7), (10, 9), (5, 10)], fill=STONE_D)
    return outline(im)


def make_berry_item():
    im = new(10, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 8, 9], fill=BERRY)
    d.ellipse([2, 2, 5, 5], fill=(232, 120, 128, 255))
    d.line([5, 1, 6, 0], fill=G_DEEP, width=1)
    return outline(im)


def make_axe():
    im = new(15, 20)
    d = ImageDraw.Draw(im)
    # can
    d.rectangle([7, 6, 8, 19], fill=WOOD_M)
    d.rectangle([7, 6, 7, 19], fill=WOOD_L)
    # dau riu: luoi ben phai, mong dan ra mep
    d.polygon([(2, 1), (9, 2), (13, 5), (13, 9), (9, 11), (2, 9)], fill=STONE_M)
    d.polygon([(2, 2), (9, 3), (12, 5), (12, 8), (9, 10), (2, 8)], fill=STONE_L)
    d.line([12, 5, 12, 8], fill=(214, 214, 222, 255), width=1)
    d.polygon([(2, 7), (9, 9), (9, 11), (2, 9)], fill=STONE_D)
    return outline(im, diagonal=True)


def make_torch():
    im = new(9, 21)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 6, 5, 20], fill=WOOD_M)
    d.rectangle([3, 6, 4, 20], fill=WOOD_L)
    d.ellipse([1, 0, 7, 8], fill=FLAME_O)
    d.ellipse([2, 1, 6, 6], fill=FLAME_Y)
    return outline(im, diagonal=True)


def make_campfire():
    """Vong da + cu go + lua (lua phai an vao dong cu go, khong lo lung)."""
    im = new(32, 30)
    d = ImageDraw.Draw(im)
    # vong da
    for cx, cy in [(4, 22), (9, 26), (16, 27), (23, 26), (28, 22), (29, 16), (3, 16)]:
        d.ellipse([cx - 3, cy - 2, cx + 3, cy + 2], fill=STONE_M)
        d.ellipse([cx - 2, cy - 2, cx + 1, cy], fill=STONE_L)
    # cu go xep cheo
    d.line([6, 24, 26, 17], fill=WOOD_D, width=3)
    d.line([6, 17, 26, 24], fill=WOOD_M, width=3)
    d.line([7, 23, 25, 17], fill=WOOD_L, width=1)
    d.line([7, 18, 25, 23], fill=WOOD_L, width=1)
    # lua an vao cu go
    d.polygon([(16, 1), (23, 14), (21, 23), (11, 23), (9, 14)], fill=FLAME_R)
    d.polygon([(16, 5), (21, 15), (19, 22), (13, 22), (11, 14)], fill=FLAME_O)
    d.polygon([(16, 11), (19, 17), (18, 22), (14, 22), (13, 17)], fill=FLAME_Y)
    return outline(im, diagonal=True)


def make_beacon():
    """Dong cu go + lua hieu lon (lua ngoi tren dinh dong cu go)."""
    im = new(32, 48)
    d = ImageDraw.Draw(im)
    # dong cu go
    d.polygon([(3, 47), (29, 47), (26, 33), (6, 33)], fill=WOOD_M)
    d.polygon([(6, 33), (26, 33), (24, 37), (8, 37)], fill=WOOD_L)
    d.line([10, 41, 22, 41], fill=WOOD_D, width=1)
    d.line([11, 45, 21, 45], fill=WOOD_D, width=1)
    d.line([12, 34, 20, 47], fill=WOOD_D, width=1)
    d.line([20, 34, 12, 47], fill=WOOD_D, width=1)
    # lua
    d.polygon([(16, 2), (25, 20), (22, 35), (10, 35), (7, 19)], fill=FLAME_R)
    d.polygon([(16, 7), (23, 21), (21, 34), (11, 34), (9, 19)], fill=FLAME_O)
    d.polygon([(16, 15), (20, 24), (19, 34), (13, 34), (12, 23)], fill=FLAME_Y)
    return outline(im, diagonal=True)


def make_spear():
    """Giáo đá: cán dài + mũi nhọn."""
    im = new(11, 24)
    d = ImageDraw.Draw(im)
    # cán
    d.rectangle([4, 7, 6, 23], fill=WOOD_M)
    d.rectangle([4, 7, 4, 23], fill=WOOD_L)
    # dây buộc
    d.rectangle([3, 8, 7, 9], fill=WOOD_D)
    d.rectangle([3, 11, 7, 12], fill=WOOD_D)
    # mũi giáo đá
    d.polygon([(5, 0), (8, 5), (7, 9), (3, 9), (2, 5)], fill=STONE_L)
    d.polygon([(5, 1), (7, 5), (6, 8), (4, 8), (3, 5)], fill=(198, 198, 206, 255))
    d.line([5, 1, 5, 8], fill=STONE_M, width=1)
    return outline(im, diagonal=True)


def make_shadow():
    """Bóng đêm: khối tối có tua, hai mắt đỏ."""
    im = new(24, 24)
    d = ImageDraw.Draw(im)
    dark = (34, 30, 48, 255)
    darker = (22, 19, 32, 255)
    # thân
    d.ellipse([3, 2, 21, 20], fill=dark)
    d.ellipse([5, 4, 16, 15], fill=(46, 41, 64, 255))
    # tua nhọn phía dưới
    d.polygon([(3, 14), (6, 24), (9, 16)], fill=darker)
    d.polygon([(8, 15), (12, 24), (16, 15)], fill=darker)
    d.polygon([(15, 14), (19, 23), (21, 13)], fill=darker)
    # mắt
    d.ellipse([8, 9, 11, 12], fill=(255, 106, 106, 255))
    d.ellipse([14, 9, 17, 12], fill=(255, 106, 106, 255))
    d.point((9, 10), fill=(255, 220, 220, 255))
    d.point((15, 10), fill=(255, 220, 220, 255))
    return outline(im, (0, 0, 0, 255), diagonal=True)


def make_wall():
    """Tường gỗ: cọc + ván ngang."""
    im = new(32, 28)
    d = ImageDraw.Draw(im)
    # ván ngang
    for i, y in enumerate(range(2, 26, 6)):
        shade = WOOD_L if i % 2 == 0 else WOOD_M
        d.rectangle([1, y, 30, y + 5], fill=shade)
        d.line([1, y + 5, 30, y + 5], fill=WOOD_D, width=1)
    # cọc dọc
    d.rectangle([0, 0, 4, 27], fill=WOOD_M)
    d.rectangle([27, 0, 31, 27], fill=WOOD_M)
    d.rectangle([0, 0, 1, 27], fill=WOOD_L)
    d.rectangle([27, 0, 28, 27], fill=WOOD_L)
    return outline(im, diagonal=True)


def make_farm_soil():
    """Luống đất đã xới: nền nâu sẫm, cục đất lốm đốm, rãnh ngắn đứt đoạn
    để không bị đọc nhầm thành ván gỗ."""
    im = new(32, 20)
    d = ImageDraw.Draw(im)
    SOIL_D = (74, 52, 34, 255)
    SOIL_M = (104, 74, 48, 255)
    SOIL_L = (134, 98, 64, 255)
    SOIL_X = (58, 40, 26, 255)

    # nền đất sẫm
    d.rectangle([1, 2, 30, 19], fill=SOIL_M)
    d.rectangle([2, 3, 29, 18], fill=SOIL_D)
    d.rectangle([1, 2, 30, 4], fill=SOIL_M)
    d.rectangle([1, 17, 30, 19], fill=(88, 62, 40, 255))

    # cục đất lốm đốm (cố định, không random)
    clumps = [
        (4, 6), (9, 5), (15, 7), (21, 6), (26, 8),
        (6, 11), (12, 12), (18, 10), (24, 13), (28, 11),
        (3, 15), (10, 16), (16, 15), (22, 16), (27, 15),
    ]
    for i, (cx, cy) in enumerate(clumps):
        c = SOIL_L if i % 3 == 0 else (SOIL_M if i % 3 == 1 else SOIL_X)
        d.point((cx, cy), fill=c)
        if i % 2 == 0:
            d.point((cx + 1, cy), fill=c)

    # rãnh luống: nét ngắn, đứt đoạn
    for row, y in enumerate((8, 12, 16)):
        x = 3 + row * 2
        while x < 27:
            d.line([x, y, min(x + 4, 27), y], fill=SOIL_X, width=1)
            x += 7

    return outline(im, diagonal=True)


def make_crop_sprout():
    """Mầm non: hai lá xanh vàng, thân mảnh — khác hẳn bụi quả rừng."""
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.line([8, 15, 8, 8], fill=(96, 132, 60, 255), width=1)
    d.ellipse([3, 6, 8, 10], fill=LEAF_M)
    d.ellipse([8, 5, 13, 9], fill=LEAF_L)
    d.ellipse([6, 3, 10, 7], fill=LEAF_M)
    return outline(im, diagonal=True)


def make_crop_ripe():
    """Cây trồng đã chín: thân đứng, lá xanh vàng, củ nhô lên khỏi mặt đất.
    Cố tình KHÔNG dùng quả đỏ để không bị nhầm với bụi quả mọc hoang."""
    im = new(20, 26)
    d = ImageDraw.Draw(im)
    # củ nhô lên khỏi mặt đất
    d.ellipse([5, 20, 14, 25], fill=(150, 106, 62, 255))
    d.ellipse([6, 21, 12, 24], fill=(206, 160, 100, 255))
    # thân
    d.rectangle([9, 8, 10, 21], fill=(112, 86, 52, 255))
    d.rectangle([9, 8, 9, 21], fill=(140, 110, 68, 255))
    # lá toả
    d.ellipse([1, 4, 10, 13], fill=LEAF_M)
    d.ellipse([9, 2, 18, 11], fill=LEAF_L)
    d.ellipse([4, 9, 13, 17], fill=LEAF_D)
    d.ellipse([12, 10, 19, 17], fill=LEAF_M)
    d.ellipse([5, 5, 9, 9], fill=LEAF_L)
    return outline(im, diagonal=True)


def make_crop_item():
    """Cu mi: cu thuon nam ngang, vo nâu nhat, la xanh nho o dau."""
    im = new(16, 13)
    d = ImageDraw.Draw(im)
    # than cu
    d.ellipse([1, 3, 14, 11], fill=(178, 130, 76, 255))
    d.ellipse([2, 4, 12, 9], fill=(214, 168, 106, 255))
    # van vo
    d.line([4, 6, 6, 5], fill=(156, 112, 64, 255), width=1)
    d.line([7, 9, 10, 8], fill=(156, 112, 64, 255), width=1)
    d.line([9, 5, 11, 6], fill=(156, 112, 64, 255), width=1)
    # la
    d.polygon([(11, 4), (14, 0), (15, 2), (13, 4)], fill=G_MID)
    d.polygon([(12, 3), (13, 1), (14, 1), (13, 3)], fill=G_LIGHT)
    return outline(im)


def make_fowl():
    """Gà rừng: thân tròn nâu vàng, đầu nhỏ, mào đỏ, chân vàng."""
    im = new(16, 17)
    d = ImageDraw.Draw(im)
    BODY_L = (228, 210, 170, 255)
    BODY_M = (198, 176, 134, 255)
    BODY_D = (158, 136, 98, 255)
    COMB = (206, 62, 74, 255)
    BEAK = (240, 176, 64, 255)
    # đuôi dựng
    d.polygon([(13, 4), (15, 1), (15, 8), (13, 9)], fill=BODY_D)
    # thân
    d.ellipse([3, 5, 14, 14], fill=BODY_M)
    d.ellipse([4, 6, 12, 12], fill=BODY_L)
    # cánh
    d.ellipse([6, 8, 11, 12], fill=BODY_D)
    # đầu
    d.ellipse([2, 2, 8, 9], fill=BODY_L)
    # mào
    d.rectangle([3, 0, 4, 2], fill=COMB)
    d.rectangle([5, 0, 6, 2], fill=COMB)
    # mỏ
    d.polygon([(1, 5), (3, 5), (2, 7)], fill=BEAK)
    # mắt
    d.point((5, 5), fill=BLACK)
    # chân
    d.line([6, 14, 6, 16], fill=BEAK, width=1)
    d.line([9, 14, 9, 16], fill=BEAK, width=1)
    return outline(im, diagonal=True)


def make_goat():
    """Dê núi: lông trắng xám, sừng ngắn, chân dài có móng sẫm."""
    im = new(20, 19)
    d = ImageDraw.Draw(im)
    HIDE_L = (234, 230, 218, 255)
    HIDE_M = (202, 196, 182, 255)
    HIDE_D = (162, 154, 140, 255)
    HORN = (122, 106, 82, 255)
    HOOF = (74, 62, 52, 255)
    # thân
    d.ellipse([4, 6, 17, 15], fill=HIDE_M)
    d.ellipse([5, 7, 15, 13], fill=HIDE_L)
    # đuôi
    d.rectangle([17, 7, 18, 9], fill=HIDE_D)
    # cổ
    d.rectangle([3, 5, 6, 10], fill=HIDE_M)
    # đầu
    d.ellipse([0, 3, 6, 9], fill=HIDE_L)
    # sừng
    d.line([2, 3, 1, 0], fill=HORN, width=1)
    d.line([5, 3, 6, 0], fill=HORN, width=1)
    # mắt + mõm
    d.point((2, 6), fill=BLACK)
    d.point((0, 7), fill=HIDE_D)
    # chân
    for lx in (5, 8, 13, 16):
        d.rectangle([lx, 14, lx + 1, 16], fill=HIDE_M)
        d.point((lx, 17), fill=HOOF)
    return outline(im, diagonal=True)


def make_egg():
    im = new(9, 11)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 7, 10], fill=(248, 242, 226, 255))
    d.ellipse([2, 2, 5, 6], fill=(255, 255, 250, 255))
    d.point((5, 7), fill=(212, 202, 182, 255))
    return outline(im)


def make_milk():
    """Hũ sữa bằng đất nung, miệng trắng."""
    im = new(10, 12)
    d = ImageDraw.Draw(im)
    CLAY = (198, 180, 154, 255)
    CLAY_D = (156, 138, 114, 255)
    d.rectangle([2, 4, 7, 11], fill=CLAY)
    d.rectangle([1, 2, 8, 4], fill=CLAY_D)
    d.rectangle([3, 3, 6, 3], fill=(250, 248, 240, 255))
    d.rectangle([3, 6, 6, 9], fill=CLAY_D)
    return outline(im)


def make_trough():
    """Máng ăn: khung gỗ thấp, cỏ khô ở trong."""
    im = new(32, 18)
    d = ImageDraw.Draw(im)
    HAY = (200, 174, 98, 255)
    HAY_D = (162, 138, 74, 255)
    # lòng máng
    d.rectangle([1, 5, 30, 16], fill=WOOD_D)
    d.rectangle([3, 7, 28, 14], fill=(58, 42, 30, 255))
    # cỏ khô
    for i, x in enumerate(range(4, 28, 3)):
        y = 8 + (i % 2)
        d.line([x, y, x + 2, y + 2], fill=HAY, width=1)
        d.line([x + 1, y + 3, x + 3, y + 4], fill=HAY_D, width=1)
    # thành gỗ
    d.rectangle([0, 4, 31, 6], fill=WOOD_M)
    d.rectangle([0, 14, 31, 17], fill=WOOD_M)
    d.rectangle([0, 4, 2, 17], fill=WOOD_L)
    d.rectangle([29, 4, 31, 17], fill=WOOD_L)
    return outline(im, diagonal=True)


def make_seed():
    im = new(7, 7)
    d = ImageDraw.Draw(im)
    for cx, cy in [(1, 2), (3, 1), (2, 4), (4, 3)]:
        d.ellipse([cx, cy, cx + 2, cy + 2], fill=(150, 112, 66, 255))
        d.point((cx, cy), fill=(186, 146, 96, 255))
    return outline(im)


def make_water():
    """4 biến thể tile nước 64x64 xếp 2x2 -> 128x128, lát được liền mạch."""
    import math

    T = 64
    shades = [
        (32, 84, 128, 255),
        (40, 100, 148, 255),
        (50, 118, 168, 255),
        (74, 146, 194, 255),
    ]
    sheet = Image.new("RGBA", (T * 2, T * 2), shades[0])
    for vy in range(2):
        for vx in range(2):
            off = (vx * 0.5 + vy * 0.25)
            tile = Image.new("RGBA", (T, T))
            px = tile.load()
            for y in range(T):
                for x in range(T):
                    # hàm tuần hoàn theo chu kỳ 64 -> không có đường nối
                    wave = math.sin(2 * math.pi * (x / T) * 2.0 + off * 6.28)
                    wave += 0.6 * math.sin(2 * math.pi * (y / T) * 3.0 - off * 3.14)
                    wave += 0.3 * math.sin(2 * math.pi * ((x + y) / T) * 4.0)
                    if wave > 1.35:
                        idx = 3
                    elif wave > 0.55:
                        idx = 2
                    elif wave > -0.35:
                        idx = 1
                    else:
                        idx = 0
                    px[x, y] = shades[idx]
            sheet.paste(tile, (vx * T, vy * T))
    sheet.save(os.path.join(OUT, "water.png"))
    print("  -> water.png", sheet.size)


def make_light():
    """Texture radial cho PointLight2D (khong outline, smooth)."""
    size = 256
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    c = size / 2.0
    for y in range(size):
        for x in range(size):
            dx, dy = (x - c) / c, (y - c) / c
            dist = (dx * dx + dy * dy) ** 0.5
            if dist >= 1.0:
                continue
            # falloff muot: sang manh o tam, tat dan ra ria
            v = (1.0 - dist) ** 2.2
            a = int(255 * v)
            if a > 0:
                px[x, y] = (255, 244, 214, a)
    im.save(os.path.join(OUT, "light_soft.png"))
    print("  -> light_soft.png", im.size)


if __name__ == "__main__":
    if not os.path.isdir(OUT):
        raise SystemExit("Khong tim thay thu muc assets: " + OUT)
    print("Dang sinh sprite...")
    save(make_rock(), "rock.png")
    save(make_bush(), "berry_bush.png")
    save(make_stump(), "stump.png")
    save(make_log(), "item_log.png")
    save(make_stone_item(), "item_stone.png")
    save(make_berry_item(), "item_berry.png")
    save(make_axe(), "item_axe.png")
    save(make_torch(), "item_torch.png")
    save(make_spear(), "item_spear.png")
    save(make_shadow(), "enemy_shadow.png")
    save(make_wall(), "wall.png")
    save(make_farm_soil(), "farm_soil.png")
    save(make_crop_sprout(), "crop_sprout.png")
    save(make_crop_ripe(), "crop_ripe.png")
    save(make_seed(), "item_seed.png")
    save(make_crop_item(), "item_crop.png")
    save(make_fowl(), "fowl.png")
    save(make_goat(), "goat.png")
    save(make_egg(), "item_egg.png")
    save(make_milk(), "item_milk.png")
    save(make_trough(), "trough.png")
    make_water()
    save(make_campfire(), "campfire.png")
    save(make_beacon(), "beacon.png")
    make_light()
    print("Xong.")
