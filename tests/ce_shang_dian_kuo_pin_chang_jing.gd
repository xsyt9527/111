extends Node2D
# 批次 45（2026-12-05）珍珠商店扩品测试（场景模式：皮肤调色 / 开局倾向 / 进化倾向 / 无尽跳层）
#   A 扩品商品表：SHANG_PIN 19 件（批次 55 再扩 7）；四类新品定义齐全；价格递增/封顶与批次 39 同口径
#   B 皮肤解锁与切换：买断扣珍珠→自动穿上；未拥有/重复买断/珍珠不足拒绝；存档跨局保持；清进度回默认
#   C 皮肤渲染：玩家鱼 self_modulate 调色路径（Yu._ready 自动应用 + ying_yong_pi_fu 运行时应用；
#     状态染色 modulate 与皮肤 self_modulate 互不覆盖）；渲染参数断言
#   D 开局携带技偏好：囤票 0~3、开局消耗一张置 dai_ji_qi_yong、首轮 3 选 1 首位必出控制系、票尽不启用
#   E 进化倾向：qing_xiang_gai_lv 数值表；隐藏礼方向 75% 统计；sui_ji_chou_ji 强制/禁止隐藏旁路；
#     没买倾向时批次 34 口径不变
#   F 无尽跳层：起步层数 1/6/11/16、封顶 +15、存档保持；难度 ×(1+0.25×层) 与最高层记录按层号同步；
#     Main 造船层号注入源码钉死
#   G 拒绝口径：满级/满囤/珍珠不足拒绝，购买即写盘跨局保持
#   H 商店页 UI：19 张卡（4 皮肤卡），购买皮肤/使用/使用中按钮态与横幅反馈
#   I 源码接线钉死：yu 皮肤口 / 账本两挂点 / 弹窗倾向收口 / 存档字段 / 主菜单切肤 / 商店页
#   J 批次 55 扩品二（2026-12-06）：矿感应/护盾/复活/双倍卡/连击钟/磁石/任务加急的生效行为、
#     消耗口径、卡片品类角标与源码挂点钉死
# 运行：Godot --headless --path . res://tests/ce_shang_dian_kuo_pin_chang_jing.tscn --quit-after 6000
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const SHANG_DIAN := preload("res://scripts/shang_dian.gd")
const DAN_JIAO_BEN := preload("res://scripts/neng_li_dan_chuang.gd")  # 弹窗脚本（无 class_name，静态函数走常量）
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")
const SHANG_DIAN_CHANGJING := preload("res://scenes/ShangDian.tscn")
const DANC_HUANG_CHANGJING := preload("res://scenes/NengLiDanChuang.tscn")
const YU_CHANGJING := preload("res://scenes/Yu.tscn")
const CUN_LU_JING := "user://test_shang_kuo_pin_cun.json"


var passed := 0
var failed := 0
var _si_wang_shu := 0  # 批次 55：浴血重生行为断言的死亡计数（信号监听）


func _ji_si_wang() -> void:
	_si_wang_shu += 1


