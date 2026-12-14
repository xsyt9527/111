extends Node2D
# 吃闪白完全退役（批次 79，2026-12-09）：用户反馈吃闪白太卡，yu.gd 两处 &"chi" 来源吞食闪白
#（普通技能吞 + 连锁狂热质变节点）全部删除；shan_bai_chong_zhi 口保留（鬼火引路段开启接线）
#   A 放电窗口：技能吞照常整吞且不闪白（收益链路照常：体型回账 + 消化槽入账）
#   B 极速窗口：冲刺贴身吞照常吞且不闪白
#   C 普通吞食照旧：普通嘴圈吞从不闪白
#   D 重置口：shan_bai_chong_zhi 口保留且有效（鬼火接线源码钉死 + 吃闪白调用退役源码钉死）
# 运行：Godot --headless --path . res://tests/ce_shan_bai_jie_liu_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const YE_DENG_YUAN := "res://scripts/zhuan_shu_ku/ye_deng_long_yu.gd"
const YU_YUAN := "res://scripts/yu.gd"
const VFX_YUAN := "res://vfx/all_119/vfx_impact.gd"

var passed := 0
var failed := 0


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确体型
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
	# 批次 79：注入鱼种（lv_yu）——_chi_diao 只有 fen>0 才把经验入消化槽，
	# 裸鱼（无鱼种）吞了只回体型，消化槽收益断言会空转假红
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.yu_zhong = load("res://data/yuzhong/lv_yu.tres")  # add_child 前注入：_ready 要读鱼种表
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


func _shan_liang() -> bool:
	# 反色闪是否正亮着（VfxImpact 打击感中枢的查询口）
	return VfxImpact.fan_se_zhong(get_tree())


func _shan_ji() -> bool:
	# 「吃」来源的闪白 CD 是否被建立（批次 79 起游戏路径不再建立，恒 false；
	# 框架级正向断言改在 D 节手工垫时间戳验重置口）
	return VfxImpact.shan_cd_zai(&"chi")


