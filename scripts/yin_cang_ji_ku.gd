class_name YinCangJiKu
extends RefCounted
# 批次 34（2026-12-04）：隐藏技模块——五个主动 + 五个被动，jin_dui_sui_ji = true，
# 唯一获取入口是升级三选一弹窗的「随机进化」按钮（随机三件套），常规抽取路径全过滤。
# 批次 35（2026-12-04）：五个主动播放点改播专属图集（assets/texiao_pixel/v2/jn_<技>/，
# tools/shengcheng_yin_cang_texiao.py 产出，贴图自带配色豁免染色），播放规模/增强层保持
# 批次 34 口径；触发型被动（不死玄龟/吞噬轮回/空间裂隙/生态霸主）改播专属图集、播完即毁
# 不常驻；深渊凝视常驻表现取首帧静态淡光环（批次 27 常驻被动简化口径，循环图不播）。
# 契约与 scripts/zhuan_shu_ku/*.gd 完全一致（挂进 zhuan_shu_ku.gd 的 MO_KU）：
# guan_zhu_dong / zhu_dong_ids / bei_dong_ids / shi_fang / shi_jian / wen / geng_xin。
# 状态全部挂在玩家鱼 meta 上（模块是无状态 RefCounted，多局/多实例互不污染）。

const YIN_CANG_GAI_LV := 25.0   # 随机按钮：25% 概率命中隐藏池（主动/被动各自独立判定）
const YIN_CANG_ZHONG_ZHI := 3   # 隐藏技抽到已拥有：最多重掷 3 次，之后兜底普通池
# ---- 批次 72（需求3 方案 C·A 数值）：范围统一乘数（对齐 shu_zhi.JI_NENG_FAN_WEI_BEI 的
# 「代码入口统一乘、tres 不动半径」口径；取 ×1.5 档防 boss 战崩坏）----
const YIN_CANG_FAN_WEI_BEI := 1.5
# ---- 批次 72（需求3 方案 C·B 特效）：大招起手三件套——玩家自产特效叠加层 + da_ji=3 震屏 +
# 0.2s 慢动作 + 蓄力/爆发/余韵音效三段（复用现有音源，无新音频）----
const DA_ZHAO_MAN_DONG := 0.2           # 慢动作时长（秒，墙钟；需求稿新常量名）
const DA_ZHAO_MAN_DONG_LIU_SU := 0.3    # 慢动作时间流速
const YUN_XING_SHU := 8                 # 陨星颗数（批次 72：6→8）
# ---- 批次 74 任务①：隐藏主动技全屏色调层——五技五色（设计稿定稿）+ 峰值 alpha 0.20~0.25 ----
# 表现层：scripts/yin_cang_se_ceng.gd（CanvasLayer layer=100 压 HUD 最顶、mouse_filter 忽略），
# 淡入 0.15s → 维持技能生效时长（se_ceng_chi_xu 按技传入，瞬发技给等效短窗）→ 淡出 0.4s；
# 墙钟推进，时停/慢动作共存不冲突（色层纯视觉独立，不碰互斥口径）；被动技不挂色层（常驻效果不适合闪屏）。
const SE_QI_DIAN_TAN_SUO := Color(0.10, 0.04, 0.20)    # 奇点坍缩=深紫黑（吞噬）a 0.25
const SE_WAN_YU_CHAO_ZONG := Color(1.00, 0.62, 0.18)   # 万鱼朝宗=金橙暖光 a 0.22
const SE_SHI_ZHI_HUI_YOU := Color(0.15, 0.62, 0.85)    # 时之洄游=青蓝 a 0.20
const SE_SHEN_HAI_YA_QIANG := Color(0.52, 0.68, 0.95)  # 深海压强=深蓝白 a 0.20
const SE_YUN_XING_HAI_XIAO := Color(1.00, 0.36, 0.12)  # 陨星海啸=红橙 a 0.25
const A_QI_DIAN_TAN_SUO := 0.25
const A_WAN_YU_CHAO_ZONG := 0.22
const A_SHI_ZHI_HUI_YOU := 0.20
const A_SHEN_HAI_YA_QIANG := 0.20
const A_YUN_XING_HAI_XIAO := 0.25
# 色层维持秒的瞬发技等效窗（带 chi_xu 的技直接照抄 tres 生效时长；这里只补瞬发两技：
# 压强=一拍短闪；海啸=陨星末拍 1.51s 与海啸波 1.4s 取并集）
const SE_CHI_XU_SHUN_FA := {
	&"shen_hai_ya_qiang": 0.6,
	&"yun_xing_hai_xiao": 1.6,
}
const YIN_CANG_ZHU_DONG: Array[StringName] = [
	&"qi_dian_tan_suo", &"wan_yu_chao_zong", &"shi_zhi_hui_you",
	&"shen_hai_ya_qiang", &"yun_xing_hai_xiao",
]
# 批次 72 需求3 B：五主动技 ↔ 玩家自产特效对应表（批次 71 注册、按技能气质接线）
const DA_ZHAO_TE_XIAO := {
	&"qi_dian_tan_suo": &"tx_hei_dong_xi_ji",       # 黑洞袭击 ↔ 奇点坍缩
	&"wan_yu_chao_zong": &"tx_yun_xing_wei_yan",    # 运行尾焰 ↔ 万鱼朝宗（鱼群气焰）
	&"shi_zhi_hui_you": &"tx_shou_bian_guang_huan", # 手边光环 ↔ 时之洄游（时环）
	&"shen_hai_ya_qiang": &"tx_hai_xiao_pao_mo",    # 海啸泡沫 ↔ 深海压强（全屏压浪）
	&"yun_xing_hai_xiao": &"jn_da_zhao_chong_ji_bo", # 全屏冲击波 ↔ 陨星海啸（横贯波）
}
const YIN_CANG_BEI_DONG: Array[StringName] = [
	&"bu_si_xuan_gui", &"tun_shi_lun_hui", &"kong_jian_lie_xi",
	&"sheng_tai_ba_zhu", &"shen_yuan_ning_shi",
]
const QI_DIAN_PAI_JIAN := 0.5          # 奇点坍缩：每 0.5 秒一跳
const SHEN_YUAN_JIAN_SU_BEI := 0.7     # 深渊凝视：减速 30% → 速度 ×0.7
const SHEN_YUAN_BIAO_SHI_CHANG := 400  # 深渊凝视标记毫秒（玩家每帧刷新，自过期）
const SHI_YE_BAN_JING := 900.0         # 「视野内」基准口径：玩家身边 900px（批次 72 起统一乘 YIN_CANG_FAN_WEI_BEI）
const YOU_JUN_CHANG_JING := preload("res://scenes/YuNpc.tscn")
const YOU_JUN_YU_ZHONG := preload("res://data/yuzhong/cheng_yu.tres")


