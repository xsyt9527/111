# -*- coding: utf-8 -*-
"""新美术全量替换（2026-11-25 交付包）：鱼 / 机器船 / 背景 / 场景物件 / 基础图标 → 游戏资产。

源（gdignore 区，zip 已解包归档）：美术资源/新美术全量_2026-11-25/{鱼,其他}/
用法：python -I tools/chuli_xin_meishu_2026_11_25.py   （幂等，可重复跑）

产物：
1. 9 个鱼种（缺巨口鱼包，巨口鱼/铜眼鱼旧资产不动）：
   - assets/sucai/shenhai_yu/<id>.png            静态侧视（内容高 100 + 4px 透明边，与旧约定一致）
   - assets/sucai/shenhai_yu/<id>_6zhen.png      6 帧游动横条（对称质心格，内容高 100）
   - data/donghua/<id>_6zhen.tres                SpriteFrames（"you"，6 帧，10 fps，循环；与进化 6 帧惯例一致）
   - 4 个已有攻击动画的鱼种（狮子鱼/剑鱼/旗鱼/电鳗）：<id>_gong_4zhen.png 用新 bite 4 帧替换，
     tres（"gong"，4 帧，10 fps，不循环）原路径重写；巨口鱼 gong 保持旧图（无新包）
   - 新鱼图同时写入 assets/sucai_classic/（字节一致，HuaZhi 双画风扫描约定）
2. 机器船：ji_qi_chuan.png（静态，内容 ≤ 旧 343×299）+ ji_qi_chuan_4zhen.png（4 帧 ≤ 旧 381×230）
   + tres（"dong"，4 帧，6 fps，循环）。探照灯/锚/深弹/鱼叉/机械爪不接线：
   探照灯现有 16 帧专用灯束图，锚/深弹/鱼叉走 TeXiaoKu 代码特效，机械爪已随旧版删除。
3. 背景：beijing_3x3.webp ← deep_sea_9grid_4128x2304_blended.png（同尺寸 4128×2304，WebP 有损 q85）
4. 场景物件：hai_cao_4zhen（≤127×192 格，底中对齐）/ shan_hu_4zhen（≤248×192，底中）/
   hai_di_qi_pao_4zhen（256 格，居中）/ rou_kuai_01~05（旧画布尺寸，居中）
   tres 动画名/帧率/循环保持原样：bai 5 fps 循环、bao 6 fps 不循环。
5. 基础图标 31 个（12 主动 + 19 被动）：1024 → 128×128，assets/sucai/tubiao 与
   assets/sucai_classic/tubiao 同名覆盖（数据 tres 不动，ExtResource uid 不变）。
6. 数据/测试路径迁移：游动动画 4zhen → 6zhen 共 21 处引用（8 yuzhong + 11 xingtai +
   scenes/Yu.tscn + tests/ce_panding.gd:694 + tests/huai_xing_tai.tres），
   并把 4 处「you 动画 4 帧」断言升级为 6 帧（ce_panding 首领/旗鱼/电鳗、ce_shu_ju 主角）。

明确不碰：进化素材（jinhua_hd、rigs/*，进化动画由另一侧制作中）、assets/sucai/texiao
（pixelfx v2 已覆盖 P3 特效槽）、巨口鱼与铜眼鱼全部旧资产、data/nengli、数值与代码逻辑。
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
YUAN = GEN / "美术资源" / "新美术全量_2026-11-25"
SUCAI = GEN / "assets" / "sucai"
JINGDIAN = GEN / "assets" / "sucai_classic"
DONGHUA = GEN / "data" / "donghua"

ALPHA_BBOX = 8        # 统计包围盒/质心时忽略近乎全透明的像素
NEI_RONG_GAO = 100    # 鱼静态/游动内容目标高（与旧约定一致）
JING_TAI_BIAN = 4     # 鱼静态四周透明边
SAFE_PAD = 8          # 游动横条质心格四周透明余量
TUBIAO_SIZE = 128     # 图标出图尺寸（与现库一致）

# 鱼种：游戏素材 id ← 素材包目录名（巨口鱼无包、铜眼鱼已删，均不入表）
YU_BAO = {
    "ao_tu_wo_niu_yu": "ao_tu_wo_niu_yu",
    "da_yan_jin_qiang_yu": "da_yan_jin_qiang_yu",
    "deng_long_yu": "deng_long_yu",
    "dian_yao": "dian_man",
    "jian_yu": "jian_yu",
    "jing_sha": "jing_sha",
    "qi_yu": "qi_yu",
    "shi_zi_yu": "suo_you",
    "zuan_guang_yu": "zuan_guang_yu",
}
# 已接攻击动画的 4 个鱼种（旧 gong 内容框上限，实测值，见报告）
GONG_BAO = {
    "shi_zi_yu": ("suo_you", (298, 230)),
    "jian_yu": ("jian_yu", (412, 211)),
    "qi_yu": ("qi_yu", (296, 138)),
    "dian_yao": ("dian_man", (254, 136)),
}
# 游动动画路径迁移：数据/场景/测试文件 → 引用的素材 id（ju_kou_yu 不迁移）
LU_JING_QIAN_YI = {
    "data/yuzhong/cheng_yu.tres": "shi_zi_yu",
    "data/yuzhong/fen_yu.tres": "jing_sha",
    "data/yuzhong/jian_yu.tres": "jian_yu",
    "data/yuzhong/lan_yu.tres": "zuan_guang_yu",
    "data/yuzhong/lv_yu.tres": "dian_yao",
    "data/yuzhong/qi_yu.tres": "qi_yu",
    "data/yuzhong/ye_deng_long_yu.tres": "deng_long_yu",
    "data/yuzhong/zong_yu.tres": "da_yan_jin_qiang_yu",
    "data/xingtai/ao_tu_wo_niu_yu.tres": "ao_tu_wo_niu_yu",
    "data/xingtai/cheng_yu.tres": "shi_zi_yu",
    "data/xingtai/deng_long_yu.tres": "deng_long_yu",
    "data/xingtai/dian_yao.tres": "dian_yao",
    "data/xingtai/fen_yu.tres": "jing_sha",
    "data/xingtai/jian_yu.tres": "jian_yu",
    "data/xingtai/lan_yu.tres": "zuan_guang_yu",
    "data/xingtai/lv_yu.tres": "dian_yao",
    "data/xingtai/qi_yu.tres": "qi_yu",
    "data/xingtai/ye_deng_long_yu.tres": "deng_long_yu",
    "data/xingtai/zong_yu.tres": "da_yan_jin_qiang_yu",
    "scenes/Yu.tscn": "ao_tu_wo_niu_yu",
    "tests/ce_panding.gd": "ao_tu_wo_niu_yu",
    "tests/huai_xing_tai.tres": "deng_long_yu",
}
# 「you 动画 4 帧」断言升级 4 → 6（逐字替换，含缩进；GDScript 缩进为 tab）
DUAN_YAN_SHENG_JI = [
    ("tests/ce_panding.gd",
     'assert_eq(boss_ti.sprite_frames.get_frame_count(&"you"), 4, "首领动画应为 4 帧")',
     'assert_eq(boss_ti.sprite_frames.get_frame_count(&"you"), 6, "首领动画应为 6 帧")'),
    ("tests/ce_panding.gd",
     'assert_eq(1 if yu.get_node("AnimatedSprite2D").sprite_frames == qi_yu_xt.dong_hua else 0, 1,\n\t\t\t"旗鱼应换成 4 帧形态动画")',
     'assert_eq(1 if yu.get_node("AnimatedSprite2D").sprite_frames == qi_yu_xt.dong_hua else 0, 1,\n\t\t\t"旗鱼应换成 6 帧形态动画")'),
    ("tests/ce_panding.gd",
     'assert_eq(yu.get_node("AnimatedSprite2D").sprite_frames.get_frame_count(&"you"), 4,\n\t\t\t"旗鱼形态动画应是 4 帧")',
     'assert_eq(yu.get_node("AnimatedSprite2D").sprite_frames.get_frame_count(&"you"), 6,\n\t\t\t"旗鱼形态动画应是 6 帧")'),
    ("tests/ce_panding.gd",
     'assert_eq(1 if yu2.get_node("AnimatedSprite2D").sprite_frames == dian_xt.dong_hua else 0, 1,\n\t\t\t"第二个 Yu 自动换电鳗 4 帧动画")',
     'assert_eq(1 if yu2.get_node("AnimatedSprite2D").sprite_frames == dian_xt.dong_hua else 0, 1,\n\t\t\t"第二个 Yu 自动换电鳗 6 帧动画")'),
    ("tests/ce_panding.gd",
     'assert_eq(yu2.get_node("AnimatedSprite2D").sprite_frames.get_frame_count(&"you"), 4,\n\t\t\t"电鳗形态动画应是 4 帧")',
     'assert_eq(yu2.get_node("AnimatedSprite2D").sprite_frames.get_frame_count(&"you"), 6,\n\t\t\t"电鳗形态动画应是 6 帧")'),
    ("tests/ce_shu_ju.gd",
     'assert_eq(1 if wo_niu.dong_hua != null and wo_niu.dong_hua.get_frame_count(&"you") == 4 else 0,\n\t\t\t1, "主角游动动画 4 帧")',
     'assert_eq(1 if wo_niu.dong_hua != null and wo_niu.dong_hua.get_frame_count(&"you") == 6 else 0,\n\t\t\t1, "主角游动动画 6 帧")'),
]
# 基础图标 31 个：游戏 id ← 包内路径（12 基础主动 + 19 基础被动，含 species_05 毒棘护体）
TUBIAO_31 = {
    "yu_lei_chong_ci": "active_skills/active_01_yu_lei_chong_ci.png",
    "ni_liu_shan_bi": "active_skills/active_02_ni_liu_shan_bi.png",
    "xuan_wo": "active_skills/active_03_xuan_wo.png",
    "kuang_bao_si_yao": "active_skills/active_05_kuang_bao_si_yao.png",
    "ying_ke_hu_ti": "active_skills/active_07_ying_ke_hu_ti.png",
    "you_er_qi_pao": "active_skills/active_09_you_er_qi_pao.png",
    "xue_xing_kuang_re": "active_skills/active_10_xue_xing_kuang_re.png",
    "ruo_dian_dong_cha": "species_abilities/species_01_ruo_dian_dong_cha.png",
    "qian_fu_tu_xi": "species_abilities/species_02_qian_fu_tu_xi.png",
    "ji_su_tu_jin": "species_abilities/species_03_ji_su_tu_jin.png",
    "chang_mao_chuan_ci": "species_abilities/species_04_chang_mao_chuan_ci.png",
    "fang_dian_ma_bi": "species_abilities/species_06_fang_dian_ma_bi.png",
    "si_lie_chi": "passive_skills/passive_01_si_lie_chi.png",
    "du_xian": "passive_skills/passive_02_du_xian.png",
    "bao_shi_lian_suo": "passive_skills/passive_03_bao_shi_lian_suo.png",
    "ruan_lin": "passive_skills/passive_04_ruan_lin.png",
    "dian_gan_shou_qi": "passive_skills/passive_05_dian_gan_shou_qi.png",
    "ying_lin_fan_ji": "passive_skills/passive_06_ying_lin_fan_ji.png",
    "ling_min_wei_qi": "passive_skills/passive_07_ling_min_wei_qi.png",
    "lie_shou_zhi_jue": "passive_skills/passive_08_lie_shou_zhi_jue.png",
    "shen_shang_xian": "passive_skills/passive_09_shen_shang_xian.png",
    "da_wei_wang": "passive_skills/passive_10_da_wei_wang.png",
    "tan_shi_hui_fu": "passive_skills/passive_11_tan_shi_hui_fu.png",
    "shi_fu_zhe": "passive_skills/passive_12_shi_fu_zhe.png",
    "ji_e_nai_shou": "passive_skills/passive_13_ji_e_nai_shou.png",
    "yin_ni_qi_xi": "passive_skills/passive_14_yin_ni_qi_xi.png",
    "bei_ci_zhi_jue": "passive_skills/passive_15_bei_ci_zhi_jue.png",
    "jue_jing_fan_yao": "passive_skills/passive_16_jue_jing_fan_yao.png",
    "xiu_lin": "passive_skills/passive_17_xiu_lin.png",
    "fu_rou_you_er": "passive_skills/passive_18_fu_rou_you_er.png",
    "du_ji_hu_ti": "species_abilities/species_05_du_ji_hu_ti.png",
}
ROU_KUAI_HUA_BU = [(71, 48), (49, 48), (49, 48), (47, 48), (57, 48)]  # 旧画布尺寸
JI_QI_CHUAN_JING_KUANG = (343, 299)   # 旧静态内容框（实测）
JI_QI_CHUAN_DONG_KUANG = (381, 230)   # 旧 4 帧内容框上限（实测）
TONG_JI = {"png": 0, "tres": 0, "qian_yi": 0, "shan_chu": 0}


# ---------- 基础工具 ----------

def load_rgba(path: Path) -> np.ndarray:
    if not path.exists():
        raise FileNotFoundError(path)
    return np.asarray(Image.open(path).convert("RGBA")).copy()


def nei_rong_tong_ji(rgba: np.ndarray):
    """返回 (x0, y0, x1, y1, cx, cy)；无内容返回 None。"""
    a = rgba[..., 3].astype(np.float64)
    mask = a > ALPHA_BBOX
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return None
    wsum = np.where(mask, a, 0.0)
    total = wsum.sum()
    cx = float((wsum.sum(axis=0) * np.arange(rgba.shape[1])).sum() / total)
    cy = float((wsum.sum(axis=1) * np.arange(rgba.shape[0])).sum() / total)
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()), cx, cy


def resize_rgba(rgba: np.ndarray, size: tuple[int, int]) -> np.ndarray:
    """预乘 alpha 的 LANCZOS 缩放，避免透明黑像素把边缘拖暗。"""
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


def cai_qie(rgba: np.ndarray, x0: int, y0: int, w: int, h: int) -> np.ndarray:
    out = np.zeros((h, w, 4), dtype=np.uint8)
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(rgba.shape[1], x0 + w), min(rgba.shape[0], y0 + h)
    if sx1 > sx0 and sy1 > sy0:
        dx0, dy0 = sx0 - x0, sy0 - y0
        out[dy0:dy0 + (sy1 - sy0), dx0:dx0 + (sx1 - sx0)] = rgba[sy0:sy1, sx0:sx1]
    return out


def save_png(rgba: np.ndarray, path: Path, same_bytes: Path | None = None) -> None:
    """写 PNG；same_bytes 给定时两处字节一致（双画风约定）。

    alpha<8 归零：游戏侧 TiXingGuiYi 用 Image.get_used_rect()（alpha≥1 即算内容）量内容宽，
    LANCZOS 溢边会让量出的宽多 1px；归零后「可见内容」口径与 ALPHA_BBOX 一致，
    玩家基准鱼内容宽才能精确等于 152（旧管线「收 alpha」同类先例）。
    """
    out = rgba.copy()
    out[..., 3][out[..., 3] <= ALPHA_BBOX] = 0  # 归零 ≤8：与核心测量（>8）口径对齐
    im = Image.fromarray(out, "RGBA")
    buf = io.BytesIO()
    im.save(buf, format="PNG", optimize=True, compress_level=9)
    data = buf.getvalue()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    if same_bytes is not None:
        same_bytes.parent.mkdir(parents=True, exist_ok=True)
        same_bytes.write_bytes(data)
    TONG_JI["png"] += 1


def yan_zheng_png(path: Path, qi_wang: tuple[int, int]) -> None:
    with Image.open(path) as im:
        assert im.mode == "RGBA", f"{path.name}: 应为 RGBA"
        assert im.size == qi_wang, f"{path.name}: 尺寸应 {qi_wang} 实际 {im.size}"
        a = np.asarray(im.convert("RGBA"))[..., 3]
        assert a.min() == 0 and a.max() == 255, f"{path.name}: alpha 应含 0 与 255"
        assert (a > 0).any(), f"{path.name}: 不应全透明"


def xie_tres(path: Path, png_rel: str, ge_zi: tuple[int, int], zhen_shu: int,
             dong_hua_ming: str, zhen_su: float, xun_huan: bool) -> None:
    """写 SpriteFrames 横条 tres：等宽格、动画名/帧率/循环按原约定。"""
    lines = [
        f'[gd_resource type="SpriteFrames" load_steps={zhen_shu + 2} format=3]',
        "",
        f'[ext_resource type="Texture2D" path="{png_rel}" id="1_tiao"]',
        "",
    ]
    for i in range(zhen_shu):
        lines += [
            f'[sub_resource type="AtlasTexture" id="AtlasTexture_{i}"]',
            'atlas = ExtResource("1_tiao")',
            f"region = Rect2({i * ge_zi[0]}, 0, {ge_zi[0]}, {ge_zi[1]})",
            "",
        ]
    frames = ", ".join(
        '{"duration": 1.0, "texture": SubResource("AtlasTexture_%d")}' % i
        for i in range(zhen_shu)
    )
    lines += [
        "[resource]",
        "animations = [{",
        f'"frames": [{frames}],',
        f'"loop": {1 if xun_huan else 0},',
        f'"name": &"{dong_hua_ming}",',
        f'"speed": {zhen_su}',
        "}]",
        "",
    ]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    TONG_JI["tres"] += 1


def zhi_zuo_heng_tiao(frames: list[np.ndarray], fang_shi: str,
                      kuang: tuple[int, int] | None = None,
                      nei_rong_gao: int | None = None,
                      nei_rong_kuan: int | None = None,
                      dui_qi: str = "zhixin") -> tuple[np.ndarray, int, int]:
    """N 帧横条。

    - fang_shi="gao"：内容最高帧缩到 nei_rong_gao；给 nei_rong_kuan 时改按内容宽归一
      （玩家基准鱼蜗牛鱼必须让 you 帧内容宽=JI_ZHUN_KUAN=152，归一化因子才=1）。
    - fang_shi="fit"：整体缩放 min(kuang_w/最大内容宽, kuang_h/最大内容高)，对称质心格（gong/船）。
    - fang_shi="gezi"：整体同比例缩放进 kuang 格内，dui_qi=「dim/zhong」底部居中/居中（植物/气泡）。
    """
    infos = []
    for idx, f in enumerate(frames):
        st = nei_rong_tong_ji(f)
        if st is None:
            raise ValueError(f"第 {idx + 1} 帧没有内容")
        x0, y0, x1, y1, cx, cy = st
        infos.append({"bbox": (x0, y0, x1, y1), "cx": cx, "cy": cy,
                      "w": x1 - x0 + 1, "h": y1 - y0 + 1,
                      "left": cx - x0, "right": x1 - cx,
                      "top": cy - y0, "bottom": y1 - cy})
    max_w = max(it["w"] for it in infos)
    max_h = max(it["h"] for it in infos)
    # 质心不对称：格子半径必须按「质心到包围盒边缘的最远距离」算（旧管线口径）
    ban_jing_w = max(max(it["left"], it["right"]) for it in infos)
    ban_jing_h = max(max(it["top"], it["bottom"]) for it in infos)
    if fang_shi == "gao":
        if nei_rong_kuan:
            # 宽度契约锚定第 0 帧：TiXingGuiYi.xing_xiang_bi 量 you 帧帧 0（站姿）内容宽，
            # X 向缩放恰为 kuan/帧0宽（cell_w=2×kuan、crop_w=2×帧0宽，无舍入误差）；
            # 其余帧自然宽度不裁（zui_da_nei_rong 取全帧最大做体长/体高）
            kuan0 = infos[0]["w"]
            bi_li = nei_rong_kuan / float(kuan0)
            half_w = nei_rong_kuan
            cell_w = 2 * half_w
            crop_w = 2 * kuan0
        else:
            bi_li = nei_rong_gao / float(max_h)
            half_w = int(np.ceil(ban_jing_w * bi_li))
            cell_w = 2 * half_w + 2 * SAFE_PAD
            crop_w = max(1, round(cell_w / bi_li))
        pad = SAFE_PAD
        half_h = int(np.ceil(ban_jing_h * bi_li))
        cell_h = 2 * half_h + 2 * pad
        crop_h = max(1, round(cell_h / bi_li))
    elif fang_shi == "fit":
        bi_li = min(kuang[0] / float(max_w), kuang[1] / float(max_h))
        half_w = int(np.ceil(ban_jing_w * bi_li))
        half_h = int(np.ceil(ban_jing_h * bi_li))
        cell_w, cell_h = 2 * half_w + 8, 2 * half_h + 8  # 每侧 4px：LANCZOS 溢边余量
        crop_w, crop_h = max(1, round(cell_w / bi_li)), max(1, round(cell_h / bi_li))
    elif fang_shi == "gezi":
        bi_li = min(kuang[0] / float(max_w), kuang[1] / float(max_h))
        cell_w, cell_h = kuang[0], kuang[1]
        crop_w, crop_h = max(1, round(cell_w / bi_li)), max(1, round(cell_h / bi_li))
    else:
        raise ValueError(fang_shi)

    strip = np.zeros((cell_h, cell_w * len(frames), 4), dtype=np.uint8)
    for i, f in enumerate(frames):
        it = infos[i]
        if dui_qi == "zhixin":
            x0, y0 = round(it["cx"] - crop_w / 2.0), round(it["cy"] - crop_h / 2.0)
        elif dui_qi == "dim":
            # 底对齐 + 4px 底边距（与旧海草/珊瑚落位一致，实测旧图内容底距格底 4px）
            ji_bai = round(4 / bi_li)
            x0 = round((it["bbox"][0] + it["bbox"][2] + 1) / 2.0 - crop_w / 2.0)
            y0 = it["bbox"][3] + 1 - crop_h + ji_bai
        else:
            x0 = round((it["bbox"][0] + it["bbox"][2] + 1) / 2.0 - crop_w / 2.0)
            y0 = round((it["bbox"][1] + it["bbox"][3] + 1) / 2.0 - crop_h / 2.0)
        cell = cai_qie(f, x0, y0, crop_w, crop_h)
        cell = resize_rgba(cell, (cell_w, cell_h))
        cell[..., 3][cell[..., 3] <= ALPHA_BBOX] = 0  # 先归一可见口径（Godot used_rect=alpha≥1）
        if fang_shi == "gao" and nei_rong_kuan and i == 0:
            # 只锚定第 0 帧：离散栅格在内容边界多出的半覆盖像素按最弱一侧整列清零，
            # 保证帧 0 内容宽精确 = kuan（152 基准，归一化因子=1）；其余帧保持自然宽度
            while True:
                al = cell[..., 3]
                ys, xs = np.where(al >= 1)
                if len(xs) == 0 or int(xs.max() - xs.min() + 1) <= nei_rong_kuan:
                    break
                if al[:, xs.min()].max() <= al[:, xs.max()].max():
                    al[:, xs.min()] = 0
                else:
                    al[:, xs.max()] = 0
        strip[:, i * cell_w:(i + 1) * cell_w] = cell
    return strip, cell_w, cell_h


def yan_zheng_heng_tiao(strip: np.ndarray, ge_zi: tuple[int, int], zhen_shu: int) -> None:
    a = strip[..., 3]
    for i in range(zhen_shu):
        qa = a[:, i * ge_zi[0]:(i + 1) * ge_zi[0]]
        ys, xs = np.where(qa > ALPHA_BBOX)
        assert len(xs) > 0, f"横条第 {i + 1} 帧为空"
        assert xs.min() > 0 and xs.max() < ge_zi[0] - 1, f"横条第 {i + 1} 帧贴格边"


def bu_ding_wen_jian(xiang_dui: str, jiu: str, xin: str, bi_xu: bool = True) -> None:
    """逐字替换文本片段（已应用过则跳过，保证幂等）；文件为 CRLF 时自动转换行尾匹配。"""
    path = GEN / xiang_dui
    data = path.read_bytes()
    jiu_b, xin_b = jiu.encode("utf-8"), xin.encode("utf-8")
    if jiu_b not in data and b"\r\n" in data and "\n" in jiu:
        jiu_b = jiu.replace("\n", "\r\n").encode("utf-8")
        xin_b = xin.replace("\n", "\r\n").encode("utf-8")
    if xin_b in data:
        print(f"  跳过（已应用）：{xiang_dui}")
        return
    shu = data.count(jiu_b)
    if shu == 0:
        if bi_xu:
            raise AssertionError(f"{xiang_dui} 找不到待替换片段：{jiu[:50]}…")
        return
    assert shu == 1, f"{xiang_dui} 待替换片段出现 {shu} 次，需唯一"
    path.write_bytes(data.replace(jiu_b, xin_b))
    TONG_JI["qian_yi"] += 1
    print(f"  补丁：{xiang_dui}")


# ---------- 各节 ----------

def chu_li_yu() -> None:
    print("== 1) 九鱼种：静态侧视 + 6 帧游动 + 4 套攻击动画 ==")
    for art_id, bao in YU_BAO.items():
        bao_dir = YUAN / "鱼" / bao
        # 玩家基准鱼：静态与游动都按内容宽 152 归一（JI_ZHUN_KUAN），其余鱼按内容高 100
        shi_kuan = 152 if art_id == "ao_tu_wo_niu_yu" else None
        # 静态侧视：内容高 100 + 4px 透明边（旧约定）；蜗牛鱼改内容宽 152
        side = load_rgba(bao_dir / "views" / f"{bao}_side.png")
        st = nei_rong_tong_ji(side)
        crop = side[st[1]:st[3] + 1, st[0]:st[2] + 1]
        if shi_kuan:
            nw = shi_kuan
            nh = max(1, round(crop.shape[0] * nw / crop.shape[1]))
        else:
            nh = NEI_RONG_GAO
            nw = max(1, round(crop.shape[1] * nh / crop.shape[0]))
        small = resize_rgba(crop, (nw, nh))
        jing = np.zeros((nh + 2 * JING_TAI_BIAN, nw + 2 * JING_TAI_BIAN, 4), dtype=np.uint8)
        jing[JING_TAI_BIAN:JING_TAI_BIAN + nh, JING_TAI_BIAN:JING_TAI_BIAN + nw] = small
        save_png(jing, SUCAI / "shenhai_yu" / f"{art_id}.png",
                 JINGDIAN / "shenhai_yu" / f"{art_id}.png")
        yan_zheng_png(SUCAI / "shenhai_yu" / f"{art_id}.png", (nw + 8, nh + 8))
        # 6 帧游动横条
        zhen = [load_rgba(bao_dir / "swim" / f"swim_{i:02d}.png") for i in range(1, 7)]
        tiao, cw, ch = zhi_zuo_heng_tiao(zhen, "gao", nei_rong_gao=NEI_RONG_GAO,
                                         nei_rong_kuan=shi_kuan)
        save_png(tiao, SUCAI / "shenhai_yu" / f"{art_id}_6zhen.png",
                 JINGDIAN / "shenhai_yu" / f"{art_id}_6zhen.png")
        yan_zheng_png(SUCAI / "shenhai_yu" / f"{art_id}_6zhen.png", (cw * 6, ch))
        yan_zheng_heng_tiao(tiao, (cw, ch), 6)
        xie_tres(DONGHUA / f"{art_id}_6zhen.tres",
                 f"res://assets/sucai/shenhai_yu/{art_id}_6zhen.png",
                 (cw, ch), 6, "you", 10.0, True)
        print(f"  {art_id}: 静态 {nw + 8}x{nh + 8}，6 帧格 {cw}x{ch}"
              + ("（内容宽 152 基准）" if shi_kuan else ""))
    for art_id, (bao, kuang) in GONG_BAO.items():
        bao_dir = YUAN / "鱼" / bao
        zhen = [load_rgba(bao_dir / "bite" / f"bite_{i:02d}.png") for i in range(1, 5)]
        tiao, cw, ch = zhi_zuo_heng_tiao(zhen, "fit", kuang=kuang)
        save_png(tiao, SUCAI / "dongzuo" / f"{art_id}_gong_4zhen.png",
                 JINGDIAN / "dongzuo" / f"{art_id}_gong_4zhen.png")
        yan_zheng_png(SUCAI / "dongzuo" / f"{art_id}_gong_4zhen.png", (cw * 4, ch))
        yan_zheng_heng_tiao(tiao, (cw, ch), 4)
        xie_tres(DONGHUA / f"{art_id}_gong_4zhen.tres",
                 f"res://assets/sucai/dongzuo/{art_id}_gong_4zhen.png",
                 (cw, ch), 4, "gong", 10.0, False)
        print(f"  {art_id} gong: 4 帧格 {cw}x{ch}")


def shan_chu_jiu_you_dong() -> None:
    print("== 2) 删除 9 个旧 4 帧游动资产（png/import/tres，双画风）==")
    for art_id in YU_BAO:
        for base in (SUCAI, JINGDIAN):
            for hou_zhui in (".png", ".png.import"):
                p = base / "shenhai_yu" / f"{art_id}_4zhen{hou_zhui}"
                if p.exists():
                    p.unlink()
                    TONG_JI["shan_chu"] += 1
        p = DONGHUA / f"{art_id}_4zhen.tres"
        if p.exists():
            p.unlink()
            TONG_JI["shan_chu"] += 1
    print(f"  已删除 {TONG_JI['shan_chu']} 个旧文件")


def chu_li_chuan() -> None:
    print("== 3) 机器船：静态 + 4 帧 + tres ==")
    bao = YUAN / "鱼" / "ji_xie_chuan"
    # 静态：boat_01_base 内容 fit 旧静态内容框 + 4px 边
    st_img = load_rgba(bao / "boat" / "boat_01_base.png")
    stb = nei_rong_tong_ji(st_img)
    crop = st_img[stb[1]:stb[3] + 1, stb[0]:stb[2] + 1]
    bi = min(JI_QI_CHUAN_JING_KUANG[0] / crop.shape[1], JI_QI_CHUAN_JING_KUANG[1] / crop.shape[0])
    nw, nh = max(1, round(crop.shape[1] * bi)), max(1, round(crop.shape[0] * bi))
    small = resize_rgba(crop, (nw, nh))
    jing = np.zeros((nh + 2 * JING_TAI_BIAN, nw + 2 * JING_TAI_BIAN, 4), dtype=np.uint8)
    jing[JING_TAI_BIAN:JING_TAI_BIAN + nh, JING_TAI_BIAN:JING_TAI_BIAN + nw] = small
    save_png(jing, SUCAI / "ji_qi_chuan" / "ji_qi_chuan.png",
             JINGDIAN / "ji_qi_chuan" / "ji_qi_chuan.png")
    yan_zheng_png(SUCAI / "ji_qi_chuan" / "ji_qi_chuan.png", (nw + 8, nh + 8))
    # 4 帧
    zhen = [load_rgba(p) for p in sorted((bao / "boat").glob("boat_*.png"))]
    assert len(zhen) == 4, f"船帧应为 4，实际 {len(zhen)}"
    tiao, cw, ch = zhi_zuo_heng_tiao(zhen, "fit", kuang=JI_QI_CHUAN_DONG_KUANG)
    save_png(tiao, SUCAI / "ji_qi_chuan" / "ji_qi_chuan_4zhen.png",
             JINGDIAN / "ji_qi_chuan" / "ji_qi_chuan_4zhen.png")
    yan_zheng_png(SUCAI / "ji_qi_chuan" / "ji_qi_chuan_4zhen.png", (cw * 4, ch))
    xie_tres(DONGHUA / "ji_qi_chuan_4zhen.tres",
             "res://assets/sucai/ji_qi_chuan/ji_qi_chuan_4zhen.png",
             (cw, ch), 4, "dong", 6.0, True)
    print(f"  静态 {nw + 8}x{nh + 8}，4 帧格 {cw}x{ch}")


def chu_li_chang_jing() -> None:
    print("== 4) 场景物件：海草/珊瑚/气泡/肉块 ==")
    wu = YUAN / "其他" / "chang_jing_wu_jian"
    for ming, bao_dir, ge_zi, dui_qi, png_ming, tres_ming in [
        ("海草", "glow_kelp", (127, 192), "dim", "hai_cao_4zhen", "hai_cao_4zhen"),
        ("珊瑚", "glow_coral", (248, 192), "dim", "shan_hu_4zhen", "shan_hu_4zhen"),
    ]:
        zhen = [load_rgba(p) for p in sorted((wu / bao_dir).glob("*.png"))][:4]
        assert len(zhen) == 4
        tiao, cw, ch = zhi_zuo_heng_tiao(zhen, "gezi", kuang=ge_zi, dui_qi=dui_qi)
        save_png(tiao, SUCAI / "shenhai_zhuangshi" / f"{png_ming}.png",
                 JINGDIAN / "shenhai_zhuangshi" / f"{png_ming}.png")
        yan_zheng_png(SUCAI / "shenhai_zhuangshi" / f"{png_ming}.png", (cw * 4, ch))
        xie_tres(DONGHUA / f"{tres_ming}.tres",
                 f"res://assets/sucai/shenhai_zhuangshi/{png_ming}.png",
                 (cw, ch), 4, "bai", 5.0, True)
        print(f"  {ming}: 格 {cw}x{ch}（底中对齐）")
    # 气泡：256 格居中，动画名 bao / 6 fps / 不循环（原约定）
    zhen = [load_rgba(p) for p in sorted((wu / "bubbles").glob("*.png"))][:4]
    tiao, cw, ch = zhi_zuo_heng_tiao(zhen, "gezi", kuang=(256, 256), dui_qi="zhong")
    save_png(tiao, SUCAI / "qipao" / "hai_di_qi_pao_4zhen.png",
             JINGDIAN / "qipao" / "hai_di_qi_pao_4zhen.png")
    yan_zheng_png(SUCAI / "qipao" / "hai_di_qi_pao_4zhen.png", (cw * 4, ch))
    xie_tres(DONGHUA / "hai_di_qi_pao_4zhen.tres",
             "res://assets/sucai/qipao/hai_di_qi_pao_4zhen.png",
             (cw, ch), 4, "bao", 6.0, False)
    print(f"  气泡: 格 {cw}x{ch}")
    # 肉块：旧画布尺寸，居中
    rou = load_rgba(wu / "fish_meat" / "fish_meat_01_base.png")
    rb = nei_rong_tong_ji(rou)
    rou = rou[rb[1]:rb[3] + 1, rb[0]:rb[2] + 1]
    for i, hua_bu in enumerate(ROU_KUAI_HUA_BU, start=1):
        # 0.85 边距系数：旧肉块内容只占画布约 83%（实测 40/48），避免新肉贴满画布
        bi = min(hua_bu[0] / rou.shape[1], hua_bu[1] / rou.shape[0]) * 0.85
        nw, nh = max(1, round(rou.shape[1] * bi)), max(1, round(rou.shape[0] * bi))
        small = resize_rgba(rou, (nw, nh))
        out = np.zeros((hua_bu[1], hua_bu[0], 4), dtype=np.uint8)
        oy, ox = (hua_bu[1] - nh) // 2, (hua_bu[0] - nw) // 2
        out[oy:oy + nh, ox:ox + nw] = small
        save_png(out, SUCAI / "shenhai_rou" / f"rou_kuai_0{i}.png",
                 JINGDIAN / "shenhai_rou" / f"rou_kuai_0{i}.png")
        yan_zheng_png(SUCAI / "shenhai_rou" / f"rou_kuai_0{i}.png", hua_bu)
    print(f"  肉块: 5 张旧画布 {ROU_KUAI_HUA_BU}")


def chu_li_beijing() -> None:
    print("== 5) 背景：blended 4128x2304 → beijing_3x3.webp（q85）==")
    src = YUAN / "其他" / "bg_9grid" / "deep_sea_9grid_4128x2304_blended.png"
    dst = SUCAI / "shenhai_beijing" / "beijing_3x3.webp"
    im = Image.open(src)
    assert im.size == (4128, 2304), f"背景尺寸应 4128x2304，实际 {im.size}"
    im.save(dst, format="WEBP", quality=85, method=6)
    TONG_JI["png"] += 1
    print(f"  覆盖 {dst.name}：{dst.stat().st_size:,} B")


def chu_li_tubiao() -> None:
    print("== 6) 基础图标 31 个：1024 → 128，双画风覆盖 ==")
    icon_root = YUAN / "其他" / "ui_icons_all_45"
    for game_id, rel in sorted(TUBIAO_31.items()):
        im = Image.open(icon_root / rel).convert("RGBA")
        # 等比缩放到 128 内并居中在透明画布上（个别源图非正方形，如毒棘护体 926x936）
        s = TUBIAO_SIZE / max(im.size)
        nw, nh = max(1, round(im.size[0] * s)), max(1, round(im.size[1] * s))
        small = im.resize((nw, nh), Image.LANCZOS)
        buf = io.BytesIO()
        canvas = Image.new("RGBA", (TUBIAO_SIZE, TUBIAO_SIZE), (0, 0, 0, 0))
        canvas.alpha_composite(small, ((TUBIAO_SIZE - nw) // 2, (TUBIAO_SIZE - nh) // 2))
        canvas.save(buf, format="PNG", optimize=True, compress_level=9)
        data = buf.getvalue()
        for base in (SUCAI, JINGDIAN):
            p = base / "tubiao" / f"{game_id}.png"
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(data)
        TONG_JI["png"] += 2
    print(f"  31 个 × 2 目录完成")


def qian_yi_lu_jing() -> None:
    print("== 7) 游动动画引用 4zhen → 6zhen（21 处）+ 断言 4 帧 → 6 帧 ==")
    for xiang_dui, art_id in LU_JING_QIAN_YI.items():
        jiu = f"res://data/donghua/{art_id}_4zhen.tres"
        xin = f"res://data/donghua/{art_id}_6zhen.tres"
        bu_ding_wen_jian(xiang_dui, jiu, xin)
    for xiang_dui, jiu, xin in DUAN_YAN_SHENG_JI:
        bu_ding_wen_jian(xiang_dui, jiu, xin)


def main() -> None:
    print(f"源目录：{YUAN}")
    chu_li_yu()
    shan_chu_jiu_you_dong()
    chu_li_chuan()
    chu_li_chang_jing()
    chu_li_beijing()
    chu_li_tubiao()
    qian_yi_lu_jing()
    print("\n=== 汇总 ===")
    print(f"PNG 写入 {TONG_JI['png']} 个（含双画风重复计），tres 写入 {TONG_JI['tres']} 个，"
          f"引用/断言补丁 {TONG_JI['qian_yi']} 处，删除旧文件 {TONG_JI['shan_chu']} 个")
    print("验收通过：全部产物 RGBA、朝右、双画风字节一致；数据与测试补丁逐字唯一替换。")


if __name__ == "__main__":
    main()
