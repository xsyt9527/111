extends RefCounted
# 大眼金枪鱼（zong_yu）专属技模块——3 分支 ×（1 主动 + 1 被动）
# 契约见 docs/专属技模块_开发契约.md：框架按技能 id 分派，本文件只由该鱼种实现者维护
# 数值一律从 NengLi 读（shu_zhi / chi_xu / ban_jing / npc_shu_zhi / fu_shu_zhi），本文件只留行为常量
# 模块持久状态一律存 yu 的 meta（键统一 zs_<id>_<字段>），不往 Yu 加成员变量

const ZHU_DONG_IDS: Array[StringName] = [
	&"liu_xing_yue",
	&"shen_ju_chong_feng",
	&"qian_yan_qi_she",
]
const BEI_DONG_IDS: Array[StringName] = [
	&"shun_feng_yi",
	&"gu_zhi_zhong_jia",
	&"lei_yan_suo_ding",
]

const TE_XIAO := preload("res://scripts/te_xiao.gd")
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # 批次 3（2026-11-30）：读 JI_NENG_FAN_WEI_BEI 全技能范围乘数

# 行为常量（不是数值表：原文固定的节奏 / 判定下限）
const LIU_XING_YAO_MIAO := 1.0       # 流星跃落地后咬伤加成窗口（策划原文固定 1 秒）
const SHEN_JU_SAO_MIAO_BI := 0.6     # 神驹冲锋命中判定的下限半径（身位）
const QIAN_YAN_MU_SHU := 3           # 千眼齐射最多锁几个目标（原文“最近 3 个”）
# 流星跃真位移（批次 C，2026-11-27 玩家反馈 #20）：跃进距离 = 落点半径 × 1.5（身位），
# 弧顶抬升 = 体长 × 0.35。策划没给这两个数，先按手感定行为常量，要调改这里
const LIU_XING_TIAO_JU_BEI := 1.5
const LIU_XING_TAI_GAO_BEI := 0.35

# meta 键：流星跃
const M_LIU_TIAO := &"zs_liu_xing_yue_tiao_sheng"        # 剩余滑翔秒
const M_LIU_YAO := &"zs_liu_xing_yue_yao_shang_sheng"    # 落地咬伤加成剩余秒
const M_LIU_FANG := &"zs_liu_xing_yue_fang"              # 跃进方向（释放瞬间锁定）
const M_LIU_SU := &"zs_liu_xing_yue_su_du"               # 跃进线速度（像素/秒）
const M_LIU_ZONG := &"zs_liu_xing_yue_zong_sheng"        # 本次滑翔总秒（算弧线进度用）
const M_LIU_TAI := &"zs_liu_xing_yue_tai_sheng"          # 显示层当前抬升的像素数（>0 = 悬空）
const M_LIU_WEI := &"zs_liu_xing_yue_wei_ji"             # 批次 4：流星拖尾计时（每 0.06 秒一颗星尘残影）
# meta 键：神驹冲锋
const M_SHEN_SHENG := &"zs_shen_ju_chong_feng_sheng_yu"  # 剩余冲刺秒
const M_SHEN_FANG := &"zs_shen_ju_chong_feng_fang"       # 冲刺方向
const M_SHEN_SU := &"zs_shen_ju_chong_feng_su_du"        # 冲刺速度（像素/秒）
const M_SHEN_MING := &"zs_shen_ju_chong_feng_ming_zhong" # 本次冲刺已命中的目标实例 id 集合（批次 8 群体去重）
# meta 键：雷眼锁定
const M_LEI_MU := &"zs_lei_yan_suo_ding_mu"              # 锁定目标 instance_id（0=未锁）
const M_LEI_LENG := &"zs_lei_yan_suo_ding_leng_que"      # 重锁冷却剩余秒


static func guan_zhu_dong(bian_hao: StringName) -> bool:
	# 这条主动技归不归本模块管：框架 dispatcher 只问这一句
	return ZHU_DONG_IDS.has(bian_hao)


static func zhu_dong_ids() -> Array[StringName]:
	return ZHU_DONG_IDS


static func bei_dong_ids() -> Array[StringName]:
	return BEI_DONG_IDS


static func shi_fang(yu, neng: NengLi, dang: int) -> bool:
	# 主动释放：返回 true 才扣冷却/播音效/放虚影；false = 空放（条件不足，不扣冷却）
	match neng.bian_hao:
		&"liu_xing_yue":
			return _shi_fang_liu_xing_yue(yu, neng, dang)
		&"shen_ju_chong_feng":
			return _shi_fang_shen_ju_chong_feng(yu, neng, dang)
		&"qian_yan_qi_she":
			return _shi_fang_qian_yan_qi_she(yu, neng, dang)
	return false


