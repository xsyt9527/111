# -*- coding: utf-8 -*-
"""批次 71：玩家自产 5 特效烘焙 + TeXiaoKu 注册（只注册不接线，接线由批次 72 做）。

源：C:\\Users\\苏\\Documents\\Trae-CN\\temp_20261127_02\\meishu_71\\te_xiao\\（横排帧图）
管线照抄 tools/shengcheng_c_bian_ti_texiao.py（批次 58 玩家美术入库同款）：
  - 切帧 → 拼图集（行宽限 2048）+ Aseprite 风格 texiao_<key>.json
  - 缩放规则沿用批次 35：帧宽 <96 且 ×2≤256 → 2x；>256 且 ÷2≥96 → 0.5x（大招冲击波 1920 帧宽 → 960）
  - TeXiaoKuZiYuan.ZI_YUAN 表尾追加注册行（TeXiaoKu.you(key)/bo_ming(key) 即可用）

注册清单（manifest_pici71_art.json 已核）：
  - jn_da_zhao_chong_ji_bo 1920×256×4 帧 14fps 非循环（大招全屏冲击波）
  - tx_yun_xing_wei_yan / tx_hai_xiao_pao_mo / tx_hei_dong_xi_ji / tx_shou_bian_guang_huan
    256×256×6 帧 12fps 循环（可用特效池；tx_shou_bian_guang_huan 收边光环留批次 72 隐藏主动技）

幂等：目录已存在 / 表中已有同 key 行则跳过该条。
用法：python tools/shengcheng_pici71_texiao.py
"""
import json
import math
import os
from pathlib import Path

from PIL import Image, ImageChops

GEN_MU = Path(__file__).resolve().parent.parent          # 工程根 D:\新游戏001
SUO = Path(r"C:\Users\苏\Documents\Trae-CN\temp_20261127_02\meishu_71\te_xiao")
SHU_CHU = GEN_MU / "assets" / "texiao_pixel" / "v2"
ZI_YUAN_BIAO = GEN_MU / "scripts" / "te_xiao_ku_zi_yuan.gd"
TU_LI = 2048                                              # 图集行宽上限（px）
SOU_DU_XIAN = 8                                           # 可见并集判透明阈值（alpha>8）

# jian=新库键  tu=源帧表  zhen=帧数  fps=帧率  xun_huan=循环  shou_ming=循环寿命(s)  die_jia=叠加混合
PEI_ZHI = [
    {"jian": "jn_da_zhao_chong_ji_bo", "tu": "jn_da_zhao_chong_ji_bo_4zhen",
     "zhen": 4, "fps": 14, "xun_huan": False, "shou_ming": 0.0, "die_jia": True},
    {"jian": "tx_yun_xing_wei_yan", "tu": "tx_yun_xing_wei_yan_6zhen",
     "zhen": 6, "fps": 12, "xun_huan": True, "shou_ming": 2.0, "die_jia": True},
    {"jian": "tx_hai_xiao_pao_mo", "tu": "tx_hai_xiao_pao_mo_6zhen",
     "zhen": 6, "fps": 12, "xun_huan": True, "shou_ming": 2.0, "die_jia": True},
    {"jian": "tx_hei_dong_xi_ji", "tu": "tx_hei_dong_xi_ji_6zhen",
     "zhen": 6, "fps": 12, "xun_huan": True, "shou_ming": 2.0, "die_jia": True},
    {"jian": "tx_shou_bian_guang_huan", "tu": "tx_shou_bian_guang_huan_6zhen",
     "zhen": 6, "fps": 12, "xun_huan": True, "shou_ming": 2.0, "die_jia": True},
]


