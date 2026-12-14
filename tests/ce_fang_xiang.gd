extends Node2D
# 方向跟随自测（批次 B，2026-11-27 玩家反馈 #5 #6 #19 #22 #23 #10a #4）
# 在技能练习场里切到长吻形态（北冥巨鲲），分别朝上 / 左下 / 右释放，断言：
#   特效节点 rotation ≈ 释放方向角、发射起点 ≈ 嘴尖（容差 8px）
# 直接调技能内部函数（绕开冷却/时停门禁）：这里只验「朝向与起点」这一件事
# 运行：Godot --headless --path . res://tests/ce_fang_xiang_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

const FEN_YU := preload("res://scripts/zhuan_shu_ku/fen_yu.gd")  # 鲸鲨专属技模块
const ZONG_YU := preload("res://scripts/zhuan_shu_ku/zong_yu.gd")  # 金枪鱼专属技模块（#2 千眼齐射直调）
const LAN_YU := preload("res://scripts/zhuan_shu_ku/lan_yu.gd")  # 蓝鱼专属技模块（萤聚成龙直调）
const SHU_ZHI_CE := preload("res://scripts/shu_zhi.gd")  # 批次 3（2026-11-30）：范围乘数 JI_NENG_FAN_WEI_BEI

var passed := 0  # 通过计数（收卷用）
var failed := 0  # 失败计数（退出码依据）
var chang: Node2D  # 练习场
var yu: Yu  # 玩家（已切到北冥巨鲲）


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _zhao_fx(key: StringName) -> Node2D:
	# 场上最新一条、没在收场的 key 特效（新库 PixelVfxNode / 旧 v2 逐帧动画节点都认）
	var zhao: Node2D = null
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if not is_instance_valid(jie) or jie.is_queued_for_deletion():
			continue
		if jie is PixelVfxNode and jie.stopping:
			continue
		if jie.get_meta(&"texiao_key", &"") == key:
			zhao = jie
	return zhao


func _shu_fx(key: StringName) -> int:
	var shu := 0
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if not is_instance_valid(jie) or jie.is_queued_for_deletion():
			continue
		if jie is PixelVfxNode and jie.stopping:
			continue
		if jie.get_meta(&"texiao_key", &"") == key:
			shu += 1
	return shu


func _shi_xun_huan_pian(fx: Node) -> bool:
	# 批次27：新库 PixelVfxNode 看 loop 属性；v2 逐帧贴图节点看 sprite_frames 里 bao 动画的循环
	if fx is PixelVfxNode:
		return bool(fx.get("loop"))
	var dong: AnimatedSprite2D = fx as AnimatedSprite2D
	return dong != null and dong.sprite_frames != null \
			and dong.sprite_frames.has_animation(&"bao") and dong.sprite_frames.get_animation_loop(&"bao")


func _qing_fx() -> void:
	# 清场：把所有技能特效直接删掉，下一用例不会被上一发的节点干扰
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if is_instance_valid(jie) and not jie.is_queued_for_deletion() and jie.has_meta(&"texiao_key"):
			jie.queue_free()
	# 批次 11：统一内置 CD——本文件测的是接线/朝向/跟随/填充，不是 CD；每个用例前清掉预热
	TeXiaoKu._quan_ju_cd.clear()
	await get_tree().process_frame


func _dui_fx(fx: Node2D, jiao: float, qi: Vector2, ming: String) -> void:
	if fx == null:
		_dui(false, ming + "：特效节点存在")
		return
	_dui(true, ming + "：特效节点存在")
	var cha := absf(wrapf(fx.rotation - jiao, -PI, PI))
	_dui(cha < 0.01, "%s：rotation %.3f ≈ jiao %.3f" % [ming, fx.rotation, jiao])
	var ju := fx.global_position.distance_to(qi)
	_dui(ju < 8.0, "%s：起点距嘴尖 %.1fpx < 8" % [ming, ju])


func _zao_npc(tixing_zhi: float, wei: Vector2) -> YuNpc:
	# 靶鱼：定住、关 AI；进树后再写体型（判定读这个值）
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.position = wei
	add_child(npc)
	npc.tixing = tixing_zhi
	npc._ying_she_ti_xing()
	return npc


