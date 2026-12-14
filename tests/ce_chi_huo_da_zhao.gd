extends Node2D
# 帮吃大招（2026-11-28）：6 条「没伤害、没感觉」的主动技改成帮玩家吃
#   A 放电麻痹：窗口里被电软的鱼进嘴圈免门槛整吞；首领/鱼王不吞；窗口到点失效
#   B 极速突进：冲刺途中贴身擦过、吞得下的鱼直接吞；太远/太大/窗口外不吞
#   C 唤风：前方锥形里吞得下的鱼和肉块被卷向玩家，进嘴圈照常吞
#   D 弱点洞察：咬中锁定目标每口额外撕一块肉；没锁定不撕
#   E 鬼火引路：命中后不散，魅惑的鱼被引到嘴前；免门槛整吞登记与到点清理
#   F 深渊漩涡：每秒从圈内每条普通鱼身上撕一块肉，肉块被卷向玩家；首领不撕
#   G 新特效 2 条入新库 + 4 条大招进加料表
#   H 磁吸 / 漩涡 / 唤风 / 深渊漩涡的落点 = 嘴尖（进化形态嘴不在中心，拉到中心会卡在身体里）
#   I 12 条「没用」技能改成帮吃：磁场护壁/孔雀幻影/雷暴召唤/太岁割肉/棘冠反甲/近身即麻/蛇发喷毒/
#     电感受器（等离子齐射/星传播散在 ce_zhuanshu_lan_yu，雷眼锁定在 ce_zhuanshu_zong_yu）
# 运行：Godot --headless --path . res://tests/ce_chi_huo_da_zhao_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const FEN_YU := preload("res://scripts/zhuan_shu_ku/fen_yu.gd")
const YE_DENG := preload("res://scripts/zhuan_shu_ku/ye_deng_long_yu.gd")

var passed := 0
var failed := 0


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确体型
	await _pao()
	# 掐断的流要墙钟时间才被音频线程释放引用——直接 quit 会偶发报「resources still in use」（咬 / 吞 / 放技能三个音效）
	# = 门禁红（实测 6 跑 3 红）。停声后整棵树暂停，不再有人放新声音；计时器暂停下照样到点退出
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
	# 定住的靶鱼：关 AI、不游走，先定住再进树（同 ce_panding._zao_yu）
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


func _rou_shu() -> int:
	return get_tree().get_nodes_in_group("rou_kuai").size()


func _you_te_xiao(jian: StringName) -> bool:
	for m in get_tree().get_nodes_in_group(&"xiang_su_te_xiao"):
		if m.has_meta(&"texiao_key") and StringName(String(m.get_meta(&"texiao_key"))) == jian:
			return true
	return false


