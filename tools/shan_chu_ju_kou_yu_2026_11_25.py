# -*- coding: utf-8 -*-
"""删除巨口鱼（ju_kou_yu）全链路：鱼种 + 3 进化 + 6 专属技 + 素材 + 测试迁移。

背景：2026-11-25 新美术包缺巨口鱼（静态/游动/攻击 + 3 张进化图），用户拍板
「巨口鱼删除了不要了」。与 TASK-030 删铜眼鱼/暗影剑鱼同口径。

删除对象：
- 鱼种：data/yuzhong/ju_kou_yu.tres、data/xingtai/ju_kou_yu.tres
- 进化：data/jinhua/{tao_tie_tun_hai_shou, shen_yuan_lie_kou_guai, ling_hun_xi_shi_zhe}.tres
- 专属技 6 条：data/nengli/{tao_tie_ju_tun, gang_tie_liao_ya, lie_kou_xian_jing,
  ji_ci_kou_nei, she_hun, kong_ju_zhi_kou}.tres（3 主动 + 3 被动）
- 素材：鱼静态/4帧游动/攻击横条、3 进化静态/_6zhen、6 技能图标（sucai + sucai_classic）
- 动画：data/donghua/ju_kou_yu_4zhen.tres、ju_kou_yu_gong_4zhen.tres、jinhua_{trio}_6zhen.tres
- 模块：scripts/zhuan_shu_ku/ju_kou_yu.gd；场景测试 tests/ce_zhuanshu_ju_kou_yu.gd(+.uid/.tscn)

代码引用清理（9 处）：
- yu.gd 虚影映射、tu_jian.gd 鱼卡清单、cun_dang.gd 形态注册表（12→11 选角池 10→9）、
  zhuan_shu_ku.gd 模块清单、neng_li_ku.gd 专属技清单（91→85，主动 42→39、被动 49→46、专属 60→54）、
  te_xiao_ku.gd JI_NENG_KU 三个孤儿键、Main.tscn 刷怪鱼种数组
测试迁移：
- ce_shu_ju：数量断言 91/60/42/49/30→85/54/39/46/27，鱼种 9→8，形态表 10→9，
  能力映射字典/攻击帧字典去掉巨口鱼条目
- ce_jie_suo：形态表 10→9，去巨口鱼解锁断言（成就值 200 档随鱼删除）
- ce_panding：潜伏突袭 NPC 用例改「合成载体」（zong_yu.duplicate + 挂 qian_fu_tu_xi），
  进化专属被动图标契约 30→27
保留不动：
- pixelfx v2 资产与注册表（te_xiao_ku_zi_yuan.gd 89 键、84 套 PNG 原样，孤儿键无害）
- qian_fu_tu_xi（潜伏突袭）：通用池能力，玩家三选一仍可用，仅脱离巨口鱼载体
- 存档兼容已由现有守卫覆盖：未知形态回退默认（cun_dang 读档 _zhao_xing_tai 判空）、
  未知进化/技能按 JinHuaKu.zhao/shi_zhuan_shu 守卫忽略
用法：python -I tools/shan_chu_ju_kou_yu_2026_11_25.py   （幂等）
"""

from __future__ import annotations

import sys
from pathlib import Path

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

GEN = Path(__file__).resolve().parents[1]
ALPHA = None  # 占位说明：本脚本无图片处理


def bu_ding(xiang_dui: str, jiu: str, xin: str, ke_tiao_guo: bool = False) -> None:
    """逐字替换（CRLF 自动兼容；已应用跳过；待替换片段必须唯一）。

    ke_tiao_guo：链式补丁容错——jiu 与 xin 都不在文件里说明状态已越过本补丁，静默跳过。
    """
    path = GEN / xiang_dui
    data = path.read_bytes()
    jiu_b, xin_b = jiu.encode("utf-8"), xin.encode("utf-8")
    if jiu_b not in data and b"\r\n" in data and "\n" in jiu:
        jiu_b = jiu.replace("\n", "\r\n").encode("utf-8")
        xin_b = xin.replace("\n", "\r\n").encode("utf-8")
    if jiu_b not in data:
        if xin_b in data:
            print(f"  跳过（已应用）：{xiang_dui}")
        elif ke_tiao_guo:
            print(f"  跳过（状态已越过）：{xiang_dui}")
        else:
            raise AssertionError(f"{xiang_dui} 找不到待替换片段：{jiu[:60]}…")
        return
    shu = data.count(jiu_b)
    assert shu == 1, f"{xiang_dui} 待替换片段出现 {shu} 次（需唯一）：{jiu[:60]}…"
    path.write_bytes(data.replace(jiu_b, xin_b))
    print(f"  补丁：{xiang_dui}")


