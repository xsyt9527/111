extends RefCounted
class_name TeXiaoKu
# pixelfx v2 特效运行时（TASK-031）：语义反馈 / 状态光环 / 界面特效 / 技能段播放
# 口径（用户硬要求）：技能特效屏幕尺寸跟体型走——
#   范围型宽 = 判定直径（ji_neng_ban_jing × 2），贴身/命中宽 = 鱼实际体长 × 系数，
#   全屏技固定为视口尺寸。节点缩放 = 目标像素宽 ÷ 该图集“不透明内容并集宽”。
# 资源缺失 / 主开关关闭 → 返回 null，调用方保留旧 TeXiao 回退，不阻塞战斗。
# 动画名统一 bao；所有 v2 节点进组 xiang_su_te_xiao（测试基线）与 te_xiao_v2（排查）。

const SHI_YONG_V2 := true  # 总开关：false = 全部回退旧 4 帧 / 待用像素版（不删代码）
const ZU_V2 := &"te_xiao_v2"
# 跟随特效脚本：bo_ming 传 {"gen_sui": 节点} 时挂上，特效每帧贴着该节点走（罩身光环/目标标记）
const GEN_SUI_JIAO_BEN := preload("res://scripts/te_xiao_gen_sui.gd")
# 新库跟随容器脚本：PixelVfxNode 不能换脚本，用这层壳节点等价跟随
const GEN_SUI_XIN_JIAO_BEN := preload("res://scripts/te_xiao_gen_sui_xin.gd")
# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）——极简静态环贴图
# （tools/shengcheng_yu_ji_neng_texiao.py 生成，128×128 白色软环，运行时 modulate 0.35）
const DAN_GUANG_HUAN_TU := preload("res://assets/texiao_pixel/v2/dan_guang_huan/dan_guang_huan.png")
# 批次 35：深渊凝视常驻静态淡光环贴图（jn_shen_yuan_ning_shi 首帧裁图——批次 27 常驻
# 被动简化口径：单帧 0.35 透明度贴身跟随，循环图不播耗性能）
const SHEN_YUAN_GUANG_HUAN_TU := preload("res://assets/texiao_pixel/v2/jn_shen_yuan_ning_shi/guang_huan_shou_zhen.png")

# ---- TASK-032 新程序特效库（res://vfx/all_119，纯代码 119 条 = 111 + 被动补全 8）----
const SHI_YONG_XIN_KU := true  # 新库开关：true = 命中映射的键优先播 VfxManager 程序特效
const XIN_KU_JI_ZHUN := 150.0  # 新库 effect_scale=1.0 的基准屏幕宽(px)：目标宽 ÷ 基准 = 节点缩放
# 填充模式（2026-11-28 范围型技能实机反馈）：体型变大不再把单条特效整体拉大（像素被拉糊、
# 范围感反而变弱），改封顶单份尺寸、用多份原始大小的小特效把范围填满。
# can_shu["tian"] = &"xian"（沿线）/ &"quan"（沿圈）/ &"san"（圈内撒）时开启；
# 可选 "tian_kuan" = 要填的范围总宽（默认 kuan_px）、"tian_jiao" = 线方向（xian 用）。
const TIAN_FENG_DING_BEI := 1.5  # 单份可见宽封顶 = XIN_KU_JI_ZHUN × 此倍数（≈225px）
const TIAN_ZUI_DUO := 10         # 最多份数（含第 0 份）
const TIAN_JIAN_GE := 0.04       # 逐份错开出现的间隔（秒）
# v2 键 → 新库 id 改名对照；bd_ 前缀被动与新库 id 同名（去前缀直查，见 xin_ku_id）
# 补充批后：船招 chuan_* / 反馈 fb_* / 全屏 sys_* / 状态 zt_* 也已入库且同名（xin_ku_id 末尾直查）
const XIN_KU_YU_LAN := {
	# 通用主动（6 条旧别名 + 8 条 P1 改名）
	&"jn_yu_lei": &"yu_lei_chong_ci",
	&"jn_xue_xing": &"xue_xing_kuang_re",
	&"jn_kuang_bao": &"kuang_bao_si_yao",
	&"jn_qian_fu": &"qian_fu_tu_xi",
	&"you_ling": &"you_ling_qi_she",
	&"kong_jian": &"kong_jian_lie_feng",
	&"jn_chang_mao": &"chang_mao_chuan_ci",
	&"jn_fang_dian": &"fang_dian_ma_bi",
	&"jn_ji_su": &"ji_su_tu_jin",
	&"jn_ni_liu": &"ni_liu_shan_bi",
	&"jn_ruo_dian": &"ruo_dian_dong_cha",
	&"jn_xuan_wo": &"xuan_wo",
	&"jn_ying_ke": &"ying_ke_hu_ti",
	&"jn_you_er": &"you_er_qi_pao",
	# 进化专属主动（P1 30 条）
	&"tai_sui_poof": &"tai_sui_ge_rou",
	&"qiang_suan": &"qiang_suan_pen_tu",
	&"chao_ya": &"chao_ya_shui_dao",
	&"lei_bao_yun": &"lei_bao_zhao_huan",
	&"jiu_tou": &"jiu_tou_dian_wang",
	&"ci_chang": &"ci_chang_hu_bi",
	&"huan_feng": &"huan_feng",
	&"po_kong": &"po_kong_fu_chong",
	&"luo_xuan": &"luo_xuan_zuan_tu",
	&"ju_du": &"ju_du_tu_ci",
	&"kong_que": &"kong_que_huan_ying",
	&"shi_hua_tong": &"shi_hua_zhi_tong",
	&"ji_guan": &"ji_guan_fan_jia",
	&"liu_xing": &"liu_xing_yue",
	&"shen_ju": &"shen_ju_chong_feng",
	&"qian_yan": &"qian_yan_qi_she",
	&"gui_huo": &"gui_huo_yin_lu",
	&"xing_chen": &"xing_chen_yin_xing",
	&"lin_guang": &"lin_guang_bao_shan",
	&"kun_tun": &"kun_tun_tian_di",
	&"shen_yuan": &"shen_yuan_xuan_wo",
	&"tun_xing": &"tun_xing",
	&"ying_ju": &"ying_ju_cheng_long",
	&"zu_zhou": &"zu_zhou_bao_zi",
	&"deng_li_zi": &"deng_li_zi_qi_she",
	# 被动沿用旧键但新库 id 不同名（2 条）
	&"lei_yan": &"lei_yan_suo_ding",
	&"ji_guang": &"ji_guang_gui_ji",
	# Gemini 第二批（2026-11-27）：旧 v2 图集键改走新程序特效；进化爆发走 T2
	&"jn_kuang_bao_zhua": &"kuang_bao_zhao_ying",
	&"lei_bao_lei": &"lei_bao_luo_lei",
	&"jn_dian_gan": &"dian_gan_ming_zhong",
	&"jn_du_puddle": &"du_tan",
	&"jin_hua_bao_fa": &"jin_hua_liang_xiang",
	# 帮吃批 P3（2026-11-28）：技能整吞爆发 / 撕肉块（新库 id 同名）
	&"tun_shi_bao_fa": &"tun_shi_bao_fa",
	&"si_lie_rou_kuai": &"si_lie_rou_kuai",
}
const SHI_TING_HUI_ZHE_SE := preload("res://vfx/all_119/shaders/shi_ting_hui.gdshader")  # T1 时停灰（读屏幕像素去色）


static func xin_ku_id(key: StringName) -> String:
	# v2 键 → 新程序特效库 id：bd_ 去前缀查注册表，其余查改名表；两边都查不到返回空串（走旧资源）
	# 被动补全批（119 版）：注册 id 带 bd_ 前缀（如 bd_bei_ci_zhi_jue），裸键/带前缀键都能解析
	if not SHI_YONG_XIN_KU:
		return ""
	var ks := String(key)
	if ks.begins_with("bd_"):
		var bei_id := ks.substr(3)
		if VfxManager.ALL_IDS.has(bei_id):
			return bei_id
		return "bd_" + bei_id if VfxManager.ALL_IDS.has("bd_" + bei_id) else ""
	var xin_id := String(XIN_KU_YU_LAN.get(key, ""))
	if xin_id != "" and VfxManager.ALL_IDS.has(xin_id):
		return xin_id
	# 批次 18（2026-12-03）：机械船八招「招式本体」已换成 v2 贴图特效（ZI_YUAN 图集，
	# 生成器 tools/shengcheng_chuan_zhao_texiao.py）——chuan_* 键一律不命中程序特效库，
	# 直接走下方旧 v2 贴图路径；fb_*/zq_* 等错峰增强层不受影响，照旧查注册表播程序特效。
	if ks.begins_with("chuan_"):
		return ""
	# 补充批（111 条版）：chuan_* / fb_* / sys_* / zt_* 等与旧键同名，直接查注册表
	if VfxManager.ALL_IDS.has(key):
		return ks
	# 被动补全批：被动裸键 → bd_ 前缀 id
	return "bd_" + ks if VfxManager.ALL_IDS.has("bd_" + ks) else ""

# 通用战斗反馈：声音语义 → {key=v2 资源键, kuan=尺码口径: shi_zhe 施放者体长 / mu_biao 目标体长 / gu_ding 固定像素, bei=系数, y=?}
const FAN_KUI := {
	&"ming_zhong": {"key": &"fb_ming_zhong", "kuan": "shi_zhe", "bei": 0.5},
	&"zhi_ming": {"key": &"fb_zhi_ming", "kuan": "shi_zhe", "bei": 0.55},
	&"zhi_ming_shu": {"key": &"fb_zhi_ming_shu", "kuan": "mu_biao", "bei": 0.75, "y": -0.55},
	&"shou_ji": {"key": &"fb_shou_ji", "kuan": "mu_biao", "bei": 0.8},
	&"bao_lie": {"key": &"fb_bao_lie", "kuan": "shi_zhe", "bei": 0.8},
	&"fan_shang": {"key": &"fb_fan_shang", "kuan": "shi_zhe", "bei": 0.85},
	&"fan_shang_fen": {"key": &"fb_fan_shang_fen", "kuan": "shi_zhe", "bei": 0.85},
	&"tun_shui": {"key": &"fb_tun_shui", "kuan": "mu_biao", "bei": 0.8},
	&"tun_yan": {"key": &"fb_tun_yan", "kuan": "mu_biao", "bei": 0.6},
	&"bei_yao_si": {"key": &"fb_bei_yao_si", "kuan": "mu_biao", "bei": 0.8},
	&"si_wang": {"key": &"fb_si_wang", "kuan": "shi_zhe", "bei": 1.0},
	&"sheng_ji": {"key": &"fb_sheng_ji", "kuan": "shi_zhe", "bei": 1.2},
	&"xiao_hua": {"key": &"fb_xiao_hua", "kuan": "shi_zhe", "bei": 0.65},
	&"chi_rou": {"key": &"fb_chi_rou", "kuan": "gu_ding", "bei": 52.0},
	&"lian_suo": {"key": &"fb_lian_suo", "kuan": "shi_zhe", "bei": 0.85},
	&"bian_jie": {"key": &"fb_bian_jie", "kuan": "gu_ding", "bei": 90.0},
	&"jin_hua": {"key": &"sys_jin_hua", "kuan": "shi_zhe", "bei": 0.9},
	&"xuan_jiao": {"key": &"sys_xuan_jiao", "kuan": "shi_zhe", "bei": 1.1},
	&"shi_rou": {"key": &"sys_shi_rou", "kuan": "shi_zhe", "bei": 0.55},
	# 批次58：C3 套装激活 / C4 boss 层登场专属演出（8 帧美术图集 bian_*，bo_jie_mian 走旧 v2 路径屏中播放）
	&"tao_zhuang_ji_huo": {"key": &"bian_tao_zhuang_ji_huo", "kuan": 0.34, "wei_y": 0.42},
	&"boss_ceng_deng_chang": {"key": &"bian_boss_ceng_deng_chang", "kuan": 0.44, "wei_y": 0.42},
}