static func guan_zhu_dong(bian: StringName) -> bool:
	return YIN_CANG_ZHU_DONG.has(bian)


static func zhu_dong_ids() -> Array[StringName]:
	return YIN_CANG_ZHU_DONG


static func bei_dong_ids() -> Array[StringName]:
	return YIN_CANG_BEI_DONG


static func _shi_you_jun(mu) -> bool:
	# 友军判定：友军不吃自己的黑洞/碾压/陨星，也不吃深渊凝视
	if mu == null or not is_instance_valid(mu):
		return false
	return float(mu.get("you_jun_sheng_yu") or 0.0) > 0.0


static func _zhao_zhu_chang(jie: Node) -> Node:
	# 沿树向上找主场景（唯一认 _man_fang_zhong 慢放标志的节点）：慢动作互斥判定用
	var shang: Node = jie
	while shang != null:
		if shang.get("_man_fang_zhong") != null:
			return shang
		shang = shang.get_parent()
	return null


static func _man_dong_qi_dong(yu) -> void:
	# 批次 72 需求3：大招落 0.2s 慢动作（Engine.time_scale 短暂下调，墙钟恢复）。
	# 互斥口径（需求稿④）：时停闸门（时之洄游/进化演出）或专属技大招慢放坡道进行中让位不叠；
	# 恢复时同样让位——慢动作期间若进了专属技慢放，流速归坡道管，这里只放手不抢回 1.0
	if ZhangBen.jin_hua_dong_jie:
		return
	var shu: SceneTree = yu.get_tree()
	if shu == null:
		return
	var mu := _zhao_zhu_chang(yu)
	if mu != null and bool(mu.get("_man_fang_zhong")):
		return
	Engine.time_scale = DA_ZHAO_MAN_DONG_LIU_SU
	var ji_shi: SceneTreeTimer = shu.create_timer(DA_ZHAO_MAN_DONG, true, false, true)  # ignore_time_scale：真实 0.2s
	ji_shi.timeout.connect(func() -> void:
		if ZhangBen.jin_hua_dong_jie:
			return  # 慢动作期间进了时停：流速由时停/慢放侧收尾，别抢回 1.0
		var mu2 := _zhao_zhu_chang(yu)
		if mu2 != null and bool(mu2.get("_man_fang_zhong")):
			return
		Engine.time_scale = 1.0)