func _ready() -> void:
	chang = load("res://scenes/LianXiChang.tscn").instantiate()
	add_child(chang)
	for i in 20:
		await get_tree().process_frame  # 等 Main/面板就绪
	# 夹具：切到北冥巨鲲（长吻 rig）。嘴尖明显偏离鱼身中心，否则「起点=嘴尖」是句空话
	chang._dian_ji_neng(chang._zhao_neng(&"kun_tun_tian_di"))
	yu = chang._yu
	yu.zi_dong_yao_ji = false
	var zui_cha: float = yu.zui_jian_dian().distance_to(yu.global_position)
	_dui(zui_cha > 8.0, "夹具：进化形态嘴尖偏离鱼身中心 %.1fpx" % zui_cha)

	var chang_mao: NengLi = load("res://data/nengli/chang_mao_chuan_ci.tres")
	var yu_lei: NengLi = load("res://data/nengli/yu_lei_chong_ci.tres")
	var qiang_suan: NengLi = load("res://data/nengli/qiang_suan_pen_tu.tres")
	var you_ling: NengLi = load("res://data/nengli/you_ling_qi_she.tres")
	var shi_hua: NengLi = load("res://data/nengli/shi_hua_zhi_tong.tres")
	var kun: NengLi = load("res://data/nengli/kun_tun_tian_di.tres")
	var kong_que: NengLi = load("res://data/nengli/kong_que_huan_ying.tres")
	var fang_list := [
		[Vector2.UP, "朝上"],
		[Vector2(-1.0, 1.0).normalized(), "左下"],
		[Vector2.RIGHT, "朝右"],
	]

	# ---- #19 长矛穿刺 / #22 鱼雷冲刺 / #6 强酸喷吐：jiao + 嘴尖起点 ----
	for xiang in fang_list:
		var fang: Vector2 = xiang[0]
		var ming: String = xiang[1]
		await _qing_fx()
		yu.fang_xiang = fang
		yu._shi_fang_chong_zhuang(chang_mao)
		_dui(absf(wrapf(yu.dang_qian_jiao - fang.angle(), -PI, PI)) < 0.001,
				"#19 长矛穿刺/" + ming + "：朝向 = 摇杆方向")
		_dui_fx(_zhao_fx(&"jn_chang_mao_chuan_ci"), fang.angle(), yu.zui_jian_dian(), "#19 长矛穿刺/" + ming)
		yu.fang_xiang = Vector2.ZERO
		yu._qu_xiao_shi_fang()

		await _qing_fx()
		yu.fang_xiang = fang
		yu._shi_fang_chong_zhuang(yu_lei)
		_dui_fx(_zhao_fx(&"jn_yu_lei_chong_ci"), fang.angle(), yu.zui_jian_dian(), "#22 鱼雷冲刺/" + ming)
		yu.fang_xiang = Vector2.ZERO
		yu._qu_xiao_shi_fang()

		await _qing_fx()
		yu.fang_xiang = fang
		yu._shi_fang_qiang_suan_pen_tu(qiang_suan, 1)
		# 批次 4（用户反馈 #9）：酸柱真从嘴尖吐出来——起点贴嘴尖，不再隔空
		_dui_fx(_zhao_fx(&"jn_qiang_suan_pen_tu"), fang.angle(), yu.zui_jian_dian(), "#6 强酸喷吐/" + ming)
		yu.fang_xiang = Vector2.ZERO

	# ---- #5 幽灵齐射（批次 4 拖动版）：无表现层直放落点在前方 4 身位，
	#      落点圈葵花散布 N 发，各发弹道角 = 嘴尖→落点 ----
	for xiang in fang_list:
		var fang: Vector2 = xiang[0]
		var ming: String = xiang[1]
		await _qing_fx()
		yu.fang_xiang = fang
		yu._shi_fang_you_ling(you_ling, 1)
		yu.fang_xiang = Vector2.ZERO
		var qi: Vector2 = yu.zui_jian_dian()
		var sw: float = yu._shen_wei()
		# 批次 5 范围上限：直放落点位移 ≤3 体长、散布圈 ≤1.5 体长（与 _shi_fang_you_ling 同口径）
		var luo_dian := yu.global_position + fang * minf(4.0 * sw, yu.ti_chang() * 3.0)
		var luo_ban := minf(maxf(0.5, yu._zhuan_shu_zhi(you_ling, &"luo_ban", 1)) \
				* SHU_ZHI_CE.JI_NENG_FAN_WEI_BEI * sw,
				yu.ti_chang() * 1.5)
		var shu := SHU_ZHI_CE.YOU_LING_QI_SHE_SHU
		_dui(yu._you_ling_dan.size() == shu, "#5 幽灵齐射/" + ming + "：%d 发入队" % shu)
		while not yu._you_ling_dan.is_empty():
			var idx := yu._you_ling_dan.size() - 1  # pop_back：后进先出，idx = 入队序号
			var dan: Dictionary = yu._you_ling_dan.pop_back()
			var pian := TAU * (float(idx) + 0.5) / float(shu) + 0.7
			var ban_c := luo_ban * sqrt((float(idx) + 0.5) / float(shu))
			var qi_wang_dian: Vector2 = luo_dian + Vector2.RIGHT.rotated(pian) * ban_c
			# 落点 = 葵花散布位（以落点散布中心为圆心铺满落点圈）
			_dui(Vector2(dan["dian"]).distance_to(qi_wang_dian) < 0.5,
					"#5 幽灵齐射/" + ming + "：第 %d 发落点在葵花散布位" % idx)
			_dui(absf(wrapf(float(dan["jiao"]) - (qi_wang_dian - qi).angle(), -PI, PI)) < 0.001,
					"#5 幽灵齐射/" + ming + "：第 %d 发弹道角 = 嘴尖→落点" % idx)
			yu._bao_you_ling_dan(dan)
			_dui_fx(_zhao_fx(&"jn_you_ling_qi_she"), float(dan["jiao"]), Vector2(dan["dian"]),
					"#5 幽灵齐射/" + ming + "（弹道角 %.2f）" % float(dan["jiao"]))
			idx -= 1
	yu._you_ling_dan.clear()

	# ---- #10a 石化之瞳：瞳光锥按释放方向转，前摇里拧朝向也跟手 ----
	var ba: YuNpc = _zao_npc(3.0, yu.global_position + Vector2(300.0, 0.0))
	for xiang in fang_list:
		var fang: Vector2 = xiang[0]
		var ming: String = xiang[1]
		await _qing_fx()
		if not is_instance_valid(ba):
			ba = _zao_npc(3.0, yu.global_position + Vector2(300.0, 0.0))
		var ju: float = yu._zhuan_shu_zhi(shi_hua, &"ban_jing", 1) * yu._shen_wei()
		ba.global_position = yu.global_position + fang * ju * 0.9  # 放在扇形远端，别落进嘴圈
		yu.fang_xiang = fang
		var fang_cheng: bool = yu._shi_fang_shi_hua(shi_hua, 1)
		yu.fang_xiang = Vector2.ZERO
		_dui(fang_cheng, "#10a 石化之瞳/" + ming + "：扇形内有目标，释放成功")
		var tong := _zhao_fx(&"jn_shi_hua_zhi_tong")
		_dui_fx(tong, fang.angle(), yu.global_position, "#10a 石化之瞳前摇/" + ming)
		# 前摇 0.6 秒里站桩但朝向跟手：拧到另一个角，瞳光要跟着转
		var ning := fang.angle() + 0.7
		yu.dang_qian_jiao = ning
		yu._geng_xin_zhuan_shu(0.0)
		_dui(tong != null and is_instance_valid(tong)
				and absf(wrapf(tong.rotation - ning, -PI, PI)) < 0.001,
				"#10a 石化之瞳/" + ming + "：前摇中拧朝向，瞳光跟手")
		yu._qu_xiao_shi_fang()
	if is_instance_valid(ba):
		ba.queue_free()
		ba = null
	await get_tree().process_frame

	# ---- #23 鲲吞天地：吸水漩涡涡心每帧贴嘴尖 ----
	await _qing_fx()
	var sw: float = yu._shen_wei()
	ba = _zao_npc(3.0, yu.global_position + Vector2(sw * 2.0, 0.0))
	var fang_cheng: bool = FEN_YU._shi_fang_kun_tun(yu, kun, 1)
	_dui(fang_cheng, "#23 鲲吞天地：附近有可吞的鱼，释放成功")
	yu.set_meta(FEN_YU.META_KUN_QIAN_YAO, 0.001)  # 蓄力 2 秒直接快进到开窗
	FEN_YU._geng_xin_kun_tun(yu, kun, 0.01)
	var xuan := _zhao_fx(&"kun_tun")
	_dui(xuan != null, "#23 鲲吞天地：吸水窗口打开，漩涡特效存在")
	_dui(xuan != null and xuan.global_position.distance_to(yu.zui_jian_dian()) < 8.0,
			"#23 鲲吞天地：开窗瞬间涡心在嘴尖")
	yu.global_position += Vector2(150.0, -90.0)  # 玩家游走后再 tick：涡心要跟着嘴走
	FEN_YU._geng_xin_kun_tun(yu, kun, 0.01)
	_dui(xuan != null and is_instance_valid(xuan)
			and xuan.global_position.distance_to(yu.zui_jian_dian()) < 8.0,
			"#23 鲲吞天地：玩家游走后涡心仍贴嘴尖（每帧更新）")
	yu.set_meta(FEN_YU.META_KUN_XI_SHUI, 0.0)
	yu.set_meta(FEN_YU.META_KUN_QIAN_YAO, 0.0)
	yu.set_meta(FEN_YU.META_KUN_MU_BIAO, [])
	if yu.has_meta(FEN_YU.META_KUN_XUAN):
		yu.remove_meta(FEN_YU.META_KUN_XUAN)
	if is_instance_valid(ba):
		ba.queue_free()
		ba = null

	# ---- #23b 批次 8 跟随（2026-12-01）：鲸鲨三形态专属技特效贴着玩家走 ----
	# 北冥巨鲲：鲲吞天地蓄力光 gen_sui 贴身（出生点=鱼身中心，偏移恒零，翻身不错位）
	await _qing_fx()
	ba = _zao_npc(3.0, yu.global_position + Vector2(sw * 2.0, 0.0))
	var qian_cheng: bool = FEN_YU._shi_fang_kun_tun(yu, kun, 1)
	_dui(qian_cheng, "#23b 鲲吞天地：附近有可吞的鱼，蓄力释放成功")
	var qian_guang := _zhao_fx(&"jn_kun_tun_tian_di")  # 批次27：本体层换序列帧贴图键
	_dui(qian_guang != null, "#23b 鲲吞天地：蓄力光特效存在")
	yu.global_position += Vector2(120.0, 60.0)
	await get_tree().process_frame
	await get_tree().process_frame  # gen_sui 包壳每帧 _process 贴目标
	_dui(qian_guang != null and is_instance_valid(qian_guang)
			and qian_guang.global_position.distance_to(yu.global_position) < 8.0,
			"#23b 鲲吞天地：蓄力 2 秒里玩家游走，蓄力光跟着鱼身走")
	yu.set_meta(FEN_YU.META_KUN_QIAN_YAO, 0.0)
	await _qing_fx()
	# 原初利维坦：深渊漩涡涡心每帧贴嘴尖（fen_yu 模块直调，不吃形态门槛）
	var xuan_wo: NengLi = load("res://data/nengli/shen_yuan_xuan_wo.tres")
	var la_ba := _zao_npc(2.0, yu.global_position + Vector2(-sw * 3.0, 0.0))
	var xw_cheng: bool = FEN_YU._shi_fang_xuan_wo(yu, xuan_wo, 1)
	_dui(xw_cheng, "#23b 深渊漩涡：附近有鱼，释放成功")
	var xw_tex := _zhao_fx(&"jn_shen_yuan_xuan_wo")
	_dui(xw_tex != null and xw_tex.global_position.distance_to(yu.zui_jian_dian()) < 8.0,
			"#23b 深渊漩涡：开窗瞬间涡心在嘴尖")
	yu.global_position += Vector2(-140.0, 80.0)
	FEN_YU._geng_xin_xuan_wo(yu, xuan_wo, 0.01)
	_dui(xw_tex != null and is_instance_valid(xw_tex)
			and xw_tex.global_position.distance_to(yu.zui_jian_dian()) < 8.0,
			"#23b 深渊漩涡：玩家游走后涡心仍贴嘴尖（每帧更新）")
	yu.set_meta(FEN_YU.META_XUAN_WO_SHENG_YU, 0.01)
	FEN_YU._geng_xin_xuan_wo(yu, xuan_wo, 0.01)  # 剩余 0.01s 一口扣完：收窗顺带清 META_XUAN_WO_TEX
	_dui(not yu.has_meta(FEN_YU.META_XUAN_WO_TEX), "#23b 深渊漩涡：收窗后特效 meta 清掉")
	if is_instance_valid(la_ba):
		la_ba.queue_free()
	if is_instance_valid(ba):
		ba.queue_free()
		ba = null
	await _qing_fx()
	# 北冥巨鲲被动：仙山之背常驻脉冲 gen_sui 贴身（3 秒资源窗口里游走不掉队）
	var xian: NengLi = load("res://data/nengli/xian_shan_zhi_bei.tres")
	if yu.has_meta(&"texiao_aur_xian_shan_zhi_bei"):
		yu.remove_meta(&"texiao_aur_xian_shan_zhi_bei")  # 清节流时间戳：本用例自己控触发时机
	FEN_YU.geng_xin(yu, xian, 0.01)  # aur_ma_chong 首轮必触发
	var shan_huan: Variant = yu.get_meta(&"dan_guang_huan_xian_shan_zhi_bei", null)
	_dui(shan_huan != null and is_instance_valid(shan_huan),
			"#23b 仙山之背：淡光环已挂（批次27 被动视觉简化为淡光环）")
	yu.global_position += Vector2(90.0, -70.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_dui(shan_huan != null and is_instance_valid(shan_huan)
			and (shan_huan as Node2D).global_position.distance_to(yu.global_position) < 8.0,
			"#23b 仙山之背：玩家游走后淡光环仍贴着鱼身（挂在持有者身上随走）")
	await _qing_fx()
	if yu.has_meta(&"texiao_aur_xian_shan_zhi_bei"):
		yu.remove_meta(&"texiao_aur_xian_shan_zhi_bei")  # 清节流时间戳，不影响别的用例
	await get_tree().process_frame
	await _qing_fx()

	# ---- #4 孔雀幻影：连放不叠上一发的虹彩环 ----
	yu._shi_fang_kong_que(kong_que, 1)
	var huan_yi: Node2D = _zhao_fx(&"jn_kong_que_huan_ying")
	_dui(huan_yi != null, "#4 孔雀幻影：首发生出虹彩环")
	TeXiaoKu._quan_ju_cd.erase(&"jn_kong_que_huan_ying")  # 批次 11：本用例专门测同键二连放，清掉首发的 CD 预热
	yu._shi_fang_kong_que(kong_que, 1)
	var huan_er: Node2D = _zhao_fx(&"jn_kong_que_huan_ying")
	_dui(huan_yi != null and huan_er != null and huan_yi != huan_er, "#4 孔雀幻影：连放出的是新节点")
	_dui(huan_yi != null and is_instance_valid(huan_yi)
			and ((huan_yi is PixelVfxNode and huan_yi.stopping) or huan_yi.is_queued_for_deletion()),
			"#4 孔雀幻影：连放时上一发被收掉（批次27 贴图节点直接回收）")
	_dui(_shu_fx(&"jn_kong_que_huan_ying") == 1, "#4 孔雀幻影：场上在播的虹彩环只有 1 条")
	_dui(yu._kong_que_ying.size() == 2, "#4 孔雀幻影：幻影节点 2 个，不累积")
	yu._qu_xiao_shi_fang()
	await _qing_fx()

	# ---- #2 千眼齐射（批次 4 拖动扇形）：3 道电束均匀铺满 ±35° 扇形（空道也照射），
	#      每道各自命中「离束轴最近且在 12° 容差内」的靶 ----
	var qian_yan: NengLi = load("res://data/nengli/qian_yan_qi_she.tres")
	await _qing_fx()
	yu.fang_xiang = Vector2.RIGHT
	var ban_jiao: float = qian_yan.dang_zhi(&"ban_jiao", 1)  # 半角 35°
	var yan_ba: Array[YuNpc] = []
	var mu_shu := 3
	var yan_wei: Array[Vector2] = []
	for i in mu_shu:
		var jiao := deg_to_rad(-ban_jiao + 2.0 * ban_jiao * (float(i) + 0.5) / float(mu_shu))
		yan_wei.append(Vector2.RIGHT.rotated(jiao) * (150.0 + 30.0 * float(i)))
	yan_wei.append(Vector2.RIGHT.rotated(deg_to_rad(ban_jiao + 25.0)) * 220.0)  # 扇形外：不吃电
	for i in yan_wei.size():
		yan_ba.append(_zao_npc(3.0, yu.global_position + yan_wei[i]))
	var qy_cheng: bool = ZONG_YU._shi_fang_qian_yan_qi_she(yu, qian_yan, 1)
	yu.fang_xiang = Vector2.ZERO
	_dui(qy_cheng, "#2 千眼齐射：扇形内有靶，释放成功")
	_dui(_shu_fx(&"jn_qian_yan_qi_she") == mu_shu,
			"#2 千眼齐射：铺满 %d 道电束（空道也照射）" % mu_shu)
	for i in yan_wei.size():
		var ba_i := yan_ba[i]
		var zhong: bool = ba_i.dian_ma > 0.0
		var gai: bool = i < mu_shu
		_dui(zhong == gai, "#2 千眼齐射：第 %d 只靶%s被电到（电麻 %.1f）"
				% [i + 1, "" if gai else "不", ba_i.dian_ma])
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if not is_instance_valid(jie) or jie.get_meta(&"texiao_key", &"") != &"jn_qian_yan_qi_she":
			continue
		# 批次 4：电束沿束轴均匀排布（不再逐道转向玩家→目标）
		var cha := 999.0
		for i in mu_shu:
			var jiao := deg_to_rad(-ban_jiao + 2.0 * ban_jiao * (float(i) + 0.5) / float(mu_shu))
			cha = minf(cha, absf(wrapf(jie.rotation - jiao, -PI, PI)))
		_dui(cha < 0.01, "#2 千眼齐射：电束沿束轴排布（rotation %.3f）" % jie.rotation)
	for ba_i in yan_ba:
		if is_instance_valid(ba_i):
			ba_i.queue_free()
	await get_tree().process_frame

	# ---- #18 超压水刀 / 空间裂缝（批次 D）：刃口按释放方向转，铺满判定射线 ----
	var chao_ya: NengLi = load("res://data/nengli/chao_ya_shui_dao.tres")
	var kong_jian: NengLi = load("res://data/nengli/kong_jian_lie_feng.tres")
	for xiang in fang_list:
		var fang: Vector2 = xiang[0]
		var ming: String = xiang[1]
		await _qing_fx()
		yu.fang_xiang = fang
		yu._shi_fang_chao_ya_shui_dao(chao_ya, 1)
		var ju_li: float = minf(yu._zhuan_shu_zhi(chao_ya, &"ban_jing", 1) * yu._shen_wei(),
				yu.ti_chang() * 3.0)  # 批次 5：刀长位移上限体长×3（与 _fang_shui_dao 同口径）
		yu._fang_shui_dao()
		yu.fang_xiang = Vector2.ZERO
		_dui_fx(_zhao_fx(&"jn_chao_ya_shui_dao"), fang.angle(), yu.zui_jian_dian() + fang * ju_li * 0.5,
				"#18 超压水刀/" + ming)  # 批次 6：刃从嘴尖喷出，特效中心 = 嘴尖 + 半射程

		await _qing_fx()
		yu.fang_xiang = fang
		yu._shi_fang_kong_jian(kong_jian, 1)
		yu.fang_xiang = Vector2.ZERO
		var ju_kj: float = minf(yu._zhuan_shu_zhi(kong_jian, &"ban_jing", 1) * SHU_ZHI_CE.JI_NENG_FAN_WEI_BEI * yu._shen_wei(),
				yu.ti_chang() * 3.0)  # 批次 3：释放端乘范围乘数；批次 5：位移上限体长×3
		_dui_fx(_zhao_fx(&"jn_kong_jian_lie_feng"), fang.angle(), yu.zui_jian_dian() + fang * ju_kj * 0.5,
				"空间裂缝/" + ming)  # 批次 6：普通释放起点 = 嘴尖（_miao_zhun_qi_dian），中心 = 嘴尖 + 半射程
	await _qing_fx()

	# ---- A6 旧特效清仓（2026-11-27）：鲸鲨专属技不再直调旧 4 帧特效 ----
	for lu in ["res://scripts/zhuan_shu_ku/fen_yu.gd"]:
		var jiao_ben: GDScript = load(lu)
		_dui(jiao_ben.source_code.find("TE_XIAO") < 0,
				"A6 清仓：%s 不再引用旧特效" % lu.get_file())

	# ---- 特效时长对齐技能窗口（2026-11-27 实机反馈：技能还在生效、特效已经播完）----
	var kuo: Node2D = Node2D.new()
	add_child(kuo)
	var dan: Node = TeXiaoKu.bo_ming(&"kun_tun", kuo, Vector2.ZERO, 200.0, {"chi_xu": 5.0})
	_dui(dan != null and not bool(dan.get("loop")), "时长：kun_tun 默认仍是单次片（老调用点语义不变）")
	TeXiaoKu._quan_ju_cd.erase(&"kun_tun")  # 批次 11：同键二连（单次片→循环片改造验证），清首调预热
	var xun: Node = TeXiaoKu.bo_ming(&"kun_tun", kuo, Vector2.ZERO, 200.0, {"chi_xu": 5.0, "xun_huan": true})
	_dui(xun != null and bool(xun.get("loop")), "时长：xun_huan 把单次片改成循环")
	await get_tree().create_timer(2.8).timeout  # Ultra 版 kun_tun_tian_di：本体 1.35 秒 + Ultra 余烬 1.15 秒 ≈ 2.5 秒才收掉
	_dui(dan == null or not is_instance_valid(dan), "时长：单次片本体播完 + Ultra 余烬散尽（约 2.8 秒）后已自毁")
	_dui(is_instance_valid(xun) and not xun.is_queued_for_deletion(), "时长：循环片过了片长仍在场")
	if is_instance_valid(xun):
		xun.queue_free()
	# 技能层：窗口型技能的特效要循环到窗口结束
	yu._shi_fang_kuang_bao(load("res://data/nengli/kuang_bao_si_yao.tres"), 1)
	var bao: Node = _zhao_fx(&"jn_kuang_bao_si_yao")
	_dui(bao != null and _shi_xun_huan_pian(bao), "时长：狂暴撕咬怒气罩身是循环片")
	yu._shi_fang_xue_xing(load("res://data/nengli/xue_xing_kuang_re.tres"), 1)
	var wu: Node = _zhao_fx(&"jn_xue_xing_kuang_re")
	_dui(wu != null and _shi_xun_huan_pian(wu), "时长：血腥狂热血雾是循环片")
	yu._kuang_bao_sheng_yu = 0.0
	yu._xue_xing_sheng_yu = 0.0
	await _qing_fx()
	kuo.queue_free()
	# ---- 萤聚成龙：新库主体特效跟着玩家撑满时长，分身不再画玩家帧残影（2026-11-27 实机反馈）----
	_dui(LAN_YU.shi_fang(yu, load("res://data/nengli/ying_ju_cheng_long.tres"), 1), "萤聚成龙：释放成功")
	var zhu = yu.get_meta(&"zs_lan_yu_ying_ju_zhu") if yu.has_meta(&"zs_lan_yu_ying_ju_zhu") else null
	_dui(zhu != null and is_instance_valid(zhu), "萤聚成龙：新库主体特效在场")
	await get_tree().process_frame
	await get_tree().process_frame
	if zhu != null and is_instance_valid(zhu):
		_dui(absf(zhu.global_position.x - yu.global_position.x) < 2.0, "萤聚成龙：主体特效跟着玩家")
	var fen: Array = yu.get_meta(&"zs_lan_yu_ying_ju_fen_shen", [])
	_dui(fen.size() == 5, "萤聚成龙：5 个分身仍在环绕")
	var hua_jiu := 0
	for n in fen:
		if is_instance_valid(n) and (n as Sprite2D).texture != null:
			hua_jiu += 1
	_dui(hua_jiu == 0, "萤聚成龙：分身不再画玩家帧残影")
	LAN_YU._qing_fen_shen(yu)
	_dui(not yu.has_meta(&"zs_lan_yu_ying_ju_zhu"), "萤聚成龙：清场后主体特效引用已清")
	await _qing_fx()

	# ---- Gemini 第二批接线（2026-11-27）：旧 v2 键改走新库 + 尺寸校准 + 孔雀幻影光环 ----
	var qi_wang := {
		&"jn_kuang_bao_zhua": "kuang_bao_zhao_ying", &"lei_bao_lei": "lei_bao_luo_lei",
		&"jn_dian_gan": "dian_gan_ming_zhong", &"jn_du_puddle": "du_tan",
		&"jin_hua_bao_fa": "jin_hua_liang_xiang", &"kong_que_huan_ying_aura": "kong_que_huan_ying_aura"}
	var kuo2: Node2D = Node2D.new()
	add_child(kuo2)
	for jiu_jian in qi_wang:
		var xin_id: String = qi_wang[jiu_jian]
		_dui(VfxManager.ALL_IDS.has(xin_id), "新库注册：%s 在 ALL_IDS" % xin_id)
		_dui(TeXiaoKu.xin_ku_id(jiu_jian) == xin_id, "键映射：旧键 %s → %s" % [jiu_jian, xin_id])
		var kuan_c := 120.0 if jiu_jian != &"kong_que_huan_ying_aura" else 300.0
		var jie_c: Node = TeXiaoKu.bo_ming(jiu_jian, kuo2, Vector2.ZERO, kuan_c)
		var zai: bool = jie_c != null and is_instance_valid(jie_c) and jie_c.get_meta(&"texiao_key", &"") == jiu_jian
		_dui(zai, "新库播放：旧键 %s 场上节点带同名 texiao_key" % jiu_jian)
		if zai:
			var bei: float = jie_c.scale.x
			_dui(absf(bei - kuan_c / TeXiaoKu.XIN_KU_JI_ZHUN) < 0.001,
					"尺寸：%s 节点缩放 = 目标宽 ÷ 150（实测 %.3f）" % [jiu_jian, bei])
			if jiu_jian == &"jn_du_puddle":
				# 毒潭设计半径 60：缩放后画面边缘半径 = 传入宽 × 0.4（调用点传体宽 × 0.8 → 画面直径 0.64 体长）
				_dui(absf(60.0 * bei - kuan_c * 0.4) < 0.01,
						"尺寸：毒潭画面半径 = 传入宽 × 0.4（宽 %.0f → 半径 %.1f）" % [kuan_c, 60.0 * bei])
			if jiu_jian == &"kong_que_huan_ying_aura":
				_dui(bool(jie_c.get("loop")), "孔雀幻影光环：库片默认是循环片")
			jie_c.queue_free()
	await get_tree().process_frame
	kuo2.queue_free()
	# 幻影拖尾残影（批次 4，用户反馈 #6）：旧循环光环已删；_geng_xin_kong_que 每 0.12s
	# 给每条幻影拍 1 张渐隐快照（TeXiaoKu.can_ying）
	var kong_que_n: NengLi = load("res://data/nengli/kong_que_huan_ying.tres")
	yu._shi_fang_kong_que(kong_que_n, 1)
	var ying_shu := 0
	var huan_shu := 0
	for ying in yu._kong_que_ying:
		if is_instance_valid(ying):
			ying_shu += 1
			for zi in ying.get_children():
				if zi is PixelVfxNode and (zi as PixelVfxNode).vfx_id == "kong_que_huan_ying_aura" \
						and (zi as PixelVfxNode).loop:
					huan_shu += 1
	_dui(ying_shu == 2, "孔雀幻影：放出 2 条幻影（实测 %d）" % ying_shu)
	_dui(huan_shu == 0, "孔雀幻影：旧循环光环已删（实测 %d 个）" % huan_shu)
	var gen := yu.get_parent()
	var qian_zi := gen.get_child_count() if gen != null else 0
	yu._geng_xin_kong_que(0.2)  # 计时 0.2 > 0.12：必拍快照
	var hou_zi := gen.get_child_count() if gen != null else 0
	_dui(hou_zi > qian_zi, "孔雀幻影：拖尾残影生效（快照节点 %d → %d）" % [qian_zi, hou_zi])
	yu._qing_kong_que_ying()
	await get_tree().process_frame
	var can_huan := 0
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if is_instance_valid(jie) and jie.get_meta(&"texiao_key", &"") == &"kong_que_huan_ying_aura":
			can_huan += 1
	_dui(can_huan == 0, "孔雀幻影光环：清场后不留常驻光环")

	# ---- #26 范围填充（2026-11-28）：单份封顶、多份小特效填满范围、小尺寸直通 ----
	await _qing_fx()
	# 撒：kuan 2250px → 单份封顶 225px（XIN_KU_JI_ZHUN × TIAN_FENG_DING_BEI），
	# 份数 = min(ceil(2250/225)+2, 10) = 10；第 0 份当场播，其余份按 TIAN_JIAN_GE 逐份错开
	var tian_a: Node2D = TeXiaoKu.bo_ming(&"kong_que", self, Vector2(320.0, 240.0), 2250.0,
			{"chi_xu": 2.0, "tian": &"san", "tian_kuan": 2250.0})
	_dui(tian_a != null, "填充：第 0 份当场播（返回值照旧给调用方判空/旋转）")
	# 错开机制：其余份走 SceneTreeTimer，最早也要下一帧才出现 → 第 0 份当场绝无可能全量铺出。
	# 不数「恰好 1」：门禁负载下上一段残留的 S 级加料节点何时进组不可控，恒成立的是「< 10」
	_dui(_shu_fx(&"kong_que") < 10, "填充：第 0 份当场播，其余份还没到点（错开，现场 %d 条 < 10）" % _shu_fx(&"kong_que"))
	# 单份封顶的本质证据：要的是 2250px 宽，第 0 份只给 1.5（= 封顶 225px），旧路径会是 15.0
	_dui(tian_a is PixelVfxNode and absf((tian_a as PixelVfxNode).effect_scale - 1.5) < 1e-3,
			"填充：kuan 2250 的单份只放大到 1.5（封顶 225px），不再整体拉大")
	await _qing_fx()
	# 撒（ci_chang 无加料）：kuan 2250 → 份数 = min(ceil(2250/225)+2, 10) = 10
	TeXiaoKu.bo_ming(&"ci_chang", self, Vector2(0.0, 0.0), 2250.0,
			{"chi_xu": 2.0, "tian": &"san", "tian_kuan": 2250.0})
	# 延迟份走计时器：帧率无关地轮询到位（最多 ~1 秒；chi_xu 2 秒够用），不再赌墙钟
	var san_shu := 0
	for i in 60:
		san_shu = _shu_fx(&"ci_chang")
		if san_shu == 10:
			break
		await get_tree().process_frame
	_dui(san_shu == 10, "填充：san 2250 圈内撒满 10 份（封顶 TIAN_ZUI_DUO）")
	await _qing_fx()
	# 线：tian_kuan 1800 → 份数 = min(ceil(1800/(225×0.9)), 10) = 9，沿 +x 每 202.5px 一份
	TeXiaoKu.bo_ming(&"deng_li_zi", self, Vector2(600.0, 400.0), 900.0,
			{"chi_xu": 2.0, "tian": &"xian", "tian_kuan": 1800.0, "tian_jiao": 0.0})
	var xian_shu := 0
	for i in 60:
		xian_shu = _shu_fx(&"deng_li_zi")
		if xian_shu == 9:
			break
		await get_tree().process_frame
	_dui(xian_shu == 9, "填充：xian 1800px 沿线铺 9 份")
	var x_lie: Array = []
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if is_instance_valid(jie) and not jie.is_queued_for_deletion() \
				and jie.get_meta(&"texiao_key", &"") == &"deng_li_zi" \
				and not (jie is PixelVfxNode and (jie as PixelVfxNode).stopping):
			x_lie.append((jie as Node2D).global_position.x)
	x_lie.sort()
	_dui(x_lie.size() == 9 and absf(x_lie[0] - 600.0) < 1.0 and absf(x_lie[8] - 2220.0) < 1.0,
			"填充：xian 各份沿 +x 每 202.5px 一份（首 %.1f 末 %.1f）" % [x_lie[0] if x_lie.size() > 0 else -1.0,
					x_lie[8] if x_lie.size() > 8 else -1.0])
	await _qing_fx()
	# 圈：直径 1800（半径 900）→ 圈周铺 min(ceil(TAU×900/180), 10) = 10 份，每份离圆心 ≈ 半径
	var quan_ding: Node2D = TeXiaoKu.bo_ming(&"ci_chang", self, Vector2(0.0, 0.0), 1800.0,
			{"chi_xu": 2.0, "tian": &"quan", "tian_kuan": 1800.0})
	_dui(quan_ding != null, "填充：夹具——ci_chang 特效资源在（磁场照得到圈周份）")
	var quan_shu := 0
	for i in 60:
		quan_shu = _shu_fx(&"ci_chang")
		if quan_shu == 10:
			break
		await get_tree().process_frame
	_dui(quan_shu == 10, "填充：quan 半径 900 圈周铺满 10 份")
	var ban_jing_dui := true
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if is_instance_valid(jie) and not jie.is_queued_for_deletion() \
				and jie.get_meta(&"texiao_key", &"") == &"ci_chang" \
				and not (jie is PixelVfxNode and (jie as PixelVfxNode).stopping) \
				and absf((jie as Node2D).global_position.length() - 787.5) > 3.0:
			ban_jing_dui = false
	_dui(ban_jing_dui, "填充：quan 的 10 份撒在半径 787.5 的圈周上（批次 6 份中心内收半份宽 112.5，外缘贴齐判定圈 ±3px）")
	await _qing_fx()
	# 小尺寸直通：kuan 120 没超单份封顶 → 单条普通播放，不铺延迟份
	# （san 填充最少 3 份，当场 < 3 即没在铺；不数「恰好 1」，防上一段加料残留进组时序抖动）
	TeXiaoKu.bo_ming(&"kong_que", self, Vector2(320.0, 240.0), 120.0,
			{"tian": &"san", "tian_kuan": 120.0})
	var zhi_tong_shu := _shu_fx(&"kong_que")
	_dui(zhi_tong_shu < 3, "填充：kuan 120 未超单份封顶 → 直通单条不填充（当场 %d 条 < 3）" % zhi_tong_shu)
	await _qing_fx()

	print("Results: %d passed, %d failed" % [passed, failed])
	# 收卷手续：先停声，再整树暂停（等的过程中没人能放新声音），墙钟 0.6 秒后退出
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	var jie_guo := 1 if failed > 0 else 0
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