static func geng_xin(yu, neng: NengLi, delta: float) -> void:
	# 每帧：只对「已装备」的技能调用；持续窗口/冲刺位移/锁敌节拍都在这里推进
	match neng.bian_hao:
		&"liu_xing_yue":
			_geng_xin_liu_xing_yue(yu, neng, delta)
		&"shen_ju_chong_feng":
			_geng_xin_shen_ju_chong_feng(yu, neng, delta)
		&"lei_yan_suo_ding":
			_geng_xin_lei_yan_suo_ding(yu, neng, delta)
		&"shun_feng_yi":
			# 顺风翼（被动）：白青顺风线常驻脉冲（TASK-032）：7 秒一轮，资源窗口 1.6 秒
			if TeXiaoKu.aur_ma_chong(yu, &"shun_feng_yi", 7.0):
				TeXiaoKu.bo_dan_guang_huan(yu, &"shun_feng_yi", 7.6)  # 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_shun_feng_yi 资源与注册保留


static func shi_jian(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary = {}) -> bool:
	# 事件钩子：骨质重甲只在“被咬”时反伤；不吃掉事件（减伤照常结算）
	if neng.bian_hao != &"gu_zhi_zhong_jia" or jian != &"bei_yao":
		return false
	return _fan_shang_gu_zhi_zhong_jia(yu, neng, shu_ju)


static func wen(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary = {}) -> float:
	# 数值查询：框架把所有已装备技能的返回值连乘；返回 1.0 = 完全不影响
	match neng.bian_hao:
		&"liu_xing_yue":
			return _wen_liu_xing_yue(yu, neng, jian)
		&"shun_feng_yi":
			return _wen_shun_feng_yi(neng, jian)
		&"gu_zhi_zhong_jia":
			return _wen_gu_zhi_zhong_jia(neng, jian)
		&"lei_yan_suo_ding":
			return _wen_lei_yan_suo_ding(yu, neng, jian, shu_ju)
	return 1.0


# ---- 流星跃（wen_yao_zhan_wei）----