static func _yin_xiang_san_duan(yu) -> void:
	# 批次 72 需求3：蓄力→爆发→余韵三段音效，全部复用现有音源（无新音频）；
	# YinXiang 不在树（纯逻辑测试）时静默跳过
	var shu: SceneTree = yu.get_tree()
	if shu == null or shu.root == null:
		return
	var yin: Node = shu.root.get_node_or_null("YinXiang")
	if yin == null or not yin.has_method("fang"):
		return
	yin.call("fang", &"jin_hua_qi")  # 蓄力：上行 riser
	var bao: SceneTreeTimer = shu.create_timer(0.22, true, false, true)
	bao.timeout.connect(func() -> void: yin.call("fang", &"jin_hua_bao"))  # 爆发：琶音钟
	var yu_yin: SceneTreeTimer = shu.create_timer(0.5, true, false, true)
	yu_yin.timeout.connect(func() -> void: yin.call("fang", &"sheng_na"))  # 余韵：声呐回响


static func _da_zhao_jie_ru(yu, te: StringName) -> void:
	# 批次 72 需求3 B 大招起手三件套：玩家自产特效叠加层（带 da_ji=3 走打击感中枢震屏，
	# 大招档 = 顿帧 6 帧 + 幅度 9px + 0.3s 微震）+ 0.2s 慢动作 + 音效三段
	var gen: Node = yu.get_parent()
	if gen != null and is_instance_valid(gen) and gen.is_inside_tree():
		TeXiaoKu.bo_ming(te, gen, yu.global_position, 900.0 * YIN_CANG_FAN_WEI_BEI, {"da_ji": 3})
	_man_dong_qi_dong(yu)
	_yin_xiang_san_duan(yu)


static func shi_fang(yu, neng: NengLi, dang: int) -> bool:
	match neng.bian_hao:
		&"qi_dian_tan_suo":
			_qi_dian_tan_suo(yu, neng, dang)
		&"wan_yu_chao_zong":
			_wan_yu_chao_zong(yu, neng)
		&"shi_zhi_hui_you":
			_shi_zhi_hui_you(yu, neng)
		&"shen_hai_ya_qiang":
			_shen_hai_ya_qiang(yu, neng)
		&"yun_xing_hai_xiao":
			_yun_xing_hai_xiao(yu, neng)
		_:
			return false
	_quan_ping_se(yu, neng)  # 批次 74 任务①：隐藏技全屏色调层（普通技不进此入口，永不触发）
	return true


static func se_ceng_chi_xu(neng: NengLi) -> float:
	# 批次 74 任务①：色层维持秒 = 技能生效时长（tres chi_xu；瞬发技查 SE_CHI_XU_SHUN_FA 等效窗）
	return maxf(neng.chi_xu, float(SE_CHI_XU_SHUN_FA.get(neng.bian_hao, 0.0)))


static func _quan_ping_se(yu, neng: NengLi) -> void:
	# 批次 74 任务①：按技能气质起全屏色调层；树不在（纯逻辑测试极端态）由 qi_dong 内部兜底跳过
	var chang := se_ceng_chi_xu(neng)
	match neng.bian_hao:
		&"qi_dian_tan_suo":
			YinCangSeCeng.qi_dong(yu, SE_QI_DIAN_TAN_SUO, A_QI_DIAN_TAN_SUO, chang)
		&"wan_yu_chao_zong":
			YinCangSeCeng.qi_dong(yu, SE_WAN_YU_CHAO_ZONG, A_WAN_YU_CHAO_ZONG, chang)
		&"shi_zhi_hui_you":
			YinCangSeCeng.qi_dong(yu, SE_SHI_ZHI_HUI_YOU, A_SHI_ZHI_HUI_YOU, chang)
		&"shen_hai_ya_qiang":
			YinCangSeCeng.qi_dong(yu, SE_SHEN_HAI_YA_QIANG, A_SHEN_HAI_YA_QIANG, chang)
		&"yun_xing_hai_xiao":
			YinCangSeCeng.qi_dong(yu, SE_YUN_XING_HAI_XIAO, A_YUN_XING_HAI_XIAO, chang)