func _qing_chang() -> void:
	for n in get_tree().get_nodes_in_group("yu_npc"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("rou_kuai"):
		n.queue_free()
	await get_tree().process_frame


func _pao() -> void:
	# ---- A：放电窗口——技能吞照常整吞，且吃闪白已退役 ----
	await _qing_chang()
	var yu: Yu = await _xin_yu(3.0)
	var dian: NengLi = load("res://data/nengli/fang_dian_ma_bi.tres")
	ZhangBen.xuan_neng_li(dian)
	var ti_qian := ZhangBen.dang_qian_ti_xing
	var di_1 := _zao_yu(20.0, yu.position)  # 比玩家大得多：只有电软窗口吞得动
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(yu.shi_fang_zhu_dong(dian), "放电麻痹释放成功")
	await get_tree().physics_frame
	await get_tree().physics_frame  # 等嘴圈重叠表刷新
	yu._chi_zui_bian()
	_dui(_mei_le(di_1), "放电窗口里：被电软的大鱼进嘴圈直接整吞")
	_dui(not _shan_liang(), "技能吞当场不闪白（吃闪白已退役，批次 79）")
	_dui(not _shan_ji(), "技能吞不建立「吃」来源闪白 CD")
	_dui(ZhangBen.dang_qian_ti_xing > ti_qian, "技能整吞照常回体型（%.2f → %.2f）"
			% [ti_qian, ZhangBen.dang_qian_ti_xing])
	_dui(not yu._xiao_hua.is_empty(), "技能整吞经验照常进消化槽（删特效没删收益，回归）")
	await _qing_chang()
	ZhangBen.dang_qian_ti_xing = 3.0  # 第一条吞完体型上涨：压回去保证第二条仍走免门槛路径
	var di_2 := _zao_yu(20.0, yu.position)
	di_2._yun_xuan_ji_shi = 2.0  # 还在失控（电软状态延续）
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(di_2), "窗口内第二条技能吞：照常整吞（收益不打折）")
	_dui(not _shan_liang(), "第二条技能吞：也不闪白（不再有 300ms 节流一说）")
	yu.queue_free()
	await get_tree().process_frame

	# ---- B：极速窗口——冲刺贴身吞照常吞且不闪白 ----
	await _qing_chang()
	yu = await _xin_yu(4.0)
	# 批次26 门禁加固（沿用）：出生点压在嘴圈/贴身位，物理帧里可能先被自动嘴圈吞抢走，
	# 关掉嘴圈侦测让冲刺吞成为唯一进食口（_ji_su_tie_shen_tun 关侦测时照常走），断言不赌帧序竞态
	yu.zui_qu.monitoring = false
	var ji: NengLi = load("res://data/nengli/ji_su_tu_jin.tres")
	ZhangBen.xuan_neng_li(ji)
	_dui(yu.shi_fang_zhu_dong(ji), "极速突进释放成功")
	var ji_1 := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 0.4, 0.0))
	await get_tree().physics_frame
	yu._ji_su_tie_shen_tun()
	_dui(_mei_le(ji_1), "极速途中：贴身擦过的小鱼直接吞")
	_dui(not _shan_liang() and not _shan_ji(), "冲刺吞不闪白、不建立吃源 CD（吃闪白已退役）")
	ZhangBen.dang_qian_ti_xing = 4.0
	var ji_2 := _zao_yu(2.0, yu.position + Vector2(yu.ti_chang() * 0.4, 0.0))
	await get_tree().physics_frame
	yu._ji_su_tie_shen_tun()
	_dui(_mei_le(ji_2), "冲刺窗口第二条技能吞：照常吞（收益不打折）")
	_dui(not _shan_liang(), "冲刺窗口第二条技能吞：也不闪白")
	yu.queue_free()
	await get_tree().process_frame

	# ---- C：普通吞食照旧 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var pu := _zao_yu(2.0, yu.position)  # 够门槛：走普通嘴圈吞
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(pu), "普通吞食基线：够门槛的鱼进嘴圈照常吞")
	_dui(not _shan_liang(), "普通吞食：从不闪白（照旧，反馈只有弹跳+音效）")
	yu.queue_free()
	await get_tree().process_frame

	# ---- D：重置口与鬼火接线（批次 79：口保留且有效，只是游戏路径不再触发白闪）----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var chong_1 := _zao_yu(2.0, yu.position)
	await get_tree().physics_frame
	yu.ji_neng_tun(chong_1)
	_dui(_mei_le(chong_1), "直调技能整吞：照常吞（收益走消化槽）")
	_dui(not _shan_liang() and not _shan_ji(), "技能整吞不闪白、不建立吃源 CD（吃闪白已退役）")
	_dui(not yu._xiao_hua.is_empty(), "直调技能整吞经验照常进消化槽（删特效没删收益，回归）")
	VfxImpact._shan_nei_zhi[String(&"chi")] = Time.get_ticks_msec()  # 手工垫一枚吃源时间戳
	_dui(VfxImpact.shan_cd_zai(&"chi"), "吃源 CD 基础设施仍在（可登记，鬼火重置口用）")
	yu.shan_bai_chong_zhi()  # 公开重置口：批次 79 起是鬼火接线的保留口
	_dui(not VfxImpact.shan_cd_zai(&"chi"), "重置口清「吃」来源 CD（shan_bai_chong_zhi 口保留且有效）")
	var yuan := FileAccess.get_file_as_string(YE_DENG_YUAN)
	_dui(yuan.contains("shan_bai_chong_zhi"), "鬼火引路段开启接线：ye_deng_long_yu 调用重置口")
	var yuan_yu := FileAccess.get_file_as_string(YU_YUAN)
	_dui(not yuan_yu.contains("shan_bai(self, &\"chi\""),
			"yu.gd：两处吃来源闪白调用全部退役（普通技能吞 + 连锁狂热质变节点）")
	var yuan_vfx := FileAccess.get_file_as_string(VFX_YUAN)
	_dui(yuan_vfx.contains("static func shan_bai_chong_zhi"),
			"vfx_impact：shan_bai_chong_zhi 口本体仍在（基础设施保留）")
	yu.queue_free()
	await get_tree().process_frame

	# ---- 收卷 ----
	print("Results: %d passed, %d failed" % [passed, failed])
