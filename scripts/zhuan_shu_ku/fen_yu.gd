extends RefCounted
# 鲸鲨（fen_yu）专属技模块——3 分支 ×（1 主动 + 1 被动）
# 注意：这里只管「玩家选中鲸鲨形态」的专属技；敌方首领鲸鲨的 AI/霸体另在 yu_npc.gd
# 契约见 docs/专属技模块_开发契约.md：框架按技能 id 分派，本文件只由该鱼种实现者维护
# 数值一律从 NengLi 读；玩家持久状态用 meta，不往 Yu 加成员

const ZHU_DONG_IDS: Array[StringName] = [
	&"kun_tun_tian_di",
	&"shen_yuan_xuan_wo",
	&"tun_xing",
]
const BEI_DONG_IDS: Array[StringName] = [
	&"xian_shan_zhi_bei",
	&"shen_yuan_zhuang_jia",
	&"xing_yu_ling_yu",
]

# 行为节拍：策划原文写死的演出节奏；CD/持续/半径/倍率仍全部从 NengLi 字段读
const KUN_TUN_QIAN_YAO_MIAO := 2.0  # 鲲吞天地：蓄力 2 秒
const KUN_TUN_SAO_JIAN_GE := 0.5  # 吸水窗口：每 0.5 秒重扫一次目标
const KUN_TUN_XI_SU_SHEN_WEI := 2.5  # 吸水速度：每秒 2.5 身位（3 秒窗口内够到 6 身位边缘）

# 玩家身上的模块状态（meta 键）：换形态/重开时随玩家节点生命周期，不污染 Yu 成员
const META_KUN_QIAN_YAO := &"zs_kun_tun_tian_di_qian_yao"
const META_KUN_XI_SHUI := &"zs_kun_tun_tian_di_xi_shui"
const META_KUN_SAO_JIAN := &"zs_kun_tun_tian_di_sao_jian"
const META_KUN_MU_BIAO := &"zs_kun_tun_tian_di_mu_biao"
const META_KUN_XUAN := &"zs_kun_tun_tian_di_xuan"  # 吸水漩涡节点：窗口内每帧把涡心贴到嘴尖
const META_XUAN_WO_SHENG_YU := &"zs_shen_yuan_xuan_wo_sheng_yu"
const META_XUAN_WO_TEX := &"zs_shen_yuan_xuan_wo_tex"  # 漩涡特效节点：窗口内每帧把涡心贴到嘴尖（批次 8 跟随）
const META_TUN_XING_AN_CHANG := &"zs_tun_xing_an_chang_sheng_yu"
const META_XUAN_WO_ROU_JI := &"zs_shen_yuan_xuan_wo_rou_ji"  # 深渊漩涡撕肉计时节拍（秒累计，每满 1 秒撕一轮）

const DENG_LONG_YU_ID := &"ye_deng_long_yu"  # 灯笼鱼：吞星要吸的“发光体”
# 批次 4（2026-11-30）：吞星主动自带 buff——暗场窗口咬伤 ×1.35、游速 ×1.2（以前只变暗+回体型，太弱）
const TUN_XING_YAO_BEI := 1.35
const TUN_XING_SU_BEI := 1.2


static func guan_zhu_dong(bian_hao: StringName) -> bool:
	# 这条主动技归不归本模块管：框架 dispatcher 只问这一句
	return ZHU_DONG_IDS.has(bian_hao)


static func zhu_dong_ids() -> Array[StringName]:
	return ZHU_DONG_IDS


static func bei_dong_ids() -> Array[StringName]:
	return BEI_DONG_IDS


static func shi_fang(yu, neng: NengLi, dang: int) -> bool:
	# 主动释放：成功 true（框架只在 true 时才扣冷却/播音效/放虚影）
	match neng.bian_hao:
		&"kun_tun_tian_di":
			return _shi_fang_kun_tun(yu, neng, dang)
		&"shen_yuan_xuan_wo":
			return _shi_fang_xuan_wo(yu, neng, dang)
		&"tun_xing":
			return _shi_fang_tun_xing(yu, neng, dang)
	return false


