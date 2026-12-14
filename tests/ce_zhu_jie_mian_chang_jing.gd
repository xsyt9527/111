extends Node2D
# 批次 50：主界面分件拼装——背景替换/氛围层 15 件/标题 Logo/按钮三态贴图/弹层九宫格
#   A 背景层：HaiDi(beijing_3x3) → BeiJing(ui_zhu_bei_jing keep-aspect-covered)
#   B 氛围层：4 鱼 + 4 NPC + 6 小件 + 主角全部在树且进驱动数组；鱼游动/主角呼吸行为断言
#   C 标题：ui_biao_ti Logo 图（旧 BiaoTi 文本 Label 保留隐藏，旧断言兼容）
#   D 按钮：节点/信号全保留（旧门禁面），ui_an_niu 三态帧切分（暗/亮/暗）
#   E 弹层：每日挑战底板换 ui_bian_kuang 九宫格，可开可关
#   F 源码钉死：旧门禁关键词保留、ui_qun_yu_3 弃用、lie_kong_fei_yu 引用、beijing_3x3 不在主界面
# 运行：Godot --headless --path . res://tests/ce_zhu_jie_mian_chang_jing.tscn --quit-after 1800
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

var passed := 0
var failed := 0


func _ready() -> void:
	CunDang.qing_chu_zhong_tu()  # 从"无档"状态开始（与 ce_panding 用例 6z 同前置）
	await _pao()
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


