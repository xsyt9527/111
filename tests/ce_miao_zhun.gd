extends Node2D
# 脱手选位瞄准 + 专属技时停时长 自测（批次 E，2026-11-27；交接文档《23 条修复》E1 / E2）
# 在技能练习场（内含真 Main）里走完整流程，断言：
#   E1  挂标技能按下 → 进瞄准态（世界真时停 / 不进冷却 / 时停灰 / 落点指示器）；
#       瞄准时鱼不动、指示器随摇杆动（走真输入管线：暂停中摇杆照常收触摸）；
#       摇杆分档（轻推慢、推满快）；落点最远停在技能射程、不出当前房间；
#       松手 → 技能出在落点上、进冷却、退出瞄准；瞄准中再按技能键 → 取消（不放、不进冷却、恢复移动）；
#       时停不封顶：一直瞄准就一直停，不会自动放
#   E2  脱手技松手后的专属技时停：镜头到位后画面静止 0.8 秒才恢复；雷暴召唤镜头内装得下技能圈 1.2 倍范围（批次 3）
#   F   非脱手专属技大招演出（2026-11-27）：1.2 秒拉远 → 停 0.3 秒 → 1 秒慢放恢复（全局流速二次缓出爬回 1，
#       灰屏同步退，先快后慢）→ 停 0.5 秒 → 0.6 秒滑回；演出时长走资源的 yan_chu_shi_chang
# 运行：Godot --headless --path . res://tests/ce_miao_zhun_chang_jing.tscn --quit-after 2400
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # 批次 3（2026-11-30）：范围乘数 JI_NENG_FAN_WEI_BEI

var passed := 0  # 通过计数（收卷用）
var failed := 0  # 失败计数（退出码依据）
var chang: Node2D  # 练习场（内含真 Main）
var zhu: Node2D  # Main
var yu: Yu  # 玩家
var yao: YaoGan  # 虚拟摇杆
var qi: MiaoZhunZhiShiQi  # 落点指示器


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _zhen(shu: int) -> void:
	# 等几帧；process_frame 在树暂停时照发
	for i in shu:
		await get_tree().process_frame


func _deng_hao(hao_miao: int) -> void:
	# 按墙钟等（headless 帧率不等于 1/60，时停时长只能用墙钟量）
	var qi_shi := Time.get_ticks_msec()
	while Time.get_ticks_msec() - qi_shi < hao_miao:
		await get_tree().process_frame


func _deng_jie_dong(zui_duo := 900) -> float:
	# 等到树恢复流动，返回从调用起经过的毫秒
	var qi_shi := Time.get_ticks_msec()
	for i in zui_duo:
		if not get_tree().paused:
			break
		await get_tree().process_frame
	return float(Time.get_ticks_msec() - qi_shi)


func _jie_dong_ji_quan_su(ming: String) -> void:
	# 解冻这一刻：打击感中枢给大招 4 帧顿帧（2026-11-28），顿完必须立刻全速，且始终不进大招慢放
	_dui(not zhu.yan_chu._man_fang_zhong and (Engine.time_scale == 1.0 or VfxImpact.dun_zhen_sheng_yu > 0),
			"%s：解冻不进大招慢放（只吃大招顿帧）" % ming)
	for i in 30:
		if VfxImpact.dun_zhen_sheng_yu <= 0:
			break
		await get_tree().process_frame
	_dui(Engine.time_scale == 1.0 and not zhu.yan_chu._man_fang_zhong, "%s：顿帧走完即全速" % ming)


func _deng_hui_tui() -> void:
	# 等时停灰 0.3 秒退净
	for i in 120:
		var ju := TeXiaoKu.shi_ting_hui_ju()
		if ju == null or not ju.visible:
			break
		await get_tree().process_frame


func _deng_jing_tou_hui_ji(zui_duo := 400) -> void:
	# 等镜头回到基准、演出镜头补间结束（上一发的停留 + 滑回走完）
	var ji: Vector2 = Vector2.ONE / zhu._shi_jiao_bei()
	for i in zui_duo:
		if zhu.camera.zoom.distance_to(ji) < 1e-4 and (zhu.yan_chu._yan_chu_jing_tou_tui == null or not zhu.yan_chu._yan_chu_jing_tou_tui.is_valid()):
			break
		await get_tree().process_frame


func _deng_te_xiao_san_le(zui_duo := 1200) -> void:
	for i in zui_duo:
		if get_tree().get_nodes_in_group(&"te_xiao_v2").is_empty() \
				and (zhu.yan_chu._yan_chu_jing_tou_tui == null or not zhu.yan_chu._yan_chu_jing_tou_tui.is_valid()):
			break
		await get_tree().process_frame


func _cai_bu(tan: Node2D, hao_miao: int) -> Array[float]:
	# 连续采样 hao_miao 毫秒：探针「每帧走多远」（步长 ∝ 当帧时间流速，与帧率无关）
	var bu: Array[float] = []
	var shang: Vector2 = tan.position
	var qi_shi := Time.get_ticks_msec()
	while Time.get_ticks_msec() - qi_shi < hao_miao:
		await get_tree().process_frame
		bu.append(tan.position.distance_to(shang))
		shang = tan.position
	return bu


func _jun_zhi(bu: Array[float]) -> float:
	# 平均每帧步长；一帧都没采到按 0 算
	if bu.is_empty():
		return 0.0
	var zong := 0.0
	for b in bu:
		zong += b
	return zong / float(bu.size())


func _liu_su_qu_xian(t: float) -> float:
	# 批次 F 口径：流速 = 最低点 → 1，按二次缓出 1-(1-t)^2 爬升（t = 已走过的真实时间占比）
	return lerpf(0.02, 1.0, 1.0 - (1.0 - t) * (1.0 - t))


func _liu_su_xian_xing(t: float) -> float:
	# 对照组：匀速爬升
	return lerpf(0.02, 1.0, t)


func _dui_yang(hui: ColorRect, liu_su: float) -> bool:
	# 灰屏进度与流速是否同一个进度：去色剩余占比 ≈ 1 - 流速进度
	if hui == null or not hui.visible:
		return false
	var sheng: float = float(hui.material.get_shader_parameter(&"desat_amount")) / zhu.SHI_TING_HUI_QU_SE
	return absf(sheng - (1.0 - (liu_su - 0.02) / 0.98)) < 0.02


func _tui(pian_yi: Vector2) -> void:
	# 摇杆推着不放（直接写摇杆状态）
	yao._an_xia = true
	yao._shou_zhi = 0
	yao._geng_xin_pian_yi(yao.zhong_xin + pian_yi)


func _song() -> void:
	yao._song_shou()


func _dian_an_niu(an: Button) -> void:
	# 走真输入管线点一下按钮：按下 + 松开（屏幕触摸在引擎里会转成鼠标键，这里直接发鼠标键）
	var wei: Vector2 = an.get_global_rect().get_center()
	var xia := InputEventMouseButton.new()
	xia.button_index = MOUSE_BUTTON_LEFT
	xia.pressed = true
	xia.position = wei
	get_viewport().push_input(xia, true)
	await get_tree().process_frame
	var qi_ := InputEventMouseButton.new()
	qi_.button_index = MOUSE_BUTTON_LEFT
	qi_.pressed = false
	qi_.position = wei
	get_viewport().push_input(qi_, true)
	await get_tree().process_frame


