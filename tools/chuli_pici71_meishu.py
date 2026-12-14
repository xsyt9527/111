# -*- coding: utf-8 -*-
"""批次 71：玩家自产 14 鱼种序列帧接入（复制贴图 + 生成 SpriteFrames tres + yuzhong tres 换接线）。

源：C:\\Users\\苏\\Documents\\Trae-CN\\temp_20261127_02\\meishu_71\\yu_zhong\\（横排帧图 <id>_<N>zhen.png）
落位（照抄现有管线口径，同 assets/sucai/shenhai_yu/jian_yu_6zhen.png + data/donghua/jian_yu_6zhen.tres）：
  1. 贴图 → assets/sucai/shenhai_yu/<id>_<N>zhen.png
  2. 动画 → data/donghua/<id>_<N>zhen.tres（AtlasTexture 切帧，"you" 循环 10fps；boss 另有 "gong" 4 帧非循环）
  3. 接线 → data/yuzhong/<id>.tres 的 dong_hua ext_resource 换指向新 tres；
     shen_yuan_li_wei_tan 的 dong_hua/gong_ji_dong_hua 借 qi_yu_6zhen/qi_yu_gong_4zhen 的接线点一并移除。

幂等：重复运行先清理旧产物再重生成，接线替换已到位时跳过。
"""
import os
import shutil

from PIL import Image

YU = [
    # (id, 帧数, 帧宽, 帧高, is_boss)  —— manifest_pici71_art.json 已核
    ("wei_guang_qun_yu", 6, 128, 128, False),
    ("you_guang_jing_die_yu", 6, 128, 128, False),
    ("mao_lian_ti_dao_yu", 6, 192, 192, False),
    ("zhong_lou_deng_yu", 6, 192, 192, False),
    ("ying_guang_dong_nian", 6, 192, 192, False),
    ("ying_guang_sen_lin_yu", 6, 192, 192, False),
    ("shan_hu_du_wei_yu", 6, 192, 192, False),
    ("jing_ci_du_wei_yu", 6, 192, 192, False),
    ("mang_yan_ji_yu", 6, 192, 192, False),
    ("re_quan_pen_kou_yu", 6, 192, 192, False),
    ("he_xin_xun_you_yu", 6, 256, 256, False),
    ("bao_ku_shou_wei_yu", 6, 256, 256, False),
    ("da_wang_wu_zei", 8, 384, 384, True),
    ("shen_yuan_li_wei_tan", 8, 384, 384, True),
]
SUO = r"C:\Users\苏\Documents\Trae-CN\temp_20261127_02\meishu_71\yu_zhong"
XG = r"D:\新游戏001"
SUCAI = os.path.join(XG, "assets", "sucai", "shenhai_yu")
DONG = os.path.join(XG, "data", "donghua")
YUZHONG = os.path.join(XG, "data", "yuzhong")
FPS = 10.0  # manifest：全部 10fps loop 朝右侧面


def shengcheng_donghua_tres(id_, zhen, fw, fh, is_boss):
    """生成 data/donghua/<id>_<N>zhen.tres（照抄 jian_yu_6zhen.tres 口径）。"""
    tu_lu = "res://assets/sucai/shenhai_yu/%s_%dzhen.png" % (id_, zhen)
    rows = ['[gd_resource type="SpriteFrames" format=3]',
            "",
            '[ext_resource type="Texture2D" path="%s" id="1_tiao"]' % tu_lu,
            ""]
    for i in range(zhen):
        rows.append('[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]' % i)
        rows.append("atlas = ExtResource(\"1_tiao\")")
        rows.append("region = Rect2(%d, 0, %d, %d)" % (i * fw, fw, fh))
        rows.append("")

    def zhen_txt(n):
        return ", ".join('{"duration": 1.0, "texture": SubResource("AtlasTexture_%d")}' % i
                         for i in range(n))

    you_txt = '{"frames": [%s], "loop": true, "name": &"you", "speed": %.1f}' % (zhen_txt(zhen), FPS)
    if is_boss:
        # boss 动画：you N 帧循环 + gong 4 帧非循环（对齐 da_wang_wu_zei_1zhen.tres 的 you+gong 同文件口径；
        # gong 4 帧 @10fps = 0.4s，正好卡 yu_npc _bo_gong_ji 咬中 0.4s 回切计时）
        gong_txt = '{"frames": [%s], "loop": false, "name": &"gong", "speed": %.1f}' % (zhen_txt(4), FPS)
        ani_txt = "animations = [%s, %s]" % (you_txt, gong_txt)
    else:
        ani_txt = "animations = [%s]" % you_txt
    rows += ['[resource]', ani_txt, '']
    return "\n".join(rows)


def main():
    assert os.path.isdir(SUO), "源目录不存在：%s" % SUO
    for id_, zhen, fw, fh, is_boss in YU:
        suo_png = os.path.join(SUO, "%s_%dzhen.png" % (id_, zhen))
        assert os.path.isfile(suo_png), "缺源图：%s" % suo_png
        im = Image.open(suo_png)
        assert im.width == fw * zhen and im.height == fh, \
            "%s 尺寸不符：got %dx%d，期望 %dx%d" % (suo_png, im.width, im.height, fw * zhen, fh)

        # 1. 复制贴图
        mu_png = os.path.join(SUCAI, "%s_%dzhen.png" % (id_, zhen))
        shutil.copyfile(suo_png, mu_png)

        # 2. 生成动画 tres
        tres_lu = os.path.join(DONG, "%s_%dzhen.tres" % (id_, zhen))
        with open(tres_lu, "w", encoding="utf-8", newline="\n") as f:
            f.write(shengcheng_donghua_tres(id_, zhen, fw, fh, is_boss))

        # 3. yuzhong tres 换接线
        yz_lu = os.path.join(YUZHONG, "%s.tres" % id_)
        with open(yz_lu, "r", encoding="utf-8") as f:
            txt = f.read()
        xin_dong = "res://data/donghua/%s_%dzhen.tres" % (id_, zhen)
        if is_boss:
            # 替换 dong_hua 与 gong_ji_dong_hua 两个接线点（借帧接线的全部出线）
            if id_ == "shen_yuan_li_wei_tan":
                jie = ["res://data/donghua/qi_yu_6zhen.tres",
                       "res://data/donghua/qi_yu_gong_4zhen.tres"]
            else:
                jie = ["res://data/donghua/da_wang_wu_zei_1zhen.tres"]
            for j in jie:
                txt = txt.replace(j, xin_dong)
            assert "qi_yu" not in txt, "%s 仍残留旗鱼借帧接线" % yz_lu
        else:
            txt = txt.replace("res://data/donghua/%s_1zhen.tres" % id_, xin_dong)
            assert txt.count(xin_dong) == 1, "%s 接线替换异常" % yz_lu
        with open(yz_lu, "w", encoding="utf-8", newline="\n") as f:
            f.write(txt)
        print("OK %s -> %dzhen(%dx%d)%s" % (id_, zhen, fw, fh, " boss" if is_boss else ""))
    print("PI_CI71_MEISHU_CHULI_WAN: %d 鱼种落位" % len(YU))


if __name__ == "__main__":
    main()
