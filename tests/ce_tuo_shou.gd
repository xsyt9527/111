extends Node2D
# 冒烟测试（2026-11-27 批次）：位移修复 + 太岁割肉脱手投掷
# 1) RouKuai.chu_su 投掷初速度：肉定向前飞一段后刹停（脱手投掷物理）
# 2) 普通掉落肉回归：chu_su 为零仍随机漂移（不吃掉旧掉肉手感）
# 3) 极速突进假位移修复：站桩（无摇杆）挂极速 buff，窗口内玩家沿当前朝向前进
# 4) 太岁割肉脱手：割肉撒出的诱饵肉带投掷初速度，方向与施放朝向一致
# 纪律：不入树实例用完 free()；退出码是唯一门禁语言

var passed := 0
var failed := 0


func _ready() -> void:
	# 批次61：皮肤序列条接线后，穿皮肤的存档会真换贴图，体型归一化因子随皮肤
	# 内容宽变化 → 投掷初速度这类精确数值断言会飘。本冒烟按默认外观口径跑：
	# 进门固定回默认皮肤（皮肤专属行为由 ce_shang_dian_kuo_pin_chang_jing 专测）
	CunDang.dang_qian_pi_fu = &""
	await _pao()
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _pao() -> void:
	# ---- 用例 1：投掷肉定向飞行 + 刹停 ----
	# 计时用节点内累计的 yi_cun_huo（仿真秒）：headless 帧率不等于 1/60，帧数计时会失真
	var tou: RouKuai = load("res://scenes/RouKuai.tscn").instantiate()
	tou.chu_su = Vector2(170.0, 0.0)
	add_child(tou)
	var qi_x := tou.position.x
	while tou.yi_cun_huo < 1.5:  # 前 1.5 仿真秒：飞行主段
		await get_tree().process_frame
	var fei_xing_ju := tou.position.x - qi_x
	_dui(fei_xing_ju > 150.0, "投掷肉 1.5 仿真秒前飞超过 150px（实测 %.0f）" % fei_xing_ju)
	_dui(tou.piao_su.x < 130.0, "投掷肉水阻生效：1.5 秒后水平速度已衰减（实测 %.0f）" % tou.piao_su.x)
	while tou.yi_cun_huo < 7.0 and absf(tou.piao_su.x) > 1.0:  # 必须刹停（只剩悬浮微漂）
		await get_tree().process_frame
	_dui(absf(tou.piao_su.x) < 1.0, "投掷肉最终刹停：水平速度归零（实测 %.1f @ %.1fs）"
			% [tou.piao_su.x, tou.yi_cun_huo])
	tou.queue_free()
	await get_tree().process_frame

	# ---- 用例 2：普通掉落肉保持随机漂移 ----
	var pu: RouKuai = load("res://scenes/RouKuai.tscn").instantiate()
	add_child(pu)
	_dui(pu.chu_su == Vector2.ZERO and pu.piao_su != Vector2.ZERO,
			"普通掉落肉：chu_su 为零时 _ready 仍给随机漂速")
	pu.queue_free()
	await get_tree().process_frame

	# ---- 用例 3：极速突进站桩位移修复 ----
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(400.0, 400.0)
	yu.zi_dong_yao_ji = false
	add_child(yu)
	await get_tree().physics_frame
	# 基线：不挂 buff、无摇杆 → 不游（防止地图/游动目标点干扰判断）
	var ji_x := yu.position.x
	for i in 30:
		await get_tree().process_frame
	_dui(absf(yu.position.x - ji_x) < 5.0, "无 buff 站桩：玩家不游动（基线）")
	# 挂极速 buff（模拟释放后的状态），摇杆保持零输入；窗口结束前累计位移
	yu._su_du_bei_lv = 2.0
	yu._su_du_sheng_yu = 0.8
	yu.dang_qian_su_du = 0.0
	yu.dang_qian_jiao = 0.0  # 朝右
	var tu_x := yu.position.x
	var an_quan := 0
	while yu._su_du_sheng_yu > 0.0 and an_quan < 1200:  # 整个突进窗口（仿真时间驱动）
		await get_tree().process_frame
		an_quan += 1
	var tu_ju := yu.position.x - tu_x
	_dui(tu_ju > 60.0, "极速突进站桩：松摇杆仍沿朝向前进超过 60px（实测 %.0f）" % tu_ju)
	yu.queue_free()
	await get_tree().process_frame

	# ---- 用例 4：太岁割肉脱手投掷 ----
	var yu2: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu2.position = Vector2(900.0, 400.0)
	yu2.zi_dong_yao_ji = false
	add_child(yu2)
	await get_tree().physics_frame
	var qian_shu := get_tree().get_nodes_in_group("rou_kuai").size()
	var n_ge: NengLi = NengLi.new()
	n_ge.bian_hao = &"tai_sui_ge_rou"
	n_ge.zui_da_dang = 1
	n_ge.shu_zhi = 1.0
	n_ge.fu_shu_zhi = 6.0
	n_ge.ban_jing = 60.0
	yu2.dang_qian_jiao = 0.0  # 朝右割
	ZhangBen.dang_qian_ti_xing = 5.0  # 割肉入口校验：体型充足才可割
	var fang_chu: bool = yu2._shi_fang_tai_sui_ge_rou(n_ge, 1)
	_dui(fang_chu, "太岁割肉：体型充足时可割")
	if Engine.is_in_physics_frame():
		await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var rou_lie := get_tree().get_nodes_in_group("rou_kuai")
	_dui(rou_lie.size() == qian_shu + 1, "太岁割肉：撒出一块诱饵肉（%d→%d）" % [qian_shu, rou_lie.size()])
	if rou_lie.size() > qian_shu:
		var xin_rou := rou_lie[rou_lie.size() - 1] as RouKuai
		_dui(xin_rou.chu_su.x > 100.0 and absf(xin_rou.chu_su.y) < 1.0,
				"诱饵肉带朝右投掷初速度（chu_su=%s）" % str(xin_rou.chu_su))
		_dui(xin_rou.fu_rou_you_er_sheng_yu >= 1.0, "诱饵肉保留引诱窗口（腐肉诱饵语义不回退）")
		xin_rou.queue_free()
	yu2.queue_free()
	await get_tree().process_frame
