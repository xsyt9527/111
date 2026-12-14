# -*- coding: utf-8 -*-
"""批次 16 航母两招 v2 图集生成：chuan_ji_zai_ji（舰载机俯冲）/ chuan_sheng_na（声呐爆波）。
仿 chuan_yu_cha 的 pixelfx JSON 格式：横向帧图集 + meta.pixelfx 元数据。
运行：python tools/shengcheng_hangmu_texiao.py（在工程根 D:\\新游戏001 下）"""
import json
import math
import os
import struct
import zlib

ZI_YUAN = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "texiao_pixel", "v2")


def write_png(path, w, h, px):
    """px[y][x] = (r,g,b,a)。手写 PNG 编码，不依赖 PIL。"""
    raw = b""
    for y in range(h):
        row = b"\x00"
        for x in range(w):
            r, g, b, a = px[y][x]
            row += struct.pack("BBBB", r, g, b, a)
        raw += row

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def put(px, x, y, c, a=255):
    if 0 <= y < len(px) and 0 <= x < len(px[0]):
        r0, g0, b0, a0 = px[y][x]
        if a0:
            # 简单叠加：新色优先，保留不透明
            return
        px[y][x] = (c[0], c[1], c[2], a)


def line(px, x0, y0, x1, y1, c, a=255):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        t = i / steps
        put(px, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c, a)


def rect(px, x0, y0, x1, y1, c, a=255):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            put(px, x, y, c, a)


def ring(px, cx, cy, r, c, a=255, kuan=1):
    n = max(24, int(r * 6))
    for i in range(n):
        t = 2 * math.pi * i / n
        for dx in range(kuan):
            put(px, round(cx + (r + dx) * math.cos(t)), round(cy + (r + dx) * math.sin(t)), c, a)


ZI = (184, 140, 255)   # 电磁紫（航母主题）
ZI_LIANG = (217, 196, 255)
BAI = (240, 236, 255)
HUO = (255, 196, 88)
LV = (115, 255, 199)   # 声呐绿
LV_DAN = (180, 255, 226)


def gen_ji_zai_ji():
    """舰载机俯冲：6 帧 96×64，机影向右掠过 + 扫射弹雨 + 尾焰音爆。"""
    W, H, N = 96, 64, 6
    cols = N
    px_all = [[[(0, 0, 0, 0)] * (W * cols) for _ in range(H)]]
    atlas = [[(0, 0, 0, 0)] * (W * cols) for _ in range(H)]
    for f in range(N):
        p = f / (N - 1)
        ox = f * W
        cx, cy = 34 + int(p * 26), 26  # 机影从左向右推进、微降
        # 机身：尖头 + 深色剪影
        for dx in range(-26, 35):
            t = (dx + 26) / 61
            ban = max(1, int(6 * (1.0 - t) + 2))  # 头尖尾宽
            for dy in range(-ban, ban + 1):
                put(atlas, ox + cx + dx, cy + dy, (30, 36, 56))
        # 座舱盖 + 翼面横条
        rect(atlas, ox + cx + 8, cy - 2, ox + cx + 16, cy - 1, ZI_LIANG)
        rect(atlas, ox + cx - 12, cy - 13, ox + cx - 2, cy - 11, (30, 36, 56))
        rect(atlas, ox + cx - 12, cy + 11, ox + cx - 2, cy + 13, (30, 36, 56))
        # 垂尾
        for dy in range(-8, 0):
            put(atlas, ox + cx - 24, cy + dy, (30, 36, 56))
            put(atlas, ox + cx - 20, cy + dy, (30, 36, 56))
        # 尾焰（闪烁）
        hu = HUO if f % 2 == 0 else ZI_LIANG
        line(atlas, ox + cx - 27, cy, ox + cx - 27 - (7 + f * 2), cy, hu)
        # 音爆圈（推进淡出）
        ring(atlas, ox + cx - 34, cy, 4 + f * 3, ZI, max(40, 140 - f * 24))
        # 扫射弹雨：机腹斜下弹道（随帧下移）
        for i in range(4):
            bx = cx - 10 + i * 14
            by = cy + 16 + ((f * 5 + i * 9) % 22)
            line(atlas, ox + bx, by, ox + bx - 3, by + 6, (255, 235, 140))
    frames = []
    for f in range(N):
        frames.append({
            "filename": "chuan_ji_zai_ji %d" % f,
            "frame": {"x": f * W, "y": 0, "w": W, "h": H},
            "rotated": False, "trimmed": False,
            "spriteSourceSize": {"x": 0, "y": 0, "w": W, "h": H},
            "sourceSize": {"w": W, "h": H},
            "duration": 67,
        })
    meta = {
        "app": "https://github.com/patch-gg/pixelfx", "version": "1",
        "image": "texiao_chuan_ji_zai_ji.png", "format": "RGBA8888",
        "size": {"w": W * cols, "h": H}, "scale": "1",
        "frameTags": [{"name": "bao", "from": 0, "to": N - 1, "direction": "forward"}],
        "pixelfx": {"id": "aviation/carrier_dive", "name": "chuan_ji_zai_ji", "fps": 15, "loop": False,
                    "frames": N, "frameSize": [W, H], "pivot": [W / 2, H / 2], "columns": cols,
                    "visible": [80, 40], "fit": "native", "lifetime": 0.0, "blend": "normal",
                    "zIndex": 5, "anchorMode": "center"},
    }
    d = os.path.join(ZI_YUAN, "chuan_ji_zai_ji")
    os.makedirs(d, exist_ok=True)
    write_png(os.path.join(d, "texiao_chuan_ji_zai_ji.png"), W * cols, H, atlas)
    with open(os.path.join(d, "texiao_chuan_ji_zai_ji.json"), "w", encoding="utf-8") as fh:
        json.dump({"frames": frames, "meta": meta}, fh, ensure_ascii=False, indent=1)
    print("chuan_ji_zai_ji 完成：%d 帧 %dx%d" % (N, W, H))


