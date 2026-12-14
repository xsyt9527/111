extends RefCounted
# 钻光鱼（lan_yu）专属技模块——3 分支 ×（1 主动 + 1 被动）
# 契约见 docs/专属技模块_开发契约.md：框架按技能 id 分派，本文件只由该鱼种实现者维护

const TE_XIAO := preload("res://scripts/te_xiao.gd")
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # 批次 3（2026-11-30）：读 JI_NENG_FAN_WEI_BEI 全技能范围乘数

const ZHU_DONG_IDS: Array[StringName] = [
	&"ying_ju_cheng_long",
	&"zu_zhou_bao_zi",
	&"deng_li_zi_qi_she",
]
const BEI_DONG_IDS: Array[StringName] = [
	&"ju_qun",
	&"xing_chuan_bo_san",
	&"ji_guang_gui_ji",
]

# ---- 行为常量（契约允许：节拍 / 数量 / 几何；数值一律从 NengLi 字段读）----
const YING_JU_FEN_SHEN_SHU := 5          # 萤聚成龙：5 个光点分身
const YING_JU_HUAN_RAO_SHEN_WEI := 2.0    # 环绕半径 2 身位
const YING_JU_XUAN_ZHUAN_SU_DU := 1.1     # 环绕角速度（弧度/秒，纯表现）
const YING_JU_ZI_HUI_KUAN_XIAN := 0.2     # 分身兜底计时器比技能持续多留的宽限（秒）
const SHE_XIAN_BAN_KUAN_SHEN_WEI := 0.5   # 等离子射线半宽 0.5 身位（总宽 1 身位）
const DENG_LI_ZI_LA_SHEN_WEI := 2.0     # 等离子齐射（帮吃 2026-11-28）：命中的可吞鱼朝嘴尖拖近的身位数
const SHE_XIAN_SHAN_GUANG_MIAO := 0.25    # 射线闪光存留（秒）
const GUI_JI_BAN_KUAN_BEI := 0.5          # 极光路径半宽 = 数据里的总宽 ×0.5
const GUI_JI_TU_ZI_HUI_KUAN_XIAN := 0.2   # 极光路径视觉兜底计时器宽限（秒）
const JU_QUN_SHANG_XIAN := 5              # 聚群最多折算 5 条同种小鱼
const YUN_TU_ZI_HUI_KUAN_XIAN := 0.2      # 孢子云兜底计时器宽限（秒）

# ---- 玩家 meta 键（模块持久状态；契约禁止往 Yu 加成员变量）----
const MK_YING_JU_SHENG_YU := &"zs_lan_yu_ying_ju_sheng_yu"
const MK_YING_JU_SHI_JIAN := &"zs_lan_yu_ying_ju_shi_jian"
const MK_YING_JU_JI_SHI := &"zs_lan_yu_ying_ju_ji_shi"
const MK_YING_JU_FEN_SHEN := &"zs_lan_yu_ying_ju_fen_shen"
const MK_YING_JU_ZHU := &"zs_lan_yu_ying_ju_zhu"  # 主体画面节点（新库特效，可为 null）

const MK_BAO_ZI_MU_ID := &"zs_lan_yu_bao_zi_mu_id"
const MK_BAO_ZI_MU_WEI := &"zs_lan_yu_bao_zi_mu_wei"
const MK_BAO_ZI_SHENG_YU := &"zs_lan_yu_bao_zi_sheng_yu"
const MK_BAO_ZI_JI_SHI := &"zs_lan_yu_bao_zi_ji_shi"

const MK_YUN_LIE := &"zs_lan_yu_xing_chuan_yun_lie"

const MK_GUI_JI_QI_DIAN := &"zs_lan_yu_gui_ji_qi_dian"
const MK_GUI_JI_ZHONG_DIAN := &"zs_lan_yu_gui_ji_zhong_dian"
const MK_GUI_JI_FANG := &"zs_lan_yu_gui_ji_fang"
const MK_GUI_JI_BAN_KUAN := &"zs_lan_yu_gui_ji_ban_kuan"
const MK_GUI_JI_SHENG_YU := &"zs_lan_yu_gui_ji_sheng_yu"
const MK_GUI_JI_JI_SHI := &"zs_lan_yu_gui_ji_ji_shi"
const MK_GUI_JI_TU := &"zs_lan_yu_gui_ji_tu"


static func guan_zhu_dong(bian_hao: StringName) -> bool:
	return ZHU_DONG_IDS.has(bian_hao)


static func zhu_dong_ids() -> Array[StringName]:
	return ZHU_DONG_IDS


static func bei_dong_ids() -> Array[StringName]:
	return BEI_DONG_IDS


static func shi_fang(yu, neng: NengLi, dang: int) -> bool:
	# 主动释放：返回 true 才扣冷却/播音效；false = 空放
	if not _ke_yong(yu):
		return false
	match neng.bian_hao:
		&"ying_ju_cheng_long":
			_shi_fang_ying_ju(yu, neng, dang)
			return true  # 萤聚成龙没有目标也能放：光点先环绕，敌人靠近才啃
		&"zu_zhou_bao_zi":
			return _shi_fang_bao_zi(yu, neng, dang)
		&"deng_li_zi_qi_she":
			return _shi_fang_deng_li_zi(yu, neng, dang)
	return false


