extends Node2D
# 冒烟测试：饵料鱼玩家可吃改造（2026-11-27）
# 背景：饵料鱼原是纯 Node2D 背景食物（只有 NPC 能吃），玩家看着像鱼却吃不到、无红圈——"假 NPC"
# 改造：ErLiaoYu → KeChiWu 子类（layer 4 + HongGuang 红圈），玩家 RouQu 靠近即吃
# 1) 契约：ke_chi/layer4/红光层齐全
# 2) 玩家吃区扫到 → 吃掉 + 经验/饥饿入账 + 自毁
# 3) NPC 距离路径不回归：bei_chi(npc) → 隐藏等级直接成长
# 纪律：退出码是唯一门禁语言

var passed := 0
var failed := 0


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _ready() -> void:
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(ZhangBen.MO_REN_XING_TAI)
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	add_child(yu)
	for i in 5:
		await get_tree().process_frame

	# ---- 用例 1：可食物契约（放远处：玩家每帧自动进食，放身边当场就被吃掉）----
	var er: ErLiaoYu = load("res://scripts/er_liao_yu.gd").new()
	er.position = yu.position + Vector2(800.0, 0.0)
	add_child(er)
	for i in 6:
		await get_tree().process_frame  # 等物理同步：Area2D 重叠要一帧才生效
	_dui(er is KeChiWu and er.ke_chi, "饵料鱼是 KeChiWu 且 ke_chi=true")
	_dui(er.collision_layer == 4, "饵料鱼在可食层 layer 4（玩家 RouQu mask=4）")
	_dui(er.get_node_or_null("HongGuang") != null, "饵料鱼有红光层（靠近自动亮红圈）")

	# ---- 用例 2：玩家吃掉（挪进吃区，等玩家自动进食）----
	var qian_jy := ZhangBen.jing_yan
	var qian_ji_e := ZhangBen.ji_e
	er.position = yu.position
	for i in 6:
		await get_tree().process_frame
		if not is_instance_valid(er) or er.bei_chi_le:
			break
	_dui(not is_instance_valid(er) or er.bei_chi_le, "玩家吃区自动进食：饵料鱼 bei_chi 退场")
	_dui(ZhangBen.jing_yan - qian_jy == 2, "玩家吃到饵料鱼经验 +2（实测 +%d）" % (ZhangBen.jing_yan - qian_jy))
	_dui(ZhangBen.ji_e > qian_ji_e, "玩家吃到饥饿回复（+6）")

	# ---- 用例 3：NPC 距离路径不回归 ----
	var er2: ErLiaoYu = load("res://scripts/er_liao_yu.gd").new()
	er2.position = yu.position + Vector2(800.0, 0.0)  # 远离玩家：别被自动进食抢掉
	add_child(er2)
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	add_child(npc)
	for i in 5:
		await get_tree().process_frame
	var deng_qian := npc.deng_ji_nei
	var yu_liang_qian: float = npc._deng_ji_yu_liang
	er2.bei_chi(npc)  # NPC 追到嘴边的整吞调用（yu_npc.gd:521 同款）
	await get_tree().process_frame
	_dui(not is_instance_valid(er2), "NPC 吃饵料鱼：退场释放")
	_dui(absf(npc._deng_ji_yu_liang - yu_liang_qian - 0.2) < 0.001,
			"NPC 距离路径保留：吃饵料 +0.2 级入余量池（实测 +%.2f）" % (npc._deng_ji_yu_liang - yu_liang_qian))

	print("Results: %d passed, %d failed" % [passed, failed])
	# 掐断的流要墙钟时间才被音频线程释放引用（与 ce_panding 收卷同一道手续）
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	var jie_guo := 1 if failed > 0 else 0
	get_tree().create_timer(0.3).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