# 状态槽名 → 头顶光环资源（六色互斥：石化灰白/魅惑粉/电麻电黄/毒晕绿/恐惧黑紫/疯狂洋红）
const ZHUANG_TAI_KU := {
	&"shi_hua": &"zt_shi_hua",
	&"feng_kuang": &"zt_feng_kuang",
	&"kong_ju": &"zt_kong_ju",
	&"mei_huo": &"zt_mei_huo",
	&"dian_ma": &"zt_dian_ma",
	&"du_yun": &"zt_du_yun",
}

# 全屏 / 界面特效：key → {key=资源键, kuan=视口倍率 或 kuan_px=固定像素, wei_y=纵向位置 0~1}
const JIE_MIAN_KU := {
	&"san_xuan": {"key": &"fb_san_xuan", "kuan": 1.2},
	&"jing_sha": {"key": &"fb_jing_sha", "kuan": 1.25},
	&"zhuan_chang": {"key": &"sys_zhuan_chang", "kuan": 1.25},
	&"cheng_jiu": {"key": &"sys_cheng_jiu", "kuan": 0.55, "wei_y": 0.22},
	&"xuan_jiao": {"key": &"sys_xuan_jiao", "kuan_px": 420.0, "wei_y": 0.5},
	&"lian_suo": {"key": &"fb_lian_suo", "kuan_px": 300.0, "wei_y": 0.28},
	&"bian_jie": {"key": &"fb_bian_jie", "kuan_px": 90.0},
	&"xue_tiao": {"key": &"sys_xue_tiao", "kuan_px": 90.0},
}

# 主动技 id → v2 资源键（NengLiKu.ZHU_DONG 42 条全覆盖；注册表测试锁死，漏接即门禁红）
const JI_NENG_KU := {
	# 通用池 12
	&"chang_mao_chuan_ci": &"jn_chang_mao",
	&"fang_dian_ma_bi": &"jn_fang_dian",
	&"ji_su_tu_jin": &"jn_ji_su",
	&"kuang_bao_si_yao": &"jn_kuang_bao",
	&"ni_liu_shan_bi": &"jn_ni_liu",
	&"qian_fu_tu_xi": &"jn_qian_fu",
	&"ruo_dian_dong_cha": &"jn_ruo_dian",
	&"xuan_wo": &"jn_xuan_wo",
	&"xue_xing_kuang_re": &"jn_xue_xing",
	&"ying_ke_hu_ti": &"jn_ying_ke",
	&"you_er_qi_pao": &"jn_you_er",
	&"yu_lei_chong_ci": &"jn_yu_lei",
	# 进化专属 30（H10 跳过，不在 NengLiKu 中）
	&"tai_sui_ge_rou": &"tai_sui_poof",
	&"qiang_suan_pen_tu": &"qiang_suan",
	&"chao_ya_shui_dao": &"chao_ya",
	&"lei_bao_zhao_huan": &"lei_bao_yun",
	&"jiu_tou_dian_wang": &"jiu_tou",
	&"ci_chang_hu_bi": &"ci_chang",
	&"huan_feng": &"huan_feng",
	&"you_ling_qi_she": &"you_ling",
	&"po_kong_fu_chong": &"po_kong",
	&"luo_xuan_zuan_tu": &"luo_xuan",
	&"ju_du_tu_ci": &"ju_du",
	&"kong_jian_lie_feng": &"kong_jian",
	&"kong_que_huan_ying": &"kong_que",
	&"shi_hua_zhi_tong": &"shi_hua_tong",
	&"ji_guan_fan_jia": &"ji_guan",
	&"liu_xing_yue": &"liu_xing",
	&"shen_ju_chong_feng": &"shen_ju",
	&"qian_yan_qi_she": &"qian_yan",
	&"gui_huo_yin_lu": &"gui_huo",
	&"xing_chen_yin_xing": &"xing_chen",
	&"lin_guang_bao_shan": &"lin_guang",
	&"kun_tun_tian_di": &"kun_tun",
	&"shen_yuan_xuan_wo": &"shen_yuan",
	&"tun_xing": &"tun_xing",
	&"ying_ju_cheng_long": &"ying_ju",
	&"zu_zhou_bao_zi": &"zu_zhou",
	&"deng_li_zi_qi_she": &"deng_li_zi",
	# —— 批次34 隐藏主动 5（jin_dui_sui_ji，仅随机进化可达）；批次 35 起改播专属图集
	#（tools/shengcheng_yin_cang_texiao.py 产出，贴图自带配色豁免染色，与播放点键一一对应）——
	&"qi_dian_tan_suo": &"jn_qi_dian_tan_suo",
	&"wan_yu_chao_zong": &"jn_wan_yu_chao_zong",
	&"shi_zhi_hui_you": &"jn_shi_zhi_hui_you",
	&"shen_hai_ya_qiang": &"jn_shen_hai_ya_qiang",
	&"yun_xing_hai_xiao": &"jn_yun_xing_hai_xiao",
}

# 批次 42（2026-12-05）：主动技三系分类映射（技能套装流派用）——JI_NENG_KU 全量 44 条全覆盖，
# 漏登记一条测试即红。归类口径（按效果主轴）：
#   kong_zhi 控制系：麻痹/石化/漩涡/魅惑/吸引/时停——改变目标行为的技
#   shang_hai 伤害系：直接伤害/斩杀/毒蚀/反伤——以打伤害为主的技
#   fu_zhu 辅助系：回血/护盾/加速/隐身/机动/增益——强化自身的技
const JI_NENG_FEN_XI := {
	# 控制系 11
	&"fang_dian_ma_bi": &"kong_zhi", &"xuan_wo": &"kong_zhi",
	&"lei_bao_zhao_huan": &"kong_zhi", &"ci_chang_hu_bi": &"kong_zhi",
	&"kong_que_huan_ying": &"kong_zhi", &"shi_hua_zhi_tong": &"kong_zhi",
	&"shen_yuan_xuan_wo": &"kong_zhi", &"gui_huo_yin_lu": &"kong_zhi",
	&"you_er_qi_pao": &"kong_zhi", &"wan_yu_chao_zong": &"kong_zhi",
	&"shi_zhi_hui_you": &"kong_zhi",
	# 伤害系 21
	&"chang_mao_chuan_ci": &"shang_hai", &"yu_lei_chong_ci": &"shang_hai",
	&"chao_ya_shui_dao": &"shang_hai", &"ju_du_tu_ci": &"shang_hai",
	&"kong_jian_lie_feng": &"shang_hai", &"you_ling_qi_she": &"shang_hai",
	&"qian_yan_qi_she": &"shang_hai", &"deng_li_zi_qi_she": &"shang_hai",
	&"lin_guang_bao_shan": &"shang_hai", &"zu_zhou_bao_zi": &"shang_hai",
	&"kun_tun_tian_di": &"shang_hai", &"ying_ju_cheng_long": &"shang_hai",
	&"shen_ju_chong_feng": &"shang_hai", &"qiang_suan_pen_tu": &"shang_hai",
	&"tai_sui_ge_rou": &"shang_hai", &"jiu_tou_dian_wang": &"shang_hai",
	&"ji_guan_fan_jia": &"shang_hai", &"qi_dian_tan_suo": &"shang_hai",
	&"shen_hai_ya_qiang": &"shang_hai", &"yun_xing_hai_xiao": &"shang_hai",
	&"luo_xuan_zuan_tu": &"shang_hai",
	# 辅助系 12
	&"kuang_bao_si_yao": &"fu_zhu", &"ying_ke_hu_ti": &"fu_zhu",
	&"xue_xing_kuang_re": &"fu_zhu", &"ruo_dian_dong_cha": &"fu_zhu",
	&"ji_su_tu_jin": &"fu_zhu", &"ni_liu_shan_bi": &"fu_zhu",
	&"qian_fu_tu_xi": &"fu_zhu", &"liu_xing_yue": &"fu_zhu",
	&"po_kong_fu_chong": &"fu_zhu", &"huan_feng": &"fu_zhu",
	&"xing_chen_yin_xing": &"fu_zhu", &"tun_xing": &"fu_zhu",
}

# —— 批次 51（2026-12-06）：技能特效元素变体分流（美术占位版）——
# 痛点：技能特效大量复用同一批特效 id（毒潭 jn_du_puddle 被 12 处复用、电感命中/落雷/派生段
# 跨技能同款），视觉重复。美术要求按元素分流成 6 个攻击变体 + 3 个被动变体；美术资源未到，
# 先用现有特效库 id + tint 占位——新 id 到位后改 GONG_JI_BIAN_TI / BEI_DONG_BIAN_TI 的 key
# 即全量换装，程序侧零改动。
# 分发口径：
#   攻击侧 bo_ming_yuan_su：显式 yuan_su > JI_NENG_YUAN_SU 查表（key → 元素）；查不到元素的
#     键原样走 bo_ming（专属视觉不误伤）；显式传了未知元素名 → 缺元素默认物理变体。
#     节点 meta texiao_key 保留调用方语义键（排查/测试按技能名找节点照旧），变体键另存
#     texiao_bian_ti；CD 键 = 变体键（同元素技能 1.5s 内互斥，正是去重要的效果）。
#   被动侧 bo_bei_dong 内部查 BEI_DONG_YUAN_SU（被动 id → 元素），未登记走原 BEI_DONG_KU
#     专属特效；CD 键仍是 bd_+bian_hao，变体不绕过内置 CD。
#   批次 27 的「本体层换序列帧贴图」施放点不接入（贴图本体层是已拍板的视觉成果，不由变体回退）。
const YUAN_SU_MO_REN := &"wu_li"  # 缺元素默认物理变体

