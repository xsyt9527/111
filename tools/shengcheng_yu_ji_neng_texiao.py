# -*- coding: utf-8 -*-
"""批次 27（2026-12-03）：鱼 39 条主动技「本体特效层」序列帧贴图生成器。

用户提供 39 张横排等宽序列帧 PNG（透明底，manifest.json 逐图标注帧数/fps/循环/
主题色）→ 切帧 → 重组为 v2 图集（assets/texiao_pixel/v2/jn_<技能拼音>/texiao_<技能拼音>.json
+ .png），并同步回写 scripts/te_xiao_ku_zi_yuan.gd 的 ZI_YUAN 注册表（39 条新键全量新增，
旧键不动——旧键仍被子层/增强层/反馈层借用播放）。

仿批次 18 tools/shengcheng_chuan_zhao_texiao.py：JSON 结构完全对齐
XiangSuTeXiao._du_lu 的解析口径（meta.pixelfx：fps/loop/frameSize/pivot/visible/
fit/lifetime/blend/zIndex/anchorMode）。帧宽 256 不缩放。

接线口径（批次 27，见 te_xiao_ku.gd 注释）：
  - 本体层播放点改播 jn_<技能拼音> 新键（各 _shi_fang_* 手改）；
  - 子层/错峰增强层（吞星/岁星绽爆/鳞光爆闪）与触发反馈仍播旧键走程序特效库；
  - 图内已带主题色，播放点若有 tint 染色一律不叠加本体层（豁免染色，批次 24 同法）。
  - 强制循环集合：本体调用传 xun_huan:true 但 manifest 标 loop=false 的键，
    JSON 层强制 loop=true（否则非循环贴图播一遍即自毁，窗口期视觉断裂）。
  - 缺省寿命（lifetime）：循环键若调用方不传 chi_xu 会由 _bu_chong 落到 lifetime，
    孔雀幻影（填充模式副本不吃 chi_xu）按旧程序特效 chi_xu 1.4 等价给 1.5；
    其余强制循环键给 2.0 防漏（实际播放点均显式传 chi_xu，不触发）。

另外产出被动简化用的极简淡光环贴图：assets/texiao_pixel/v2/dan_guang_huan/dan_guang_huan.png
（128×128 白色软环，运行时 modulate 0.35 透明度，不注册 ZI_YUAN、不走 v2 管线）。

用法：
    python tools/shengcheng_yu_ji_neng_texiao.py --sucai <39图目录> [--genmu <工程根>]

素材来源：C:/Users/苏/Documents/Trae-CN/temp_20261127_02/yu_active_39/（用户素材，保持原位）
图内已按技能主题色绘制（manifest color_main/color_sub），运行时不再叠加染色。
"""
import argparse
import json
import math
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFilter

MO_REN_SU_CAI = r"C:\Users\苏\Documents\Trae-CN\temp_20261127_02\yu_active_39"
TU_LI = 2048          # 图集横向帧数上限的宽度基准（与烘焙工具 SHEET_MAX_W 同口径）
ZHEN_SHANG_XIAN = 256  # 单帧画布上限（素材本身 256，一般不触发缩放）
ALPHA_YU = 8          # alpha 阈值：低于它视作透明
ZHI_SHU = 5           # zIndex：与批次 18 船招图层一致

# 本体键强制循环：播放点传 xun_huan:true（窗口期循环到 chi_xu 收），但 manifest 标非循环
QIANG_XUN_HUAN = {
    "ruo_dian_dong_cha", "kuang_bao_si_yao", "xue_xing_kuang_re",
    "ying_ju_cheng_long", "lei_bao_zhao_huan", "liu_xing_yue",
}
# 缺省寿命（仅当调用方不传 chi_xu 时被 _bu_chong 兜底）：孔雀幻影走填充模式、
# 副本不吃 chi_xu，按旧程序特效 chi_xu 1.4 等价给 1.5；其余强制循环键 2.0 防漏。
SHOU_MING = {"kong_que_huan_ying": 1.5}
_QIANG_SHOU_MING = 2.0


