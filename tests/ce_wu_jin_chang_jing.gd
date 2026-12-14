extends Node2D
# 批次 38（2026-12-04）无尽模式测试（场景模式，无 Main 依赖，调度器手动喂时间）
#   A 层规则：3 倍数层固定猎杀舰，其余层四船档案轮转（1/2/4/5 → 鱼/网/导/航，7/8 回到鱼/网）
#   B 层成长：血量/伤害 ×(1+0.25×层号)；普通船（层 0）走世界时间口径不受影响
#   K 结局画面：双按钮（结束游戏/进入无尽模式）各自信号 + 解冻 + 收起
#   C 进入衔接：胜利态 → 补发奖励只发一次 → kai_shi_wu_jin 层 1 起；幂等；重复进入不重置
#   D 船潮递进：2 秒整备 → 降临 → 沉船 → 3 秒整备 → 下一层；横幅三件套；最高层数随打随记
#   E 微量成长：Lv.30 后每级 +2% 血上限封顶 +60%；非无尽线性口径不变；升级仍可累积
#   F 死亡结算：SI_WANG 改写 + 结算广播一次；终局画面统计/最高层数/世界冻结；存档落盘可读回
#   G 暂停菜单：「结束无尽」入口显隐 + current_scene 收口派发
#   H 互斥顺延：无尽船/鲸鲨/乌贼/随机事件占用 → 船潮与乌贼判定双向顺延；_process 门豁免与关闭
#   I 源码钉死：入口双按钮 / Main 接线 / 账本死亡改写 / yu 不切页 / 乌贼豁免 / 存档字段 / 奖励一次
# 运行：Godot --headless --path . res://tests/ce_wu_jin_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const WU_JIN_CHAO := preload("res://scripts/wu_jin_chao.gd")
const WU_ZEI_ZAO_YU := preload("res://scripts/wu_zei_zao_yu.gd")
const SUI_JI_JIAO_BEN := preload("res://scripts/sui_ji_shi_jian.gd")
const JIE_JU_JIAO_BEN := preload("res://scripts/jie_ju_yan_chu.gd")
const CHUAN_CHANGJING := preload("res://scenes/JiQiChuan.tscn")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const CUN_LU_JING := "user://test_wu_jin_cun.json"


# 假主场景：互斥标志 + 横幅接住 + 无尽造船（仿 Main._sheng_cheng_wu_jin_chuan：真船场景 + 层号注入）
class JiaZhuChang extends Node2D:
	const CHUAN := preload("res://scenes/JiQiChuan.tscn")
	var ji_qi_chuan = null
	var _jing_sha = null
	var _da_wang_wu_zei = null
	var wan_jia = null
	var zui_hou_heng_fu := ""
	var chen_hui_diao := Callable()  # 沉船转发钩子（测试注入，仿 Main._on_ji_qi_chuan_bei_ji_bai 无尽分支）
	func _xian_shi_xiao_xi(wen: String) -> void:
		zui_hou_heng_fu = wen
	func _sheng_cheng_wu_jin_chuan(ceng: int) -> void:
		if ji_qi_chuan != null and is_instance_valid(ji_qi_chuan) and ji_qi_chuan.get("si_le") != true:
			return  # 仿 Main：船在场不重复造
		var chuan: JiQiChuan = CHUAN.instantiate()
		chuan.wan_jia = wan_jia
		chuan.chuan_xing = WuJinChao.chuan_xing_for_ceng(ceng)
		chuan.wu_jin_ceng = ceng
		chuan.position = Vector2(0.0, -380.0)
		add_child(chuan)
		ji_qi_chuan = chuan
		chuan.bei_ji_bai.connect(_chuan_chen)
	func _chuan_chen() -> void:
		if chen_hui_diao.is_valid():
			chen_hui_diao.call()


var passed := 0
var failed := 0
var _wan: Yu = null
var _zhu: JiaZhuChang = null
var _lu_bei_fen := ""  # 原存档路径备份（测试完还原）
var jie_shu_diao_yong := false  # G 组：本根挂同名收口，验「结束无尽」的 current_scene 派发


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确数值
	await _pao()
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)