static func geng_xin(yu, neng: NengLi, delta: float) -> void:
	# 每帧：主动/被动都可能进来，按 id 分派各自的持续效果与节拍
	if not is_instance_valid(yu):
		return
	match neng.bian_hao:
		&"ying_ju_cheng_long":
			_geng_xin_ying_ju(yu, neng, delta)
		&"zu_zhou_bao_zi":
			_geng_xin_bao_zi(yu, neng, delta)
		&"deng_li_zi_qi_she":
			_geng_xin_deng_li_zi(yu, neng, delta)
		&"xing_chuan_bo_san":
			_geng_xin_yun(yu, neng, delta)
		&"ju_qun":
			# 聚群（被动）：金光点连线光环脉冲（TASK-032）：5 秒一轮，资源窗口 2 秒
			if TeXiaoKu.aur_ma_chong(yu, &"ju_qun", 5.0):
				TeXiaoKu.bo_dan_guang_huan(yu, &"ju_qun", 5.6)  # 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_ju_qun 资源与注册保留
		&"ji_guang_gui_ji":
			_geng_xin_gui_ji(yu, neng, delta)


static func shi_jian(_yu, _neng: NengLi, _jian: StringName, _shu_ju: Dictionary) -> bool:
	# 本鱼种 6 条技能都不靠命中/受击事件触发（孢子由主动自身节拍结算）
	return false


static func wen(yu, neng: NengLi, jian: StringName, _shu_ju: Dictionary) -> float:
	# 聚群：2 身位内每有一条同种（钻光鱼）活 NPC，咬伤 ×1.3，最多折 5 条
	if neng == null or neng.bian_hao != &"ju_qun" or jian != &"yao_shang_bei":
		return 1.0
	if not _ke_yong(yu):
		return 1.0
	var ban := _dan_dang_zhi(neng, &"ban_jing") * _shen_wei(yu)
	var mei := _dan_dang_zhi(neng, &"shu_zhi")
	var shu := 0
	for node in yu.get_tree().get_nodes_in_group("yu_npc"):
		var npc := node as YuNpc
		if npc == null or npc.si_le or not is_instance_valid(npc):
			continue
		if npc.yu_zhong == null or npc.yu_zhong.bian_hao != &"lan_yu":
			continue
		if yu.global_position.distance_to(npc.global_position) <= ban:
			shu += 1
	return 1.0 + mei * float(mini(shu, JU_QUN_SHANG_XIAN))


# ---- 公共小工具 ----

static func _dan_dang_zhi(neng: NengLi, jian: StringName) -> float:
	# 专属技单档（数据保证 zui_da_dang = 1）：统一按 1 档读，数值全部来自 .tres
	return neng.dang_zhi(jian, 1)


static func _shen_wei(yu) -> float:
	return float(yu._shen_wei())


static func _ke_yong(yu) -> bool:
	# 有父节点才能挂召唤物/视觉节点；玩家本体必须已经在场
	return is_instance_valid(yu) and yu.is_inside_tree() and yu.get_parent() != null


static func _di_ren(yu) -> Array:
	# 统一敌人列表：普通鱼 + 机械船；旧假人/测试退回 "yu_npc"
	if yu != null and is_instance_valid(yu) and yu.has_method("di_ren_lie"):
		return yu.di_ren_lie()
	if yu != null and is_instance_valid(yu) and yu.is_inside_tree():
		return yu.get_tree().get_nodes_in_group("yu_npc")
	return []


static func _zui_jin_npc(yu, ban_jing: float, tiao_guo_boss := false) -> Node2D:
	# 玩家周围最近的目标；孢子类技能按设计排除「普通鱼首领」，但机械船仍可被选中
	var zui: Node2D = null
	var zui_ju := INF
	for npc in _di_ren(yu):
		if bool(npc.get("si_le")):
			continue
		if tiao_guo_boss and npc is YuNpc and bool(npc.get("shi_boss")):
			continue
		var ju: float = yu.global_position.distance_to(npc.global_position)
		if ju <= ban_jing and ju < zui_ju:
			zui_ju = ju
			zui = npc
	return zui


static func _zui_jin_npc_wei(yu, wei: Vector2, ban_jing: float, yi_yao: Dictionary) -> Node2D:
	# 指定点周围最近、且本拍还没被别的光点咬过的目标（机械船同样可被光点咬）
	var zui: Node2D = null
	var zui_ju := INF
	for npc in _di_ren(yu):
		if bool(npc.get("si_le")):
			continue
		if yi_yao.has(npc.get_instance_id()):
			continue
		var ju: float = wei.distance_to(npc.global_position)
		if ju <= ban_jing and ju < zui_ju:
			zui_ju = ju
			zui = npc
	return zui


# ---- 主动 1：萤聚成龙 ----