static func shi_jian(_yu, _neng: NengLi, _jian: StringName, _shu_ju: Dictionary) -> bool:
	return false


static func wen(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> float:
	match neng.bian_hao:
		&"tun_shi_lun_hui":
			# 吞噬轮回：击杀（整吞）永久叠伤 +2%/次，无上限（die 计数在账本，复位随 chong_zhi）
			if jian == &"yao_shang_bei":
				return 1.0 + float(yu.get_meta(&"tun_shi_die", 0.0))
	return 1.0


static func geng_xin(yu, neng: NengLi, delta: float) -> void:
	match neng.bian_hao:
		&"qi_dian_tan_suo":
			_qi_dian_geng_xin(yu, delta)
		&"shi_zhi_hui_you":
			_shi_zhi_geng_xin(yu, delta)
		&"sheng_tai_ba_zhu":
			_sheng_tai_geng_xin(yu, neng, delta)
		&"shen_yuan_ning_shi":
			_shen_yuan_geng_xin(yu, delta)


# ---------------- 主动技 ----------------

static func _qi_dian_tan_suo(yu, neng: NengLi, _dang: int) -> void:
	# 奇点坍缩：全屏黑洞 3 秒——吸引所有敌人 + 每 0.5s 一跳；结束爆吸一记 ×2
	yu.set_meta(&"qi_dian_sheng_yu", maxf(neng.chi_xu, 0.1))
	yu.set_meta(&"qi_dian_pai_ji", 0.0)
	yu.set_meta(&"qi_dian_shu_zhi", maxf(neng.shu_zhi, 0.05))
	yu.set_meta(&"qi_dian_bao_bei", maxf(neng.fu_shu_zhi, 1.0))
	# 批次 35：专属图集（螺旋吸聚→锚点环爆，循环覆盖黑洞窗口；贴图自带配色豁免染色）
	# 批次 72：范围 ×YIN_CANG_FAN_WEI_BEI（900→1350）+ 起手三件套（黑洞袭击叠加层/震屏/慢动作/音效）
	TeXiaoKu.bo_ming(&"jn_qi_dian_tan_suo", yu.get_parent(), yu.global_position,
			maxf(neng.ban_jing, 900.0) * YIN_CANG_FAN_WEI_BEI, {&"chi_xu": neng.chi_xu})
	_da_zhao_jie_ru(yu, &"tx_hei_dong_xi_ji")


static func _qi_dian_geng_xin(yu, delta: float) -> void:
	if not yu.has_meta(&"qi_dian_sheng_yu"):
		return
	var sheng := float(yu.get_meta(&"qi_dian_sheng_yu")) - delta
	yu.set_meta(&"qi_dian_sheng_yu", sheng)
	var bao_fa := sheng <= 0.0
	var pai := float(yu.get_meta(&"qi_dian_pai_ji")) + delta
	if not bao_fa and pai < QI_DIAN_PAI_JIAN:
		yu.set_meta(&"qi_dian_pai_ji", pai)
		return
	yu.set_meta(&"qi_dian_pai_ji", 0.0)
	# 一跳：体型上限 ×0.15（结束时 ×2 爆吸一记）；经 _zhuan_shu_shang_npc 自动叠加数伤害
	var bei := float(yu.get_meta(&"qi_dian_bao_bei")) if bao_fa else 1.0
	var liang: float = ZhangBen.ti_xing_shang_xian() * float(yu.get_meta(&"qi_dian_shu_zhi")) * bei
	for mu in yu.di_ren_lie():
		if _shi_you_jun(mu):
			continue
		if mu is YuNpc:
			# 吸引：黑洞把鱼往奇点拖（机械船推不动）；爆吸那一记往里猛拽一大段
			var fang: Vector2 = yu.global_position - mu.global_position
			if fang.length_squared() > 1.0:
				var la := minf(260.0 * QI_DIAN_PAI_JIAN, fang.length())
				if bao_fa:
					la = minf(300.0, fang.length())
				mu.position += fang.normalized() * la
		yu.call("_zhuan_shu_shang_npc", mu, liang, 0.0, 0.0, false, &"qi_dian_tan_suo")
	if bao_fa:
		TeXiaoKu.bo_ming_yuan_su(&"lei_bao_yun", yu.get_parent(), yu.global_position,
				900.0 * YIN_CANG_FAN_WEI_BEI, {"da_ji": 3})  # 批次 72：爆吸落点升 da_ji 3 震屏
		yu.remove_meta(&"qi_dian_sheng_yu")
		yu.remove_meta(&"qi_dian_pai_ji")


static func _wan_yu_chao_zong(yu, neng: NengLi) -> void:
	# 万鱼朝宗：视野内全部普通 NPC 鱼 8 秒变友军，只咬玩家的当前目标（首领 boss AI 不收编）
	for mu in yu.di_ren_lie():
		if not mu is YuNpc:
			continue
		if bool(mu.get("shi_boss")) or _shi_you_jun(mu):
			continue
		if mu.global_position.distance_to(yu.global_position) > SHI_YE_BAN_JING * YIN_CANG_FAN_WEI_BEI:
			continue  # 批次 72：收编视野 ×1.5（900→1350）
		mu.call("she_you_jun", maxf(neng.chi_xu, 0.1))
		TeXiaoKu.bo_ming_yuan_su(&"gui_huo", mu.get_parent(), mu.global_position, TeXiaoKu.ti_kuan(mu) * 0.9)
	# 批次 35：收编主特效改播专属图集（鱼群漩涡汇聚，一次性）；逐鱼 gui_huo 为增强层保持
	# 批次 72：范围 ×1.5 + 起手三件套（运行尾焰叠加层/震屏/慢动作/音效）
	TeXiaoKu.bo_ming(&"jn_wan_yu_chao_zong", yu.get_parent(), yu.global_position,
			900.0 * YIN_CANG_FAN_WEI_BEI)
	_da_zhao_jie_ru(yu, &"tx_yun_xing_wei_yan")


static func _shi_zhi_hui_you(yu, neng: NengLi) -> void:
	# 时之洄游：复用进化时停闸门 jin_hua_dong_jie——野鱼/刷鱼/计时/机器船全停，玩家照常行动
	yu.set_meta(&"shi_zhi_sheng_yu", maxf(neng.chi_xu, 0.1))
	ZhangBen.jin_hua_dong_jie = true
	# 批次 35：改播专属图集（时钟环洄游展开，一次性）
	# 批次 72：范围 ×1.5 + 手边光环叠加层/震屏/音效三段（慢动作被时停闸门天然互斥让位）
	TeXiaoKu.bo_ming(&"jn_shi_zhi_hui_you", yu.get_parent(), yu.global_position,
			900.0 * YIN_CANG_FAN_WEI_BEI)
	_da_zhao_jie_ru(yu, &"tx_shou_bian_guang_huan")


static func _shi_zhi_geng_xin(yu, delta: float) -> void:
	if not yu.has_meta(&"shi_zhi_sheng_yu"):
		return
	var sheng := float(yu.get_meta(&"shi_zhi_sheng_yu")) - delta
	if sheng <= 0.0:
		yu.remove_meta(&"shi_zhi_sheng_yu")
		ZhangBen.jin_hua_dong_jie = false  # 洄游结束解冻（进化演出若同时在用，演出侧自己再关一次）
	else:
		yu.set_meta(&"shi_zhi_sheng_yu", sheng)


static func _shen_hai_ya_qiang(yu, neng: NengLi) -> void:
	# 深海压强：全屏碾压——所有敌人吃体型上限 ×0.5，boss 无减免（咬击通道本就一视同仁）
	var liang: float = ZhangBen.ti_xing_shang_xian() * maxf(neng.shu_zhi, 0.1)
	for mu in yu.di_ren_lie():
		if _shi_you_jun(mu):
			continue
		yu.call("_zhuan_shu_shang_npc", mu, liang, 0.0, 0.0, false, &"shen_hai_ya_qiang")
	# 批次 35：改播专属图集（压强波推进，一次性）；da_ji 大招打击感保持批次 34 口径
	# 批次 72：范围 ×1.5 + 海啸泡沫叠加层/da_ji 3 震屏/慢动作/音效三段
	TeXiaoKu.bo_ming(&"jn_shen_hai_ya_qiang", yu.get_parent(), yu.global_position,
			900.0 * YIN_CANG_FAN_WEI_BEI, {"da_ji": 3})
	_da_zhao_jie_ru(yu, &"tx_hai_xiao_pao_mo")


static func _yun_xing_hai_xiao(yu, neng: NengLi) -> void:
	# 陨星海啸：6 颗陨星（每颗体型上限 ×0.3，砸中 200px 范围）+ 1.4s 后横贯全屏的海啸波（×0.4）
	# 批次 72：陨星 6→8 颗、砸中半径 ×1.5（200→300）、海啸波宽 ×1.5（1280→1920）；
	# 起手三件套 + 海啸落点全屏冲击波叠加层（jn_da_zhao_chong_ji_bo）与慢动作
	var liu_xing: float = maxf(neng.shu_zhi, 0.05)
	var hai_xiao: float = maxf(neng.fu_shu_zhi, 0.05)
	var ban: float = maxf(neng.ban_jing, 60.0) * YIN_CANG_FAN_WEI_BEI
	var gen: Node = yu.get_parent()
	for i in YUN_XING_SHU:
		var luo_xin: Vector2 = yu.global_position + Vector2(randf_range(-520.0, 520.0), randf_range(-420.0, 420.0))
		var yan_shi := 0.25 + 0.18 * float(i)
		var ji_shi: SceneTreeTimer = yu.get_tree().create_timer(yan_shi, true)
		ji_shi.timeout.connect(func():
			if not is_instance_valid(yu) or not yu.is_inside_tree():
				return
			TeXiaoKu.bo_ming(&"liu_xing", gen, luo_xin, ban * 2.0, {"jiao": -PI * 0.5})
			for mu in yu.di_ren_lie():
				if _shi_you_jun(mu):
					continue
				if mu.global_position.distance_to(luo_xin) <= ban:
					yu.call("_zhuan_shu_shang_npc", mu,
							ZhangBen.ti_xing_shang_xian() * liu_xing, 0.0, 0.0, false, &"yun_xing_hai_xiao"))
	_yin_xiang_san_duan(yu)  # 批次 72：音效三段起手给；海啸落点另有冲击波叠加层 + 慢动作
	var bo_shi: SceneTreeTimer = yu.get_tree().create_timer(1.4, true)
	bo_shi.timeout.connect(func():
		if not is_instance_valid(yu) or not yu.is_inside_tree():
			return
		# 批次 35：海啸主波改播专属图集（横贯全屏，一次性）；jiao/da_ji 保持批次 34 口径；
		# 逐颗 liu_xing 陨星为增强层保持
		# 批次 72：波宽 ×1.5 + da_ji 3 + 全屏冲击波叠加层 + 海啸落慢动作（大招落瞬间）
		TeXiaoKu.bo_ming(&"jn_yun_xing_hai_xiao", gen, yu.global_position,
				1280.0 * YIN_CANG_FAN_WEI_BEI, {"jiao": 0.0, "da_ji": 3})
		if gen != null and is_instance_valid(gen) and gen.is_inside_tree():
			TeXiaoKu.bo_ming(&"jn_da_zhao_chong_ji_bo", gen, yu.global_position,
					1280.0 * YIN_CANG_FAN_WEI_BEI, {"jiao": 0.0})
		_man_dong_qi_dong(yu)
		for mu in yu.di_ren_lie():
			if _shi_you_jun(mu):
				continue
			yu.call("_zhuan_shu_shang_npc", mu,
					ZhangBen.ti_xing_shang_xian() * hai_xiao, 0.0, 0.0, false, &"yun_xing_hai_xiao"))


# ---------------- 被动技 ----------------

static func _sheng_tai_geng_xin(yu, neng: NengLi, delta: float) -> void:
	# 生态霸主：常驻 N 条友军成鱼；首次装备立即召满，之后阵亡 5 秒补一条
	var xu_yao := int(maxf(1.0, neng.shu_zhi))
	var bu_chong := maxf(neng.fu_shu_zhi, 1.0)
	if not yu.has_meta(&"sheng_tai_you_jun"):
		yu.set_meta(&"sheng_tai_you_jun", [])
	var ming: Array = yu.get_meta(&"sheng_tai_you_jun")
	var hai_huo: Array = []
	for jie in ming:
		if is_instance_valid(jie) and not bool(jie.get("si_le")):
			hai_huo.append(jie)
	if hai_huo.size() != ming.size():
		ming.clear()
		ming.append_array(hai_huo)
	if ming.size() >= xu_yao:
		yu.set_meta(&"sheng_tai_bu_chong", 0.0)
		return
	# 首次装备：立刻召满（不设倒计时）
	if ming.is_empty() and not yu.has_meta(&"sheng_tai_yi_kai"):
		yu.set_meta(&"sheng_tai_yi_kai", true)
		for i in xu_yao:
			var xin := _zhao_you_jun_yu(yu)
			if xin == null:
				break
			ming.append(xin)
		yu.set_meta(&"sheng_tai_you_jun", ming)
		return
	# 阵亡：起 5 秒补充倒计时，到点补一条（一次一补，缺多条就多轮）
	var deng := float(yu.get_meta(&"sheng_tai_bu_chong", 0.0))
	if deng <= 0.0:
		yu.set_meta(&"sheng_tai_bu_chong", bu_chong)
		return
	deng = maxf(0.0, deng - delta)
	yu.set_meta(&"sheng_tai_bu_chong", deng)
	if deng <= 0.0:
		var xin := _zhao_you_jun_yu(yu)
		if xin != null:
			ming.append(xin)
			yu.set_meta(&"sheng_tai_you_jun", ming)


static func _zhao_you_jun_yu(yu) -> YuNpc:
	# 召一条友军成鱼：锁定 1 级体型、常驻友军（INF 窗口）、脱离相机回收（自管生死）
	if yu.get_parent() == null:
		return null
	var xin: YuNpc = YOU_JUN_CHANG_JING.instantiate()
	xin.yu_zhong = YOU_JUN_YU_ZHONG
	xin.chu_sheng_suo_ding = true
	xin.sudu = 140.0
	xin.you_yu_qun_guan_li = true  # 常驻友军免镜头回收：跟随玩家满场跑，生死由名册自己管
	var gen: Node = yu.get_parent()
	gen.add_child(xin)  # _process 内直接入树：父节点不在装配期，无需 deferred
	xin.she_you_jun(INF)  # 常驻友军（入树即生效，不依赖 ready 时序）
	xin.global_position = yu.global_position \
			+ Vector2(randf_range(-140.0, 140.0), randf_range(-110.0, 110.0))
	# 批次 35：召唤/补充瞬间在新生友军身上播专属图集（生机纹样短播，播完即毁不常驻；
	# 统一内置 CD 会把首次召满的连发拦成一次，防刷屏）
	TeXiaoKu.bo_ming(&"jn_sheng_tai_ba_zhu", xin.get_parent(), xin.global_position,
			TeXiaoKu.ti_kuan(xin) * 1.2)
	return xin


static func _shen_yuan_geng_xin(yu, delta: float) -> void:
	# 深渊凝视：视野（900px）内敌人打标记——减速 30% 由 NPC 移动读标记，+50% 受伤由 NPC 受击通道读标记
	var xian_zai := Time.get_ticks_msec()
	for mu in yu.di_ren_lie():
		if not mu is YuNpc or _shi_you_jun(mu):
			continue
		if mu.global_position.distance_to(yu.global_position) > SHI_YE_BAN_JING:
			continue
		mu.set_meta(&"shen_yuan_jian_su", xian_zai + SHEN_YUAN_BIAO_SHI_CHANG)
	# 批次 35：常驻表现按批次 27 常驻被动简化口径——jn_shen_yuan_ning_shi 首帧做静态
	# 淡光环（0.35 透明度贴身跟随，aur_ma_chong 节流 0.9s 续期 1.5s 寿命），循环图不播
	if TeXiaoKu.aur_ma_chong(yu, &"shen_yuan_ning_shi", 0.9):
		TeXiaoKu.bo_dan_guang_huan(yu, &"shen_yuan_ning_shi", 1.5, 0.0,
				TeXiaoKu.SHEN_YUAN_GUANG_HUAN_TU)