static func geng_xin(yu, neng: NengLi, delta: float) -> void:
	# 每帧更新：只对「已装备」的本鱼种专属技调用；持续窗口都在这里倒数
	match neng.bian_hao:
		&"kun_tun_tian_di":
			_geng_xin_kun_tun(yu, neng, delta)
		&"shen_yuan_xuan_wo":
			_geng_xin_xuan_wo(yu, neng, delta)
		&"tun_xing":
			_geng_xin_tun_xing(yu, delta)
		&"xian_shan_zhi_bei":
			# 仙山之背（被动）：山影金脊常驻脉冲（TASK-032）：6 秒一轮，资源窗口 3 秒
			# 批次 8（2026-12-01）跟随：山影在玩家背上——gen_sui 贴身，3 秒窗口里游走不掉队
			if TeXiaoKu.aur_ma_chong(yu, &"xian_shan_zhi_bei", 6.0):
				TeXiaoKu.bo_dan_guang_huan(yu, &"xian_shan_zhi_bei", 6.6)  # 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_xian_shan_zhi_bei 资源与注册保留


static func shi_jian(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> bool:
	# 事件钩子：返回 true = 这件事被吃掉；深渊装甲只弹开不免疫，永远返回 false
	if jian == &"bei_yao" and neng.bian_hao == &"shen_yuan_zhuang_jia":
		_bei_yao_shen_yuan_zhuang_jia(yu, neng, shu_ju)
	return false


static func wen(yu, neng: NengLi, jian: StringName, _shu_ju: Dictionary) -> float:
	# 数值查询：返回倍率（默认 1.0 = 不影响）；框架把所有已装备技能的倍率连乘
	match neng.bian_hao:
		&"xian_shan_zhi_bei":
			# 仙山之背：受伤 ×0.7（原案“只掉肉”在本作血量模型下的等效换算）；
			# 原文“吞噬门槛 ×1.5（更难吃别人）”——主流程把本倍率乘在“玩家有效体型”上，
			# 要更难就必须取倒数（1/1.5≈0.667）；直接返回 1.5 会反成更容易吞。
			if jian == &"shou_shang_bei":
				return neng.dang_zhi(&"shu_zhi", 1)
			if jian == &"tun_men_kan":
				var men := neng.dang_zhi(&"fu_shu_zhi", 1)
				return 1.0 / maxf(0.01, men)
		&"shen_yuan_zhuang_jia":
			# 深渊装甲：受伤 ×0.6
			if jian == &"shou_shang_bei":
				return neng.dang_zhi(&"shu_zhi", 1)
		&"xing_yu_ling_yu":
			# 星域领域：吞星后的暗场窗口内速度/咬伤 +20%；亮区受伤 +10%
			if float(yu.get_meta(META_TUN_XING_AN_CHANG, 0.0)) > 0.0:
				if jian == &"su_du_bei" or jian == &"yao_shang_bei":
					return 1.0 + neng.dang_zhi(&"shu_zhi", 1)
			elif jian == &"shou_shang_bei":
				return 1.0 + neng.dang_zhi(&"fu_shu_zhi", 1)
		&"tun_xing":
			# 吞星主动加强（批次 4，2026-11-30）：暗场窗口内咬伤 ×1.35、游速 ×1.2——
			# 以前不开「星域领域」被动时暗场只是变暗+回体型，效果太弱；现在主动本身带 buff
			if yu != null and is_instance_valid(yu) and float(yu.get_meta(META_TUN_XING_AN_CHANG, 0.0)) > 0.0:
				if jian == &"yao_shang_bei":
					return TUN_XING_YAO_BEI
				if jian == &"su_du_bei":
					return TUN_XING_SU_BEI
	return 1.0


# ---- 通用小工具（模块内共用，不暴露给主流程）----

static func _shen_wei(yu) -> float:
	# 一「身位」像素：跟玩家当前体型缩放走；拿不到玩家时退回贴图基准 100px
	if yu != null and is_instance_valid(yu) and yu.has_method("_shen_wei"):
		return maxf(0.01, float(yu._shen_wei()))
	return 100.0


static func _di_ren(yu) -> Array:
	# 统一敌人列表：优先用 Yu.di_ren_lie()（普通鱼 + 机械船）；旧假人/测试退回 "yu_npc"
	if yu != null and is_instance_valid(yu) and yu.has_method("di_ren_lie"):
		return yu.di_ren_lie()
	if yu != null and is_instance_valid(yu) and yu.is_inside_tree():
		return yu.get_tree().get_nodes_in_group("yu_npc")
	return []


static func _ke_chi(npc) -> bool:
	# 可整吞的鱼：有效、未死、非首领（首领只能咬死；吸卷也不整吞）
	if npc == null or not is_instance_valid(npc):
		return false
	var yu_npc := npc as YuNpc
	if yu_npc == null or yu_npc.si_le:
		return false
	# 直取属性而不是 get("shi_boss")：类型明确，也避免字典式读写的隐式转换
	return not yu_npc.shi_boss and not yu_npc.yu_wang  # TASK-026：鱼王也不可整吞


static func _ke_la(npc) -> bool:
	# 可拉拽的目标：有效且未死；普通鱼/首领都拉（首领也拉，但绝不整吞）；机械船吃极轻位移
	if npc == null or not is_instance_valid(npc):
		return false
	var yu_npc := npc as YuNpc
	if yu_npc != null:
		return not yu_npc.si_le
	return npc is Node2D and npc.has_method("tui_kai") and not bool(npc.get("si_le"))


static func _bo_te_xiao(yu, ming: StringName, wei: Vector2, bi: float, mu = null) -> void:
	# 特效统一挂到玩家父节点（场景层）：不跟着本体缩放，也不进玩家节点
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return
	var gen = yu.get_parent()
	if gen == null:
		return
	# 名字 → 资源 key：xuan_wo / ying_ke_hu_ti 在新特效库；dian_gan 走 jn_dian_gan
	# （2026-11-27 起该键在 XIN_KU_YU_LAN 映射到新库 dian_gan_ming_zhong，不再用 v2 旧图）
	var key: StringName = ming
	if ming == &"dian_gan":
		key = &"jn_dian_gan"
	var kuan := TeXiaoKu.ti_kuan(mu if mu != null else yu) * bi
	# A6 清仓（2026-11-27）：原先无条件直调旧 4 帧特效，改走特效库；宽度 = 本人体宽 × 倍率
	TeXiaoKu.bo_ming(key, gen, wei, kuan)


# ---- 主动 1：鲲吞天地（北冥巨鲲）----

static func _you_kun_mu_biao(yu, ban_ju: float, zui_da_ti: float) -> bool:
	# 空放判定：6 身位内至少要有一条体型 ≤7 的非首领鱼
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return false
	for node in yu.get_tree().get_nodes_in_group("yu_npc"):
		var npc := node as YuNpc
		if not _ke_chi(npc):
			continue
		if npc.tixing > zui_da_ti:
			continue
		if yu.global_position.distance_to(npc.global_position) <= ban_ju:
			return true
	return false


static func _shi_fang_kun_tun(yu, neng: NengLi, dang: int) -> bool:
	# 鲲吞天地：先蓄力 2 秒，再开 3 秒吸水窗口；窗口内每 0.5 秒重扫
	# 批次 15 遗留修复：专属大招上限放宽到体长 ×4（6 身位设计不被 1.5 体长封顶误杀）
	var ban_ju: float = yu.fan_wei_xiu_zheng(\
			neng.dang_zhi(&"ban_jing", dang) * _shen_wei(yu), 0.5, yu.ZHUAN_SHU_SHANG_BEI)
	var zui_da_ti: float = neng.dang_zhi(&"shu_zhi", dang)
	if not _you_kun_mu_biao(yu, ban_ju, zui_da_ti):
		return false  # 视野内没有能吸的鱼：空放不扣冷却
	yu.set_meta(META_KUN_QIAN_YAO, KUN_TUN_QIAN_YAO_MIAO)
	yu.set_meta(META_KUN_XI_SHUI, 0.0)
	yu.set_meta(META_KUN_SAO_JIAN, KUN_TUN_SAO_JIAN_GE)
	yu.set_meta(META_KUN_MU_BIAO, [])
	# v2 鲲吞天地蓄力：青色吞海光在玩家身上聚拢，尺寸随体长；缺资源回退旧电圈
	# 批次 8（2026-12-01）跟随：蓄力 2 秒里玩家会游走——gen_sui 贴身（出生点=鱼身中心，偏移恒零，翻身不错位）
	if TeXiaoKu.bo_ming(&"jn_kun_tun_tian_di", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 1.4,
			{"chi_xu": KUN_TUN_QIAN_YAO_MIAO, "gen_sui": yu}) == null:  # 批次27：本体层换序列帧贴图；吸水窗漩涡层走旧键保留
		_bo_te_xiao(yu, &"dian_gan", yu.global_position, 0.9)
	return true


static func _geng_xin_kun_tun(yu, neng: NengLi, delta: float) -> void:
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return
	var qian := float(yu.get_meta(META_KUN_QIAN_YAO, 0.0))
	var xi := float(yu.get_meta(META_KUN_XI_SHUI, 0.0))
	var ben_ci_kai_chuang := false
	if qian > 0.0:
		qian = maxf(0.0, qian - delta)
		yu.set_meta(META_KUN_QIAN_YAO, qian)
		if qian <= 0.0:
			# 阶梯质变（2026-11-29）：鲲吞时长/范围/可吞体型改读当前档（原硬编码档 1）
			var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"kun_tun_tian_di"), 1)
			xi = maxf(0.0, neng.dang_zhi(&"chi_xu", dang))
			yu.set_meta(META_KUN_XI_SHUI, xi)
			yu.set_meta(META_KUN_SAO_JIAN, KUN_TUN_SAO_JIAN_GE)
			_sao_kun_mu_biao(yu, neng)
			# v2 鲲吞天地吸水窗口：巨型青蓝漩涡，宽度=判定直径，持续到窗口结束；缺资源回退旧漩涡
			# 涡心在嘴尖（#23，2026-11-27）：从鱼身中心出漩涡，长吻形态看着是「身体在吸」；
			# 不用 gen_sui（它只记生成时的固定偏移，玩家翻身/换形态后偏移就错）——每帧在
			# _geng_xin_kun_tun 里重贴，见 META_KUN_XUAN
			var ban_ju: float = yu.fan_wei_xiu_zheng(
					neng.dang_zhi(&"ban_jing", dang) * _shen_wei(yu), 0.5, yu.ZHUAN_SHU_SHANG_BEI)
			# 批次 11：开窗漩涡带 mian_cd——蓄力光→开窗漩涡是同一次技能的两阶段（同键 kun_tun，
			# 同帧连发），开窗漩涡是阶段推进的必现核心反馈，不吃统一 CD；蓄力光保留 CD
			var xuan: Node2D = TeXiaoKu.bo_ming(&"kun_tun", yu.get_parent(), yu.zui_jian_dian(),
					ban_ju * 2.0, {"chi_xu": xi, "xun_huan": true, &"mian_cd": true})  # xun_huan：单次片改循环，漩涡撑满整个吸水窗口（2026-11-27）
			yu.set_meta(META_KUN_XUAN, xuan)
			if xuan == null:
				_bo_te_xiao(yu, &"xuan_wo", yu.global_position, 1.4)
			ben_ci_kai_chuang = true
	if xi <= 0.0:
		return
	# #23：窗口内每帧把涡心贴到当前嘴尖（玩家会游动、会翻身，发射时取一次会脱节）
	var xuan = yu.get_meta(META_KUN_XUAN, null)
	if xuan != null and is_instance_valid(xuan):
		xuan.global_position = yu.zui_jian_dian()
	var yong := delta
	if not ben_ci_kai_chuang:
		# 窗口最后一帧只结算剩余的那一点时间，不白送一整帧
		yong = minf(maxf(0.0, delta), xi)
		xi = maxf(0.0, xi - yong)
		yu.set_meta(META_KUN_XI_SHUI, xi)
	if yong <= 0.0:
		return
	var sao := float(yu.get_meta(META_KUN_SAO_JIAN, 0.0))
	if not ben_ci_kai_chuang:
		sao -= yong
	if sao <= 0.0:
		sao = KUN_TUN_SAO_JIAN_GE
		_sao_kun_mu_biao(yu, neng)
	yu.set_meta(META_KUN_SAO_JIAN, sao)
	_la_kun_mu_biao(yu, neng, yong)