static func _shi_fang_liu_xing_yue(yu, neng: NengLi, dang: int) -> bool:
	# 跃出滑翔：起跳即开霸体窗口，到点由 geng_xin 结算落点冲击波
	var chi_xu := maxf(0.1, float(neng.dang_zhi(&"chi_xu", dang)))
	# 真位移（#20，2026-11-27）：以前只播特效、鱼原地不动，落点冲击波炸在自己脚下。
	# 现在沿释放方向（摇杆优先）真跳出去一段，落点才是冲击波的中心
	_tai_liu_xing_yuan(yu, 0.0)  # 上一跳没落地就重放：先把悬空的显示归位
	var fang: Vector2 = yu._chao_xiang_fang()
	var ju_li: float = yu.fan_wei_xiu_zheng(_ban_jing_shen_wei(neng, dang, yu), LIU_XING_TIAO_JU_BEI)
	yu.set_meta(M_LIU_TIAO, chi_xu)
	yu.set_meta(M_LIU_YAO, 0.0)
	yu.set_meta(M_LIU_FANG, fang)
	yu.set_meta(M_LIU_SU, ju_li / chi_xu)
	yu.set_meta(M_LIU_ZONG, chi_xu)
	yu.dang_qian_jiao = fang.angle()
	if absf(fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = fang.x < 0.0
	_kai_wu_di(yu, chi_xu)
	# v2 流星跃起跳：青色脱离水面的滑翔尾迹，尺寸随体长；批次 11：旧像素逆流回退退役
	# gen_sui + jiao：尾迹贴身跟着鱼、朝跃进方向——鱼真跳出去后它就是「空中拖尾」
	TeXiaoKu.bo_ming(&"jn_liu_xing_yue", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 1.3, {"gen_sui": yu, "jiao": fang.angle(), "xun_huan": true, "chi_xu": chi_xu})  # 批次27：本体层换序列帧贴图；亮光并行层走旧键保留
	# 批次 4（2026-11-30）：鱼光并行——主尾迹之外再叠一层贴身小号亮光（暖白），流星感翻倍
	# （批次 11：同一次跃起的组成层，带 mian_cd 跳过统一 CD）
	TeXiaoKu.bo_ming(&"liu_xing", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 0.8, {"gen_sui": yu, "jiao": fang.angle(),
			"xun_huan": true, "chi_xu": chi_xu, "tint": Color(1.0, 0.9, 0.6), &"mian_cd": true})
	yu.set_meta(M_LIU_WEI, 0.0)
	return true


static func _geng_xin_liu_xing_yue(yu, neng: NengLi, delta: float) -> void:
	# 落地咬伤窗口独立倒计时（滑翔结束后仍继续走）
	var yao := maxf(0.0, float(yu.get_meta(M_LIU_YAO, 0.0)) - delta)
	yu.set_meta(M_LIU_YAO, yao)
	var tiao := float(yu.get_meta(M_LIU_TIAO, 0.0))
	if tiao <= 0.0:
		return
	yu.wudi = true  # 滑翔全程保持：防别的路径提前把 wudi 关掉
	# 真位移：沿锁定方向匀速推进，最后一帧只走剩余时间的量（总距离才准）
	var bu := minf(delta, tiao)
	var fang: Vector2 = yu.get_meta(M_LIU_FANG, Vector2.RIGHT)
	var su := float(yu.get_meta(M_LIU_SU, 0.0))
	yu.position += fang * su * bu
	yu._xian_zhi_zai_di_tu_nei()
	tiao = maxf(0.0, tiao - delta)
	yu.set_meta(M_LIU_TIAO, tiao)
	if tiao > 0.0:
		# 抛物线弧：进度 u∈[0,1]，抬升 = 弧顶 × 4u(1−u)（两端为 0）。
		# 只抬显示层（本体 + rig），真实坐标走直线——判定和落点仍按真实坐标算
		var zong := maxf(0.01, float(yu.get_meta(M_LIU_ZONG, 0.01)))
		var u := clampf(1.0 - tiao / zong, 0.0, 1.0)
		var gao: float = LIU_XING_TAI_GAO_BEI * yu.ti_chang() * 4.0 * u * (1.0 - u)
		_tai_liu_xing_yuan(yu, gao)
		# 批次 4：流星拖尾——每 0.06 秒在鱼显示层位置留一颗渐隐星尘，跟鱼并行飞
		var ji := float(yu.get_meta(M_LIU_WEI, 0.0)) + bu
		if ji >= 0.06:
			ji = 0.0
			TeXiaoKu.can_ying(yu.get_parent(), yu, Color(1.0, 0.95, 0.75, 0.55), 0.3,
					yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D)
		yu.set_meta(M_LIU_WEI, ji)
		return
	_tai_liu_xing_yuan(yu, 0.0)
	_luo_di_liu_xing_yue(yu, neng)


static func _tai_liu_xing_yuan(yu, gao: float) -> void:
	# 悬空高度写显示层：只抬序列帧本体；rig（YuRig）每帧照抄本体的 position.y 跟着抬，
	# 别直接改它的 position（rig 自己每帧按内容中心重算，会被覆盖）。
	# gao=0 = 落回水面（归位并清标记）
	if gao <= 0.0:
		if not yu.has_meta(M_LIU_TAI):
			return  # 本来就在水面：不白写一遍 position
		yu.remove_meta(M_LIU_TAI)
	else:
		yu.set_meta(M_LIU_TAI, gao)
	var ben_ti := yu.get_node_or_null("AnimatedSprite2D") as Node2D
	if ben_ti != null:
		ben_ti.position.y = -gao


static func _luo_di_liu_xing_yue(yu, neng: NengLi) -> void:
	# 落点冲击波：半径内每个 NPC 吃 1 级等效伤害并被顶开；随后给 1 秒咬伤加成
	var dang := _dang_zhu_dong(neng)
	var ban_jing: float = yu.fan_wei_xiu_zheng(_ban_jing_shen_wei(neng, dang, yu), 0.5)
	var shang_hai := maxf(0.0, float(neng.dang_zhi(&"shu_zhi", dang)))
	var tui_ju := maxf(0.0, float(neng.dang_zhi(&"npc_shu_zhi", dang))) * _shen_wei(yu)
	for n in _di_ren(yu):
		var npc := n as Node2D
		if not _ke_yong_mu_biao(npc):
			continue
		if yu.global_position.distance_to(npc.global_position) > ban_jing:
			continue
		# 机械船走技能伤害换算入口（1 级≈8 HP）；普通鱼保持原来的“级”直扣
		if npc.has_method("shou_dao_ji_neng") and not npc is YuNpc:
			npc.call("shou_dao_ji_neng", shang_hai, yu)
		elif npc.has_method("shou_dao_yao_ji"):
			npc.call("shou_dao_yao_ji", shang_hai, yu)
		if tui_ju > 0.0 and _ke_yong_mu_biao(npc):
			var fang: Vector2 = npc.global_position - yu.global_position
			if fang.length_squared() < 0.001:
				fang = Vector2.RIGHT.rotated(randf() * TAU)
			if npc.has_method("tui_kai"):
				npc.call("tui_kai", fang.normalized(), tui_ju)  # 船内部会压成极轻位移
	yu.set_meta(M_LIU_YAO, LIU_XING_YAO_MIAO)
	TeXiaoZengQiang.bo(&"zq_liu_xing_wei", yu.get_parent(), yu.global_position,
			ban_jing * 2.0)  # 位图增强层：流星跃落地环（程序特效打底）
	# v2 流星跃落地：砸地冲击波盖住判定圈；批次 11：旧像素漩涡回退退役
	TeXiaoKu.bo_ming(&"jn_liu_xing_yue", yu.get_parent(), yu.global_position,
			ban_jing * 2.0)  # 批次27：本体层（落地主爆）换序列帧贴图；暖白小号层走旧键保留
	# 批次 4 特效叠加：落地再压一层暖白小号冲击波 + 打击顿帧
	# （批次 11：同一次落地的组成层，带 mian_cd 跳过统一 CD）
	TeXiaoKu.bo_ming(&"liu_xing", yu.get_parent(), yu.global_position,
			ban_jing * 1.2, {"tint": Color(1.0, 0.9, 0.6), &"mian_cd": true})
	VfxImpact.da_ji(yu, 1, Vector2.RIGHT.rotated(float(yu.get_meta(M_LIU_FANG, Vector2.RIGHT).angle())), &"ji_neng")
	_guan_wu_di(yu)


static func _wen_liu_xing_yue(yu, neng: NengLi, jian: StringName) -> float:
	# 咬伤加成只在落地后的窗口内生效
	if jian != &"yao_shang_bei":
		return 1.0
	if float(yu.get_meta(M_LIU_YAO, 0.0)) <= 0.0:
		return 1.0
	return 1.0 + maxf(0.0, float(neng.dang_zhi(&"fu_shu_zhi", _dang_zhu_dong(neng))) / 100.0)


# ---- 神驹冲锋（hai_shen_xun_yang_ju）----

static func _shi_fang_shen_ju_chong_feng(yu, neng: NengLi, dang: int) -> bool:
	# 直线冲刺：方向/速度/窗口一次性写进 meta，位移与命中扫描交给每帧 geng_xin
	var chi_xu := maxf(0.05, float(neng.dang_zhi(&"chi_xu", dang)))
	var ju_li: float = yu.fan_wei_xiu_zheng(_ban_jing_shen_wei(neng, dang, yu), 1.5)  # ban_jing 语义是冲刺距离（身位）
	var fang: Vector2 = yu._chao_xiang_fang()
	yu.set_meta(M_SHEN_SHENG, chi_xu)
	yu.set_meta(M_SHEN_FANG, fang)
	yu.set_meta(M_SHEN_SU, ju_li / chi_xu)
	yu.set_meta(M_SHEN_MING, [])
	_kai_wu_di(yu, chi_xu)
	# v2 神驹冲锋：蹄下青色冲刺浪，尺寸随体长；批次 11：旧像素水花回退退役
	# gen_sui + jiao（批次 C，2026-11-27）：浪花贴着鱼、朝冲刺方向，不再钉在起跑点
	TeXiaoKu.bo_ming(&"jn_shen_ju_chong_feng", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 1.4, {"gen_sui": yu, "jiao": fang.angle()})
	return true


static func _geng_xin_shen_ju_chong_feng(yu, neng: NengLi, delta: float) -> void:
	# 冲刺推进：按本帧线段扫描，路径上「每个」目标各结算一次（批次 8 群体——不再撞头一个就停）；窗口用尽自动结束
	var sheng := float(yu.get_meta(M_SHEN_SHENG, 0.0))
	if sheng <= 0.0:
		return
	var bu := minf(delta, sheng)
	var fang: Vector2 = yu.get_meta(M_SHEN_FANG, Vector2.RIGHT)
	var su := float(yu.get_meta(M_SHEN_SU, 0.0))
	var qi: Vector2 = yu.global_position
	var mo: Vector2 = qi + fang * su * bu
	yu.position += fang * su * bu
	yu._xian_zhi_zai_di_tu_nei()
	mo = yu.global_position  # 出界被拉回：线段扫描终点以实际位移为准，避免隔墙命中
	# 线段扫描：本次位移路径上的全部命中逐个结算；M_SHEN_MING 改记本次冲刺已命中实例 id 集合（去重）
	var yi_ji: Array = yu.get_meta(M_SHEN_MING, [])
	if not (yi_ji is Array):
		yi_ji = []
	for mu in _sao_miao_quan_mu_biao(yu, qi, mo):
		var id: int = mu.get_instance_id()
		if yi_ji.has(id):
			continue
		yi_ji.append(id)
		_ming_zhong_shen_ju_chong_feng(yu, neng, mu)
	yu.set_meta(M_SHEN_MING, yi_ji)
	sheng = maxf(0.0, sheng - bu)
	yu.set_meta(M_SHEN_SHENG, sheng)
	if sheng <= 0.0:
		_guan_wu_di(yu)


static func _ming_zhong_shen_ju_chong_feng(yu, neng: NengLi, mu: Node2D) -> void:
	# 首目标结算：1.5 级等效伤害 + 1 秒束缚（boss 只吃伤害，jia_zhuang_tai 内部挡状态；
	# 机械船走 shou_dao_ji_neng 级→HP 换算，束缚由船内部限时+抗性）
	var dang := _dang_zhu_dong(neng)
	var shang_hai := maxf(0.0, float(neng.dang_zhi(&"shu_zhi", dang)))
	var shu_fu_miao := maxf(0.0, float(neng.dang_zhi(&"fu_shu_zhi", dang)))
	if mu.has_method("shou_dao_ji_neng") and not mu is YuNpc:
		mu.call("shou_dao_ji_neng", shang_hai, yu)
	elif mu.has_method("shou_dao_yao_ji"):
		mu.call("shou_dao_yao_ji", shang_hai, yu)
	if shu_fu_miao > 0.0 and _ke_yong_mu_biao(mu) and mu.has_method("jia_zhuang_tai"):
		mu.call("jia_zhuang_tai", &"shu_fu", shu_fu_miao)
	# v2 神驹冲锋命中：金色撞击火花，尺寸随目标体长（批次 11：旧像素鳞闪回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming(&"jn_shen_ju_chong_feng", yu.get_parent(), mu.global_position,
			TeXiaoKu.ti_kuan(mu) * 1.0)