def shan_chu(xiang_dui: str) -> None:
    p = GEN / xiang_dui
    if p.exists():
        p.unlink()
        print(f"  删除：{xiang_dui}")
    else:
        print(f"  跳过（不存在）：{xiang_dui}")


YU_ZHONG = "ju_kou_yu"
JIN_HUA_3 = ["tao_tie_tun_hai_shou", "shen_yuan_lie_kou_guai", "ling_hun_xi_shi_zhe"]
NENG_LI_6 = ["tao_tie_ju_tun", "gang_tie_liao_ya", "lie_kou_xian_jing",
             "ji_ci_kou_nei", "she_hun", "kong_ju_zhi_kou"]


def shan_wen_jian() -> None:
    print("== 1) 删除数据/素材/测试文件 ==")
    shan_chu(f"data/yuzhong/{YU_ZHONG}.tres")
    shan_chu(f"data/xingtai/{YU_ZHONG}.tres")
    for j in JIN_HUA_3:
        shan_chu(f"data/jinhua/{j}.tres")
        shan_chu(f"data/donghua/jinhua_{j}_6zhen.tres")
    for n in NENG_LI_6:
        shan_chu(f"data/nengli/{n}.tres")
        for tb in ("assets/sucai/tubiao", "assets/sucai_classic/tubiao"):
            shan_chu(f"{tb}/{n}.png")
            shan_chu(f"{tb}/{n}.png.import")
    shan_chu(f"data/donghua/{YU_ZHONG}_4zhen.tres")
    shan_chu(f"data/donghua/{YU_ZHONG}_gong_4zhen.tres")
    for base in ("assets/sucai", "assets/sucai_classic"):
        for ming in (f"{YU_ZHONG}.png", f"{YU_ZHONG}_4zhen.png",
                     f"{YU_ZHONG}_gong_4zhen.png"):
            shan_chu(f"{base}/shenhai_yu/{ming}")
            shan_chu(f"{base}/shenhai_yu/{ming}.import")
        shan_chu(f"{base}/dongzuo/{YU_ZHONG}_gong_4zhen.png")
        shan_chu(f"{base}/dongzuo/{YU_ZHONG}_gong_4zhen.png.import")
    for j in JIN_HUA_3:
        for base in ("assets/sucai", "assets/sucai_classic"):
            for ming in (f"{j}.png", f"{j}_6zhen.png"):
                shan_chu(f"{base}/jinhua/{ming}")
                shan_chu(f"{base}/jinhua/{ming}.import")
    shan_chu("scripts/zhuan_shu_ku/ju_kou_yu.gd")
    shan_chu("scripts/zhuan_shu_ku/ju_kou_yu.gd.uid")
    shan_chu("tests/ce_zhuanshu_ju_kou_yu.gd")
    shan_chu("tests/ce_zhuanshu_ju_kou_yu.gd.uid")
    shan_chu("tests/ce_zhuanshu_ju_kou_yu_chang_jing.tscn")