static func _sao_kun_mu_biao(yu, neng: NengLi) -> void:
	# 吸水窗口重扫：把范围内、体型 ≤上限、非首领的鱼记成 instance_id 列表
	# 阶梯质变（2026-11-29）：范围/可吞体型按当前档（原硬编码档 1）
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"kun_tun_tian_di"), 1)
	var ban_ju: float = yu.fan_wei_xiu_zheng(neng.dang_zhi(&"ban_jing", dang) * _shen_wei(yu), 0.5,
			yu.ZHUAN_SHU_SHANG_BEI)
	var zui_da_ti: float = neng.dang_zhi(&"shu_zhi", dang)
	var ids: Array = []
	for node in yu.get_tree().get_nodes_in_group("yu_npc"):
		var npc := node as YuNpc
		if not _ke_chi(npc):
			continue
		if npc.tixing > zui_da_ti:
			continue
		if yu.global_position.distance_to(npc.global_position) <= ban_ju:
			ids.append(npc.get_instance_id())
	yu.set_meta(META_KUN_MU_BIAO, ids)


static func _la_kun_mu_biao(yu, neng: NengLi, delta: float) -> void:
	# 逐帧把锁定目标拉向口中；进入 1 身位立刻整吞（无视吞噬门槛）
	var ids = yu.get_meta(META_KUN_MU_BIAO, [])
	if ids == null or ids.is_empty():
		return
	var shen := _shen_wei(yu)
	# 阶梯质变（2026-11-29 档3）：吸速 ×1.5
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"kun_tun_tian_di"), 1)
	var xi_su := maxf(1.0, neng.dang_zhi(&"xi_su_bei", dang))
	var su := KUN_TUN_XI_SU_SHEN_WEI * xi_su * shen * delta
	for jian in ids:
		var npc := instance_from_id(int(jian)) as YuNpc
		if not _ke_chi(npc):
			continue
		var cha: Vector2 = yu.global_position - npc.global_position
		var ju := cha.length()
		if ju <= shen:
			_zheng_tun(yu, npc)
			continue
		# 只拉到「半身位外」就停，下一帧交给整吞判定；避免直接叠到玩家身上
		var bu := minf(su, ju - shen * 0.5)
		npc.global_position += cha.normalized() * bu
		if yu.global_position.distance_to(npc.global_position) <= shen:
			_zheng_tun(yu, npc)


