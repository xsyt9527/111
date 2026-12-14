extends Node
class_name VfxManager

## 《深海食纪》全量 119 条程序化像素特效统一入口（Godot 4.7.2）
## 包含：
##   - TASK-032 P0（§3 通用主动 6 + §4 被动 34 = 40 条）
##   - TASK-032 P1（§5 其余主动 33 条，其中 ying_ju_cheng_long 已按 5 分身 6s 环绕啃咬电麻重做）
##   - 补充批（机械船四招 4 + 借用键被动 4 + 通用战斗反馈 16 + 全屏系统 8 + 状态光环 6 = 38 条）
##   - 被动补全批（通用被动专属 bd_* 8 条：6 条 P0 触发 + 2 条 P1 低频循环）
## 合计 119 条全覆盖，零贴图依赖，一行调用：VfxManager.play_vfx(parent, "bd_bei_ci_zhi_jue")

const ALIASES := {
	"jn_yu_lei": "yu_lei_chong_ci",
	"jn_xue_xing": "xue_xing_kuang_re",
	"jn_kuang_bao": "kuang_bao_si_yao",
	"jn_qian_fu": "qian_fu_tu_xi",
	"you_ling": "you_ling_qi_she",
	"kong_jian": "kong_jian_lie_feng",
}

const ALL_IDS: Array[String] = [
	# === P0 §3 通用主动替换 (6) ===
	"yu_lei_chong_ci", "xue_xing_kuang_re", "kuang_bao_si_yao",
	"qian_fu_tu_xi", "you_ling_qi_she", "kong_jian_lie_feng",
	# === P0 §4.1–4.9 专属被动 (27) ===
	"ning_jiao_tan_fu", "ji_yin_she_lu", "xie_ya_ji_dong",
	"duo_tou_rong_cuo", "ming_lei_lin", "jin_shu_chi_li",
	"ye_cha_fan", "hua_xiang_yi", "you_ling_chuan_hai",
	"wang_ling_gu_qu", "lie_kong_bu", "po_jia_long_lin",
	"gong_sheng_hai_kui", "jin_shen_ji_ma", "she_fa_pen_du",
	"shun_feng_yi", "gu_zhi_zhong_jia", "lei_yan_suo_ding",
	"you_ming_ti", "xing_zuo_yu_hui", "bao_lie_ti_zhi",
	"xian_shan_zhi_bei", "shen_yuan_zhuang_jia", "xing_yu_ling_yu",
	"ju_qun", "xing_chuan_bo_san", "ji_guang_gui_ji",
	# === P0 §4.10 通用被动 (7) ===
	"ying_lin_fan_ji", "du_ji_hu_ti", "du_xian", "jue_jing_fan_yao",
	"shen_shang_xian", "tan_shi_hui_fu", "yin_ni_qi_xi",
	# === P1 §5 通用主动其余 (8) ===
	"chang_mao_chuan_ci", "fang_dian_ma_bi", "ji_su_tu_jin", "ruo_dian_dong_cha",
	"xuan_wo", "ni_liu_shan_bi", "ying_ke_hu_ti", "you_er_qi_pao",
	# === P1 §5 鱼种主动上篇 (13) ===
	"tai_sui_ge_rou", "qiang_suan_pen_tu", "chao_ya_shui_dao",
	"lei_bao_zhao_huan", "jiu_tou_dian_wang", "ci_chang_hu_bi",
	"huan_feng", "po_kong_fu_chong",
	"ju_du_tu_ci", "luo_xuan_zuan_tu",
	"ji_guan_fan_jia", "kong_que_huan_ying", "shi_hua_zhi_tong",
	# === P1 §5 鱼种主动下篇 (12) ===
	"liu_xing_yue", "shen_ju_chong_feng", "qian_yan_qi_she",
	"gui_huo_yin_lu", "xing_chen_yin_xing", "lin_guang_bao_shan",
	"kun_tun_tian_di", "shen_yuan_xuan_wo", "tun_xing",
	"ying_ju_cheng_long", "zu_zhou_bao_zi", "deng_li_zi_qi_she",
	# === 补充批 P0：机械船四招 (4) + 借用键被动 (4) ===
	"chuan_zha_dan", "chuan_chuan_mao", "chuan_tan_zhao", "chuan_yu_cha",
	"dian_gan_shou_qi", "xiu_lin", "bao_shi_lian_suo", "si_lie_chi",
	# === 补充批 P1：通用战斗反馈 (16) ===
	"fb_ming_zhong", "fb_zhi_ming", "fb_zhi_ming_shu", "fb_shou_ji",
	"fb_bao_lie", "fb_fan_shang", "fb_fan_shang_fen", "fb_tun_shui",
	"fb_tun_yan", "fb_bei_yao_si", "fb_si_wang", "fb_sheng_ji",
	"fb_xiao_hua", "fb_chi_rou", "fb_lian_suo", "fb_bian_jie",
	# === 补充批 P1：全屏/界面/系统 (8) ===
	"fb_san_xuan", "fb_jing_sha", "sys_jin_hua", "sys_xuan_jiao",
	"sys_shi_rou", "sys_zhuan_chang", "sys_cheng_jiu", "sys_xue_tiao",
	# === 补充批 P1：状态光环 (6, 全部🔁循环) ===
	"zt_shi_hua", "zt_feng_kuang", "zt_kong_ju",
	"zt_mei_huo", "zt_dian_ma", "zt_du_yun",
	# === 被动补全批：通用被动专属 (8：6 条 P0 单次 + 2 条 P1 循环) ===
	"bd_bei_ci_zhi_jue", "bd_fu_rou_you_er", "bd_lie_shou_zhi_jue",
	"bd_ruan_lin", "bd_shi_fu_zhe", "bd_da_wei_wang",
	"bd_ling_min_wei_qi", "bd_ji_e_nai_shou",
	# === 2026-11-27 补充批 P2（6）：进化亮相 + 幻影光环 + 4 条旧像素图替换 ===
	"jin_hua_liang_xiang", "kong_que_huan_ying_aura", "lei_bao_luo_lei",
	"kuang_bao_zhao_ying", "dian_gan_ming_zhong", "du_tan",
	# === 2026-11-28 补充批 P3（2）：帮吃——撕肉块 / 技能整吞爆发 ===
	"si_lie_rou_kuai", "tun_shi_bao_fa",
	# === 批次 16（2026-12-02）：航母两招（2）——舰载机俯冲 / 声呐爆波 ===
	"chuan_ji_zai_ji", "chuan_sheng_na",
]