static func _shi_fang_ying_ju(yu, neng: NengLi, dang: int) -> void:
	# 召唤 5 个光点分身：挂在场景层（yu.get_parent()），每个都是一个 Sprite2D
	_qing_fen_shen(yu)
	# 主体画面（2026-11-27 实机反馈：用了新特效，旧画法还在）：新库「萤聚成龙」整段本来就是 6 秒，
	# 以前只截 0.6 秒起手，剩下 5 秒多全靠分身残影（玩家自己的游泳帧染色）撑画面。
	# 现在让新库特效跟着玩家撑满整个技能时长；分身只留作看不见的逻辑点（照样环绕、找目标、啃咬）。
	# 缺新库资源才回落旧残影。
	var zhu := TeXiaoKu.bo_ming(&"jn_ying_ju_cheng_long", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 1.6, {"chi_xu": maxf(0.1, neng.dang_zhi(&"chi_xu", dang)), "gen_sui": yu, "xun_huan": true})
	yu.set_meta(MK_YING_JU_ZHU, zhu)
	var chi := maxf(0.1, neng.dang_zhi(&"chi_xu", dang))
	var huan := YING_JU_HUAN_RAO_SHEN_WEI * _shen_wei(yu)
	var tu := _fen_shen_tu(yu) if zhu == null else null  # 有新库主体特效时分身不贴图（只当逻辑点）
	var lie: Array = []
	for i in YING_JU_FEN_SHEN_SHU:
		var sp := Sprite2D.new()
		sp.name = "LanYuFenShen%d" % i
		sp.texture = tu
		sp.modulate = Color(0.55, 1.0, 1.0, 0.85)
		sp.z_index = yu.z_index + 1
		sp.scale = Vector2.ONE * maxf(0.3, yu.scale.x * 0.45)
		var cai := CanvasItemMaterial.new()
		cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD  # 发光叠加：光点不会像贴纸一样压暗
		sp.material = cai
		var jiao := TAU * float(i) / float(YING_JU_FEN_SHEN_SHU)
		sp.set_meta(&"lan_yu_jiao", jiao)
		yu.get_parent().add_child(sp)
		sp.global_position = yu.global_position + Vector2.RIGHT.rotated(jiao) * huan
		# 兜底计时器：玩家本体提前离场/模块没来得及收尾时，光点也能自己消失
		var ji_shi := Timer.new()
		ji_shi.wait_time = chi + YING_JU_ZI_HUI_KUAN_XIAN
		ji_shi.one_shot = true
		ji_shi.autostart = true
		ji_shi.timeout.connect(sp.queue_free)
		sp.add_child(ji_shi)
		lie.append(sp)
	yu.set_meta(MK_YING_JU_FEN_SHEN, lie)
	yu.set_meta(MK_YING_JU_SHENG_YU, chi)
	yu.set_meta(MK_YING_JU_SHI_JIAN, 0.0)
	yu.set_meta(MK_YING_JU_JI_SHI, maxf(0.05, neng.dang_zhi(&"nei_bu_leng_que", dang)))


static func _geng_xin_ying_ju(yu, neng: NengLi, delta: float) -> void:
	var sheng := float(yu.get_meta(MK_YING_JU_SHENG_YU, 0.0))
	if sheng <= 0.0:
		var can_lie: Array = yu.get_meta(MK_YING_JU_FEN_SHEN, [])
		if not can_lie.is_empty():
			_qing_fen_shen(yu)  # 元数据残留兜底（换形态/本体离场）
		return
	sheng = maxf(0.0, sheng - delta)
	yu.set_meta(MK_YING_JU_SHENG_YU, sheng)
	if sheng <= 0.0:
		_qing_fen_shen(yu)  # 到期逐个 queue_free
		return
	var shi_jian := float(yu.get_meta(MK_YING_JU_SHI_JIAN, 0.0)) + delta
	yu.set_meta(MK_YING_JU_SHI_JIAN, shi_jian)
	var lie: Array = yu.get_meta(MK_YING_JU_FEN_SHEN, [])
	var huan := YING_JU_HUAN_RAO_SHEN_WEI * _shen_wei(yu)
	var ban: float = yu.fan_wei_xiu_zheng(neng.dang_zhi(&"ban_jing", 1) * _shen_wei(yu), 0.5)
	var shang := neng.dang_zhi(&"shu_zhi", 1)
	var dian := neng.dang_zhi(&"fu_shu_zhi", 1)
	var jian_ge := maxf(0.05, neng.dang_zhi(&"nei_bu_leng_que", 1))
	# 1) 每帧只更新环绕位置（纯表现）
	for node in lie:
		var sp := node as Sprite2D
		if sp == null or not is_instance_valid(sp):
			continue
		var jiao := float(sp.get_meta(&"lan_yu_jiao", 0.0)) + shi_jian * YING_JU_XUAN_ZHUAN_SU_DU
		sp.global_position = yu.global_position + Vector2.RIGHT.rotated(jiao) * huan
		sp.rotation = jiao + PI * 0.5
	# 2) 啃咬节拍：每个光点各找最近目标，同一拍对同一目标只咬一次
	var ji := float(yu.get_meta(MK_YING_JU_JI_SHI, jian_ge)) - delta
	while ji <= 0.0:
		ji += jian_ge
		var yi_yao := {}
		for node in lie:
			var sp := node as Sprite2D
			if sp == null or not is_instance_valid(sp):
				continue
			var mu := _zui_jin_npc_wei(yu, sp.global_position, ban, yi_yao)
			if mu == null:
				continue
			yi_yao[mu.get_instance_id()] = true
			# 契约：无视防御的直伤对首领减半；机械船由自己的入口把「级」换 HP
			if mu.has_method("shou_zhi_jie_shang"):
				mu.call("shou_zhi_jie_shang", shang * (0.5 if bool(mu.get("shi_boss")) else 1.0))
			if mu.has_method("jia_dian_ma"):
				mu.call("jia_dian_ma", dian)
			# v2 光点啃咬：目标身上闪青绿咬击火花；尺寸随目标体长（批次 11：旧像素电圈回退退役；
			# 且 fb_shou_ji 进 bo_ming 统一内置 CD，光点连击不再每跳都冒）
			TeXiaoKu.bo_ming(&"fb_shou_ji", yu.get_parent(), mu.global_position,
					TeXiaoKu.ti_kuan(mu) * 0.8)
	yu.set_meta(MK_YING_JU_JI_SHI, ji)


