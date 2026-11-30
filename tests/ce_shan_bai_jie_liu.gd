extends Node2D
# 闪白节流（2026-11-29）：技能期间第一次吃到才闪白，普通吞食照旧
#   A 放电窗口：窗口内第一次技能吞播白芯爆发，第二次不播；再次施放（重置）后又播
#   B 极速窗口：冲刺贴身吞第一条播爆发，第二条不播
#   C 普通吞食照旧：普通嘴圈吞从不播爆发；也不消费/重置节流标志
#   D 重置口：shan_bai_chong_zhi 公开重置生效；鬼火引路段开启接线（源码断言）
# 运行：Godot --headless --path . res://tests/ce_shan_bai_jie_liu_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const YE_DENG_YUAN := "res://scripts/zhuan_shu_ku/ye_deng_long_yu.gd"

var passed := 0
var failed := 0


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关饥饿时钟：断言精确体型
	await _pao()
	# 掐断的流要墙钟时间才被音频线程释放引用——直接 quit 会偶发报「resources still in use」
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


func _zao_yu(tixing_zhi: float, wei: Vector2) -> YuNpc:
	# 定住的靶鱼：关 AI、不游走，先定住再进树（同 ce_chi_huo_da_zhao._zao_yu）
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.position = wei
	add_child(npc)
	npc.tixing = tixing_zhi
	npc._ying_she_ti_xing()
	return npc


func _mei_le(npc) -> bool:
	return npc == null or not is_instance_valid(npc) or bool(npc.si_le)


func _xin_yu(ti_xing: float = 5.0) -> Yu:
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 5
	ZhangBen.dang_qian_ti_xing = ti_xing
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(600.0, 400.0)
	yu.zi_dong_yao_ji = false
	yu.wudi = true  # 靶鱼压在身上：免疫接触伤，只测吞
	add_child(yu)
	await get_tree().physics_frame
	yu.scale = yu._ti_xing_vector()
	return yu


func _you_te_xiao(jian: StringName) -> bool:
	for m in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		if m.has_meta(&"texiao_key") and StringName(String(m.get_meta(&"texiao_key"))) == jian:
			return true
	return false


func _qing_te_xiao() -> void:
	# 清掉场上的像素特效：让「播没播新爆发」可判（_qing_chang 只清 NPC/肉块）
	for m in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		m.queue_free()
	await get_tree().process_frame


