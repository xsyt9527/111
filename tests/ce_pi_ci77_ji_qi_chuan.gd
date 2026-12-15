extends Node2D
# 批次 77（2026-12-09）玩家实测两条机械船反馈验收：
#   A 机械船不躲玩家：出招后的拉开窗口整体删除（旧 LA_KAI_SHI_CHANG=6 秒走到
#     YOU_ZOU_JU_LI=620，玩家视角「打它它就跑」）——出招后/贴脸逼近都保持原巡航
#     身位（±300 侧偏 + 480 悬浮）继续接敌，间距全程不超巡航口径（不出现 620 拉开）
#   B 打机械船镜头只由玩家体型决定：决战取景 zoom 旧口径把船体直径/玩家与船的
#     实时分离距离算进需求——玩家贴近船、船一游走，zoom 目标每帧泵动（视角奇怪改变）。
#     改为 1/_shi_jiao_bei（与探索同源）：船摆极值位、咬船前后、参考体型全程恒定，
#     批次 87：镜头恒玩家居中（中点取景退役）
# 运行：Godot --headless --path . res://tests/ce_pi_ci77_ji_qi_chuan_chang_jing.tscn --quit-after 12000
# 纪律：禁用裸 assert()；玩家临时档用 CunDang.lu_jing 隔离（批次 71A 口径），收卷还原真档；
#       行为断言断「链路走完」；不入树节点 quit 前 free()

var passed := 0
var failed := 0


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确
	await _pao()
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _xiang_deng(shu: float, qi_wang: float) -> bool:
	return absf(shu - qi_wang) < 0.02


func _pao() -> void:
	print("pi_ci77：机械船两条实测反馈——不躲玩家 + 镜头只由玩家体型决定")
	await _zu_a_chuan_bu_duo()
	await _zu_b_jing_tou()
	print("pi_ci77_ji_qi_chuan_wan_bi")


# ================= A：机械船不躲玩家 =================

func _zu_a_chuan_bu_duo() -> void:
	print("A：机械船不躲玩家——出招后/贴脸都保持巡航身位，不再拉开到 620")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 8
	ZhangBen.dang_qian_ti_xing = 5.0
	var yu_wan: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu_wan.position = Vector2(600.0, 1000.0)  # 放低：悬浮目标 y=520 不撞 90 下限（夹具不被 clamp 干扰）
	yu_wan.zi_dong_yao_ji = false
	yu_wan.wudi = true
	add_child(yu_wan)
	await get_tree().physics_frame
	yu_wan.scale = yu_wan._ti_xing_vector()
	var chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	chuan.chuan_xing = 0
	chuan.process_mode = Node.PROCESS_MODE_DISABLED  # AI 时钟停走：位置全靠手动喂 delta，时序无关
	add_child(chuan)
	chuan.wan_jia = yu_wan  # _process 跟随需要玩家引用（真实局由 Main 注入，测试手动同口径）
	_dui(is_instance_valid(chuan) and not chuan.si_le, "A1 夹具：机械船在场且未沉")
	# 摆到巡航身位：侧偏 +300 / 悬浮 480（批次 20 常态口径），模拟「刚出完一招」的状态
	chuan.position = yu_wan.position + Vector2(JiQiChuan.CHANG_TAI_CE_PIAN, -JiQiChuan.XUAN_FU_GAO_DU)
	chuan._ji_lu_chu_zhao(JiQiChuan.ZHAO_ZHA_DAN)  # 旧口径在此 arm 6 秒拉开窗口（打完就走）
	var zui_da_ju := 0.0
	var wei_chi := true
	for i in 60:  # 6 秒模拟（0.1 × 60）= 旧拉开窗口整段
		chuan._process(0.1)
		var ju: float = absf(chuan.global_position.x - yu_wan.global_position.x)
		zui_da_ju = maxf(zui_da_ju, ju)
		if ju > JiQiChuan.CHANG_TAI_CE_PIAN + 25.0:
			wei_chi = false
	_dui(wei_chi, "A2 出招后 6 秒：横向间距全程 ≤ 巡航侧偏+25（旧口径会走到 620）")
	_dui(zui_da_ju <= JiQiChuan.CHANG_TAI_CE_PIAN + 25.0,
			"A3 数值记录：最大间距 %.0f ≤ %.0f（拉开已删，不出现远离玩家的系统性分量）"
			% [zui_da_ju, JiQiChuan.CHANG_TAI_CE_PIAN + 25.0])
	# 贴脸逼近：玩家怼到船侧面（间距 150 < 巡航 300），再喂 3 秒——船最多漂回巡航身位，绝不拉到 620
	chuan.position = yu_wan.position + Vector2(150.0, -JiQiChuan.XUAN_FU_GAO_DU)
	var tie_zui_da := 0.0
	var tie_wei_chi := true
	for i in 30:  # 3 秒模拟
		chuan._process(0.1)
		var ju2: float = absf(chuan.global_position.x - yu_wan.global_position.x)
		tie_zui_da = maxf(tie_zui_da, ju2)
		if ju2 > JiQiChuan.CHANG_TAI_CE_PIAN + 25.0:
			tie_wei_chi = false
	_dui(tie_wei_chi, "A4 贴脸逼近 3 秒：间距全程 ≤ 巡航侧偏+25（最多 %.0f，绝不 620）" % tie_zui_da)
	# 悬浮口径不变：高度吊在玩家上方 480（批次 20/22 巡航规格原样保留）
	var xuan_fu: float = absf(chuan.global_position.y - (yu_wan.global_position.y - JiQiChuan.XUAN_FU_GAO_DU))
	_dui(xuan_fu < 2.0, "A5 悬浮口径不变：高度仍吊玩家上方 260（批次 87 进可咬圈；偏差 %.1f）" % xuan_fu)
	# 源码钉死：拉开窗口/拉开身位常量与剩余秒变量整体移除
	var yuan_ma := FileAccess.get_file_as_string("res://scripts/ji_qi_chuan.gd")
	_dui(not yuan_ma.contains("const LA_KAI_SHI_CHANG")
			and not yuan_ma.contains("const YOU_ZOU_JU_LI")
			and not yuan_ma.contains("_la_kai_sheng_yu"),
			"A6 源码钉死：拉开窗口常量/身位常量/剩余秒变量已整体移除（不躲玩家）")
	chuan.free()
	yu_wan.free()
	ZhangBen.chong_zhi()


