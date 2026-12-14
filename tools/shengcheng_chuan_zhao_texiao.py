# -*- coding: utf-8 -*-
"""批次 18（2026-12-03）：机械船八招「招式本体」贴图特效生成器。

用户提供的 8 张横排等宽序列帧 PNG（透明底）→ 切帧 → 重组为 v2 图集
（assets/texiao_pixel/v2/chuan_<招>/texiao_<招>.json + .png），
并同步回写 scripts/te_xiao_ku_zi_yuan.gd 的 ZI_YUAN 注册表（替换 6 个旧键、
补入 chuan_yu_wang / chuan_dao_dan 两个新键）。

与 tools/texiao/hong_bei_texiao_v2.py 的差异：素材是外部整图而不是 pixelfx
库片段，所以本脚本自带切帧（等宽横排，w % 帧数 == 0 才接受）与可见内容
并集统计；JSON 结构完全对齐 XiangSuTeXiao._du_lu 的解析口径（meta.pixelfx：
fps/loop/frameSize/pivot/visible/fit/lifetime/blend/zIndex/anchorMode）。

用法：
    python tools/shengcheng_chuan_zhao_texiao.py                 # 默认素材目录
    python tools/shengcheng_chuan_zhao_texiao.py --sucai <目录>  # 指定素材目录

素材来源（批次 18 立项《Gemini图任务_船招式特效.md》）：
    C:/Users/苏/Documents/Trae-CN/temp_20261127_02/chuan_vfx_8/（用户素材，保持原位）
四船主题色（图内已按主题色绘制，运行时不再叠加船色染色）：
    鱼叉船钢青 #8CE6FF / 渔网船琥珀 #FFB859 / 导弹舰猩红 #FF7366 / 航母电磁紫 #B88CFF
"""
import argparse
import json
import math
import os
import re
import sys

from PIL import Image

MO_REN_SU_CAI = r"C:\Users\苏\Documents\Trae-CN\temp_20261127_02\chuan_vfx_8"
TU_LI = 2048          # 图集横向帧数上限的宽度基准（与烘焙工具 SHEET_MAX_W 同口径）
ZHEN_SHANG_XIAN = 256  # 单帧画布上限（lei=full 口径）：512 素材按 0.5 最近邻缩到 256
ALPHA_YU = 8          # alpha 阈值：低于它视作透明
ZHI_SHU = 5           # zIndex：与批次 16 船招图层一致