def gai_dai_ma() -> None:
    print("== 2) 代码引用清理 ==")
    bu_ding("scripts/yu.gd",
            '\t"巨口鱼": "res://data/yuzhong/ju_kou_yu.tres",\n', "")
    bu_ding("scripts/tu_jian.gd",
            '\t{"ming": "巨口鱼", "id": &"ju_kou_yu", "path": "res://data/yuzhong/ju_kou_yu.tres"},\n', "")
    bu_ding("scripts/cun_dang.gd",
            '\tpreload("res://data/xingtai/ju_kou_yu.tres"),\n', "")
    bu_ding("scripts/zhuan_shu_ku.gd",
            '\tpreload("res://scripts/zhuan_shu_ku/ju_kou_yu.gd"),\n', "")
    bu_ding("scripts/neng_li_ku.gd",
            '\t# 巨口鱼\n\tpreload("res://data/nengli/tao_tie_ju_tun.tres"),\n'
            '\tpreload("res://data/nengli/lie_kou_xian_jing.tres"),\n'
            '\tpreload("res://data/nengli/she_hun.tres"),\n', "")
    bu_ding("scripts/neng_li_ku.gd",
            '\t# 巨口鱼\n\tpreload("res://data/nengli/gang_tie_liao_ya.tres"),\n'
            '\tpreload("res://data/nengli/ji_ci_kou_nei.tres"),\n'
            '\tpreload("res://data/nengli/kong_ju_zhi_kou.tres"),\n', "")
    bu_ding("scripts/te_xiao_ku.gd",
            '\t&"tao_tie_ju_tun": &"tao_tie",\n\t&"lie_kou_xian_jing": &"lie_kou",\n'
            '\t&"she_hun": &"she_hun",\n', "")
    bu_ding("scenes/Main.tscn",
            '[ext_resource type="Resource" path="res://data/yuzhong/ju_kou_yu.tres" id="17_ju"]\n', "")
    bu_ding("scenes/Main.tscn", ', ExtResource("17_ju")', "")
    bu_ding("scripts/jin_hua_ku.gd",
            '\t# 6 巨口鱼\n\tpreload("res://data/jinhua/tao_tie_tun_hai_shou.tres"),\n'
            '\tpreload("res://data/jinhua/shen_yuan_lie_kou_guai.tres"),\n'
            '\tpreload("res://data/jinhua/ling_hun_xi_shi_zhe.tres"),\n', "")
    bu_ding("scripts/yu.gd",
            "（巨口鱼吞天门，默认 ×1 不变）", "（吞天门类专属被动，默认 ×1 不变）")
    bu_ding("scripts/yu.gd",
            "（巨口鱼吞天门；默认 ×1 完全不影响旧数值）", "（吞天门类专属被动；默认 ×1 完全不影响旧数值）")
    bu_ding("data/nengli/qian_fu_tu_xi.tres",
            'lai_yuan = "巨口鱼"', 'lai_yuan = "通用能力池"')


def gai_shen_yu() -> None:
    print("== 2b) 图标契约/专属清单/NPC 注释残余 ==")
    bu_ding("tests/ce_shu_ju.gd",
            '\t\t&"lie_kou_xian_jing": true, &"lin_guang_bao_shan": true, &"liu_xing_yue": true,',
            '\t\t&"lin_guang_bao_shan": true, &"liu_xing_yue": true,')
    bu_ding("tests/ce_shu_ju.gd",
            '\t\t&"qiang_suan_pen_tu": true, &"she_hun": true, &"shen_ju_chong_feng": true,',
            '\t\t&"qiang_suan_pen_tu": true, &"shen_ju_chong_feng": true,')
    bu_ding("tests/ce_shu_ju.gd",
            '\t\t&"tao_tie_ju_tun": true, &"tun_xing": true, &"xing_chen_yin_xing": true,',
            '\t\t&"tun_xing": true, &"xing_chen_yin_xing": true,')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(tu_biao_shu, 61, "图标应恰好挂到 61 条（31 通用 + 30 进化专属主动）")',
            'assert_eq(tu_biao_shu, 58, "图标应恰好挂到 58 条（31 通用 + 27 进化专属主动）")')
    bu_ding("tests/ce_shu_ju.gd",
            '\t\t\t# 巨口鱼\n\t\t\t&"tao_tie_ju_tun", &"gang_tie_liao_ya", &"lie_kou_xian_jing", &"ji_ci_kou_nei",\n'
            '\t\t\t&"she_hun", &"kong_ju_zhi_kou",\n\t\t\t# 铜眼鱼已删除',
            '\t\t\t# 铜眼鱼/巨口鱼已删除', ke_tiao_guo=True)
    bu_ding("tests/ce_shu_ju.gd",
            "# 铜眼鱼/巨口鱼已删除", "# 已删除鱼种不留槽位", ke_tiao_guo=True)
    bu_ding("tests/ce_zhan_dou.gd",
            '"巨口鱼（嘴巴 1.5）咬 4 级鱼：4×3%×1.5 = 0.18"',
            '"嘴巴 1.5 的鱼咬 4 级鱼：4×3%×1.5 = 0.18"')
    # 图鉴船分类清死卡：渔网/机械臂招式已于 11-05 删除，图鉴卡不再展示
    bu_ding("scripts/tu_jian.gd",
            '\t{"ming": "渔网", "tu": "chuan", "miao": "在玩家脚下画预警圈，0.45 秒后落网。圈内会被失控 1.5 秒，跑出去就能躲开。"},\n'
            '\t{"ming": "机械臂", "tu": "chuan", "miao": "从船底伸向放招瞬间的位置，0.45 秒后砸下，落点固定——持续走位即可躲开。"},\n', "")
    bu_ding("scripts/tu_jian.gd",
            "# 船四招 → v2 特效键（渔网/机械臂已退池，没有 v2 资源，不挂预览按钮）",
            "# 船四招 → v2 特效键（渔网/机械臂招式已删除，图鉴卡同步移除，不挂预览按钮）")
    bu_ding("scripts/yu_npc.gd",
            "旗鱼突进/金枪鱼洞察/巨口鱼潜伏共用", "旗鱼突进/金枪鱼洞察/潜伏突袭共用")
    bu_ding("scripts/yu_npc.gd",
            "# 巨口鱼潜伏剩余（秒）", "# 潜伏突袭隐身剩余（秒）")
    bu_ding("scripts/yu_npc.gd",
            "# 巨口鱼潜伏：半透明", "# 潜伏突袭隐身：半透明")
    bu_ding("scripts/yu_npc.gd",
            "# 巨口鱼潜伏返回 false：隐身之后继续正常追击，下一口才爆发",
            "# 潜伏突袭返回 false：隐身之后继续正常追击，下一口才爆发")
    bu_ding("scripts/yu_npc.gd",
            "# 巨口鱼潜伏：隐身 2 秒 + 下一口 ×2；冷却读表（8 秒）",
            "# 潜伏突袭：隐身 2 秒 + 下一口 ×2；冷却读表（8 秒）")
    bu_ding("scripts/yu_npc.gd",
            "shang_hai *= _neng_li.shu_zhi  # 巨口鱼潜伏：下一口 ×2",
            "shang_hai *= _neng_li.shu_zhi  # 潜伏突袭：下一口 ×2")
    bu_ding("tests/ce_panding.gd",
            "# ---- 用例 6u：NPC 能力——旗鱼突进 / 金枪鱼洞察 / 巨口鱼潜伏 / 首领看不见潜伏 ----",
            "# ---- 用例 6u：NPC 能力——旗鱼突进 / 金枪鱼洞察 / 潜伏突袭 / 首领看不见潜伏 ----")
    bu_ding("tests/ce_panding.gd",
            "# 潜伏突袭（原巨口鱼专属技；鱼种已删，用合成载体保留 NPC 分支覆盖）：200 像素 → 隐身 2 秒，下一口 ×2",
            "# 潜伏突袭（原专属技鱼种已删，用合成载体保留 NPC 分支覆盖）：200 像素 → 隐身 2 秒，下一口 ×2")