# ---- 千眼齐射（qian_yan_lei_po_yu）----

static func _shi_fang_qian_yan_qi_she(yu, neng: NengLi, dang: int) -> bool:
	# 复眼电击（批次 4 拖动扇形版，2026-11-30）：落点方向为轴的扇形（ban_jiao 半角）内齐射
	# mu_shu 道电束，电束均匀铺满扇形；每道各自命中「离自己束轴最近、且在容差内」的目标，
	# 没有目标也照样照射——拖动瞄准本来就是奔着电幕去的，不再空放白按
	var ban_jing: float = yu.fan_wei_xiu_zheng(_ban_jing_shen_wei(neng, dang, yu), 0.5)
	# 阶梯质变（2026-11-29 档3）：电束 3→8 道
	var mu_shu := maxi(1, int(neng.dang_zhi(&"mu_shu", dang))) if neng.dang_zhi(&"mu_shu", dang) > 0.0 else QIAN_YAN_MU_SHU
	var ban_jiao_zhi := float(neng.dang_zhi(&"ban_jiao", dang))
	var ban_jiao := deg_to_rad(ban_jiao_zhi) if ban_jiao_zhi > 0.0 else deg_to_rad(35.0)
	var fang: Vector2 = yu._miao_zhun_fang(yu._chao_xiang_fang())
	var yu_wei: Vector2 = yu.global_position
	var shang_hai := maxf(0.0, float(neng.dang_zhi(&"shu_zhi", dang)))
	var dian_ma := maxf(0.0, float(neng.dang_zhi(&"fu_shu_zhi", dang)))
	# 扇形内候选目标
	var hou_xuan: Array = []
	for n in _di_ren(yu):
		var npc := n as Node2D
		if not _ke_yong_mu_biao(npc) or not npc.has_method("shou_zhi_jie_shang"):
			continue
		var cha: Vector2 = npc.global_position - yu_wei
		var ju := cha.length()
		if ju < 0.001 or ju > ban_jing:
			continue
		var li_axis := absf(wrapf(cha.angle() - fang.angle(), -PI, PI))
		if li_axis > ban_jiao:
			continue
		hou_xuan.append({"npc": npc, "yong": false})
	# mu_shu 道电束均匀铺满扇形；每道找「离束轴最近且未占用」的目标（12° 容差）
	var rong := deg_to_rad(12.0)
	for i in mu_shu:
		var jiao := fang.angle() + (-ban_jiao + 2.0 * ban_jiao * (float(i) + 0.5) / float(mu_shu))
		var mu: Node2D = null
		var zui_jin := rong
		for k in hou_xuan.size():
			if bool(hou_xuan[k]["yong"]):
				continue
			var npc: Node2D = hou_xuan[k]["npc"]
			var li := absf(wrapf((npc.global_position - yu_wei).angle() - jiao, -PI, PI))
			if li < zui_jin:
				zui_jin = li
				mu = npc
		if mu != null:
			for k in hou_xuan.size():
				if hou_xuan[k]["npc"] == mu:
					hou_xuan[k]["yong"] = true
					break
			# 无视防御直伤对首领减半；机械船由自己的 shou_zhi_jie_shang 把「级」换 HP
			mu.call("shou_zhi_jie_shang", shang_hai * (0.5 if bool(mu.get("shi_boss")) else 1.0))
			if _ke_yong_mu_biao(mu) and mu.has_method("jia_dian_ma"):
				mu.call("jia_dian_ma", dian_ma)
		var zhong: Vector2 = mu.global_position if mu != null else yu_wei + Vector2.RIGHT.rotated(jiao) * ban_jing
		# v2 千眼齐射：每只眼锁一道青绿电束；缺资源回退旧电圈
		# jiao（#2 千眼齐射，批次 D，2026-11-27）：电束是横着画的条状素材，不转就永远横躺；
		# 转到「玩家→目标」方向，看着才是从玩家这边劈过去
		# 批次 3（2026-11-30）：宽吃玩家体长兜底——以前跟目标体长走，目标小整条电束就几十像素
		# （批次 11：旧像素电圈回退退役；齐射多束连发是弹幕机制表现，带 mian_cd 不被统一 CD 压掉）
		TeXiaoKu.bo_ming(&"jn_qian_yan_qi_she", yu.get_parent(), zhong,
				maxf(TeXiaoKu.ti_kuan(yu), TeXiaoKu.ti_kuan(mu) if mu != null else 0.0),
				{"jiao": jiao, &"mian_cd": true})
		TeXiaoZengQiang.bo(&"zq_qian_yan_sao", yu.get_parent(), zhong,
				maxf(TeXiaoKu.ti_kuan(yu), TeXiaoKu.ti_kuan(mu) if mu != null else 0.0) * 1.2,
				{"jiao": jiao})  # 位图增强层：扇形扫描弧（程序特效打底）
	return true


