"""HOOKPOD 앱 아이콘 생성 스크립트 (PIL). 실행: python3 make_icons.py"""
from PIL import Image, ImageDraw
import os

HERE = os.path.dirname(os.path.abspath(__file__))
S = 1024          # 기준 좌표계
SS = 4            # 슈퍼샘플 배율
BIG = S * SS

C1 = (124, 92, 255)   # #7C5CFF
C2 = (59, 31, 176)    # #3B1FB0


def gradient(size):
    """좌상단 → 우하단 대각선 그라디언트."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = (
                round(C1[0] + (C2[0] - C1[0]) * t),
                round(C1[1] + (C2[1] - C1[1]) * t),
                round(C1[2] + (C2[2] - C1[2]) * t),
            )
    return img


def hook_layer(size, scale=1.0, dy=0):
    """흰색 낚싯바늘 마크 (RGBA)."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    k = size / S * scale
    cx = size / 2

    def P(x, y):
        return (cx + (x - S / 2) * k, size / 2 + (y - S / 2 + dy) * k)

    w = round(62 * k)
    ring_c = P(536, 286)
    head_r = 84 * k
    # 바늘 귀(고리)
    d.ellipse(
        [ring_c[0] - head_r, ring_c[1] - head_r, ring_c[0] + head_r, ring_c[1] + head_r],
        outline=(255, 255, 255, 255), width=w,
    )
    # 축 → 아래 갈고리 곡선 → 바늘 끝을 한 획으로 (이음매 없이)
    import math
    path = [P(536, 366), P(536, 636)]
    for a in range(0, 181, 3):
        rad = math.radians(a)
        path.append(P(428 + 108 * math.cos(rad), 636 + 108 * math.sin(rad)))
    path.append(P(320, 492))
    d.line(path, fill=(255, 255, 255, 255), width=w, joint="curve")
    # 둥근 캡
    for pt in (path[0], path[-1]):
        r = w / 2
        d.ellipse([pt[0] - r, pt[1] - r, pt[0] + r, pt[1] + r], fill=(255, 255, 255, 255))
    return layer


def build(rounded=True, radius_ratio=0.225, mark_scale=1.0, mark_dy=39):
    base = gradient(BIG)
    mark = hook_layer(BIG, mark_scale, mark_dy)
    base = Image.alpha_composite(base.convert("RGBA"), mark)
    if rounded:
        mask = Image.new("L", (BIG, BIG), 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            [0, 0, BIG - 1, BIG - 1], radius=round(BIG * radius_ratio), fill=255
        )
        base.putalpha(mask)
    return base


def save(img, name, px):
    img.resize((px, px), Image.LANCZOS).save(os.path.join(HERE, name), optimize=True)
    print("wrote", name, px)


app = build(rounded=True)
save(app, "icon-192.png", 192)
save(app, "icon-512.png", 512)
save(app, "favicon-32.png", 32)

# iOS 홈화면 아이콘: 투명/둥근 모서리 없이 꽉 찬 정사각형
save(build(rounded=False), "apple-touch-icon-180.png", 180)

# maskable: 안전 영역(중앙 80%) 안에 마크가 들어가도록 축소
save(build(rounded=False, mark_scale=0.72, mark_dy=30), "icon-maskable-512.png", 512)