static func _qing_fen_shen(yu) -> void:
	# 光点到期/重放/换形态时统一清场
	var lie: Array = yu.get_meta(MK_YING_JU_FEN_SHEN, [])
	for node in lie:
		if is_instance_valid(node):
			node.queue_free()
	var zhu = yu.get_meta(MK_YING_JU_ZHU) if yu.has_meta(MK_YING_JU_ZHU) else null
	if zhu != null and is_instance_valid(zhu):
		zhu.queue_free()  # 提前收场（重放/换形态）时把主体特效一并带走
	yu.set_meta(MK_YING_JU_ZHU, null)
	yu.set_meta(MK_YING_JU_FEN_SHEN, [])
	yu.set_meta(MK_YING_JU_SHENG_YU, 0.0)
	yu.set_meta(MK_YING_JU_JI_SHI, 0.0)


static func _fen_shen_tu(yu) -> Texture2D:
	# 光点外观 = 玩家当前游泳帧：进化后自动变成进化形态的贴图
	var ben := yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if ben != null and ben.sprite_frames != null and ben.sprite_frames.has_animation(&"you"):
		return ben.sprite_frames.get_frame_texture(&"you", 0)
	return null


# ---- 主动 2：诅咒孢子 ----

static func _shi_fang_bao_zi(yu, neng: NengLi, dang: int) -> bool:
	# 命中范围内「全部」非首领 NPC：meta 记目标实例 id 列表 + 各自位置 + 共享剩余时间
	# 批次 8 群体（2026-12-01）：原来只挑最近 1 个——现在范围内所有可附着目标全部挂孢子，各吸各的
	_qing_bao_zi(yu)
	var ban: float = yu.fan_wei_xiu_zheng(neng.dang_zhi(&"ban_jing", dang) * _shen_wei(yu), 0.5)
	var lie := []
	for npc in _di_ren(yu):
		if npc is YuNpc and bool(npc.get("shi_boss")):
			continue  # 普通鱼首领按设计免疫孢子；机械船可吃 DoT（伤害减半，永不触发整吞出口）
		if yu.global_position.distance_to(npc.global_position) > ban:
			continue
		lie.append(npc)
	if lie.is_empty():
		return false  # 没有可附着的目标：空放不扣冷却
	var id_lie := []
	var wei_ji := {}
	for mu in lie:
		var mu_id: int = mu.get_instance_id()
		id_lie.append(mu_id)
		wei_ji[mu_id] = mu.global_position
		# v2 诅咒孢子附着：紫毒孢子扑在目标身上；尺寸随目标体长（批次 11：旧像素毒雾回退退役）
		TeXiaoKu.bo_ming(&"jn_zu_zhou_bao_zi", yu.get_parent(), mu.global_position,
				TeXiaoKu.ti_kuan(mu) * 1.2, {"chi_xu": 0.8})
	yu.set_meta(MK_BAO_ZI_MU_ID, id_lie)
	yu.set_meta(MK_BAO_ZI_MU_WEI, wei_ji)
	yu.set_meta(MK_BAO_ZI_SHENG_YU, maxf(0.1, neng.dang_zhi(&"chi_xu", dang)))
	yu.set_meta(MK_BAO_ZI_JI_SHI, maxf(0.05, neng.dang_zhi(&"nei_bu_leng_que", dang)))
	return true