static func _zheng_tun(yu, npc) -> void:
	# 整吞前一帧的统一体检：有效 / 未死 / 非首领 / 方法存在
	if not _ke_chi(npc):
		return
	if not yu.has_method("_chi_diao"):
		return
	yu._chi_diao(npc)


# ---- 主动 2：深渊漩涡（原初利维坦）----

static func _you_xuan_wo_mu_biao(yu, ban_ju: float) -> bool:
	# 空放判定：8 身位内没有任何鱼（首领也算，只是拉不吞）
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return false
	for npc in _di_ren(yu):
		if not _ke_la(npc):
			continue
		if yu.global_position.distance_to(npc.global_position) <= ban_ju:
			return true
	return false


static func _shi_fang_xuan_wo(yu, neng: NengLi, dang: int) -> bool:
	# 深渊漩涡：5 秒内每帧把 8 身位内所有鱼朝玩家拉 1 身位/秒（首领也拉，但不吞）
	# 批次 15 遗留修复：专属大招上限放宽到体长 ×4（8 身位设计不被 1.5 体长封顶误杀）
	var ban_ju: float = yu.fan_wei_xiu_zheng(\
			neng.dang_zhi(&"ban_jing", dang) * _shen_wei(yu), 0.5, yu.ZHUAN_SHU_SHANG_BEI)
	if not _you_xuan_wo_mu_biao(yu, ban_ju):
		return false  # 附近没有鱼：空放不扣冷却
	yu.set_meta(META_XUAN_WO_SHENG_YU, maxf(0.0, neng.dang_zhi(&"chi_xu", dang)))
	_qing_xuan_wo_rou_ji(yu)  # 重新施放：撕肉节拍从 0 重数
	# v2 深渊漩涡：深渊漩涡环，宽度=判定直径，持续到窗口结束；缺资源回退旧漩涡
	# 批次 8（2026-12-01）跟随：涡心出生在嘴尖，节点记进 META_XUAN_WO_TEX，每帧在 _geng_xin_xuan_wo 重贴
	var xuan_tex := TeXiaoKu.bo_ming(&"jn_shen_yuan_xuan_wo", yu.get_parent(), yu.zui_jian_dian(),
			ban_ju * 2.0, {"chi_xu": float(yu.get_meta(META_XUAN_WO_SHENG_YU, 0.0))})
	yu.set_meta(META_XUAN_WO_TEX, xuan_tex)
	if xuan_tex == null:
		_bo_te_xiao(yu, &"xuan_wo", yu.global_position, 1.6)
	return true