func _ready() -> void:
	await _pao()
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().create_timer(0.5).timeout.connect(
			get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _deng_ji(id: StringName) -> int:
	return int(CunDang.shang_dian_deng_ji.get(id, 0))


func _fu_wei() -> void:
	# 每组前置：独立临时存档 + 全新账面（不碰其他测试的档位文件）
	CunDang.lu_jing = CUN_LU_JING
	CunDang.zai_ru()
	CunDang.shang_dian_deng_ji.clear()
	CunDang.dang_qian_pi_fu = &""
	CunDang.zhen_zhu_shu = 0
	ZhangBen.chong_zhi()


func _ka_an_niu(ka: Node) -> Button:
	# 商品卡按钮：卡结构 = PanelContainer > VBox > [Ming, Zhuang, (色块), AnNiu]（按钮恒为末位）
	var lie := ka.get_child(0)
	return lie.get_child(lie.get_child_count() - 1) as Button


func _pao() -> void:
	await get_tree().process_frame
	_fu_wei()

	# ---------- A 扩品商品表与价格口径 ----------
	print("[A] 扩品商品表与价格口径")
	_dui(SHANG_DIAN.SHANG_PIN.size() == 19, "A1：SHANG_PIN 共 19 件（4 旧 + 4 新品 + 4 皮肤 + 批次 55 扩品 7）")
	_dui(str(SHANG_DIAN.zhao_shang_pin(&"dai_ji").ming) == "开局携带技偏好"
			and int(SHANG_DIAN.zhao_shang_pin(&"dai_ji").zui_duo) == 3,
			"A2：开局携带技偏好：定义在表、封顶 3 张（囤货上限）")
	_dui(int(SHANG_DIAN.zhao_shang_pin(&"zhu_dong_qing_xiang").zui_duo) == 2
			and absf(float(SHANG_DIAN.zhao_shang_pin(&"zhu_dong_qing_xiang").mei_ji) - 0.125) < 0.0001
			and int(SHANG_DIAN.zhao_shang_pin(&"bei_dong_qing_xiang").zui_duo) == 2
			and absf(float(SHANG_DIAN.zhao_shang_pin(&"bei_dong_qing_xiang").mei_ji) - 0.125) < 0.0001,
			"A3：主动/被动倾向：各封顶 2 级、每级 +12.5% 权重")
	_dui(int(SHANG_DIAN.zhao_shang_pin(&"tiao_ceng").zui_duo) == 3
			and absf(float(SHANG_DIAN.zhao_shang_pin(&"tiao_ceng").mei_ji) - 5.0) < 0.0001,
			"A4：无尽跳层：封顶 3 级、每级 +5 层")
	var pi_fu_ids: Array[StringName] = [&"pi_fu_rong_yan_cheng", &"pi_fu_you_zi",
			&"pi_fu_fei_cui", &"pi_fu_liu_jin"]
	var pi_fu_se_set := {}
	var pi_fu_quan_bu := true
	for id in pi_fu_ids:
		var shang_pin := SHANG_DIAN.zhao_shang_pin(id)
		if not SHANG_DIAN.shi_pi_fu(id) or str(shang_pin.get("se", Color.WHITE)) == str(Color.WHITE):
			pi_fu_quan_bu = false
		pi_fu_se_set[str(shang_pin.get("se", Color.WHITE))] = true
	_dui(pi_fu_quan_bu and pi_fu_se_set.size() == 4,
			"A5：四款皮肤（熔岩橙/幽紫/翡翠/鎏金）：lei=pi_fu、主题色互不相同且非纯白")
	_dui(SHANG_DIAN.jia_ge(&"dai_ji") == 20 and SHANG_DIAN.jia_ge(&"zhu_dong_qing_xiang") == 30
			and SHANG_DIAN.jia_ge(&"bei_dong_qing_xiang") == 30 and SHANG_DIAN.jia_ge(&"tiao_ceng") == 40,
			"A6：新品首件价格 20/30/30/40（批次 39 口径：基础价起拍）")
	_dui(absf(SHANG_DIAN.jia_cheng_zhi(&"tiao_ceng", 2) - 10.0) < 0.0001
			and SHANG_DIAN.tiao_ceng_jia_ceng(0) == 0 and SHANG_DIAN.tiao_ceng_jia_ceng(1) == 5
			and SHANG_DIAN.tiao_ceng_jia_ceng(2) == 10 and SHANG_DIAN.tiao_ceng_jia_ceng(3) == 15
			and SHANG_DIAN.tiao_ceng_jia_ceng(9) == 15,
			"A7：跳层换算：jia_cheng_zhi 每级 5 层，封顶 +15（超买等级钳到 3）")
	_dui(absf(SHANG_DIAN.qing_xiang_gai_lv(0, 0) - 0.5) < 0.0001
			and absf(SHANG_DIAN.qing_xiang_gai_lv(1, 0) - 0.625) < 0.0001
			and absf(SHANG_DIAN.qing_xiang_gai_lv(2, 0) - 0.75) < 0.0001
			and absf(SHANG_DIAN.qing_xiang_gai_lv(0, 2) - 0.25) < 0.0001
			and absf(SHANG_DIAN.qing_xiang_gai_lv(2, 2) - 0.5) < 0.0001
			and absf(SHANG_DIAN.qing_xiang_gai_lv(9, 0) - 0.75) < 0.0001,
			"A8：倾向概率表：50%→62.5%→75%，双买抵消，钳制 25%~75%")
	_dui(not SHANG_DIAN.shi_pi_fu(&"xue_liang") and SHANG_DIAN.pi_fu_se(&"xue_liang") == Color.WHITE
			and SHANG_DIAN.pi_fu_se(&"bu_cun_zai_de_pi_fu") == Color.WHITE,
			"A9：非皮肤/未知 id 主题色 = 纯白（默认原色口径）")
	var bai_dui_yi_zhi := CunDang.PI_FU_ID_ZU.size() == 4
	for bai_id in CunDang.PI_FU_ID_ZU:
		if not SHANG_DIAN.shi_pi_fu(bai_id):
			bai_dui_yi_zhi = false
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		if SHANG_DIAN.shi_pi_fu(shang_pin.id) and not CunDang.PI_FU_ID_ZU.has(shang_pin.id):
			bai_dui_yi_zhi = false
	_dui(bai_dui_yi_zhi,
			"A10：cun_dang 白名单与商店皮肤表两表一致（防漂移；cun_dang 不能 preload 商店脚本断编译环）")

	# ---------- B 皮肤解锁、切换与跨局存档 ----------
	print("[B] 皮肤解锁、切换与跨局存档")
	_fu_wei()
	CunDang.zhen_zhu_shu = 100
	_dui(not SHANG_DIAN.shi_fou_yi_gou_pi_fu(&"pi_fu_rong_yan_cheng"),
			"B1：初始未拥有熔岩橙")
	_dui(not SHANG_DIAN.shi_yong_pi_fu(&"pi_fu_rong_yan_cheng"),
			"B2：未拥有皮肤切换被拒")
	_dui(SHANG_DIAN.gou_mai(&"pi_fu_rong_yan_cheng") and CunDang.zhen_zhu_shu == 75,
			"B3：买断熔岩橙：扣 25 珍珠（100→75）")
	_dui(SHANG_DIAN.shi_fou_yi_gou_pi_fu(&"pi_fu_rong_yan_cheng")
			and SHANG_DIAN.pi_fu_dang_qian_id() == &"pi_fu_rong_yan_cheng"
			and SHANG_DIAN.pi_fu_dang_qian_se() == Color(1.0, 0.42, 0.2),
			"B4：买断即自动穿上：dang_qian_pi_fu 与主题色（渲染取值口）同步")
	CunDang.bao_cun()
	CunDang.dang_qian_pi_fu = &"gai_luan"
	CunDang.shang_dian_deng_ji.clear()
	CunDang.zai_ru()
	_dui(SHANG_DIAN.shi_fou_yi_gou_pi_fu(&"pi_fu_rong_yan_cheng")
			and SHANG_DIAN.pi_fu_dang_qian_id() == &"pi_fu_rong_yan_cheng",
			"B5：皮肤解锁与装备写盘后读回保持（跨局）")
	_dui(not SHANG_DIAN.shi_yong_pi_fu(&"pi_fu_you_zi"),
			"B6：切换未拥有的幽紫被拒")
	_dui(SHANG_DIAN.gou_mai(&"pi_fu_you_zi") and CunDang.zhen_zhu_shu == 35
			and SHANG_DIAN.pi_fu_dang_qian_id() == &"pi_fu_you_zi",
			"B7：买断幽紫（40 珍珠）：再买自动换装")
	_dui(SHANG_DIAN.shi_yong_pi_fu(&"pi_fu_rong_yan_cheng")
			and SHANG_DIAN.pi_fu_dang_qian_id() == &"pi_fu_rong_yan_cheng",
			"B8：两件已购皮肤之间自由切换")
	_dui(SHANG_DIAN.shi_yong_pi_fu(&"") and SHANG_DIAN.pi_fu_dang_qian_id() == &""
			and SHANG_DIAN.pi_fu_dang_qian_se() == Color.WHITE,
			"B9：切回默认原色（空 id 收口）")
	var zhu_shu_qian := CunDang.zhen_zhu_shu
	_dui(not SHANG_DIAN.gou_mai(&"pi_fu_rong_yan_cheng") and CunDang.zhen_zhu_shu == zhu_shu_qian,
			"B10：已买断皮肤再买被拒（zui_duo=1 封顶）且不扣珍珠")
	CunDang.zhen_zhu_shu = 5
	_dui(not SHANG_DIAN.gou_mai(&"pi_fu_fei_cui") and CunDang.zhen_zhu_shu == 5,
			"B11：珍珠不足买翡翠（55）被拒、不扣账")
	_fu_wei()
	CunDang.zhen_zhu_shu = 100
	SHANG_DIAN.gou_mai(&"pi_fu_liu_jin")
	CunDang.tiao_shi_qing_chu_jin_du()
	_dui(SHANG_DIAN.pi_fu_dang_qian_id() == &"" and not SHANG_DIAN.shi_fou_yi_gou_pi_fu(&"pi_fu_liu_jin"),
			"B12：清进度：皮肤解锁随商店等级表清空、装备回默认原色")

	# ---------- C 皮肤渲染（玩家鱼 self_modulate 调色路径） ----------
	print("[C] 皮肤渲染（self_modulate 调色路径）")
	_fu_wei()
	var yu: Yu = YU_CHANGJING.instantiate()
	add_child(yu)
	var jing_ling := yu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	_dui(jing_ling != null and jing_ling.self_modulate == Color.WHITE
			and yu.ben_se == Color.WHITE,
			"C1：无皮肤时玩家鱼 self_modulate 纯白（默认原色）")
	yu.ying_yong_pi_fu(Color(1.0, 0.42, 0.2))
	_dui(jing_ling.self_modulate == Color(1.0, 0.42, 0.2) and yu.ben_se == Color(1.0, 0.42, 0.2),
			"C2：ying_yong_pi_fu 运行时应用熔岩橙：self_modulate 与 ben_se 同步写入")
	jing_ling.modulate = Color(0.5, 0.8, 1.0)  # 模拟放电蓝状态染色（走 modulate）
	jing_ling.modulate = Color.WHITE  # 状态结束复原到纯白（现状代码口径）
	_dui(jing_ling.self_modulate == Color(1.0, 0.42, 0.2),
			"C3：状态染色走 modulate 且复原到 WHITE，皮肤 self_modulate 不被洗掉")
	yu.free()
	CunDang.shang_dian_deng_ji[&"pi_fu_fei_cui"] = 1
	CunDang.dang_qian_pi_fu = &"pi_fu_fei_cui"
	var yu2: Yu = YU_CHANGJING.instantiate()
	add_child(yu2)
	var jing_ling2 := yu2.get_node("AnimatedSprite2D") as AnimatedSprite2D
	_dui(jing_ling2 != null and jing_ling2.self_modulate == Color(0.2, 0.85, 0.5)
			and yu2.ben_se == Color(0.2, 0.85, 0.5),
			"C4：进局自动应用：Yu._ready 从存档当前皮肤取色渲染（翡翠）")
	yu2.free()
	# ---------- C·批次61：B6 皮肤序列条接线 + 换形态跟随 + 进化形态色板染色 ----------
	print("[C2] 批次61 皮肤序列条与染色管线")
	CunDang.dang_qian_pi_fu = &"pi_fu_fei_cui"
	CunDang.shang_dian_deng_ji[&"pi_fu_fei_cui"] = 1
	ZhangBen.kai_ju_xing_tai(load("res://data/xingtai/ao_tu_wo_niu_yu.tres"))
	var pi_fu_yu61: Yu = YU_CHANGJING.instantiate()
	add_child(pi_fu_yu61)
	var pi_fu_jing61 := pi_fu_yu61.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var pi_fu_kuang61 := pi_fu_jing61.sprite_frames.get_frame_texture(&"you", 0) as AtlasTexture
	_dui(pi_fu_jing61.self_modulate == Color.WHITE and pi_fu_yu61.ben_se == Color.WHITE,
			"C5：进局穿翡翠：专属序列条接上（fu_fei_cui_ao_tu_wo_niu_yu）时 self_modulate 归白")
	_dui(pi_fu_kuang61 != null and pi_fu_kuang61.atlas != null
			and pi_fu_kuang61.atlas.resource_path == "res://assets/sucai/pi_fu/fu_fei_cui_ao_tu_wo_niu_yu.png"
			and pi_fu_jing61.sprite_frames.get_frame_count(&"you") == 6
			and absf(pi_fu_jing61.sprite_frames.get_animation_speed(&"you") - 10.0) < 0.0001,
			"C6：皮肤序列条 = 6 帧 AtlasTexture（B6 交付条）+ you 10fps 循环")
	pi_fu_yu61.ying_yong_xing_tai(load("res://data/xingtai/qi_yu.tres"))
	var pi_fu_kuang_qi61 := pi_fu_jing61.sprite_frames.get_frame_texture(&"you", 0) as AtlasTexture
	_dui(pi_fu_kuang_qi61 != null and pi_fu_kuang_qi61.atlas != null
			and pi_fu_kuang_qi61.atlas.resource_path == "res://assets/sucai/pi_fu/fu_fei_cui_qi_yu.png",
			"C7：换形态跟随：ying_yong_xing_tai 切旗鱼后贴图随形态换 fu_fei_cui_qi_yu")
	pi_fu_yu61.ying_yong_xing_tai(load("res://data/xingtai/ao_tu_wo_niu_yu.tres"))
	var pi_fu_kuang_hui61 := pi_fu_jing61.sprite_frames.get_frame_texture(&"you", 0) as AtlasTexture
	_dui(pi_fu_kuang_hui61 != null and pi_fu_kuang_hui61.atlas != null
			and pi_fu_kuang_hui61.atlas.resource_path == "res://assets/sucai/pi_fu/fu_fei_cui_ao_tu_wo_niu_yu.png",
			"C8：换形态跟随（退级）：切回蜗牛鱼后贴图换回 fu_fei_cui_ao_tu_wo_niu_yu")
	_dui(pi_fu_yu61._pi_fu_xu_lie_tiao(&"", &"ao_tu_wo_niu_yu") == null
			and pi_fu_yu61._pi_fu_xu_lie_tiao(&"pi_fu_fei_cui", &"bu_cun_zai_de_xing_tai") == null,
			"C9：缺图回退守卫：无皮肤 / 形态无对应序列条 → null（现版条 + 调色路径）")
	var pi_fu_jin_hua61 := JinHuaKu.zhao(&"qian_yan_lei_po_yu")
	_dui(pi_fu_jin_hua61 != null, "C10：染色管线前置：JinHuaKu.zhao(浅岩雷破鱼) 命中（带骨骼 rig）")
	pi_fu_yu61._ying_yong_jin_hua(pi_fu_jin_hua61)
	var pi_fu_rig61 := pi_fu_yu61.get_node("YuRig") as YuRigYingLing
	var pi_fu_wang61 := pi_fu_rig61._rig.get_node_or_null("Visuals/BodyMesh") as Polygon2D
	var pi_fu_fei_bai61 := 0
	if pi_fu_wang61 != null:
		for se in pi_fu_wang61.vertex_colors:
			if se != Color.WHITE:
				pi_fu_fei_bai61 += 1
	_dui(pi_fu_rig61 != null and pi_fu_rig61.zai_bo() and pi_fu_wang61 != null
			and pi_fu_wang61.vertex_colors.size() == pi_fu_wang61.polygon.size() and pi_fu_fei_bai61 > 0,
			"C11：进化形态染色管线：穿翡翠进化 → rig BodyMesh 顶点色按十色色板铺梯度（非全白）")
	var pi_fu_zui_an61 := 1.0
	var pi_fu_he61 := 0.0
	if pi_fu_wang61 != null:
		for se in pi_fu_wang61.vertex_colors:
			pi_fu_zui_an61 = minf(pi_fu_zui_an61, se.v)
			pi_fu_he61 += se.v
	_dui(pi_fu_zui_an61 >= 0.55 and pi_fu_he61 / pi_fu_wang61.vertex_colors.size() >= 0.70,
			"C14：染色亮度保底：顶点色最低明度 V≥0.55 且均值 V≥0.70（向白混 55% 保原画亮度，修批次61隐形 bug）")
	_dui(pi_fu_jing61.self_modulate == Color.WHITE and pi_fu_yu61.ben_se == Color.WHITE,
			"C12：rig 接管配色时本体序列帧归白（防退回瞬间串色）")
	CunDang.dang_qian_pi_fu = &""
	pi_fu_yu61._ying_yong_jin_hua(pi_fu_jin_hua61)  # 批次61：二次进化重建 rig，BodyMesh 是新实例
	var pi_fu_wang_new61 := (pi_fu_yu61.get_node("YuRig") as YuRigYingLing)._rig.get_node_or_null("Visuals/BodyMesh") as Polygon2D
	var pi_fu_quan_bai61 := true
	if pi_fu_wang_new61 != null:
		for se in pi_fu_wang_new61.vertex_colors:
			if se != Color.WHITE:
				pi_fu_quan_bai61 = false
	_dui(pi_fu_wang_new61 != null and pi_fu_quan_bai61,
			"C13：默认原色：无皮肤时 rig 顶点色全白 = 原画本色（旧观感不变）")
	pi_fu_yu61.free()
	_fu_wei()

	# ---------- D 开局携带技偏好（囤票 / 开局消耗 / 首轮首位控制系） ----------
	print("[D] 开局携带技偏好")
	_fu_wei()
	CunDang.zhen_zhu_shu = 200
	_dui(SHANG_DIAN.gou_mai(&"dai_ji") and SHANG_DIAN.dai_ji_sheng_yu_pian() == 1
			and SHANG_DIAN.jia_ge(&"dai_ji") == 35,
			"D1：买第 1 张票 20 珍珠，囤 1 张，下一张涨到 35（递增口径）")
	_dui(SHANG_DIAN.gou_mai(&"dai_ji") and SHANG_DIAN.gou_mai(&"dai_ji")
			and SHANG_DIAN.dai_ji_sheng_yu_pian() == 3 and CunDang.zhen_zhu_shu == 95,
			"D2：再买两张（35+50 珍珠）：囤满 3 张（200-105=95）")
	_dui(not SHANG_DIAN.gou_mai(&"dai_ji") and SHANG_DIAN.dai_ji_sheng_yu_pian() == 3,
			"D3：囤满 3 张再买被拒（上限口径）")
	ZhangBen.kai_ju_xing_tai(CunDang.XING_TAI_ZU[0])
	_dui(ZhangBen.dai_ji_qi_yong and _deng_ji(&"dai_ji") == 2,
			"D4：开局自动消耗一张：dai_ji_qi_yong 置位、囤票 3→2")
	var dan = DANC_HUANG_CHANGJING.instantiate()
	add_child(dan)
	await get_tree().process_frame
	dan._kai_shi()
	_dui(dan.dang_qian_san_zhang.size() >= 1
			and SHU_ZHI.KONG_ZHI_LEI.has((dan.dang_qian_san_zhang[0] as NengLi).bian_hao),
			"D5：启用票的首轮 3 选 1：首位必为控制系（首张必刷偏好系）")
	_dui(dan._dai_ji_yi_yong and _deng_ji(&"dai_ji") == 2,
			"D6：本轮只强制一次（_dai_ji_yi_yong），囤票不再扣")
	dan.free()
	get_tree().paused = false  # _kai_shi 会暂停树，断言完必须解冻
	ZhangBen.chong_zhi()
	_dui(not ZhangBen.dai_ji_qi_yong,
			"D7：重开一局（chong_zhi）携带态复位，等下次开局按囤票重新判定")
	var dan2 = DANC_HUANG_CHANGJING.instantiate()
	add_child(dan2)
	await get_tree().process_frame
	dan2._kai_shi()
	_dui(not dan2._dai_ji_yi_yong,
			"D8：没票的开局不置启用态（首轮正常随机）")
	dan2.free()
	get_tree().paused = false
	ZhangBen.chong_zhi()
	CunDang.shang_dian_deng_ji.erase(&"dai_ji")  # 囤票清零：验票尽口径
	ZhangBen.kai_ju_xing_tai(CunDang.XING_TAI_ZU[0])
	_dui(not ZhangBen.dai_ji_qi_yong and _deng_ji(&"dai_ji") == 0,
			"D9：票尽（囤 0）开局：不消耗、不启用")
	_fu_wei()

	# ---------- E 进化倾向（隐藏礼方向加权） ----------
	print("[E] 进化倾向")
	_fu_wei()
	_dui(SHANG_DIAN.qing_xiang_deng_ji(true) == 0 and SHANG_DIAN.qing_xiang_deng_ji(false) == 0,
			"E1：未购倾向时双向等级 0")
	CunDang.shang_dian_deng_ji[&"zhu_dong_qing_xiang"] = 2
	_dui(SHANG_DIAN.qing_xiang_deng_ji(true) == 2 and SHANG_DIAN.qing_xiang_deng_ji(false) == 0,
			"E2：qing_xiang_deng_ji 读商店等级表（主动 2 级 / 被动 0 级）")
	CunDang.shang_dian_deng_ji.erase(&"zhu_dong_qing_xiang")
	var rng := RandomNumberGenerator.new()
	rng.seed = 45001
	var qiang_quan_zhong := true
	var jin_quan_wei_zhong := true
	var mo_ren_you_zhong := false
	var mo_ren_you_pu_tong := false
	for i in 200:
		var qiang = DAN_JIAO_BEN.sui_ji_chou_ji(true, {}, {}, rng, true, false)
		var jin = DAN_JIAO_BEN.sui_ji_chou_ji(true, {}, {}, rng, false, true)
		if qiang == null or not qiang.jin_dui_sui_ji:
			qiang_quan_zhong = false
		if jin != null and jin.jin_dui_sui_ji:
			jin_quan_wei_zhong = false
		var mo_ren = DAN_JIAO_BEN.sui_ji_chou_ji(true, {}, {}, rng)
		if mo_ren != null and mo_ren.jin_dui_sui_ji:
			mo_ren_you_zhong = true
		else:
			mo_ren_you_pu_tong = true
	_dui(qiang_quan_zhong and jin_quan_wei_zhong and mo_ren_you_zhong and mo_ren_you_pu_tong,
			"E3：sui_ji_chou_ji 旁路开关：强制隐藏 200 连中 / 禁止隐藏 200 连不中；默认口径两种都有")
	rng.seed = 45002
	var zhu_yin_cang_shu := 0
	var bei_yin_cang_shu := 0
	for i in 1500:
		var chou = DAN_JIAO_BEN.sui_ji_chou_shuang({}, {}, rng, 0, 0)
		if chou[0] != null and (chou[0] as NengLi).jin_dui_sui_ji:
			zhu_yin_cang_shu += 1
		if chou[1] != null and (chou[1] as NengLi).jin_dui_sui_ji:
			bei_yin_cang_shu += 1
	_dui(zhu_yin_cang_shu > 1500 * 0.15 and zhu_yin_cang_shu < 1500 * 0.35
			and bei_yin_cang_shu > 1500 * 0.15 and bei_yin_cang_shu < 1500 * 0.35,
			"E4：没买倾向：两方向独立 25% 隐藏判定（批次 34 口径不变）")
	rng.seed = 45003
	var zhong_shu := 0
	var zhu_luo_shu := 0
	for i in 1500:
		var chou = DAN_JIAO_BEN.sui_ji_chou_shuang({}, {}, rng, 2, 0)
		var zhu_zhong: bool = chou[0] != null and (chou[0] as NengLi).jin_dui_sui_ji
		var bei_zhong: bool = chou[1] != null and (chou[1] as NengLi).jin_dui_sui_ji
		if zhu_zhong or bei_zhong:
			zhong_shu += 1
			if zhu_zhong:
				zhu_luo_shu += 1
	_dui(zhong_shu > 0 and absf(float(zhu_luo_shu) / float(zhong_shu) - 0.75) < 0.12,
			"E5：主动倾向 Lv2：命中隐藏池时 ~75% 落在主动（允许 ±12% 抽样误差）")
	rng.seed = 45004
	var zhong_shu2 := 0
	var zhu_luo_shu2 := 0
	for i in 1500:
		var chou = DAN_JIAO_BEN.sui_ji_chou_shuang({}, {}, rng, 2, 2)
		var zhu_zhong: bool = chou[0] != null and (chou[0] as NengLi).jin_dui_sui_ji
		var bei_zhong: bool = chou[1] != null and (chou[1] as NengLi).jin_dui_sui_ji
		if zhu_zhong or bei_zhong:
			zhong_shu2 += 1
			if zhu_zhong:
				zhu_luo_shu2 += 1
	_dui(zhong_shu2 > 0 and absf(float(zhu_luo_shu2) / float(zhong_shu2) - 0.5) < 0.12,
			"E6：双边都买 Lv2：互相抵消回 50/50")

	# ---------- F 无尽跳层（起步层数 / 难度 / 奖励同步） ----------
	print("[F] 无尽跳层")
	_fu_wei()
	ZhangBen.kai_shi_wu_jin()
	_dui(ZhangBen.wu_jin_ceng == 1,
			"F1：没买跳层：无尽从第 1 层起步（默认口径不变）")
	ZhangBen.chong_zhi()
	CunDang.shang_dian_deng_ji[&"tiao_ceng"] = 2
	ZhangBen.kai_shi_wu_jin()
	_dui(ZhangBen.wu_jin_ceng == 11,
			"F2：跳层 Lv2：起步层 1+5×2=11（+10 层起步）")
	_dui(absf(JiQiChuan.wu_jin_cheng_zhang_bei_lv(ZhangBen.wu_jin_ceng) - 3.75) < 0.0001,
			"F3：难度按起步层算：第 11 层船体倍率 ×(1+0.25×11)=×3.75")
	CunDang.ji_wu_jin_zui_gao_ceng(ZhangBen.wu_jin_ceng)
	_dui(CunDang.wu_jin_zui_gao_ceng >= 11,
			"F4：奖励记录按起步层算：最高层数直接记到 11")
	CunDang.bao_cun()
	CunDang.wu_jin_zui_gao_ceng = 0
	CunDang.shang_dian_deng_ji.clear()
	CunDang.zai_ru()
	_dui(_deng_ji(&"tiao_ceng") == 2,
			"F5：跳层等级写盘后读回保持（跨局永久）")
	ZhangBen.chong_zhi()
	CunDang.shang_dian_deng_ji[&"tiao_ceng"] = 3
	ZhangBen.kai_shi_wu_jin()
	_dui(ZhangBen.wu_jin_ceng == 16,
			"F6：跳层 Lv3：起步层 16（+15 层封顶档）")
	ZhangBen.chong_zhi()
	CunDang.shang_dian_deng_ji[&"tiao_ceng"] = 9
	ZhangBen.kai_shi_wu_jin()
	_dui(ZhangBen.wu_jin_ceng == 16,
			"F7：超表等级手改坏档：钳到封顶 +15（1+5×3=16）")
	_fu_wei()

	# ---------- G 拒绝口径与购买即写盘 ----------
	print("[G] 拒绝口径与购买即写盘")
	_fu_wei()
	CunDang.zhen_zhu_shu = 500
	SHANG_DIAN.gou_mai(&"zhu_dong_qing_xiang")
	SHANG_DIAN.gou_mai(&"zhu_dong_qing_xiang")
	_dui(not SHANG_DIAN.gou_mai(&"zhu_dong_qing_xiang") and _deng_ji(&"zhu_dong_qing_xiang") == 2,
			"G1：主动倾向满 2 级再买被拒")
	SHANG_DIAN.gou_mai(&"bei_dong_qing_xiang")
	SHANG_DIAN.gou_mai(&"bei_dong_qing_xiang")
	_dui(not SHANG_DIAN.gou_mai(&"bei_dong_qing_xiang") and _deng_ji(&"bei_dong_qing_xiang") == 2,
			"G2：被动倾向满 2 级再买被拒")
	SHANG_DIAN.gou_mai(&"tiao_ceng")
	SHANG_DIAN.gou_mai(&"tiao_ceng")
	SHANG_DIAN.gou_mai(&"tiao_ceng")
	_dui(not SHANG_DIAN.gou_mai(&"tiao_ceng") and _deng_ji(&"tiao_ceng") == 3,
			"G3：无尽跳层满 3 级再买被拒")
	_dui(not SHANG_DIAN.gou_mai(&"bu_cun_zai_de_shang_pin"),
			"G4：未知商品购买被拒")
	CunDang.bao_cun()
	CunDang.shang_dian_deng_ji.clear()
	CunDang.zai_ru()
	_dui(_deng_ji(&"zhu_dong_qing_xiang") == 2 and _deng_ji(&"bei_dong_qing_xiang") == 2
			and _deng_ji(&"tiao_ceng") == 3,
			"G5：三类新品购买即写盘：读回等级全保持（跨局）")
	_fu_wei()

	# ---------- H 商店页 UI（皮肤卡与切换反馈） ----------
	print("[H] 商店页 UI")
	_fu_wei()
	CunDang.zhen_zhu_shu = 300
	var ye_mian = SHANG_DIAN_CHANGJING.instantiate()
	add_child(ye_mian)
	await get_tree().process_frame
	_dui(ye_mian.wang_ge.get_child_count() == 19, "H1：商店页打开：19 张商品卡（批次 55 后）")
	var rong_yan_ka: Node = ye_mian.wang_ge.get_child(8)
	var you_zi_ka: Node = ye_mian.wang_ge.get_child(9)
	var rong_yan_niu := _ka_an_niu(rong_yan_ka)
	var you_zi_niu := _ka_an_niu(you_zi_ka)
	_dui(rong_yan_niu.text.contains("购买皮肤") and rong_yan_niu.text.contains("25"),
			"H2：未拥有皮肤卡按钮 = 购买皮肤（25 珍珠）")
	_dui(rong_yan_ka.get_child(0).get_child_count() == 4,
			"H3：皮肤卡带主题色色块（4 子节点：名/描述/色块/按钮）")
	ye_mian._on_gou_mai_dian(&"pi_fu_rong_yan_cheng")
	await get_tree().process_frame  # _shua_xin 重建卡（queue_free 过帧），拿新引用断言
	var rong_yan_ka2: Node = ye_mian.wang_ge.get_child(8)
	var rong_yan_niu2 := _ka_an_niu(rong_yan_ka2)
	_dui(rong_yan_niu2.text == "使用中" and rong_yan_niu2.disabled,
			"H4：买断后按钮变「使用中」（禁点）——自动穿上")
	ye_mian._on_gou_mai_dian(&"pi_fu_you_zi")  # 再买幽紫：自动换装
	await get_tree().process_frame
	var you_zi_ka2: Node = ye_mian.wang_ge.get_child(9)
	var rong_yan_ka3: Node = ye_mian.wang_ge.get_child(8)
	var you_zi_niu2 := _ka_an_niu(you_zi_ka2)
	var rong_yan_niu3 := _ka_an_niu(rong_yan_ka3)
	_dui(you_zi_niu2.text == "使用中" and rong_yan_niu3.text == "使用",
			"H5：再买一件自动换装：幽紫「使用中」、熔岩橙回到「使用」")
	ye_mian._on_pi_fu_shi_yong_dian(&"pi_fu_rong_yan_cheng")  # 商店页手动切回
	await get_tree().process_frame
	var you_zi_ka3: Node = ye_mian.wang_ge.get_child(9)
	var rong_yan_ka4: Node = ye_mian.wang_ge.get_child(8)
	_dui(str(ye_mian.ti_shi.text).contains("已切换皮肤") and _ka_an_niu(rong_yan_ka4).text == "使用中"
			and _ka_an_niu(you_zi_ka3).text == "使用",
			"H6：切换横幅反馈 + 两卡按钮态互换（使用中/使用）")
	ye_mian.free()
	_fu_wei()

	# ---------- I 源码接线钉死 ----------
	print("[I] 源码接线钉死")
	var yu_wen := FileAccess.get_file_as_string("res://scripts/yu.gd")
	var pi_fu_wen := FileAccess.get_file_as_string("res://scripts/yu_pi_fu_ku.gd")
	_dui(yu_wen.contains("func ying_yong_pi_fu") and yu_wen.contains("pi_fu_dang_qian_se")
			and pi_fu_wen.contains("self_modulate"),
			"I1：皮肤渲染口（批次85 实现搬 yu_pi_fu_ku.gd）：ying_yong_pi_fu + self_modulate + 进局取色")
	var zhang_wen := FileAccess.get_file_as_string("res://scripts/zhang_ben.gd")
	_dui(zhang_wen.contains("_du_shang_dian_deng_ji(&\"dai_ji\")")
			and zhang_wen.contains("tiao_ceng_jia_ceng")
			and zhang_wen.contains("dai_ji_qi_yong"),
			"I2：zhang_ben.gd：开局消耗携带票 + 无尽跳层起步两挂点")
	var dan_wen := FileAccess.get_file_as_string("res://scripts/neng_li_dan_chuang.gd")
	_dui(dan_wen.contains("sui_ji_chou_shuang") and dan_wen.contains("qing_xiang_gai_lv")
			and dan_wen.contains("KONG_ZHI_LEI") and dan_wen.contains("dai_ji_qi_yong"),
			"I3：neng_li_dan_chuang.gd：双抽收口 + 倾向加权 + 首位控制系保底")
	var cun_wen := FileAccess.get_file_as_string("res://scripts/cun_dang.gd")
	_dui(cun_wen.contains("dang_qian_pi_fu") and cun_wen.contains("PI_FU_ID_ZU")
			and not cun_wen.contains("shang_dian.gd"),
			"I4：cun_dang.gd：皮肤装备字段读写 + 白名单校验（不回指商店脚本）")
	var zhu_wen := FileAccess.get_file_as_string("res://scripts/zhu_jie_mian.gd")
	_dui(zhu_wen.contains("shi_yong_pi_fu") and zhu_wen.contains("pi_fu_dang_qian_id"),
			"I5：zhu_jie_mian.gd：主菜单皮肤循环切换走同一收口")
	var shang_wen := FileAccess.get_file_as_string("res://scripts/shang_dian.gd")
	_dui(shang_wen.contains("func _on_pi_fu_shi_yong_dian")
			and shang_wen.contains("购买皮肤（%d 珍珠）"),
			"I6：shang_dian.gd：皮肤卡购买/使用按钮与横幅反馈")
	# 批次 80 分权：无尽造船挪进编排层 zao_yu_bian_pai.gd
	var main_wen := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/zao_yu_bian_pai.gd")
	_dui(main_wen.contains("ji_qi_chuan.wu_jin_ceng = ceng"),
			"I7：main.gd：无尽造船按层号注入难度（跳层起步层自然同步）——批次80 实现在 zao_yu_bian_pai.gd")
	_fu_wei()

	# ---------- J 批次 55 扩品二：七件新品生效口径（矿感应/护盾/复活/双倍卡/连击钟/磁石/任务加急） ----------
	print("[J] 批次 55 扩品：七件新品生效口径")
	_fu_wei()
	CunDang.zhen_zhu_shu = 600  # 备足购货款（_fu_wei 清账后置零）
	_dui(str(SHANG_DIAN.zhao_shang_pin(&"kuang_mai_gan_ying").ming) == "矿脉感应"
			and int(SHANG_DIAN.zhao_shang_pin(&"kuang_mai_gan_ying").zui_duo) == 3,
			"J1：矿脉感应定义在表、封顶 3 级（矿产量 +1/级，补批次 53 缺口）")
	SHANG_DIAN.gou_mai(&"kuang_mai_gan_ying")
	_dui(SHANG_DIAN.kuang_mai_jia_cheng() == 1,
			"J2：矿脉感应购买即 +1 矿产量（等级表直接读出）")
	var kuang_jia_ben := preload("res://scripts/zhen_zhu_kuang.gd")
	var kuang2 = kuang_jia_ben.new()
	add_child(kuang2)
	kuang2.qiang_zhi_diao_luo = 5.0
	_dui(kuang2.diao_luo_shu() == 6, "J3：矿感应 Lv1 行为：强制掉落 5 → 6（与海区/每日叠加口径）")
	kuang2.free()
	_fu_wei()
	CunDang.shang_dian_deng_ji[&"kai_ju_hu_dun"] = 2
	var hu_dun_yu: Yu = YU_CHANGJING.instantiate()
	add_child(hu_dun_yu)
	_dui(hu_dun_yu.wudi and is_equal_approx(hu_dun_yu.wudi_dingshi.wait_time, 6.0),
			"J4：开局护盾 Lv2：进局自带 6 秒不可被咬（yu._ready jin_ru_wudi 挂点）")
	hu_dun_yu.free()
	CunDang.shang_dian_deng_ji.erase(&"kai_ju_hu_dun")
	var yu4: Yu = YU_CHANGJING.instantiate()
	add_child(yu4)
	_dui(not yu4.wudi, "J5：未购开局护盾：进局不启用无敌（旧口径不变）")
	yu4.free()
	_fu_wei()
	CunDang.shang_dian_deng_ji[&"yu_xue_chong_sheng"] = 1
	ZhangBen.chong_zhi()
	var si_wang_qian := _si_wang_shu
	var si_wang_xian := ZhangBen.si_wang
	si_wang_xian.connect(_ji_si_wang)
	ZhangBen.shou_shang(9999.0)
	_dui(_si_wang_shu == si_wang_qian and ZhangBen.dang_qian_ti_xing > 0.0
			and is_equal_approx(ZhangBen.dang_qian_ti_xing, ZhangBen.ti_xing_shang_xian() * 0.3)
			and ZhangBen.fu_huo_yi_yong,
			"J6：浴血重生：致死一击改为 30% 血量原地复活（不广播死亡，boss 局同源生效）")
	ZhangBen.shou_shang(9999.0)
	_dui(_si_wang_shu == si_wang_qian + 1 and ZhangBen.dang_qian_ti_xing <= 0.0,
			"J7：复活已用：第二次致死一击正常死亡（每局一次口径）")
	ZhangBen.chong_zhi()
	_dui(not ZhangBen.fu_huo_yi_yong, "J8：重开一局：浴血重生的已用标记复位")
	_fu_wei()
	ZhangBen.chong_zhi()
	var si_wang_qian2 := _si_wang_shu
	ZhangBen.shou_shang(9999.0)
	_dui(_si_wang_shu == si_wang_qian2 + 1,
			"J9：未购浴血重生：致死一击直接死亡（旧死亡口径不变）")
	si_wang_xian.disconnect(_ji_si_wang)
	_fu_wei()
	CunDang.zhen_zhu_shu = 300
	SHANG_DIAN.gou_mai(&"shuang_bei_zhen_zhu")
	SHANG_DIAN.gou_mai(&"shuang_bei_zhen_zhu")
	_dui(SHANG_DIAN.shuang_bei_sheng_yu_pian() == 2, "J10：双倍珍珠卡囤 2 张（40/60 递增价，封顶 3）")
	ZhangBen.chong_zhi()
	CunDang.zhen_zhu_shu = 0
	ZhangBen.kai_ju_xing_tai(CunDang.XING_TAI_ZU[0])
	_dui(ZhangBen.shuang_bei_qi_yong and SHANG_DIAN.shuang_bei_sheng_yu_pian() == 1,
			"J11：开局自动消耗一张：本局双倍生效、囤票 2 → 1")
	var ru_zhang_qian := CunDang.zhen_zhu_shu
	ZhenZhu.jia_shu(5)
	_dui(CunDang.zhen_zhu_shu - ru_zhang_qian == 10,
			"J12：双倍生效：珍珠入账唯一收口 5 → 实得 10（ZhenZhu.jia_shu 翻倍）")
	ZhangBen.chong_zhi()
	ZhenZhu.jia_shu(3)
	_dui(CunDang.zhen_zhu_shu - ru_zhang_qian == 13,
			"J13：重开一局：双倍失效恢复原价入账（3 就加 3）")
	_fu_wei()
	LianJi.kai_qi()
	LianJi.shi_dong = true
	CunDang.shang_dian_deng_ji[&"lian_ji_shi_zhong"] = 2
	LianJi.chong_zhi()
	LianJi.ji_yi_kou()
	LianJi.geng_xin(4.6)
	_dui(LianJi.dang_qian_lian == 1,
			"J14：连击时钟 Lv2（窗口 5 秒）：4.6 秒未超窗连击保持")
	LianJi.geng_xin(0.5)
	_dui(LianJi.dang_qian_lian == 0, "J15：5.1 秒超窗：连击清零（+0.5 秒/级口径）")
	CunDang.shang_dian_deng_ji.erase(&"lian_ji_shi_zhong")
	LianJi.chong_zhi()
	LianJi.ji_yi_kou()
	LianJi.geng_xin(4.1)
	_dui(LianJi.dang_qian_lian == 0,
			"J16：未购连击时钟：4.1 秒即超窗清零（旧窗口 4 秒口径不变）")
	LianJi.guan_bi()
	LianJi.shi_dong = false
	_fu_wei()
	RenWuBan.kai_qi()
	_dui(RenWuBan.ren_wu_zu.size() == 3, "J17：未购任务加急：任务板同局 3 条（旧口径不变）")
	RenWuBan.guan_bi()
	CunDang.shang_dian_deng_ji[&"ren_wu_jia_ji"] = 1
	RenWuBan.kai_qi()
	_dui(RenWuBan.ren_wu_zu.size() == 4, "J18：任务加急 Lv1：同局挂 4 条（模板互不重复口径保持）")
	RenWuBan.guan_bi()
	CunDang.shang_dian_deng_ji.erase(&"ren_wu_jia_ji")
	_fu_wei()
	CunDang.shang_dian_deng_ji[&"shi_qu_ci_shi"] = 3
	var yu5: Yu = YU_CHANGJING.instantiate()
	add_child(yu5)
	_dui(is_equal_approx(yu5.chi_qu.scale.x, 1.3),
			"J19：拾取磁石 Lv3：磁吸吸附范围 ×1.3（+10%/级，与电感受器层数乘算）")
	yu5.free()
	CunDang.shang_dian_deng_ji.erase(&"shi_qu_ci_shi")
	_fu_wei()
	var ye_mian2 = SHANG_DIAN_CHANGJING.instantiate()
	add_child(ye_mian2)
	await get_tree().process_frame
	_dui(ye_mian2.wang_ge.get_child_count() == 19, "J20：商店页打开：19 张商品卡（批次 55 后）")
	var shuang_ka: Node = ye_mian2.wang_ge.get_child(15)
	var kuang_ka: Node = ye_mian2.wang_ge.get_child(12)
	_dui(shuang_ka.get_child(0).get_child_count() == 4
			and str(shuang_ka.get_child(0).get_child(1).text) == "消耗囤票",
			"J21：双倍珍珠卡卡带品类角标「消耗囤票」（名/角标/描述/按钮，沿用卡片样式）")
	_dui(kuang_ka.get_child(0).get_child_count() == 4
			and str(kuang_ka.get_child(0).get_child(1).text) == "永久加成",
			"J22：矿脉感应卡标「永久加成」；老商品无 lei_ming 字段不渲染角标")
	var pi_fu_ka2: Node = ye_mian2.wang_ge.get_child(8)
	_dui(pi_fu_ka2.get_child(0).get_child_count() == 4,
			"J23：皮肤卡结构不变（4 子节点，无角标）——老样式口径保持")
	ye_mian2.free()
	_fu_wei()
	var yu_wen2 := FileAccess.get_file_as_string("res://scripts/yu.gd")
	_dui(yu_wen2.contains("kai_ju_hu_dun_miao") and yu_wen2.contains("shi_qu_ci_shi_bei"),
			"J24：yu.gd：开局护盾免咬 + 磁吸圈放大两挂点")
	var zhang_wen2 := FileAccess.get_file_as_string("res://scripts/zhang_ben.gd")
	_dui(zhang_wen2.contains("_du_shang_dian_deng_ji(&\"yu_xue_chong_sheng\")")
			and zhang_wen2.contains("_du_shang_dian_deng_ji(&\"shuang_bei_zhen_zhu\")")
			and zhang_wen2.contains("FU_HUO_XUE_BI"),
			"J25：zhang_ben.gd：致死拦截复活 + 双倍卡开局消耗挂点")
	var zhen_wen := FileAccess.get_file_as_string("res://scripts/zhen_zhu.gd")
	_dui(zhen_wen.contains("shuang_bei_qi_yong"),
			"J26：zhen_zhu.gd：珍珠入账唯一收口按局翻倍")
	var kuang_wen := FileAccess.get_file_as_string("res://scripts/zhen_zhu_kuang.gd")
	_dui(kuang_wen.contains("kuang_mai_gan_ying"),
			"J27：zhen_zhu_kuang.gd：矿产量挂矿感应等级")
	var lian_wen := FileAccess.get_file_as_string("res://scripts/lian_ji.gd")
	_dui(lian_wen.contains("lian_ji_chuang_kou_jia"),
			"J28：lian_ji.gd：连击窗口挂连击时钟")
	var ren_wen := FileAccess.get_file_as_string("res://scripts/ren_wu_ban.gd")
	_dui(ren_wen.contains("ren_wu_tong_shi_tiao_shu"),
			"J29：ren_wu_ban.gd：任务条数挂任务加急")

	# ---------- K 批次 57：商品图标上卡 ----------
	print("[K] 批次 57 商品图标")
	_fu_wei()
	var ye_mian3 = SHANG_DIAN_CHANGJING.instantiate()
	add_child(ye_mian3)
	await get_tree().process_frame
	var ka_0: Node = ye_mian3.wang_ge.get_child(0)  # xue_liang（无角标 → 名/描述/按钮）
	var shou: Control = ka_0.get_child(0).get_child(0)
	_dui(shou is HBoxContainer and (shou as HBoxContainer).get_child(0) is TextureRect
			and (shou as HBoxContainer).get_child(0).texture != null,
			"K1：商品卡首子节点为图标行（HBox 内 TextureRect 贴图非空，128 原图显示 56px）")
	_dui((shou as HBoxContainer).get_child(1) is Label
			and str((shou as HBoxContainer).get_child(1).text) == "深海体质",
			"K2：图标旁仍显示商品名（深海体质）")
	ye_mian3.free()
	# 鲁棒回退：SHANG_PIN 是只读常量表（运行时不可改写），回退分支走源码钉死断言：
	# icon 路径失效/字段缺失 → _jia_zai_tu_biao 返回 null → 卡片回退纯文字（与旧版结构一致，不炸）
	var dian_wen := FileAccess.get_file_as_string("res://scripts/shang_dian.gd")
	_dui(dian_wen.contains("if tu_biao == null:") and dian_wen.contains("lie.add_child(ming)"),
			"K3：图标缺失回退纯文字分支在位（卡片结构回退纯文字，不炸）")
	_dui(dian_wen.contains("ResourceLoader.exists(lu_jing)"),
			"K4：图标加载走 ResourceLoader.exists 守卫（文件缺失/加载失败返回 null）")