def gai_ce_shu_ju() -> None:
    print("== 3) ce_shu_ju 迁移 ==")
    bu_ding("tests/ce_shu_ju.gd",
            '\t"ju_kou_yu.tres": &"qian_fu_tu_xi",\n', "")
    bu_ding("tests/ce_shu_ju.gd",
            "这 6 种有能力的鱼，其余 3 种必须为 null", "这 5 种有能力的鱼，其余 3 种必须为 null")
    bu_ding("tests/ce_shu_ju.gd",
            '\t\t"ju_kou_yu.tres": "ju_kou_yu_gong",\n', "")
    bu_ding("tests/ce_shu_ju.gd",
            "# 五鱼攻击帧（5 个鱼种共用 5 套 gong 动画）：咬中时临时替换游动帧，播完切回 you",
            "# 四鱼攻击帧（4 个鱼种共用 4 套 gong 动画）：咬中时临时替换游动帧，播完切回 you")
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(yu_shu, 9, "鱼种表应恰好 9 行（6 旧种换皮 + 旗鱼/剑鱼/巨口鱼）")',
            'assert_eq(yu_shu, 8, "鱼种表应恰好 8 行（6 旧种换皮 + 旗鱼/剑鱼）")')
    bu_ding("tests/ce_shu_ju.gd",
            "# ---- 用例 1：能力池 91 个全过校验（31 通用 + 60 进化专属）----",
            "# ---- 用例 1：能力池 85 个全过校验（31 通用 + 54 进化专属）----")
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(neng_shu, 91, "能力池应恰好 91 个（31 通用/鱼种 + 60 进化专属）")',
            'assert_eq(neng_shu, 85, "能力池应恰好 85 个（31 通用/鱼种 + 54 进化专属）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(bian_hao_ji.size(), 91, "91 个能力的 bian_hao 应互不重复")',
            'assert_eq(bian_hao_ji.size(), 85, "85 个能力的 bian_hao 应互不重复")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(NengLiKu.quan_bu().size(), 91, "能力总表 91 个（42 主动 + 49 被动：含 60 进化专属）")',
            'assert_eq(NengLiKu.quan_bu().size(), 85, "能力总表 85 个（39 主动 + 46 被动：含 54 进化专属）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(zhu_dong_shu, 42, "主动能力 42 个（12 通用 + 30 专属）")',
            'assert_eq(zhu_dong_shu, 39, "主动能力 39 个（12 通用 + 27 专属）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(bei_dong_shu, 49, "被动能力 49 个（19 通用 + 30 专属）")',
            'assert_eq(bei_dong_shu, 46, "被动能力 46 个（19 通用 + 27 专属）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(zhuan_shu_shu, 60, "进化专属能力 60 条（10 鱼种 × 3 分支 × 2）")',
            'assert_eq(zhuan_shu_shu, 54, "进化专属能力 54 条（9 鱼种 × 3 分支 × 2）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(zhuan_shu_id.size(), 60, "专属能力 id 清单应补全 60 条")',
            'assert_eq(zhuan_shu_id.size(), 54, "专属能力 id 清单应补全 54 条")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(quan_bu.size(), 31, "无装备时候选池 31 个（12 主动 + 19 被动；60 专属被过滤）")',
            'assert_eq(quan_bu.size(), 31, "无装备时候选池 31 个（12 主动 + 19 被动；54 专属被过滤）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(quan_bu.size(), 31, "专属技不参与三选一（候选池不因专属 60 条而变大）")',
            'assert_eq(quan_bu.size(), 31, "专属技不参与三选一（候选池不因专属 54 条而变大）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(zhuan_shu_cao, 60, "专属技能/被动槽应填满 60 条（10 鱼种 × 3 分支 × 2）")',
            'assert_eq(zhuan_shu_cao, 54, "专属技能/被动槽应填满 54 条（9 鱼种 × 3 分支 × 2）")')
    bu_ding("tests/ce_shu_ju.gd",
            "42 个主动技都应有 v2 特效键", "39 个主动技都应有 v2 特效键")
    bu_ding("tests/ce_shu_ju.gd",
            "# 玩家形态注册表：10 个全开（CunDang 是 Autoload，--script 模式不加载，读脚本常量）",
            "# 玩家形态注册表：9 个全开（CunDang 是 Autoload，--script 模式不加载，读脚本常量）")
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(zhu_ce.size(), 10, "形态注册表 10 个：玩家 + 9 NPC 鱼（含鲸鲨）")',
            'assert_eq(zhu_ce.size(), 9, "形态注册表 9 个：玩家 + 8 NPC 鱼（含鲸鲨）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(xing_tai_shu, 12, "形态资源 12 个都能加载（10 可玩 + 2 个旧形态历史数据）")',
            'assert_eq(xing_tai_shu, 11, "形态资源 11 个都能加载（9 可玩 + 2 个旧形态历史数据）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(xing_tai_ji.size(), 12, "12 个形态的 bian_hao 应互不重复")',
            'assert_eq(xing_tai_ji.size(), 11, "11 个形态的 bian_hao 应互不重复")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(zhu_ce_id_ji.size(), 10, "注册表 10 个形态 id 应互不重复")',
            'assert_eq(zhu_ce_id_ji.size(), 9, "注册表 9 个形态 id 应互不重复")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(jin_hua_quan.size(), 30, "进化形态应恰好 30 个（10 鱼种 × 3 分支）")',
            'assert_eq(jin_hua_quan.size(), 27, "进化形态应恰好 27 个（9 鱼种 × 3 分支）")')
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(jin_hua_id_ji.size(), 30, "30 个进化 id 应互不重复")',
            'assert_eq(jin_hua_id_ji.size(), 27, "27 个进化 id 应互不重复")')
    bu_ding("tests/ce_shu_ju.gd",
            "# 用例 5 形态池 12 个可玩形态全过校验 + 数值/解锁阈值 + 注册表唯一性 + 红测×5",
            "# 用例 5 形态池 11 个可玩形态全过校验 + 数值/解锁阈值 + 注册表唯一性 + 红测×5")
    bu_ding("tests/ce_shu_ju.gd",
            'assert_eq(jin_hua_zu.size(), 10, "进化应覆盖 10 个基础鱼种分组")',
            'assert_eq(jin_hua_zu.size(), 9, "进化应覆盖 9 个基础鱼种分组")')