# ================= B：打机械船镜头只由玩家体型决定 =================

func _zu_b_jing_tou() -> void:
	print("B：打机械船镜头只由玩家体型决定——咬船/船游走前后 zoom 恒定，不切对焦目标")
	# 玩家临时档隔离（批次 71A 口径）：记真档路径，切临时档跑真局，收卷还原
	var zhen_lu_jing: String = CunDang.lu_jing
	CunDang.lu_jing = "user://ce_pi_ci77_linshi_cundang.json"
	if FileAccess.file_exists(CunDang.lu_jing):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CunDang.lu_jing))
	CunDang.zai_ru()
	CunDang.sheng_li_ci_shu = 1  # 跳首局教学：教学时间轴会暂停整棵树，真局必须可跑
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60  # 防吞鱼/升级弹窗暂停整树（pi_ci75 Z 段同口径）
	CunDang.qing_chu_zhong_tu()
	var zhu_chang: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	# 预置"已进化"：≥6 级进局会弹进化三选一并暂停整树，测试需要局能自动跑
	ZhangBen.dang_qian_jin_hua = JinHuaKu.zhao(JinHuaKu.quan_bu()[0].bian_hao)
	add_child(zhu_chang)
	await get_tree().create_timer(1.2).timeout
	var zhu_yu: Yu = zhu_chang.get("yu")
	var zhu_jing: Camera2D = zhu_chang.get("camera")
	_dui(zhu_yu != null and is_instance_valid(zhu_yu) and zhu_jing != null,
			"B1 夹具：真局玩家与相机在场（Main.tscn 实跑）")
	if zhu_yu == null or zhu_jing == null:
		zhu_chang.queue_free()
		await get_tree().process_frame
		get_tree().paused = false
		CunDang.lu_jing = zhen_lu_jing
		CunDang.zai_ru()
		ZhangBen.chong_zhi()
		return
	zhu_yu.zi_dong_yao_ji = false
	zhu_yu._fu_chong_li_chang = true
	await get_tree().create_timer(2.0).timeout
	var ti_xing_bei: float = float(zhu_chang.call("_shi_jiao_bei"))
	var qi_wang_zoom: float = 1.0 / maxf(0.001, ti_xing_bei)
	# 批次 89：船在场时战斗取景 ×2 拉远（zoom = 1/(体型倍率×2)），仍恒定不随船位/距离呼吸
	var zhan_dou_zoom: float = 1.0 / maxf(0.001, ti_xing_bei * 2.0)
	_dui(absf(zhu_jing.zoom.x - qi_wang_zoom) < 0.02,
			"B2 探索基线：zoom %.3f = 1/体型倍率 %.3f（与探索同源）" % [zhu_jing.zoom.x, qi_wang_zoom])
	# 注入机械船：直接挂 Main（真实降临同款结构），AI 钉住（位置由测试手动摆，时序无关）
	var chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	chuan.chuan_xing = 0
	chuan.wan_jia = zhu_yu
	chuan.position = zhu_yu.global_position + Vector2(0.0, -380.0)
	chuan.process_mode = Node.PROCESS_MODE_DISABLED
	zhu_chang.add_child(chuan)
	zhu_chang.set("ji_qi_chuan", chuan)
	await get_tree().create_timer(2.0).timeout
	_dui(absf(zhu_jing.zoom.x - zhan_dou_zoom) < 0.02,
			"B3 船战取景激活：zoom %.3f = 玩家口径×2 拉远（批次 89 战斗取景；不按船体/距离变化）" % zhu_jing.zoom.x)
	# 船游走极值泵动检查：拉开极值/贴脸/正上方——旧口径 zoom 随分离距离每帧变化，新口径恒定
	var ji_zhi := [Vector2(620.0, -480.0), Vector2(-620.0, -480.0), Vector2(60.0, -60.0), Vector2(0.0, -480.0)]
	var beng_dong := false
	for pian: Vector2 in ji_zhi:
		chuan.position = zhu_yu.global_position + pian
		await get_tree().create_timer(0.6).timeout
		if absf(zhu_jing.zoom.x - zhan_dou_zoom) >= 0.02:
			beng_dong = true
	_dui(not beng_dong, "B4 船摆 4 个游走极值位：zoom 全程恒定 = 战斗口径×2（不随船呼吸式缩放）")
	# 咬船：船摆到玩家咬击区可及位，走真实手动咬击入口——链路走完即 PASS。
	# 咬击窗口短促开启船体物理（PROCESS_MODE_DISABLED 下 Area2D 不进重叠对账，
	# yao_qu.get_overlapping_areas() 拿不到船）；船 AI 出招要 1 秒，0.13 秒窗口内无副作用。
	chuan.position = zhu_yu.global_position + Vector2(150.0, 0.0)
	chuan._you_zou_fang = -1.0  # 批次 87：钉住换边方向——船 AI 朝玩家侧收，防随机外漂出小体型咬圈（scale 0.42 时咬圈仅 36）
	chuan.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 8:
		# 批次 89：逐帧钉回船位（悬浮 y 每帧吸附到玩家上方 260，x 钉在侧近位）——
		# 保证「最近可咬目标」确定性是船（随机游近的小鱼在恐惧机制下会主动远离玩家）
		chuan.position = zhu_yu.global_position + Vector2(60.0, 0.0)
		await get_tree().physics_frame
	var xue_qian: float = chuan.xue
	var ti_qian: float = float(ZhangBen.dang_qian_ti_xing)
	# 批次 89：清掉玩家近旁的竞争目标（真局随机鱼会抢「最近可咬」导致咬中鱼不咬船）
	for mu in get_tree().get_nodes_in_group(&"yu_npc"):
		if mu is Node2D and mu.global_position.distance_to(zhu_yu.global_position) < 600.0:
			mu.queue_free()
	await get_tree().physics_frame
	var yao_zhong: bool = bool(zhu_yu._chang_shi_yao_ji(true))
	chuan.process_mode = Node.PROCESS_MODE_DISABLED
	chuan.position = zhu_yu.global_position + Vector2(150.0, 0.0)
	_dui(yao_zhong and chuan.xue < xue_qian,
			"B5 咬船链路走完：真实咬击入口命中且船掉血（%.0f → %.0f）" % [xue_qian, chuan.xue])
	await get_tree().create_timer(1.5).timeout
	_dui(_xiang_deng(float(ZhangBen.dang_qian_ti_xing), ti_qian),
			"B6 参考体型不变：咬船前后账本体型 %.1f 未被船污染" % float(ZhangBen.dang_qian_ti_xing))
	_dui(absf(zhu_jing.zoom.x - zhan_dou_zoom) < 0.02,
			"B7 咬船后 zoom 恒定：%.3f 与咬前同值（批次 89 战斗取景 ×2 恒定）" % zhu_jing.zoom.x)
	var dui_jiao: float = zhu_jing.global_position.distance_to(zhu_yu.global_position)
	_dui(dui_jiao < 60.0, "B8 批次 87：镜头恒玩家居中（中点取景已退役，不再偏向船侧；偏差 %.0fpx）" % dui_jiao)
	# zoom 只由玩家体型决定：体型顶格 → zoom 跟着探索口径走；还原后回到体型口径
	ZhangBen.dang_qian_ti_xing = 100.0
	await get_tree().create_timer(2.0).timeout
	var zhan_ding: float = 1.0 / maxf(0.001, float(zhu_chang.call("_shi_jiao_bei")) * 2.0)
	_dui(absf(zhu_jing.zoom.x - zhan_ding) < 0.02,
			"B9 体型口径联动：体型 100 → 战斗取景 zoom %.3f = 体型口径×2 拉远（批次 89 同源）" % zhu_jing.zoom.x)
	ZhangBen.dang_qian_ti_xing = 1.0
	await get_tree().create_timer(2.0).timeout
	var zhan_huan: float = 1.0 / maxf(0.001, float(zhu_chang.call("_shi_jiao_bei")) * 2.0)
	_dui(absf(zhu_jing.zoom.x - zhan_huan) < 0.02,
			"B10 体型还原：zoom %.3f 回到战斗口径（全程无船体/距离污染）" % zhu_jing.zoom.x)
	# 收卷：摘船引用再销毁真局，还原真档路径重读盘（临时档用完即弃，真档不落笔）
	zhu_chang.set("ji_qi_chuan", null)
	zhu_chang.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	CunDang.lu_jing = zhen_lu_jing
	CunDang.zai_ru()
	ZhangBen.chong_zhi()
	var ban_shou := get_node("/root/RenWuBan")
	ban_shou.ren_wu_zu.clear()
	ban_shou.zai_chang.clear()
	ban_shou.zai_chang_jie_dian.clear()
	ban_shou.qi_yong = false
	ban_shou.shi_dong = false