# ---- 顺风翼（被动）----

static func _wen_shun_feng_yi(neng: NengLi, jian: StringName) -> float:
	# 游速 +20%；主动冷却 -15%。
	# 契约允许“只对 lei_bie 含 chong_ci 的主动”或“对全部主动”二选一：
	# 现有通用冲刺数据没有打 chong_ci 标签，而主框架数据不许本任务改，故选“全部主动”兜底，
	# 保证被动在文鳐形态（与神驹冲锋不同形态）也能实际生效；报告里已写明这一取舍。
	if jian == &"su_du_bei":
		var su_bei := float(neng.dang_zhi(&"shu_zhi", 1))
		return su_bei if su_bei > 0.0 else 1.0
	if jian == &"leng_que_bei":
		var jian_mian := clampf(float(neng.dang_zhi(&"fu_shu_zhi", 1)) / 100.0, 0.0, 0.9)
		return 1.0 - jian_mian
	return 1.0


# ---- 骨质重甲（被动）----

static func _wen_gu_zhi_zhong_jia(neng: NengLi, jian: StringName) -> float:
	# 受到的掉肉伤害 -25%
	if jian != &"shou_shang_bei":
		return 1.0
	return clampf(float(neng.dang_zhi(&"shu_zhi", 1)), 0.1, 1.0)


