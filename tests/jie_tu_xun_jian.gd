extends Node2D
# 截图巡检（非门禁，pao_pi.bat 按显式名单收集，本场景不在序列内）：
# 真渲染跑游戏 → 1) 主界面 ZhuJieMian  2) 游戏内海区精英巢（批次 54）各截一张 PNG
# 运行：Godot --path . res://tests/jie_tu_xun_jian.tscn（脚本自带 quit，可另加 --quit-after 兜底）

const SHU_CHU_MU := "D:/新游戏001/jie_tu"
const CHUANG_KUAN := 1600
const CHUANG_GAO := 900
const CHAO_QU := 4  # 截九宫中心海区（pian=4，精英鱼 = he_xin_xun_you_yu 核心巡游鱼）


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHU_CHU_MU)
	DisplayServer.window_set_size(Vector2i(CHUANG_KUAN, CHUANG_GAO))
	DisplayServer.window_set_position(
			(DisplayServer.screen_get_size() - Vector2i(CHUANG_KUAN, CHUANG_GAO)) / 2)
	await get_tree().process_frame

	# —— 第一张：主界面（批次 50 分件拼装；等氛围层动画起来再截）——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie: CanvasLayer = (load("res://scenes/ZhuJieMian.tscn") as PackedScene).instantiate()
	add_child(zhu_jie)
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/zhu_jie_mian.png")
	zhu_jie.queue_free()
	await get_tree().process_frame

	# —— 第二张：游戏内精英巢（批次 54，main.gd 已接线 JingYingChao）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang)
	await get_tree().process_frame
	var chao_guan: Node = zhu_chang.get_node_or_null("JingYingChao")
	if chao_guan == null or chao_guan.chao_men.is_empty():
		push_error("JingYingChao 未接线或未布巢")
		get_tree().quit(1)
		return
	var dian: Vector2 = chao_guan.chao_men[CHAO_QU]["dian"]
	# 玩家瞬移到巢点正下方：相机每帧跟玩家走（main.gd _process），巢环+常驻精英入画中上
	zhu_chang.yu.global_position = dian + Vector2(0.0, 220.0)
	zhu_chang.camera.global_position = zhu_chang.yu.global_position
	zhu_chang.camera.reset_smoothing()
	await get_tree().create_timer(1.2).timeout  # 等精英鱼/巢视觉/登场特效渲染
	zhu_chang.camera.reset_smoothing()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/jing_ying_chao.png")

	# —— 第三张：商店页含图标（批次 57：19 件商品卡图标行）——
	zhu_chang.queue_free()
	await get_tree().process_frame
	CunDang.qing_chu_zhong_tu()
	var shang_dian: CanvasLayer = (load("res://scenes/ShangDian.tscn") as PackedScene).instantiate()
	add_child(shang_dian)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/shang_dian.png")
	shang_dian.queue_free()
	await get_tree().process_frame

	# —— 第四张：图鉴隐藏技卡页（批次 57：隐藏技卡专属图标，切主动技页含 5 张隐藏卡）——
	CunDang.qing_chu_zhong_tu()
	var tu_jian: CanvasLayer = (load("res://scenes/TuJian.tscn") as PackedScene).instantiate()
	add_child(tu_jian)
	await get_tree().process_frame
	tu_jian.call(&"_qie_huan", &"zhu_dong")
	await get_tree().process_frame
	# 滚到主动技页末尾：隐藏技卡（奇点探索/万鱼朝宗/时之洄游等）排在网格后段
	var gun_dong: ScrollContainer = tu_jian.get_node_or_null("GunDong") as ScrollContainer
	if gun_dong != null:
		gun_dong.scroll_vertical = int(gun_dong.get_v_scroll_bar().max_value)
	await get_tree().create_timer(0.4).timeout
	gun_dong.scroll_vertical = int(gun_dong.get_v_scroll_bar().max_value)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/tu_jian_yin_cang.png")
	# —— 4b：图鉴鱼页底部·深渊利维坦卡（批次58：B2 大立绘登记销账）——
	tu_jian.call(&"_qie_huan", &"yu")
	await get_tree().process_frame
	if gun_dong != null:
		gun_dong.scroll_vertical = int(gun_dong.get_v_scroll_bar().max_value)
	await get_tree().create_timer(0.4).timeout
	gun_dong.scroll_vertical = int(gun_dong.get_v_scroll_bar().max_value)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/li_wei_tan.png")
	# —— 4c：图鉴鱼页·十二区域鱼专属立绘（批次59：B1 立绘接线 + 微光群游鱼成群版卡面）——
	# 区域鱼卡排在基础鱼种之后，按标题定位首条区域鱼卡（锚链剃刀鱼）精确滚到该行
	tu_jian.call(&"_qie_huan", &"yu")
	await get_tree().process_frame
	var qu_yu_ka: Control = _zhao_biao_qian_ka(tu_jian, "锚链剃刀鱼")
	if qu_yu_ka != null and gun_dong != null:
		gun_dong.scroll_vertical = int(qu_yu_ka.global_position.y
				- gun_dong.global_position.y + gun_dong.scroll_vertical) - 10
	else:
		if gun_dong != null:
			gun_dong.scroll_vertical = 0
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/qu_yu_yu.png")
	tu_jian.queue_free()
	await get_tree().process_frame

	# —— 第五张：游戏内同屏物件（批次 57：精英巢 + 宝箱 + 珍珠矿，摆进画框）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang2: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang2)
	await get_tree().process_frame
	var chao_guan2: Node = zhu_chang2.get_node_or_null("JingYingChao")
	if chao_guan2 == null or chao_guan2.chao_men.is_empty():
		push_error("JingYingChao 未接线或未布巢")
		get_tree().quit(1)
		return
	var dian2: Vector2 = chao_guan2.chao_men[CHAO_QU]["dian"]
	zhu_chang2.yu.global_position = dian2 + Vector2(0.0, 220.0)
	zhu_chang2.camera.global_position = zhu_chang2.yu.global_position
	zhu_chang2.camera.reset_smoothing()
	# 同屏布件：宝箱 / 珍珠矿 / 热泉摆进画框左右下角（物件脚本回退/贴图态都能验）
	var bao_xiang: Node2D = (load("res://scripts/shi_jian_bao_xiang.gd") as GDScript).new()
	bao_xiang.position = dian2 + Vector2(-330.0, 330.0)
	zhu_chang2.add_child(bao_xiang)
	var kuang: Node2D = (load("res://scripts/zhen_zhu_kuang.gd") as GDScript).new()
	kuang.position = dian2 + Vector2(330.0, 330.0)
	zhu_chang2.add_child(kuang)
	await get_tree().create_timer(1.2).timeout
	zhu_chang2.camera.reset_smoothing()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/jing_ying_chao.png")  # 覆盖为「精英巢+宝箱+矿」同屏版
	zhu_chang2.queue_free()
	await get_tree().process_frame

	# —— 第六张：战斗中元素特效演示帧（批次58：C1 六元素命中变体 + C2 三被动变体同屏）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang3: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang3)
	await get_tree().create_timer(1.0).timeout
	var xin_wei: Vector2 = zhu_chang3.yu.global_position
	# C1 六攻击变体横排展开（bo_ming_yuan_su 走 bian_* 真图键；_quan_ju_cd 逐个清防互斥）
	var yuan_su_lie: Array[StringName] = [&"wu_li", &"dian", &"du", &"bing", &"huo", &"shui_hua"]
	for i in yuan_su_lie.size():
		TeXiaoKu._quan_ju_cd.clear()
		var fx: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yan_shi_jia_ce_shi", zhu_chang3,
				xin_wei + Vector2(-450.0 + 180.0 * i, 60.0), 170.0, {&"mian_cd": true}, yuan_su_lie[i])
		if fx == null:
			push_error("演示特效未播出（%s）——检查 v2 bian_* 图集是否入库" % yuan_su_lie[i])
	# C2 三被动变体贴着玩家播（bo_bei_dong 内部查元素，挂持有者位置）
	var bei_yang: Dictionary = {&"tan_shi_hui_fu": Vector2(-140.0, -230.0), &"ying_lin_fan_ji": Vector2.ZERO, &"du_xian": Vector2(140.0, -230.0)}
	for bian_hao: StringName in bei_yang:
		TeXiaoKu._quan_ju_cd.clear()
		var ji: Node2D = zhu_chang3.yu
		var yuan_wei: Vector2 = xin_wei + bei_yang[bian_hao]
		ji.global_position = yuan_wei
		var fx_b: Node2D = TeXiaoKu.bo_bei_dong(bian_hao, ji)
		if fx_b == null:
			push_error("演示被动未播出（%s）——检查 v2 bian_* 图集是否入库" % bian_hao)
	zhu_chang3.yu.global_position = xin_wei
	zhu_chang3.camera.global_position = xin_wei
	zhu_chang3.camera.reset_smoothing()
	await get_tree().create_timer(0.22).timeout  # 6 帧 @14fps ≈0.43s，0.22s 取中段峰值帧
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/te_xiao_yan_shi.png")

	# —— 第七张：主菜单每日挑战面板·词缀图标（批次59：B5 96px 词缀图标行）——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie2: CanvasLayer = (load("res://scenes/ZhuJieMian.tscn") as PackedScene).instantiate()
	add_child(zhu_jie2)
	await get_tree().create_timer(0.6).timeout
	zhu_jie2.call(&"_da_kai_mei_ri_mian_ban")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/mei_ri_ci_zhui.png")
	zhu_jie2.queue_free()
	await get_tree().process_frame

	# —— 第八张：成就页徽标（批次59：B7 形态卡覆盖 + 长线卡徽标位）——
	CunDang.qing_chu_zhong_tu()
	var cheng_jiu: CanvasLayer = (load("res://scenes/ChengJiu.tscn") as PackedScene).instantiate()
	add_child(cheng_jiu)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/cheng_jiu.png")
	cheng_jiu.queue_free()
	await get_tree().process_frame

	# —— 第九张：套装激活横幅配图（批次59：B4 128px 套装图标）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang4: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang4)
	await get_tree().create_timer(0.8).timeout
	zhu_chang4.call(&"_on_tao_zhuang_ji_huo", {"ming_zi": "冰渊之握", "dang": 2})
	await get_tree().create_timer(0.4).timeout  # 横幅亮起中（2 秒内）截图标+文字
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/tao_zhuang.png")
	zhu_chang4.queue_free()
	await get_tree().process_frame

	# —— 第十张：主界面设置面板（批次60：「画风」按钮已删，面板只余音量/摇杆/关闭）——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie3: CanvasLayer = (load("res://scenes/ZhuJieMian.tscn") as PackedScene).instantiate()
	add_child(zhu_jie3)
	await get_tree().create_timer(0.6).timeout
	zhu_jie3.zhu_she_zhi_mian_ban.da_kai()
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/SheZhi.png")
	zhu_jie3.queue_free()
	await get_tree().process_frame

	# —— 第十一张：局内贴身收敛（批次60：被动变体垫背层 z=-1 + 半透明 0.55 + 缩 0.85，
	#    玩家本体不再被「整条鱼」式特效盖住；吞食拉鱼等合理动画不受影响）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang5: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang5)
	await get_tree().create_timer(1.0).timeout
	var dun_wei: Vector2 = zhu_chang5.yu.global_position
	# 吞食相关两被动变体贴着玩家播：吞噬恢复→增益环（金环+黄三角）/ 暴食连锁→吸血丝（紫红螺旋）
	for bian_hao: StringName in [&"tan_shi_hui_fu", &"bao_shi_lian_suo"]:
		TeXiaoKu._quan_ju_cd.clear()
		var fx_c: Node2D = TeXiaoKu.bo_bei_dong(bian_hao, zhu_chang5.yu)
		if fx_c == null:
			push_error("贴身收敛演示未播出（%s）——检查 v2 bian_* 图集是否入库" % bian_hao)
	zhu_chang5.camera.global_position = dun_wei
	zhu_chang5.camera.reset_smoothing()
	await get_tree().create_timer(0.22).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/fu_tei_xiu_fu.png")
	zhu_chang5.queue_free()
	await get_tree().process_frame

	# —— 第十二张：状态卡新挂点（批次60：电麻/毒晕图标挂画面居中正下方，横排自适应，
	#    半条亮起 <100 不失控，避让左下摇杆与右下技能钮）——
	CunDang.qing_chu_zhong_tu()
	var zhu_chang6: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	add_child(zhu_chang6)
	await get_tree().create_timer(0.8).timeout
	ZhangBen.dian_ma = 45.0
	ZhangBen.du_yun = 45.0
	await get_tree().create_timer(0.3).timeout  # _process 每帧刷新亮度 + 底部居中铺排
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/buff_wei_zhi.png")
	zhu_chang6.queue_free()
	await get_tree().process_frame

	print("jie_tu_wan_bi pian=%d dian=%s" % [CHAO_QU, dian2])
	get_tree().quit(0)


func _zhao_biao_qian_ka(gen: Node, biao_qian: String) -> Control:
	# 递归找标题匹配的图鉴卡：PanelContainer → 首个 VBox → 首个 Label 文本 = 卡题
	for zi in gen.get_children():
		if zi is PanelContainer:
			for lie in zi.get_children():
				if lie is VBoxContainer:
					for kua in lie.get_children():
						if kua is Label and kua.text == biao_qian:
							return zi
		var shen: Control = _zhao_biao_qian_ka(zi, biao_qian)
		if shen != null:
			return shen
	return null


func _jie_tu(lu_jing: String) -> void:
	var tu := get_viewport().get_texture().get_image()
	if tu == null:
		push_error("截图取像失败: " + lu_jing)
		return
	tu.convert(Image.FORMAT_RGBA8)  # hdr_2d 开启时取到的是浮点格式，转 8bit 再落盘
	var cuo := tu.save_png(lu_jing)
	print("jie_tu %s cuo_wu=%d" % [lu_jing, cuo])