# 6 攻击变体：元素 → {key=v2 变体贴图键, ming_zi=变体名, tint=染色（null = 原色不染）}
# 批次58：C1 美术 6 张命中变体序列帧已烘焙入库（assets/texiao_pixel/v2/bian_*，
# 由 tools/shengcheng_c_bian_ti_texiao.py 按 manifest_c1_c4.json 生成），映射表换真图、
# tint 归 null（原色不染）；批次51 占位键原样移入 GONG_JI_BIAN_TI_HUI_LUO 作贴图缺失回退。
const GONG_JI_BIAN_TI := {
	&"wu_li": {"key": &"bian_wu_li", "ming_zi": "物理撕咬", "tint": null},
	&"dian": {"key": &"bian_dian", "ming_zi": "电", "tint": null},
	&"du": {"key": &"bian_du", "ming_zi": "毒", "tint": null},
	&"bing": {"key": &"bian_bing", "ming_zi": "冰", "tint": null},
	&"huo": {"key": &"bian_huo", "ming_zi": "火", "tint": null},
	&"shui_hua": {"key": &"bian_shui_hua", "ming_zi": "水花", "tint": null},
}

# 批次58：批次51 占位键+tint 原样保留——C1 贴图缺失（未导入/被删）时回退现状，不炸。
const GONG_JI_BIAN_TI_HUI_LUO := {
	&"wu_li": {"key": &"kuang_bao_si_yao", "ming_zi": "物理撕咬", "tint": null},
	&"dian": {"key": &"fang_dian_ma_bi", "ming_zi": "电", "tint": Color(0.72, 0.86, 1.0)},
	&"du": {"key": &"ju_du_tu_ci", "ming_zi": "毒", "tint": Color(0.55, 1.0, 0.45)},
	&"bing": {"key": &"xuan_wo", "ming_zi": "冰", "tint": Color(0.75, 0.94, 1.0)},
	&"huo": {"key": &"gui_huo_yin_lu", "ming_zi": "火", "tint": Color(1.0, 0.55, 0.3)},
	&"shui_hua": {"key": &"you_er_qi_pao", "ming_zi": "水花", "tint": Color(0.6, 0.85, 1.0)},
}

# 3 被动变体：元素 → {key=v2 变体贴图键, ming_zi=变体名, tint=染色}
# 批次58：C2 美术 3 张被动变体序列帧已入库（bian_*），同批次51 口径换真图；占位键移入 HUI_LUO 回退。
const BEI_DONG_BIAN_TI := {
	&"zeng_yi": {"key": &"bian_zeng_yi_huan", "ming_zi": "增益环", "tint": null},
	&"fan_jia": {"key": &"bian_fan_jia_ci", "ming_zi": "反甲刺", "tint": null},
	&"xi_xue": {"key": &"bian_xi_xue_si", "ming_zi": "吸血丝", "tint": null},
}

# 批次58：批次51 占位键+tint 原样保留——C2 贴图缺失时回退现状，不炸。
const BEI_DONG_BIAN_TI_HUI_LUO := {
	&"zeng_yi": {"key": &"bd_tan_shi_hui_fu", "ming_zi": "增益环", "tint": Color(1.0, 0.85, 0.4)},
	&"fan_jia": {"key": &"bd_ying_lin_fan_ji", "ming_zi": "反甲刺", "tint": Color(0.85, 0.95, 1.0)},
	&"xi_xue": {"key": &"bd_du_xian", "ming_zi": "吸血丝", "tint": Color(1.0, 0.3, 0.35)},
}

# 技能施法键 → 元素（只登记已接入分发的「程序特效键」；v2 贴图键/专属图集键不接入，
# 批次 27/35 拍板的贴图本体层不由变体回退。未登记键走原 bo_ming 保留专属视觉）
const JI_NENG_YUAN_SU := {
	# 物理：环锋/爪影/硬壳冲撞派生段/机关反甲触发（批次 6/11 程序特效键）
	&"huan_feng": &"wu_li", &"jn_kuang_bao_zhua": &"wu_li",
	&"jn_ying_ke": &"wu_li", &"ji_guan": &"wu_li",
	# 电：电感命中/落雷/雷暴云/诡计激光/磷光小花/放电机甲段
	&"jn_dian_gan": &"dian", &"lei_bao_lei": &"dian",
	&"lei_bao_yun": &"dian", &"ji_guang": &"dian",
	&"lin_guang": &"dian", &"jn_fang_dian": &"dian",
	# 毒：毒潭（12 处跨技能复用王）/强酸并行层
	&"jn_du_puddle": &"du", &"qiang_suan": &"du",
	# 冰：石化之瞳裂纹（冷白程序层）
	&"shi_hua_tong": &"bing",
	# 火：鬼火命中标记
	&"gui_huo": &"huo",
	# 水花：漩涡程序层/逆流派生段
	&"jn_xuan_wo": &"shui_hua", &"jn_ni_liu": &"shui_hua",
}

# 被动 id → 元素（bo_bei_dong 内部查；锁定框/预警/常驻光环脉冲等机制性标记不登记，保留专属特效）
const BEI_DONG_YUAN_SU := {
	# 增益环：回复/拾取/饱食/机动/形态强化触发
	&"tan_shi_hui_fu": &"zeng_yi", &"shi_fu_zhe": &"zeng_yi",
	&"da_wei_wang": &"zeng_yi", &"ruan_lin": &"zeng_yi",
	&"fu_rou_you_er": &"zeng_yi", &"xie_ya_ji_dong": &"zeng_yi",
	&"shun_feng_yi": &"zeng_yi", &"you_ming_ti": &"zeng_yi",
	&"xing_chuan_bo_san": &"zeng_yi", &"ming_lei_lin": &"zeng_yi",
	&"jin_shu_chi_li": &"zeng_yi", &"duo_tou_rong_cuo": &"zeng_yi",
	&"hua_xiang_yi": &"zeng_yi", &"lie_kong_bu": &"zeng_yi",
	&"ji_yin_she_lu": &"zeng_yi", &"ju_qun": &"zeng_yi",
	# 反甲刺：受击反击/毒棘/鳞刺
	&"ying_lin_fan_ji": &"fan_jia", &"jue_jing_fan_yao": &"fan_jia",
	&"du_ji_hu_ti": &"fan_jia", &"bei_ci_zhi_jue": &"fan_jia",
	&"jin_shen_ji_ma": &"fan_jia", &"ye_cha_fan": &"fan_jia",
	&"po_jia_long_lin": &"fan_jia", &"you_ling_chuan_hai": &"fan_jia",
	&"xiu_lin": &"fan_jia", &"gu_zhi_zhong_jia": &"fan_jia",
	&"wang_ling_gu_qu": &"fan_jia", &"shen_yuan_zhuang_jia": &"fan_jia",
	&"bao_lie_ti_zhi": &"fan_jia",
	# 吸血丝：咬击注线/撕裂/连锁
	&"du_xian": &"xi_xue", &"si_lie_chi": &"xi_xue",
	&"shen_shang_xian": &"xi_xue", &"bao_shi_lian_suo": &"xi_xue",
}

# 机械船十招 → v2 贴图资源键（船不是 NengLi，单独一组给覆盖测试）
# 批次 18（2026-12-03）：补齐 chuan_yu_wang / chuan_dao_dan，「招式本体」八招全走 v2 贴图
# 批次 32（2026-12-04）：第五艘猎杀舰双招入列（图内自带深渊金涂装，同享 CHUAN_KU 豁免染色）
const CHUAN_KU: Array[StringName] = [&"chuan_zha_dan", &"chuan_chuan_mao", &"chuan_tan_zhao", &"chuan_yu_cha",
	&"chuan_ji_zai_ji", &"chuan_sheng_na", &"chuan_yu_wang", &"chuan_dao_dan",
	&"chuan_dian_mai_chong_ji", &"chuan_gui_dao_da_ji"]

# 被动专属触发特效（TASK-032）：被动 id → {key=资源键, bei=体长系数, chi_xu=循环特效寿命(秒)}
# 尺寸口径：贴身被动 = 持有者体长 × bei；xing_yu_ling_yu 全屏不随体型
# 触发点分散在 yu.gd / yu_npc.gd / zhuan_shu_ku 各模块，统一从这里查表播
const BEI_DONG_KU := {
	# —— 通用被动 ——
	&"ying_lin_fan_ji": {"key": &"bd_ying_lin_fan_ji", "bei": 1.1},
	&"du_ji_hu_ti": {"key": &"bd_du_ji_hu_ti", "bei": 1.1},
	&"du_xian": {"key": &"bd_du_xian", "bei": 0.9},
	&"jue_jing_fan_yao": {"key": &"bd_jue_jing_fan_yao", "bei": 1.2},
	&"shen_shang_xian": {"key": &"bd_shen_shang_xian", "bei": 1.3, "chi_xu": 1.5},
	&"tan_shi_hui_fu": {"key": &"bd_tan_shi_hui_fu", "bei": 0.9},
	&"yin_ni_qi_xi": {"key": &"bd_yin_ni_qi_xi", "bei": 1.1, "chi_xu": 2.8},
	# —— 被动补全批（all_119 §被动补全 8 条）——
	&"bei_ci_zhi_jue": {"key": &"bd_bei_ci_zhi_jue", "bei": 1.0},
	&"fu_rou_you_er": {"key": &"bd_fu_rou_you_er", "bei": 1.0},
	&"lie_shou_zhi_jue": {"key": &"bd_lie_shou_zhi_jue", "bei": 1.0},
	&"ruan_lin": {"key": &"bd_ruan_lin", "bei": 1.0},
	&"shi_fu_zhe": {"key": &"bd_shi_fu_zhe", "bei": 0.9},
	&"da_wei_wang": {"key": &"bd_da_wei_wang", "bei": 1.0},
	&"ling_min_wei_qi": {"key": &"bd_ling_min_wei_qi", "bei": 1.0, "chi_xu": 2.8},
	# —— 只借已有键的被动（无专属新写资源；登记口径与图鉴一致）——
	&"dian_gan_shou_qi": {"key": &"dian_gan_shou_qi", "bei": 1.1},
	&"xiu_lin": {"key": &"xiu_lin", "bei": 0.9},
	&"bao_shi_lian_suo": {"key": &"bao_shi_lian_suo", "bei": 1.0},
	&"si_lie_chi": {"key": &"si_lie_chi", "bei": 0.9},
	# —— 进化被动（凹凸蜗牛鱼）——
	&"ning_jiao_tan_fu": {"key": &"bd_ning_jiao_tan_fu", "bei": 1.1},
	&"ji_yin_she_lu": {"key": &"bd_ji_yin_she_lu", "bei": 1.3},
	&"xie_ya_ji_dong": {"key": &"bd_xie_ya_ji_dong", "bei": 1.4},
	# —— 进化被动（电鳗）——
	&"duo_tou_rong_cuo": {"key": &"bd_duo_tou_rong_cuo", "bei": 1.2},
	&"ming_lei_lin": {"key": &"bd_ming_lei_lin", "bei": 1.5},
	&"jin_shu_chi_li": {"key": &"bd_jin_shu_chi_li", "bei": 1.5},
	# —— 进化被动（旗鱼）——
	&"ye_cha_fan": {"key": &"bd_ye_cha_fan", "bei": 1.3},
	&"hua_xiang_yi": {"key": &"bd_hua_xiang_yi", "bei": 1.4, "chi_xu": 1.2},
	&"you_ling_chuan_hai": {"key": &"bd_you_ling_chuan_hai", "bei": 1.3},
	# —— 进化被动（剑鱼）——
	&"wang_ling_gu_qu": {"key": &"bd_wang_ling_gu_qu", "bei": 1.4},
	&"lie_kong_bu": {"key": &"bd_lie_kong_bu", "bei": 1.2},
	&"po_jia_long_lin": {"key": &"bd_po_jia_long_lin", "bei": 1.2},
	# —— 进化被动（蓑鲉）——
	&"gong_sheng_hai_kui": {"key": &"bd_gong_sheng_hai_kui", "bei": 1.3},
	&"jin_shen_ji_ma": {"key": &"bd_jin_shen_ji_ma", "bei": 1.4},
	&"she_fa_pen_du": {"key": &"bd_she_fa_pen_du", "bei": 1.2},
	# —— 进化被动（大眼金枪鱼）——
	&"shun_feng_yi": {"key": &"bd_shun_feng_yi", "bei": 1.4, "chi_xu": 1.6},
	&"gu_zhi_zhong_jia": {"key": &"bd_gu_zhi_zhong_jia", "bei": 1.1},
	&"lei_yan_suo_ding": {"key": &"lei_yan", "bei": 1.4},
	# —— 进化被动（灯笼鱼）——
	&"you_ming_ti": {"key": &"bd_you_ming_ti", "bei": 1.2, "chi_xu": 3.0},
	&"xing_zuo_yu_hui": {"key": &"bd_xing_zuo_yu_hui", "bei": 1.2, "chi_xu": 1.0},
	&"bao_lie_ti_zhi": {"key": &"bd_bao_lie_ti_zhi", "bei": 1.2},
	# —— 进化被动（鲸鲨）——
	&"xian_shan_zhi_bei": {"key": &"bd_xian_shan_zhi_bei", "bei": 1.5, "chi_xu": 3.0},
	&"shen_yuan_zhuang_jia": {"key": &"bd_shen_yuan_zhuang_jia", "bei": 1.4},
	&"xing_yu_ling_yu": {"key": &"bd_xing_yu_ling_yu", "kuan": "quan_ping", "bei": 1.2},
	# —— 进化被动（钻光鱼）——
	&"ju_qun": {"key": &"bd_ju_qun", "bei": 1.2, "chi_xu": 2.0},
	&"xing_chuan_bo_san": {"key": &"bd_xing_chuan_bo_san", "bei": 1.4},
	&"ji_guang_gui_ji": {"key": &"ji_guang", "bei": 1.6},
}