func jie_shu_wu_jin() -> void:
	# G 组用：伪装 Main.jie_shu_wu_jin 的派发接点（验 SheZhi → current_scene 的收口链路）
	jie_shu_diao_yong = true
	ZhangBen.wu_jin_zhong = false
	get_tree().paused = false


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _xin_chao() -> Node:
	# 新船潮调度器：手动模式 + 假主场景 + 沉船转发（仿 Main 的无尽分支接线）
	var chao := WU_JIN_CHAO.new()
	chao.shou_dong_mo_shi = true
	chao.wan_jia = _wan
	chao.zhu_chang = _zhu
	add_child(chao)
	_zhu.chen_hui_diao = func() -> void:
		chao.chuan_chen_le()
	return chao


func _xin_wu_zei_tiao_du() -> Node:
	var t := WU_ZEI_ZAO_YU.new()
	t.shou_dong_mo_shi = true
	t.wan_jia = _wan
	t.zhu_chang = _zhu
	add_child(t)
	return t


func _zhi_zao_chuan(ceng: int, chuan_xing: int) -> JiQiChuan:
	# 直造一艘船（不经过调度器）：层号注入，血量/伤害口径当帧可断言
	var chuan: JiQiChuan = CHUAN_CHANGJING.instantiate()
	chuan.wan_jia = _wan
	chuan.chuan_xing = chuan_xing
	chuan.wu_jin_ceng = ceng
	add_child(chuan)
	return chuan


func _zhong_ju_wen_ben(gen: Node) -> String:
	var wen := ""
	for zi in gen.find_children("*", "Label", true, false):
		wen += zi.text
	return wen