static func _geng_xin_xuan_wo(yu, neng: NengLi, delta: float) -> void:
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return
	var sheng := float(yu.get_meta(META_XUAN_WO_SHENG_YU, 0.0))
	if sheng <= 0.0:
		return
	# 最后一帧只结算剩余时间：漩涡到点不会多拖一段
	var yong := minf(maxf(0.0, delta), sheng)
	sheng = maxf(0.0, sheng - yong)
	yu.set_meta(META_XUAN_WO_SHENG_YU, sheng)
	if sheng <= 0.0:
		_qing_xuan_wo_rou_ji(yu)
	if yong <= 0.0:
		return
	# 批次 8（2026-12-01）：#23 同口径——每帧把涡心贴到当前嘴尖（玩家会游动，施放时取一次会脱节）
	if yu.has_meta(META_XUAN_WO_TEX):
		var xuan_tex = yu.get_meta(META_XUAN_WO_TEX) as Node2D
		if xuan_tex != null and is_instance_valid(xuan_tex):
			xuan_tex.global_position = yu.zui_jian_dian()
	# 阶梯质变（2026-11-29）：拉力/半径按当前档（原硬编码档 1）
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"shen_yuan_xuan_wo"), 1)
	var ban_ju: float = yu.fan_wei_xiu_zheng(neng.dang_zhi(&"ban_jing", dang) * _shen_wei(yu), 0.5,
			yu.ZHUAN_SHU_SHANG_BEI)
	var su: float = maxf(0.0, neng.dang_zhi(&"shu_zhi", dang)) * _shen_wei(yu) * yong
	var xin: Vector2 = yu.zui_jian_dian()  # 落点 = 嘴尖（基础形态 = 中心）
	for npc in _di_ren(yu):
		if not _ke_la(npc):
			continue
		if yu.global_position.distance_to(npc.global_position) > ban_ju:
			continue
		# 落点 = 嘴尖（2026-11-28）：进化形态的嘴不在身体中心，拉到中心的鱼卡在身体里进不了嘴圈
		var cha: Vector2 = xin - npc.global_position
		var ju := cha.length()
		if ju <= 0.001:
			continue
		# 玩家自己不给减速/加速：这里只推敌人，反方向满速即可维持距离
		if npc is YuNpc:
			npc.global_position += cha.normalized() * minf(su, ju)
		else:
			# 机械船：不瞬移，走极轻位移接口；漩涡对船约 10px/秒
			npc.call("tui_kai", cha.normalized(), minf(su, ju))
	_si_xuan_wo_rou(yu, ban_ju, xin, yong, su)
	if sheng <= 0.0:
		_qing_xuan_wo_rou_ji(yu)  # 最后一帧可能刚撕过一轮：漩涡已收，节拍不留到下一次


