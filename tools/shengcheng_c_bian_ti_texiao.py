# -*- coding: utf-8 -*-
"""批次58（2026-12-06）：C1~C4 美术变体贴图烘焙进 v2 图集管线。

对号美术包 manifest_c1_c4.json：
  C1 命中变体 ×6（ming_*，256×256×6帧，fps14，一次性）
  C2 被动变体 ×3（bd_*，256×256×6帧，fps12，一次性）
  C3 套装激活演出 ×1（tao_zhuang_ji_huo，512×512×8帧，fps12）
  C4 boss 层登场演出 ×1（boss_ceng_deng_chang，512×512×8帧，fps12）

产出：assets/texiao_pixel/v2/<键>/texiao_<键>.json + .png，
并在 scripts/te_xiao_ku_zi_yuan.gd 的 ZI_YUAN 表尾追加登记行（幂等，重复跑只补缺）。
用法：python tools/shengcheng_c_bian_ti_texiao.py
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageChops

GEN_MU = Path(__file__).resolve().parent.parent          # 工程根 D:\新游戏001
SU_CAI = GEN_MU / "_tmp_batch58"                          # 美术包帧表暂存目录
SHU_CHU = GEN_MU / "assets" / "texiao_pixel" / "v2"
ZI_YUAN_BIAO = GEN_MU / "scripts" / "te_xiao_ku_zi_yuan.gd"
TU_LI = 2048                                              # 图集行宽上限（px）
SOU_DU_XIAN = 8                                           # 可见并集判透明阈值（alpha>8）

# jian=新库键  tu=美术包帧表名  zhen=帧数  fps=帧率（manifest 口径）
PEI_ZHI = [
    {"jian": "bian_wu_li", "tu": "ming_wu_li", "zhen": 6, "fps": 14},
    {"jian": "bian_dian", "tu": "ming_dian", "zhen": 6, "fps": 14},
    {"jian": "bian_du", "tu": "ming_du", "zhen": 6, "fps": 14},
    {"jian": "bian_bing", "tu": "ming_bing", "zhen": 6, "fps": 14},
    {"jian": "bian_huo", "tu": "ming_huo", "zhen": 6, "fps": 14},
    {"jian": "bian_shui_hua", "tu": "ming_shui", "zhen": 6, "fps": 14},
    {"jian": "bian_zeng_yi_huan", "tu": "bd_zeng_yi_huan", "zhen": 6, "fps": 12},
    {"jian": "bian_fan_jia_ci", "tu": "bd_fan_jia_ci", "zhen": 6, "fps": 12},
    {"jian": "bian_xi_xue_si", "tu": "bd_xi_xue_si", "zhen": 6, "fps": 12},
    {"jian": "bian_tao_zhuang_ji_huo", "tu": "tao_zhuang_ji_huo", "zhen": 8, "fps": 12},
    {"jian": "bian_boss_ceng_deng_chang", "tu": "boss_ceng_deng_chang", "zhen": 8, "fps": 12},
]


def qie_zhen(tp, zhen_shu):
    """横排帧表切帧，返回 (帧图列表, 帧宽, 帧高)。"""
    tu = Image.open(tp).convert("RGBA")
    kuan, gao = tu.size
    if gao == 0 or kuan % zhen_shu != 0:
        raise SystemExit(f"[duan] {tp.name} 宽 {kuan} 不可整除 {zhen_shu} 帧")
    zhen_kuan = kuan // zhen_shu
    return [tu.crop((i * zhen_kuan, 0, (i + 1) * zhen_kuan, gao)) for i in range(zhen_shu)], zhen_kuan, gao


def suo_fang_liang(duan):
    """沿用批次35管线缩放规则：<96 且 ×2≤256 升 2x；>256 且 ÷2≥96 降 0.5x；其余原尺寸。"""
    zhen, zhen_kuan, zhen_gao = duan
    su_fang = 1.0
    if (zhen_kuan < 96 and zhen_kuan * 2 <= 256) or (zhen_kuan > 256 and zhen_kuan // 2 >= 96):
        su_fang = 2.0 if zhen_kuan < 96 else 0.5
    if su_fang == 1.0:
        return zhen, zhen_kuan, zhen_gao
    xk, xg = round(zhen_kuan * su_fang), round(zhen_gao * su_fang)
    return [f.resize((xk, xg), Image.NEAREST) for f in zhen], xk, xg


def ke_jian_bing_ji(zhen, zhen_kuan, zhen_gao):
    """全部帧 alpha>8 的可见并集，返回 (宽, 高, bbox)；无像素回退整帧。"""
    he = Image.new("L", (zhen_kuan, zhen_gao), 0)
    for f in zhen:
        m = f.getchannel("A").point(lambda a: 255 if a > SOU_DU_XIAN else 0)
        he = ImageChops.lighter(he, m)
    bbox = he.getbbox()
    if bbox is None:
        return zhen_kuan, zhen_gao, (0, 0, zhen_kuan, zhen_gao)
    x0, y0, x1, y1 = bbox
    return x1 - x0, y1 - y0, bbox


def zhu_yao():
    biao_wen = ZI_YUAN_BIAO.read_text(encoding="utf-8")
    rows = []
    for pei in PEI_ZHI:
        jian = pei["jian"]
        mu = SHU_CHU / jian
        mu.mkdir(parents=True, exist_ok=True)
        zhen, zhen_kuan, zhen_gao = suo_fang_liang(qie_zhen(SU_CAI / (pei["tu"] + ".png"), pei["zhen"]))
        zhen_shu = len(zhen)
        lie = min(zhen_shu, TU_LI // zhen_kuan)
        hang = math.ceil(zhen_shu / lie)
        at_kuan, at_gao = lie * zhen_kuan, hang * zhen_gao
        tu_ji = Image.new("RGBA", (at_kuan, at_gao), (0, 0, 0, 0))
        for i, f in enumerate(zhen):
            tu_ji.paste(f, ((i % lie) * zhen_kuan, (i // lie) * zhen_gao))
        kuan, gao, bbox = ke_jian_bing_ji(zhen, zhen_kuan, zhen_gao)
        pivot = [(bbox[0] + bbox[2]) / 2.0, (bbox[1] + bbox[3]) / 2.0]
        json_lu = mu / f"texiao_{jian}.json"
        png_lu = mu / f"texiao_{jian}.png"
        meta = {
            "frames": [
                {
                    "filename": f"{jian} {i}",
                    "frame": {"x": (i % lie) * zhen_kuan, "y": (i // lie) * zhen_gao, "w": zhen_kuan, "h": zhen_gao},
                    "rotated": False,
                    "trimmed": False,
                    "spriteSourceSize": {"x": 0, "y": 0, "w": zhen_kuan, "h": zhen_gao},
                    "sourceSize": {"w": zhen_kuan, "h": zhen_gao},
                    "duration": int(round(1000.0 / pei["fps"])),
                }
                for i in range(zhen_shu)
            ],
            "meta": {
                "app": "https://github.com/patch-gg/pixelfx",
                "version": "1",
                "image": png_lu.name,
                "format": "RGBA8888",
                "size": {"w": at_kuan, "h": at_gao},
                "scale": "1",
                "frameTags": [{"name": "bao", "from": 0, "to": zhen_shu - 1, "direction": "forward"}],
                "pixelfx": {
                    "id": "bian/.batch58",
                    "name": jian,
                    "fps": pei["fps"],
                    "loop": False,
                    "frames": zhen_shu,
                    "frameSize": [zhen_kuan, zhen_gao],
                    "pivot": pivot,
                    "columns": lie,
                    "visible": [kuan, gao],
                    "fit": "native",
                    "lifetime": 0.0,
                    "blend": "normal",
                    "zIndex": 5,
                    "anchorMode": "center",
                },
            },
        }
        json_lu.write_text(json.dumps(meta, ensure_ascii=False, indent=1), encoding="utf-8")
        tu_ji.save(png_lu)
        hang_str = (
            f'\t"{jian}": {{"lu": "res://assets/texiao_pixel/v2/{jian}/texiao_{jian}.json", '
            f'"kuan": {kuan:.1f}, "gao": {gao:.1f}, "zhen_kuan": {zhen_kuan:.1f}, "zhen_gao": {zhen_gao:.1f}, '
            f'"fps": {pei["fps"]:.1f}, "xun_huan": false, "chi_xu": 0.00, "die_jia": true, "z": 5}},\n'
        )
        if f'"{jian}":' in biao_wen:
            print(f"[tiao] {jian} 已在 ZI_YUAN 表中，跳过登记行")
        else:
            rows.append(hang_str)
        print(f"[hao] {jian}: {zhen_shu}帧 {zhen_kuan}x{zhen_gao} fps={pei['fps']} 图集{at_kuan}x{at_gao} 可见{kuan}x{gao} pivot={pivot}")
    if rows:
        xin_wen = biao_wen.rstrip("\n")
        if not xin_wen.endswith("}"):
            raise SystemExit("[duan] te_xiao_ku_zi_yuan.gd 末尾不是 }，请人工检查")
        xin_wen = xin_wen[:-1] + "".join(rows) + "}\n"
        ZI_YUAN_BIAO.write_text(xin_wen, encoding="utf-8")
        print(f"[xie] ZI_YUAN 追加 {len(rows)} 行")


if __name__ == "__main__":
    zhu_yao()