func _pao() -> void:
	# —— 场地：玩家（wudi 免接触伤）+ 假主场景；存档换临时路径（船潮随打随记会写盘）——
	_lu_bei_fen = CunDang.lu_jing
	CunDang.lu_jing = CUN_LU_JING
	CunDang.wu_jin_zui_gao_ceng = 0
	# 批次 79 门禁加固：CunDang._ready 先于本测试跑，已把真档的商店等级表读进内存
	# （2026-12-09 实测：真档跳层已购 3 级 → kai_shi_wu_jin 层号 = 1+15，C3/D 组/F 组整链假红；
	# 换临时档路径只管写盘，管不了启动时已读进的内存）。本测试不购店，整表清零回干净基线
	CunDang.shang_dian_deng_ji.clear()
	ZhangBen.chong_zhi()
	_wan = load("res://scenes/Yu.tscn").instantiate()
	_wan.position = Vector2(400.0, 400.0)
	_wan.zi_dong_yao_ji = false
	_wan.wudi = true  # 接触伤免疫；死亡走 ZhangBen.shou_shang 直扣不受影响
	_wan._fu_chong_li_chang = true
	add_child(_wan)
	await get_tree().physics_frame
	_wan.scale = _wan._ti_xing_vector()
	_zhu = JiaZhuChang.new()
	_zhu.name = "JiaZhuChang"
	_zhu.wan_jia = _wan
	add_child(_zhu)

	# ================= A：层规则 =================
	_dui(WuJinChao.chuan_xing_for_ceng(1) == 0, "A1：第 1 层 = 鱼叉船（四船轮转起）")
	_dui(WuJinChao.chuan_xing_for_ceng(2) == 1, "A2：第 2 层 = 渔网机械船")
	_dui(WuJinChao.chuan_xing_for_ceng(3) == 4, "A3：第 3 层 = 猎杀舰（第 3 层起重现）")
	_dui(WuJinChao.chuan_xing_for_ceng(4) == 2, "A4：第 4 层 = 导弹战舰")
	_dui(WuJinChao.chuan_xing_for_ceng(5) == 3, "A5：第 5 层 = 航空母舰（一轮四船走完）")
	_dui(WuJinChao.chuan_xing_for_ceng(6) == 4, "A6：第 6 层 = 猎杀舰（3 的倍数层固定出）")
	_dui(WuJinChao.chuan_xing_for_ceng(7) == 0, "A7：第 7 层 = 鱼叉船（第二轮轮转起）")
	_dui(WuJinChao.chuan_xing_for_ceng(9) == 4, "A8：第 9 层 = 猎杀舰（倍数层稳定）")
	_dui(WuJinChao.chuan_xing_for_ceng(12) == 4, "A9：第 12 层 = 猎杀舰（倍数层稳定）")
	_dui(WuJinChao.chuan_xing_for_ceng(10) == 2 and WuJinChao.chuan_xing_for_ceng(11) == 3,
			"A10：第 10/11 层 = 导弹/航母（跨猎杀舰占位轮转不乱序）")

	# ================= B：层成长公式 =================
	_dui(absf(JiQiChuan.wu_jin_cheng_zhang_bei_lv(1) - 1.25) < 0.0001, "B1：第 1 层倍率 = ×1.25")
	_dui(absf(JiQiChuan.wu_jin_cheng_zhang_bei_lv(3) - 1.75) < 0.0001, "B2：第 3 层倍率 = ×1.75")
	_dui(absf(JiQiChuan.wu_jin_cheng_zhang_bei_lv(10) - 3.5) < 0.0001, "B3：第 10 层倍率 = ×3.5")
	_dui(absf(JiQiChuan.wu_jin_cheng_zhang_bei_lv(0) - 1.0) < 0.0001, "B4：层 0 = ×1.0（防御口径）")
	var chuan_b := _zhi_zao_chuan(2, 1)
	_dui(absf(chuan_b.zui_da_xue - 550.0 * 1.5) < 0.0001, "B5：第 2 层渔网船血量 = 档案 ×1.5（825）")
	_dui(absf(chuan_b._shang_hai_bei() - 1.5) < 0.0001, "B6：第 2 层伤害倍率同步 = ×1.5")
	chuan_b.free()
	ZhangBen.ju_nei_shi_jian = 60.0
	var chuan_b2 := _zhi_zao_chuan(0, 2)
	_dui(absf(chuan_b2.zui_da_xue - 700.0 * 2.1) < 0.0001,
			"B7：普通船（层 0）走世界时间口径不变（导弹船 60 秒 = 700 ×2.1）")
	chuan_b2.free()
	var chuan_b3 := _zhi_zao_chuan(3, 4)
	_dui(absf(chuan_b3.zui_da_xue - 1000.0 * 1.75) < 0.0001, "B8：第 3 层猎杀舰血量 = 档案 ×1.75（1750）")
	chuan_b3.free()

	# ================= K：结局画面双按钮 =================
	ZhangBen.chong_zhi()
	var jie_ju_k: CanvasLayer = JIE_JU_JIAO_BEN.new()
	add_child(jie_ju_k)
	await get_tree().process_frame
	_dui(get_tree().paused, "K1：结局画面冻结世界（原口径）")
	jie_ju_k._tiao_guo()
	_dui(jie_ju_k._ji_xu_an_niu.visible and jie_ju_k._wu_jin_an_niu.visible, "K2：滚完亮出双按钮")
	_dui(jie_ju_k._ji_xu_an_niu.text == "结束游戏（原结局）", "K3：原结局按钮文案")
	_dui(jie_ju_k._wu_jin_an_niu.text == "进入无尽模式", "K4：无尽按钮文案")
	var guan_ji := [0]
	jie_ju_k.guan_bi.connect(func() -> void: guan_ji[0] += 1)
	jie_ju_k._on_ji_xu()
	_dui(guan_ji[0] == 1 and not get_tree().paused, "K5：结束游戏走 guan_bi + 解冻")
	var jie_ju_k2: CanvasLayer = JIE_JU_JIAO_BEN.new()
	add_child(jie_ju_k2)
	await get_tree().process_frame
	jie_ju_k2._tiao_guo()
	var jin_ji := [0]
	jie_ju_k2.jin_ru_wu_jin.connect(func() -> void: jin_ji[0] += 1)
	jie_ju_k2._on_jin_wu_jin()
	_dui(jin_ji[0] == 1 and not get_tree().paused and jie_ju_k2.is_queued_for_deletion(),
			"K6：进入无尽走 jin_ru_wu_jin + 解冻 + 结局收起")

	# ================= C：进入衔接 =================
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 30
	ZhangBen.jing_yan = 0
	# 造胜利态：五艘全沉（最后一艘延后发奖），结局画面已弹（结局只结算一次的口径）
	ZhangBen.yi_chen_chuan = JiQiChuan.CHUAN_XING_MING.size()
	ZhangBen.ding_jie_suan(ZhangBen.JieJu.SHENG_LI)
	var deng_qian := ZhangBen.deng_ji
	ZhangBen.sheng_li_bu_jiang_li()
	_dui(ZhangBen.deng_ji == deng_qian + ZhangBen.CHEN_CHUAN_JIANG_LI_DENG_JI,
			"C1：结局画面首次关闭补发沉船奖励（+3 级）")
	ZhangBen.sheng_li_bu_jiang_li()
	_dui(ZhangBen.deng_ji == deng_qian + ZhangBen.CHEN_CHUAN_JIANG_LI_DENG_JI,
			"C2：奖励只补发一次（结束无尽回结局不重复 +3）")
	# 仿 Main._on_jie_ju_jin_wu_jin 的账本三连：ji_xu_you → sheng_li_bu_jiang_li → kai_shi_wu_jin
	ZhangBen.ji_xu_you()
	ZhangBen.kai_shi_wu_jin()
	_dui(ZhangBen.wu_jin_zhong and ZhangBen.wu_jin_ceng == 1 and ZhangBen.wu_jin_ji_sha_chuan == 0,
			"C3：进入无尽：层号 1 起、击沉数清零")
	_dui(ZhangBen.jie_ju == ZhangBen.JieJu.SHENG_LI and ZhangBen.sheng_cun_zhong,
			"C4：胜利结局保留 + 世界已解锁（回探索状态）")
	var shi_chang_bei_fen := ZhangBen.wu_jin_kai_shi_shi_chang
	ZhangBen.kai_shi_wu_jin()
	_dui(ZhangBen.wu_jin_ceng == 1 and is_equal_approx(ZhangBen.wu_jin_kai_shi_shi_chang, shi_chang_bei_fen),
			"C5：重复进入幂等（不重置层号/起始时刻）")

	# ================= D：船潮递进 =================
	var chao_d := _xin_chao()
	chao_d.tui_jin(1.9)
	_dui(_zhu.ji_qi_chuan == null, "D1：进入无尽 2 秒整备期内第一艘船未降临")
	chao_d.tui_jin(0.2)
	_dui(_zhu.ji_qi_chuan != null and is_instance_valid(_zhu.ji_qi_chuan), "D2：整备到点第一层船降临")
	_dui(_zhu.ji_qi_chuan.chuan_xing == 0, "D3：第 1 层 = 鱼叉船（层规则生效）")
	_dui(_zhu.ji_qi_chuan.wu_jin_ceng == 1, "D4：层号已注入船体")
	_dui(_zhu.zui_hou_heng_fu.contains("无尽第 1 层"), "D5：层开始横幅「无尽第 1 层」")
	_zhu.ji_qi_chuan.shou_dao_yao_ji(99999.0)  # 一击沉没 → bei_ji_bai 转发 chuan_chen_le
	_dui(ZhangBen.wu_jin_ceng == 2 and ZhangBen.wu_jin_ji_sha_chuan == 1, "D6：沉一艘进下一层 + 击沉计数")
	_dui(CunDang.wu_jin_zui_gao_ceng == 1, "D7：最高层数随打随记（=1）")
	_dui(_zhu.zui_hou_heng_fu.contains("沉没"), "D8：沉船横幅")
	await get_tree().create_timer(2.15).timeout  # 等沉没演出自清（真实流程 2 秒后自清）
	chao_d.tui_jin(3.1)
	_dui(_zhu.ji_qi_chuan != null and _zhu.ji_qi_chuan.chuan_xing == 1, "D9：第 2 层 = 渔网机械船")
	_dui(absf(_zhu.ji_qi_chuan.zui_da_xue - 825.0) < 0.0001, "D10：第 2 层血量按层倍率 ×1.5")
	_zhu.ji_qi_chuan.shou_dao_yao_ji(99999.0)
	await get_tree().create_timer(2.15).timeout
	chao_d.tui_jin(3.1)
	_dui(_zhu.ji_qi_chuan != null and _zhu.ji_qi_chuan.chuan_xing == 4, "D11：第 3 层 = 猎杀舰重现")
	_dui(_zhu.zui_hou_heng_fu.contains("无尽第 3 层"), "D12：第 3 层横幅")
	_zhu.ji_qi_chuan.shou_dao_yao_ji(99999.0)
	_dui(ZhangBen.wu_jin_ji_sha_chuan == 3 and CunDang.wu_jin_zui_gao_ceng == 3, "D13：三沉三记（击沉数/最高层数）")
	await get_tree().create_timer(2.15).timeout
	chao_d.tui_jin(3.1)
	_dui(_zhu.ji_qi_chuan != null and _zhu.ji_qi_chuan.chuan_xing == 2, "D14：第 4 层 = 导弹战舰（轮转续上）")
	_zhu.ji_qi_chuan.shou_dao_yao_ji(99999.0)
	await get_tree().create_timer(2.15).timeout

	# ================= E：Lv.30 后微量成长 =================
	ZhangBen.deng_ji = 30
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	_dui(absf(ZhangBen.ti_xing_shang_xian() - 31.0) < 0.0001, "E1：无尽 Lv.30 上限 = 31（过线口径分界）")
	ZhangBen.deng_ji = 31
	_dui(absf(ZhangBen.ti_xing_shang_xian() - 31.62) < 0.0001, "E2：Lv.31 = 31 ×1.02（每级 +2%）")
	ZhangBen.deng_ji = 35
	_dui(absf(ZhangBen.ti_xing_shang_xian() - 34.1) < 0.0001, "E3：Lv.35 = 31 ×1.10（线性段停在 Lv.30）")
	ZhangBen.deng_ji = 60
	_dui(absf(ZhangBen.ti_xing_shang_xian() - 49.6) < 0.0001, "E4：Lv.60 = 31 ×1.60")
	ZhangBen.deng_ji = 100
	_dui(absf(ZhangBen.ti_xing_shang_xian() - 49.6) < 0.0001, "E5：Lv.100 封顶不破（+60%）")
	# 升级仍走正常通道（经验累积 + 半血回复按新上限；当前 10 点远离 31.62 上限不触封顶）
	ZhangBen.deng_ji = 30
	ZhangBen.dang_qian_ti_xing = 10.0
	ZhangBen.tiao_shi_sheng_yi_ji()
	_dui(ZhangBen.deng_ji == 31 and absf(ZhangBen.dang_qian_ti_xing - (10.0 + 31.62 * 0.5)) < 0.01,
			"E6：升级仍可累积（半血回复按微量新上限）")
	# 非无尽：线性成长口径不受影响
	ZhangBen.wu_jin_zhong = false
	ZhangBen.deng_ji = 35
	_dui(absf(ZhangBen.ti_xing_shang_xian() - 36.0) < 0.0001, "E7：非无尽 Lv.35 = 36（线性口径不变）")
	ZhangBen.wu_jin_zhong = true  # F 组还要用

	# ================= F：死亡结算 =================
	chao_d.queue_free()  # D 组调度器功成身退（死亡收口由 F 组新的叙事走）
	await get_tree().process_frame
	var chao_f := _xin_chao()
	ZhangBen.wu_jin_ceng = 7
	ZhangBen.wu_jin_ji_sha_chuan = 6
	ZhangBen.wu_jin_kai_shi_shi_chang = 10.0
	ZhangBen.ju_nei_shi_jian = 132.5  # 无尽存活 122.5 秒
	ZhangBen.deng_ji = 30
	ZhangBen.dang_qian_ti_xing = 0.5
	var jie_suan_ji := [0, -1]  # [次数, 最近结局]
	ZhangBen.ju_jie_shu.connect(func(g: ZhangBen.JieJu) -> void:
		jie_suan_ji[0] += 1
		jie_suan_ji[1] = g)
	ZhangBen.fu_huo_yi_yong = true  # 批次 77：真档已购浴血重生会原地复活拦致死口（复活判定在 shou_shang 内部，直扣同样被拦），按本局已用屏蔽，不碰真档
	ZhangBen.shou_shang(1.0)  # 死亡：SI_WANG 改写 + 结算广播 + WuJinChao 盖终局画面
	_dui(ZhangBen.jie_ju == ZhangBen.JieJu.SI_WANG, "F1：无尽死亡 = 真正结局（SI_WANG 改写）")
	_dui(not ZhangBen.sheng_cun_zhong, "F2：局内时钟停走")
	_dui(jie_suan_ji[0] == 1 and jie_suan_ji[1] == ZhangBen.JieJu.SI_WANG, "F3：死亡结算广播一次（战绩/成就照常）")
	_dui(CunDang.wu_jin_zui_gao_ceng == 7, "F4：最高层数写入存档（7 > 之前的 3）")
	ZhangBen.fu_huo_yi_yong = false  # 屏蔽还原：F 段之后不再有致死口
	await get_tree().create_timer(1.4).timeout  # 等沉没演出收口（调度器 1.2 秒后盖终局画面）
	var zhong_ju := _zhu.get_node_or_null("WuJinJieJu")
	_dui(zhong_ju != null, "F5：无尽终局画面盖层")
	if zhong_ju != null:
		_dui(zhong_ju.ceng == 7 and zhong_ju.ji_sha_chuan == 6, "F6：终局画面统计注入正确")
		_dui(absf(zhong_ju.wu_jin_shi_chang - 122.5) < 0.0001, "F7：无尽存活时长 = 局内时钟差")
		var zhong_wen := _zhong_ju_wen_ben(zhong_ju)
		_dui(zhong_wen.contains("止步无尽第 7 层") and zhong_wen.contains("击沉机械船 6 艘")
				and zhong_wen.contains("历史最高：第 7 层"), "F8：统计与最高层数入画")
		_dui(get_tree().paused, "F9：终局画面冻结世界")
		zhong_ju.queue_free()
	get_tree().paused = false
	var du_wen := FileAccess.open(CUN_LU_JING, FileAccess.READ)
	var du_json := JSON.new()
	var du_shu = null
	if du_wen != null:
		if du_json.parse(du_wen.get_as_text()) == OK:
			du_shu = du_json.data
		du_wen.close()
	_dui(du_shu != null and int(du_shu.get("wu_jin_zui_gao_ceng", -1)) == 7, "F10：存档 JSON 落盘含最高层数")
	chao_f.queue_free()
	await get_tree().process_frame

	# ================= G：暂停菜单「结束无尽」 =================
	var mian_ban_g: CanvasLayer = load("res://scenes/SheZhi.tscn").instantiate()
	add_child(mian_ban_g)
	await get_tree().process_frame
	var jie_shu_an: Button = mian_ban_g.get_node_or_null("SheZhiMianBan/MianBanLie/JieShuWuJin")
	_dui(jie_shu_an != null, "G1：设置菜单有「结束无尽」入口")
	if jie_shu_an != null:
		ZhangBen.wu_jin_zhong = false
		mian_ban_g._on_she_zhi_an_niu()
		_dui(not jie_shu_an.visible, "G2：非无尽不亮「结束无尽」")
		ZhangBen.wu_jin_zhong = true
		mian_ban_g._on_she_zhi_an_niu()
		_dui(jie_shu_an.visible, "G3：无尽中亮「结束无尽」")
		mian_ban_g._on_jie_shu_wu_jin_an_niu()
		_dui(jie_shu_diao_yong, "G4：点击派发到主场景收口 jie_shu_wu_jin")
		# G4 假收口已把 wu_jin_zhong 置 false：入口应随之熄灭
		mian_ban_g._on_she_zhi_an_niu()
		_dui(not jie_shu_an.visible, "G5：结束无尽后入口熄灭（不再可点）")
	mian_ban_g.free()
	get_tree().paused = false

	# ================= H：互斥顺延 =================
	chao_d = null
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 30
	ZhangBen.sheng_cun_zhong = true
	ZhangBen.jie_ju = ZhangBen.JieJu.SHENG_LI  # 胜利后自由游基线
	var wu_zei_h := _xin_wu_zei_tiao_du()
	ZhangBen.kai_shi_wu_jin()
	wu_zei_h.shou_dong_mo_shi = false  # 开自动：走 _process 门（豁免逻辑的真路径）
	wu_zei_h.shou_dong_zhao_huan = true
	wu_zei_h._ji_shi_miao = 9999.0
	for i in 3:
		await get_tree().process_frame
	_dui(wu_zei_h.zhuang_tai == wu_zei_h.ZhuangTai.YU_JING,
			"H1：无尽期乌贼调度 _process 豁免放行（胜利结局不再挡判定）")
	wu_zei_h.shou_dong_mo_shi = true
	# H2 无尽船在场：乌贼判定顺延（互斥既有规则复用）
	var chuan_h := _zhi_zao_chuan(1, 0)
	_zhu.ji_qi_chuan = chuan_h
	wu_zei_h.zhuang_tai = wu_zei_h.ZhuangTai.KONG_XIAN
	wu_zei_h._ji_shi_miao = 9999.0
	wu_zei_h.tui_jin(0.01)
	_dui(wu_zei_h.zhuang_tai == wu_zei_h.ZhuangTai.KONG_XIAN, "H2：无尽船在场 → 乌贼判定顺延")
	chuan_h.free()  # 释放 H2 在场船，恢复空位（H3–H5 的「不降临」断言依赖无占用基线）
	_zhu.ji_qi_chuan = null
	# H3 鲸鲨占用 → 船潮顺延
	var chao_h := _xin_chao()
	ZhangBen.wu_jin_ceng = 1
	var jia_sha_h := YU_NPC_CHANGJING.instantiate()
	jia_sha_h.zhuang_tai = YuNpc.ZhuangTai.ZHUI_ZHU  # 鲸鲨追击 = boss 战进行中
	_zhu._jing_sha = jia_sha_h
	chao_h.tui_jin(99.0)
	_dui(_zhu.ji_qi_chuan == null or not is_instance_valid(_zhu.ji_qi_chuan) or _zhu.ji_qi_chuan.si_le,
			"H3：鲸鲨战进行中船潮顺延（不降临新船）")
	_zhu._jing_sha = null
	jia_sha_h.free()
	# H4 乌贼占用 → 船潮顺延
	var jia_zei_h := Node.new()  # 无 si_le 字段 = 存活口径
	_zhu._da_wang_wu_zei = jia_zei_h
	chao_h.tui_jin(99.0)
	_dui(_zhu.ji_qi_chuan == null or not is_instance_valid(_zhu.ji_qi_chuan) or _zhu.ji_qi_chuan.si_le,
			"H4：乌贼战进行中船潮顺延")
	_zhu._da_wang_wu_zei = null
	jia_zei_h.free()
	# H5 随机事件占用 → 船潮顺延；解除后到点降临
	var jia_shi_jian := SUI_JI_JIAO_BEN.new()
	jia_shi_jian.name = "SuiJiShiJian"
	jia_shi_jian.shou_dong_mo_shi = true
	jia_shi_jian.zhuang_tai = 1  # SuiJiShiJian.ZhuangTai.JIN_XING
	_zhu.add_child(jia_shi_jian)
	chao_h.tui_jin(99.0)
	_dui(_zhu.ji_qi_chuan == null or not is_instance_valid(_zhu.ji_qi_chuan) or _zhu.ji_qi_chuan.si_le,
			"H5：随机事件进行中船潮顺延")
	jia_shi_jian.zhuang_tai = 0
	chao_h.tui_jin(2.2)
	_dui(_zhu.ji_qi_chuan != null and is_instance_valid(_zhu.ji_qi_chuan) and not _zhu.ji_qi_chuan.si_le,
			"H6：占用一解除整备到点立即降临")
	# H7 双向：随机事件侧也认无尽船（既有互斥读数复用）
	jia_shi_jian.zhu_chang = _zhu
	_dui(jia_shi_jian.zai_zhan_dou_zhong() == true, "H7：随机事件调度器认无尽船占用（互斥双向）")
	jia_shi_jian.free()
	chao_h.queue_free()
	wu_zei_h.queue_free()
	_zhu.ji_qi_chuan = null  # H6 降临的船挂在 _zhu 下，随 _zhu 释放
	await get_tree().process_frame
	# H8 自由游（非无尽）_process 门照旧关闭：胜利结局态不刷乌贼（旧行为不变）
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 30
	ZhangBen.sheng_cun_zhong = true
	ZhangBen.jie_ju = ZhangBen.JieJu.SHENG_LI
	var wu_zei_h2 := _xin_wu_zei_tiao_du()
	wu_zei_h2.shou_dong_mo_shi = false
	wu_zei_h2.shou_dong_zhao_huan = true
	wu_zei_h2._ji_shi_miao = 9999.0
	for i in 3:
		await get_tree().process_frame
	_dui(wu_zei_h2.zhuang_tai == wu_zei_h2.ZhuangTai.KONG_XIAN, "H8：非无尽自由游 _process 门照旧关闭（旧行为不变）")
	wu_zei_h2.queue_free()
	await get_tree().process_frame

	# ================= I：源码钉死 =================
	# 批次 80 分权：main 留门面（_on_jie_ju_jin_wu_jin/_sheng_cheng_wu_jin_chuan/jie_shu_wu_jin），
	# 结局接线/沉船收口/入口横幅实现在编排层 zao_yu_bian_pai.gd
	var main_wen := FileAccess.get_file_as_string("res://scripts/main.gd")
	var bian_wen := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/zao_yu_bian_pai.gd")
	_dui(main_wen.contains("func _on_jie_ju_jin_wu_jin"), "I1：Main 有进入无尽收口（批次80 门面）")
	_dui(bian_wen.contains("jin_ru_wu_jin.connect"), "I2：结局画面第二出口已接线——批次80 实现在 zao_yu_bian_pai.gd")
	_dui(main_wen.contains("func _sheng_cheng_wu_jin_chuan"), "I3：Main 有无尽造船口（批次80 门面）")
	_dui(main_wen.contains("func jie_shu_wu_jin"), "I4：Main 有「结束无尽」收口（批次80 门面）")
	_dui(bian_wen.contains("if ZhangBen.wu_jin_zhong and zhu_chang._wu_jin_chao != null"), "I5：沉船收口无尽分支不走结局链——批次80 实现在 zao_yu_bian_pai.gd")
	_dui(bian_wen.contains("WuJinChao.WEN_KAI_QI"), "I6：入口横幅「无尽海域开启」接线——批次80 实现在 zao_yu_bian_pai.gd")
	var zhang_wen := FileAccess.get_file_as_string("res://scripts/zhang_ben.gd")
	_dui(zhang_wen.contains("func kai_shi_wu_jin"), "I7：账本有无尽入口")
	_dui(zhang_wen.contains("func wu_jin_wei_ji_bei"), "I8：微量成长公式独立成口")
	_dui(zhang_wen.contains("if wu_jin_zhong and jie_ju == JieJu.SHENG_LI"), "I9：无尽死亡改写真正结局")
	_dui(zhang_wen.contains("func sheng_li_bu_jiang_li"), "I10：胜利补发奖励只发一次")
	var yu_wen := FileAccess.get_file_as_string("res://scripts/yu.gd")
	# 批次 81 分权：死亡切页管线在承伤库 yu_cheng_shang_ku.gd（yu 留门面）
	var cs_wen := FileAccess.get_file_as_string("res://scripts/yu_cheng_shang_ku.gd")
	_dui(cs_wen.contains("if ZhangBen.wu_jin_zhong:"), "I11：玩家死亡有无尽分支（不切结算页）——批次81 实现在 yu_cheng_shang_ku.gd")
	var zei_wen := FileAccess.get_file_as_string("res://scripts/wu_zei_zao_yu.gd")
	_dui(zei_wen.contains("not ZhangBen.wu_jin_zhong"), "I12：乌贼调度门有无尽豁免")
	var cun_wen := FileAccess.get_file_as_string("res://scripts/cun_dang.gd")
	_dui(cun_wen.contains("wu_jin_zui_gao_ceng"), "I13：存档注册无尽最高层数字段")
	_dui(cun_wen.contains("func ji_wu_jin_zui_gao_ceng"), "I14：最高层数入档口")
	var chuan_wen := FileAccess.get_file_as_string("res://scripts/ji_qi_chuan.gd")
	_dui(chuan_wen.contains("var wu_jin_ceng := 0"), "I15：船体带层号字段")
	_dui(chuan_wen.contains("static func wu_jin_cheng_zhang_bei_lv"), "I16：层成长公式钉死在船体")
	var she_wen := FileAccess.get_file_as_string("res://scripts/she_zhi.gd")
	_dui(she_wen.contains("结束无尽"), "I17：暂停菜单入口文案")
	_dui(she_wen.contains("jie_shu_wu_jin"), "I18：入口派发主场景收口")
	var jie_wen := FileAccess.get_file_as_string("res://scripts/jie_ju_yan_chu.gd")
	_dui(jie_wen.contains("signal jin_ru_wu_jin"), "I19：结局画面有无尽出口信号")
	_dui(jie_wen.contains("进入无尽模式"), "I20：双按钮文案")
	var chao_wen := FileAccess.get_file_as_string("res://scripts/wu_jin_chao.gd")
	_dui(chao_wen.contains("static func chuan_xing_for_ceng"), "I21：层规则钉死在调度器")
	_dui(chao_wen.contains("func zai_bei_zhan_yong"), "I22：船潮侧互斥顺延口")

	# —— 收尾：存档路径还原 + 临时档清理 ——
	CunDang.lu_jing = _lu_bei_fen
	if FileAccess.file_exists(CUN_LU_JING):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CUN_LU_JING))
	ZhangBen.chong_zhi()
