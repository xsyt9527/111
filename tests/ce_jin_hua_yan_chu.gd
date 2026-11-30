extends Node2D
# 进化专属技全量冒烟测试（一次性验证场景，不进 ce_panding 基线）：
# 30 条进化形态逐个 jin_hua_wei 装配 → 施放专属主动 → 等对应 PixelVfxNode 出现；
# 结尾快进 30 游戏秒，断言没有任何循环特效残留（泄漏检查）。
# 跑法：godot --headless --path . res://tests/ce_jin_hua_yan_chu.tscn

const DUI_CHANG := 1.5  # 每条施放后等特效出现的上限（游戏秒）

var _tong := 0
var _bai := 0


func _ready() -> void:
	Engine.time_scale = 5.0
	CunDang.tiao_shi_jie_suo_quan_bu()  # 调试全解锁：10 个鱼种形态全可开局
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(400, 400)
	yu.zi_dong_yao_ji = false
	add_child(yu)
	await get_tree().physics_frame
	for form in JinHuaKu.quan_bu():
		await _ce_yi_tai(yu, form)
	# ---- 泄漏检查：快进后所有循环特效都该被定时器收掉 ----
	Engine.time_scale = 10.0
	for i in 60:
		await get_tree().process_frame
	var xie_lou: Array[String] = []
	for node in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		var xin := node as PixelVfxNode
		if xin != null and xin.loop and not xin.stopping:
			xie_lou.append(String(xin.vfx_id))
	if xie_lou.is_empty():
		_tong += 1
		print("PASS 循环特效无泄漏（快进 30 游戏秒后全部收干净）")
	else:
		_bai += 1
		print("FAIL 循环特效泄漏：%s" % ", ".join(xie_lou))
	print("Results: %d passed, %d failed" % [_tong, _bai])
	get_tree().quit(1 if _bai > 0 else 0)


func _ce_yi_tai(yu: Yu, form: JinHua) -> void:
	var ming := String(form.bian_hao)
	ZhangBen.chong_zhi()
	# 换成该分支所属鱼种开局：jin_hua_wei 校验「分支必须属于当前鱼种」
	var xt := _zhao_yu_zhong_xing_tai(form.ji_yu_bian_hao)
	if xt != null:
		CunDang.xuan_ze(xt.bian_hao)
		ZhangBen.kai_ju_xing_tai(xt)
	_she_deng_ji(yu, 6)
	yu.scale = yu._ti_xing_vector()
	yu.wudi = false
	_qing_shi_fang_zhuang_tai(yu)
	if not ZhangBen.jin_hua_wei(form):
		print("SKIP %s：jin_hua_wei 未放行（H10 未实装类）" % ming)
		return
	var neng := form.zhuan_shu_zhu_dong
	if neng == null:
		print("SKIP %s：无专属主动" % ming)
		return
	var yu_lan_key := TeXiaoKu.ji_neng_key(neng.bian_hao)
	yu.zhu_dong_leng_que.clear()
	# 清掉上一形态残留特效：本形态的断言只看本形态新出现的节点
	for node in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		var jiu := node as PixelVfxNode
		if jiu != null:
			jiu.stop_vfx()
			jiu.queue_free()
	# 施放前在玩家周围摆 3 条靶鱼：目标门禁技（剧毒/石化/深渊/诅咒/等离子/鬼火等）附近没鱼会空放
	var yi_you := {}
	for node in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		yi_you[node.get_instance_id()] = true
	var ba_zi: Array[Vector2] = [Vector2(150, 0), Vector2(-150, 40), Vector2(60, -150)]
	for wei in ba_zi:
		var ba := _zao_ba_yu()
		ba.position = yu.position + wei
	# 吞星需要场上发光体（灯笼鱼/肉块）才肯放：施放前先撒一块肉
	if neng.bian_hao == &"tun_xing":
		var rou: RouKuai = load("res://scenes/RouKuai.tscn").instantiate()
		rou.ti_xing_liang = 1.0
		rou.position = yu.position + Vector2(80, 0)
		add_child(rou)
	var fang_chu := yu.shi_fang_zhu_dong(neng)
	if not fang_chu:
		_bai += 1
		print("FAIL %s / %s：施放失败（返回 false）" % [ming, String(neng.bian_hao)])
		return
	# 等新库特效出现：主键或被动键（如星辰隐行先走星座余晖被动键）都算命中——
	# 只要施放后有「新出现的 PixelVfxNode」即算演出成立
	var lun_bo := DUI_CHANG
	if neng.bian_hao == &"xing_chen_yin_xing":
		lun_bo = 6.5  # 星辰隐行：护盾特效在 4 秒隐身结束后才出现，轮询窗覆盖它
	var dao_qi := Time.get_ticks_msec() + int(lun_bo * 1000.0 / Engine.time_scale)
	var zhao_dao := false
	while Time.get_ticks_msec() < dao_qi:
		await get_tree().process_frame
		if _zhao_xin_jie(yi_you) != null:
			zhao_dao = true
			break
	if zhao_dao:
		_tong += 1
		print("PASS %s / %s：新库特效已出现（键 %s）" % [ming, String(neng.bian_hao), String(yu_lan_key)])
	else:
		_bai += 1
		print("FAIL %s / %s：施放成功但 %d 秒内未见到新库特效" % [ming, String(neng.bian_hao), DUI_CHANG])
	# 收尾：把持续态清零，别让下一个形态被「正在施放」门禁挡住
	_qing_shi_fang_zhuang_tai(yu)


func _zhao_xin_jie(yi_you: Dictionary) -> PixelVfxNode:
	# 找一个「施放前不存在」的新库特效节点（键对不上也算：有些技先走被动专属键）
	for node in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		var xin := node as PixelVfxNode
		if xin != null and not xin.is_queued_for_deletion() \
				and not yi_you.has(xin.get_instance_id()):
			return xin
	return null


func _zao_ba_yu() -> YuNpc:
	# 造定住不动的靶鱼（离玩家距离由调用方摆放）
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.position = Vector2(400, 650)
	add_child(npc)
	npc.tixing = 1
	npc._ying_she_ti_xing()
	return npc


func _zhao_yu_zhong_xing_tai(yu_zhong: StringName) -> XingTai:
	# 按鱼种 id 找一个可开局的形态（每种鱼取第一个即可，只为了过 jin_hua_wei 的鱼种校验）
	for xt in CunDang.suo_you_xing_tai():
		if xt.yu_zhong_bian_hao() == yu_zhong:
			return xt
	return null


func _qing_shi_fang_zhuang_tai(yu: Yu) -> void:
	# 互斥门禁读的持续态全部清零（_zheng_zai_shi_fang 的清单 + 各专属窗口）
	for bian in [&"_su_du_sheng_yu", &"_chong_zhuang_sheng_yu", &"_yin_shen_sheng_yu",
			&"_ni_liu_sheng_yu", &"_xuan_wo_sheng_yu", &"_kuang_bao_sheng_yu",
			&"_ying_ke_sheng_yu", &"_xue_xing_sheng_yu", &"_shui_dao_sheng_yu",
			&"_zuan_tu_sheng_yu", &"_dian_wang_sheng_yu", &"_shi_hua_qian_yao",
			&"_fu_chong_sheng_yu", &"_huan_feng_sheng_yu", &"_ji_guan_sheng_yu",
			&"_kong_que_sheng_yu", &"_ci_chang_sheng_yu", &"_lei_bao_sheng_yu"]:
		yu.set(bian, 0.0)
	yu.wudi = false


func _she_deng_ji(yu: Yu, deng_ji: int) -> void:
	ZhangBen.deng_ji = deng_ji
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
