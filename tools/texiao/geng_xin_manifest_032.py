# -*- coding: utf-8 -*-
"""TASK-032 manifest 更新：删孤儿 3 键 + 主动替换 5 处 + 新增被动专属 32 键。"""
import json
from pathlib import Path

M = Path(r"D:\新游戏001\tools\texiao\manifest_v2.json")
m = json.loads(M.read_text(encoding="utf-8"))

# 1) 删除孤儿（宿主巨口鱼已砍，代码 0 调用）
SHAN = ["tao_tie", "lie_kou", "she_hun"]
m = [e for e in m if e["key"] not in SHAN]

# 2) 主动替换（名不符实的 5 处）
GAI = {
    "jn_xue_xing": {  # 血腥狂热：healing-bloom（花开）→ 新写血雾
        "id": "status/blood-mist", "palette": ["#1c0608", "#4a0a12", "#7e1220", "#b8202e", "#e04340", "#ff8a70", "#ffd8c0"],
        "fps": 12, "max_shi_chang": 1.15, "blend": "add", "lei": "normal", "pivot": "center",
    },
    "jn_kuang_bao": {  # 狂暴撕咬：sunburst（圣芒）→ 新写三连爪痕
        "id": "melee/rage-claw", "palette": ["#26060a", "#5e0e1a", "#96324a", "#c85870", "#e8889c", "#ffc0cc", "#fff0f4"],
        "fps": 15, "max_shi_chang": 0.8, "blend": "add", "lei": "normal", "pivot": "center",
    },
    "jn_qian_fu": {  # 潜伏突袭：poof（死亡烟雾）→ 新写暗影裹身红眼
        "id": "shadow/ambush-veil", "palette": ["#04140e", "#0a2a1c", "#12503a", "#1c7a58", "#2aa87a", "#6ae0b0", "#d0fff0"],
        "fps": 12, "max_shi_chang": 0.95, "blend": "add", "lei": "normal", "pivot": "center",
    },
    "you_ling": {  # 幽灵齐射：cannonball（炮弹）→ 幽蓝弹幕
        "id": "arcane/arcane-missiles", "palette": ["#06101e", "#0c2440", "#144070", "#1c64a8", "#3a92d8", "#8cc8f4", "#d4ecff"],
        "fps": 15, "max_shi_chang": 1.0, "blend": "add", "lei": "normal", "pivot": "center",
    },
    "kong_jian": {  # 空间裂缝：energy-disc（能量盘）→ 新写裂隙撕开
        "id": "shadow/rift-tear", "palette": ["#05030a", "#0b1420", "#1c1035", "#3a2260", "#6a2bb5", "#a86aff", "#e8d8ff"],
        "fps": 15, "max_shi_chang": 0.85, "blend": "add", "lei": "normal", "pivot": "left",
    },
}
for e in m:
    if e["key"] in GAI:
        g = GAI[e["key"]]
        e.update(g)
        e.pop("opts", None)
        e.pop("loop", None)
        e.pop("xun_huan", None)

# 3) 新增被动专属键（bd_ 前缀）：27 进化 + 5 通用（雷眼/极光轨迹/暴食连锁沿用已有键）
def bd(key, fxid, palette, fps, shi_chang, blend="add", lei="normal", pivot="center", loop=False, opts=None):
    e = {"key": key, "id": fxid, "palette": palette, "fps": fps, "max_shi_chang": shi_chang,
         "blend": blend, "lei": lei, "pivot": pivot}
    if loop:
        e["loop"] = True
    if opts:
        e["opts"] = opts
    return e