func _pao() -> void:
	var zhu_jie: CanvasLayer = load("res://scenes/ZhuJieMian.tscn").instantiate()
	add_child(zhu_jie)
	await get_tree().process_frame

	# ---- A：背景层替换 ----
	var bei_jing: TextureRect = zhu_jie.get_node("BeiJing")
	_dui(bei_jing != null and bei_jing.texture != null
			and bei_jing.texture.resource_path.contains("ui_zhu_bei_jing"), "背景贴图已换 ui_zhu_bei_jing")
	_dui(bei_jing.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "背景 keep-aspect-covered 全屏")
	_dui(bei_jing.anchor_right == 1.0 and bei_jing.anchor_bottom == 1.0, "背景满幅锚点（窗口自适应）")

	# ---- B：氛围层节点齐全 + 驱动接线 ----
	var qi_quan := true
	for ming in ["QunYu1", "QunYu2", "QunYu4", "QunYuFeiYu", "NPC1", "NPC2", "NPC3", "NPC4",
			"FenWei1", "FenWei2", "FenWei3", "FenWei4", "FenWei5", "FenWei6", "ZhuJue"]:
		var jie: TextureRect = zhu_jie.get_node_or_null("FenWeiCeng/" + ming)
		if jie == null or not (jie is TextureRect) or jie.texture == null:
			qi_quan = false
			print("    缺失氛围节点: " + ming)
	_dui(qi_quan, "氛围层 15 件（4 鱼+4 NPC+6 小件+主角）全部在树且有贴图")
	var fei_yu: TextureRect = zhu_jie.get_node("FenWeiCeng/QunYuFeiYu")
	_dui(fei_yu.texture.resource_path.contains("lie_kong_fei_yu"), "第 4 条氛围鱼是冰蓝飞鱼 lie_kong_fei_yu")
	_dui(zhu_jie._you_yu.size() == 4, "4 条鱼全部进入游动驱动数组")
	_dui(zhu_jie._fu_dong_wu.size() == 8, "4 NPC + 3 贴底小件 + 主角共 8 件进入浮动驱动数组")
	_dui(zhu_jie._shang_sheng_wu.size() == 3, "3 组气泡进入上升驱动数组")
	var zuo_yu: TextureRect = zhu_jie.get_node("FenWeiCeng/QunYu2")
	_dui(zuo_yu.flip_h and not (zhu_jie.get_node("FenWeiCeng/QunYu1").flip_h), "向左游的鱼 flip_h 镜像、向右游不镜像")

	# ---- B2：氛围动画行为（鱼缓游 + 主角呼吸，0.7 秒墙钟采样）----
	var you_yu: TextureRect = zhu_jie.get_node("FenWeiCeng/QunYu1")
	var x0: float = you_yu.position.x
	var zhu_jue: TextureRect = zhu_jie.get_node("FenWeiCeng/ZhuJue")
	var y0: float = zhu_jue.position.y
	var biao_tu: TextureRect = zhu_jie.get_node("BiaoTiTu")
	var biao_y0: float = biao_tu.position.y
	await get_tree().create_timer(0.7).timeout
	_dui(you_yu.position.x > x0 + 20.0, "群鱼横向缓游在走（0.7 秒位移>20px）")
	_dui(absf(zhu_jue.position.y - y0) > 3.0, "主角悬浮呼吸在走（±8px 上下）")
	_dui(absf(biao_tu.position.y - biao_y0) > 2.0, "标题轻微浮动在走")
	_dui(biao_tu.size.x > 0.0 and absf(biao_tu.size.x / zhu_jie.fen_wei_ceng.size.x - 0.45) < 0.01,
			"标题缩放到约屏宽 45%")

	# ---- C：标题（Logo 图 + 旧文本断言兼容）----
	_dui(biao_tu.texture != null and biao_tu.texture.resource_path.contains("ui_biao_ti"),
			"标题用 ui_biao_ti Logo 图")
	var biao_labe: Label = zhu_jie.get_node("BiaoTi")
	_dui(biao_labe.text == "大鱼吃小鱼", "旧断言兼容：BiaoTi 文本仍是「大鱼吃小鱼」")
	_dui(not biao_labe.visible, "旧文本标题已隐藏（由 Logo 图替代）")
	_dui(zhu_jie.get_node("BanBen").text == "v0.3-原型", "版本号文本不变")

	# ---- D：按钮节点/信号完好（旧门禁面）+ 三态贴图 ----
	var an_ming := {
		"KaiShi": "_on_kai_shi_pressed", "JiXu": "_on_ji_xu_pressed", "SheZhi": "_on_she_zhi_pressed",
		"TuJian": "_on_tu_jian_pressed", "ChengJiu": "_on_cheng_jiu_pressed",
		"ZhenZhuShangDian": "_on_zhen_zhu_shang_dian_pressed", "LianXiChang": "_on_lian_xi_chang_pressed",
		"TuiChu": "_on_tui_chu_pressed",
	}
	var an_niu_wan_hao := true
	var xin_hao_wan_hao := true
	for ming in an_ming:
		var an: Button = zhu_jie.get_node_or_null("AnNiuZu/" + ming)
		if an == null or not (an is Button):
			an_niu_wan_hao = false
			print("    按钮缺失/类型变了: " + ming)
		elif not an.pressed.is_connected(Callable(zhu_jie, an_ming[ming])):
			xin_hao_wan_hao = false
			print("    信号断了: " + ming)
	_dui(an_niu_wan_hao, "8 个功能按钮全部在列且仍是 Button（AnNiuZu 路径不变）")
	_dui(xin_hao_wan_hao, "8 个按钮 pressed 信号接线完好")
	_dui(zhu_jie._pi_fu_an_niu != null and zhu_jie._pi_fu_an_niu is Button, "皮肤切换按钮（程序化）在")
	_dui(zhu_jie._mei_ri_an_niu != null and zhu_jie._mei_ri_an_niu is Button, "每日挑战按钮（程序化）在")
	_dui(not zhu_jie.get_node("AnNiuZu/JiXu").visible, "无中途存档：继续游戏应隐藏（旧断言）")
	var di_tu: Texture2D = load("res://assets/ui_zhu_jie_mian/ui_an_niu.png")
	_dui(di_tu != null and di_tu.get_size() == Vector2(360, 270), "ui_an_niu 三态条可加载（360x270 竖排三帧）")
	var san_tai_wan := true
	for an: Button in [zhu_jie.get_node("AnNiuZu/KaiShi"), zhu_jie._pi_fu_an_niu, zhu_jie._mei_ri_an_niu]:
		var yang_tong: StyleBox = an.get_theme_stylebox("normal")
		var yang_heng: StyleBox = an.get_theme_stylebox("hover")
		var yang_ya: StyleBox = an.get_theme_stylebox("pressed")
		if not (yang_tong is StyleBoxTexture and yang_heng is StyleBoxTexture and yang_ya is StyleBoxTexture):
			san_tai_wan = false
			print("    三态样式盒缺失: " + str(an))
		else:
			var qu_tong: Rect2 = (yang_tong.texture as AtlasTexture).region
			var qu_heng: Rect2 = (yang_heng.texture as AtlasTexture).region
			var qu_ya: Rect2 = (yang_ya.texture as AtlasTexture).region
			if qu_tong != Rect2(0, 0, 360, 90) or qu_heng != Rect2(0, 90, 360, 90) or qu_ya != Rect2(0, 180, 360, 90):
				san_tai_wan = false
				print("    三态帧切分不对: " + str(an))
	_dui(san_tai_wan, "按钮三态帧切分正确（常态帧 0 暗 / 悬停帧 1 亮 / 按下帧 2 暗）")

	# ---- E：每日挑战弹层九宫格 ----
	zhu_jie._on_mei_ri_pressed()
	await get_tree().process_frame
	var mei_ri_ceng: CanvasLayer = zhu_jie.get_node_or_null("MeiRiMianBan")
	_dui(mei_ri_ceng != null, "每日挑战预告弹层可打开（入口信号照旧）")
	var mei_ri_ban: PanelContainer = mei_ri_ceng.get_node_or_null("MeiRiBan")
	_dui(mei_ri_ban != null, "弹层底板 MeiRiBan 存在")
	var kuang: StyleBox = mei_ri_ban.get_theme_stylebox("panel") if mei_ri_ban != null else null
	_dui(kuang is StyleBoxTexture and (kuang as StyleBoxTexture).texture != null
			and (kuang as StyleBoxTexture).texture.resource_path.contains("ui_bian_kuang"),
			"弹层底板换 ui_bian_kuang 九宫格贴图")
	var kuang_tie: StyleBoxTexture = kuang as StyleBoxTexture
	_dui(kuang_tie != null and kuang_tie.texture_margin_left > 0.0 and kuang_tie.texture_margin_bottom > 0.0,
			"九宫格边距生效（非整图拉伸）")
	zhu_jie._guan_mei_ri_mian_ban()
	await get_tree().process_frame
	_dui(zhu_jie.get_node_or_null("MeiRiMianBan") == null, "弹层可关闭（关闭后节点消失）")

	# ---- D2：主界面设置面板结构复刻（ce_panding 旧断言面）----
	_dui(zhu_jie.has_node("ZhuSheZhiMianBan/SheZhiMianBan/MianBanLie/YinXiaoLie/YinXiaoHua"), "设置面板有音效音量滑条")
	_dui(zhu_jie.has_node("ZhuSheZhiMianBan/SheZhiMianBan/MianBanLie/BgmLie/BgmHua"), "设置面板有音乐音量滑条")
	_dui(zhu_jie.has_node("ZhuSheZhiMianBan/SheZhiMianBan/MianBanLie/YaoGanAnNiu"), "设置面板有摇杆侧边按钮")
	_dui(zhu_jie.has_node("ZhuSheZhiMianBan/SheZhiMianBan/MianBanLie/GuanBi"), "设置面板有关闭按钮")
	zhu_jie._on_she_zhi_pressed()
	_dui(zhu_jie.get_node("ZhuSheZhiMianBan/SheZhiMianBan").visible, "点设置后面板可见")
	zhu_jie.get_node("ZhuSheZhiMianBan")._on_guan_bi()
	_dui(not zhu_jie.get_node("ZhuSheZhiMianBan/SheZhiMianBan").visible, "关闭应收起主界面设置面板")

	# ---- F：源码/场景文本钉死 ----
	var gd_wen := FileAccess.get_file_as_string("res://scripts/zhu_jie_mian.gd")
	var tj_wen := FileAccess.get_file_as_string("res://scenes/ZhuJieMian.tscn")
	_dui(gd_wen.contains("ZhenZhuShangDian") and gd_wen.contains("ShangDian.tscn"), "旧门禁：珍珠商店入口接线保留")
	_dui(gd_wen.contains("shi_yong_pi_fu") and gd_wen.contains("pi_fu_dang_qian_id"), "旧门禁：皮肤循环切换走同一收口")
	_dui(gd_wen.contains("MeiRiTiaoZhan.qi_dong()"), "旧门禁：每日挑战局入口保留")
	_dui(not gd_wen.contains("ui_qun_yu_3") and not tj_wen.contains("ui_qun_yu_3"), "暖色写实风 ui_qun_yu_3 已弃用不被引用")
	_dui(gd_wen.contains("lie_kong_fei_yu"), "冰蓝飞鱼由脚本引用为第 4 条氛围鱼")
	_dui(not tj_wen.contains("beijing_3x3"), "主界面背景不再用 beijing_3x3（ChengJiu/TuJian 不受影响）")
	_dui(gd_wen.contains("ui_an_niu") and gd_wen.contains("ui_bian_kuang"),
			"按钮三态/弹层九宫格素材由脚本引用")
	_dui(tj_wen.contains("ui_zhu_bei_jing") and tj_wen.contains("ui_biao_ti"),
			"主界面背景/标题 Logo 素材由场景引用")

	zhu_jie.queue_free()
	await get_tree().process_frame
