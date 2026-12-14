extends Node2D
# 批次 62（2026-12-07）UI 截图巡检（非门禁，pao_pi.bat 显式名单不含本场景）：
# 七页各截一张 PNG → 人工目检：主界面 / 局内开局 / 商店 / 图鉴 / 成就 / 局内设置面板 / 每日挑战。
# 局内设置面板页同时验任务板（批次 62 下移后）与「设置」按钮的间距。
# 运行：Godot --path . res://tests/pi_ci62_xun_jian.tscn（脚本自带 quit，可另加 --quit-after 兜底）

const SHU_CHU_MU := "D:/新游戏001/jie_tu"
const CHUANG_KUAN := 1600
const CHUANG_GAO := 900


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHU_CHU_MU)
	DisplayServer.window_set_size(Vector2i(CHUANG_KUAN, CHUANG_GAO))
	DisplayServer.window_set_position(
			(DisplayServer.screen_get_size() - Vector2i(CHUANG_KUAN, CHUANG_GAO)) / 2)
	await get_tree().process_frame

	# —— 1 主界面（等氛围层动画起来再截）——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie: CanvasLayer = (load("res://scenes/ZhuJieMian.tscn") as PackedScene).instantiate()
	add_child(zhu_jie)
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/pi_ci62_zhu_jie_mian.png")
	zhu_jie.queue_free()
	await get_tree().process_frame

	# —— 2 局内开局（右上角任务板 + 设置按钮同框；测试升级按钮应已隐藏）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang)
	await get_tree().create_timer(1.0).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/pi_ci62_ju_nei_kai_ju.png")

	# —— 3 局内设置面板打开（同局内景：看任务板与设置按钮互不遮挡、面板可点）——
	var she_zhi: CanvasLayer = zhu_chang.get_node_or_null("SheZhi") as CanvasLayer
	if she_zhi != null:
		she_zhi.call("_on_she_zhi_an_niu")  # 打开面板并暂停全场（与真实点击同一入口）
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		_jie_tu(SHU_CHU_MU + "/pi_ci62_she_zhi_mian_ban.png")
	else:
		push_error("Main 里找不到 SheZhi 层")
	get_tree().paused = false  # 收尾解冻，别把后续页面冻住
	zhu_chang.queue_free()
	await get_tree().process_frame

	# —— 4 商店页 ——
	CunDang.qing_chu_zhong_tu()
	var shang_dian: CanvasLayer = (load("res://scenes/ShangDian.tscn") as PackedScene).instantiate()
	add_child(shang_dian)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/pi_ci62_shang_dian.png")
	shang_dian.queue_free()
	await get_tree().process_frame

	# —— 5 图鉴（默认首页）——
	CunDang.qing_chu_zhong_tu()
	var tu_jian: CanvasLayer = (load("res://scenes/TuJian.tscn") as PackedScene).instantiate()
	add_child(tu_jian)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/pi_ci62_tu_jian.png")
	tu_jian.queue_free()
	await get_tree().process_frame

	# —— 6 成就页 ——
	CunDang.qing_chu_zhong_tu()
	var cheng_jiu: CanvasLayer = (load("res://scenes/ChengJiu.tscn") as PackedScene).instantiate()
	add_child(cheng_jiu)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/pi_ci62_cheng_jiu.png")
	cheng_jiu.queue_free()
	await get_tree().process_frame

	# —— 7 每日挑战面板（主菜单弹层）——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie2: CanvasLayer = (load("res://scenes/ZhuJieMian.tscn") as PackedScene).instantiate()
	add_child(zhu_jie2)
	await get_tree().create_timer(0.6).timeout
	zhu_jie2.call(&"_da_kai_mei_ri_mian_ban")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/pi_ci62_mei_ri_tiao_zhan.png")
	zhu_jie2.queue_free()
	await get_tree().process_frame

	print("pi_ci62_xun_jian_wan_bi")
	get_tree().quit(0)


func _jie_tu(lu_jing: String) -> void:
	var tu := get_viewport().get_texture().get_image()
	if tu == null:
		push_error("截图取像失败: " + lu_jing)
		return
	tu.convert(Image.FORMAT_RGBA8)  # hdr_2d 开启时取到的是浮点格式，转 8bit 再落盘
	var cuo := tu.save_png(lu_jing)
	print("jie_tu %s cuo_wu=%d" % [lu_jing, cuo])