func _zao_ba(tixing_zhi: float, wei: Vector2) -> YuNpc:
	# 靶鱼：定住、关 AI、不还手；进树后再写体型（判定读这个值）
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.jiao_xue_wu_shi = true
	npc.position = wei
	add_child(npc)
	npc.tixing = tixing_zhi
	npc._ying_she_ti_xing()
	return npc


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

func _zhao_zhu_ya() -> AnimatedSprite2D:
	# 批次27：主毒牙本体层换成序列帧贴图节点（jn_ju_du_tu_ci，AnimatedSprite2D），
	# 场上同键多层（主毒牙贴嘴尖 + 目标处毒爆）——挑离玩家嘴尖最近的一层当主毒牙断言
	var zhao: AnimatedSprite2D = null
	var zui_ju := INF
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		var jz := jie as AnimatedSprite2D
		if jz == null or jz.is_queued_for_deletion() or jz.get_meta(&"texiao_key", &"") != &"jn_ju_du_tu_ci":
			continue
		var di := jz.global_position.distance_to(yu.zui_jian_dian())
		if di < zui_ju:
			zui_ju = di
			zhao = jz
	return zhao


func _qing_ba() -> void:
	# 清场：把场上所有 NPC 鱼直接删掉——「空放」用例要保证射线里一个目标都没有
	for n in get_tree().get_nodes_in_group(&"yu_npc"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.free()


func _zhao_an_niu(ming: String) -> Button:
	for b in get_tree().root.find_children("*", "Button", true, false):
		var an := b as Button
		if an.text.begins_with(ming):
			return an
	return null


func _ready() -> void:
	# 批次 42：本测试装多件同系技能会自然凑出套装——显式关掉，保持旧批次精确数值口径
	ZhangBen.tao_zhuang_qi_yong = false
	chang = load("res://scenes/LianXiChang.tscn").instantiate()
	add_child(chang)
	for i in 20:
		await get_tree().process_frame  # 等 Main/玩家/面板就绪
	zhu = chang._zhu
	yu = chang._yu
	yao = zhu.yao_gan
	yu.zi_dong_yao_ji = false
	zhu.yu_qun.ting_zhi_shua_xin()  # 不再补鱼：用例里只留自己摆的靶鱼
	await get_tree().create_timer(0.5).timeout
	_dui(not get_tree().paused, "夹具：开场演出结束后世界在跑")
	var shi_kou: Vector2 = zhu.camera.get_viewport().get_visible_rect().size
	var fang_jian: Rect2 = zhu.fang_jian_qu(4)  # 批次 80：dang_qian_fang_jian 镜像已删，夹具锁正中房
	_dui(fang_jian.has_point(yu.global_position), "夹具：玩家在当前房间里 %s（房间 %s，视口 %s）" % [
			yu.global_position, fang_jian, shi_kou])

	# ---------------------------------------------------------------- 用例 1：数据与纯函数
	print("用例 1：脱手选位数据与纯函数")
	var kong: NengLi = load("res://data/nengli/kong_jian_lie_feng.tres")
	var deng: NengLi = load("res://data/nengli/deng_li_zi_qi_she.tres")
	_dui(kong.ke_xuan_wei and deng.ke_xuan_wei, "空间裂缝、等离子齐射已挂脱手选位标")
	_dui(not NengLi.new().ke_xuan_wei, "其余技能默认不脱手（新建能力 ke_xuan_wei = false）")
	_dui(yu.MIAO_ZHUN_ZHI_XIAN.has(kong.bian_hao) and yu.MIAO_ZHUN_ZHI_XIAN.has(deng.bian_hao),
			"两条直线技登记在脱手直线表里")
	var shen := yu._shen_wei()
	var bei_1 := SHU_ZHI.JI_NENG_FAN_WEI_BEI  # 批次 3（2026-11-30）：全技能范围统一乘数
	var she := yu.miao_zhun_she_cheng(kong, 1)
	_dui(absf(she - minf(yu._zhuan_shu_zhi(kong, &"ban_jing", 1) * bei_1 * shen,
			yu.ti_chang() * 3.0)) < 0.01,
			"空间裂缝脱手射程 = 表值 × 范围乘数 × 身位，封顶 3 体长（批次 5 上限）%.1fpx" % she)
	_dui(absf(yu.miao_zhun_she_cheng(deng, 1) - yu.fan_wei_xiu_zheng(7.0 * bei_1 * shen, 1.5)) < 0.01,
			"等离子齐射脱手射程 = 7 身位 × 范围乘数套体长下限（与释放函数同口径）%.1fpx" % yu.miao_zhun_she_cheng(deng, 1))
	_dui(absf(yu.miao_zhun_ban_jing(kong, 1) - she * 0.5) < 0.01, "直线技指示器圈半径 = 射程一半（圈套住整条直线）")
	_dui(absf(yu.miao_zhun_zhi_xian_kuan(kong) - shen) < 0.01, "空间裂缝刃宽 = 1 身位（指示器画刃身用）")
	var bei: float = zhu.miao_zhun_jing_tou_bei(kong, shi_kou)
	_dui(bei > 0.0 and bei <= 1.0 / zhu._shi_jiao_bei() + 1e-6, "瞄准镜头只拉远不拉近 %.3f" % bei)
	_dui(minf(shi_kou.x, shi_kou.y) / bei >= (she + she * 0.5) * 2.0 - 0.5,
			"瞄准镜头短边装得下整个射程圈（射程 + 指示器半径 再留边距）")
	_dui(absf(zhu.miao_zhun_jing_tou_bei(kong, Vector2(720.0, 720.0)) - 720.0 / ((she + she * 0.5) * 2.0 * 1.15)) < 1e-4,
			"瞄准镜头倍率是纯函数：给定视口就能算（720 ÷ 射程圈直径 ÷ 1.15）")

	# ---------------------------------------------------------------- 用例 2：按下进瞄准态
	print("用例 2：按下挂标技能 → 进瞄准态")
	chang._dian_ji_neng(chang._zhao_neng(&"kong_jian_lie_feng"))
	await _zhen(2)
	yu = chang._yu
	var neng: NengLi = chang._zhao_neng(&"kong_jian_lie_feng")
	_dui(neng.ke_xuan_wei, "夹具：已切到空间裂缝形态")
	var yu_wei := yu.global_position
	_dui(yu.shi_fang_zhu_dong(neng), "挂标技能按下：被接受")
	_dui(yu.zai_miao_zhun() and yu.miao_zhun_neng == neng, "按下进入瞄准态")
	_dui(get_tree().paused, "瞄准期间世界真时停（整棵树暂停）")
	_dui(yu.leng_que_sheng(neng.bian_hao) <= 0.0, "进瞄准不进冷却")
	var hui := TeXiaoKu.shi_ting_hui_ju()
	_dui(hui != null and hui.visible, "瞄准沿用专属技时停灰")
	qi = zhu.yan_chu._miao_zhun_qi
	_dui(qi != null and qi.visible, "落点指示器已显示")
	# 初始落点落在朝向前方半个射程处（无限世界后不再按房间夹：飞出祖海也是海）
	var qi_shi := yu_wei + Vector2.RIGHT.rotated(yu.dang_qian_jiao) * (yu.miao_zhun_she_cheng(neng, 1) * 0.5)
	_dui(qi.luo_dian.distance_to(qi_shi) < 1.0, "初始落点 = 朝向前方半个射程")
	_dui(yu.fang_xiang == Vector2.ZERO, "进瞄准摇杆归零")
	# 技能面板默认跟着树一起暂停；瞄准期间必须照常醒着，否则按钮文案不刷新、「再按技能键取消」也点不动
	await _zhen(2)
	var an_niu := _zhao_an_niu(neng.ming_zi)
	_dui(an_niu != null and an_niu.can_process(), "瞄准期间技能面板照常醒着（按钮点得动）")
	_dui(an_niu != null and an_niu.text.contains("再按取消") and not an_niu.disabled,
			"技能按钮写着「再按取消」且仍可点")

	# ---------------------------------------------------------------- 用例 3：真输入管线 + 鱼不动
	print("用例 3：瞄准时鱼不动、指示器随摇杆动（走真输入管线）")
	qi.luo_dian = yu_wei  # 初始落点被房间右墙夹着、再往右推不动：先摆回鱼身上
	var q0 := qi.luo_dian
	# 第二个参数 true = 事件坐标已经是视口坐标：headless 窗口只有 64×64，默认会再套一层拉伸逆变换把坐标放大 20 倍
	var an := InputEventScreenTouch.new()
	an.index = 0
	an.pressed = true
	an.position = yao.zhong_xin
	get_viewport().push_input(an, true)
	await _zhen(2)
	var tuo := InputEventScreenDrag.new()
	tuo.index = 0
	tuo.position = yao.zhong_xin + Vector2(100.0, 0.0)
	tuo.relative = Vector2(100.0, 0.0)
	get_viewport().push_input(tuo, true)
	await _zhen(12)
	_dui(yao.fang_xiang == Vector2.RIGHT, "暂停中摇杆照常收到触摸（摇杆节点是 Always；按下=%s 偏移=%s）" % [yao._an_xia, yao._pian_yi])
	_dui(qi.luo_dian.x > q0.x + 20.0 and absf(qi.luo_dian.y - q0.y) < 0.5, "指示器随摇杆移动（%.1f → %.1f）" % [q0.x, qi.luo_dian.x])
	_dui(yu.global_position.distance_to(yu_wei) < 0.01, "瞄准时鱼一动不动")
	_dui(yu.fang_xiang == Vector2.ZERO, "瞄准时摇杆方向不喂给鱼")
	_dui(get_tree().paused and yu.zai_miao_zhun(), "推摇杆的过程中世界仍停着")
	# 真触摸松手 → 真放出去（整条「按下→拖→松手」都走引擎输入管线）
	var song := InputEventScreenTouch.new()
	song.index = 0
	song.pressed = false
	song.position = tuo.position
	get_viewport().push_input(song, true)
	await _zhen(2)
	_dui(not yao._an_xia and not yu.zai_miao_zhun(), "真触摸松手：退出瞄准（松手即放）")
	_dui(yu.leng_que_sheng(neng.bian_hao) > 27.0, "真触摸松手：技能已放出、进冷却（%.1fs）" % yu.leng_que_sheng(neng.bian_hao))
	await _deng_jie_dong()
	await _deng_hui_tui()
	yu.zhu_dong_leng_que.clear()
	_dui(not get_tree().paused and yu.shi_fang_zhu_dong(neng) and yu.zai_miao_zhun(), "夹具：清冷却后重新进瞄准（后面用例直接写摇杆状态）")
	await _zhen(2)

	# ---------------------------------------------------------------- 用例 4：摇杆分档
	print("用例 4：摇杆分档（轻推慢走微调、推满快走拉远）")
	qi.luo_dian = yu_wei
	_tui(Vector2(30.0, 0.0))  # 推 1/4
	_dui(absf(zhu._du_qu_tui_du() - 0.25) < 0.01, "摇杆力度 = 偏移 ÷ 底板半径（推 30px = 0.25）")
	var a0 := qi.luo_dian
	await _zhen(20)
	var man := qi.luo_dian.distance_to(a0)
	_tui(Vector2(120.0, 0.0))  # 推满
	_dui(absf(zhu._du_qu_tui_du() - 1.0) < 0.01, "推满力度 = 1")
	var a1 := qi.luo_dian
	await _zhen(20)
	var kuai := qi.luo_dian.distance_to(a1)
	_dui(man > 0.5, "轻推也在走（20 帧 %.1fpx）" % man)
	_dui(kuai > man * 3.0, "推满明显更快（同样 20 帧：轻推 %.1fpx / 推满 %.1fpx）" % [man, kuai])

	# ---------------------------------------------------------------- 用例 5：落点夹取
	print("用例 5：落点最远停在技能射程（无限世界不再夹房间）")
	# 阶梯质变（2026-11-29）：空间裂缝已开吞食升档，本用例跑下来玩家吞鱼攒满会把档位推到 2/3
	# （射程 8→12 身位、直扣 15→35% + 撕肉）。用例 5/6 的期望值按档 1 表写死——先把档位钉回 1；
	# 各档数值本身由 ce_zhi_bian 专测。
	# 阶梯质变（2026-11-29）：空间裂缝已开吞食升档，本用例跑下来玩家吞鱼攒满会把档位推到 2/3
	# （射程 8→12 身位、直扣 15→35% + 撕肉）。用例 5/6 的期望值按档 1 表写死——先把档位钉回 1；
	# 各档数值本身由 ce_zhi_bian 专测。
	ZhangBen.zhu_dong_dang[&"kong_jian_lie_feng"] = 1
	ZhangBen.bang_chi_tun[&"kong_jian_lie_feng"] = 0
	qi._dang = 1  # 指示器在 kai() 时缓存档位，直接调 _jia_qu 不会刷新：连缓存一起钉
	# 夹具：把鱼缩小，让射程小于到房间边界的距离，才能单独验「射程」这一道夹取
	var chi_bei := yu.scale
	yu.scale = Vector2(0.3, 0.3)
	var xiao_she := yu.miao_zhun_she_cheng(neng, 1)
	qi.luo_dian = yu_wei + Vector2(xiao_she + 500.0, 0.0)  # 直接摆到射程外
	qi._jia_qu()
	_dui(absf(qi.luo_dian.distance_to(yu_wei) - xiao_she) < 0.5, "落点最远停在技能最大射程（%.1fpx）" % xiao_she)
	qi.luo_dian = Vector2(1.0e4, 1.0e4)
	qi._jia_qu()
	# 无限世界（2026-11-29）：落点不再夹回房间——朝哪个方向推就停在哪个方向的射程圈上
	_dui(absf(qi.luo_dian.distance_to(yu_wei) - xiao_she) < 0.5 and qi.luo_dian.x > yu_wei.x and qi.luo_dian.y > yu_wei.y,
			"落点沿推向夹到射程圈 %s（不夹房间）" % qi.luo_dian)
	_dui(yu.miao_zhun_wei == qi.luo_dian, "夹取结果回写给 Yu（松手就从这里读落点）")
	yu.scale = chi_bei

	# ---------------------------------------------------------------- 用例 6：松手释放
	print("用例 6：松手 → 空间裂缝出在落点上")
	# 靶鱼摆在鱼正上方 240px：沿朝向（右）的刀够不着，只有「以落点为中心」的刀才砍得到
	var ba_wei := yu_wei + Vector2(0.0, -240.0)
	var ba := _zao_ba(20.0, ba_wei)
	var t0: float = ba.tixing
	qi.luo_dian = ba_wei
	qi._jia_qu()
	var fang_ci := [0]
	var shu_fang := func(_n) -> void:
		fang_ci[0] += 1
	yu.zhu_dong_yi_shi_fang.connect(shu_fang)
	var chu_shou := Time.get_ticks_msec()
	_tui(Vector2(90.0, 0.0))
	await _zhen(3)
	qi.luo_dian = ba_wei  # 推的这几帧会带着落点跑：松手前摆回靶位，只验「落点释放」本身
	qi._jia_qu()
	_song()
	await _zhen(2)
	yu.zhu_dong_yi_shi_fang.disconnect(shu_fang)
	_dui(not yu.zai_miao_zhun(), "松手：退出瞄准态")
	_dui(fang_ci[0] == 1, "松手：真正释放了一次")
	_dui(absf((t0 - ba.tixing) - (t0 * 0.15 + ZhangBen.ti_xing_shang_xian() * 0.5)) < t0 * 0.01 + 0.01,
			"落点处的靶鱼被砍掉 15%% 体型 + 级数伤害（%.2f → %.2f）" % [t0, ba.tixing])
	_dui(yu.leng_que_sheng(neng.bian_hao) > 27.0, "释放后进冷却（%.1fs）" % yu.leng_que_sheng(neng.bian_hao))
	var fx := _zhao_fx(&"jn_kong_jian_lie_feng")
	if fx == null:
		_dui(false, "空间裂缝特效节点存在")
	else:
		_dui(fx.global_position.distance_to(ba_wei) < 8.0, "空间裂缝特效出在落点上（差 %.1fpx）" % fx.global_position.distance_to(ba_wei))
		_dui(absf(wrapf(fx.rotation - (ba_wei - yu_wei).angle(), -PI, PI)) < 0.02, "刀身方向 = 鱼 → 落点（%.3f rad）" % fx.rotation)
	_dui(not qi.visible, "松手后指示器收起")
	_dui(get_tree().paused and hui.visible, "松手释放后专属技时停无缝接管（不出帧、灰屏不闪）")
	# E2：镜头到位后画面静止 0.8 秒才恢复（脱手技保持原节奏，批次 F 的大招慢放不碰它）
	await _deng_hao(500)
	var mu_biao: float = zhu.zhuan_shu_jing_tou_bei(neng)
	_dui(absf(zhu.camera.zoom.x - mu_biao) < 1e-4, "出手 0.5 秒：镜头已拉到位（%.3f）" % zhu.camera.zoom.x)
	_dui(get_tree().paused, "出手 0.5 秒：镜头到位后仍在时停（0.8 秒缓冲）")
	var yong_shi: float = float(Time.get_ticks_msec() - chu_shou) + await _deng_jie_dong()
	_dui(yong_shi >= 1050.0 and yong_shi <= 3000.0,
			"脱手释放专属技：出手到恢复时间流 ≥ 0.35 + 0.8 秒（实测 %.0fms）" % yong_shi)
	await _jie_dong_ji_quan_su("脱手技")
	ba.free()
	await _deng_hui_tui()
	_dui(not hui.visible and not get_tree().paused, "时停结束：灰屏退净、世界恢复")
	print("  （用例 6 出手距今 %.0fms）" % float(Time.get_ticks_msec() - chu_shou))

	# ---------------------------------------------------------------- 用例 7：再按取消 + 不封顶
	print("用例 7：瞄准中再按技能键 → 取消；一直瞄准就一直停（不封顶）")
	yu.zhu_dong_leng_que.clear()
	_dui(yu.shi_fang_zhu_dong(neng) and yu.zai_miao_zhun() and get_tree().paused, "冷却好了再次按下：重新进入瞄准")
	_song()  # 摇杆本来就没推：这时「松手」不算数
	await _zhen(3)
	_dui(yu.zai_miao_zhun() and get_tree().paused and yu.leng_que_sheng(neng.bian_hao) <= 0.0,
			"刚进瞄准摇杆在零位：不会当成松手立刻放掉")
	await _deng_hao(1500)
	_dui(yu.zai_miao_zhun() and get_tree().paused and qi.visible, "瞄准 1.5 秒：还停着，没有自动释放（不封顶）")
	_dui(yu.leng_que_sheng(neng.bian_hao) <= 0.0, "一直瞄准也放不出技能、不进冷却")
	_tui(Vector2(80.0, 0.0))
	await _zhen(6)  # 摇杆推着不放的时候按技能键
	var ling: NengLi = chang._zhao_neng(&"deng_li_zi_qi_she")
	_dui(not yu.shi_fang_zhu_dong(ling) and yu.zai_miao_zhun() and get_tree().paused,
			"瞄准中按别的脱手技：按不动，仍停在原瞄准里")
	_dui(not yu.shi_fang_zhu_dong(neng), "瞄准中再按同一个技能键：不算释放")
	_dui(not yu.zai_miao_zhun(), "退出瞄准态")
	# 玩家实际的取消手法：摇杆推着不放时真点一下技能按钮（技能面板暂停中必须醒着，按钮才点得动）
	_dui(yu.shi_fang_zhu_dong(neng) and yu.zai_miao_zhun(), "夹具：重新进瞄准")
	_tui(Vector2(80.0, 0.0))
	await _zhen(2)
	var qi_an := _zhao_an_niu(neng.ming_zi)
	await _dian_an_niu(qi_an)
	_dui(not yu.zai_miao_zhun() and not get_tree().paused, "真点一下技能按钮 → 退出瞄准、世界恢复（走真输入管线）")
	_dui(yu.leng_que_sheng(neng.bian_hao) <= 0.0, "真点按钮取消：不进冷却")
	_dui(not qi.visible, "真点按钮取消：指示器收起")
	_dui(not get_tree().paused, "取消后世界恢复")
	_dui(yu.leng_que_sheng(neng.bian_hao) <= 0.0, "取消不进冷却")
	_dui(not qi.visible, "取消后指示器收起")
	await _deng_hui_tui()
	_dui(not hui.visible, "取消后灰屏退净")
	_dui(absf(zhu.camera.zoom.x - 1.0 / zhu._shi_jiao_bei()) < 0.01 or zhu.yan_chu._yan_chu_jing_tou_tui != null,
			"取消后镜头往基准滑回")
	var p0 := yu.global_position
	await _zhen(20)
	_dui(yu.global_position.distance_to(p0) > 2.0, "取消后摇杆重新管鱼（恢复正常移动，20 帧 %.1fpx）" % yu.global_position.distance_to(p0))
	_song()
	await _zhen(2)

	# ---------------------------------------------------------------- 用例 8：等离子齐射脱手
	print("用例 8：等离子齐射脱手（空放不扣冷却；命中才放）")
	chang._dian_ji_neng(ling)
	await _zhen(2)
	yu = chang._yu
	_dui(yu.shi_fang_zhu_dong(ling) and yu.zai_miao_zhun(), "等离子齐射按下也进瞄准态")
	qi = zhu.yan_chu._miao_zhun_qi
	_qing_ba()  # 全场清干净：落点射线上一个目标都没有
	_dui(yu.di_ren_lie().is_empty(), "夹具：场上没有别的目标")
	var kong_wei := yu.global_position + Vector2(0.0, 200.0)
	qi.luo_dian = kong_wei
	qi._jia_qu()
	_tui(Vector2(90.0, 0.0))
	await _zhen(2)
	_song()
	await _zhen(2)
	_dui(not yu.zai_miao_zhun(), "空放：退出瞄准态")
	_dui(yu.leng_que_sheng(ling.bian_hao) <= 0.0 and _zhao_fx(&"jn_deng_li_zi_qi_she") == null, "空放：不放、不进冷却")
	_dui(not get_tree().paused and not qi.visible, "空放后世界恢复、指示器收起")
	_dui(not yu.shi_fang_zhu_dong(ling) or yu.zai_miao_zhun(), "夹具：再按重新进瞄准")
	qi = zhu.yan_chu._miao_zhun_qi
	var ba2 := _zao_ba(30.0, kong_wei)
	var t1: float = ba2.tixing
	qi.luo_dian = kong_wei
	qi._jia_qu()
	_tui(Vector2(90.0, 0.0))
	await _zhen(2)
	qi.luo_dian = kong_wei
	qi._jia_qu()
	_song()
	await _zhen(2)
	# 帮吃（2026-11-28）：直扣 0.1 → 0.3，且命中的普通鱼多被撕一块肉（直扣 0.5）→ 合计 0.8
	_dui(absf((t1 - ba2.tixing) - 0.8) < 0.02, "等离子齐射出在落点上：靶鱼直扣 0.3 + 撕肉 0.5（%.2f → %.2f）" % [t1, ba2.tixing])
	_dui(yu._ji_neng_tun_mian_jian.has(ba2.get_instance_id()), "等离子齐射：靶鱼登记 3 秒免门槛整吞")
	_dui(yu.leng_que_sheng(ling.bian_hao) > 25.0, "命中后进冷却（%.1fs）" % yu.leng_que_sheng(ling.bian_hao))
	var fx2 := _zhao_fx(&"jn_deng_li_zi_qi_she")
	if fx2 == null:
		_dui(false, "等离子齐射特效节点存在")
	else:
		_dui(absf(wrapf(fx2.rotation - (kong_wei - yu.global_position).angle(), -PI, PI)) < 0.02, "射线方向 = 鱼 → 落点（%.3f rad）" % fx2.rotation)
	var yong2 := await _deng_jie_dong()
	_dui(yong2 >= 1050.0 and yong2 <= 3000.0, "等离子齐射专属时停同样有 0.8 秒缓冲（实测 %.0fms）" % yong2)
	await _jie_dong_ji_quan_su("等离子齐射")
	# 帮吃（2026-11-28）：靶鱼落在吃区判定圈里，被撕肉登记后免门槛整吞——发生在顿帧后的某几帧，
	# 机器负载不同时时刻不固定：先等它被吃（最多 2 秒）再断言。不能再 free（否则双重释放 → 堆损坏）。
	for _k in 120:
		if not is_instance_valid(ba2):
			break
		await _zhen(1)
	_dui(not is_instance_valid(ba2), "等离子齐射：吃区里的靶鱼被撕肉登记后免门槛整吞")
	if is_instance_valid(ba2):  # 没被吃掉才由夹具回收
		ba2.free()
	await _deng_hui_tui()
	_dui(not get_tree().paused and not hui.visible, "等离子齐射时停结束：世界恢复、灰屏退净")

	# ---------------------------------------------------------------- 用例 9：批次 F 大招演出时间线
	print("用例 9：大招演出时间线（雷暴召唤：1.2 秒拉远 → 停 0.3 秒 → 1 秒慢放恢复 → 停 0.5 秒 → 0.6 秒滑回）")
	chang._dian_ji_neng(chang._zhao_neng(&"lei_bao_zhao_huan"))
	await _zhen(2)
	yu = chang._yu
	var lei: NengLi = chang._zhao_neng(&"lei_bao_zhao_huan")
	_dui(not lei.ke_xuan_wei, "雷暴召唤不是脱手技")
	await _deng_jing_tou_hui_ji()  # 上一发（脱手技）的镜头要滑回基准再出手：时间线从基准 zoom 量起
	_dui(absf(lei.yan_chu_shi_chang - 1.0) < 1e-6 and absf(NengLi.new().yan_chu_shi_chang - 1.0) < 1e-6,
			"演出时长默认 1 秒（雷暴召唤资源没填，新建能力也是 1）")
	_qing_ba()
	var dong := _zao_ba(100.0, yu.global_position + Vector2(320.0, 180.0))  # 体型比玩家大：时停前那几帧不会被玩家吞掉
	dong.sudu = 60.0  # 会游的靶鱼：时停期间必须一动不动（雷劈下来会被打死，读它之前先看还在不在）
	# 「画面静止」探针：一个跟着树一起暂停的补间驱动的点——时停期间不许动；解冻后每帧步长 = 流速 × 帧时长
	var tan := Node2D.new()
	add_child(tan)
	var twn := create_tween()
	twn.tween_property(tan, "position", Vector2(5000.0, 5000.0), 6.0)
	_tui(Vector2(-90.0, 0.0))  # 摇杆推着不放再放大招：定格期间玩家一步都不动（2026-11-30 改推反方向：
	# 原推 +x 正对 320px 外的靶鱼 dong，解冻全速 ~2.5 秒必咬到——坡道结束后咬击 da_ji 是真顿帧
	# （ts=0.02 四帧 + 微震抖镜头），帧率波动时收尾三条断言撞进顿帧窗口就红；推反方向拉开距离）
	await _zhen(8)
	var ji_zhun: float = 1.0 / zhu._shi_jiao_bei()
	while VfxImpact.dun_zhen_sheng_yu > 0:  # 连吞/咬击顿帧可能恰在释放前一瞬触发（此刻树还没暂停，dun_zhen 会把 ts 压到 0.02）：等它走完再放，别污染“定格不改 ts”断言
		await get_tree().process_frame
	# 静止基线在顿帧等完、出手前一瞬才取：等待帧里世界还以顿帧流速在爬（鱼游 / 探针走 / 玩家挪 0.0x px），
	# 若在等待前取基线，这点挪动会被 0.01px 阈值的「画面静止」断言误判成时停漏气
	var you_le := dong.global_position
	var tan0: Vector2 = tan.position  # 探针出手前已经在走：时停只要求它相对这一刻一动不动
	var yu_ding := yu.global_position
	var jing_zhi := func() -> bool:
		return tan.position == tan0 and (not is_instance_valid(dong) or dong.global_position.distance_to(you_le) < 0.01)
	var chu := Time.get_ticks_msec()
	_dui(yu.shi_fang_zhu_dong(lei), "雷暴召唤按下直接放（不进瞄准）")
	_dui(get_tree().paused and not yu.zai_miao_zhun(), "出手中：专属技时停生效")
	_dui(Engine.time_scale == 1.0, "定格阶段时间流速不动（靠暂停冻结，不改 time_scale）")
	# 替身镇场（2026-11-28）：大招出手那一帧替身硬切登场，镇到时间流速恢复时跟着灰屏同步退场
	var ti_shen := yu.get_node_or_null("XuYing") as Node2D
	_dui(ti_shen != null and yu.get_parent().get_node_or_null("XuYing") == null, "出手瞬间：替身登场，挂在本体身上（跟着走）")
	await _deng_hao(500)
	var mu2: float = zhu.zhuan_shu_jing_tou_bei(lei)
	_dui(zhu.camera.zoom.x > mu2 + 1e-4 and zhu.camera.zoom.x < ji_zhun,
			"出手 0.5 秒：镜头还在滑（%.3f，目标 %.3f，基准 %.3f）" % [zhu.camera.zoom.x, mu2, ji_zhun])
	_dui(get_tree().paused, "出手 0.5 秒：仍在时停")
	_dui(is_instance_valid(ti_shen) and absf(ti_shen.modulate.a - yu.XU_YING_TOU_MING) < 0.01
			and ti_shen.scale.is_equal_approx(Vector2.ONE * yu.XU_YING_ZHEN_CHANG_BEI),
			"出手 0.5 秒：替身已亮到峰值、体型定在本体 ×1.1（硬切登场，不涨大）")
	_dui(is_instance_valid(ti_shen) and (ti_shen.get_node("Ying") as Sprite2D).material != null,
			"替身带去色描边材质（不是平涂贴图）")
	_dui(jing_zhi.call(), "出手 0.5 秒：靶鱼 / 探针一动不动（画面静止）")
	await _deng_hao(750)
	_dui(absf(zhu.camera.zoom.x - mu2) < 1e-4, "出手 1.25 秒：镜头已滑到位（%.3f）" % zhu.camera.zoom.x)
	_dui(get_tree().paused and jing_zhi.call(), "出手 1.25 秒：落定停顿中，画面静止")
	_dui(is_instance_valid(ti_shen) and absf(ti_shen.modulate.a - yu.XU_YING_TOU_MING) < 0.01,
			"出手 1.25 秒：镜头落定，替身仍满亮站在身后镇场（没提前淡出）")
	_dui(yu.global_position.distance_to(yu_ding) < 0.01, "摇杆推着：定格 + 落定停顿里玩家一步不动（锁住）")
	# 取景用的是出手档位的半径（ZhangBan 档位门控会让 dang3 的 ban_jing 比 dang1 大）：镜头按「直径 ×1.2」装
	var ban_dz := yu.ji_neng_ban_jing(lei, maxi(ZhangBen.dang_qian_zhu_dong_dang(lei.bian_hao), 1))
	var heng: float = shi_kou.x * 0.5 / zhu.camera.zoom.x
	var zong: float = shi_kou.y * 0.5 / zhu.camera.zoom.y
	var zhong_xin: Vector2 = zhu.camera.get_screen_center_position()
	var shi_qu := Rect2(zhong_xin - Vector2(heng, zong), Vector2(heng, zong) * 2.0)
	var yuan := Rect2(yu.global_position - Vector2(ban_dz, ban_dz), Vector2(ban_dz, ban_dz) * 2.0)
	_dui(shi_qu.grow(2.0).encloses(yuan) and absf(minf(heng, zong) - ban_dz * 1.2) < 2.0,
			"镜头内完整可见技能圆且短边 = 直径×1.2 取景（半径 %.0fpx，短边 %.1f 期望 %.1f，中心 %s）"
					% [ban_dz * 2.0, minf(heng, zong), ban_dz * 1.2, zhong_xin])
	await _deng_hao(150)
	_dui(get_tree().paused and absf(zhu.camera.zoom.x - mu2) < 1e-4 and jing_zhi.call(),
			"出手约 1.4 秒：0.3 秒停顿里镜头不动、画面静止")
	var yong3 := await _deng_jie_dong()
	yong3 += 1400.0  # 上面三段墙钟等待是在解冻前等掉的，补回去
	# 设计时长 1.2 + 0.3 = 1.5 秒，但 headless 帧率下 tween 的墙钟落点会在 ~1433–1467ms 抖
	# （2026-11-28 两次门禁分别测得 1433ms 落在两侧），1450 阈值是抖动红；
	# 放宽到 1400：真把时停改短（如 0.35+0.8=1.15s）仍会以 ~1150ms 打红，回归照抓
	_dui(yong3 >= 1400.0 and yong3 <= 3000.0, "出手到解冻 ≥ 1.2 + 0.3 秒（实测 %.0fms）" % yong3)
	var jie_dong := Time.get_ticks_msec()
	var hui2 := TeXiaoKu.shi_ting_hui_ju()
	_dui(not get_tree().paused, "镜头落定停顿结束：解冻")
	_dui(zhu.yan_chu._man_fang_zhong and Engine.time_scale > 0.0 and Engine.time_scale < 0.1,
			"解冻瞬间：时间流速从最低点起步（%.3f）" % Engine.time_scale)
	_dui(hui2 != null and hui2.visible and absf(float(hui2.material.get_shader_parameter(&"desat_amount")) - zhu.SHI_TING_HUI_QU_SE) < 0.05,
			"解冻瞬间：灰屏还整张亮着（不瞬间消失，跟着时间一起退）")
	_dui(is_instance_valid(ti_shen) and ti_shen.modulate.a > yu.XU_YING_TOU_MING * 0.9, "解冻瞬间：替身还亮着（等时间恢复才退）")
	# 慢放前段：采样探针每帧步长，同时读流速
	var zao_bu := await _cai_bu(tan, 250)
	var ke1 := float(Time.get_ticks_msec() - jie_dong) / 1000.0
	_dui(absf(Engine.time_scale - _liu_su_qu_xian(ke1)) < 0.1,
			"解冻 %.2f 秒：流速 %.3f 贴着二次缓出曲线（应约 %.3f，线性只有 %.3f）" % [
					ke1, Engine.time_scale, _liu_su_qu_xian(ke1), _liu_su_xian_xing(ke1)])
	_dui(_dui_yang(hui2, Engine.time_scale), "解冻 %.2f 秒：灰屏进度与流速同步（去色 %.3f）" % [
			ke1, float(hui2.material.get_shader_parameter(&"desat_amount"))])
	var ti_jin: float = (Engine.time_scale - zhu.MAN_FANG_ZUI_DI_LIU_SU) / (1.0 - zhu.MAN_FANG_ZUI_DI_LIU_SU)
	_dui(is_instance_valid(ti_shen) and absf(ti_shen.modulate.a - yu.XU_YING_TOU_MING * (1.0 - ti_jin)) < 0.02,
			"解冻 %.2f 秒：替身透明度与慢放进度同步（%.3f，应约 %.3f）" % [
					ke1, ti_shen.modulate.a, yu.XU_YING_TOU_MING * (1.0 - ti_jin)])
	_dui(is_instance_valid(ti_shen) and ti_shen.modulate.a < yu.XU_YING_TOU_MING * 0.9 and ti_shen.modulate.a > 0.05,
			"解冻 %.2f 秒：替身正在退，但还没退净" % ke1)
	# 慢放坡道里咬击 / 连吞爆发的顿帧让位（vfx_impact：只闪不顿）——不然它压一帧 ts 又被坡道写回，白抢还打脏「先快后慢」曲线
	VfxImpact.da_ji(yu, 1)
	_dui(VfxImpact.dun_zhen_sheng_yu == 0 and Engine.time_scale > 0.2,
			"慢放坡道里咬击让位：只闪不顿，流速 %.3f 没被压回顿帧值" % Engine.time_scale)
	await _deng_hao(500)
	var t2 := float(Time.get_ticks_msec() - jie_dong) / 1000.0
	_dui(absf(Engine.time_scale - _liu_su_qu_xian(t2)) < 0.1,
			"解冻 %.2f 秒：流速 %.3f 仍贴曲线（应约 %.3f）——先快后慢" % [t2, Engine.time_scale, _liu_su_qu_xian(t2)])
	_dui(_dui_yang(hui2, Engine.time_scale), "解冻 %.2f 秒：灰屏仍与流速同步" % t2)
	_dui(absf(zhu.camera.zoom.x - mu2) < 1e-4, "慢放期间镜头不动（还在技能圆 1.2 倍视野）")
	var wan_bu := await _cai_bu(tan, 250)
	await _deng_hao(80)  # 流速恰在解冻 1 秒那一帧回正：多等几帧再读，避开边界
	var t3 := float(Time.get_ticks_msec() - jie_dong) / 1000.0
	_dui(t3 >= 1.0 and absf(Engine.time_scale - 1.0) < 1e-6 and not zhu.yan_chu._man_fang_zhong,
			"解冻 1 秒（实测 %.2f 秒）：时间流速回到 1.0（%.9f）" % [t3, Engine.time_scale])
	_dui(hui2 == null or not hui2.visible, "流速回正的同时灰屏退净")
	_dui(not is_instance_valid(ti_shen), "流速回正的同时替身散去")
	_dui(_jun_zhi(zao_bu) > 0.0 and _jun_zhi(wan_bu) > _jun_zhi(zao_bu) * 2.5,
			"世界跟着从慢到快：探针前 0.25 秒每帧 %.3fpx → 末 0.25 秒每帧 %.3fpx" % [_jun_zhi(zao_bu), _jun_zhi(wan_bu)])
	_dui(absf(zhu.camera.zoom.x - mu2) < 1e-4, "时间回正：镜头还在外面停着")
	await _deng_hao(200)
	_dui(Engine.time_scale == 1.0 and absf(zhu.camera.zoom.x - mu2) < 1e-4,
			"回正约 1.25 秒：0.5 秒停留里镜头还没动（%.3f）" % zhu.camera.zoom.x)
	await _deng_hao(550)
	_dui(zhu.camera.zoom.x > mu2 + (ji_zhun - mu2) * 0.15 and zhu.camera.zoom.x < ji_zhun - 1e-4,
			"回正约 1.8 秒：镜头正在滑回（%.3f）" % zhu.camera.zoom.x)
	await _deng_hao(500)
	_dui(absf(zhu.camera.zoom.x - ji_zhun) < 1e-3, "回正约 2.3 秒：镜头已滑回基准（%.3f）" % zhu.camera.zoom.x)
	_dui(Engine.time_scale == 1.0 and not get_tree().paused, "演出收尾：时间流速 1.0、世界在跑")
	_dui(yu.global_position.distance_to(yu_ding) > 2.0, "解冻后玩家跟着世界一起恢复移动（摇杆一直推着）")
	_song()
	await _zhen(2)
	if is_instance_valid(dong):
		dong.free()
	tan.free()
	print("  （用例 9 出手距今 %.0fms）" % float(Time.get_ticks_msec() - chu))

	# ---------------------------------------------------------------- 用例 10：演出时长可填
	print("用例 10：资源填了演出时长就按它走（0.4 秒）")
	lei.yan_chu_shi_chang = 0.4
	yu.zhu_dong_leng_que.clear()
	_dui(yu.shi_fang_zhu_dong(lei), "清冷却后再放一次雷暴召唤")
	await _deng_jie_dong()
	_dui(zhu.yan_chu._man_fang_zhong and Engine.time_scale < 1.0, "夹具：再次进入慢放恢复")
	await _deng_hao(250)
	_dui(Engine.time_scale > 0.5 and Engine.time_scale < 0.99, "0.25 秒：0.4 秒的恢复已走大半（流速 %.3f）" % Engine.time_scale)
	await _deng_hao(400)
	_dui(Engine.time_scale == 1.0 and not zhu.yan_chu._man_fang_zhong, "0.65 秒：0.4 秒恢复走完、流速回 1.0")
	var hui3 := TeXiaoKu.shi_ting_hui_ju()
	_dui(hui3 == null or not hui3.visible, "灰屏跟着退净")
	lei.yan_chu_shi_chang = 1.0
	yu.zhu_dong_leng_que.clear()

	# ---------------------------------------------------------------- 用例 11：大招定格期间技能特效跟着定格
	# 2026-11-28 用户实测「剧毒突刺看不到特效」：出手瞬间生成的技能特效要在定格 + 落定停顿里一动不动，
	# 解冻后才跟着慢放演（不然 0.75 秒的片子在镜头落定前就播完了，玩家什么都没看到）
	print("用例 11：大招定格期间技能特效跟着定格（剧毒突刺）")
	chang._dian_ji_neng(chang._zhao_neng(&"ju_du_tu_ci"))
	await _zhen(2)
	yu = chang._yu
	var ju_neng: NengLi = chang._zhao_neng(&"ju_du_tu_ci")
	_dui(ju_neng.suoshu_xing_tai != &"" and not ju_neng.ke_xuan_wei, "夹具：剧毒突刺是非脱手的专属技")
	zhu = chang._zhu
	yu = chang._yu
	await _deng_jing_tou_hui_ji()  # 上一发（用例 10）的镜头滑回基准再出手
	_qing_ba()
	# 靶鱼贴在嘴边 0.6 身位（判定 1.6 身位、±30°）：体型比玩家小，出手前这几帧不会被玩家吞掉
	var ba3 := _zao_ba(1.0, yu.global_position + Vector2(yu._shen_wei() * 0.6, 0.0))
	yu.fang_xiang = Vector2.ZERO
	yu.dang_qian_jiao = 0.0
	var chu2 := Time.get_ticks_msec()
	_dui(yu.shi_fang_zhu_dong(ju_neng), "剧毒突刺按下直接放（靶鱼在前方锥形里）")
	_dui(get_tree().paused and not yu.zai_miao_zhun(), "出手中：专属技定格生效")
	var fx0 := _zhao_zhu_ya()
	_dui(fx0 != null, "出手瞬间：剧毒突刺主毒牙特效已生成")
	# 2026-11-28 按用户口径：毒牙从玩家嘴尖朝目标刺出、尺寸吃玩家体长、层级盖在玩家上面（以前挂在小目标身上，看不见）
	if fx0 != null:
		_dui(fx0.global_position.distance_to(yu.zui_jian_dian()) < 1.0, "特效起点 = 玩家嘴尖（%.1fpx）" % fx0.global_position.distance_to(yu.zui_jian_dian()))
		_dui(absf(wrapf(fx0.rotation - (ba3.global_position - yu.global_position).angle(), -PI, PI)) < 1e-4,
				"特效朝向 = 玩家 → 目标（%.3f rad）" % fx0.rotation)
		# 批次27：主毒牙换序列帧贴图节点——缩放口径 = 目标宽 ÷ 图集可见内容宽（旧程序特效是 ÷150 基准）
		var ya_jie: Dictionary = XiangSuTeXiao.qu_lu(String(TeXiaoKu.zi_yuan(&"jn_ju_du_tu_ci")["lu"]))
		var ya_ji_zhun := XiangSuTeXiao.ke_jian_kuan(ya_jie)
		_dui(absf(fx0.scale.x - maxf(yu.ti_chang() * 0.8, TeXiaoKu.ti_kuan(ba3) * 1.2) / ya_ji_zhun) < 1e-3
				and fx0.scale.x > TeXiaoKu.ti_kuan(ba3) * 1.2 / ya_ji_zhun,
				"尺寸吃玩家体长 %.0fpx，不再跟着 %.0fpx 的小目标缩（倍率 %.3f）" % [yu.ti_chang(), TeXiaoKu.ti_kuan(ba3), fx0.scale.x])
		_dui(fx0.z_index > yu.z_index and fx0.get_parent() == yu.get_parent(),
				"特效盖在玩家上且同父节点（贴图节点 z %d > 玩家 z %d）" % [fx0.z_index, yu.z_index])
		# 批次 4 特效叠加：目标处再压一层毒爆（同 key），主 + 爆两层同屏
		var die_jia_shu := 0
		for jie2 in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
			var jz2 := jie2 as PixelVfxNode
			if jz2 != null and jz2.get_meta(&"texiao_key", &"") == &"ju_du":
				die_jia_shu += 1  # 毒爆层仍走旧键程序特效
			elif jz2 == null and is_instance_valid(jie2) \
					and jie2.get_meta(&"texiao_key", &"") == &"jn_ju_du_tu_ci":
				die_jia_shu += 1  # 批次27：主毒牙本体层换序列帧贴图节点（非 PixelVfxNode）也计入
		_dui(die_jia_shu >= 2, "批次 4 特效叠加：主毒牙 + 毒爆两层同屏（实测 %d 层）" % die_jia_shu)
	# 批次27：贴图节点没有 elapsed/duration——进度代理 = 当前帧号 + 帧内进度（frame_progress 0~1）
	var jin0: float = ((fx0.frame + fx0.frame_progress) if fx0 != null else -1.0)
	print("    （出手瞬间帧进度 %.4f，帧 %d/%d，父节点 %s，can_process=%s）" % [jin0,
			(fx0.frame if fx0 != null else -1),
			(fx0.sprite_frames.get_frame_count(&"bao") if fx0 != null else -1),
			fx0.get_parent().name if fx0 != null else "-", fx0.can_process() if fx0 != null else false])
	await _deng_hao(500)
	var fx1 := _zhao_zhu_ya()
	_dui(fx1 != null and absf(fx1.frame + fx1.frame_progress - jin0) < 0.01,
			"出手 0.5 秒：特效定格没走（进度 %.4f → %.4f）" % [jin0, (fx1.frame + fx1.frame_progress) if fx1 != null else -1.0])
	await _deng_hao(750)
	var fx5 := _zhao_zhu_ya()
	_dui(fx5 != null and absf(fx5.frame + fx5.frame_progress - jin0) < 0.01 and get_tree().paused,
			"出手 1.25 秒：镜头落定停顿里特效仍定格（进度 %.4f）" % ((fx5.frame + fx5.frame_progress) if fx5 != null else -1.0))
	var yong4 := await _deng_jie_dong()
	yong4 += 1250.0  # 上面两段墙钟等待（500 + 750）是在解冻前等掉的，补回去
	var fx3 := _zhao_zhu_ya()
	# 阈值 1450→1400（2026-11-29，与上方大招 yong3 同例）：headless 帧率下 tween 的墙钟落点在
	# ~1430–1470ms 抖，1450 属抖动红；真把时停改短（~1150ms）仍会打红，回归照抓
	_dui(not get_tree().paused and yong4 >= 1400.0 and yong4 <= 3000.0, "定格 + 落定停顿后解冻（实测 %.0fms）" % yong4)
	_dui(fx3 != null and absf(fx3.frame + fx3.frame_progress - jin0) < 0.01,
			"解冻那一刻：特效进度还停在出手瞬间（%.4f，整段定格没偷跑）" % ((fx3.frame + fx3.frame_progress) if fx3 != null else -1.0))
	_dui(Engine.time_scale < 0.1 and zhu.yan_chu._man_fang_zhong, "解冻后时间从慢放起步（流速 %.3f）" % Engine.time_scale)
	await _deng_hao(600)
	var fx4 := _zhao_zhu_ya()
	var zhen_shu: int = (fx4.sprite_frames.get_frame_count(&"bao") if fx4 != null else 1)
	var p4: float = ((fx4.frame + fx4.frame_progress) / float(zhen_shu)) if fx4 != null else -1.0
	_dui(fx4 != null and fx4.is_playing() and p4 > 0.08 and p4 < 0.85,
			"解冻 0.6 秒：特效在慢放里演到一半、还在场（进度 %.3f，流速 %.3f）" % [p4, Engine.time_scale])
	await _deng_hao(2100)  # Ultra 尾焰（2026-11-30）：本体碎后余烬再散 1.15s，等它散尽才算收干净
	_dui(_zhao_fx(&"ju_du") == null and _zhao_fx(&"jn_ju_du_tu_ci") == null,
			"解冻约 2.7 秒：本体播完 + Ultra 余烬散尽后自己收掉（不残留）")
	_dui(Engine.time_scale == 1.0 and not get_tree().paused, "用例收尾：流速 1.0、世界在跑")
	if is_instance_valid(ba3):
		ba3.free()
	print("    （用例 11 出手距今 %.0fms）" % float(Time.get_ticks_msec() - chu2))

	# 收卷（与其余场景测试同口径）：先停 BGM、停全部音效——声音还在播就退出，Godot 会报
	# AudioStreamWAV「still in use」，门禁把 ERROR 判红；大招时间线让本测试跑得够久，BGM 已经起播
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(chang):
		chang.free()  # 练习场整棵拆掉：雷暴等程序特效全部释放完再退出
	await _deng_hao(200)  # 给音频线程一点时间撒手播放实例
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)