const XUAN_WO_SI_ROU_JIAN_GE := 1.0  # 深渊漩涡帮吃：每满几秒从圈内每条鱼身上撕一块肉
const XUAN_WO_SI_ROU_SHANG := 0.5  # 撕肉那一口的伤害（掉多少级体型）
const XUAN_WO_SI_ROU_TI_XING := 0.5  # 撕下的肉块携带的体型量（玩家吃回来时 ÷1.5）


static func _si_xuan_wo_rou(yu, ban_ju: float, xin: Vector2, yong: float, su: float) -> void:
	# 帮吃（2026-11-28）：漩涡每满 1 秒从圈内每条普通鱼身上撕下一块肉，圈内的肉块也被一并卷向玩家
	# ——漩涡从「只拉不吞」变成连鱼带肉往嘴里灌；首领/鱼王照旧只拉不撕
	# 阶梯质变（2026-11-29）：撕肉伤害按当前档 0.5→0.75→1 级
	var ji := float(yu.get_meta(META_XUAN_WO_ROU_JI, 0.0)) + maxf(0.0, yong)
	if ji < XUAN_WO_SI_ROU_JIAN_GE:
		yu.set_meta(META_XUAN_WO_ROU_JI, ji)
	else:
		yu.set_meta(META_XUAN_WO_ROU_JI, ji - XUAN_WO_SI_ROU_JIAN_GE)
		var kou := XUAN_WO_SI_ROU_SHANG
		var neng := ZhangBen.zhao_zhu_dong(&"shen_yuan_xuan_wo")
		if neng != null:
			var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"shen_yuan_xuan_wo"), 1)
			var dang_kou := neng.dang_zhi(&"si_rou_shang", dang)
			if dang_kou > 0.0:
				kou = dang_kou
		for npc in _di_ren(yu):
			if not _ke_chi(npc) or yu.global_position.distance_to(npc.global_position) > ban_ju:
				continue
			yu._zhuan_shu_shang_npc(npc, kou, 0.0, 0.0, false)  # 漩涡自带撕肉表现（下面 diao_rou+撕裂特效），入口不重复弹
			if _ke_chi(npc):
				npc.diao_rou(1, XUAN_WO_SI_ROU_TI_XING)
				if yu.get_parent() != null:
					# 撕肉：粉红肉块弹开 + 红十字星，尺寸随目标体长
					TeXiaoKu.bo_ming(&"si_lie_rou_kuai", yu.get_parent(), npc.global_position,
							TeXiaoKu.ti_kuan(npc) * 0.6)
	for rou in yu.get_tree().get_nodes_in_group(&"rou_kuai"):
		if yu.global_position.distance_to(rou.global_position) > ban_ju:
			continue
		var cha: Vector2 = xin - rou.global_position  # 肉块也卷向嘴尖
		var ju := cha.length()
		if ju <= 0.001:
			continue
		rou.global_position += cha.normalized() * minf(su, ju)