static func _geng_xin_bao_zi(yu, neng: NengLi, delta: float) -> void:
	var id_lie_v: Variant = yu.get_meta(MK_BAO_ZI_MU_ID, [])
	if not (id_lie_v is Array) or (id_lie_v as Array).is_empty():
		return
	var id_lie: Array = id_lie_v
	var sheng := float(yu.get_meta(MK_BAO_ZI_SHENG_YU, 0.0))
	if sheng <= 0.0:
		_qing_bao_zi(yu)
		return
	sheng = maxf(0.0, sheng - delta)
	yu.set_meta(MK_BAO_ZI_SHENG_YU, sheng)
	var wei_ji_v: Variant = yu.get_meta(MK_BAO_ZI_MU_WEI, {})
	var wei_ji: Dictionary = wei_ji_v if wei_ji_v is Dictionary else {}
	# 批次 8 群体：逐目标吸取；死掉/失效/首领化的目标从列表剔除（各死各的，互不牵连全组）
	var huo_lie := []
	var xi_si_lie := []  # 本拍被吸到最小体型的：拍尾统一走星传播散出口（meta 最后再清）
	for id in id_lie:
		var mu := instance_from_id(int(id)) as Node2D
		if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")) \
				or (mu is YuNpc and bool(mu.get("shi_boss"))):
			# 目标死亡/失效：这条孢子立即结束。云只由「被孢子吸到最小体型」那条出口生成，
			# 别的死因不该算「吸死」，不触发星传播散。
			# 普通鱼首领按设计免疫孢子；机械船可吃 DoT（伤害减半，永不触发整吞出口）。
			continue
		huo_lie.append(id)
	if huo_lie.is_empty() or sheng <= 0.0:
		_qing_bao_zi(yu)
		return
	# 阶梯质变（2026-11-29）：吸取/吸血按当前档（原硬编码档 1）
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"zu_zhou_bao_zi"), 1)
	var ji_ge := maxf(0.05, neng.dang_zhi(&"nei_bu_leng_que", dang))
	var ji := float(yu.get_meta(MK_BAO_ZI_JI_SHI, ji_ge)) - delta
	var shang := neng.dang_zhi(&"shu_zhi", dang)
	var hui := neng.dang_zhi(&"fu_shu_zhi", dang)
	while ji <= 0.0:
		ji += ji_ge
		var si_lie := []  # 本拍被吸到最小体型的：拍尾统一走星传播散出口，迭代完再剔除（边迭代边 erase 会跳条目）
		for id in huo_lie:
			var mu := instance_from_id(int(id)) as Node2D
			if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")):
				continue
			var shang_ci := shang * (0.5 if bool(mu.get("shi_boss")) else 1.0)
			if mu.has_method("shou_zhi_jie_shang"):
				mu.call("shou_zhi_jie_shang", shang_ci)
			ZhangBen.hui_ti_xing(hui)
			if not is_instance_valid(mu) or bool(mu.get("si_le")):
				continue
			if mu is YuNpc and (mu as YuNpc).tixing <= YuNpc.ZUI_XIAO_TI_XING + 0.0001:
				# 本作普通 NPC 直伤只会夹到最小体型；吸到最小即视为「被孢子吸死」，
				# 走无奖励离场出口，让被动「星传播散」能真正触发
				wei_ji[int(id)] = mu.global_position
				(mu as YuNpc).bei_chi(false, null)
				_bao_zi_si_wang(yu, mu.global_position)
				si_lie.append(id)
		for id in si_lie:
			huo_lie.erase(id)
		yu.set_meta(MK_BAO_ZI_MU_WEI, wei_ji)
		if huo_lie.is_empty():
			yu.set_meta(MK_BAO_ZI_MU_ID, huo_lie)
			yu.set_meta(MK_BAO_ZI_JI_SHI, 0.0)
			return
	yu.set_meta(MK_BAO_ZI_MU_WEI, wei_ji)
	yu.set_meta(MK_BAO_ZI_MU_ID, huo_lie)
	yu.set_meta(MK_BAO_ZI_JI_SHI, ji)


static func _qing_bao_zi(yu) -> void:
	# 不清 MK_BAO_ZI_MU_WEI：死亡瞬间还要拿最后位置（批次 8 群体：按实例 id 存的位置字典）
	yu.set_meta(MK_BAO_ZI_MU_ID, [])
	yu.set_meta(MK_BAO_ZI_SHENG_YU, 0.0)
	yu.set_meta(MK_BAO_ZI_JI_SHI, 0.0)


static func _bao_zi_si_wang(yu, wei: Vector2) -> void:
	# 星传播散：把孢子吸死的位置追加进 meta 列表（云本体的结算在被动里）
	# 没装备这条被动就不留云：避免玩家只带「诅咒孢子」时白生成视觉节点
	if ZhangBen.dang_qian_bei_dong_ceng(&"xing_chuan_bo_san") <= 0:
		return
	var bei := ZhangBen.zhao_bei_dong(&"xing_chuan_bo_san")
	if bei == null:
		return
	var chi := maxf(0.1, bei.dang_zhi(&"chi_xu", 1))
	var jian := maxf(0.05, bei.dang_zhi(&"nei_bu_leng_que", 1))
	# 帮吃成长（2026-11-29）：孢子云半径按当前层读（1.5→1.875→2.25 身位）
	# 阶梯质变（2026-11-29 档3）：诅咒孢子满档时吸死爆出的云 ×1.5 大
	var yun_bei := 1.0
	var bao_neng := ZhangBen.zhao_zhu_dong(&"zu_zhou_bao_zi")
	if bao_neng != null:
		yun_bei = maxf(1.0, bao_neng.dang_zhi(&"yun_ban_bei",
				maxi(ZhangBen.dang_qian_zhu_dong_dang(&"zu_zhou_bao_zi"), 1)))
	var ban := maxf(0.0, bei.dang_zhi(&"ban_jing", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"xing_chuan_bo_san"), 1))) \
			* yun_bei * _shen_wei(yu)
	var yun_lie: Array = yu.get_meta(MK_YUN_LIE, [])
	# v2 星传播散（被动专属，TASK-032）：范围填充（2026-11-28）——孢子云不再随半径拉成一张大饼，
	# 改在云圈内撒多份原始大小的小孢子团（chi 秒淡出），云越大份数越多，单份封顶 225px；缺资源回退旧毒雾帧
	var sp: Node2D = TeXiaoKu.bo_ming(TeXiaoKu.bei_dong_key(&"xing_chuan_bo_san"),
			yu.get_parent(), wei, ban * 2.0, {"chi_xu": chi,
				"tian": &"san", "tian_kuan": ban * 2.0})
	if sp == null:
		var tu := TE_XIAO.DU_TE_XIAO.get_frame_texture(&"bao", 0)
		sp = Sprite2D.new()
		sp.name = "LanYuBaoZiYun"
		sp.texture = tu
		sp.global_position = wei
		sp.modulate = Color(0.55, 1.0, 0.55, 0.55)
		sp.z_index = 4
		if tu != null:
			sp.scale = Vector2.ONE * maxf(0.5, ban * 2.0 / float(maxi(tu.get_width(), 1)))
		var cai := CanvasItemMaterial.new()
		cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = cai
		yu.get_parent().add_child(sp)
	# 云自身也带兜底计时器：被动没装备/没来得及清时，视觉不会永久留场
	var ji_shi := Timer.new()
	ji_shi.wait_time = chi + YUN_TU_ZI_HUI_KUAN_XIAN
	ji_shi.one_shot = true
	ji_shi.autostart = true
	ji_shi.timeout.connect(sp.queue_free)
	sp.add_child(ji_shi)
	yun_lie.append({"wei": wei, "sheng_yu": chi, "ji_shi": jian, "tu": sp, "xin": true})
	yu.set_meta(MK_YUN_LIE, yun_lie)