def gai_qi_ta_ce_shi() -> None:
    print("== 4) ce_jie_suo / ce_panding 迁移 ==")
    bu_ding("tests/ce_jie_suo.gd",
            'assert_eq(cd.suo_you_xing_tai().size(), 10, "形态表 10 个：玩家 + 9 NPC 鱼（含鲸鲨）")',
            'assert_eq(cd.suo_you_xing_tai().size(), 9, "形态表 9 个：玩家 + 8 NPC 鱼（含鲸鲨）")')
    bu_ding("tests/ce_jie_suo.gd",
            '\tassert_bool(cd.shi_fou_jie_suo(&"ju_kou_yu"), false, "cheng_jiu：巨口鱼需累计成就 200")\n', "")
    bu_ding("tests/ce_jie_suo.gd",
            'assert_eq(NengLiKu.quan_bu().size(), 91, "能力总表 91 个（31 通用 + 60 专属）")',
            'assert_eq(NengLiKu.quan_bu().size(), 85, "能力总表 85 个（31 通用 + 54 专属）")')
    bu_ding("tests/ce_jie_suo.gd",
            'assert_eq(NengLiKu.quan_bu().size() - NengLiKu.tong_yong_chi().size(), 60,',
            'assert_eq(NengLiKu.quan_bu().size() - NengLiKu.tong_yong_chi().size(), 54,')
    bu_ding("tests/ce_jie_suo.gd",
            '\t\t\t"专属技 60 个（91 总表 − 31 通用池）")',
            '\t\t\t"专属技 54 个（85 总表 − 31 通用池）")')
    bu_ding("tests/ce_jie_suo.gd",
            'assert_eq(cd.ke_xuan_xing_tai().size(), 10, "调试解锁后 10 个形态全可选")',
            'assert_eq(cd.ke_xuan_xing_tai().size(), 9, "调试解锁后 9 个形态全可选")')
    bu_ding("tests/ce_panding.gd",
            'assert_eq(NengLiKu.quan_bu().size(), 91, "能力总表 91 条 = 31 通用 + 60 专属")',
            'assert_eq(NengLiKu.quan_bu().size(), 85, "能力总表 85 条 = 31 通用 + 54 专属")')
    bu_ding("tests/ce_panding.gd",
            'assert_eq(ka_zu.get_child_count(), 10, "选择页 10 张卡：玩家 + 8 NPC 鱼 + 鲸鲨")',
            'assert_eq(ka_zu.get_child_count(), 9, "选择页 9 张卡：玩家 + 7 NPC 鱼 + 鲸鲨")')
    bu_ding("tests/ce_panding.gd",
            'assert_eq(_shu_suo_ka(ka_zu), 9, "0 胜只解锁主角凹凸蜗牛鱼：其余 9 张锁定")',
            'assert_eq(_shu_suo_ka(ka_zu), 8, "0 胜只解锁主角凹凸蜗牛鱼：其余 8 张锁定")')
    bu_ding("tests/ce_panding.gd",
            '"已胜利 0 次 · 解锁 1/10", "0 胜副标题"',
            '"已胜利 0 次 · 解锁 1/9", "0 胜副标题"')
    bu_ding("tests/ce_panding.gd",
            'assert_eq(ka_zu.get_child_count(), 10, "2 胜仍是 10 张卡")',
            'assert_eq(ka_zu.get_child_count(), 9, "2 胜仍是 9 张卡")')
    bu_ding("tests/ce_panding.gd",
            'assert_eq(_shu_suo_ka(ka_zu), 7, "2 胜解锁 3 个（凹凸蜗牛鱼 + 鲸鲨 + 灯笼鱼）：锁定 7")',
            'assert_eq(_shu_suo_ka(ka_zu), 6, "2 胜解锁 3 个（凹凸蜗牛鱼 + 鲸鲨 + 灯笼鱼）：锁定 6")')
    bu_ding("tests/ce_panding.gd",
            '"已胜利 2 次 · 解锁 3/10", "2 胜副标题"',
            '"已胜利 2 次 · 解锁 3/9", "2 胜副标题"')
    bu_ding("tests/ce_panding.gd",
            'assert_eq(jin_hua_bei_dong_shu, 30, "进化专属被动共 30 个，全部已接入图标")',
            'assert_eq(jin_hua_bei_dong_shu, 27, "进化专属被动共 27 个，全部已接入图标")')