static func _qing_xuan_wo_rou_ji(yu) -> void:
	# 漩涡到点 / 卸下技能：撕肉计时节拍一并清掉，不留残留 meta
	if yu != null and is_instance_valid(yu) and yu.has_meta(META_XUAN_WO_ROU_JI):
		yu.remove_meta(META_XUAN_WO_ROU_JI)
	if yu != null and is_instance_valid(yu) and yu.has_meta(META_XUAN_WO_TEX):
		yu.remove_meta(META_XUAN_WO_TEX)


# ---- 主动 3：吞星（星空吞星兽）----

static func _shi_lantern(npc) -> bool:
	# 发光体判定：灯笼鱼（鱼种 id 锁定），首领不参与
	if not _ke_chi(npc):
		return false
	var yu_npc := npc as YuNpc
	if yu_npc.yu_zhong == null:
		return false
	return yu_npc.yu_zhong.bian_hao == DENG_LONG_YU_ID


static func _shi_fang_tun_xing(yu, neng: NengLi, dang: int) -> bool:
	# 吞星：吸收全场发光体（灯笼鱼 + 鱼肉块），每处回 0.2 级体型；同时开 5 秒暗场窗口
	var hui_liang: float = maxf(0.0, neng.dang_zhi(&"shu_zhi", dang))
	var mu_biao: Array = []
	if yu != null and is_instance_valid(yu) and yu.is_inside_tree():
		for node in yu.get_tree().get_nodes_in_group("yu_npc"):
			if _shi_lantern(node):
				mu_biao.append(node)
		for node in yu.get_tree().get_nodes_in_group("rou_kuai"):
			if node != null and is_instance_valid(node) and not node.is_queued_for_deletion():
				mu_biao.append(node)
	if mu_biao.is_empty():
		return false  # 场上没有发光体：空放不扣冷却
	for wu in mu_biao:
		# 每处独立回体型：三处 = +0.6（走账本唯一回血入口，不直接改字段）
		ZhangBen.hui_ti_xing(hui_liang)
		if wu is YuNpc:
			var npc := wu as YuNpc
			npc.si_le = true  # 先立死旗：同一帧后续扫描/其它系统不再碰它
			npc.queue_free()
		else:
			wu.queue_free()
	yu.set_meta(META_TUN_XING_AN_CHANG, maxf(0.0, neng.dang_zhi(&"chi_xu", dang)))
	# 星域领域（被动）：吞星后的暗场窗口内星域绕身（TASK-032），窗口结束自然淡出
	# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_xing_yu_ling_yu 资源与注册保留
	if ZhangBen.dang_qian_bei_dong_ceng(&"xing_yu_ling_yu") > 0:
		TeXiaoKu.bo_dan_guang_huan(yu, &"xing_yu_ling_yu", maxf(0.1, neng.dang_zhi(&"chi_xu", dang)))
	# v2 吞星：暗场星尘在玩家身上炸开，尺寸随体长；缺资源回退旧电圈
	# 批次 4 特效叠加：大号星爆 + 内芯暖白亮层 + 打击顿帧（吸收量在表里：档1 0.2→档3 0.4）
	# 表现加强批（只动视觉层）：主爆/星云 ×1.5、内芯层带 mian_cd（原版被全局 CD 拦成单层才显得弱）、
	# 叠连锁星纹二层变体 + 延迟 0.25 秒二次星爆错峰；星云 chi_xu 拉长陪衬暗场窗口
	if TeXiaoKu.bo_ming(&"jn_tun_xing", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 3.6) == null:  # 批次27：本体层换序列帧贴图；批次18 五层错峰增强层保留不动
		_bo_te_xiao(yu, &"dian_gan", yu.global_position, 1.5)
	TeXiaoKu.bo_ming(&"tun_xing", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 1.8, {"tint": Color(1.0, 0.92, 0.7), &"mian_cd": true})
	TeXiaoKu.bo_ming(&"fb_lian_suo", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 2.8, {&"mian_cd": true})  # 二层变体：连锁星纹扫过星爆圈
	TeXiaoZengQiang.bo(&"zq_tun_xing_yun", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 3.6, {"chi_xu": 1.6})  # 位图增强层：暗场星云（加宽拉长，程序特效打底）
	if yu.get_parent() != null:
		# 三层错峰：0.25 秒后贴着玩家补一发二次星爆（免 CD 兜住同键高频叠层；鱼没了 tween 随树自灭）
		var er_bao: Tween = yu.create_tween()
		er_bao.tween_interval(0.25)
		er_bao.tween_callback(func() -> void:
			if yu != null and is_instance_valid(yu) and yu.is_inside_tree() \
					and yu.get_parent() != null:
				TeXiaoKu.bo_ming(&"tun_xing", yu.get_parent(), yu.global_position,
						TeXiaoKu.ti_kuan(yu) * 2.4,
						{"tint": Color(1.0, 0.92, 0.7), &"mian_cd": true}))
	VfxImpact.da_ji(yu, 1, Vector2.RIGHT, &"ji_neng")
	return true


