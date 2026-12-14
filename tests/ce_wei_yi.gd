extends Node2D
# 位移本体自测（批次 C，2026-11-27 玩家反馈 #11 破空俯冲 / #20 流星跃；#22 鱼雷冲刺、神驹冲锋回归）
# 真实跑帧（不是手动 tick）：空场景里只放一个玩家，释放后松开摇杆等技能窗口走完，
# 量 global_position 的实际位移，对照「线速度 × 窗口时长 / 释放方向」，距离容差 10%。
# 不用练习场：那是活的 Main 地图，野鱼会撞停神驹、物理会把玩家挤偏，位移量不干净
# 运行：Godot --headless --path . res://tests/ce_wei_yi_chang_jing.tscn --quit-after 2400
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

const ZONG_YU := preload("res://scripts/zhuan_shu_ku/zong_yu.gd")  # 流星跃 / 神驹冲锋模块
const QI_DIAN := Vector2(1600.0, 1152.0)  # 各用例统一起步点（地图中部偏左，往右/左/上都冲不出界）

var passed := 0  # 通过计数（收卷用）
var failed := 0  # 失败计数（退出码依据）
var yu: Yu  # 玩家


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _zhao_fx(key: StringName) -> Node2D:
	# 场上最新一条、没在收场的 key 特效
	var zhao: Node2D = null
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if not is_instance_valid(jie) or jie.is_queued_for_deletion():
			continue
		if jie is PixelVfxNode and jie.stopping:
			continue
		if jie.get_meta(&"texiao_key", &"") == key:
			zhao = jie
	return zhao


func _qing_fx() -> void:
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if is_instance_valid(jie) and not jie.is_queued_for_deletion() and jie.has_meta(&"texiao_key"):
			jie.queue_free()
	await get_tree().process_frame


func _deng(tiao_jian: Callable, chao_shi_miao := 8.0) -> void:
	# 按墙钟等条件成立（headless 帧率不稳，别按帧数数时间）
	var qi := Time.get_ticks_msec()
	while Time.get_ticks_msec() - qi < int(chao_shi_miao * 1000.0):
		await get_tree().process_frame
		if tiao_jian.call():
			return


func _deng_miao(miao: float) -> void:
	var qi := Time.get_ticks_msec()
	while Time.get_ticks_msec() - qi < int(miao * 1000.0):
		await get_tree().process_frame


func _kai_form(zhong: StringName, form_id: StringName, fang: Vector2) -> void:
	# 空场景夹具：账本走正式入口切到目标进化形态；清计时、摆位、定朝向
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(load("res://data/xingtai/%s.tres" % String(zhong)))
	ZhangBen.deng_ji = 6
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	ZhangBen.jin_hua_wei(JinHuaKu.zhao(form_id))
	yu.scale = yu._ti_xing_vector()
	_bai_hao(fang)


func _bai_hao(fang: Vector2) -> void:
	# 每条用例都从同一个点起步：清残余速度/击退/计时，排除玩家自己游动的干扰
	yu.zhu_dong_leng_que.clear()
	yu._nei_bu_leng_que.clear()
	yu._mei_ju_yong_ci.clear()
	yu.wudi_dingshi.stop()
	yu.wudi = false
	yu._ni_liu_sheng_yu = 0.0
	yu._tui_kai_sheng_yu = 0.0
	yu._su_du_sheng_yu = 0.0
	yu._chong_zhuang_sheng_yu = 0.0
	yu._fu_chong_sheng_yu = 0.0
	yu._fu_chong_li_chang = false
	yu.set_meta(ZONG_YU.M_LIU_TIAO, 0.0)
	yu.set_meta(ZONG_YU.M_SHEN_SHENG, 0.0)
	yu.dang_qian_su_du = 0.0
	yu.dang_qian_jiao = 0.0
	yu.position = QI_DIAN
	yu.fang_xiang = fang


func _liang_wei_yi(ming: String, qi: Vector2, fang: Vector2, qi_wang: float) -> void:
	var yi := yu.global_position - qi
	_dui(absf(yi.length() - qi_wang) <= qi_wang * 0.10,
			"%s：位移 %.0fpx ≈ 设计距离 %.0fpx（±10%%）" % [ming, yi.length(), qi_wang])
	var cha := absf(wrapf(yi.angle() - fang.angle(), -PI, PI))
	_dui(cha < 0.02, "%s：位移方向 ≈ 释放方向（差 %.3f rad）" % [ming, cha])