QIAN_FU_JIU = (
    "\t# 巨口鱼：200 像素 → 隐身 2 秒，下一口 ×2\n"
    "\tZhangBen.dang_qian_ti_xing = 5.0\n"
    "\tyu.wudi = false\n"
    '\tvar ju_kou: YuNpc = _zao_yu(3, load("res://data/yuzhong/ju_kou_yu.tres"))\n'
    "\tju_kou.position = yu.position + Vector2(200, 0)\n"
    "\tju_kou.sudu = 0.0\n"
    "\tju_kou.set_process(false)\n"
    "\tju_kou._mu_biao = yu\n"
    "\tawait get_tree().physics_frame\n"
    '\tassert_eq(1 if ju_kou._chang_shi_neng_li() else 0, 0, "巨口鱼潜伏不打断本帧追击")\n'
    '\tassert_eq(_xiang_deng(ju_kou._yin_shen_sheng_yu, 2.0), 1, "巨口鱼潜伏 2 秒")\n'
    '\tassert_eq(1 if ju_kou._qian_fu_zhun_bei else 0, 1, "巨口鱼下一口 ×2 就绪")\n'
    '\tassert_eq(_xiang_deng(ju_kou._neng_li_leng_que, 8.0), 1, "巨口鱼潜伏冷却 8 秒")\n'
    "\tju_kou._yao_ji_leng_que = 0.0\n"
    "\tju_kou._yao(yu)\n"
    "\tvar ju_shang_hai := ZhanDou.yao_ji_shang_hai(3.0, 5.0, ju_kou.zui_ba) * 2.0\n"
    "\tassert_eq(_xiang_deng(ZhangBen.dang_qian_ti_xing, 5.0 - ju_shang_hai), 1,\n"
    '\t\t\t"巨口鱼潜伏下一口：A2 5.0×3%%×1.5=0.225 ×2=0.45（5.0 → %.2f）" % (5.0 - ju_shang_hai))\n'
    '\tassert_eq(1 if not ju_kou._qian_fu_zhun_bei else 0, 1, "巨口鱼咬后破隐")\n'
    "\tju_kou.queue_free()\n"
)
QIAN_FU_XIN = (
    "\t# 潜伏突袭（原专属技鱼种已删，用合成载体保留 NPC 分支覆盖）：200 像素 → 隐身 2 秒，下一口 ×2\n"
    "\tZhangBen.dang_qian_ti_xing = 5.0\n"
    "\tyu.wudi = false\n"
    '\tvar qian_fu_zhong: YuZhong = load("res://data/yuzhong/zong_yu.tres").duplicate()\n'
    '\tqian_fu_zhong.neng_li = load("res://data/nengli/qian_fu_tu_xi.tres")\n'
    "\tvar qian_fu_yu: YuNpc = _zao_yu(3, qian_fu_zhong)\n"
    "\tqian_fu_yu.position = yu.position + Vector2(200, 0)\n"
    "\tqian_fu_yu.sudu = 0.0\n"
    "\tqian_fu_yu.set_process(false)\n"
    "\tqian_fu_yu._mu_biao = yu\n"
    "\tawait get_tree().physics_frame\n"
    '\tassert_eq(1 if qian_fu_yu._chang_shi_neng_li() else 0, 0, "潜伏突袭不打断本帧追击")\n'
    '\tassert_eq(_xiang_deng(qian_fu_yu._yin_shen_sheng_yu, 2.0), 1, "潜伏突袭隐身 2 秒")\n'
    '\tassert_eq(1 if qian_fu_yu._qian_fu_zhun_bei else 0, 1, "潜伏下一口 ×2 就绪")\n'
    '\tassert_eq(_xiang_deng(qian_fu_yu._neng_li_leng_que, 8.0), 1, "潜伏突袭冷却 8 秒")\n'
    "\tqian_fu_yu._yao_ji_leng_que = 0.0\n"
    "\tqian_fu_yu._yao(yu)\n"
    "\tvar qian_shang_hai := ZhanDou.yao_ji_shang_hai(3.0, 5.0, qian_fu_yu.zui_ba) * 2.0\n"
    "\tassert_eq(_xiang_deng(ZhangBen.dang_qian_ti_xing, 5.0 - qian_shang_hai), 1,\n"
    '\t\t\t"潜伏下一口：A2 5.0×3%%×1.5=0.225 ×2=0.45（5.0 → %.2f）" % (5.0 - qian_shang_hai))\n'
    '\tassert_eq(1 if not qian_fu_yu._qian_fu_zhun_bei else 0, 1, "潜伏咬后破隐")\n'
    "\tqian_fu_yu.queue_free()\n"
)
# 早期迁移版：变量名 qian_fu 与同函数 1900 行冲突（parse error），改 qian_fu_yu
QIAN_FU_XIN_JIU = (
    "\t# 潜伏突袭（原专属技鱼种已删，用合成载体保留 NPC 分支覆盖）：200 像素 → 隐身 2 秒，下一口 ×2\n"
    "\tZhangBen.dang_qian_ti_xing = 5.0\n"
    "\tyu.wudi = false\n"
    '\tvar qian_fu_zhong: YuZhong = load("res://data/yuzhong/zong_yu.tres").duplicate()\n'
    '\tqian_fu_zhong.neng_li = load("res://data/nengli/qian_fu_tu_xi.tres")\n'
    "\tvar qian_fu: YuNpc = _zao_yu(3, qian_fu_zhong)\n"
    "\tqian_fu.position = yu.position + Vector2(200, 0)\n"
    "\tqian_fu.sudu = 0.0\n"
    "\tqian_fu.set_process(false)\n"
    "\tqian_fu._mu_biao = yu\n"
    "\tawait get_tree().physics_frame\n"
    '\tassert_eq(1 if qian_fu._chang_shi_neng_li() else 0, 0, "潜伏突袭不打断本帧追击")\n'
    '\tassert_eq(_xiang_deng(qian_fu._yin_shen_sheng_yu, 2.0), 1, "潜伏突袭隐身 2 秒")\n'
    '\tassert_eq(1 if qian_fu._qian_fu_zhun_bei else 0, 1, "潜伏下一口 ×2 就绪")\n'
    '\tassert_eq(_xiang_deng(qian_fu._neng_li_leng_que, 8.0), 1, "潜伏突袭冷却 8 秒")\n'
    "\tqian_fu._yao_ji_leng_que = 0.0\n"
    "\tqian_fu._yao(yu)\n"
    "\tvar qian_shang_hai := ZhanDou.yao_ji_shang_hai(3.0, 5.0, qian_fu.zui_ba) * 2.0\n"
    "\tassert_eq(_xiang_deng(ZhangBen.dang_qian_ti_xing, 5.0 - qian_shang_hai), 1,\n"
    '\t\t\t"潜伏下一口：A2 5.0×3%%×1.5=0.225 ×2=0.45（5.0 → %.2f）" % (5.0 - qian_shang_hai))\n'
    '\tassert_eq(1 if not qian_fu._qian_fu_zhun_bei else 0, 1, "潜伏咬后破隐")\n'
    "\tqian_fu.queue_free()\n"
)


