# -*- coding: utf-8 -*-
"""批次 35（2026-12-04）：隐藏技 10 张序列帧贴图特效生成器。

用户提供的 10 张横排等宽序列帧 PNG（透明底，源名 jn_<技>.png 逐字符匹配）
→ 切帧 → 重组为 v2 图集（assets/texiao_pixel/v2/jn_<技>/texiao_jn_<技>.json + .png），
并同步回写 scripts/te_xiao_ku_zi_yuan.gd 的 ZI_YUAN 注册表（bd_* 段尾追加 10 个新键）。
另出 jn_shen_yuan_ning_shi 首帧裁图 guang_huan_shou_zhen.png（深渊凝视常驻静态淡光环专用，
批次 27 常驻被动简化口径：单帧 0.35 透明度贴身跟随，循环图不播）。

与 tools/shengcheng_chuan_zhao_texiao.py（批次 18/32 船招）同法：
素材是外部整图，自带切帧（等宽横排，w % 帧数 == 0 才接受）与可见内容并集统计；
JSON 结构完全对齐 XiangSuTeXiao._du_lu 的解析口径（meta.pixelfx：fps/loop/frameSize/
pivot/visible/fit/lifetime/blend/zIndex/anchorMode）。

体检口径（批次 24 船招同法，注释留档不建文档）：
    12/12 等宽横排（宽均被帧数整除）、真透明底（alpha<10 占比 18%~89%）、
    帧数逐字符匹配清单、无水印无文字；4 张循环素材（不死玄龟/吞噬轮回/生态霸主/
    深渊凝视）逐帧占比一致（帧稳），触发型素材逐帧占比递进属动画生长，判合格。

用法：
    python tools/shengcheng_yin_cang_texiao.py --sucai D:\\新游戏001\\_tmp_batch35

素材来源（批次 35 立项《shen_hai_shi_ji_hidden_10vfx_2ui.zip》）：
    c:/Users/苏/.trae-cn/attachments/…_shen_hai_shi_ji_hidden_10vfx_2ui.zip
    （12 个文件：10 序列帧 + sui_ji_an_niu 96×96 + sui_ji_gao_liang 256×144）
"""
import argparse
import json
import math
import os
import sys

from PIL import Image

TU_LI = 2048          # 图集横向帧数上限的宽度基准（与烘焙工具 SHEET_MAX_W 同口径）
ZHEN_SHANG_XIAN = 256  # 单帧画布上限：本批素材帧宽恰为 256，原尺寸直排
ALPHA_YU = 8          # alpha 阈值：低于它视作透明
ZHI_SHU = 5           # zIndex：与批次 27 主动技图层一致