def qie_zhen(tp, zhen_shu):
    """横排帧表切帧，返回 (帧图列表, 帧宽, 帧高)。"""
    tu = Image.open(tp).convert("RGBA")
    kuan, gao = tu.size
    if gao == 0 or kuan % zhen_shu != 0:
        raise SystemExit("[duan] %s 宽 %d 不可整除 %d 帧" % (tp.name, kuan, zhen_shu))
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
    return [f.resize((xk, xg), Image.NEAREST if su_fang > 1 else Image.LANCZOS) for f in zhen], xk, xg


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
        if mu.is_dir():
            print("[tiao] %s 目录已存在，跳过" % jian)
            continue
        mu.mkdir(parents=True, exist_ok=True)
        zhen, zhen_kuan, zhen_gao = suo_fang_liang(qie_zhen(SUO / (pei["tu"] + ".png"), pei["zhen"]))
        zhen_shu = len(zhen)
        lie = min(zhen_shu, TU_LI // zhen_kuan)
        hang = math.ceil(zhen_shu / lie)
        at_kuan, at_gao = lie * zhen_kuan, hang * zhen_gao
        tu_ji = Image.new("RGBA", (at_kuan, at_gao), (0, 0, 0, 0))
        for i, f in enumerate(zhen):
            tu_ji.paste(f, ((i % lie) * zhen_kuan, (i // lie) * zhen_gao))
        kuan, gao, bbox = ke_jian_bing_ji(zhen, zhen_kuan, zhen_gao)
        pivot = [(bbox[0] + bbox[2]) / 2.0, (bbox[1] + bbox[3]) / 2.0]
        json_lu = mu / ("texiao_%s.json" % jian)
        png_lu = mu / ("texiao_%s.png" % jian)
        meta = {
            "frames": [
                {
                    "filename": "%s %d" % (jian, i),
                    "frame": {"x": (i % lie) * zhen_kuan, "y": (i // lie) * zhen_gao,
                              "w": zhen_kuan, "h": zhen_gao},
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
                    "id": "pici71/%s" % jian,
                    "name": jian,
                    "fps": pei["fps"],
                    "loop": pei["xun_huan"],
                    "frames": zhen_shu,
                    "frameSize": [zhen_kuan, zhen_gao],
                    "pivot": pivot,
                    "columns": lie,
                    "visible": [kuan, gao],
                    "fit": "native",
                    "lifetime": pei["shou_ming"],
                    "blend": "add" if pei["die_jia"] else "normal",
                    "zIndex": 5,
                    "anchorMode": "center",
                },
            },
        }
        json_lu.write_text(json.dumps(meta, ensure_ascii=False, indent=1), encoding="utf-8")
        tu_ji.save(png_lu)
        hang_str = (
            '\t"%s": {"lu": "res://assets/texiao_pixel/v2/%s/texiao_%s.json", '
            '"kuan": %.1f, "gao": %.1f, "zhen_kuan": %.1f, "zhen_gao": %.1f, '
            '"fps": %.1f, "xun_huan": %s, "chi_xu": %.2f, "die_jia": %s, "z": 5},\n'
            % (jian, jian, jian, kuan, gao, zhen_kuan, zhen_gao, pei["fps"],
               "true" if pei["xun_huan"] else "false", pei["shou_ming"],
               "true" if pei["die_jia"] else "false")
        )
        if ('"%s":' % jian) in biao_wen:
            print("[tiao] %s 已在 ZI_YUAN 表中，跳过登记行" % jian)
        else:
            rows.append(hang_str)
        print("[hao] %s: %d帧 %dx%d fps=%d %s 图集%dx%d 可见%dx%d pivot=%s"
              % (jian, zhen_shu, zhen_kuan, zhen_gao, pei["fps"],
                 "循环" if pei["xun_huan"] else "非循环", at_kuan, at_gao, kuan, gao, pivot))
    if rows:
        xin_wen = biao_wen.rstrip("\n")
        if not xin_wen.endswith("}"):
            raise SystemExit("[duan] te_xiao_ku_zi_yuan.gd 末尾不是 }，请人工检查")
        xin_wen = xin_wen[:-1] + "".join(rows) + "}\n"
        ZI_YUAN_BIAO.write_text(xin_wen, encoding="utf-8")
        print("[xie] ZI_YUAN 追加 %d 行" % len(rows))
    print("PI_CI71_TEXIAO_ZHU_CE_WAN")


if __name__ == "__main__":
    zhu_yao()