# ---- 主动 3：等离子齐射 ----

static func _shi_fang_deng_li_zi(yu, neng: NengLi, dang: int) -> bool:
	# 沿朝向贯穿射线：先扫全场，没有命中就返回 false（空放不扣冷却）
	var fang: Vector2 = yu._miao_zhun_fang(yu._chao_xiang_fang())  # 脱手释放：方向 = 鱼 → 落点（E1）
	# 批次 3（2026-11-30）：射程乘全技能范围乘数（与 yu.miao_zhun_she_cheng 同口径）
	var chang: float = yu.fan_wei_xiu_zheng(
			neng.dang_zhi(&"ban_jing", dang) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(yu), 1.5)
	# 脱手落点（批次 E1，2026-11-27）：普通释放从鱼身起；脱手释放从落点往回半个射程起，射线正压在落点上
	var qi: Vector2 = yu._miao_zhun_qi_dian(fang, chang)
	var ban_kuan := SHE_XIAN_BAN_KUAN_SHEN_WEI * _shen_wei(yu)
	var shang := neng.dang_zhi(&"shu_zhi", dang)
	# 阶梯质变（2026-11-29 档2 起）：命中溅射电麻 25→40
	var jian_she := neng.dang_zhi(&"jian_she_dian", dang)
	var mu_lie := _she_xian_ming_zhong(yu, qi, fang, chang, ban_kuan)
	if mu_lie.is_empty():
		return false
	for node in mu_lie:
		var mu := node as Node2D
		if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")):
			continue
		# 无视减伤/反甲直扣；首领减半（机械船由自己的入口换 HP）
		if mu.has_method("shou_zhi_jie_shang"):
			mu.call("shou_zhi_jie_shang", shang * (0.5 if bool(mu.get("shi_boss")) else 1.0))
		# 阶梯质变（2026-11-29 档2 起）：被射线烫到的鱼额外吃溅射电麻
		if jian_she > 0.0 and mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", jian_she)
		# 帮吃（2026-11-28）：被射线烫到的普通鱼掉一块肉（3 秒免门槛整吞），吞得下的再朝嘴尖拖近 2 身位
		if yu._bang_chi_si_rou(mu) and yu._tun_de_xia(mu):
			yu._la_xiang_zui(mu, yu.zui_jian_dian(), DENG_LI_ZI_LA_SHEN_WEI * _shen_wei(yu))
	_she_xian_biao_yan(yu, qi, fang, chang, ban_kuan)
	# v2 等离子齐射（2026-11-28 范围填充）：起手电光不再随体长拉大，改从嘴尖起沿射线
	# 铺一串原始大小的小电光（单份宽 = 体长×1.6 封顶 225px），射线越长份数越多（封 10 份）
	var fx := TeXiaoKu.bo_ming(&"jn_deng_li_zi_qi_she", yu.get_parent(), qi,
			TeXiaoKu.ti_kuan(yu) * 1.6, {"chi_xu": 0.5,
				"tian": &"xian", "tian_kuan": chang, "tian_jiao": fang.angle()})
	if fx != null:
		fx.rotation = fang.angle()
	_ji_lu_gui_ji(yu, qi, fang, chang, ban_kuan)
	return true


static func _she_xian_ming_zhong(yu, qi: Vector2, fang: Vector2, chang: float, ban_kuan: float) -> Array:
	# 点到线段的矩形判定：前向投影在射程内 + 侧向偏移在射线半宽内
	var jie: Array = []
	var ce := Vector2(-fang.y, fang.x)
	for npc in _di_ren(yu):
		var cha: Vector2 = npc.global_position - qi
		var qian: float = cha.dot(fang)
		if qian < 0.0 or qian > chang:
			continue
		if absf(cha.dot(ce)) > ban_kuan:
			continue
		jie.append(npc)
	return jie


static func _geng_xin_deng_li_zi(yu, _neng: NengLi, delta: float) -> void:
	# 主动只负责极光路径的寿命；路径伤害结算在被动「极光轨迹」里
	var sheng := float(yu.get_meta(MK_GUI_JI_SHENG_YU, 0.0))
	if sheng <= 0.0:
		return
	sheng = maxf(0.0, sheng - delta)
	yu.set_meta(MK_GUI_JI_SHENG_YU, sheng)
	if sheng <= 0.0:
		_gui_ji_qing_li(yu)