XIN = [
    # —— 进化被动（P0 27 条）——
    bd("bd_ning_jiao_tan_fu", "nature/gel-bounce", ["#3a0a1e", "#7a1238", "#c4245a", "#f04e86", "#ff8ab0", "#ffc8da", "#fff0f4"], 12, 0.9, "normal"),
    bd("bd_ji_yin_she_lu", "arcane/dna-spiral", ["#062428", "#0a4a50", "#0f7078", "#1898a2", "#20c4d0", "#5ae8f4", "#ffffff"], 12, 1.7),
    bd("bd_xie_ya_ji_dong", "water/water-jet", ["#04161e", "#0c3442", "#12606e", "#1a8a9a", "#2ab4c4", "#5ae0ec", "#d8f8ff"], 15, 0.7, "normal", "normal", "left"),
    bd("bd_duo_tou_rong_cuo", "lightning/head-regrow", ["#061a24", "#0c3a48", "#12586a", "#1a7a90", "#24a0b8", "#4ed0e4", "#d8fbff"], 12, 0.85),
    bd("bd_ming_lei_lin", "scifi/energy-core", "electric", 12, 1.4),
    bd("bd_jin_shu_chi_li", "scifi/force-field", ["#1e1a2e", "#3a3448", "#5a5268", "#7a7088", "#9a92a8", "#b9a7e8", "#e8e4f4"], 12, 1.1),
    bd("bd_ye_cha_fan", "fire/ghost-trail", ["#160826", "#32104a", "#54206e", "#7a3496", "#a44cc0", "#cc7ae4", "#eeb0ff"], 12, 0.75),
    bd("bd_hua_xiang_yi", "status/haste", ["#0a2018", "#103a28", "#185040", "#207a5c", "#2aa87a", "#6ae0b0", "#d0fff0"], 15, 1.2, "add", "normal", "center", True),
    bd("bd_you_ling_chuan_hai", "shadow/grasping-hands", ["#061a2e", "#0c3a58", "#125a80", "#1a7ca8", "#2a9cd0", "#5ac8ff", "#d8f4ff"], 10, 1.4),
    bd("bd_wang_ling_gu_qu", "spawn/bone-reform", ["#101a26", "#2a3a48", "#5a7080", "#8ea0b0", "#c0ccd8", "#e8f0f6", "#ffffff"], 12, 1.0),
    bd("bd_lie_kong_bu", "arcane/blink-step", ["#061824", "#0c3050", "#123c58", "#4ad8d0", "#7ce8e8", "#c8f8f8", "#ffffff"], 15, 0.62),
    bd("bd_po_jia_long_lin", "impacts/armor-crack", ["#0c2430", "#123a48", "#1c5460", "#2a7a80", "#3aa8a0", "#6fe3d0", "#d0fff0"], 15, 0.75),
    bd("bd_gong_sheng_hai_kui", "nature/anemone-puff", ["#3a0a1e", "#7a1238", "#c4245a", "#f04e86", "#ff8fa3", "#ffc0cc", "#fff0f4"], 12, 0.95, "normal"),
    bd("bd_jin_shen_ji_ma", "scifi/emp-blast", ["#06240a", "#0a4a14", "#0f701e", "#189828", "#20c434", "#5ae854", "#d0ffb0"], 12, 0.7, "add", "small"),
    bd("bd_she_fa_pen_du", "nature/acid-splash", "poison", 12, 0.8, "normal"),
    bd("bd_shun_feng_yi", "status/haste", ["#0a2018", "#103a28", "#185040", "#207a5c", "#2aa87a", "#6ae0b0", "#d0fff0"], 15, 1.6, "add", "normal", "center", True),
    bd("bd_gu_zhi_zhong_jia", "impacts/shield-block", ["#3a3020", "#5c5038", "#7e7050", "#a29470", "#c4b890", "#e6dcbe", "#ffffff"], 15, 0.9),
    bd("bd_you_ming_ti", "shadow/dark-veil", ["#060a12", "#0c1420", "#16243a", "#1e3050", "#283c60", "#34506c", "#4a6484"], 10, 3.0, "normal", "normal", "center", True, {"eye": "#5fe0a8"}),
    bd("bd_xing_zuo_yu_hui", "arcane/star-veil", ["#0a0c1e", "#161a3c", "#262e6e", "#3a46a0", "#4a5cd0", "#6a7bff", "#c0ccff"], 10, 1.0, "add", "normal", "center", True, {"gold": "#ffb43c"}),
    bd("bd_bao_lie_ti_zhi", "impacts/crit-hit", ["#0c2430", "#1c5460", "#2a8a90", "#3ab8c0", "#5ae8f4", "#a8f0ff", "#ffffff"], 15, 0.5),
    bd("bd_xian_shan_zhi_bei", "nature/mountain-guard", ["#080e18", "#101a26", "#182840", "#243a58", "#345074", "#4a688c", "#687fa8"], 8, 3.0, "normal", "normal", "center", True, {"gold": "#ffb43c"}),
    bd("bd_shen_yuan_zhuang_jia", "scifi/force-field", ["#02060f", "#04102a", "#082050", "#0c3080", "#1648b0", "#3a7ce0", "#8cc4ff"], 10, 0.9),
    bd("bd_xing_yu_ling_yu", "shadow/black-hole", ["#02040a", "#050a18", "#081430", "#0c2050", "#123478", "#1c50b0", "#6a7bff"], 10, 4.0, "add", "full", "center", True),
    bd("bd_ju_qun", "arcane/swarm-link", ["#0a2018", "#103a28", "#185040", "#207a5c", "#2aa87a", "#6ae0b0", "#d0fff0"], 10, 2.0, "add", "normal", "center", True, {"gold": "#ffb43c"}),
    bd("bd_xing_chuan_bo_san", "nature/spore-burst", ["#160a20", "#320e46", "#561a72", "#7e2a9e", "#ac48c8", "#d68ae8", "#f4ccff"], 10, 1.2, "normal"),
    bd("bd_ying_lin_fan_ji", "impacts/scale-reflect", ["#0e1420", "#1e2c40", "#3e5068", "#5f7490", "#8ba4b8", "#c0d4e4", "#f4faff"], 12, 0.65),
    bd("bd_du_ji_hu_ti", "nature/thorns", "poison", 10, 1.2),
    # —— 通用被动（5 条新做；雷眼/极光/暴食连锁沿用已有键）——
    bd("bd_du_xian", "nature/toxic-puddle", "poison", 12, 0.9, "normal"),
    bd("bd_jue_jing_fan_yao", "impacts/crit-hit", ["#140408", "#330810", "#5e0e1a", "#8c1628", "#b82434", "#e04850", "#ff8a80"], 15, 0.6),
    bd("bd_shen_shang_xian", "status/haste", ["#2a0a04", "#5c1a08", "#8c2c10", "#c04818", "#f07028", "#ffa050", "#ffd8b0"], 15, 1.5, "add", "normal", "center", True),
    bd("bd_tan_shi_hui_fu", "nature/healing-bloom", "heal", 12, 1.2),
    bd("bd_yin_ni_qi_xi", "shadow/dim-veil", ["#0c1016", "#141a22", "#1e2630", "#28323e", "#34404e", "#445062", "#586878"], 8, 2.8, "normal", "normal", "center", True),
]
m = [e for e in m if e["key"] not in {x["key"] for x in XIN}] + XIN

M.write_text(json.dumps(m, ensure_ascii=True, indent=2) + "\n", encoding="utf-8")
print(f"manifest 更新完成：共 {len(m)} 条（删 {len(SHAN)}、改 {len(GAI)}、增 {len(XIN)}）")