static func _fan_shang_gu_zhi_zhong_jia(yu, neng: NengLi, shu_ju: Dictionary) -> bool:
	# 被咬时把该次伤害的 10% 弹回咬击者；只反弹给“有受伤入口且不是自己”的有效来源
	var lai_yuan = shu_ju.get("lai_yuan", null)
	var shang_hai := float(shu_ju.get("shang_hai", 0.0))
	if lai_yuan == null or not is_instance_valid(lai_yuan) or lai_yuan == yu:
		return false
	if not lai_yuan.has_method(&"shou_dao_yao_ji") or shang_hai <= 0.0:
		return false
	var fan_bi := maxf(0.0, float(neng.dang_zhi(&"fu_shu_zhi", 1))) / 100.0
	if fan_bi <= 0.0:
		return false
	lai_yuan.shou_dao_yao_ji(shang_hai * fan_bi, yu)
	var wei: Vector2 = yu.global_position
	if lai_yuan is Node2D:
		wei = (lai_yuan as Node2D).global_position
	# 骨质重甲（被动专属，TASK-032）：骨白火花在咬击者身上亮起；批次 11：旧像素弹片回退退役
	if TeXiaoKu.bo_bei_dong(&"gu_zhi_zhong_jia", yu, lai_yuan) == null:
		TeXiaoKu.bo_ming(&"fb_fan_shang", yu.get_parent(), wei,
				TeXiaoKu.ti_kuan(lai_yuan) * 0.8)
	return false  # 不吃掉事件：玩家的减伤/扣血照常走完