static func bo_dan_guang_huan(chi_you: Node2D, bian_hao: StringName, chi_miao: float,
		zhi_jing := 0.0, tu: Texture2D = null) -> Sprite2D:
	# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）。
	# 常驻型被动不再播 bd_* 复杂持续特效（PixelVfxNode 多层 + 每帧 _process 粒子），
	# 改挂单个静态淡光环 Sprite：固定透明度 0.35、随持有者移动（直接挂在持有者身上，
	# 零逐帧脚本、零粒子）；到期淡出回收，重复调用同 bian_hao 只续期不重复建环。
	# bian_hao 用于按被动区分环（同一持有者可并存多环，互不干扰）；
	# chi_miao = 寿命秒（脉冲型传「节流间隔+0.6」近似常驻，窗口型传窗口秒数）；
	# zhi_jing = 环直径 px（默认持有者体长 × 1.35）。旧 bd_* 资源与注册保留不删。
	# 批次 35：tu 可传自定义贴图（深渊凝视传 jn_shen_yuan_ning_shi 首帧裁图），
	# 缺省仍用通用淡光环；缩放基准跟贴图宽走（通用环 128 / 首帧裁图按实际宽）。
	if chi_you == null or not is_instance_valid(chi_you) or not chi_you.is_inside_tree():
		return null
	var tie := StringName("dan_guang_huan_" + String(bian_hao))
	var huan: Sprite2D = null
	if chi_you.has_meta(tie):
		var jiu_jie: Variant = chi_you.get_meta(tie)
		if jiu_jie is Sprite2D and is_instance_valid(jiu_jie) and not jiu_jie.is_queued_for_deletion():
			huan = jiu_jie
	if huan == null:
		huan = Sprite2D.new()
		var tie_tu := tu if tu != null else DAN_GUANG_HUAN_TU
		huan.texture = tie_tu
		huan.modulate = Color(1.0, 1.0, 1.0, 0.0)
		huan.z_index = -1  # 环垫在鱼身下面，不挡本体
		huan.set_meta(&"texiao_key", &"dan_guang_huan")
		huan.set_meta(&"dan_guang_huan_bian", bian_hao)
		var jing := zhi_jing if zhi_jing > 0.0 else ti_kuan(chi_you) * 1.35
		huan.scale = Vector2.ONE * maxf(0.1, jing / maxf(1.0, float(tie_tu.get_width())))
		chi_you.add_child(huan)
		huan.position = Vector2.ZERO
		chi_you.set_meta(tie, huan)
		var jin: Tween = huan.create_tween()
		jin.tween_property(huan, "modulate:a", 0.35, 0.25)
	# 续期：旧的淡出补间作废，重新按 chi_miao 延迟淡出（到时整环回收，被动卸装自动清）
	if huan.has_meta(&"dan_guang_huan_tui") and is_instance_valid(huan.get_meta(&"dan_guang_huan_tui")):
		(huan.get_meta(&"dan_guang_huan_tui") as Tween).kill()
	var tui: Tween = huan.create_tween()
	tui.tween_interval(maxf(0.1, chi_miao))
	tui.tween_property(huan, "modulate:a", 0.0, 0.4)
	tui.tween_callback(func() -> void:
		if is_instance_valid(chi_you) and chi_you.has_meta(tie) and chi_you.get_meta(tie) == huan:
			chi_you.remove_meta(tie)
		if is_instance_valid(huan):
			huan.queue_free())
	huan.set_meta(&"dan_guang_huan_tui", tui)
	return huan


static func bo_bei_dong(bian_hao: StringName, chi_you: Node, mu: Node = null,
		can_shu: Dictionary = {}) -> Node2D:
	# 被动专属触发特效（TASK-032）：按被动 id 查表，贴身尺寸 = 持有者体长 × bei
	# chi_you = 被动持有者（玩家/鱼）；mu = 表现落点（默认持有者身上，毒棘等传攻击者）
	# 尺寸/位置都取 mu 的体长与位置；can_shu 直通 bo_ming（gen_sui / chi_xu / fan / tint）
	if chi_you == null or not is_instance_valid(chi_you) or not chi_you.is_inside_tree():
		return null
	var pei: Dictionary = BEI_DONG_KU.get(bian_hao, {})
	if pei.is_empty():
		return null
	# 批次 11：被动特效同样统一内置 CD（bd_ 前缀键与 bo_ming 的 key 键空间隔离）；
	# lie_shou_zhi_jue 这类「0.5s 刷新重播」的机制性标记在 CD_BIAO 给短 CD
	if not _guo_cd(StringName("bd_" + String(bian_hao))):
		return null
	var luo := mu if mu != null and is_instance_valid(mu) else chi_you
	var kuan := 0.0
	if String(pei.get("kuan", "")) == "quan_ping":
		kuan = maxf(shi_kou_chi_cun().x, shi_kou_chi_cun().y) * float(pei.get("bei", 1.2))
	else:
		kuan = ti_kuan(luo) * maxf(float(pei.get("bei", 1.0)), 0.1)
	var cs: Dictionary = {"chi_xu": float(pei.get("chi_xu", 0.0))}
	for jian in can_shu:
		cs[jian] = can_shu[jian]
	cs[&"mian_cd"] = true  # 批次 11：bei_dong 入口已查过 bian_hao 的 CD，bo_ming 层不重复拦
	# 批次 51：被动变体分流——登记元素的被动把资源键换成对应变体 + 染色；CD 键仍是
	# bd_+bian_hao（变体不绕过内置 CD）；未登记的被动走原 BEI_DONG_KU 专属特效。
	var bo_key: StringName = pei["key"]
	var yuan: StringName = BEI_DONG_YUAN_SU.get(bian_hao, &"")
	var zou_bian := false
	if yuan != &"":
		var bian: Dictionary = BEI_DONG_BIAN_TI.get(yuan, {})
		# 批次58：C2 变体贴图加载守卫——键未登记或 JSON 缺失（you() 为假）时回退批次51 占位键+tint，不炸。
		if not bian.is_empty() and not you(bian["key"]) and BEI_DONG_BIAN_TI_HUI_LUO.has(yuan):
			bian = BEI_DONG_BIAN_TI_HUI_LUO[yuan]
		if not bian.is_empty():
			bo_key = bian["key"]
			zou_bian = true
			if bian["tint"] != null and not cs.has("tint"):
				cs["tint"] = bian["tint"]  # 调用方显式传的 tint 优先
	if cs.has("da_ji"):
		cs["da_ji_yuan"] = &"bei_dong"  # 批次 3（2026-11-30）：被动触发的打击感按「被动」归类闪白内置 CD
	var fx: Node2D = bo_ming(bo_key, luo.get_parent() if luo.get_parent() != null else chi_you.get_parent(),
			(luo.global_position if luo is Node2D else chi_you.global_position), kuan, cs)
	if fx != null and zou_bian:
		# 语义键保留：排查/测试按原 bd_ 键找节点照旧；变体键另存 texiao_bian_ti
		#（占位变体键与原键同名时也标记，测试按 texiao_bian_ti 识别分流是否生效）
		if bo_key != pei["key"]:
			fx.set_meta(&"texiao_key", pei["key"])
		fx.set_meta(&"texiao_bian_ti", bo_key)
		# 批次60：被动变体贴身收敛——用户反馈「什么东西贴我身上」：增益环（金环+黄三角）、
		# 吸血丝（紫红螺旋）等被动变体原样 z=5 盖在鱼身上、体长×0.9 全尺寸、不透明，连吞时
		# 几乎常驻叠身。改成垫背层（z=-1，同批次27淡光环惯例）+ 半透明 0.55 + 缩到 0.85，
		# 动画保留只收敛观感；攻击变体（打在目标上的命中反馈）不受影响。
		fx.z_index = -1
		fx.modulate.a *= 0.55
		fx.scale *= 0.85
	return fx


static func aur_ma_chong(yu: Node, bian: StringName, jian_ge: float) -> bool:
	# 光环脉冲节流（玩家/模块通用，TASK-032）：到点返回 true 并把毫秒记进目标 meta
	# 默认远古值保证首次必定触发；节流间隔秒；调用方只在「被动已装备」时调
	if yu == null or not is_instance_valid(yu):
		return false
	var xian_zai := Time.get_ticks_msec()
	var jian := StringName("texiao_aur_" + String(bian))
	var shang := float(yu.get_meta(jian, -100000.0))
	if xian_zai - shang < jian_ge * 1000.0:
		return false
	yu.set_meta(jian, float(xian_zai))
	return true