static func _she_xian_biao_yan(yu, qi: Vector2, fang: Vector2, chang: float, ban_kuan: float) -> void:
	# 瞬发射线的亮光：Sprite2D 沿射线拉伸，0.25 秒淡出后自毁
	var sp := _zuo_she_xian_tu(yu, qi, fang, chang, ban_kuan, &"LanYuSheXianShan", 0.9, ban_kuan * 0.25)
	if sp == null:
		return
	var tw := sp.create_tween()
	tw.tween_property(sp, "modulate:a", 0.0, SHE_XIAN_SHAN_GUANG_MIAO)
	tw.tween_callback(sp.queue_free)


static func _ji_lu_gui_ji(yu, qi: Vector2, fang: Vector2, chang: float, she_xian_ban_kuan: float) -> void:
	# 极光轨迹：释放时把起点/终点/方向/半宽/结束时间写入 meta，并留一条路径视觉。
	# 这条路径本身是被动效果：没装备「极光轨迹」就不留、也不结算
	_gui_ji_qing_li(yu)
	var bei := ZhangBen.zhao_bei_dong(&"ji_guang_gui_ji")
	if bei == null:
		return
	var chi := maxf(0.1, bei.dang_zhi(&"chi_xu", 1))
	var jian := maxf(0.05, bei.dang_zhi(&"nei_bu_leng_que", 1))
	# 被动数据里的 ban_jing 是路径总宽（身位），模块取一半做线段判定的半宽
	var ban_kuan := maxf(0.05, bei.dang_zhi(&"ban_jing", 1) * _shen_wei(yu) * GUI_JI_BAN_KUAN_BEI)
	yu.set_meta(MK_GUI_JI_QI_DIAN, qi)
	yu.set_meta(MK_GUI_JI_ZHONG_DIAN, qi + fang * chang)
	yu.set_meta(MK_GUI_JI_FANG, fang)
	yu.set_meta(MK_GUI_JI_BAN_KUAN, ban_kuan)
	yu.set_meta(MK_GUI_JI_SHENG_YU, chi)
	yu.set_meta(MK_GUI_JI_JI_SHI, jian)
	# v2 极光轨迹：沿射线铺一条青绿极光光带，尺寸随体长，按射线方向旋转；缺资源静默（旧路径贴图照常）
	var fx := TeXiaoKu.bo_ming_yuan_su(&"ji_guang", yu.get_parent(), qi + fang * (chang * 0.5),
			TeXiaoKu.ti_kuan(yu) * 2.0, {"chi_xu": chi})
	if fx != null:
		fx.rotation = fang.angle()
	var sp := _zuo_she_xian_tu(yu, qi, fang, chang, ban_kuan, &"LanYuGuiJiGuang", 0.30)
	yu.set_meta(MK_GUI_JI_TU, sp)
	if sp != null:
		# 兜底计时器：玩家中途离场/脚本停止 tick 时，路径视觉也能自己消失
		var ji_shi := Timer.new()
		ji_shi.wait_time = chi + GUI_JI_TU_ZI_HUI_KUAN_XIAN
		ji_shi.one_shot = true
		ji_shi.autostart = true
		ji_shi.timeout.connect(sp.queue_free)
		sp.add_child(ji_shi)


static func _zuo_she_xian_tu(yu, qi: Vector2, fang: Vector2, chang: float, ban_kuan: float,
		ming: StringName, tou_ming: float, dou_dong: float = 0.0) -> Node2D:
	# 等离子光束程序生成（#15b，2026-11-27）：原先拿旧「电脉冲」一帧横向拉成光束，
	# 一拉伸就是糊成一片的旧图。现在用 Line2D 折线现画：外层青色光带 + 内层白芯，
	# 宽度跟判定半宽走（看到多宽就打多宽），dou_dong 控制折点横向抖动（闪光带电感、轨迹平滑）。
	if yu.get_parent() == null:
		return null
	var rong := Node2D.new()
	rong.name = ming
	rong.global_position = qi
	rong.rotation = fang.angle()
	rong.modulate = Color(1.0, 1.0, 1.0, tou_ming)
	rong.z_index = 6
	var cai := CanvasItemMaterial.new()
	cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# 固定种子：同一次射击的两层线共用同一组折点，光带和白芯才对得齐
	var sui := RandomNumberGenerator.new()
	sui.seed = 20261127
	var dian: PackedVector2Array = PackedVector2Array()
	var duan := maxi(2, int(chang / 40.0))
	for i in duan + 1:
		var pian: float = 0.0
		if i > 0 and i < duan and dou_dong > 0.0:
			pian = sui.randf_range(-dou_dong, dou_dong)
		dian.append(Vector2(chang * float(i) / float(duan), pian))
	for hou in [[ban_kuan * 2.0, Color(0.35, 0.95, 1.0, 0.40)], [ban_kuan * 0.6, Color(0.90, 1.0, 1.0, 1.0)]]:
		var xian := Line2D.new()
		xian.points = dian
		xian.width = hou[0]
		xian.default_color = hou[1]
		xian.begin_cap_mode = Line2D.LINE_CAP_ROUND
		xian.end_cap_mode = Line2D.LINE_CAP_ROUND
		xian.joint_mode = Line2D.LINE_JOINT_ROUND
		xian.material = cai
		rong.add_child(xian)
	yu.get_parent().add_child(rong)
	return rong