# 八招配置：zhen=帧数（横排等宽切分）；xun_huan=循环（探照灯/声呐/导弹推进循环，
# 其余一次性）；chi_xu=循环特效缺省寿命（导弹为 0：弹体节点随命中手动回收，
# 见 _bu_chong 注释「0 且循环 = 调用方负责释放」）；suo_ding=pivot 锚点。
PEI_ZHI = [
    {"jian": "chuan_zha_dan", "tu": "chuan_zha_dan.png", "zhen": 12, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "深水炸弹爆炸：中心对称，直径=爆炸判定圈"},
    {"jian": "chuan_chuan_mao", "tu": "chuan_chuan_mao.png", "zhen": 10, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": False, "suo_ding": "center",
     "bei_wang": "船锚横扫：以帧心为轴扫弧，宽度=外径"},
    {"jian": "chuan_tan_zhao", "tu": "chuan_tan_zhao.png", "zhen": 6, "fps": 10,
     "xun_huan": True, "chi_xu": 1.40, "die_jia": True, "suo_ding": "left",
     "bei_wang": "探照灯光锥：锥尖朝左、pivot 左中，循环+按扫描时长淡出"},
    {"jian": "chuan_yu_cha", "tu": "chuan_yu_cha.png", "zhen": 10, "fps": 15,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": False, "suo_ding": "left",
     "bei_wang": "鱼叉：弹头朝右、pivot 左中，长度=射程"},
    {"jian": "chuan_ji_zai_ji", "tu": "chuan_ji_zai_ji.png", "zhen": 10, "fps": 15,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": False, "suo_ding": "center",
     "bei_wang": "舰载机俯冲：素材沿 -45° 对角穿越，播放侧旋转 +45° 对齐走廊"},
    {"jian": "chuan_sheng_na", "tu": "chuan_sheng_na.png", "zhen": 10, "fps": 15,
     "xun_huan": True, "chi_xu": 1.70, "die_jia": False, "suo_ding": "center",
     "bei_wang": "声呐爆波：同心环扩散，循环 + 1.7s 淡出"},
    {"jian": "chuan_yu_wang", "tu": "chuan_yu_wang.png", "zhen": 8, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": False, "suo_ding": "center",
     "bei_wang": "渔网罩杀：落网→收网一次性，直径=网罩判定圈"},
    {"jian": "chuan_dao_dan", "tu": "chuan_dao_dan.png", "zhen": 8, "fps": 12,
     "xun_huan": True, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "追踪导弹：弹体推进循环，随弹道逐帧同步、命中/沉没手动回收"},
    # —— 批次 32：第五艘猎杀舰双招（素材 shen_hai_shi_ji_chuan_*.png，深渊金 #FFD24A 涂装）——
    {"jian": "chuan_dian_mai_chong_ji", "tu": "shen_hai_shi_ji_chuan_dian_mai_chong_ji.png",
     "zhen": 10, "fps": 15, "pi_id": "chuan/.batch32",
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "电磁脉冲：环状 EMP 波中心炸开外扩消散，一次性播完 ≈0.67s；"
                 "直径 = DIAN_MAI_BAN_JING 判定圈（俯视环爆，无朝向）"},
    {"jian": "chuan_gui_dao_da_ji", "tu": "shen_hai_shi_ji_chuan_gui_dao_da_ji.png",
     "zhen": 10, "fps": 15, "pi_id": "chuan/.batch32",
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "轨道打击：光柱水平横贯帧宽，蓄力→扫射→消散；"
                 "贴图水平方向，播放侧按走廊 _gui_dao_fang.angle() 旋转对齐，"
                 "10 帧 @15fps ≈0.67s ≈ GUI_DAO_SAO_SHI_CHANG 扫过窗口，一次性最自然"},
]


def qie_zhen(tu, zhen_shu):
    """等宽横排切帧：512 宽帧按 0.5 最近邻缩到 256；返回 (帧图列表, 帧宽, 帧高)。"""
    kuan, gao = tu.size
    if kuan % zhen_shu != 0:
        raise SystemExit("[huai] %s 宽 %d 不能被 %d 帧整除，拒绝猜测切帧" % (tu.filename, kuan, zhen_shu))
    zhen_kuan = kuan // zhen_shu
    suo = zhen_kuan > ZHEN_SHANG_XIAN
    zhen_lie = []
    for i in range(zhen_shu):
        kuai = tu.crop((i * zhen_kuan, 0, (i + 1) * zhen_kuan, gao))
        if suo:
            kuai = kuai.resize((ZHEN_SHANG_XIAN, int(gao * ZHEN_SHANG_XIAN / zhen_kuan)),
                               Image.NEAREST)
        zhen_lie.append(kuai)
    return zhen_lie, zhen_lie[0].size[0], zhen_lie[0].size[1], suo


def ke_jian_bing_ji(zhen_lie, yu):
    """所有帧 alpha 并集 bbox（x0, y0, x1, y1）；全空报坏图。"""
    x0 = y0 = 10 ** 9
    x1 = y1 = -10 ** 9
    for kuai in zhen_lie:
        box = kuai.getchannel("A").point(lambda a: 255 if a > yu else 0).getbbox()
        if box is None:
            continue
        x0 = min(x0, box[0])
        y0 = min(y0, box[1])
        x1 = max(x1, box[2])
        y1 = max(y1, box[3])
    if x1 < 0:
        raise SystemExit("[huai] 全帧空白，拒绝生成")
    return x0, y0, x1, y1