func _qing_chang() -> void:
	for n in get_tree().get_nodes_in_group("yu_npc"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("rou_kuai"):
		n.queue_free()
	await get_tree().process_frame
	await _qing_te_xiao()


func _pao() -> void:
	# ---- A：放电窗口节流 ----
	await _qing_chang()
	var yu: Yu = await _xin_yu(3.0)
	var dian: NengLi = load("res://data/nengli/fang_dian_ma_bi.tres")
	ZhangBen.xuan_neng_li(dian)
	_dui(not yu._shan_bai_yi_yong, "开局基线：节流标志未用")
	var di_1 := _zao_yu(20.0, yu.position)  # 比玩家大得多：只有电软窗口吞得动
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(yu.shi_fang_zhu_dong(dian), "放电麻痹释放成功（技能激活=重置）")
	_dui(not yu._shan_bai_yi_yong, "放电施放后：节流标志重置为未用")
	await get_tree().physics_frame
	await get_tree().physics_frame  # 等嘴圈重叠表刷新
	yu._chi_zui_bian()
	_dui(_mei_le(di_1), "放电窗口里：被电软的大鱼进嘴圈直接整吞")
	_dui(_you_te_xiao(&"tun_shi_bao_fa"), "窗口内第一次技能吞：嘴尖播吞食爆发（闪白）")
	_dui(yu._shan_bai_yi_yong, "第一次技能吞后：节流标志置为已用")
	await _qing_te_xiao()
	ZhangBen.dang_qian_ti_xing = 3.0  # 第一条吞完体型暴涨：压回去保证第二条仍走免门槛路径
	var di_2 := _zao_yu(20.0, yu.position)
	di_2._yun_xuan_ji_shi = 2.0  # 还在失控（电软状态延续）
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(di_2), "窗口内第二次技能吞：照常整吞（收益不打折）")
	_dui(not _you_te_xiao(&"tun_shi_bao_fa"), "窗口内第二次技能吞：不再播白芯爆发（节流生效）")
	_dui(yu._shan_bai_yi_yong, "节流标志保持已用")
	await _qing_te_xiao()
	yu._fang_dian_tun_chuang = 0.0  # 掐掉旧窗口：2 秒窗口跨上百帧，兜底扫描会抢在手动施放前把鱼吞掉
	ZhangBen.dang_qian_ti_xing = 3.0
	var di_3 := _zao_yu(20.0, yu.position)
	di_3._yun_xuan_ji_shi = 2.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._shi_fang_fang_dian(dian, 1)  # 直调施放函数本体：shi_fang_zhu_dong 会被冷却挡住（测的是激活重置，不是冷却）
	_dui(true, "再次放电（技能再次激活：直调 _shi_fang_fang_dian）")
	_dui(not yu._shan_bai_yi_yong, "再次激活：节流标志重置为未用")
	yu._chi_zui_bian()
	_dui(_mei_le(di_3), "新窗口第一条：照常整吞")
	_dui(yu._shan_bai_yi_yong, "新窗口吞后标志已用（走了技能吞路径）")
	_dui(_you_te_xiao(&"tun_shi_bao_fa"), "新窗口第一次技能吞：白芯爆发重新出现")
	yu.queue_free()
	await get_tree().process_frame

	# ---- B：极速窗口节流 ----
	await _qing_chang()
	yu = await _xin_yu(4.0)
	var ji: NengLi = load("res://data/nengli/ji_su_tu_jin.tres")
	ZhangBen.xuan_neng_li(ji)
	_dui(yu.shi_fang_zhu_dong(ji), "极速突进释放成功")
	_dui(not yu._shan_bai_yi_yong, "极速施放后：节流标志重置为未用")
	var ji_1 := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 0.4, 0.0))
	await get_tree().physics_frame
	yu._ji_su_tie_shen_tun()
	_dui(_mei_le(ji_1), "极速途中：贴身擦过的小鱼直接吞")
	_dui(_you_te_xiao(&"tun_shi_bao_fa"), "冲刺窗口第一次技能吞：播白芯爆发")
	await _qing_te_xiao()
	ZhangBen.dang_qian_ti_xing = 4.0
	var ji_2 := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 0.4, 0.0))
	await get_tree().physics_frame
	yu._ji_su_tie_shen_tun()
	_dui(_mei_le(ji_2), "冲刺窗口第二次技能吞：照常吞")
	_dui(not _you_te_xiao(&"tun_shi_bao_fa"), "冲刺窗口第二次技能吞：不再闪白（节流生效）")
	yu.queue_free()
	await get_tree().process_frame

	# ---- C：普通吞食照旧 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var pu := _zao_yu(2.0, yu.position)  # 够门槛：走普通嘴圈吞
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._shan_bai_yi_yong = true  # 预置「已用」：普通吞不应消费也不应重置它
	yu._chi_zui_bian()
	_dui(_mei_le(pu), "普通吞食基线：够门槛的鱼进嘴圈照常吞")
	_dui(not _you_te_xiao(&"tun_shi_bao_fa"), "普通吞食：从不播吞食爆发（照旧）")
	_dui(yu._shan_bai_yi_yong, "普通吞食不碰节流标志（保持已用）")
	yu.queue_free()
	await get_tree().process_frame

	# ---- D：重置口与鬼火接线 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	yu._shan_bai_yi_yong = true
	yu.shan_bai_chong_zhi()
	_dui(not yu._shan_bai_yi_yong, "公开重置口 shan_bai_chong_zhi：已用 → 未用")
	var yuan := FileAccess.get_file_as_string(YE_DENG_YUAN)
	_dui(yuan.contains("shan_bai_chong_zhi"), "鬼火引路段开启接线：ye_deng_long_yu 调用重置口")
	yu.queue_free()
	await get_tree().process_frame

	# ---- 收卷 ----
	print("Results: %d passed, %d failed" % [passed, failed])
