# -*- coding: utf-8 -*-
"""HUD 条贴图 + 电/毒状态图标入库（2026-11-26 交付包）。

来源：美术资源/新美术全量_2026-11-25/其他/ui_icons_all_45/{hud, status_icons}
产物：
- assets/sucai/hud/ji_e_{kong,tian}.png    饥饿条（黄）空槽/填充，对应 JiETiao
- assets/sucai/hud/chuan_{kong,tian}.png   船血条（红）空槽/填充，对应 BossTiao
- assets/sucai/hud/xue_ti_{kong,tian}.png  血/体型条（红）空槽/填充，对应头顶体型血条
- assets/sucai/zhuang_tai/{dian_ma,du_yun}.png  电麻/毒晕状态图标（64×64，玩家 HUD + 头顶共用）
- 双画风：assets/sucai_classic/ 同名同图（HuaZhi 扫描约定）

拆层方法：按条形内「填充色」的 HSV 掩码取包围盒 = 轨道矩形（扩张 2.5% 覆盖倒角），
kong = 原图轨道矩形内 RGB×0.28（暗化做空槽），tian = 原图。运行时 TextureProgressBar
under=kong / progress=tian（FILL_LEFT 裁剪），左亮右暗 = 当前血量比例。
用法：python -I tools/chuli_hud_zhuangtai_2026_11_26.py   （幂等可重跑）
"""

from __future__ import annotations

import io
import sys
from pathlib import Path

import numpy as np
from PIL import Image

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

GEN = Path(__file__).resolve().parents[1]
YUAN = GEN / "美术资源" / "新美术全量_2026-11-25" / "其他" / "ui_icons_all_45"
SUCAI = GEN / "assets" / "sucai"
JINGDIAN = GEN / "assets" / "sucai_classic"
ALPHA_BBOX = 8
HUD_CHU = 760          # hud 条输出宽（显示 300~360px，760 源足够清晰且省显存）
ZHUANG_TAI_SIZE = 64   # 状态图标出图尺寸

# 条名 → (源文件, 输出前缀, 填充色 HSV 条件)；条件里 HH/SS/VV 为 0~255 的 PIL HSV 分量
HUD_ITEMS = [
    ("hud_01_hunger_bar_yellow.png", "ji_e",
     lambda H, S, V: (H >= 5) & (H <= 80) & (V > 128)),
    ("hud_02_health_size_bar_red.png", "xue_ti",
     lambda H, S, V: ((H >= 230) | (H <= 18)) & (S > 100) & (V > 76)),
    ("hud_03_boss_boat_bar_red.png", "chuan",
     lambda H, S, V: ((H >= 232) | (H <= 14)) & (S > 120) & (V > 128)),
]
ZHUANG_TAI = {"dian_ma": "status_01_dian_ma_huang.png", "du_yun": "status_02_du_yun_lv.png"}
# 船四招图鉴卡图（2026-11-26 boss_skill_cards_1024 交付）
BOSS_KA = ["shen_zha_dan", "chuan_mao", "tan_zhao", "yu_cha"]
BOSS_KA_SIZE = 512


def load_rgba(p: Path) -> np.ndarray:
    return np.asarray(Image.open(p).convert("RGBA")).copy()


def resize_rgba(rgba: np.ndarray, size: tuple[int, int]) -> np.ndarray:
    """预乘 alpha 的 LANCZOS 缩放。"""
    f = rgba.astype(np.float32)
    a = f[..., 3:4] / 255.0
    pre = f.copy()
    pre[..., :3] *= a
    im = Image.fromarray(pre.round().clip(0, 255).astype(np.uint8), "RGBA")
    im = im.resize(size, Image.LANCZOS)
    arr = np.asarray(im).astype(np.float32)
    a2 = arr[..., 3:4] / 255.0
    rgb = np.clip(arr[..., :3] / np.maximum(a2, 1.0 / 255.0), 0.0, 255.0)
    return np.dstack([rgb, arr[..., 3]]).round().clip(0, 255).astype(np.uint8)


def save_png(rgba: np.ndarray, path: Path, same: Path) -> None:
    out = rgba.copy()
    out[..., 3][out[..., 3] <= ALPHA_BBOX] = 0
    buf = io.BytesIO()
    Image.fromarray(out, "RGBA").save(buf, format="PNG", optimize=True, compress_level=9)
    data = buf.getvalue()
    path.parent.mkdir(parents=True, exist_ok=True)
    same.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    same.write_bytes(data)