def zhu_kuai(jian, pei, su_cai, shu_mu_lu):
    """单招：读素材→切帧→并集→图集+json 落盘，返回信息字典。"""
    tu = Image.open(os.path.join(su_cai, pei["tu"])).convert("RGBA")
    zhen_lie, zhen_kuan, zhen_gao, suo = qie_zhen(tu, pei["zhen"])
    vx0, vy0, vx1, vy1 = ke_jian_bing_ji(zhen_lie, ALPHA_YU)
    ke_w, ke_h = vx1 - vx0, vy1 - vy0
    # pivot：left=可见并集左中（锥尖/弹头为原点），center=可见并集中心
    if pei["suo_ding"] == "left":
        zhen_xin = (float(vx0), float(vy0) + ke_h * 0.5)
    else:
        zhen_xin = (float(vx0) + ke_w * 0.5, float(vy0) + ke_h * 0.5)
    # 图集网格排布（单行超 2048 才折行，与烘焙工具同口径）
    lie = max(1, min(pei["zhen"], TU_LI // zhen_kuan))
    hang = int(math.ceil(pei["zhen"] / float(lie)))
    tu_kuan, tu_gao = lie * zhen_kuan, hang * zhen_gao
    tu_he = Image.new("RGBA", (tu_kuan, tu_gao), (0, 0, 0, 0))
    zhen_jie = []
    shi_chang = int(round(1000.0 / pei["fps"]))
    for i, kuai in enumerate(zhen_lie):
        x, y = (i % lie) * zhen_kuan, (i // lie) * zhen_gao
        tu_he.paste(kuai, (x, y))
        zhen_jie.append({
            "filename": "%s %d" % (jian, i),
            "frame": {"x": x, "y": y, "w": zhen_kuan, "h": zhen_gao},
            "rotated": False, "trimmed": False,
            "spriteSourceSize": {"x": 0, "y": 0, "w": zhen_kuan, "h": zhen_gao},
            "sourceSize": {"w": zhen_kuan, "h": zhen_gao},
            "duration": shi_chang,
        })
    json_jie = {
        "frames": zhen_jie,
        "meta": {
            "app": "https://github.com/patch-gg/pixelfx",
            "version": "1",
            "image": "texiao_%s.png" % jian,
            "format": "RGBA8888",
            "size": {"w": tu_kuan, "h": tu_gao},
            "scale": "1",
            "frameTags": [{"name": "bao", "from": 0, "to": pei["zhen"] - 1, "direction": "forward"}],
            "pixelfx": {
                "id": pei.get("pi_id", "chuan/.batch18"),
                "name": jian,
                "fps": pei["fps"],
                "loop": bool(pei["xun_huan"]),
                "frames": pei["zhen"],
                "frameSize": [zhen_kuan, zhen_gao],
                "pivot": [zhen_xin[0], zhen_xin[1]],
                "columns": lie,
                "visible": [ke_w, ke_h],
                "fit": "native",
                "lifetime": float(pei["chi_xu"]) if pei["xun_huan"] else 0.0,
                "blend": "normal",
                "zIndex": ZHI_SHU,
                "anchorMode": pei["suo_ding"],
            },
        },
    }
    mu = os.path.join(shu_mu_lu, "assets", "texiao_pixel", "v2", jian)
    os.makedirs(mu, exist_ok=True)
    json_lu = os.path.join(mu, "texiao_%s.json" % jian)
    png_lu = os.path.join(mu, "texiao_%s.png" % jian)
    with open(json_lu, "w", encoding="utf-8") as wen:
        json.dump(json_jie, wen, ensure_ascii=False, indent=1)
    tu_he.save(png_lu)
    return {
        "jian": jian, "su_kuan": tu.size[0], "su_gao": tu.size[1],
        "zhen": pei["zhen"], "suo": suo, "zhen_kuan": zhen_kuan, "zhen_gao": zhen_gao,
        "ke_w": ke_w, "ke_h": ke_h, "pivot": zhen_xin, "lie": lie, "hang": hang,
        "tu_kuan": tu_kuan, "tu_gao": tu_gao, "json_lu": json_lu, "png_lu": png_lu,
    }


def zi_yuan_hang(xin):
    """按 te_xiao_ku_zi_yuan.gd 既有行格式拼一条注册记录。"""
    return ('\t"%s": {"lu": "res://assets/texiao_pixel/v2/%s/texiao_%s.json", '
            '"kuan": %.1f, "gao": %.1f, "zhen_kuan": %.1f, "zhen_gao": %.1f, '
            '"fps": %.1f, "xun_huan": %s, "chi_xu": %.2f, "die_jia": %s, "z": %d},'
            % (xin["jian"], xin["jian"], xin["jian"], float(xin["ke_w"]), float(xin["ke_h"]),
               float(xin["zhen_kuan"]), float(xin["zhen_gao"]), 0.0 + _fps(xin["jian"]),
               "true" if _pei(xin["jian"])["xun_huan"] else "false",
               float(_pei(xin["jian"])["chi_xu"]),
               "true" if _pei(xin["jian"])["die_jia"] else "false", ZHI_SHU))


_PEI_BIAO = {p["jian"]: p for p in PEI_ZHI}


def _pei(jian):
    return _PEI_BIAO[jian]


def _fps(jian):
    return float(_PEI_BIAO[jian]["fps"])


def hui_xie_zi_yuan(gen_root, bao_gao):
    """把报告里的记录回写进 scripts/te_xiao_ku_zi_yuan.gd（旧键原位替换、新键插在 chuan 段尾）。"""
    lu = os.path.join(gen_root, "scripts", "te_xiao_ku_zi_yuan.gd")
    with open(lu, encoding="utf-8") as wen:
        yuan = wen.read()
    xin_wen = yuan
    cha_ru_hang = []
    for xin in bao_gao:
        jian = xin["jian"]
        hang = zi_yuan_hang(xin)
        mo = re.search(r'\n\t"%s": \{[^\n]*\},\n' % re.escape(jian), xin_wen)
        if mo:
            xin_wen = xin_wen[:mo.start()] + "\n" + hang + "\n" + xin_wen[mo.end():]
        else:
            cha_ru_hang.append(hang)
    if cha_ru_hang:
        # 新键插到最后一条 chuan_* 之后（保持 chuan 段连续）；找不到锚点就报错人工处理
        mo = re.search(r'\n\t"chuan_[a-z_]+": \{[^\n]*\},\n(?!\t"chuan_)', xin_wen)
        if mo is None:
            raise SystemExit("[huai] te_xiao_ku_zi_yuan.gd 里找不到 chuan_* 段尾锚点，请人工检查")
        xin_wen = xin_wen[:mo.end()] + "\n".join(cha_ru_hang) + "\n" + xin_wen[mo.end():]
    if xin_wen != yuan:
        with open(lu, "w", encoding="utf-8", newline="\n") as wen:
            wen.write(xin_wen)
    return sum(1 for _ in cha_ru_hang)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sucai", default=MO_REN_SU_CAI, help="横排序列帧所在目录")
    ap.add_argument("--genmu", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                    help="Godot 工程根目录")
    ap.add_argument("--jian", nargs="*", default=None,
                    help="只烘焙 PEI_ZHI 里这些键（缺省全量跑，批次 32 起新键单独跑用）")
    can = ap.parse_args()
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    pei_lie = PEI_ZHI if can.jian is None else [p for p in PEI_ZHI if p["jian"] in set(can.jian)]
    wei_zhi = set(p["jian"] for p in pei_lie)
    diu = set(can.jian) - wei_zhi if can.jian is not None else set()
    if diu:
        raise SystemExit("[huai] --jian 里有 PEI_ZHI 没有的键: %s" % sorted(diu))
    bao_gao = []
    for pei in pei_lie:
        xin = zhu_kuai(pei["jian"], pei, can.sucai, can.genmu)
        bao_gao.append(xin)
        suo_bei = "512→0.5 最近邻缩放" if xin["suo"] else "原尺寸直排"
        print("[hao] %-16s 素材 %dx%d → %d 帧 %dx%d（%s） 可见并集 %dx%d pivot %s 图集 %dx%d（%d 列）"
              % (xin["jian"], xin["su_kuan"], xin["su_gao"], xin["zhen"], xin["zhen_kuan"],
                 xin["zhen_gao"], suo_bei, xin["ke_w"], xin["ke_h"],
                 "(%.0f,%.0f)" % xin["pivot"], xin["tu_kuan"], xin["tu_gao"], xin["lie"]))
    xin_shu = hui_xie_zi_yuan(can.genmu, bao_gao)
    print("[hao] ZI_YUAN 回写完成：%d 条（其中新增 %d 条）" % (len(bao_gao), xin_shu))
    print("[hao] 下一步：godot --import 重导入图集后再跑门禁")


if __name__ == "__main__":
    main()
