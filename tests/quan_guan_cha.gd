extends Node2D
# 实机总观察台（自动游玩 + 定时截图）：tests/quan_guan_cha.tscn
# 用法（必须非 headless，截图依赖渲染）：Godot --path . res://tests/quan_guan_cha.tscn
# 产出：截图 PNG 到用户指定目录，供逐张检查特效/NPC/船血条/进化鱼视觉大小

const PAI_LU := "C:/Users/苏/WorkBuddy/2026-11-26-15-59-22/guan_cha"

var _zhu: Node2D = null  # Main 实例


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PAI_LU)
	_run()


func _run() -> void:
	print("=== 观察台启动 ===")
	CunDang.tiao_shi_jie_suo_quan_bu()
	# 基础形态开局（蜗牛鱼），再直接应用进化外观（验证识图重分配后的 rig 视觉大小）
	var ji_xt := _zhao_zi_yuan("res://data/xingtai/ao_tu_wo_niu_yu.tres") as XingTai
	if ji_xt != null:
		ZhangBen.kai_ju_xing_tai(ji_xt)
		print("已装配基础形态 ao_tu_wo_niu_yu")
	var zhu: Node2D = load("res://scenes/Main.tscn").instantiate() as Node2D
	add_child(zhu)
	_zhu = zhu
	var yu: Yu = _zhu.yu
	yu.wudi = true  # 全程无敌：观察不被打断
	# 抬到 6 级：技能槽够用、体型可见
	ZhangBen.deng_ji = 6
	ZhangBen.dang_qian_ti_xing = 6.0
	yu.scale = yu._ti_xing_vector()
	# 直接进化外观：爆裂灵光兽 rig（实测占比 0.946，旧 0.86 标定时会偏大 ~10%）
	var jin: JinHua = _zhao_zi_yuan("res://data/jinhua/bao_lie_lin_guang_shou.tres") as JinHua
	var zhuan_neng: NengLi = null
	if jin != null:
		yu._ying_yong_jin_hua(jin)
		zhuan_neng = jin.zhuan_shu_zhu_dong
		print("已应用进化外观 bao_lie_lin_guang_shou，专属主动：%s" %
				(String(zhuan_neng.bian_hao) if zhuan_neng != null else "无"))

	await _deng(1.5)
	await _pai("01_kai_ju_jing_sha")

	# NPC 鱼群：等刷怪器跑一会儿，拍两张（顺带抓 NPC 互咬攻击帧）
	await _deng(4.0)
	await _pai("02_npc_yu_qun")
	await _deng(3.0)
	await _pai("03_npc_yu_qun_2")

	# 玩家专属主动技：施放拍一张（特效演出现在全走新库）
	if zhuan_neng != null:
		yu.zhu_dong_leng_que.clear()
		var fang := yu.shi_fang_zhu_dong(zhuan_neng)
		print("施放专属主动 %s → %s" % [String(zhuan_neng.bian_hao), str(fang)])
		await _deng(0.6)
		await _pai("04_wan_jia_zhuan_shu_ji")
		await _deng(1.2)
		await _pai("05_zhuan_shu_ji_wei")

	# 推进人类战：机器船降临（顺带验证血条 1/5 缩放）
	print("推进：人类战开始")
	ZhangBen.kai_shi_ren_lei_zhan()
	await _deng(9.0)  # 等机器船降临落定
	await _pai("06_chuan_deng_chang")
	await _deng(4.0)
	await _pai("07_chuan_zhan_dou")
	await _deng(3.0)
	await _pai("08_chuan_zhan_dou_2")

	# 船招轮播靠 AI 自己打：再等两张看特效/反馈
	await _deng(4.0)
	await _pai("09_chuan_zhao_te_xiao")
	await _deng(4.0)
	await _pai("10_chuan_zhao_te_xiao_2")

	print("=== 观察台完成，共 10 张截图于 %s ===" % PAI_LU)
	get_tree().quit()


func _zhao_zi_yuan(lu: String) -> Resource:
	return load(lu) if ResourceLoader.exists(lu) else null


func _deng(miao: float) -> void:
	await get_tree().create_timer(miao).timeout


func _pai(ming: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(PAI_LU + "/" + ming + ".png")
		print("截图: " + ming)
