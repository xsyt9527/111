extends Node2D
# 批次 64 截图：韧性条局内目检（乌贼霸体态 / 磨血进度 / 利维坦血条+韧性条同框）
# 运行：Godot --path . res://tests/pi_ci64_jie_tu.tscn（非 headless：要真渲染）
# 输出：D:\新游戏001\jie_tu\pi_ci64_ren_xing_tiao.png（1600×900）

const WU_ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const WU_ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const LI_WEI_TAN_JIAO_BEN := preload("res://scripts/shen_yuan_li_wei_tan.gd")
const LI_WEI_TAN_YU_ZHONG := preload("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	await get_tree().process_frame
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 17  # 上限 18：boss 视觉体型 = 上限×2.2/2.6 → 乌贼约 666px / 利维坦约 833px，画面可读口径
	ZhangBen.dang_qian_ti_xing = 18.0
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED
	# 深海底色（测试模式舞台，非真实海域）
	var di := ColorRect.new()
	di.color = Color(0.016, 0.05, 0.11)
	di.size = Vector2(1600, 900)
	di.z_index = -100
	add_child(di)
	# 玩家（左下，被 boss 咬免疫）
	var wan: Node2D = load("res://scenes/Yu.tscn").instantiate()
	wan.position = Vector2(560.0, 830.0)
	wan.z_index = 50  # 玩家置顶：不被 boss 身体挡住（韧性条 z=95 仍在最上）
	wan.wudi = true
	wan._fu_chong_li_chang = true
	add_child(wan)
	await get_tree().physics_frame
	wan.scale = wan._ti_xing_vector()
	# 乌贼（中右，霸体态：韧性条整条紫 + 「霸体 · 减伤」）
	var zei := YU_NPC_CHANGJING.instantiate()
	zei.set_script(WU_ZEI_JIAO_BEN)
	zei.yu_zhong = WU_ZEI_YU_ZHONG
	zei.wan_jia = wan
	zei.ai_kai_qi = false
	zei.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(float(ZhangBen.ti_xing_shang_xian())), 0, 0)
	zei.global_position = Vector2(1150.0, 640.0)
	add_child(zei)
	zei._jin_ru_ba_ti()  # 测试模式直进霸体
	# 乌贼乙（左上，磨血态：韧性进度 40%）
	var zei2 := YU_NPC_CHANGJING.instantiate()
	zei2.set_script(WU_ZEI_JIAO_BEN)
	zei2.yu_zhong = WU_ZEI_YU_ZHONG
	zei2.wan_jia = wan
	zei2.ai_kai_qi = false
	zei2.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(float(ZhangBen.ti_xing_shang_xian())) * 0.5, 0, 0)
	zei2.global_position = Vector2(330.0, 590.0)
	add_child(zei2)
	zei2.ren_xing = zei2.ren_xing_man_zhi() * 0.4
	# 利维坦（右下：血条 + 韧性条同框——目检两者不重叠；霸体态）
	var lw := YU_NPC_CHANGJING.instantiate()
	lw.set_script(LI_WEI_TAN_JIAO_BEN)
	lw.yu_zhong = LI_WEI_TAN_YU_ZHONG
	lw.wan_jia = wan
	lw.ai_kai_qi = false
	lw.zai_ru_ti_xing(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(
			float(ZhangBen.ti_xing_shang_xian()), ZhangBen.deng_ji, 0), 0, 0)
	lw.global_position = Vector2(800.0, 660.0)
	add_child(lw)
	lw._jin_ru_ba_ti()
	for i in 8:
		await get_tree().process_frame  # 等韧性条 _process 就位 + 动画稳定
	var tu := get_viewport().get_texture().get_image()
	tu.save_png("res://jie_tu/pi_ci64_ren_xing_tiao.png")
	print("批次64截图已存：res://jie_tu/pi_ci64_ren_xing_tiao.png")
	get_tree().quit()