static func _geng_xin_gui_ji(yu, neng: NengLi, delta: float) -> void:
	# 极光轨迹：路径存续期内每 0.5 秒对线段附近 NPC 直扣 0.1 级
	if not yu.has_meta(MK_GUI_JI_SHENG_YU):
		return
	if float(yu.get_meta(MK_GUI_JI_SHENG_YU, 0.0)) <= 0.0:
		return
	var qi: Vector2 = yu.get_meta(MK_GUI_JI_QI_DIAN, yu.global_position)
	var zhong: Vector2 = yu.get_meta(MK_GUI_JI_ZHONG_DIAN, qi)
	var fang: Vector2 = yu.get_meta(MK_GUI_JI_FANG, Vector2.RIGHT)
	var ban_kuan := float(yu.get_meta(MK_GUI_JI_BAN_KUAN, 0.0))
	var chang := qi.distance_to(zhong)
	var ji_ge := maxf(0.05, neng.dang_zhi(&"nei_bu_leng_que", 1))
	var ji := float(yu.get_meta(MK_GUI_JI_JI_SHI, ji_ge)) - delta
	var shang := neng.dang_zhi(&"shu_zhi", 1)
	while ji <= 0.0:
		ji += ji_ge
		_gui_ji_shang(yu, qi, fang, chang, ban_kuan, shang)
	yu.set_meta(MK_GUI_JI_JI_SHI, ji)


static func _gui_ji_shang(yu, qi: Vector2, fang: Vector2, chang: float, ban_kuan: float, shang: float) -> void:
	# 与主动射线同一套线段判定：穿过路径的都要掉肉
	var ce := Vector2(-fang.y, fang.x)
	for npc in _di_ren(yu):
		var cha: Vector2 = npc.global_position - qi
		var qian: float = cha.dot(fang)
		if qian < 0.0 or qian > chang:
			continue
		if absf(cha.dot(ce)) > ban_kuan:
			continue
		# 契约：无视防御的直伤对首领减半；机械船由自己的入口换 HP
		if npc.has_method("shou_zhi_jie_shang"):
			npc.call("shou_zhi_jie_shang", shang * (0.5 if bool(npc.get("shi_boss")) else 1.0))


static func _gui_ji_qing_li(yu) -> void:
	# 路径到期/重放/换形态：视觉节点与计时一并清理
	if yu.has_meta(MK_GUI_JI_TU):
		var tu = yu.get_meta(MK_GUI_JI_TU)
		if is_instance_valid(tu):
			tu.queue_free()
		yu.remove_meta(MK_GUI_JI_TU)
	yu.set_meta(MK_GUI_JI_SHENG_YU, 0.0)
	yu.set_meta(MK_GUI_JI_JI_SHI, 0.0)


# ---- 被动 2：星传播散 ----

static func _geng_xin_yun(yu, neng: NengLi, delta: float) -> void:
	# 孢子云：每朵云独立计时，存续期内每 0.5 秒给半径内 NPC 叠毒晕
	var yun_lie: Array = yu.get_meta(MK_YUN_LIE, [])
	if yun_lie.is_empty():
		return
	# 帮吃成长（2026-11-29）：云半径与生成侧同源，都按当前层读
	var ban := neng.dang_zhi(&"ban_jing", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"xing_chuan_bo_san"), 1)) * _shen_wei(yu)
	var du := neng.dang_zhi(&"shu_zhi", 1)
	var ji_ge := maxf(0.05, neng.dang_zhi(&"nei_bu_leng_que", 1))
	var xin_lie: Array = []
	for yun_bi in yun_lie:
		var yun: Dictionary = yun_bi
		if bool(yun.get("xin", false)):
			# 刚生成的云：本帧只登记不算时间——主动先 tick、被动后 tick，
			# 同一帧扣两次会让「持续 4 秒」变短
			yun["xin"] = false
			xin_lie.append(yun)
			continue
		yun["sheng_yu"] = float(yun.get("sheng_yu", 0.0)) - delta
		if float(yun["sheng_yu"]) <= 0.0:
			var tu = yun.get("tu")
			if is_instance_valid(tu):
				tu.queue_free()
			continue  # 到期移除
		yun["ji_shi"] = float(yun.get("ji_shi", ji_ge)) - delta
		while float(yun["ji_shi"]) <= 0.0:
			yun["ji_shi"] = float(yun["ji_shi"]) + ji_ge
			_yun_du(yu, yun["wei"], ban, du)
		xin_lie.append(yun)
	yu.set_meta(MK_YUN_LIE, xin_lie)


static func _yun_du(yu, wei: Vector2, ban: float, du: float) -> void:
	for npc in _di_ren(yu):
		if wei.distance_to(npc.global_position) <= ban and npc.has_method("jia_du_yun"):
			npc.call("jia_du_yun", du)
	# 帮吃（2026-11-28）：孢子云每跳从云里的普通鱼身上撕一块肉（3 秒免门槛整吞），
	# 吞得下的再朝嘴尖拖近 1 身位——云不再是「等它吸到 0.5 才触发」的纯伤害圈
	for npc in _di_ren(yu):
		if wei.distance_to(npc.global_position) > ban:
			continue
		if yu._bang_chi_si_rou(npc) and yu._tun_de_xia(npc):
			yu._la_xiang_zui(npc, yu.zui_jian_dian(), _shen_wei(yu))