def chai_tiao(png: Path, qian_zhui: str, tiao_jian) -> None:
    """拆一条：按最长连续列段定位轨道（避开左侧图标），输出 kong/tian。"""
    rgba = load_rgba(png)
    hsv = np.asarray(Image.fromarray(rgba[..., :3], "RGB").convert("HSV")).astype(np.int16)
    H, S, V = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    al = rgba[..., 3] > ALPHA_BBOX
    ys, xs = np.where(al)
    cx0, cx1, cy0, cy1 = xs.min(), xs.max(), ys.min(), ys.max()
    yong = tiao_jian(H, S, V) & al
    assert yong.any(), f"{png.name}: 找不到填充色"
    # 列计数 → 最长连续列段 = 轨道（左侧图标是短段，会被自然排除）
    lie = yong.sum(axis=0)
    thr = max(3, int(lie.max() * 0.25))
    zui_chang, x0, x1 = 0, cx0, cx1
    i = 0
    while i < lie.size:
        if lie[i] >= thr:
            j = i
            while j + 1 < lie.size and lie[j + 1] >= thr:
                j += 1
            if j - i + 1 > zui_chang:
                zui_chang, x0, x1 = j - i + 1, i, j
            i = j + 1
        else:
            i += 1
    # 轨道行范围：只在轨道列段内统计
    hang = yong[:, x0:x1 + 1].sum(axis=1)
    yy = np.where(hang >= max(2, int((x1 - x0 + 1) * 0.25)))[0]
    y0, y1 = int(yy.min()), int(yy.max())
    # 轨道矩形：+2.5% 高度扩张（覆盖倒角/内阴影），夹回内容框
    kuo = max(1, int(round((cy1 - cy0 + 1) * 0.025)))
    x0, x1 = max(cx0, x0 - kuo), min(cx1, x1 + kuo)
    y0, y1 = max(cy0, y0 - kuo), min(cy1, y1 + kuo)
    kong = rgba.copy()
    kong[y0:y1 + 1, x0:x1 + 1, :3] = (kong[y0:y1 + 1, x0:x1 + 1, :3].astype(np.float32) * 0.28
                                      ).round().clip(0, 255).astype(np.uint8)
    gao = max(1, round(HUD_CHU * (cy1 - cy0 + 1) / (cx1 - cx0 + 1)))
    def cut(img: np.ndarray) -> np.ndarray:
        return resize_rgba(img[cy0:cy1 + 1, cx0:cx1 + 1], (HUD_CHU, gao))
    kong_s, tian_s = cut(kong), cut(rgba)
    save_png(kong_s, SUCAI / "hud" / f"{qian_zhui}_kong.png",
             JINGDIAN / "hud" / f"{qian_zhui}_kong.png")
    save_png(tian_s, SUCAI / "hud" / f"{qian_zhui}_tian.png",
             JINGDIAN / "hud" / f"{qian_zhui}_tian.png")
    print(f"  {png.name}: 轨道 ({x0},{y0})-({x1},{y1}) → {HUD_CHU}x{gao}")
    return kong_s, tian_s


def main() -> None:
    yulan = []
    print("== 1) 三条 HUD 拆层 ==")
    for wen, qian_zhui, tiao_jian in HUD_ITEMS:
        kong_s, tian_s = chai_tiao(YUAN / "hud" / wen, qian_zhui, tiao_jian)
        # 50% 合成预览：左半 tian 覆盖 kong
        gao, kuan = kong_s.shape[:2]
        he = kong_s.copy()
        ban = kuan // 2
        he[:, :ban] = tian_s[:, :ban]
        yulan.append((qian_zhui, kong_s, tian_s, he))
    print("== 2) 状态图标 ==")
    for ming, wen in ZHUANG_TAI.items():
        im = Image.open(YUAN / "status_icons" / wen).convert("RGBA")
        small = resize_rgba(np.asarray(im), (ZHUANG_TAI_SIZE, ZHUANG_TAI_SIZE))
        save_png(small, SUCAI / "zhuang_tai" / f"{ming}.png",
                 JINGDIAN / "zhuang_tai" / f"{ming}.png")
        print(f"  {wen} → {ming}.png {ZHUANG_TAI_SIZE}×{ZHUANG_TAI_SIZE}")
    print("== 3) Boss 技能卡图（船四招 1024→512）==")
    boss_dir = YUAN.parent / "boss_skill_cards"
    for ming in BOSS_KA:
        im = Image.open(boss_dir / f"{ming}.png").convert("RGBA")
        assert im.size == (1024, 1024), f"{ming}: 源应 1024×1024，实际 {im.size}"
        small = resize_rgba(np.asarray(im), (BOSS_KA_SIZE, BOSS_KA_SIZE))
        save_png(small, SUCAI / "chuan_ka" / f"{ming}.png",
                 JINGDIAN / "chuan_ka" / f"{ming}.png")
        print(f"  {ming}.png → {BOSS_KA_SIZE}×{BOSS_KA_SIZE}")
    # 预览拼板
    from PIL import ImageDraw
    rows = []
    for qian_zhui, kong_s, tian_s, he in yulan:
        row = Image.new("RGBA", (HUD_CHU * 3 + 40, kong_s.shape[0] + 24), (26, 30, 40, 255))
        row.alpha_composite(Image.fromarray(kong_s), (0, 20))
        row.alpha_composite(Image.fromarray(tian_s), (HUD_CHU + 20, 20))
        row.alpha_composite(Image.fromarray(he), (2 * HUD_CHU + 40, 20))
        d = ImageDraw.Draw(row)
        d.text((2, 2), f"{qian_zhui}  kong | tian | 50%", fill=(255, 255, 120, 255))
        rows.append(row)
    gao = sum(r.size[1] for r in rows) + 10 * len(rows)
    sheet = Image.new("RGBA", (max(r.size[0] for r in rows), gao), (16, 18, 24, 255))
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y))
        y += r.size[1] + 10
    sheet.convert("RGB").save(
        Path(r"C:\Users\苏\Documents\deepseek-harness\default-workspace") / "hud_chai_tiao_yulan.png")
    print("\n拆层与图标完成；预览：hud_chai_tiao_yulan.png（kong | tian | 50% 合成）")


if __name__ == "__main__":
    main()