def qie_zhen(tu, zhen_shu):
    """等宽横排切帧：超 256 宽帧按 0.5 最近邻缩放；返回 (帧图列表, 帧宽, 帧高, 是否缩放)。"""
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
    """单技：读素材→切帧→并集→图集+json 落盘，返回信息字典。"""
    tu = Image.open(os.path.join(su_cai, pei["file"])).convert("RGBA")
    zhen_lie, zhen_kuan, zhen_gao, suo = qie_zhen(tu, pei["frames"])
    vx0, vy0, vx1, vy1 = ke_jian_bing_ji(zhen_lie, ALPHA_YU)
    ke_w, ke_h = vx1 - vx0, vy1 - vy0
    # pivot：全部取可见并集中心（径向爆闪为主；方向性技能播放点传 jiao 全向旋转）
    zhen_xin = (float(vx0) + ke_w * 0.5, float(vy0) + ke_h * 0.5)
    xun_huan = bool(pei["loop"]) or jian in QIANG_XUN_HUAN
    shou_ming = float(SHOU_MING.get(jian, _QIANG_SHOU_MING if jian in QIANG_XUN_HUAN else 0.0))
    # 图集网格排布（单行超 2048 才折行，与烘焙工具同口径）
    lie = max(1, min(pei["frames"], TU_LI // zhen_kuan))
    hang = int(math.ceil(pei["frames"] / float(lie)))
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
            "frameTags": [{"name": "bao", "from": 0, "to": pei["frames"] - 1, "direction": "forward"}],
            "pixelfx": {
                "id": "jn/.batch27",
                "name": jian,
                "fps": pei["fps"],
                "loop": xun_huan,
                "frames": pei["frames"],
                "frameSize": [zhen_kuan, zhen_gao],
                "pivot": [zhen_xin[0], zhen_xin[1]],
                "columns": lie,
                "visible": [ke_w, ke_h],
                "fit": "native",
                "lifetime": shou_ming if xun_huan else 0.0,
                "blend": "add",
                "zIndex": ZHI_SHU,
                "anchorMode": "center",
            },
        },
    }
    mu = os.path.join(shu_mu_lu, "assets", "texiao_pixel", "v2", "jn_" + jian)
    os.makedirs(mu, exist_ok=True)
    json_lu = os.path.join(mu, "texiao_jn_%s.json" % jian)
    png_lu = os.path.join(mu, "texiao_jn_%s.png" % jian)
    with open(json_lu, "w", encoding="utf-8") as wen:
        json.dump(json_jie, wen, ensure_ascii=False, indent=1)
    tu_he.save(png_lu)
    return {
        "jian": jian, "su_kuan": tu.size[0], "su_gao": tu.size[1],
        "zhen": pei["frames"], "suo": suo, "zhen_kuan": zhen_kuan, "zhen_gao": zhen_gao,
        "ke_w": ke_w, "ke_h": ke_h, "pivot": zhen_xin, "lie": lie, "hang": hang,
        "tu_kuan": tu_kuan, "tu_gao": tu_gao, "json_lu": json_lu, "png_lu": png_lu,
        "xun_huan": xun_huan, "shou_ming": shou_ming, "fps": pei["fps"],
    }


def zi_yuan_hang(xin):
    """按 te_xiao_ku_zi_yuan.gd 既有行格式拼一条注册记录。"""
    return ('\t"jn_%s": {"lu": "res://assets/texiao_pixel/v2/jn_%s/texiao_jn_%s.json", '
            '"kuan": %.1f, "gao": %.1f, "zhen_kuan": %.1f, "zhen_gao": %.1f, '
            '"fps": %.1f, "xun_huan": %s, "chi_xu": %.2f, "die_jia": %s, "z": %d},'
            % (xin["jian"], xin["jian"], xin["jian"], float(xin["ke_w"]), float(xin["ke_h"]),
               float(xin["zhen_kuan"]), float(xin["zhen_gao"]), float(xin["fps"]),
               "true" if xin["xun_huan"] else "false",
               float(xin["shou_ming"]), "true", ZHI_SHU))