static func bei_dong_key(bian_hao: StringName) -> StringName:
	# 被动 id → v2 资源键（bo_ming 直连时用；bo_bei_dong 已含查表，未登记返回空名）
	var pei: Dictionary = BEI_DONG_KU.get(bian_hao, {})
	return StringName(String(pei.get("key", "")))


static func ji_neng_key(bian_hao: StringName) -> StringName:
	# 技能 id → 特效键；未登记返回空名（调用方可回退旧特效）
	return JI_NENG_KU.get(bian_hao, &"")


static func zi_yuan(key: StringName) -> Dictionary:
	# v2 资源表查条目（表由烘焙脚本生成）
	var biao = TeXiaoKuZiYuan.ZI_YUAN
	return biao.get(String(key), {})


static func you(key: StringName) -> bool:
	# 是否有可用资源（测试 / 调用方判回退）
	var zi := zi_yuan(key)
	if zi.is_empty() or not SHI_YONG_V2:
		return false
	return not XiangSuTeXiao.qu_lu(String(zi["lu"])).is_empty()


static func ti_kuan(node: Node, mo_ren := 100.0) -> float:
	# 鱼的实际体长（世界像素）：玩家 yu.gd / NPC yu_npc.gd 都有 ti_chang()
	if node != null and is_instance_valid(node) and node.has_method(&"ti_chang"):
		return maxf(float(node.call(&"ti_chang")), 1.0)
	return mo_ren


static func ti_gao(node: Node, mo_ren := 80.0) -> float:
	if node != null and is_instance_valid(node) and node.has_method(&"ti_gao"):
		return maxf(float(node.call(&"ti_gao")), 1.0)
	return mo_ren


static func ban_jing_kuan(node: Node, neng, dang: int, xi_shu := 2.0) -> float:
	# 范围型目标像素宽：直接借 yu.gd 的判定半径唯一入口（身位/固定像素/体长下限都已算好）
	# 否则特效和判定圈差 34%（100 vs 152 基准），验收 ±10% 过不了
	if node == null or not is_instance_valid(node) or not node.has_method(&"ji_neng_ban_jing"):
		return 100.0
	return maxf(float(node.call(&"ji_neng_ban_jing", neng, dang)) * xi_shu, 1.0)


static func can_ying(gen: Node, mu: Node2D, se := Color(1.0, 0.75, 0.95, 0.5), miao := 0.35,
		dong: AnimatedSprite2D = null) -> void:
	# 残影（批次 4，2026-11-30）：抓序列帧当前帧贴图生成一张渐隐快照——孔雀幻影拖尾/流星跃星尘共用。
	# dong 缺省拿 mu 自己当序列帧源；流星跃要传鱼的 AnimatedSprite2D（鱼本体是 CharacterBody2D，且悬空抬的是显示层）。
	# 目标不是序列帧（或帧图取不到）就静默跳过：纯表现，不能影响判定
	if gen == null or mu == null or not is_instance_valid(mu) or not gen.is_inside_tree():
		return
	var yuan := dong if dong != null else (mu as AnimatedSprite2D)
	if yuan == null or not is_instance_valid(yuan) or yuan.sprite_frames == null:
		return
	var tu := yuan.sprite_frames.get_frame_texture(yuan.animation, yuan.frame)
	if tu == null:
		return
	var kuai := Sprite2D.new()
	kuai.texture = tu
	kuai.flip_h = yuan.flip_h
	kuai.scale = mu.scale
	kuai.modulate = se
	kuai.z_index = 0
	gen.add_child(kuai)
	kuai.global_position = yuan.global_position
	var twn := kuai.create_tween()
	twn.tween_property(kuai, "modulate:a", 0.0, miao)
	twn.tween_callback(kuai.queue_free)


static func bo_ming(key: StringName, gen: Node, wei: Vector2, kuan_px: float,
		can_shu: Dictionary = {}) -> Node2D:
	# 世界坐标播一套特效：kuan_px = 屏幕目标宽（像素）
	# TASK-032 起：命中新库映射 → 播 PixelVfxNode 程序特效；未命中 → 旧 v2 烘焙资源（按可见内容宽换算缩放）
	if not SHI_YONG_V2:
		return null
	if gen == null or not is_instance_valid(gen) or not gen.is_inside_tree():
		return null
	# 批次 11：全局统一内置 CD——同名特效默认 1.5s（CD_BIAO 例外表可覆盖）内第二次直接拦，
	# 返回 null 但置 _quan_ju_bei_lan（拦截 ≠ 资源缺失）。fan_kui / bei_dong / 填充递归转发
	# 时带 can_shu[&"mian_cd"]=true 跳过（各自入口已查过自己的语义键，不能双层拦）
	_quan_ju_bei_lan = false
	if not bool(can_shu.get(&"mian_cd", false)) and not _guo_cd(key):
		_quan_ju_bei_lan = true
		return null
	# 填充模式（2026-11-28）：单条不拉大，封顶单份尺寸、多份小特效填满范围
	if can_shu.has(&"tian"):
		return _tian_chong_bo_ming(key, gen, wei, kuan_px, can_shu)
	if SHI_YONG_XIN_KU:
		var xin_id := xin_ku_id(key)
		if xin_id != "":
			que_bao_hui_guang()
			# da_ji（2026-11-28）：1 = 暴击 / 2 = 大招 → 顿帧 + 1 帧反色闪 + 沿 da_ji_fang 的阻尼微震；da_ji_fang 缺省取特效朝向
			var da_ji_fang := Vector2.RIGHT
			if can_shu.has("da_ji_fang"):
				da_ji_fang = can_shu["da_ji_fang"]
			elif can_shu.has("jiao"):
				da_ji_fang = Vector2.RIGHT.rotated(float(can_shu["jiao"]))
			var xin := VfxManager.play_vfx(gen, xin_id, Vector2.ZERO, 0.0, 1.0, 2.0,
					int(can_shu.get("da_ji", 0)), da_ji_fang,
					StringName(String(can_shu.get("da_ji_yuan", &"ji_neng"))))  # 闪白内置 CD 来源：默认按技能算（批次 3，2026-11-30）
			if xin != null:
				# 缩放归一：调用方 kuan_px 是硬口径（特效宽=判定直径/体长×系数），
				# 覆盖掉库内每条 setup 自带的设计系数，保证可见宽精确等于目标宽；
				# fan = 朝左镜像（与旧路径 _jian_chi 帧翻转同义），方向性特效必须跟手
				var xin_suo := maxf(kuan_px, 1.0) / XIN_KU_JI_ZHUN
				xin.effect_scale = xin_suo
				if can_shu.has("jiao"):
					# 全向旋转（批次 B1，2026-11-27）：整条特效按 jiao（弧度）旋转，画面朝向 = 技能朝向。
					# 库内程序特效都是「朝右画」的，所以 jiao = dang_qian_jiao 即可全向。
					# 传了 jiao 就不再做水平镜像（旋转已接管左右），x 缩放保持正值避免二次翻转。
					xin.scale = Vector2(xin_suo, xin_suo)
					xin.rotation = float(can_shu["jiao"])
				else:
					xin.scale = Vector2(-xin_suo if bool(can_shu.get("fan", false)) else xin_suo,
							xin_suo)
				xin.add_to_group(&"xiang_su_te_xiao")
				xin.add_to_group(ZU_V2)
				xin.z_index = 0
				# 批次 51：新库路径补 tint 染色（元素变体用；语义与旧贴图路径 tint 一致）
				if can_shu.has("tint"):
					xin.modulate = can_shu["tint"]
				xin.set_meta(&"texiao_key", key)
				xin.global_position = wei
				# S 级大招加料（2026-11-28）：表内大招多放一圈像素级水下折射波 + 余韵微粒 + 染色光斑
				VfxManager.da_zhao_jia_liao(gen, xin.vfx_id, wei, kuan_px)
				# gen_sui 用无类型中转：目标可能已释放（延迟播放时鱼已死），直接取强类型会报错
				var xin_gen_sui_v: Variant = can_shu.get("gen_sui")
				if is_instance_valid(xin_gen_sui_v) and xin_gen_sui_v is Node2D:
					var xin_gen_sui: Node2D = xin_gen_sui_v as Node2D
					# 跟随：套一层跟随容器贴着目标走（新库节点不能换脚本，用父子挂载等价实现）
					var gen_sui_xin := GEN_SUI_XIN_JIAO_BEN.new() as Node2D
					gen_sui_xin.mu_biao = xin_gen_sui
					gen_sui_xin.pian_yi = wei - xin_gen_sui.global_position
					gen.add_child(gen_sui_xin)
					gen_sui_xin.global_position = wei
					gen.remove_child(xin)
					gen_sui_xin.add_child(xin)
					xin.position = Vector2.ZERO
				# xun_huan（2026-11-27）：把「播一遍就完」的短片改成循环，给窗口型技能用。
				# 以前 kun_tun/lei_bao_yun 这类单次片传了 chi_xu 也没用——片长到了节点就自毁，
				# 技能窗口还没结束画面已经空了（实机反馈：技能持续时间不够特效）
				if bool(can_shu.get("xun_huan", false)):
					xin.loop = true
				var xin_chi := float(can_shu.get("chi_xu", 0.0))
				if xin_chi <= 0.0 and xin.loop:
					# 循环特效没收到时长：先借旧资源表的 chi_xu 兜底（老调用点语义），
					# 仍为 0 就用库内 duration×2 强制自毁——循环特效绝不允许泄漏常驻
					xin_chi = float(zi_yuan(key).get("chi_xu", 0.0))
					if xin_chi <= 0.0:
						xin_chi = xin.duration * 2.0
				if xin_chi > 0.0:
					_ding_shi_ting(xin, xin_chi)
				return xin
	var zi := zi_yuan(key)
	if zi.is_empty():
		return null
	var jie := XiangSuTeXiao.qu_lu(String(zi["lu"]))
	if jie.is_empty():
		return null
	var fan := bool(can_shu.get("fan", false))
	var fx := _jian_chi(jie, fan)
	var bi := maxf(kuan_px, 1.0) / XiangSuTeXiao.ke_jian_kuan(jie)
	fx.scale = Vector2.ONE * bi * float(can_shu.get("bei", 1.0))
	# 批次27：贴图路径补 jiao 全向旋转——主动技本体层换序列帧后，方向性技能
	# （鱼雷/长矛/水刀/钻突/凝视光锥等）在旧程序特效路径的 jiao 语义必须等价保留；
	# 与上方新库路径同口径：传 jiao 即以全向旋转为准
	if can_shu.has("jiao"):
		fx.rotation = float(can_shu["jiao"])
	if can_shu.has("tint"):
		fx.modulate = can_shu["tint"]
	fx.set_meta(&"texiao_key", key)
	gen.add_child(fx)
	fx.global_position = wei
	# 批次27：gen_sui 改先取 Variant 再判活——填充模式延迟份 lambda 在目标离场后补播时，
	# 直接把已释放对象赋给 Node2D 类型变量会报 freed instance 脚本错误（旧键走新库路径
	# 摸不到这行，本体层换序列帧贴图后暴露）
	var gen_sui_v: Variant = can_shu.get("gen_sui")
	var gen_sui: Node2D = null
	if is_instance_valid(gen_sui_v) and gen_sui_v is Node2D:
		gen_sui = gen_sui_v
	if gen_sui != null:
		# 跟随：挂 TeXiaoGenSui，每帧贴到目标当前位置 + 生成时偏移
		# 批次27：set_script 对已进树节点不会自动启用 _process（运行时换脚本不重走 ready 的
		# 处理开关）——必须显式 set_process(true)，否则蓄力光钉在出生点不跟人（#23b 跟随断言暴露）
		fx.set_script(GEN_SUI_JIAO_BEN)
		fx.set(&"mu_biao", gen_sui)
		fx.set(&"pian_yi", wei - gen_sui.global_position)
		fx.set_process(true)
	_bu_chong(fx, jie, can_shu)
	return fx