func _qing_chang() -> void:
	for n in get_tree().get_nodes_in_group("yu_npc"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("rou_kuai"):
		n.queue_free()
	await get_tree().process_frame


func _xin_yu(ti_xing: float = 5.0) -> Yu:
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 5
	ZhangBen.dang_qian_ti_xing = ti_xing
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(600.0, 400.0)
	yu.zi_dong_yao_ji = false
	yu.wudi = true  # 靶鱼压在身上：免疫接触伤，只测吞
	add_child(yu)
	yu.set_process(false)  # 计时全部手动驱动
	await get_tree().process_frame
	await get_tree().physics_frame
	yu.scale = yu._ti_xing_vector()
	return yu


func _pao() -> void:
	# ---- G：新特效入新库 + 加料表 ----
	_dui(VfxManager.ALL_IDS.has("tun_shi_bao_fa") and VfxManager.ALL_IDS.has("si_lie_rou_kuai"),
			"新库登记：tun_shi_bao_fa / si_lie_rou_kuai 都在 ALL_IDS")
	_dui(String(TeXiaoKu.xin_ku_id(&"tun_shi_bao_fa")) == "tun_shi_bao_fa"
			and String(TeXiaoKu.xin_ku_id(&"si_lie_rou_kuai")) == "si_lie_rou_kuai",
			"TeXiaoKu 映射：两个新键都能解析到新库 id")
	var jia := true
	for id in ["fang_dian_ma_bi", "ji_su_tu_jin", "ruo_dian_dong_cha", "gui_huo_yin_lu"]:
		if not VfxManager.DA_ZHAO_JIA_LIAO.has(id):
			jia = false
	_dui(jia, "大招加料表：放电 / 极速 / 弱点洞察 / 鬼火引路 4 条都在表里")
	var mo: PixelVfxNode = VfxManager.play_vfx(self, "tun_shi_bao_fa", Vector2.ZERO)
	_dui(mo != null and mo.vfx_id == "tun_shi_bao_fa", "tun_shi_bao_fa 能建出来")
	if mo != null:
		mo.queue_free()

	# ---- A：放电麻痹 → 电软整吞 ----
	await _qing_chang()
	var yu: Yu = await _xin_yu(3.0)
	ZhangBen.dang_qian_ti_xing = 3.0  # 留回血空间
	var dian: NengLi = load("res://data/nengli/fang_dian_ma_bi.tres")
	ZhangBen.xuan_neng_li(dian)
	var dian_da := _zao_yu(20.0, yu.position)  # 比玩家大得多：平时吞不动
	var dian_yuan := _zao_yu(20.0, yu.position + Vector2(600.0, 0.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(not _mei_le(dian_da), "放电前基线：20 级大鱼压在嘴上也不吞（门槛照旧）")
	_dui(yu.shi_fang_zhu_dong(dian), "放电麻痹释放成功")
	_dui(dian_da.zai_kong_zhi() and not dian_yuan.zai_kong_zhi(), "嘴上的大鱼被电晕，600px 外不受影响")
	_dui(is_equal_approx(yu._fang_dian_tun_chuang, ZhangBen.YUN_XUAN_SHI_CHANG),
			"放电后开「电软整吞」窗口（= 失控时长）")
	var ti_qian := ZhangBen.dang_qian_ti_xing
	await get_tree().physics_frame
	await get_tree().physics_frame  # 等嘴圈重叠表刷新
	yu._chi_zui_bian()
	_dui(_mei_le(dian_da), "放电窗口里：被电软的大鱼进嘴圈直接整吞")
	_dui(ZhangBen.dang_qian_ti_xing > ti_qian, "技能整吞照常回体型（%.2f → %.2f）"
			% [ti_qian, ZhangBen.dang_qian_ti_xing])
	_dui(not VfxImpact.shan_cd_zai(&"chi") and not VfxImpact.fan_se_zhong(get_tree()),
			"吃来源闪白已退役：技能整吞不置 CD、不闪白（批次 79），整吞收益照常（见上条体型断言）")
	var dian_boss := _zao_yu(20.0, yu.position)
	dian_boss.shi_boss = true
	dian_boss._yun_xuan_ji_shi = 2.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(not _mei_le(dian_boss), "放电窗口里首领照样不整吞")
	dian_boss.queue_free()
	yu._geng_xin_zhuan_shu(ZhangBen.YUN_XUAN_SHI_CHANG + 0.1)
	_dui(is_zero_approx(yu._fang_dian_tun_chuang), "电软整吞窗口到点归零")
	var dian_ruan := _zao_yu(20.0, yu.position)
	dian_ruan._yun_xuan_ji_shi = 2.0  # 还晕着，但窗口已过
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(not _mei_le(dian_ruan), "窗口过了：还晕着的鱼也不再免门槛")
	dian_ruan.queue_free()
	dian_yuan.queue_free()
	yu.queue_free()
	await get_tree().process_frame

	# ---- B：极速突进 → 贴身擦过直接吞 ----
	await _qing_chang()
	yu = await _xin_yu()
	ZhangBen.dang_qian_ti_xing = 4.0
	var ji: NengLi = load("res://data/nengli/ji_su_tu_jin.tres")
	ZhangBen.xuan_neng_li(ji)
	yu.zui_qu.monitoring = false  # 关嘴圈：本用例只测「贴身」这条新增通道
	var ji_tie := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 0.4, 0.0))
	var ji_da := _zao_yu(20.0, yu.position + Vector2(0.0, yu.ti_gao() * 0.4))
	var ji_yuan := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 2.0, 0.0))
	yu._ji_su_tie_shen_tun()
	_dui(not _mei_le(ji_tie), "没开极速：贴身的小鱼不走这条通道（基线）")
	_dui(yu.shi_fang_zhu_dong(ji), "极速突进释放成功")
	yu._ji_su_tie_shen_tun()
	_dui(_mei_le(ji_tie), "极速途中：贴身擦过、吞得下的小鱼直接吞")
	_dui(not _mei_le(ji_da), "极速途中：贴身的大鱼吞不下就不吞")
	_dui(not _mei_le(ji_yuan), "极速途中：2 倍体长外的小鱼不吞")
	yu._su_du_sheng_yu = 0.0
	var ji_tie2 := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 0.4, 0.0))
	yu._ji_su_tie_shen_tun()
	_dui(not _mei_le(ji_tie2), "极速结束：贴身通道关闭")
	ji_tie2.queue_free()
	ji_da.queue_free()
	ji_yuan.queue_free()
	yu.queue_free()
	await get_tree().process_frame

	# ---- C：唤风 → 前方锥形卷鱼卷肉 ----
	await _qing_chang()
	yu = await _xin_yu()
	var feng: NengLi = load("res://data/nengli/huan_feng.tres")
	yu._shi_fang_huan_feng(feng, 1)
	yu._huan_feng_fang = Vector2.RIGHT
	_dui(yu._huan_feng_sheng_yu > 0.0, "唤风开窗")
	var sw: float = yu._shen_wei()
	var feng_qian := _zao_yu(2.0, yu.position + Vector2(sw * 4.0, 0.0))
	var feng_hou := _zao_yu(2.0, yu.position + Vector2(-sw * 4.0, 0.0))
	var feng_da := _zao_yu(20.0, yu.position + Vector2(0.0, sw * 4.0))
	var feng_rou: RouKuai = load("res://scenes/RouKuai.tscn").instantiate()
	add_child(feng_rou)
	feng_rou.position = yu.position + Vector2(sw * 4.0, sw)
	feng_rou.piao_su = Vector2.ZERO
	var rou_qi := feng_rou.position
	await get_tree().process_frame
	yu._geng_xin_zhuan_shu(0.5)
	_dui(is_equal_approx(yu.position.distance_to(feng_qian.global_position), sw * 1.5),
			"唤风：前方 4 身位的小鱼 0.5 秒被卷近 2.5 身位（5 身位/秒）")
	_dui(is_equal_approx(yu.position.distance_to(feng_hou.global_position), sw * 4.0),
			"唤风：身后的鱼不卷")
	_dui(is_equal_approx(yu.position.distance_to(feng_da.global_position), sw * 4.0),
			"唤风：吞不下的鱼不卷")
	_dui(feng_rou.global_position.distance_to(yu.global_position) < rou_qi.distance_to(yu.global_position),
			"唤风：锥形里的肉块也被卷向玩家")
	yu._geng_xin_zhuan_shu(2.0)  # 卷到玩家身上
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(feng_qian), "唤风：被卷进嘴圈的鱼照常吞下")
	_dui(not _mei_le(feng_hou) and not _mei_le(feng_da), "唤风：身后/吞不下的鱼原样")
	feng_rou.queue_free()
	feng_hou.queue_free()
	feng_da.queue_free()
	yu.queue_free()
	await get_tree().process_frame

	# ---- D：弱点洞察 → 咬中锁定目标额外撕肉 ----
	await _qing_chang()
	yu = await _xin_yu()
	var ruo: NengLi = load("res://data/nengli/ruo_dian_dong_cha.tres")
	var yao := _zao_yu(4.8, yu.position + Vector2(85.0, 0.0))  # 咬击圈内；5 < 4.8×1.1 不会整吞
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	_dui(yu._shi_fang_ruo_dian(ruo, 1), "弱点洞察释放成功（视野里有鱼）")
	_dui(yu._ruo_dian_mu_biao == yao, "洞察锁定这条鱼")
	var rou0 := _rou_shu()
	yu._yao_ji_leng_que = 0.0
	_dui(yu._chang_shi_yao_ji(), "咬中锁定目标")
	_dui(_rou_shu() == rou0 + 1, "咬中锁定目标：额外撕下一块肉（%d → %d）" % [rou0, _rou_shu()])
	_dui(_you_te_xiao(&"si_lie_rou_kuai"), "撕肉播 si_lie_rou_kuai")
	var rou_lie := get_tree().get_nodes_in_group("rou_kuai")
	_dui(rou_lie.size() == rou0 + 1 and is_equal_approx((rou_lie[rou_lie.size() - 1] as RouKuai).ti_xing_liang, 0.5),
			"撕下的肉块携带 0.5 体型")
	yu._yao_ji_leng_que = 0.0
	_dui(yu._chang_shi_yao_ji(), "再咬一口")
	_dui(_rou_shu() == rou0 + 2, "每口一块：第二口再撕一块")
	yu._ruo_dian_sheng_yu = 0.0  # 洞察窗口结束
	yu._ruo_dian_mu_biao = null
	yu._yao_ji_leng_que = 0.0
	yu._chang_shi_yao_ji()
	_dui(_rou_shu() == rou0 + 2, "洞察结束后咬同一目标不再撕肉")
	yu.queue_free()
	await get_tree().process_frame

	# ---- E：鬼火引路 → 命中后引到嘴前 + 免门槛整吞 ----
	await _qing_chang()
	yu = await _xin_yu(3.0)
	ZhangBen.dang_qian_ti_xing = 3.0
	var gui: NengLi = load("res://data/nengli/gui_huo_yin_lu.tres")
	var gui_mu := _zao_yu(20.0, yu.position + Vector2(160.0, 0.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_dui(YE_DENG._shi_fang_gui_huo(yu, gui, 1), "鬼火引路施放成功")
	var gui_zhong := false
	for i in 40:
		YE_DENG._geng_gui_huo(yu, gui, 0.05)
		if gui_mu.you_zhuang_tai(&"mei_huo"):
			gui_zhong = true
			break
	_dui(gui_zhong, "鬼火命中：目标被魅惑")
	var zhuang = yu.get_meta(YE_DENG.META_GUI_HUO, null)
	var jin_yin := zhuang is Array and not (zhuang as Array).is_empty()
	if jin_yin:
		for tiao in (zhuang as Array):
			if not (tiao is Dictionary and tiao.has(&"sheng_yu")):
				jin_yin = false
	_dui(jin_yin, "命中后鬼火状态不散：进入引路段（批次 8 数组口径）")
	_dui(yu._ji_neng_tun_mian_jian.has(gui_mu.get_instance_id()), "命中即登记：这条鱼免门槛整吞")
	_dui(gui_mu.global_position.distance_to(yu.zui_jian_dian()) > 100.0, "落点改写前：鱼离嘴尖还远（对照）")
	YE_DENG._geng_gui_huo(yu, gui, 0.1)
	_dui(gui_mu._mei_huo_dian.is_equal_approx(yu.zui_jian_dian()), "引路段：魅惑落点每帧刷到玩家嘴尖")
	gui_mu.global_position = yu.position
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(gui_mu), "鬼火引路：被引到嘴边的大鱼免门槛整吞")
	YE_DENG._geng_gui_huo(yu, gui, 0.05)
	_dui(not yu.has_meta(YE_DENG.META_GUI_HUO), "目标被吃：鬼火状态清理")
	_dui(yu._ji_neng_tun_mian_jian.is_empty(), "目标被吃：免门槛登记清空")
	# 到点清理：魅惑 3 秒走完，鱼还活着也不再免门槛
	var gui_mu2 := _zao_yu(20.0, yu.position + Vector2(600.0, 0.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu.zhu_dong_leng_que.clear()
	_dui(YE_DENG._shi_fang_gui_huo(yu, gui, 1), "鬼火引路第二次施放")
	for i in 200:
		if gui_mu2.you_zhuang_tai(&"mei_huo"):
			break
		YE_DENG._geng_gui_huo(yu, gui, 0.05)
	_dui(gui_mu2.you_zhuang_tai(&"mei_huo"), "第二个目标被魅惑")
	YE_DENG._geng_gui_huo(yu, gui, 3.5)
	_dui(not yu.has_meta(YE_DENG.META_GUI_HUO), "魅惑到点：引路段结束、状态清理")
	gui_mu2.global_position = yu.position
	yu._geng_xin_zhuan_shu(3.6)
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(not _mei_le(gui_mu2), "魅惑到点后：大鱼不再免门槛")
	gui_mu2.queue_free()
	yu.queue_free()
	await get_tree().process_frame

	# ---- F：深渊漩涡 → 每秒撕肉 + 卷肉 ----
	await _qing_chang()
	yu = await _xin_yu()
	var xuan: NengLi = load("res://data/nengli/shen_yuan_xuan_wo.tres")
	sw = yu._shen_wei()
	var xuan_yu := _zao_yu(8.0, yu.position + Vector2(sw * 2.0, 0.0))  # 批次 5：漩涡半径封顶 1.5 体长；批次 6：撕肉带级数伤害，鱼加大防夹 0.5 下限
	var xuan_boss := _zao_yu(3.0, yu.position + Vector2(0.0, sw * 2.0))
	xuan_boss.shi_boss = true
	await get_tree().process_frame
	_dui(FEN_YU._shi_fang_xuan_wo(yu, xuan, 1), "深渊漩涡释放成功")
	rou0 = _rou_shu()
	FEN_YU._geng_xin_xuan_wo(yu, xuan, 1.0)
	_dui(_rou_shu() == rou0 + 1, "漩涡满 1 秒：圈内普通鱼被撕下一块肉（%d → %d）" % [rou0, _rou_shu()])
	_dui(is_equal_approx(xuan_yu.tixing, 8.0 - 0.5 - ZhangBen.ti_xing_shang_xian() * 0.5),
			"撕肉那一口掉 0.5 级 + 级数伤害（8.0 → %.2f）" % xuan_yu.tixing)
	_dui(is_equal_approx(xuan_boss.tixing, 3.0), "首领只拉不撕")
	var xuan_rou := get_tree().get_nodes_in_group("rou_kuai")[0] as RouKuai
	xuan_rou.piao_su = Vector2.ZERO
	xuan_rou.global_position = yu.global_position + Vector2(sw * 1.2, 0.0)  # 钉在圈内固定点：撕肉弹开落点带随机性，卷肉断言要确定性
	var rou_ju := xuan_rou.global_position.distance_to(yu.global_position)
	FEN_YU._geng_xin_xuan_wo(yu, xuan, 0.5)
	_dui(xuan_rou.global_position.distance_to(yu.global_position) < rou_ju, "圈内的肉块被卷向玩家")
	FEN_YU._geng_xin_xuan_wo(yu, xuan, 4.0)
	_dui(is_zero_approx(float(yu.get_meta(FEN_YU.META_XUAN_WO_SHENG_YU, -1.0))), "漩涡 5 秒到点（剩余归零）")
	_dui(not yu.has_meta(FEN_YU.META_XUAN_WO_ROU_JI), "漩涡到点：撕肉节拍 meta 清掉")
	xuan_yu.queue_free()
	xuan_boss.queue_free()
	yu.queue_free()
	await get_tree().process_frame

	# ---- H：所有「拉向玩家」的落点 = 嘴尖（2026-11-28 玩家反馈「身体陷进去了」）----
	# 11-27 吃区挪到嘴尖后，磁吸 / 漩涡 / 唤风仍把鱼拉向身体中心：进化形态嘴离中心远，
	# 鱼到位也不进嘴圈，就卡在身体里。换深渊穿刺者 rig（嘴在最右、离中心最远的一档）实测
	await _qing_chang()
	yu = await _xin_yu()
	yu._geng_xin_jin_hua_rig(&"shen_yuan_chuan_ci_zhe")
	for i in 3:
		await get_tree().process_frame
	var rig := yu.get_node("YuRig") as YuRigYingLing
	_dui(rig.zai_bo(), "穿刺者 rig 已显示")
	yu._geng_xin_pan_ding_qu()
	var zui: Vector2 = yu.zui_jian_dian()
	var shen: Vector2 = yu.global_position
	var zui_ban: float = (yu.zui_qu.get_node("CollisionShape2D").shape as CircleShape2D).radius * yu.scale.x
	_dui(zui.distance_to(shen) > zui_ban * 1.1 and zui.x > shen.x,
			"对照：穿刺者嘴尖离身体中心 %.0f，嘴圈半径只有 %.0f（中心不在嘴圈里）" % [zui.distance_to(shen), zui_ban])
	_dui(yu.zui_qu.global_position.distance_to(zui) < 0.5, "嘴圈就在嘴尖上（拉到嘴尖 = 进嘴圈）")

	# H1 磁吸：压在身体里的小鱼朝嘴尖游并被吞下（旧行为：停在身体中心，永远进不了嘴圈）
	var ci := _zao_yu(2.0, shen + Vector2(-60.0, 40.0))
	ci.sudu = 3000.0
	ci.bei_xi = yu
	for i in 30:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(ci), "磁吸：身体里的小鱼被吸到嘴尖吞下，不再卡在身体里")
	# 吞不下的小鱼（5 > 4.8 吸、5 < 4.8×1.1 吞不下）会一直吸着走：它停在哪，落点就在哪
	var ci2 := _zao_yu(4.8, shen + Vector2(-60.0, 40.0))
	ci2.sudu = 3000.0
	ci2.bei_xi = yu
	for i in 30:
		await get_tree().process_frame
	_dui(not _mei_le(ci2) and ci2.global_position.distance_to(zui) < 5.0,
			"磁吸：吞不下的小鱼停在嘴尖（%.0f），不钻进身体中心" % ci2.global_position.distance_to(zui))

	# H2 唤风：位移正对嘴尖（正对身体中心的方向完全不同，能分辨出来）
	var feng_yu := _zao_yu(2.0, shen + Vector2(60.0, 50.0))
	var qi: Vector2 = feng_yu.global_position
	var su: float = yu.HUAN_FENG_LA_SHEN_WEI * yu._shen_wei() * 0.1
	yu._shi_fang_huan_feng(feng, 1)
	yu._huan_feng_fang = Vector2.RIGHT
	yu._geng_xin_huan_feng_la(0.1)
	var yi: Vector2 = feng_yu.global_position - qi
	_dui(is_equal_approx(yi.length(), su) and yi.normalized().dot((zui - qi).normalized()) > 0.999,
			"唤风：卷动位移 %.0fpx 正对嘴尖" % yi.length())
	yu._huan_feng_sheng_yu = 0.0

	# H3 通用漩涡：每拍位移正对嘴尖
	var wo_yu := _zao_yu(2.0, shen + Vector2(0.0, 80.0))
	qi = wo_yu.global_position
	yu._xuan_wo_sheng_yu = 1.0
	yu._xuan_wo_ban_jing = 300.0
	yu._xuan_wo_la_li = 2.0
	yu._xuan_wo_ji_shi = 0.0
	yu._zeng_yi_shi_chang(0.016)
	yi = wo_yu.global_position - qi
	_dui(is_equal_approx(yi.length(), 20.0) and yi.normalized().dot((zui - qi).normalized()) > 0.999,
			"漩涡：每拍 20px 正对嘴尖")
	yu._xuan_wo_sheng_yu = 0.0

	# H4 深渊漩涡：鱼和它撕下的肉块都正对嘴尖
	var sy_yu := _zao_yu(3.0, shen + Vector2(-70.0, 60.0))
	qi = sy_yu.global_position
	FEN_YU._shi_fang_xuan_wo(yu, xuan, 1)
	var sy_bu: float = xuan.dang_zhi(&"shu_zhi", 1) * yu._shen_wei() * 0.1
	FEN_YU._geng_xin_xuan_wo(yu, xuan, 0.1)
	yi = sy_yu.global_position - qi
	_dui(is_equal_approx(yi.length(), sy_bu) and yi.normalized().dot((zui - qi).normalized()) > 0.999,
			"深渊漩涡：鱼被拉向嘴尖")
	var sy_rou: RouKuai = load("res://scenes/RouKuai.tscn").instantiate()
	add_child(sy_rou)
	sy_rou.global_position = shen + Vector2(-40.0, 30.0)
	sy_rou.piao_su = Vector2.ZERO
	qi = sy_rou.global_position
	FEN_YU._geng_xin_xuan_wo(yu, xuan, 0.1)
	yi = sy_rou.global_position - qi
	_dui(is_equal_approx(yi.length(), sy_bu) and yi.normalized().dot((zui - qi).normalized()) > 0.999,
			"深渊漩涡：圈内肉块被卷向嘴尖")
	sy_rou.queue_free()
	FEN_YU._geng_xin_xuan_wo(yu, xuan, 10.0)
	yu.queue_free()
	await get_tree().process_frame

	# ---- I：12 条「没用」技能改成帮吃（2026-11-28）----
	# 本组：主动 6 条（磁场护壁/孔雀幻影/雷暴召唤/太岁割肉/棘冠反甲）+ 专属被动 2 条（近身即麻/蛇发喷毒）
	#      + 通用被动 1 条（电感受器）；等离子齐射/星传播散在 ce_zhuanshu_lan_yu，雷眼锁定在 ce_zhuanshu_zong_yu
	await _qing_chang()
	yu = await _xin_yu(5.0)
	sw = yu._shen_wei()
	var i_zui: Vector2 = yu.zui_jian_dian()
	var zhu := func(tixing: float, ju: float) -> YuNpc:
		# 定在玩家正右方 ju 身位的靶鱼
		var npc := _zao_yu(tixing, yu.global_position + Vector2(sw * ju, 0.0))
		npc.set_process(false)
		npc.set_physics_process(false)
		return npc
	var kuai := func(wei: Vector2) -> RouKuai:
		var rou: RouKuai = load("res://scenes/RouKuai.tscn").instantiate()
		add_child(rou)
		rou.global_position = wei
		rou.piao_su = Vector2.ZERO
		return rou
	var tun := func(npc: YuNpc) -> bool:
		return yu._ji_neng_tun_mian_jian.has(npc.get_instance_id())
	var jin_dui := func(a: float, b: float) -> bool:
		return absf(a - b) < 0.001
	var pei := func(neng: NengLi) -> void:
		# 测试夹具：专属技要绑定形态才放行（neng_li_ke_yong），本组只验效果——先走正式入口，
		# 被形态拦下的直接记进账本（主动入组 1 档 / 被动 1 层），让 zhao_zhu_dong / zhao_bei_dong 查得到
		ZhangBen.xuan_neng_li(neng)
		if neng.shi_zhu_dong():
			if not ZhangBen.zhuang_lei(neng.bian_hao):
				ZhangBen.zhu_dong_zu.append(neng)
				ZhangBen.zhu_dong_dang[neng.bian_hao] = 1
		elif not ZhangBen.yi_xuan_neng_li.has(neng):
			ZhangBen.yi_xuan_neng_li.append(neng)
			ZhangBen.bei_dong_ceng[neng.bian_hao] = maxi(1, ZhangBen.dang_qian_bei_dong_ceng(neng.bian_hao))

	# I1 磁场护壁：圈内吞得下的鱼 + 肉块吸向嘴尖（4 身位/秒）；圈外/吞不下的鱼不动；偏转照旧
	var ci_neng: NengLi = load("res://data/nengli/ci_chang_hu_bi.tres")
	pei.call(ci_neng)
	_dui(jin_dui.call(ci_neng.fu_shu_zhi, 4.0), "磁场护壁：tres 配了吸食速度 4 身位/秒")
	yu._shi_fang_ci_chang(ci_neng, 1)
	_dui(yu.zhuan_shu_pi_bi_dan_dao(), "磁场护壁：偏转船弹照旧生效")
	var c_jin: YuNpc = zhu.call(3.0, 3.0)
	var c_wai: YuNpc = zhu.call(3.0, 7.5)
	var c_da: YuNpc = zhu.call(4.8, 3.0)  # 5 < 4.8×1.1：吞不下
	var c_boss: YuNpc = zhu.call(3.0, 2.0)
	c_boss.shi_boss = true
	var c_rou: RouKuai = kuai.call(yu.global_position + Vector2(sw * 3.0, sw * 0.4))
	var c_jin_ju: float = c_jin.global_position.distance_to(i_zui)
	var c_rou_ju: float = c_rou.global_position.distance_to(i_zui)
	var c_wai_wei: Vector2 = c_wai.global_position
	var c_da_wei: Vector2 = c_da.global_position
	var c_boss_wei: Vector2 = c_boss.global_position
	yu._geng_xin_zhuan_shu(0.1)
	_dui(jin_dui.call(c_jin.global_position.distance_to(i_zui), maxf(0.0, c_jin_ju - 0.4 * sw)),
			"磁场护壁：圈内吞得下的鱼吸向嘴尖 0.4 身位")
	_dui(jin_dui.call(c_rou.global_position.distance_to(i_zui), maxf(0.0, c_rou_ju - 0.4 * sw)),
			"磁场护壁：圈内的肉块吸向嘴尖 0.4 身位")
	_dui(jin_dui.call(c_wai.global_position.distance_to(c_wai_wei), 0.0), "磁场护壁：圈外的鱼不动")
	_dui(jin_dui.call(c_da.global_position.distance_to(c_da_wei), 0.0), "磁场护壁：吞不下的鱼不动")
	_dui(jin_dui.call(c_boss.global_position.distance_to(c_boss_wei), 0.0), "磁场护壁：首领不被吸")
	yu._geng_xin_zhuan_shu(7.0)
	_dui(not yu.zhuan_shu_pi_bi_dan_dao(), "磁场护壁：6 秒到期偏转关闭")
	var c_jin_wei: Vector2 = c_jin.global_position
	yu._geng_xin_zhuan_shu(0.1)
	_dui(jin_dui.call(c_jin.global_position.distance_to(c_jin_wei), 0.0), "磁场护壁：到期后不再吸")

	# I3 孔雀幻影：幻影身边 3 身位内吞得下的鱼被引向嘴尖（4 身位/秒）
	await _qing_chang()
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	sw = yu._shen_wei()
	i_zui = yu.zui_jian_dian()
	var kq: NengLi = load("res://data/nengli/kong_que_huan_ying.tres")
	pei.call(kq)
	_dui(jin_dui.call(kq.dang_zhi(&"la_ban", 1), 3.0) and jin_dui.call(kq.dang_zhi(&"la_su", 1), 4.0),
			"孔雀幻影：档位表配了 la_ban 3 / la_su 4")
	yu._shi_fang_kong_que(kq, 1)
	yu._geng_xin_zhuan_shu(0.05)
	var k_ying: Node2D = yu._kong_que_ying[0]
	var k_jin := _zao_yu(3.0, k_ying.global_position + Vector2(sw * 2.5, 0.0))
	k_jin.set_process(false)
	var k_wai: YuNpc = zhu.call(3.0, -9.0)
	var k_jin_ju: float = k_jin.global_position.distance_to(i_zui)
	var k_wai_wei: Vector2 = k_wai.global_position
	yu._geng_xin_zhuan_shu(0.05)
	_dui(jin_dui.call(k_jin.global_position.distance_to(i_zui), maxf(0.0, k_jin_ju - 0.2 * sw)),
			"孔雀幻影：幻影身边 2.5 身位的鱼吸向嘴尖 0.2 身位")
	_dui(jin_dui.call(k_wai.global_position.distance_to(k_wai_wei), 0.0), "孔雀幻影：离幻影远的鱼不动")
	yu._qing_kong_que_ying()

	# I4 雷暴召唤：雷劈最近的敌人；普通鱼 = 0.3 直扣 + 撕一块肉（免门槛整吞）+ 拖向嘴尖 2 身位
	await _qing_chang()
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	sw = yu._shen_wei()
	i_zui = yu.zui_jian_dian()
	var lb: NengLi = load("res://data/nengli/lei_bao_zhao_huan.tres")
	pei.call(lb)
	yu._shi_fang_lei_bao(lb, 1)
	var l_jin: YuNpc = zhu.call(6.0, 3.0)  # 批次 6：直扣带级数伤害，鱼加大防夹 0.5 下限
	var l_yuan: YuNpc = zhu.call(3.0, -3.5)
	var l_boss: YuNpc = zhu.call(6.0, 3.9)
	l_boss.shi_boss = true
	l_boss.global_position = yu.global_position + Vector2(0.0, sw * 3.0)  # 正上方：圈里，但离落点 4.2 身位，溅射不到
	var l_rou: int = _rou_shu()
	var l_jin0: float = l_jin.tixing
	var l_jin_ju: float = l_jin.global_position.distance_to(i_zui)
	yu._luo_lei()
	_dui(_rou_shu() == l_rou + 1, "雷暴召唤：雷劈中最近的鱼——掉一块肉")
	_dui(jin_dui.call(l_jin0 - l_jin.tixing, 0.8 + ZhangBen.ti_xing_shang_xian() * 0.7),
			"雷暴召唤：被劈的鱼 = 0.3 直扣 + 0.5 撕肉 + 级数伤害 + 批次31 固定伤害(0.2)")
	_dui(tun.call(l_jin), "雷暴召唤：被劈软的鱼登记免门槛整吞")
	_dui(jin_dui.call(l_jin.global_position.distance_to(i_zui), maxf(0.0, l_jin_ju - 2.0 * sw)),
			"雷暴召唤：吞得下的鱼被拖向嘴尖 2 身位")
	_dui(jin_dui.call(l_yuan.tixing, 3.0) and not tun.call(l_yuan), "雷暴召唤：另一侧远一点的那条不挨劈")
	_dui(jin_dui.call(l_boss.tixing, 6.0), "雷暴召唤：圈里更远的目标不挨劈（溅射圈外）")
	l_jin.global_position = yu.global_position + Vector2(-sw * 9.0, sw)
	l_yuan.global_position = yu.global_position + Vector2(-sw * 9.0, -sw)
	l_boss.global_position = yu.global_position + Vector2(sw * 1.0, 0.0)
	var l_boss_wei: Vector2 = l_boss.global_position
	yu._luo_lei()
	_dui(jin_dui.call(l_boss.tixing, 6.0 - 0.3 - ZhangBen.ti_xing_shang_xian() * 0.7),
			"雷暴召唤：首领最近时挨劈直扣 0.3 + 级数伤害 + 批次31 固定伤害吃满（实得 %.2f）" % l_boss.tixing)
	_dui(_rou_shu() == l_rou + 1 and not tun.call(l_boss), "雷暴召唤：首领不掉肉、不登记整吞")
	_dui(jin_dui.call(l_boss.global_position.distance_to(l_boss_wei), 0.0), "雷暴召唤：首领不被拖")
	for n in [l_jin, l_yuan, l_boss]:
		n.queue_free()
	await get_tree().process_frame
	await _qing_chang()
	i_zui = yu.zui_jian_dian()
	yu._luo_lei()
	_dui(true, "雷暴召唤：圈里没敌人时砸随机空地不报错")

	# I5 岁星绽爆（批次 4 重做，原「太岁割肉」）：割 1 级掷出肉灵 → 1.5s 窗口只引不炸 →
	# 原地绽爆：圈内鱼吃 2×割肉量 + 毒晕 + 拉向嘴尖，炸出 2 块碎肉刚好回本
	var ts: NengLi = load("res://data/nengli/tai_sui_ge_rou.tres")
	pei.call(ts)
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	sw = yu._shen_wei()
	yu.dang_qian_jiao = 0.0  # 朝右掷
	i_zui = yu.zui_jian_dian()
	var t0: float = ZhangBen.dang_qian_ti_xing
	yu._shi_fang_tai_sui_ge_rou(ts, 1)
	_dui(jin_dui.call(t0 - ZhangBen.dang_qian_ti_xing, 1.0), "岁星绽爆：割掉 1 级")
	var bait: RouKuai = yu._tai_sui_rou
	_dui(bait != null and jin_dui.call(bait.bao_di_hui_ti_xing, 1.0), "岁星绽爆：诱饵肉带 1.0 级回本线")
	_dui(bait != null and jin_dui.call(bait.zi_shi_chi_bei, 2.0), "岁星绽爆：诱饵肉吃回按 2 块结算")
	var t_yu := _zao_yu(8.0, bait.global_position + Vector2(sw * 1.0, 0.0))  # 批次 6：绽爆直伤带级数伤害，鱼加大防夹 0.5 下限
	t_yu.set_process(false)
	var t_wai := _zao_yu(3.0, yu.global_position + Vector2(-sw * 9.0, 0.0))  # 爆圈（3 身位）外
	t_wai.set_process(false)
	var ti_yu := t_yu.tixing
	var t_yu_wei: Vector2 = t_yu.global_position
	var rou_shu_0 := _rou_shu()
	yu._geng_xin_tai_sui(1.0)
	_dui(jin_dui.call(t_yu.global_position.distance_to(t_yu_wei), 0.0), "岁星绽爆：1.5s 窗口内只引不炸")
	yu._geng_xin_tai_sui(0.6)  # 窗口归零 → 绽爆
	_dui(jin_dui.call(t_yu.tixing, ti_yu - 2.0 - ZhangBen.ti_xing_shang_xian() * 0.7),
			"岁星绽爆：圈内鱼吃 2×割肉量 + 级数伤害 + 批次31 固定伤害（8.0 → %.2f）" % t_yu.tixing)
	_dui(t_yu.du_yun > 0.0, "岁星绽爆：圈内鱼挂毒晕（%.2fs）" % t_yu.du_yun)
	_dui(t_yu.global_position.distance_to(i_zui) < t_yu_wei.distance_to(i_zui),
			"岁星绽爆：圈内鱼被拉向嘴尖")
	_dui(jin_dui.call(t_wai.tixing, 3.0), "岁星绽爆：爆圈外的鱼不吃伤")
	_dui(_rou_shu() == rou_shu_0 + 2, "岁星绽爆：炸出 2 块碎肉（各 %.2f 级）" % (bait.bao_di_hui_ti_xing * 0.5))
	for n in [t_yu, t_wai]:
		n.queue_free()

	# I6 棘冠反甲：窗口内咬你的普通鱼被刺掉一块肉；首领只挨反弹不掉肉
	await _qing_chang()
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	sw = yu._shen_wei()
	i_zui = yu.zui_jian_dian()
	var jg: NengLi = load("res://data/nengli/ji_guan_fan_jia.tres")
	pei.call(jg)
	yu._shi_fang_ji_guan(jg, 1)
	yu.wudi = false
	var j_att: YuNpc = zhu.call(3.0, 1.0)
	var j_rou: int = _rou_shu()
	var j0: float = j_att.tixing
	yu.shou_dao_yao_ji(0.2, j_att)
	_dui(_rou_shu() == j_rou + 1, "棘冠反甲：咬你的鱼被刺掉一块肉")
	_dui(tun.call(j_att), "棘冠反甲：被刺软的鱼登记免门槛整吞")
	_dui(j0 - j_att.tixing > 0.5, "棘冠反甲：鱼掉肉那 0.5 级 + 反弹伤害（%.2f）" % (j0 - j_att.tixing))
	var j_boss: YuNpc = zhu.call(3.0, 1.0)
	j_boss.shi_boss = true
	yu.shou_dao_yao_ji(0.2, j_boss)
	_dui(_rou_shu() == j_rou + 1 and not tun.call(j_boss), "棘冠反甲：首领只挨反弹，不掉肉不登记整吞")
	yu.wudi = true

	# I7 近身即麻：贴身的普通鱼每拍掉一块肉（免门槛整吞）+ 拖向嘴尖 1 身位；毒晕照旧
	await _qing_chang()
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	sw = yu._shen_wei()
	i_zui = yu.zui_jian_dian()
	var jm: NengLi = load("res://data/nengli/jin_shen_ji_ma.tres")
	pei.call(jm)
	var m_jin: YuNpc = zhu.call(3.0, 1.0)
	var m_yuan: YuNpc = zhu.call(3.0, 4.0)
	var m_rou: int = _rou_shu()
	var m_jin_ju: float = m_jin.global_position.distance_to(i_zui)
	var m_du0: float = m_jin.du_yun
	yu._jin_shen_ji_ma_ji(1.0)
	_dui(_rou_shu() == m_rou + 1, "近身即麻：贴身的鱼掉一块肉")
	_dui(jin_dui.call(m_jin.tixing, 2.5 - ZhangBen.ti_xing_shang_xian() * 0.2),
			"近身即麻：掉肉那 0.5 级 + 批次31 固定伤害")
	_dui(tun.call(m_jin), "近身即麻：被麻软的鱼登记免门槛整吞")
	_dui(jin_dui.call(m_jin.global_position.distance_to(i_zui), maxf(0.0, m_jin_ju - 1.0 * sw)),
			"近身即麻：吞得下的鱼被拖向嘴尖 1 身位")
	_dui(m_jin.du_yun > m_du0, "近身即麻：毒晕照旧叠加")
	_dui(jin_dui.call(m_yuan.tixing, 3.0) and m_yuan.du_yun == 0.0, "近身即麻：圈外的鱼不掉肉不叠毒")

	# I8 蛇发喷毒：受击反咬——攻击者是普通鱼时掉一块肉 + 额外直扣 0.5 级；首领不掉肉
	await _qing_chang()
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	sw = yu._shen_wei()
	i_zui = yu.zui_jian_dian()
	var sf: NengLi = load("res://data/nengli/she_fa_pen_du.tres")
	pei.call(sf)
	yu._ji_guan_sheng_yu = 0.0  # 上一段的反甲窗口还没走完，手动关掉，别把反甲的撕肉算到喷毒头上
	yu.wudi = false
	var s_att: YuNpc = zhu.call(3.0, 1.0)
	var s_rou: int = _rou_shu()
	var s0: float = s_att.tixing
	var s_du0: float = s_att.du_yun
	yu.shou_dao_yao_ji(0.2, s_att)
	_dui(_rou_shu() == s_rou + 1, "蛇发喷毒：攻击者被反咬掉一块肉")
	_dui(jin_dui.call(s0 - s_att.tixing, 1.0), "蛇发喷毒：0.5 撕肉 + 0.5 反咬直伤")
	_dui(tun.call(s_att), "蛇发喷毒：被咬软的鱼登记免门槛整吞")
	_dui(jin_dui.call(s_att.du_yun - s_du0, 30.0), "蛇发喷毒：毒晕 30 照旧")
	yu.shou_dao_yao_ji(0.2, s_att)
	_dui(_rou_shu() == s_rou + 1, "蛇发喷毒：内部冷却 2s 内不二次反咬")
	var s_boss: YuNpc = zhu.call(3.0, 1.0)
	s_boss.shi_boss = true
	yu.shou_dao_yao_ji(0.2, s_boss)
	_dui(not tun.call(s_boss), "蛇发喷毒：首领不登记整吞")
	yu.wudi = true

	# I11 电感受器：磁吸圈半径按层数 +15%/30%/50%；叹号预警照旧
	# 批次 77：真档商店「拾取磁石」已购 3 级（磁吸圈 ×1.30 乘进 chi_qu.scale，yu.gd
	# _geng_xin_chi_qu_ban_jing 尾部乘算）——本段断言纯电感受器口径，内存临时压 0，
	# 段末还原；不动真档文件（玩家临时态隔离纪律）
	var ci_shi_deng_ji: int = int(CunDang.shang_dian_deng_ji.get(&"shi_qu_ci_shi", 0))
	if ci_shi_deng_ji >= 1:
		CunDang.shang_dian_deng_ji[&"shi_qu_ci_shi"] = 0
	var dg: NengLi = load("res://data/nengli/dian_gan_shou_qi.tres")
	yu._geng_xin_chi_qu_ban_jing()
	_dui(jin_dui.call(yu.chi_qu.scale.x, 1.0), "电感受器：没装 = 磁吸圈 ×1（旧行为）")
	var ceng_wei := [1.15, 1.30, 1.50]
	for i in 3:
		ZhangBen.xuan_neng_li(dg)
		yu._geng_xin_chi_qu_ban_jing()
		_dui(ZhangBen.dang_qian_bei_dong_ceng(&"dian_gan_shou_qi") == i + 1
				and jin_dui.call(yu.chi_qu.scale.x, ceng_wei[i]),
				"电感受器：%d 层磁吸圈 ×%.2f" % [i + 1, ceng_wei[i]])
	var quan_r: float = (yu.chi_qu.get_node("CollisionShape2D").shape as CircleShape2D).radius * yu.scale.x
	var d_yu := _zao_yu(1.0, yu.global_position + Vector2(0.0, quan_r * 1.4))
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	_dui(d_yu.bei_xi == yu, "电感受器：3 层时 1.4 倍旧半径外的鱼也被磁吸圈吸住")
	d_yu.bei_xi = null
	d_yu.queue_free()
	await get_tree().process_frame
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 5
	ZhangBen.dang_qian_ti_xing = 5.0
	yu._geng_xin_chi_qu_ban_jing()
	var d_yu2 := _zao_yu(1.0, yu.global_position + Vector2(0.0, quan_r * 1.4))
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	_dui(jin_dui.call(yu.chi_qu.scale.x, 1.0), "电感受器：对照——卸掉后磁吸圈回到 ×1")
	_dui(d_yu2.bei_xi == null, "电感受器：对照——没装时同一个位置吸不到")
	# 段末还原真档商店倍率口径（后续用例继续按真档跑）
	if ci_shi_deng_ji >= 1:
		CunDang.shang_dian_deng_ji[&"shi_qu_ci_shi"] = ci_shi_deng_ji
	yu._geng_xin_chi_qu_ban_jing()

	yu.queue_free()
	await get_tree().process_frame