const CHI_HUO_P3 := preload("res://vfx/all_119/vfx_chi_huo_p3.gd")  # 帮吃批（新文件用 preload 挂链，不依赖全局类缓存）
# 2026-11-30 Ultra 具象加强版（Gemini 包 vfx_ultra_119）：同 ID 全量重制，路由优先于旧库生效
const ULTRA_ACTIVE := preload("res://vfx/all_119/vfx_ultra_active_39.gd")
const ULTRA_PASSIVE := preload("res://vfx/all_119/vfx_ultra_passive_46.gd")

static func resolve_id(raw_id: String) -> String:
	if ALIASES.has(raw_id):
		return ALIASES[raw_id]
	if ALL_IDS.has(raw_id):
		return raw_id
	if raw_id.begins_with("bd_"):
		return raw_id.substr(3)
	if ALL_IDS.has("bd_" + raw_id):
		return "bd_" + raw_id
	return raw_id

# ---- 2026-11-28 S 级大招加料表：id → 折射波主色 / 折射波半径 ÷ 特效可见宽 / 余韵微粒类型 ----
# 只给招牌大招加「像素级水下折射波 + 余韵微粒 + 瞬时染色光斑」：拉满记忆点，又不让每条小特效都背全屏读屏的开销
const DA_ZHAO_JIA_LIAO := {
	"jin_hua_liang_xiang": {"se": Color(1.0, 0.86, 0.36), "zhe_she": 1.1, "wei_lei": 2},  # 进化亮相：金色余烬
	"lei_bao_zhao_huan": {"se": Color(0.45, 0.92, 1.0), "zhe_she": 1.0, "wei_lei": 1},  # 雷暴：电火花
	"lei_bao_luo_lei": {"se": Color(0.75, 0.95, 1.0), "zhe_she": 0.5, "wei_lei": 1},  # 落雷：每道一小圈
	"kong_jian_lie_feng": {"se": Color(0.71, 0.36, 1.0), "zhe_she": 1.0, "wei_lei": 1},  # 空间裂缝
	"kun_tun_tian_di": {"se": Color(0.35, 0.78, 1.0), "zhe_she": 1.0, "wei_lei": 0},  # 鲲吞天地：气泡
	"chuan_zha_dan": {"se": Color(1.0, 0.62, 0.2), "zhe_she": 1.2, "wei_lei": 2},  # 深水炸弹
	"shen_yuan_xuan_wo": {"se": Color(0.3, 0.6, 1.0), "zhe_she": 1.0, "wei_lei": 0},  # 深渊漩涡
	"luo_xuan_zuan_tu": {"se": Color(0.85, 0.75, 0.55), "zhe_she": 0.9, "wei_lei": 2},  # 螺旋钻土
	"huan_feng": {"se": Color(0.6, 0.9, 1.0), "zhe_she": 1.0, "wei_lei": 0},  # 环锋
	"ying_ju_cheng_long": {"se": Color(0.55, 1.0, 0.75), "zhe_she": 1.1, "wei_lei": 2},  # 影聚成龙
	"deng_li_zi_qi_she": {"se": Color(0.5, 0.95, 1.0), "zhe_she": 1.0, "wei_lei": 1},  # 等离子气蛇
	"shen_ju_chong_feng": {"se": Color(1.0, 0.5, 0.45), "zhe_she": 1.1, "wei_lei": 2},  # 神驹冲锋
	# 2026-11-28 帮吃大招（4 条）：出手也有折射波 + 余韵，不再只有「放了个圈」
	"fang_dian_ma_bi": {"se": Color(0.6, 0.9, 1.0), "zhe_she": 0.7, "wei_lei": 1},  # 放电麻痹：电火花
	"ji_su_tu_jin": {"se": Color(0.7, 0.95, 1.0), "zhe_she": 0.6, "wei_lei": 1},  # 极速突进：电火花
	"ruo_dian_dong_cha": {"se": Color(0.45, 1.0, 0.85), "zhe_she": 0.6, "wei_lei": 0},  # 弱点洞察
	"gui_huo_yin_lu": {"se": Color(0.55, 1.0, 0.82), "zhe_she": 0.8, "wei_lei": 0},  # 鬼火引路
}