static func bo_ming_yuan_su(key: StringName, gen: Node, wei: Vector2, kuan_px: float,
		can_shu: Dictionary = {}, yuan_su: StringName = &"") -> Node2D:
	# 批次 51：技能施法特效按元素分流成 6 个攻击变体（bo_ming 的元素分发入口）。
	# 元素来源：显式 yuan_su > JI_NENG_YUAN_SU 查表（key → 元素）；两边都拿不到元素 →
	# 原样 bo_ming（未登记的专属视觉不误伤）；显式传了未知元素名 → 缺元素默认物理变体。
	# 变体只换资源键 + 染色：CD / gen_sui / chi_xu / jiao / da_ji / tian 等参数原样透传
	# bo_ming；节点 meta texiao_key 保留调用方语义键，变体键另存 texiao_bian_ti（排查双通道）。
	var yuan: StringName = yuan_su
	if yuan == &"":
		yuan = JI_NENG_YUAN_SU.get(key, &"")
		if yuan == &"":
			return bo_ming(key, gen, wei, kuan_px, can_shu)
	var pei: Dictionary = GONG_JI_BIAN_TI.get(yuan, GONG_JI_BIAN_TI[YUAN_SU_MO_REN])
	# 批次58：C1 变体贴图加载守卫——键未登记或 JSON 缺失（you() 为假）时回退批次51 占位键+tint，不炸。
	if not you(pei["key"]) and GONG_JI_BIAN_TI_HUI_LUO.has(yuan):
		pei = GONG_JI_BIAN_TI_HUI_LUO[yuan]
	var bian_key: StringName = pei["key"]
	var cs := can_shu.duplicate()  # 不污染调用方的字典
	if pei["tint"] != null and not cs.has("tint"):
		cs["tint"] = pei["tint"]  # 调用方显式传的 tint 优先
	var fx := bo_ming(bian_key, gen, wei, kuan_px, cs)
	if fx != null:
		fx.set_meta(&"texiao_key", key)
		fx.set_meta(&"texiao_bian_ti", bian_key)
	return fx


static func _tian_chong_bo_ming(key: StringName, gen: Node, wei: Vector2, kuan_px: float,
		can_shu: Dictionary) -> Node2D:
	# 填充模式：单份可见宽封顶 XIN_KU_JI_ZHUN × TIAN_FENG_DING_BEI，超出的范围用
	# TIAN_ZUI_DUO 份原始大小的小特效沿线/圈/撒填满，逐份错开 TIAN_JIAN_GE 秒出现。
	# 第 0 份当场播并作为返回值（调用方的 null 判断/旋转照旧），其余份用计时器延迟播。
	# chi_xu / xun_huan / gen_sui / jiao 等参数每份直通：圈的各份各自 gen_sui 会保留
	# 自己的圈上偏移（跟着玩家转），线/撒的份到点各自自毁，不泄漏。
	var dan_kuan := minf(maxf(kuan_px, 1.0), XIN_KU_JI_ZHUN * TIAN_FENG_DING_BEI)
	var fan_wei := maxf(float(can_shu.get(&"tian_kuan", kuan_px)), dan_kuan)
	# 范围没超过单份封顶 → 一条就够，走回普通路径（小体型完全不变）
	if fan_wei <= dan_kuan and maxf(kuan_px, 1.0) <= dan_kuan:
		var pu_tong: Dictionary = {}
		for jian in can_shu:
			if jian != &"tian" and jian != &"tian_kuan" and jian != &"tian_jiao":
				pu_tong[jian] = can_shu[jian]
		pu_tong[&"mian_cd"] = true  # 批次 11：首次 bo_ming 已过 CD，填充递归不重复拦
		return bo_ming(key, gen, wei, kuan_px, pu_tong)
	var cs: Dictionary = {}
	for jian in can_shu:
		# tian 三键是填充调度用的，不能带给各份（否则递归）；da_ji 撕成 N 份顿帧会叠 N 次，剥掉（da_ji_yuan 同理）
		if jian != &"tian" and jian != &"tian_kuan" and jian != &"tian_jiao" and jian != &"da_ji" \
				and jian != &"da_ji_yuan":
			cs[jian] = can_shu[jian]
	cs[&"mian_cd"] = true  # 批次 11：第 0 份已过 CD，各份递归/延迟补播不重复拦
	var xing: StringName = can_shu.get(&"tian", &"san")
	var wei_lie: Array[Vector2] = []
	if xing == &"xian":
		# 线：从 wei 起沿 tian_jiao 方向，步距 = 单份宽 × 0.9（微重叠看着连续）
		var jiao := float(can_shu.get(&"tian_jiao", can_shu.get(&"jiao", 0.0)))
		var fang := Vector2(cos(jiao), sin(jiao))
		cs[&"jiao"] = jiao
		var bu := dan_kuan * 0.9
		for i in clampi(int(ceil(fan_wei / bu)), 1, TIAN_ZUI_DUO):
			wei_lie.append(wei + fang * (bu * i))
	elif xing == &"quan":
		# 圈：fan_wei 当直径，各份均匀撒在圈周上（起角随机，看着不机械）
		# 批次 6（2026-11-30 用户反馈）：份中心内收半份宽——份的外缘贴齐判定圈，
		# 磁场护壁这类「圈周填充」特效不再比技能范围大一圈
		var ban := maxf(fan_wei * 0.5 - dan_kuan * 0.5, dan_kuan * 0.5)
		var shu := clampi(int(ceil(TAU * ban / (dan_kuan * 0.8))), 3, TIAN_ZUI_DUO)
		var qi_jiao := randf() * TAU
		for i in shu:
			var a := qi_jiao + TAU * i / shu
			wei_lie.append(wei + Vector2(cos(a), sin(a)) * ban)
	else:
		# 撒：第 0 份在中心，其余在 0.85 半径内伪随机撒（√r 保证面积均匀）
		var ban := fan_wei * 0.5
		var shu := clampi(int(ceil(fan_wei / dan_kuan)) + 2, 3, TIAN_ZUI_DUO)
		wei_lie.append(wei)
		for i in shu - 1:
			var r := ban * 0.85 * sqrt(randf())
			var a := randf() * TAU
			wei_lie.append(wei + Vector2(cos(a), sin(a)) * r)
	var di_yi: Node2D = null
	for i in wei_lie.size():
		var er_wei: Vector2 = wei_lie[i]
		if i == 0:
			di_yi = bo_ming(key, gen, er_wei, dan_kuan, cs)
		else:
			# 延迟份：lambda 按值捕获，节点离场后不再补播
			var wan_gen := gen
			var wan_cs := cs
			var wan_wei := er_wei
			gen.get_tree().create_timer(TIAN_JIAN_GE * i).timeout.connect(func () -> void:
				if wan_gen != null and is_instance_valid(wan_gen) and wan_gen.is_inside_tree():
					bo_ming(key, wan_gen, wan_wei, dan_kuan, wan_cs))
	return di_yi


static func que_bao_hui_guang() -> void:
	# 像素 Bloom（2026-11-28）：当前场景懒建一个 WorldEnvironment，开轻度 HDR 辉光（需要工程设置 viewport/hdr_2d）。
	# 只吃 2 档辉光（3 = 近处小光晕、5 = 远处淡光晕），阈值 1.0：画面里只有超过 1.0 的 HDR 白芯会发烫，
	# 其余 ≤1 的颜色原样不动——边缘仍是硬边像素，不是整体糊一层光。
	var chang_jing := _chang_jing()
	if chang_jing == null or chang_jing.get_node_or_null(^"VfxHuiGuang") != null:
		return
	var huan := Environment.new()
	huan.glow_enabled = true
	huan.glow_intensity = 0.7
	huan.glow_strength = 1.0
	huan.glow_bloom = 0.0
	huan.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	huan.glow_hdr_threshold = 1.0
	huan.glow_hdr_scale = 2.0
	for i in 7:
		huan.set_glow_level(i, 0.0)
	huan.set_glow_level(3, 1.0)
	huan.set_glow_level(5, 0.35)
	var jie := WorldEnvironment.new()
	jie.name = "VfxHuiGuang"
	jie.environment = huan
	chang_jing.add_child(jie)


const FAN_KUI_NEI_ZHI_CD := 1500  # 批次 10（2026-12-01）：命中/暴击爆点内置 CD 1.5s——连咬多鱼时爆点刷屏太卡
const TE_XIAO_NEI_ZHI_CD := 1500  # 批次 11（2026-12-01）：全特效统一内置 CD——所有战斗特效（技能/被动/反馈/界面）1.5s 内同名只冒一次，用户口径「电脑都卡更别说手机」
# 机制性短 CD 例外表：这些键的重复触发是功能本身（周期光环脉冲/锁定框刷新重播），压到 1.5s 会断视觉连续性
const CD_BIAO := {
	&"lie_shou_zhi_jue": 500,
	&"bd_lie_shou_zhi_jue": 500,
	&"bd_dian_gan_shou_qi": 500,  # 电感受器预警自带 0.5s 节流
	&"bd_jin_shu_chi_li": 500,  # 以下五个是被动光环脉冲（_bei_dong_aur_ma 周期重播，间隔 1.0~4.2s）
	&"bd_ye_cha_fan": 500,
	&"bd_shen_shang_xian": 500,
	&"bd_yin_ni_qi_xi": 500,
	&"bd_ling_min_wei_qi": 500,
}
static var _fan_kui_cd := {}  # ming → 上次播放毫秒时间戳
static var _quan_ju_cd := {}  # 批次 11：统一 CD 键（bo_ming 的 key / bo_bei_dong 的 bian_hao）→ 上次毫秒
static var _shang_ci_bei_lan := false  # bo_fan_kui 返回 null 时置位：CD 拦截 ≠ 资源缺失，调用方回退旧火花前必须先看这个
static var _quan_ju_bei_lan := false  # 批次 11：bo_ming 被全局 CD 拦的哨兵（≠资源缺失），语义同 _shang_ci_bei_lan