def gen_sheng_na():
    """声呐爆波：8 帧 96×96，三圈声呐环扩散 + 刻度短线 + 中心脉冲，末段淡出。"""
    W, H, N = 96, 96, 8
    cols = N
    atlas = [[(0, 0, 0, 0)] * (W * cols) for _ in range(H)]
    for f in range(N):
        p = f / (N - 1)
        r = 6 + p * 38
        dan = int(255 * min(1.0, 1.6 - p)) if p > 0.62 else 255
        ox = f * W
        cx = cy = W // 2
        ring(atlas, ox + cx, cy, int(r), LV, dan, kuan=2)
        ring(atlas, ox + cx, cy, int(r * 0.62), LV, max(24, int(dan * 0.7)))
        ring(atlas, ox + cx, cy, max(2, int(r * 0.3)), LV_DAN, max(24, int(dan * 0.8)))
        for i in range(6):
            ang = 2 * math.pi * i / 6 + p * 0.9
            x0 = cx + r * math.cos(ang)
            y0 = cy + r * math.sin(ang)
            x1 = cx + (r + 5) * math.cos(ang)
            y1 = cy + (r + 5) * math.sin(ang)
            line(atlas, ox + round(x0), round(y0), ox + round(x1), round(y1), LV_DAN, max(40, int(dan * 0.85)))
        put(atlas, ox + cx, cy, LV_DAN, dan)
        put(atlas, ox + cx - 1, cy, LV_DAN, dan)
        put(atlas, ox + cx + 1, cy, LV_DAN, dan)
        put(atlas, ox + cx, cy - 1, LV_DAN, dan)
        put(atlas, ox + cx, cy + 1, LV_DAN, dan)
    frames = []
    for f in range(N):
        frames.append({
            "filename": "chuan_sheng_na %d" % f,
            "frame": {"x": f * W, "y": 0, "w": W, "h": H},
            "rotated": False, "trimmed": False,
            "spriteSourceSize": {"x": 0, "y": 0, "w": W, "h": H},
            "sourceSize": {"w": W, "h": H},
            "duration": 67,
        })
    meta = {
        "app": "https://github.com/patch-gg/pixelfx", "version": "1",
        "image": "texiao_chuan_sheng_na.png", "format": "RGBA8888",
        "size": {"w": W * cols, "h": H}, "scale": "1",
        "frameTags": [{"name": "bao", "from": 0, "to": N - 1, "direction": "forward"}],
        "pixelfx": {"id": "sonar/pulse_burst", "name": "chuan_sheng_na", "fps": 15, "loop": False,
                    "frames": N, "frameSize": [W, H], "pivot": [W / 2, H / 2], "columns": cols,
                    "visible": [84, 84], "fit": "native", "lifetime": 0.0, "blend": "normal",
                    "zIndex": 5, "anchorMode": "center"},
    }
    d = os.path.join(ZI_YUAN, "chuan_sheng_na")
    os.makedirs(d, exist_ok=True)
    write_png(os.path.join(d, "texiao_chuan_sheng_na.png"), W * cols, H, atlas)
    with open(os.path.join(d, "texiao_chuan_sheng_na.json"), "w", encoding="utf-8") as fh:
        json.dump({"frames": frames, "meta": meta}, fh, ensure_ascii=False, indent=1)
    print("chuan_sheng_na 完成：%d 帧 %dx%d" % (N, W, H))


if __name__ == "__main__":
    gen_ji_zai_ji()
    gen_sheng_na()