# ---- 雷眼锁定（被动）----

static func _geng_xin_lei_yan_suo_ding(yu, neng: NengLi, delta: float) -> void:
	# 每帧维护「最近可吞目标」锁：目标失效清锁；换锁后有 1 秒静默期，期内不重锁
	var leng := maxf(0.0, float(yu.get_meta(M_LEI_LENG, 0.0)) - delta)
	yu.set_meta(M_LEI_LENG, leng)
	var suo_id := int(yu.get_meta(M_LEI_MU, 0))
	var suo := _zhao_yi_id(yu, suo_id)
	if suo == null:
		yu.set_meta(M_LEI_MU, 0)
		suo_id = 0
		if leng > 0.0:
			return  # 旧目标刚失效但静默期未过：这 1 秒内保持无锁，不立刻换人
	var zui_jin := _zhao_zui_jin_ke_tun_mu_biao(yu)
	if zui_jin == null:
		return
	var zui_id := int(zui_jin.get_instance_id())
	if zui_id == suo_id:
		return
	if suo != null and leng > 0.0:
		return  # 旧锁还有效且仍在静默期：新目标先不抢锁
	yu.set_meta(M_LEI_MU, zui_id)
	yu.set_meta(M_LEI_LENG, maxf(0.0, float(neng.dang_zhi(&"fu_shu_zhi", 1))))
	# 雷眼锁定（被动）：换锁瞬间雷眼准星在目标上亮起（TASK-032；lei_yan 即专属键）
	TeXiaoKu.bo_bei_dong(&"lei_yan_suo_ding", yu, zui_jin)


static func _wen_lei_yan_suo_ding(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> float:
	# 只对“当前锁定的目标”加咬伤；没锁/目标不匹配一律 1.0
	if jian != &"yao_shang_bei":
		return 1.0
	var mu = shu_ju.get("mu", null)
	if mu == null or not is_instance_valid(mu) or not mu is Node:
		return 1.0
	if int((mu as Node).get_instance_id()) != int(yu.get_meta(M_LEI_MU, 0)):
		return 1.0
	return 1.0 + maxf(0.0, float(neng.dang_zhi(&"shu_zhi", 1)) / 100.0)


# ---- 通用小工具 ----

static func _di_ren(yu) -> Array:
	# 统一敌人列表：普通鱼 + 机械船；旧假人/测试退回 "yu_npc"
	if yu != null and is_instance_valid(yu) and yu.has_method("di_ren_lie"):
		return yu.di_ren_lie()
	if yu != null and is_instance_valid(yu) and yu.is_inside_tree():
		return yu.get_tree().get_nodes_in_group("yu_npc")
	return []


static func _shen_wei(yu) -> float:
	# 一「身位」像素；下限保护：极端缩放下也按 1 像素算，避免除零
	return maxf(0.01, float(yu._shen_wei()))


static func _ban_jing_shen_wei(neng: NengLi, dang: int, yu) -> float:
	# 读 ban_jing；数据标了 ban_jing_shen_wei 就按身位换算（本鱼种三条主动都标了）
	# 批次 3（2026-11-30）：统一乘全技能范围乘数（与 yu.ji_neng_ban_jing 同口径）
	var ban := maxf(0.0, float(neng.dang_zhi(&"ban_jing", dang)))
	if neng.ban_jing_shen_wei:
		return ban * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(yu)
	return ban * SHU_ZHI.JI_NENG_FAN_WEI_BEI


static func _dang_zhu_dong(neng: NengLi) -> int:
	# 主动当前档位：专属技只有 1 档，装备中读账本，未装备也按 1 兜底
	return maxi(1, ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao))


static func _ke_yong_mu_biao(npc) -> bool:
	# 有效目标：实例有效、在树内、没死；普通鱼/机械船都走鸭子类型，不硬转 YuNpc
	return npc != null and is_instance_valid(npc) and npc is Node2D \
			and npc.is_inside_tree() and not bool(npc.get("si_le"))


static func _kai_wu_di(yu, chi_xu: float) -> void:
	# 霸体窗口：wudi 立即开；同时把逆流无敌秒数抬到窗口长度——
	# 玩家受伤入口同时看 wudi 与 _ni_liu_sheng_yu，双保险避免窗口末尾一帧漏挡
	yu.wudi = true
	yu._ni_liu_sheng_yu = maxf(float(yu._ni_liu_sheng_yu), maxf(0.01, chi_xu))


