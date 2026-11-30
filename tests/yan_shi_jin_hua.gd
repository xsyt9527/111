extends Node2D
# 进化专属技实机演示台（给你直接看，不是测试）：
# 真开 Main 游戏场景 → 30 个进化形态逐个装配 → 每形态先放 2 轮专属主动（2 秒内循环）
# → 再挂 2 秒专属被动演出 → 换下一只。顶部字幕条显示当前形态/技能名。
# 跑法：godot --path . res://tests/yan_shi_jin_hua.tscn（弹窗实机运行）

const JIE_ZOU := 2.0  # 每个技能展示时长（真实秒）

var _biao: Label = null  # 顶部字幕条


func _ready() -> void:
	Engine.time_scale = 1.0
	CunDang.tiao_shi_jie_suo_quan_bu()  # 调试全解锁
	_jian_biao_tiao()
	_biao_ti("演示台启动：解锁全部形态…")
	var zhu: Node = load("res://scenes/Main.tscn").instantiate()
	add_child(zhu)
	var yu: Yu = zhu.yu
	yu.wudi = true          # 全程无敌，演示不被打断
	yu.zi_dong_yao_ji = false
	await _deng(1.5)

	var lie_biao := JinHuaKu.quan_bu()
	var zong := lie_biao.size()
	var xu := 0
	for form in lie_biao:
		xu += 1
		if not await _huan_xing_tai(yu, form):
			_biao_ti("【%d/%d】%s：装配跳过" % [xu, zong, String(form.bian_hao)])
			await _deng(0.4)
			continue
		# ---- 专属主动：2 秒内放两轮（循环）----
		var neng: NengLi = form.zhuan_shu_zhu_dong
		if neng != null:
			_bai_ba_yu(yu)  # 摆靶鱼：目标门禁技（剧毒/石化/鬼火等）附近没鱼会空放
			_biao_ti("【%d/%d】%s · 主动：%s" % [xu, zong,
					String(form.bian_hao), neng.ming_zi])
			_qing_can_liu()
			for lun in 2:
				yu.zhu_dong_leng_que.clear()
				yu.shi_fang_zhu_dong(neng)
				await _deng(JIE_ZOU / 2.0)
			await _deng(0.3)
		# ---- 专属被动：挂 2 秒贴身演出 ----
		var bd: NengLi = form.zhuan_shu_bei_dong
		if bd != null:
			_biao_ti("【%d/%d】%s · 被动：%s" % [xu, zong,
					String(form.bian_hao), bd.ming_zi])
			_qing_can_liu()
			TeXiaoKu.bo_bei_dong(bd.bian_hao, yu, yu,
					{"chi_xu": JIE_ZOU, "gen_sui": yu})
			await _deng(JIE_ZOU)
		_qing_can_liu()
	_biao_ti("演示完毕 ✓ 共 %d 个形态" % zong)
	await _deng(1.5)
	get_tree().quit()


func _huan_xing_tai(yu: Yu, form: JinHua) -> bool:
	# 换形态三步：账本复位 → 换所属鱼种开局 → jin_hua_wei 装配（外观+技能+广播）
	ZhangBen.chong_zhi()
	var xt := _zhao_yu_zhong_xing_tai(form.ji_yu_bian_hao)
	if xt == null:
		return false
	CunDang.xuan_ze(xt.bian_hao)
	ZhangBen.kai_ju_xing_tai(xt)
	ZhangBen.deng_ji = 6
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	yu.scale = yu._ti_xing_vector()
	# 清互斥门禁的持续态，别让上一形态的「正在施放」挡住本次
	for bian in [&"_su_du_sheng_yu", &"_chong_zhuang_sheng_yu", &"_yin_shen_sheng_yu",
			&"_ni_liu_sheng_yu", &"_xuan_wo_sheng_yu", &"_kuang_bao_sheng_yu",
			&"_ying_ke_sheng_yu", &"_xue_xing_sheng_yu", &"_shui_dao_sheng_yu",
			&"_zuan_tu_sheng_yu", &"_dian_wang_sheng_yu", &"_shi_hua_qian_yao",
			&"_fu_chong_sheng_yu", &"_huan_feng_sheng_yu", &"_ji_guan_sheng_yu",
			&"_kong_que_sheng_yu", &"_ci_chang_sheng_yu", &"_lei_bao_sheng_yu"]:
		yu.set(bian, 0.0)
	return ZhangBen.jin_hua_wei(form)


var _ba: Array[YuNpc] = []  # 当前这批靶鱼：换形态/换环节时收掉，不累积一群不动的死鱼


func _bai_ba_yu(yu: Yu) -> void:
	# 玩家周围摆 3 条活鱼（慢速巡游 AI，会游会怕会咬）：目标门禁技要有目标才肯放
	for jiu in _ba:
		if is_instance_valid(jiu):
			jiu.queue_free()
	_ba.clear()
	var ba_zi: Array[Vector2] = [Vector2(170, 0), Vector2(-170, 50), Vector2(70, -170)]
	for wei in ba_zi:
		var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
		npc.sudu = 30.0
		npc.ai_kai_qi = true
		npc.tixing = 1
		npc.position = yu.position + wei
		add_child(npc)
		npc._ying_she_ti_xing()
		_ba.append(npc)


func _qing_can_liu() -> void:
	# 收掉上一环节的特效节点，避免残留糊屏
	for node in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		var jiu := node as PixelVfxNode
		if jiu != null:
			jiu.stop_vfx()
			jiu.queue_free()


func _zhao_yu_zhong_xing_tai(yu_zhong: StringName) -> XingTai:
	# 按鱼种 id 找一个可开局的形态（过 jin_hua_wei 的鱼种校验）
	for xt in CunDang.suo_you_xing_tai():
		if xt.yu_zhong_bian_hao() == yu_zhong:
			return xt
	return null


func _jian_biao_tiao() -> void:
	# 顶部字幕条：半透明黑底 + 黄字，显示当前形态/技能
	var ceng := CanvasLayer.new()
	ceng.layer = 90
	add_child(ceng)
	var di := ColorRect.new()
	di.color = Color(0.0, 0.0, 0.0, 0.55)
	di.anchor_left = 0.0
	di.anchor_right = 1.0
	di.offset_top = 0.0
	di.offset_bottom = 44.0
	ceng.add_child(di)
	_biao = Label.new()
	_biao.add_theme_font_size_override(&"font_size", 20)
	_biao.add_theme_color_override(&"font_color", Color(1.0, 0.9, 0.5))
	_biao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_biao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_biao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	di.add_child(_biao)


func _biao_ti(wen: String) -> void:
	if _biao != null:
		_biao.text = wen
	print(wen)


func _deng(miao: float) -> void:
	await get_tree().create_timer(miao).timeout