static func _guo_cd(jian: StringName, mo_ren := TE_XIAO_NEI_ZHI_CD) -> bool:
	# 统一内置 CD 闸门（批次 11）：放行 = true 并记时间戳；拦截 = false（不动时间戳，闸门不是计时器）
	var cd := int(CD_BIAO.get(jian, mo_ren))
	var xian_zai := Time.get_ticks_msec()
	if xian_zai - int(_quan_ju_cd.get(jian, -cd)) < cd:
		return false
	_quan_ju_cd[jian] = xian_zai
	return true


static func bo_fan_kui(ming: StringName, gen: Node, wei: Vector2, mu: Node = null,
		bei := 1.0, can_shu: Dictionary = {}) -> Node2D:
	# 通用战斗反馈：按语义查表，尺寸随施放者/目标体长
	# 批次 11：内置 CD 从「四件套」扩到全部反馈名——tun_shui/tun_yan/bei_yao_si/shi_rou 等
	# 连咬高频源同样 1.5s 一次；CD 键 = fk_ 前缀 + ming（与 bo_ming 的 key 键空间隔离）
	_shang_ci_bei_lan = false
	var pei: Dictionary = FAN_KUI.get(ming, {})
	if pei.is_empty():
		return null
	if not _guo_cd(StringName("fk_" + String(ming))):
		_shang_ci_bei_lan = true  # 是被 CD 拦的，不是资源缺失——别回退旧特效
		return null
	var kuan := 0.0
	match String(pei.get("kuan", "shi_zhe")):
		"mu_biao":
			var can_kao := mu if mu != null else gen
			kuan = ti_kuan(can_kao) * float(pei.get("bei", 1.0)) * bei
		"gu_ding":
			kuan = float(pei.get("bei", 100.0)) * bei
		_:
			# shi_zhe：优先用调用方显式传的施放者（gen 往往只是世界容器，量不到体长）
			var can_kao: Node = can_shu.get("shi_zhe")
			if can_kao == null or not is_instance_valid(can_kao):
				can_kao = mu if mu != null else gen
			kuan = ti_kuan(can_kao) * float(pei.get("bei", 1.0)) * bei
	var can_kao2 := mu if mu != null else gen
	var dian := wei + Vector2(0.0, float(pei.get("y", 0.0)) * ti_gao(can_kao2))
	var cs: Dictionary = can_shu.duplicate()
	cs[&"mian_cd"] = true  # fan_kui 入口已查过语义键 CD，bo_ming 层不重复拦
	return bo_ming(pei["key"], gen, dian, kuan, cs)


static func bo_jie_mian(ming: StringName, can_shu: Dictionary = {}) -> Node2D:
	# 屏幕坐标播界面/全屏特效：懒建 TeXiaoUI（CanvasLayer layer 50，低于弹窗 100）
	# 不挂相机：换场景跟着 current_scene 走；全屏技宽度固定为视口尺寸，不随体型
	if not SHI_YONG_V2:
		return null
	var pei: Dictionary = JIE_MIAN_KU.get(ming, {})
	if pei.is_empty():
		return null
	# 111 条版：fb_san_xuan / fb_jing_sha / sys_* 等界面条目已入新库，优先走程序特效
	var xin_key: StringName = pei["key"]
	if SHI_YONG_XIN_KU and VfxManager.ALL_IDS.has(String(xin_key)):
		var chang_x := _chang_jing(bool(can_shu.get("chang_zhu", false)))
		if chang_x == null:
			return null
		var ceng_x := _jie_mian_ceng(chang_x)
		if ceng_x == null:
			return null
		var shi_x := chang_x.get_viewport().get_visible_rect().size
		var mo_x := float(pei.get("kuan_px", maxf(shi_x.x, shi_x.y) * float(pei.get("kuan", 1.0))))
		var kuan_x := float(can_shu.get("kuan", mo_x))
		var wei_x := Vector2(shi_x.x * 0.5, shi_x.y * float(pei.get("wei_y", 0.5)))
		if can_shu.has("wei"):
			wei_x = can_shu["wei"]
		var xin_j := VfxManager.play_vfx(ceng_x, String(xin_key), Vector2.ZERO, 0.0, 1.0)
		if xin_j != null:
			var suo_j := maxf(kuan_x, 1.0) / XIN_KU_JI_ZHUN
			xin_j.effect_scale = suo_j
			xin_j.scale = Vector2.ONE * suo_j
			xin_j.position = wei_x
			if can_shu.has("tint"):
				xin_j.modulate = can_shu["tint"]
			xin_j.set_meta(&"texiao_key", xin_key)
			xin_j.add_to_group(&"xiang_su_te_xiao")
			xin_j.add_to_group(ZU_V2)
			var chi_j := float(can_shu.get("chi_xu", 0.0))
			if chi_j <= 0.0 and xin_j.loop:
				# 循环全屏没收到时长：借旧资源表 chi_xu 兜底，再不行按库内 duration×2 强制自毁
				chi_j = float(zi_yuan(xin_key).get("chi_xu", 0.0))
				if chi_j <= 0.0:
					chi_j = xin_j.duration * 2.0
			if chi_j > 0.0:
				_ding_shi_ting(xin_j, chi_j)
			return xin_j
	var zi := zi_yuan(pei["key"])
	if zi.is_empty():
		return null
	var jie := XiangSuTeXiao.qu_lu(String(zi["lu"]))
	if jie.is_empty():
		return null
	var chang_jing := _chang_jing(bool(can_shu.get("chang_zhu", false)))
	if chang_jing == null:
		return null
	var ceng := _jie_mian_ceng(chang_jing)
	if ceng == null:
		return null
	var shi_kou := chang_jing.get_viewport().get_visible_rect().size
	var mo_ren_kuan := float(pei.get("kuan_px", maxf(shi_kou.x, shi_kou.y) * float(pei.get("kuan", 1.0))))
	var kuan := float(can_shu.get("kuan", mo_ren_kuan))
	var wei := Vector2(shi_kou.x * 0.5, shi_kou.y * float(pei.get("wei_y", 0.5)))
	if can_shu.has("wei"):
		wei = can_shu["wei"]
	var fx := _jian_chi(jie, false)
	fx.scale = Vector2.ONE * (maxf(kuan, 1.0) / XiangSuTeXiao.ke_jian_kuan(jie))
	if can_shu.has("tint"):
		fx.modulate = can_shu["tint"]
	fx.set_meta(&"texiao_key", pei["key"])
	ceng.add_child(fx)
	fx.position = wei
	_bu_chong(fx, jie, can_shu)
	return fx


static func san_xuan() -> void:
	# 三选一登场：三根光柱按卡片位置立在屏幕 1/4、2/4、3/4 处；红/蓝/绿靠 modulate 上色（底图是中性白）
	var shi_kou := shi_kou_chi_cun()
	var yan := [Color(1.0, 0.42, 0.36), Color(0.42, 0.68, 1.0), Color(0.45, 1.0, 0.55)]
	for i in 3:
		bo_jie_mian(&"san_xuan", {
			"wei": Vector2(shi_kou.x * (0.25 + 0.25 * float(i)), shi_kou.y * 0.45),
			"kuan": 230.0,
			"tint": yan[i],
		})


static func lian_suo() -> void:
	# 暴食连锁：UI 层金数字（资源烘成 x2 COMBO，正好对应窗口期 ×2 咬伤），不随体型缩放
	bo_jie_mian(&"lian_suo")


static func xuan_jiao() -> void:
	# 选角达成：屏幕中央开箱金光；挂根节点（chang_zhu）——切到 Main 后仍能走完 1.6 秒
	bo_jie_mian(&"xuan_jiao", {"chang_zhu": true})


static func zhuan_chang() -> void:
	# 章节 / 死亡转场：全屏像素溶解；挂根节点，切场景时不被一起拆掉
	bo_jie_mian(&"zhuan_chang", {"chang_zhu": true})


static func bian_jie(chao: Vector2) -> void:
	# 边界收缩警告：贴屏幕对应边缘的小标记，固定尺寸（不随体型、不随相机）
	if chao.length_squared() < 0.0001:
		return
	var shi_kou := shi_kou_chi_cun()
	var bian := 52.0
	var wei := shi_kou * 0.5
	if absf(chao.x) >= absf(chao.y):
		wei.x = bian if chao.x < 0.0 else shi_kou.x - bian
	else:
		wei.y = bian if chao.y < 0.0 else shi_kou.y - bian
	bo_jie_mian(&"bian_jie", {"wei": wei})


static func shi_kou_chi_cun() -> Vector2:
	# 当前视口尺寸：UI 定位 / 全屏技换算用
	var chang_jing := _chang_jing()
	if chang_jing == null:
		return Vector2(1280.0, 720.0)
	return chang_jing.get_viewport().get_visible_rect().size


static func gua_zhuang_tai(ming: StringName, mu: Node, bei := 1.2,
		can_shu: Dictionary = {}) -> Node2D:
	# 状态光环：挂目标头顶（局部坐标，跟鱼走），宽度随目标体长；同名先清旧的
	if not SHI_YONG_V2 or mu == null or not is_instance_valid(mu) or not mu.is_inside_tree():
		return null
	var key: StringName = ZHUANG_TAI_KU.get(ming, &"")
	if String(key) == "":
		return null
	xia_zhuang_tai(ming, mu)
	# 111 条版：zt_* 状态光环已入新库（循环条目），生命周期由状态系统 + chi_xu 保险丝双保险
	if SHI_YONG_XIN_KU and VfxManager.ALL_IDS.has(String(key)):
		var xin := VfxManager.play_vfx(mu, String(key), Vector2.ZERO, 0.0, 1.0)
		if xin != null:
			var kuan_xin := ti_kuan(mu) * maxf(bei, 0.1)
			var suo_xin := maxf(kuan_xin, 1.0) / XIN_KU_JI_ZHUN
			xin.effect_scale = suo_xin
			xin.scale = Vector2.ONE * suo_xin
			xin.z_index = int(can_shu.get("z", 0))
			xin.set_meta(&"texiao_key", key)
			xin.set_meta(&"texiao_zt", ming)
			xin.add_to_group(&"xiang_su_te_xiao")
			xin.add_to_group(ZU_V2)
			xin.position = Vector2(0.0, -ti_gao(mu) * 0.75)
			var xin_chi := float(can_shu.get("chi_xu", 0.0))
			if xin_chi > 0.0:
				_ding_shi_ting(xin, xin_chi)  # 与状态时长同步自毁（状态漏清也不泄漏）
			return xin
	var zi := zi_yuan(key)
	if zi.is_empty():
		return null
	var jie := XiangSuTeXiao.qu_lu(String(zi["lu"]))
	if jie.is_empty():
		return null
	var fx := _jian_chi(jie, false)
	# 光环盖在鱼头上方：不挡身体；z 提到 6（状态要一眼可见）
	fx.z_index = int(can_shu.get("z", 0))
	var kuan := ti_kuan(mu) * maxf(bei, 0.1)
	fx.scale = Vector2.ONE * (kuan / XiangSuTeXiao.ke_jian_kuan(jie))
	fx.set_meta(&"texiao_key", key)
	fx.set_meta(&"texiao_zt", ming)
	mu.add_child(fx)
	fx.position = Vector2(0.0, -ti_gao(mu) * 0.75)
	_bu_chong(fx, jie, can_shu)
	return fx