func _ready() -> void:
	# 照模块测试的契约第 8 节构造玩家；关掉账本局内时钟，避免背景干扰
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED
	yu = load("res://scenes/Yu.tscn").instantiate()
	yu.zi_dong_yao_ji = false
	add_child(yu)
	await get_tree().process_frame

	# ---- #22 鱼雷冲刺（回归：本来就有真位移，确认全向 + 距离准）----
	var yu_lei: NengLi = load("res://data/nengli/yu_lei_chong_ci.tres")
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(load("res://data/xingtai/qi_yu.tres"))
	_bai_hao(Vector2.UP)
	var qi := yu.global_position
	yu._shi_fang_chong_zhuang(yu_lei)
	yu.fang_xiang = Vector2.ZERO
	var qi_wang: float = yu.yidong_sudu * yu_lei.fu_shu_zhi * yu_lei.chi_xu
	await _deng(func() -> bool: return yu._chong_zhuang_sheng_yu <= 0.0)
	_liang_wei_yi("#22 鱼雷冲刺", qi, Vector2.UP, qi_wang)

	# ---- 神驹冲锋（回归：本来就有真位移，确认方向准 + 蹄浪贴身跟随、朝冲刺方向）----
	var shen_ju: NengLi = load("res://data/nengli/shen_ju_chong_feng.tres")
	_kai_form(&"zong_yu", &"hai_shen_xun_yang_ju", Vector2.LEFT)
	qi = yu.global_position
	var fang_cheng: bool = ZONG_YU._shi_fang_shen_ju_chong_feng(yu, shen_ju, 1)
	yu.fang_xiang = Vector2.ZERO
	_dui(fang_cheng, "神驹冲锋：释放成功")
	qi_wang = yu.fan_wei_xiu_zheng(ZONG_YU._ban_jing_shen_wei(shen_ju, 1, yu), 1.5)
	var lang := _zhao_fx(&"jn_shen_ju_chong_feng")
	_dui(lang != null and absf(wrapf(lang.rotation - PI, -PI, PI)) < 0.01, "神驹冲锋：蹄浪朝冲刺方向")
	await _deng_miao(0.1)
	_dui(lang != null and is_instance_valid(lang)
			and lang.global_position.distance_to(yu.global_position) < 8.0, "神驹冲锋：蹄浪贴身跟随")
	await _deng(func() -> bool: return float(yu.get_meta(ZONG_YU.M_SHEN_SHENG, 0.0)) <= 0.0)
	_liang_wei_yi("神驹冲锋", qi, Vector2.LEFT, qi_wang)

	# ---- #20 流星跃：真位移 + 抛物线弧（显示层悬空，落地归位）----
	var liu_xing: NengLi = load("res://data/nengli/liu_xing_yue.tres")
	_kai_form(&"zong_yu", &"wen_yao_zhan_wei", Vector2.RIGHT)
	qi = yu.global_position
	fang_cheng = ZONG_YU._shi_fang_liu_xing_yue(yu, liu_xing, 1)
	yu.fang_xiang = Vector2.ZERO
	_dui(fang_cheng, "#20 流星跃：释放成功")
	qi_wang = yu.fan_wei_xiu_zheng(ZONG_YU._ban_jing_shen_wei(liu_xing, 1, yu), ZONG_YU.LIU_XING_TIAO_JU_BEI)
	var wei_cheng := func() -> float:
		return 1.0 - float(yu.get_meta(ZONG_YU.M_LIU_TIAO, 0.0)) / float(yu.get_meta(ZONG_YU.M_LIU_ZONG, 1.0))
	await _deng(func() -> bool: return wei_cheng.call() >= 0.45)
	var zhong_dian := (yu.global_position - qi).length()
	_dui(float(yu.get_meta(ZONG_YU.M_LIU_TIAO, 0.0)) > 0.0, "#20 流星跃：半程时仍在滑翔")
	_dui(zhong_dian > qi_wang * 0.35 and zhong_dian < qi_wang * 0.6,
			"#20 流星跃：半程已跃出 %.0fpx（设计 %.0fpx 的一半）" % [zhong_dian, qi_wang])
	_dui(yu.get_node("AnimatedSprite2D").position.y < -1.0, "#20 流星跃：半程显示层悬空（抛物线弧顶）")
	await _deng(func() -> bool: return float(yu.get_meta(ZONG_YU.M_LIU_TIAO, 0.0)) <= 0.0)
	_liang_wei_yi("#20 流星跃", qi, Vector2.RIGHT, qi_wang)
	_dui(not yu.has_meta(ZONG_YU.M_LIU_TAI)
			and absf(yu.get_node("AnimatedSprite2D").position.y) < 0.001,
			"#20 流星跃：落地后显示层归位（meta=%s 本体y=%.3f）" % [
				str(yu.has_meta(ZONG_YU.M_LIU_TAI)), yu.get_node("AnimatedSprite2D").position.y])

	# ---- #11 破空俯冲：沿释放方向真俯冲（以前原地漂 2 秒）----
	var po_kong: NengLi = load("res://data/nengli/po_kong_fu_chong.tres")
	_kai_form(&"qi_yu", &"lie_kong_fei_yu", Vector2.RIGHT)
	qi = yu.global_position
	yu._shi_fang_fu_chong(po_kong, 1)
	yu.fang_xiang = Vector2.ZERO
	_dui(yu._fu_chong_li_chang and yu.wudi, "#11 破空俯冲：跃出水面（离场态 + 无敌）")
	# 滑翔翼叠 1 层时窗口 2.5 秒、线速度按基础 2 秒算：总位移 = 线速度 × 实际窗口
	qi_wang = yu._fu_chong_su_du * yu._fu_chong_sheng_yu
	_dui(yu._fu_chong_sheng_yu > 2.0, "#11 破空俯冲：滑翔翼已叠层，窗口 > 基础 2 秒")
	var chong := _zhao_fx(&"jn_po_kong_fu_chong")
	_dui(chong != null and absf(wrapf(chong.rotation - 0.0, -PI, PI)) < 0.01,
			"#11 破空俯冲：起跳特效朝俯冲方向")
	await _deng(func() -> bool: return not yu._fu_chong_li_chang and yu._fu_chong_sheng_yu <= 0.0)
	_dui(not yu._fu_chong_li_chang, "#11 破空俯冲：落地退出离场态")
	_liang_wei_yi("#11 破空俯冲", qi, Vector2.RIGHT, qi_wang)

	await _qing_fx()
	print("Results: %d passed, %d failed" % [passed, failed])
	# 收卷手续：先停声，再整树暂停（等的过程中没人能放新声音），墙钟 0.6 秒后退出
	ZhangBen.chong_zhi()
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	var jie_guo := 1 if failed > 0 else 0
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
