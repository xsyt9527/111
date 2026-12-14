extends Node2D
# 批次61 截图复检（非门禁）：B6 皮肤包接线 + 进化形态染色管线的三张取证
# 1) fu_rong_yan_cheng.png   局内穿熔岩橙·开局形态（皮肤序列条已换装）
# 2) fu_jin_hua_ran_se.png   局内穿熔岩橙·进化形态（十色色板顶点梯度染色，替代单色镜像）
# 3) fu_shang_dian_an_niu.png 主界面皮肤循环按钮态（皮肤区按钮显示当前皮肤名）
# 运行：Godot --path . res://tests/pi_ci61_jie_tu.tscn（脚本自带 quit，--quit-after 兜底）

const SHU_CHU_MU := "D:/新游戏001/jie_tu"
const CHUANG_KUAN := 1600
const CHUANG_GAO := 900
const PI_FU61 := &"pi_fu_rong_yan_cheng"  # 批次61：三张截图统一穿熔岩橙
const JIN_HUA61 := &"tai_sui_rou_ling_zhi_shou"  # 批次61：凹凸蜗牛鱼（玩家默认形态）的进化分支


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHU_CHU_MU)
	DisplayServer.window_set_size(Vector2i(CHUANG_KUAN, CHUANG_GAO))
	DisplayServer.window_set_position(
			(DisplayServer.screen_get_size() - Vector2i(CHUANG_KUAN, CHUANG_GAO)) / 2)
	await get_tree().process_frame

	# —— 第一张：局内穿熔岩橙开局形态（皮肤序列条接管贴图，self_modulate 归白）——
	CunDang.qing_chu_zhong_tu()
	_chuang_pi_fu61()
	var zhu_chang: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang)
	await get_tree().create_timer(1.0).timeout
	zhu_chang.camera.reset_smoothing()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var jing_ling := zhu_chang.yu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var kuai := jing_ling.sprite_frames.get_frame_texture(&"you", 0) as AtlasTexture
	if kuai == null or kuai.atlas == null or not kuai.atlas.resource_path.contains("fu_rong_yan_cheng_ao_tu_wo_niu_yu"):
		push_error("开局形态未穿上熔岩橙序列条——皮肤接线疑似失效")
	_jie_tu(SHU_CHU_MU + "/fu_rong_yan_cheng.png")
	zhu_chang.queue_free()
	await get_tree().process_frame

	# —— 第二张：局内穿熔岩橙进化形态（rig 顶点色 = 熔岩橙十色梯度）——
	CunDang.qing_chu_zhong_tu()
	_chuang_pi_fu61()
	var zhu_chang2: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang2)
	await get_tree().create_timer(1.0).timeout
	var jin_hua61: JinHua = JinHuaKu.zhao(JIN_HUA61)
	if jin_hua61 == null:
		push_error("进化形态 %s 未注册" % JIN_HUA61)
		get_tree().quit(1)
		return
	ZhangBen.dang_qian_jin_hua = jin_hua61
	zhu_chang2.yu._ying_yong_jin_hua(jin_hua61)
	await get_tree().create_timer(0.8).timeout  # 等 rig 实例化 + 顶点色落定
	zhu_chang2.camera.reset_smoothing()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var rig61 := zhu_chang2.yu.get_node("YuRig") as YuRigYingLing
	if rig61 == null or not rig61.visible:
		push_error("进化 rig 未升起——染色管线演示失败")
	_jie_tu(SHU_CHU_MU + "/fu_jin_hua_ran_se.png")
	zhu_chang2.queue_free()
	await get_tree().process_frame

	# —— 第三张：主界面皮肤循环按钮态（皮肤区按钮显示「皮肤：熔岩橙」）——
	CunDang.qing_chu_zhong_tu()
	_chuang_pi_fu61()
	var zhu_jie: CanvasLayer = (load("res://scenes/ZhuJieMian.tscn") as PackedScene).instantiate()
	add_child(zhu_jie)
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/fu_shang_dian_an_niu.png")
	zhu_jie.queue_free()
	await get_tree().process_frame

	print("pi_ci61_jie_tu_wan_bi")
	get_tree().quit(0)


func _chuang_pi_fu61() -> void:
	# 批次61：造一份穿熔岩橙的存档态（皮肤须先拥有再装备，走商店同款字段）
	CunDang.shang_dian_deng_ji[PI_FU61] = 1
	CunDang.dang_qian_pi_fu = PI_FU61


func _jie_tu(lu_jing: String) -> void:
	var tu := get_viewport().get_texture().get_image()
	if tu == null:
		push_error("截图取像失败: " + lu_jing)
		return
	tu.convert(Image.FORMAT_RGBA8)  # hdr_2d 开启时取到的是浮点格式，转 8bit 再落盘
	var cuo := tu.save_png(lu_jing)
	print("jie_tu %s cuo_wu=%d" % [lu_jing, cuo])