static func _guan_wu_di(yu) -> void:
	# 只在无敌计时器没在跑时清 wudi：别误清受击/进化无敌，也别留下永久无敌
	var ding = yu.get_node_or_null("WudiDingshi")
	if ding != null and float(ding.time_left) > 0.0:
		return
	yu.wudi = false


static func _zhao_zui_jin_mu_biao(yu, ban_jing: float, shu: int) -> Array[Node2D]:
	# 半径内最近的 shu 个有效目标（插入排序，只保留最近的一小撮）；机械船也参与
	var jie_guo: Array[Node2D] = []
	for n in _di_ren(yu):
		var npc := n as Node2D
		if not _ke_yong_mu_biao(npc):
			continue
		var ju: float = yu.global_position.distance_to(npc.global_position)
		if ju > ban_jing:
			continue
		var wei := jie_guo.size()
		while wei > 0 and yu.global_position.distance_to(jie_guo[wei - 1].global_position) > ju:
			wei -= 1
		jie_guo.insert(wei, npc)
		if jie_guo.size() > shu:
			jie_guo.pop_back()
	return jie_guo


static func _zhao_zui_jin_ke_tun_mu_biao(yu) -> Node2D:
	# 雷眼锁定选靶（帮吃 2026-11-28）：全场离玩家最近的「吞得下的普通鱼」优先——雷眼指的就是下一口该吃的鱼；
	# 一条都没有（只剩船/首领/吞不下的大鱼）才退回最近的任意有效目标。没有目标返回 null
	var zui: Node2D = null
	var zui_ju := INF
	var hou: Node2D = null
	var hou_ju := INF
	for n in _di_ren(yu):
		var npc := n as Node2D
		if not _ke_yong_mu_biao(npc):
			continue
		var ju: float = yu.global_position.distance_to(npc.global_position)
		if ju < hou_ju:
			hou_ju = ju
			hou = npc
		if ju < zui_ju and yu._ke_ji_neng_tun(npc) and yu._tun_de_xia(npc):
			zui_ju = ju
			zui = npc
	return zui if zui != null else hou


static func _zhao_yi_id(yu, id: int) -> Node2D:
	# 按 instance_id 找回锁定目标：死亡/被释放后返回 null（下一帧重新选最近）
	if id == 0:
		return null
	for n in _di_ren(yu):
		var npc := n as Node2D
		if _ke_yong_mu_biao(npc) and int(npc.get_instance_id()) == id:
			return npc
	return null


static func _sao_miao_shou_mu_biao(yu, qi: Vector2, mo: Vector2) -> Node2D:
	# 线段（本帧冲刺路径）上的首目标：命中半径取咬击圈与 0.6 身位的较大者；
	# 多个目标同时命中时取离起点最近的那个（冲刺“先撞到谁”）；机械船也可被撞
	var ban := maxf(float(yu.yao_ji_ban_jing()), SHEN_JU_SAO_MIAO_BI * _shen_wei(yu))
	var fang := mo - qi
	var chang_kuan := fang.length_squared()
	var zui_t := INF
	var zui: Node2D = null
	for n in _di_ren(yu):
		var npc := n as Node2D
		if not _ke_yong_mu_biao(npc):
			continue
		var cha: Vector2 = npc.global_position - qi
		var t := 0.0 if chang_kuan <= 0.0001 else clampf(cha.dot(fang) / chang_kuan, 0.0, 1.0)
		var dian: Vector2 = qi + fang * t
		if dian.distance_to(npc.global_position) > ban:
			continue
		if t < zui_t:
			zui_t = t
			zui = npc
	return zui


static func _sao_miao_quan_mu_biao(yu, qi: Vector2, mo: Vector2) -> Array:
	# 批次 8 群体（2026-12-01）：线段（本帧冲刺路径）上的「全部」目标（按离起点近先算）；机械船也可被撞
	var ban := maxf(float(yu.yao_ji_ban_jing()), SHEN_JU_SAO_MIAO_BI * _shen_wei(yu))
	var fang := mo - qi
	var chang_kuan := fang.length_squared()
	var lie := []
	for n in _di_ren(yu):
		var npc := n as Node2D
		if not _ke_yong_mu_biao(npc):
			continue
		var cha: Vector2 = npc.global_position - qi
		var t := 0.0 if chang_kuan <= 0.0001 else clampf(cha.dot(fang) / chang_kuan, 0.0, 1.0)
		var dian: Vector2 = qi + fang * t
		if dian.distance_to(npc.global_position) > ban:
			continue
		lie.append([t, npc])
	lie.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var jie := []
	for xiang in lie:
		jie.append(xiang[1])
	return jie