# 十张序列帧配置：zhen=帧数（横排等宽切分）；xun_huan=循环（奇点坍缩 3 秒黑洞窗口循环，
# 其余一次性播完自毁）；chi_xu=循环特效缺省寿命；suo_ding=pivot 锚点。
PEI_ZHI = [
    {"jian": "jn_qi_dian_tan_suo", "tu": "jn_qi_dian_tan_suo.png", "zhen": 10, "fps": 10,
     "xun_huan": True, "chi_xu": 3.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "奇点坍缩：前 6 帧螺旋吸聚 + 后 4 帧锚点环爆，循环覆盖 3 秒黑洞窗口"},
    {"jian": "jn_wan_yu_chao_zong", "tu": "jn_wan_yu_chao_zong.png", "zhen": 8, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "万鱼朝宗：鱼群漩涡汇聚，一次性 ≈0.67s"},
    {"jian": "jn_shi_zhi_hui_you", "tu": "jn_shi_zhi_hui_you.png", "zhen": 6, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "时之洄游：时钟环洄游展开，一次性 ≈0.5s"},
    {"jian": "jn_shen_hai_ya_qiang", "tu": "jn_shen_hai_ya_qiang.png", "zhen": 8, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "深海压强：压强波两段推进（前 5 帧 + 后 3 帧），一次性 ≈0.67s"},
    {"jian": "jn_yun_xing_hai_xiao", "tu": "jn_yun_xing_hai_xiao.png", "zhen": 12, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "陨星海啸：海啸波横贯全屏，一次性 ≈1.0s"},
    {"jian": "jn_bu_si_xuan_gui", "tu": "jn_bu_si_xuan_gui.png", "zhen": 4, "fps": 10,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "不死玄龟：六边形龟甲纹触发播一轮（免死爆发），帧稳循环素材按一次性播"},
    {"jian": "jn_tun_shi_lun_hui", "tu": "jn_tun_shi_lun_hui.png", "zhen": 4, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "吞噬轮回：轮回涡纹击杀触发短播，帧稳循环素材按一次性播"},
    {"jian": "jn_kong_jian_lie_xi", "tu": "jn_kong_jian_lie_xi.png", "zhen": 6, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "空间裂隙：裂隙撕开扩大，瞬移触发一次性 ≈0.5s"},
    {"jian": "jn_sheng_tai_ba_zhu", "tu": "jn_sheng_tai_ba_zhu.png", "zhen": 4, "fps": 12,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "生态霸主：生机纹样友军召唤/补充时短播，帧稳循环素材按一次性播"},
    {"jian": "jn_shen_yuan_ning_shi", "tu": "jn_shen_yuan_ning_shi.png", "zhen": 4, "fps": 10,
     "xun_huan": False, "chi_xu": 0.0, "die_jia": True, "suo_ding": "center",
     "bei_wang": "深渊凝视：凝视之眼——图集正常入库；运行时常驻表现取首帧静态淡光环"
                 "（批次 27 常驻被动简化口径：0.35 透明度贴身跟随，循环图不播耗性能）"},
]


def qie_zhen(tu, zhen_shu):
    """等宽横排切帧：返回 (帧图列表, 帧宽, 帧高, 是否缩放过)。"""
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
    """单技：读素材→切帧→并集→图集+json 落盘，返回信息字典。深渊凝视另出首帧裁图。"""
    tu = Image.open(os.path.join(su_cai, pei["tu"])).convert("RGBA")
    zhen_lie, zhen_kuan, zhen_gao, suo = qie_zhen(tu, pei["zhen"])
    vx0, vy0, vx1, vy1 = ke_jian_bing_ji(zhen_lie, ALPHA_YU)
    ke_w, ke_h = vx1 - vx0, vy1 - vy0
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
                "id": "jn/.batch35",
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
    # 深渊凝视：首帧裁可见并集 → 静态淡光环贴图（常驻被动专用，循环图不播）
    guang_lu = ""
    if jian == "jn_shen_yuan_ning_shi":
        kuai = zhen_lie[0].crop((vx0, vy0, vx1, vy1))
        guang_lu = os.path.join(mu, "guang_huan_shou_zhen.png")
        kuai.save(guang_lu)
    return {
        "jian": jian, "su_kuan": tu.size[0], "su_gao": tu.size[1],
        "zhen": pei["zhen"], "suo": suo, "zhen_kuan": zhen_kuan, "zhen_gao": zhen_gao,
        "ke_w": ke_w, "ke_h": ke_h, "pivot": zhen_xin, "lie": lie, "hang": hang,
        "tu_kuan": tu_kuan, "tu_gao": tu_gao, "json_lu": json_lu, "png_lu": png_lu,
        "guang_lu": guang_lu,
    }


_PEI_BIAO = {p["jian"]: p for p in PEI_ZHI}


def _pei(jian):
    return _PEI_BIAO[jian]


def _fps(jian):
    return float(_PEI_BIAO[jian]["fps"])