# ---- 2026-11-28 高速类特效：自动带残影 + 起始涂抹帧（冲刺 / 爪影 / 弹道 / 分身）----
# 值 = 散热色阶（0 火 / 1 电）。两道残影分别滞后 2 帧 / 4 帧，起始 2 帧沿运动方向拉长 1.8 倍
const GAO_SU_CAN_YING := {
	"yu_lei_chong_ci": 0, "chang_mao_chuan_ci": 0, "ji_su_tu_jin": 1, "po_kong_fu_chong": 1,
	"kuang_bao_si_yao": 0, "kuang_bao_zhao_ying": 0,
	"you_ling_qi_she": 1, "qian_yan_qi_she": 0, "deng_li_zi_qi_she": 1,
	"ying_ju_cheng_long": 1, "kong_que_huan_ying": 1, "tun_xing": 1,
}

static func play_vfx(parent: Node, raw_id: String, local_pos: Vector2 = Vector2.ZERO, rot_rad: float = 0.0, scale_mul: float = 1.0, pixel_snap: float = 2.0, impact_tier: int = 0, impact_fang: Vector2 = Vector2.ZERO, impact_lai_yuan: StringName = &"", ultra_opts: Dictionary = {}) -> PixelVfxNode:
	var id := resolve_id(raw_id)
	var node := PixelVfxNode.new()
	node.position = local_pos
	node.rotation = rot_rad
	node.pixel_snap = pixel_snap
	if GAO_SU_CAN_YING.has(id):
		# 基类能力按需打开：高速类自动带残影与涂抹帧（画法本身一行不改）
		node.re_lie = int(GAO_SU_CAN_YING[id])
		node.can_ying_zhen = 2
		node.tu_mo_zhen = 2

	var ok := ULTRA_ACTIVE.bind(node, id)  # Ultra 具象加强版：同 ID 优先播新画法（多边形粒子/尾焰/真嘴尖等）
	if not ok: ok = ULTRA_PASSIVE.bind(node, id)
	if not ok: ok = VfxActive6.bind(node, id)
	if not ok: ok = VfxPassiveSpeciesA.bind(node, id)
	if not ok: ok = VfxPassiveSpeciesB.bind(node, id)
	if not ok: ok = VfxPassiveGeneric7.bind(node, id)
	if not ok: ok = VfxP1Generic8.bind(node, id)
	if not ok: ok = VfxP1SpeciesA13.bind(node, id)
	if not ok: ok = VfxP1SpeciesB12.bind(node, id)
	if not ok: ok = VfxSuppP0BossAndPassives8.bind(node, id)
	if not ok: ok = VfxSuppP1Feedback16.bind(node, id)
	if not ok: ok = VfxSuppP1SysAndStatus14.bind(node, id)
	if not ok: ok = VfxPassiveExtra8.bind(node, id)
	if not ok: ok = VfxGeminiP2New6.bind(node, id)
	if not ok: ok = CHI_HUO_P3.bind(node, id)

	if not ok:
		push_warning("VfxManager: 未知特效 ID '%s'（原始值 '%s'）" % [id, raw_id])
		node.queue_free()
		return null

	node.effect_scale *= scale_mul
	# Ultra 开关（2026-11-30）：调用方可通过 ultra_opts 传 kanji 开繁体字飘字。
	# 用户铁律：被动（bd_*/zt_*）绝不开繁体字——即使误传也被这里强制拦截
	if bool(ultra_opts.get("kanji", false)) and not (id.begins_with("bd_") or id.begins_with("zt_")):
		node.enable_kanji_title = true
	parent.add_child(node)
	# 打击感中枢（2026-11-28）：impact_tier 1 = 暴击（2 帧顿帧）/ 2 = 大招（4 帧顿帧），都带 1 帧反色闪 + 沿 impact_fang 的阻尼微震
	# 批次 3（2026-11-30）：impact_lai_yuan 透传给闪白内置 CD（同类来源 300ms 内只压闪白）
	if impact_tier > 0:
		VfxImpact.da_ji(node, impact_tier, impact_fang, impact_lai_yuan)
	return node