static func _geng_xin_tun_xing(yu, delta: float) -> void:
	# 暗场窗口倒数：只给 xing_yu_ling_yu 读，窗口归零即回亮区
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return
	var sheng := float(yu.get_meta(META_TUN_XING_AN_CHANG, 0.0))
	if sheng <= 0.0:
		return
	yu.set_meta(META_TUN_XING_AN_CHANG, maxf(0.0, sheng - maxf(0.0, delta)))


# ---- 被动 1：仙山之背（北冥巨鲲）----
# 数值全部在 wen 钩子里：受伤 ×0.7、吞噬门槛 ×1.5（详见 .tres 字段语义与最终报告）


# ---- 被动 2：深渊装甲（原初利维坦）----

static func _bei_yao_shen_yuan_zhuang_jia(yu, neng: NengLi, shu_ju: Dictionary) -> void:
	# 被咬事件：体型 <5 的鱼咬我，被朝「远离玩家」的方向弹开 1 身位；伤害照常结算（返回 false）
	var lai_yuan = shu_ju.get("lai_yuan")
	if not (lai_yuan is YuNpc):
		return
	var npc := lai_yuan as YuNpc
	if npc == null or npc.si_le:
		return
	var ti_yu: float = neng.dang_zhi(&"fu_shu_zhi", 1)
	if npc.tixing >= ti_yu:
		return
	var cha: Vector2 = npc.global_position - yu.global_position
	var fang := cha.normalized() if cha.length_squared() > 0.001 \
			else Vector2.RIGHT.rotated(randf() * TAU)
	var ju: float = neng.dang_zhi(&"ban_jing", 1) * _shen_wei(yu)
	npc.tui_kai(fang, ju)
	# 深渊装甲（被动）：小体型咬击者被深渊环弹开（TASK-032）；缺资源回退旧弹片/壳特效
	if TeXiaoKu.bo_bei_dong(&"shen_yuan_zhuang_jia", yu, npc) == null:
		if TeXiaoKu.bo_ming(&"fb_fan_shang", yu.get_parent(), npc.global_position,
				TeXiaoKu.ti_kuan(npc) * 0.9) == null:
			_bo_te_xiao(yu, &"ying_ke_hu_ti", npc.global_position, 0.9, npc)


# ---- 被动 3：星域领域（星空吞星兽）----
# 数值全部在 wen 钩子里：暗场窗口内速度/咬伤 ×1.2；窗口外受伤 ×1.1（详见 .tres 字段语义）