def gai_ce_panding_qian_fu() -> None:
    print("== 5) ce_panding 潜伏突袭用例改合成载体 ==")
    bu_ding("tests/ce_panding.gd", QIAN_FU_JIU, QIAN_FU_XIN, ke_tiao_guo=True)
    bu_ding("tests/ce_panding.gd", QIAN_FU_XIN_JIU, QIAN_FU_XIN, ke_tiao_guo=True)


def yan_zheng() -> None:
    print("== 6) 残留检查 ==")
    mu_biao = ["data", "scripts", "scenes", "tests"]
    ci_hui = ["ju_kou", "巨口鱼", "tao_tie_ju_tun", "lie_kou_xian_jing", "she_hun",
              "gang_tie_liao_ya", "ji_ci_kou_nei", "kong_ju_zhi_kou",
              "tao_tie_tun_hai_shou", "shen_yuan_lie_kou_guai", "ling_hun_xi_shi_zhe"]
    can_liu = 0
    for mu in mu_biao:
        root = GEN / mu
        for p in root.rglob("*"):
            if p.suffix not in (".gd", ".tres", ".tscn", ".cfg") or not p.is_file():
                continue
            # 白名单：pixelfx v2 注册表与其资产键名（文件在库、键保留无害）
            if "te_xiao_ku_zi_yuan" in str(p):
                continue
            try:
                wen = p.read_text(encoding="utf-8", errors="ignore")
            except Exception:
                continue
            for c in ci_hui:
                # bju_kou（技能布局口测试变量）含 ju_kou 子串，先剔除再查
                wen_jian_cha = wen.replace("bju_kou", "") if c == "ju_kou" else wen
                if c in wen_jian_cha:
                    print(f"  残留：{p.relative_to(GEN)} 含「{c}」")
                    can_liu += 1
    assert can_liu == 0, f"仍有 {can_liu} 处残留引用"
    print("  残留 0 处 ✓")


def main() -> None:
    shan_wen_jian()
    gai_dai_ma()
    gai_ce_shu_ju()
    gai_qi_ta_ce_shi()
    gai_ce_panding_qian_fu()
    gai_shen_yu()
    yan_zheng()
    print("\n巨口鱼全链路删除完成：鱼种/进化/专属技/素材/模块/场景测试已清，测试契约同步迁移。")


if __name__ == "__main__":
    main()