def zi_yuan_hang(xin):
    """按 te_xiao_ku_zi_yuan.gd 既有行格式拼一条注册记录。"""
    jian = xin["jian"]
    pei = _pei(jian)
    return ('\t"%s": {"lu": "res://assets/texiao_pixel/v2/%s/texiao_%s.json", '
            '"kuan": %.1f, "gao": %.1f, "zhen_kuan": %.1f, "zhen_gao": %.1f, '
            '"fps": %.1f, "xun_huan": %s, "chi_xu": %.2f, "die_jia": %s, "z": %d},'
            % (jian, jian, jian, float(xin["ke_w"]), float(xin["ke_h"]),
               float(xin["zhen_kuan"]), float(xin["zhen_gao"]), _fps(jian),
               "true" if pei["xun_huan"] else "false",
               float(pei["chi_xu"]),
               "true" if pei["die_jia"] else "false", ZHI_SHU))


def hui_xie_zi_yuan(gen_root, bao_gao):
    """把报告里的记录回写进 scripts/te_xiao_ku_zi_yuan.gd（新键插在 bd_* 段尾）。"""
    lu = os.path.join(gen_root, "scripts", "te_xiao_ku_zi_yuan.gd")
    with open(lu, encoding="utf-8") as wen:
        yuan = wen.read()
    xin_wen = yuan
    cha_ru_hang = []
    for xin in bao_gao:
        jian = xin["jian"]
        hang = zi_yuan_hang(xin)
        mo = None
        for m in __import__("re").finditer(r'\n\t"%s": \{[^\n]*\},\n' % __import__("re").escape(jian), xin_wen):
            mo = m
        if mo:
            xin_wen = xin_wen[:mo.start()] + "\n" + hang + "\n" + xin_wen[mo.end():]
        else:
            cha_ru_hang.append(hang)
    if cha_ru_hang:
        # 新键插到最后一条 bd_* 之后（保持批次 27 被动段之后连续追加）；找不到锚点就报错人工处理
        import re
        mo = None
        for m in re.finditer(r'\n\t"bd_[a-z_]+": \{[^\n]*\},\n(?!\t"bd_)', xin_wen):
            mo = m
        if mo is None:
            raise SystemExit("[huai] te_xiao_ku_zi_yuan.gd 里找不到 bd_* 段尾锚点，请人工检查")
        xin_wen = xin_wen[:mo.end()] + "\n".join(cha_ru_hang) + "\n" + xin_wen[mo.end():]
    if xin_wen != yuan:
        with open(lu, "w", encoding="utf-8", newline="\n") as wen:
            wen.write(xin_wen)
    return sum(1 for _ in cha_ru_hang)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sucai", default=r"D:\新游戏001\_tmp_batch35", help="横排序列帧所在目录")
    ap.add_argument("--genmu", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                    help="Godot 工程根目录")
    ap.add_argument("--jian", nargs="*", default=None,
                    help="只烘焙 PEI_ZHI 里这些键（缺省全量跑）")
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
        suo_bei = "缩放" if xin["suo"] else "原尺寸直排"
        print("[hao] %-24s 素材 %dx%d → %d 帧 %dx%d（%s） 可见并集 %dx%d pivot %s 图集 %dx%d（%d 列）%s"
              % (xin["jian"], xin["su_kuan"], xin["su_gao"], xin["zhen"], xin["zhen_kuan"],
                 xin["zhen_gao"], suo_bei, xin["ke_w"], xin["ke_h"],
                 "(%.0f,%.0f)" % xin["pivot"], xin["tu_kuan"], xin["tu_gao"], xin["lie"],
                 (" 光环首帧→" + xin["guang_lu"]) if xin["guang_lu"] else ""))
    xin_shu = hui_xie_zi_yuan(can.genmu, bao_gao)
    print("[hao] ZI_YUAN 回写完成：%d 条（其中新增 %d 条）" % (len(bao_gao), xin_shu))
    print("[hao] 下一步：godot --import 重导入图集后再跑门禁")


if __name__ == "__main__":
    main()