# Ultra 具象加强版（2026-11-30）：突刺/冲锋/螺旋/流星跃的鱼体位移·弧跃·残影 pose 驱动
# 用法：var pose := VfxManager.get_fish_pose(id, p) → {"offset": Vector2, "rot": float, "scale": Vector2, "tint": Color, "alpha": float}
static func get_fish_pose(raw_id: String, p: float) -> Dictionary:
	var id := resolve_id(raw_id)
	var pose: Dictionary = ULTRA_ACTIVE.get_fish_pose(id, p)
	if pose.is_empty():
		pose = ULTRA_PASSIVE.get_fish_pose(id, p)
	return pose

static func da_zhao_jia_liao(parent: Node, id: String, wei: Vector2, kuan_px: float) -> void:
	# S 级大招加料（2026-11-28）：在 DA_ZHAO_JIA_LIAO 表里的大招，出手时一并放：
	# 像素级水下折射波（0.3 秒自毁）+ 余韵微粒 + 一串上浮气泡 + 瞬时染色光斑
	var pei: Dictionary = DA_ZHAO_JIA_LIAO.get(id, {})
	if pei.is_empty() or parent == null or not parent.is_inside_tree():
		return
	var se: Color = pei["se"]
	var ban_jing := maxf(kuan_px, 1.0) * 0.5 * float(pei["zhe_she"])
	var bei := clampf(kuan_px / 150.0, 0.6, 2.5)
	VfxZheSheBo.bo_fang(parent, wei, ban_jing, se)
	VfxAmbientPool.pen(parent, wei, int(pei["wei_lei"]), 10 + int(bei * 6.0), se, bei)
	VfxAmbientPool.pen(parent, wei, VfxAmbientPool.WEI_QI_PAO, 8, se, bei)
	VfxAmbientPool.guang_ban(parent, wei, ban_jing * 0.7, se)