static func xia_zhuang_tai(ming: StringName, mu: Node) -> void:
	# 状态结束：把同名光环淡出释放（状态系统在计时结束时调）；兼容新旧两种特效节点
	if mu == null or not is_instance_valid(mu):
		return
	for zi in mu.get_children():
		if zi is Node2D and zi.has_meta(&"texiao_zt") \
				and String(zi.get_meta(&"texiao_zt")) == String(ming):
			if zi.has_method(&"stop_vfx"):
				zi.stop_vfx()  # 新库循环光环：平滑淡出后自毁
			else:
				shan_chu(zi)


static func qing_shen_shang(mu: Node) -> int:
	# 清掉「挂在 mu 身上」的全部特效（#12 夜叉帆残留 / #4 孔雀幻影残光，2026-11-27）：
	# 跟随容器 mu_biao==mu 的、跟随容器里的特效、mu 的直接子特效都算。
	# 状态光环（texiao_zt）归状态系统管，不在这里清——那是失控/中毒的可见反馈，不是技能残留。
	# 返回清掉的条数（测试用）。长循环特效靠 chi_xu 到点自毁，但换形态要立刻断，不等它自然播完。
	if mu == null or not is_instance_valid(mu):
		return 0
	var shu := get_tree_of(mu)
	if shu == null:
		return 0
	var qing := 0
	for jie in shu.get_nodes_in_group(ZU_V2):
		if jie == null or not is_instance_valid(jie) or jie.is_queued_for_deletion():
			continue
		if jie.has_meta(&"texiao_zt"):
			continue
		var yao_qing := false
		if mu.is_ancestor_of(jie):
			yao_qing = true
		elif _gen_sui_mu(jie) == mu:
			yao_qing = true
		elif jie.get_parent() != null and _gen_sui_mu(jie.get_parent()) == mu:
			yao_qing = true
		if yao_qing:
			_ting_diao(jie)
			qing += 1
	return qing


static func _gen_sui_mu(jie: Node) -> Node:
	# 跟随容器的跟随目标（两种壳都认）；不是跟随容器返回 null
	if jie == null:
		return null
	if jie is TeXiaoGenSuiXin or jie is TeXiaoGenSui:
		var mu = jie.get(&"mu_biao")
		return mu if mu != null and is_instance_valid(mu) else null
	return null


static func _ting_diao(jie: Node) -> void:
	# 能平滑停的走 stop_vfx（循环特效渐隐），其余直接释放
	if jie.has_method(&"stop_vfx"):
		jie.stop_vfx()
	else:
		jie.queue_free()


static func get_tree_of(jie: Node) -> SceneTree:
	if jie != null and is_instance_valid(jie) and jie.is_inside_tree():
		return jie.get_tree()
	return null


static func qing_zhuang_tai(mu: Node) -> void:
	# 死亡 / 复活：清空全部状态光环
	if mu == null or not is_instance_valid(mu):
		return
	for zi in mu.get_children():
		if zi is Node2D and zi.has_meta(&"texiao_zt"):
			if zi.has_method(&"stop_vfx"):
				zi.stop_vfx()
			else:
				shan_chu(zi)


static func shan_chu(fx: Node) -> void:
	# 立刻释放（不淡出）：给状态清除 / 场景收尾用
	if fx != null and is_instance_valid(fx):
		fx.queue_free()


static func _jian_chi(jie: Dictionary, fan: bool) -> AnimatedSprite2D:
	# 建节点：最近邻、按 pivot 摆原点、叠加混合、分组
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = jie["kuang"]
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.z_index = int(jie.get("z_index", 0))
	if String(jie.get("blend", "normal")) == "add":
		var cai := CanvasItemMaterial.new()
		cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = cai
	fx.offset = XiangSuTeXiao.pian_yi(jie, fan)
	fx.flip_h = fan
	fx.add_to_group(&"xiang_su_te_xiao")
	fx.add_to_group(ZU_V2)
	return fx


static func _bu_chong(fx: AnimatedSprite2D, jie: Dictionary, can_shu: Dictionary) -> void:
	# 播放与寿命：一次性播完自毁；循环/长特效按 chi_xu 秒淡出（0 且循环 = 调用方负责释放，如状态光环）
	fx.play(&"bao")
	if not bool(jie.get("xun_huan", false)):
		# 捕获走 WeakRef：节点被外部提前释放时 lambda 报 capture freed 会污染门禁输出
		var ruan: WeakRef = weakref(fx)
		fx.animation_finished.connect(func() -> void:
			var zhu = ruan.get_ref()
			if zhu != null and is_instance_valid(zhu):
				zhu.queue_free())
	var chi = can_shu.get("chi_xu", jie.get("lifetime", 0.0))
	var shi_chang := float(chi) if chi != null else 0.0
	if shi_chang > 0.0:
		_ding_shi_xiao_hui(fx, shi_chang)


static func _ding_shi_ting(fx: Node, shi_chang: float) -> void:
	# 新库循环特效定时收尾：到点调 stop_vfx()（渐隐由库内 stop_fade 自己走完）
	var shu := fx.get_tree()
	if shu == null:
		return
	var ruan: WeakRef = weakref(fx)
	var ding := shu.create_timer(shi_chang)
	ding.timeout.connect(func() -> void:
		var zhu = ruan.get_ref()
		if zhu != null and is_instance_valid(zhu) and not zhu.is_queued_for_deletion():
			zhu.stop_vfx())


static func _ding_shi_xiao_hui(fx: AnimatedSprite2D, shi_chang: float) -> void:
	# 定时淡出：循环特效没有 animation_finished，按时间收；最后 0.15 秒渐隐
	# WeakRef 拿节点，避免特效先自毁时 lambda 抓已释放对象报 capture freed
	var shu := fx.get_tree()
	if shu == null:
		return
	var ruan: WeakRef = weakref(fx)
	var ding := shu.create_timer(shi_chang)
	ding.timeout.connect(func() -> void:
		var zhu = ruan.get_ref()
		if zhu == null or not is_instance_valid(zhu) or zhu.is_queued_for_deletion():
			return
		var tui: Tween = zhu.create_tween()
		tui.tween_property(zhu, "modulate:a", 0.0, 0.15)
		var ruan_tui: WeakRef = weakref(zhu)
		tui.finished.connect(func() -> void:
			var zui = ruan_tui.get_ref()
			if zui != null and is_instance_valid(zui):
				zui.queue_free()))


static func _chang_jing(chang_zhu := false) -> Node:
	# 当前场景根：界面特效挂它下面，换场景自动清掉
	# chang_zhu=true → 挂 SceneTree.root：死亡/转场时切场景后特效还能走完
	var shu := Engine.get_main_loop() as SceneTree
	if shu == null:
		return null
	if chang_zhu:
		if shu.root != null and shu.root.is_inside_tree():
			return shu.root
		return null
	var chang_jing: Node = shu.current_scene
	if chang_jing != null and chang_jing.is_inside_tree():
		return chang_jing
	if shu.root != null and shu.root.is_inside_tree():
		return shu.root
	return null


static func _jie_mian_ceng(chang_jing: Node) -> CanvasLayer:
	# 懒建 TeXiaoUI：屏幕坐标层，放在弹窗（100）之下，游戏世界之上
	# process_mode=Always：三选一弹窗会暂停树，光柱/开箱这些界面特效仍要能播完
	var ceng := chang_jing.get_node_or_null(^"TeXiaoUI") as CanvasLayer
	if ceng == null:
		ceng = CanvasLayer.new()
		ceng.name = "TeXiaoUI"
		ceng.layer = 50
		ceng.process_mode = Node.PROCESS_MODE_ALWAYS
		chang_jing.add_child(ceng)
	return ceng


static func shi_ting_hui_ju() -> ColorRect:
	# 时停灰屏（Gemini T1，2026-11-27）：懒建一张盖全屏的 ColorRect，shader 读屏幕像素去色。
	# 层级：CanvasLayer 1 与 HUD 同层，但插在场景最前 → 先于 HUD 绘制：只灰世界、不灰 HUD。
	# process_mode=Always：专属技时停会 paused 整棵树，灰屏的补间照跑
	var chang_jing := _chang_jing()
	if chang_jing == null:
		return null
	var ceng := chang_jing.get_node_or_null(^"ShiTingHuiCeng") as CanvasLayer
	if ceng == null:
		ceng = CanvasLayer.new()
		ceng.name = "ShiTingHuiCeng"
		ceng.layer = 1
		ceng.process_mode = Node.PROCESS_MODE_ALWAYS
		var ju := ColorRect.new()
		ju.name = "Hui"
		ju.set_anchors_preset(Control.PRESET_FULL_RECT)
		ju.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cai := ShaderMaterial.new()
		cai.shader = SHI_TING_HUI_ZHE_SE
		ju.material = cai
		ju.visible = false
		ceng.add_child(ju)
		chang_jing.add_child(ceng)
		chang_jing.move_child(ceng, 0)
	return ceng.get_node(^"Hui") as ColorRect


static func shi_ting_hui_she(ju: ColorRect, qu_se: float, ban_jing: float, qiang_du: float,
		zhong_xin: Vector2, bao_liu_px: float) -> void:
	# 写 T1 的六个参数：去色强度 / 涟漪半径 / 扭曲强度 / 涟漪中心(屏幕 UV) / 中心保留原色的半径(px)
	# bao_liu_px > 0：涟漪中心这块圆不褪色——时停里主角（聚能发白/金边）保持金白，世界变灰
	ju.visible = qu_se > 0.001  # 去色归零就整张藏掉（涟漪强度此时也已是 0）
	ju.material.set_shader_parameter(&"desat_amount", qu_se)
	ju.material.set_shader_parameter(&"ripple_radius", ban_jing)
	ju.material.set_shader_parameter(&"ripple_strength", qiang_du)
	ju.material.set_shader_parameter(&"ripple_center", zhong_xin)
	ju.material.set_shader_parameter(&"keep_px", bao_liu_px)


static func shi_ting_hui_ju_biao(jie: Node, shi_jie_wei: Vector2) -> Vector2:
	# 世界坐标 → 屏幕归一化坐标（T1 的 ripple_center 用）
	var shi_chuang := jie.get_viewport()
	return (shi_chuang.get_canvas_transform() * shi_jie_wei) / shi_chuang.get_visible_rect().size


static func shi_ting_hui_bian_huan_bei(jie: Node) -> float:
	# 世界像素 → 屏幕像素的换算倍率（相机 zoom × 拉伸）：T1 的 keep_px 按屏幕像素算
	return ((jie.get_viewport().get_canvas_transform().x) as Vector2).length()