def hui_xie_zi_yuan(gen_root, bao_gao):
    """把 39 条记录回写进 scripts/te_xiao_ku_zi_yuan.gd（全量新增，插在最后一个 jn_* 之后）。"""
    lu = os.path.join(gen_root, "scripts", "te_xiao_ku_zi_yuan.gd")
    with open(lu, encoding="utf-8") as wen:
        yuan = wen.read()
    xin_wen = yuan
    cha_ru_hang = []
    for xin in bao_gao:
        jian = "jn_" + xin["jian"]
        mo = re.search(r'\n\t"%s": \{[^\n]*\},\n' % re.escape(jian), xin_wen)
        if mo:
            # 已注册（重复跑生成器）：原位替换，保持幂等
            hang = zi_yuan_hang(xin)
            xin_wen = xin_wen[:mo.start()] + "\n" + hang + "\n" + xin_wen[mo.end():]
        else:
            cha_ru_hang.append(zi_yuan_hang(xin))
    if cha_ru_hang:
        # 新键插到最后一条 jn_* 之后（保持 jn 段连续）；找不到锚点就报错人工处理
        mo = re.search(r'\n\t"jn_[a-z_]+": \{[^\n]*\},\n(?!\t"jn_)', xin_wen)
        if mo is None:
            raise SystemExit("[huai] te_xiao_ku_zi_yuan.gd 里找不到 jn_* 段尾锚点，请人工检查")
        xin_wen = xin_wen[:mo.end()] + "\n".join(cha_ru_hang) + "\n" + xin_wen[mo.end():]
    if xin_wen != yuan:
        with open(lu, "w", encoding="utf-8", newline="\n") as wen:
            wen.write(xin_wen)
    return len(cha_ru_hang)


def sheng_dan_guang_huan(gen_root):
    """批次27：被动视觉简化用极简淡光环贴图（128×128 白色软环，运行时 modulate 0.35）。"""
    chi_cun = 128
    tu = Image.new("RGBA", (chi_cun, chi_cun), (0, 0, 0, 0))
    hui = ImageDraw.Draw(tu)
    xin = chi_cun * 0.5
    ban_jing = chi_cun * 0.5 - 8.0
    # 三层描边做软边：宽 10 淡 / 宽 5 中 / 宽 2 实
    for kuan, tou in ((10, 70), (5, 140), (2, 230)):
        hui.arc([xin - ban_jing, xin - ban_jing, xin + ban_jing, xin + ban_jing],
                0, 360, fill=(255, 255, 255, tou), width=kuan)
    tu = tu.filter(ImageFilter.GaussianBlur(1.2))
    mu = os.path.join(gen_root, "assets", "texiao_pixel", "v2", "dan_guang_huan")
    os.makedirs(mu, exist_ok=True)
    lu = os.path.join(mu, "dan_guang_huan.png")
    tu.save(lu)
    return lu


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sucai", default=MO_REN_SU_CAI, help="39 张横排序列帧 + manifest.json 所在目录")
    ap.add_argument("--genmu", default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                    help="Godot 工程根目录")
    can = ap.parse_args()
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    with open(os.path.join(can.sucai, "manifest.json"), encoding="utf-8") as wen:
        ming_dan = json.load(wen)
    bao_gao = []
    for jian, pei in ming_dan.items():
        xin = zhu_kuai(jian, pei, can.sucai, can.genmu)
        bao_gao.append(xin)
        suo_bei = "缩放" if xin["suo"] else "原尺寸直排"
        print("[hao] %-18s 素材 %dx%d → %d 帧 %dx%d（%s） 可见并集 %dx%d 图集 %dx%d（%d 列） 循环=%s 寿命=%.2f"
              % (xin["jian"], xin["su_kuan"], xin["su_gao"], xin["zhen"], xin["zhen_kuan"],
                 xin["zhen_gao"], suo_bei, xin["ke_w"], xin["ke_h"],
                 xin["tu_kuan"], xin["tu_gao"], xin["lie"],
                 "是" if xin["xun_huan"] else "否", xin["shou_ming"]))
    xin_shu = hui_xie_zi_yuan(can.genmu, bao_gao)
    huan_lu = sheng_dan_guang_huan(can.genmu)
    print("[hao] ZI_YUAN 回写完成：39 条 jn_<技能拼音>（其中新增 %d 条）" % xin_shu)
    print("[hao] 淡光环贴图落盘：%s" % huan_lu)
    print("[hao] 下一步：godot --import 重导入图集后再跑门禁")


if __name__ == "__main__":
    main()
