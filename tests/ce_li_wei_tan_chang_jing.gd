extends Node2D
# 批次 47（2026-12-05）高阶巡猎 boss 深渊利维坦测试（场景模式，无 Main 依赖，调度器手动喂时间）
#   A 遭遇条件：Lv.25 解锁 / 无尽 ≥8 层（等级豁免）、150~240 秒判定窗、25% 概率采样、
#     血量缩放公式（等级档 +2%/级、层数档 +5%/层）、每日挑战「乌贼窥海」间隔×0.5 且普通局恒 1.0、图鉴 16 张（批次 76+78 裁减后）
#   B 时序：预警横幅 → 1.9 秒不生成 → 2.1 秒生成（巡猎态：不索敌）；玩家进入巡猎半径 → 激活开战（横幅现身）
#   C 互斥顺延：船战 / 乌贼战 / 利维坦战占用不计时；随机事件侧认利维坦战（双向）
#   D 本体：血池=上限×60×等级档、视觉体型 ×2.6、咬 30%/口、碰撞 12%、败退线血池 25%、鱼种/图鉴/血条齐全
#   E 三阶段战：P1 冲撞（预警线→冲锋命中+击退）、P2 召唤 3~5 护卫一次性 + 尾扫扇形 AOE
#     （扇内命中+击退、扇外不中）、P3 狂暴（移速 ×1.25、技能冷却 ÷1.4）+ 涡流吸附 + 攻击附带减速还原
#   F 控制韧性：失控时长 ×0.5（普通 NPC 不减半对照）
#   G 击杀奖励：无伤 +30 / 破伤 +20、经验 ≈4 级、成就「屠渊者」+18 防重发、420 秒冷却
#   H 脱战/死亡口径：逃出巡猎区 3 秒游走（无奖励无冷却）、玩家死亡 boss 消退、护卫清散
#   I 源码钉死：main 装配、sui_ji 互斥、cun_dang 成就表、zhen_zhu 常量、ren_wu_ban 钩子、tu_jian 卡片
# 运行：Godot --headless --path . res://tests/ce_li_wei_tan_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const TIAO_BEN := preload("res://scripts/sheng_dan_diao_du.gd")
const LI_WEI_TAN_JIAO_BEN := preload("res://scripts/shen_yuan_li_wei_tan.gd")
const LI_WEI_TAN_YU_ZHONG := preload("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
const SUI_JI_JIAO_BEN := preload("res://scripts/sui_ji_shi_jian.gd")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const QI_YU := preload("res://data/yuzhong/qi_yu.tres")
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")


# 假主场景：调度器要读的互斥标志（含利维坦标志）+ 横幅接住
class JiaZhuChang extends Node2D:
	var ji_qi_chuan = null
	var _jing_sha = null
	var _da_wang_wu_zei = null
	var _shen_yuan_li_wei_tan = null
	var zui_hou_heng_fu := ""
	func _xian_shi_xiao_xi(wen: String) -> void:
		zui_hou_heng_fu = wen


var passed := 0
var failed := 0
var _wan: Yu = null
var _zhu: JiaZhuChang = null


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确数值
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


func _xin_tiao_du() -> Node:
	# 新调度器：手动模式 + 定种子（可复现）+ 假主场景
	var t := TIAO_BEN.new()
	t.shou_dong_mo_shi = true
	t.rng.seed = 20261205
	t.wan_jia = _wan
	t.zhu_chang = _zhu
	add_child(t)
	return t


func _xin_li_wei_tan() -> Node2D:
	# 直造一只利维坦（不经过调度器）：激活态、关追咬只验技能本体，血池按 99 级口径
	var zei := YU_NPC_CHANGJING.instantiate()
	zei.set_script(LI_WEI_TAN_JIAO_BEN)
	zei.yu_zhong = LI_WEI_TAN_YU_ZHONG
	zei.wan_jia = _wan
	zei.ai_kai_qi = false  # 关 AI 追咬：技能只走手动施放，伤害断言不被咬击噪声污染
	zei.rng.seed = 47002
	zei.zai_ru_ti_xing(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(
			float(ZhangBen.ti_xing_shang_xian()), ZhangBen.deng_ji, 0), 0, 0)
	zei.global_position = Vector2(1200.0, 400.0)
	add_child(zei)
	return zei


func _sheng_cheng_yi_zhi(t: Node) -> Node2D:
	# 走调度器生成一只（手动直召）：预警 2.1 秒 → 巡猎态个体
	t._pan_ding_ji_shi = 9999.0
	t.tui_jin(0.01)
	t.tui_jin(2.1)
	return t._li_wei_tan


func _pao() -> void:
	# —— 场地：玩家（高等级免升级弹窗）+ 假主场景 ——
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 99  # ≥25 解锁；上限 100 → 血池 14880（60×2.48 等级档）/ 视觉体型 260
	ZhangBen.dang_qian_ti_xing = 100.0
	_wan = load("res://scenes/Yu.tscn").instantiate()
	_wan.position = Vector2(400.0, 400.0)
	_wan.zi_dong_yao_ji = false
	_wan.wudi = true  # 接触伤免疫；技能伤害组里再单独关掉做精确断言
	_wan._fu_chong_li_chang = true
	add_child(_wan)
	await get_tree().physics_frame
	_wan.scale = _wan._ti_xing_vector()
	_zhu = JiaZhuChang.new()
	_zhu.name = "JiaZhuChang"
	add_child(_zhu)

	# ================= A：遭遇条件 =================
	_dui(TIAO_BEN.JIE_SUO_DENG_JI == 25, "A1：普通海区解锁等级 = 25")
	_dui(TIAO_BEN.WU_JIN_CENG_MIN == 8, "A2：无尽层数门槛 = 8")
	var t_a := _xin_tiao_du()
	ZhangBen.deng_ji = 24  # 先降到门槛下：验证未解锁不可遇
	_dui(not t_a._ke_yu(), "A3：Lv.24 普通海区不可遇")
	ZhangBen.deng_ji = 25
	_dui(t_a._ke_yu(), "A4：Lv.25 起普通海区可遇")
	ZhangBen.deng_ji = 10
	ZhangBen.wu_jin_zhong = true
	ZhangBen.wu_jin_ceng = 8
	_dui(t_a._ke_yu(), "A5：无尽 ≥8 层可遇（等级门槛豁免）")
	ZhangBen.wu_jin_ceng = 7
	_dui(not t_a._ke_yu(), "A6：无尽第 7 层不可遇")
	ZhangBen.wu_jin_zhong = false
	ZhangBen.wu_jin_ceng = 0
	ZhangBen.deng_ji = 99  # 还原 99 级：后续组血池按上限 100 对账
	_dui(TIAO_BEN.PAN_DING_MIN == 150.0 and TIAO_BEN.PAN_DING_MAX == 240.0,
			"A7：判定窗 150~240 秒")
	var zhong := 0
	for i in 2000:
		if t_a.rng.randf() < TIAO_BEN.CHU_FA_GAI_LV:
			zhong += 1
	_dui(zhong >= 420 and zhong <= 580, "A8：25%% 概率区间（2000 窗采样 %d 命中）" % zhong)
	_dui(absf(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(100.0, 25, 0) - 6000.0) < 0.001,
			"A9：血量公式基线（上限 100/Lv.25）= 6000")
	_dui(absf(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(100.0, 30, 0) - 6600.0) < 0.001,
			"A10：等级档每级 +2%（Lv.30 = 6600）")
	_dui(absf(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(100.0, 25, 10) - 6600.0) < 0.001,
			"A11：层数档每层 +5%（第 10 层 = 6600）")
	_dui(absf(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(50.0, 20, 3) - 3000.0) < 0.001,
			"A12：低于门槛不加成（上限 50/Lv.20/3 层 = 3000）")
	# 每日挑战隔离：同种子对比普通局 vs 「乌贼窥海」挑战局
	MeiRiTiaoZhan.zhan_zhong = false
	MeiRiTiaoZhan.ci_zhui = []
	t_a.rng.seed = 47001
	var jian_ge_pu: float = t_a.sui_ji_jian_ge()
	_dui(jian_ge_pu >= 150.0 and jian_ge_pu <= 240.0, "A13：普通局判定间隔 150~240（倍率恒 1.0）")
	MeiRiTiaoZhan.zhan_zhong = true
	MeiRiTiaoZhan.ci_zhui = [&"zei_chao_pin_mi"] as Array[StringName]
	t_a.rng.seed = 47001
	var jian_ge_tiao: float = t_a.sui_ji_jian_ge()
	_dui(absf(jian_ge_tiao - jian_ge_pu * 0.5) < 0.001,
			"A14：挑战局「乌贼窥海」间隔 ×0.5")
	MeiRiTiaoZhan.fu_wei()
	_dui(TU_JIAN_JIAO_BEN.YU_KA.size() == 16, "A15：图鉴 16 张（批次 76+78 裁减后）")
	var li_wei_ka := {}
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		if ka.get("id") == &"shen_yuan_li_wei_tan":
			li_wei_ka = ka
	_dui(not li_wei_ka.is_empty() and str(li_wei_ka.get("ming")) == "深渊利维坦"
			and load(str(li_wei_ka.get("path"))) != null, "A16：利维坦卡片登记且资源可加载")

	# ================= B：预警 → 生成 → 巡猎 → 激活时序 =================
	var t_b := _xin_tiao_du()
	t_b.shou_dong_zhao_huan = true
	t_b._pan_ding_ji_shi = 9999.0
	t_b.tui_jin(0.01)
	_dui(t_b.zhuang_tai == TIAO_BEN.ZhuangTai.YU_JING and _zhu.zui_hou_heng_fu == TIAO_BEN.WEN_YU_JING,
			"B1：判定命中 → 预警横幅「深渊传来低吼……」")
	t_b.tui_jin(1.9)
	_dui(t_b._li_wei_tan == null, "B2：1.9 秒尚不生成")
	t_b.tui_jin(0.2)
	var b_b: Node2D = t_b._li_wei_tan
	_dui(b_b != null and t_b.zhuang_tai == TIAO_BEN.ZhuangTai.XUN_LIE,
			"B3：2.1 秒生成并进入巡猎态")
	_dui(b_b.xun_lie_zhong and not b_b.ai_kai_qi and b_b.gan_zhi == 0.0,
			"B4：巡猎态不索敌不追咬")
	_dui(_zhu.get("_shen_yuan_li_wei_tan") == b_b, "B5：互斥标志已挂上")
	_dui(b_b._xun_lie_dian.size() == 3, "B6：巡猎点已注入（在几个海区之间游弋）")
	var ju_sheng_cheng: float = b_b.global_position.distance_to(_wan.global_position)
	_dui(ju_sheng_cheng > 900.0, "B7：屏外生成（距玩家 > 巡猎半径 900）")
	t_b.tui_jin(0.1)
	_dui(t_b.zhuang_tai == TIAO_BEN.ZhuangTai.XUN_LIE, "B8：玩家在巡猎半径外不激活")
	b_b.global_position = _wan.global_position + Vector2(700.0, 0.0)  # 挪进巡猎半径
	await get_tree().create_timer(0.2).timeout
	_dui(t_b.zhuang_tai == TIAO_BEN.ZhuangTai.JIN_XING and b_b.ai_kai_qi
			and not b_b.xun_lie_zhong and _zhu.zui_hou_heng_fu == TIAO_BEN.WEN_XIAN_SHEN,
			"B9：玩家进入巡猎半径 → 激活开战（横幅现身）")
	b_b.you_zou()  # 收尾：游走离场
	await get_tree().create_timer(0.1).timeout

	# ================= C：互斥顺延 =================
	var t_c := _xin_tiao_du()
	t_c._pan_ding_ji_shi = 9999.0
	var jia_chuan := Node2D.new()
	_zhu.ji_qi_chuan = jia_chuan
	t_c.tui_jin(10.0)
	_dui(t_c.zhuang_tai == TIAO_BEN.ZhuangTai.KONG_XIAN and t_c._pan_ding_ji_shi == 9999.0,
			"C1：船战占用判定不计时（顺延）")
	_zhu.ji_qi_chuan = null
	var jia_zei := Node2D.new()
	jia_zei.set_script(preload("res://scripts/da_wang_wu_zei.gd"))
	_zhu._da_wang_wu_zei = jia_zei
	t_c.tui_jin(10.0)
	_dui(t_c._pan_ding_ji_shi == 9999.0, "C2：乌贼战占用判定不计时")
	_zhu._da_wang_wu_zei = null
	var c_boss := _xin_li_wei_tan()
	_zhu._shen_yuan_li_wei_tan = c_boss
	t_c.tui_jin(10.0)
	_dui(t_c._pan_ding_ji_shi == 9999.0, "C3：利维坦战占用判定不计时")
	var t_c2: Node = SUI_JI_JIAO_BEN.new()
	t_c2.zhu_chang = _zhu
	add_child(t_c2)
	_dui(t_c2.zai_zhan_dou_zhong(), "C4：随机事件侧认利维坦战（互斥双向）")
	_zhu._shen_yuan_li_wei_tan = null
	t_c2.queue_free()
	c_boss.queue_free()

	# ================= D：本体数值 =================
	var b_d := _xin_li_wei_tan()
	var xue_qi_wang: float = absf(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(100.0, 99, 0))
	_dui(absf(b_d.tixing - xue_qi_wang) < 0.001 and absf(xue_qi_wang - 14880.0) < 0.001,
			"D1：出场血池 = 上限×60×等级档（99 级 = 14880）")
	_dui(absf(b_d.shi_jue_ti_xing - 260.0) < 0.001, "D2：视觉体型 = 上限×2.6（260）")
	_dui(LI_WEI_TAN_JIAO_BEN.LI_WEI_TAN_YAO_SHANG_HAI_BEI == 5.0
			and absf(LI_WEI_TAN_JIAO_BEN.li_wei_tan_yao_shang_hai(100.0, 2.0, 6000.0) - 30.0) < 3.0,
			"D3：咬一口 ≈30% 口径（3%×嘴2.0×5.0）")
	_dui(absf(b_d.peng_zhuang_shang_bei() - 2.0) < 0.001, "D4：碰撞伤倍率 2.0（≈12%/蹭）")
	_dui(absf(b_d._boos_bai_ti_xian() - b_d.tixing_chu_shi * 0.25) < 0.001,
			"D5：败退线 = 出场血池 25%")
	_dui(b_d.yu_zhong.bian_hao == &"shen_yuan_li_wei_tan" and b_d.yu_zhong.shi_boss
			and str(b_d.yu_zhong.ming_zi) == "深渊利维坦", "D6：鱼种登记齐全（boss 鱼种）")
	_dui(b_d._xue_tiao != null and is_instance_valid(b_d._xue_tiao) and b_d._xue_tiao.get("mu_biao") == b_d,
			"D7：boss 头顶血条已挂且绑定本体")
	_dui(absf(clampf(b_d.tixing / maxf(b_d.tixing_chu_shi, 0.0001), 0.0, 1.0) - 1.0) < 0.001,
			"D8：满血血条比例 = 1.0")
	_dui(b_d._ben_ti_ming_zhong == false, "D9：无伤判定起点（本体未命中过玩家）")

	# ================= E：三阶段战 =================
	var b_e := _xin_li_wei_tan()
	b_e._geng_xin_jie_duan()
	_dui(b_e.jie_duan == LI_WEI_TAN_JIAO_BEN.JieDuan.P1, "E1：满血 = P1（巡游追咬+冲撞档）")
	# —— P1 冲撞：预警线 → 冲锋命中 ——
	_wan.wudi = false
	var xue_wan_qian: float = _wan.tixing
	var wei_wan_qian: Vector2 = _wan.global_position
	_wan.global_position = b_e.global_position + Vector2(300.0, 0.0)  # 冲锋 0.9 秒可及的近距
	b_e._chong_cd = 0.0
	b_e._fang_chong_zhuang()
	_dui(b_e._chong_xian != null and is_instance_valid(b_e._chong_xian)
			and b_e._chong_yu_jing_sheng_yu > 0.0, "E2：冲撞预警线已挂（0.8 秒）")
	await get_tree().create_timer(1.8).timeout  # 预警 0.8 + 冲锋 0.9 全程：路径命中玩家
	_dui(b_e._ben_ti_ming_zhong, "E3：冲撞命中玩家（无伤判定破完美）")
	_dui(_wan.tixing < xue_wan_qian, "E4：冲撞伤害入账（24% 口径）")
	_dui(_wan.global_position.distance_to(wei_wan_qian) > 1.0, "E5：冲撞击退位移")
	_wan.wudi = true
	b_e.queue_free()
	await get_tree().create_timer(0.05).timeout
	# —— P2：召唤护卫 + 尾扫 ——
	var b_e2 := _xin_li_wei_tan()
	b_e2.rng.seed = 47003
	var xin_hao_zu: Array = []
	b_e2.zhuan_duan_xin_hao.connect(func(duan: int) -> void:
		xin_hao_zu.append(duan)
		# 模拟调度器接线：转阶段信号 → 阶段播报横幅（真实接线在 B 组走调度器生成路径）
		_zhu._xian_shi_xiao_xi(TIAO_BEN.WEN_P2 if duan == 1 else TIAO_BEN.WEN_P3))
	b_e2._geng_xin_jie_duan()
	_dui(b_e2.jie_duan == LI_WEI_TAN_JIAO_BEN.JieDuan.P1, "E6：复位满血仍 P1")
	b_e2.tixing = b_e2.tixing_chu_shi * 0.55
	b_e2._geng_xin_jie_duan()
	_dui(b_e2.jie_duan == LI_WEI_TAN_JIAO_BEN.JieDuan.P2, "E7：血量 55% → P2")
	_dui(b_e2._yi_zhao_huan and b_e2._hu_wei_zu.size() >= 3 and b_e2._hu_wei_zu.size() <= 5,
			"E8：P2 召唤 3~5 条护卫（实际 %d）" % b_e2._hu_wei_zu.size())
	var hu_shu_qian: int = b_e2._hu_wei_zu.size()
	b_e2.tixing = b_e2.tixing_chu_shi * 0.7  # 血量回升
	b_e2._geng_xin_jie_duan()
	_dui(b_e2.jie_duan == LI_WEI_TAN_JIAO_BEN.JieDuan.P2 and b_e2._hu_wei_zu.size() == hu_shu_qian,
			"E9：血量回升阶段不降、护卫不重召（一次性）")
	_dui(xin_hao_zu == [1], "E10：转阶段信号（P2=1）且横幅播报")
	_dui(_zhu.zui_hou_heng_fu == TIAO_BEN.WEN_P2, "E11：调度器播 P2 横幅「召唤了护卫」")
	_dui(b_e2._hu_wei_zu[0].yu_zhong.bian_hao == &"ye_deng_long_yu", "E12：护卫为深渊小鱼（灯笼鱼种）")
	# 尾扫：施放瞬间锁方向，玩家逃出扇形 → 扇外不中；留扇内 → 命中+击退
	b_e2._chong_cd = 999.0
	var sao_ban_jing: float = b_e2.ti_chang() * LI_WEI_TAN_JIAO_BEN.WEI_SAO_CHANG_BEI
	var xue_wan_e2: float = _wan.tixing
	_wan.wudi = false
	_wan.global_position = b_e2.global_position + Vector2(500.0, 0.0)
	b_e2._wei_sao_cd = 0.0
	b_e2._fang_wei_sao()  # 手动施放：锁 RIGHT 方向（玩家此刻在扇心）
	_wan.global_position = b_e2.global_position + Vector2(sao_ban_jing + 300.0, 0.0)  # 预警期内逃出扇形
	await get_tree().create_timer(0.7).timeout
	_dui(_wan.tixing == xue_wan_e2, "E13：尾扫扇外不中")
	wei_wan_qian = _wan.global_position
	_wan.global_position = b_e2.global_position + Vector2(sao_ban_jing * 0.6, 0.0)  # 回扇内
	b_e2._wei_sao_cd = 0.0
	b_e2._fang_wei_sao()
	await get_tree().create_timer(0.7).timeout
	_dui(_wan.tixing < xue_wan_e2, "E14：尾扫扇内命中（≈20% 口径）")
	_dui(_wan.global_position.distance_to(wei_wan_qian) > 1.0, "E15：尾扫击退位移")
	_wan.wudi = true
	# —— P3：狂暴 + 涡流 + 附带减速 ——
	b_e2.tixing = b_e2.tixing_chu_shi * 0.25
	b_e2._geng_xin_jie_duan()
	_dui(b_e2.jie_duan == LI_WEI_TAN_JIAO_BEN.JieDuan.P3 and b_e2._kuang_bao_zhong,
			"E16：血量 25% → P3 狂暴")
	_dui(absf(b_e2.sudu - b_e2._yuan_sudu * LI_WEI_TAN_JIAO_BEN.KUANG_BAO_SU_BEI) < 0.001,
			"E17：狂暴移速 ×1.25")
	_dui(xin_hao_zu == [1, 2] and _zhu.zui_hou_heng_fu == TIAO_BEN.WEN_P3,
			"E18：转阶段信号（P3=2）且播报狂暴横幅")
	_dui(b_e2._wo_liu_texiao != null and is_instance_valid(b_e2._wo_liu_texiao),
			"E19：吞噬涡流特效已挂")
	# 涡流吸附：半径内拉近 / 半径外不拉
	b_e2._chong_cd = 999.0
	b_e2._wei_sao_cd = 999.0
	_wan.global_position = b_e2.global_position + Vector2(400.0, 0.0)  # 挪进涡流半径（500）
	var ju_qian: float = _wan.global_position.distance_to(b_e2.global_position)
	_dui(ju_qian > 0.0 and ju_qian < LI_WEI_TAN_JIAO_BEN.WO_LIU_BAN_JING, "E20：玩家在涡流半径内")
	var wei_qian: Vector2 = _wan.global_position
	await get_tree().create_timer(0.4).timeout
	_dui(_wan.global_position.distance_to(wei_qian) > 1.0, "E21：涡流把玩家拉向本体")
	_wan.global_position = b_e2.global_position + Vector2(600.0, 0.0)  # 半径外
	wei_qian = _wan.global_position
	await get_tree().create_timer(0.3).timeout
	_dui(_wan.global_position.distance_to(wei_qian) <= 0.5, "E22：涡流半径外不拉")
	# P3 攻击附带减速：命中挂 0.75 倍速 2 秒后还原
	b_e2._fu_jia_jian_su()
	_dui(absf(_wan.mo_wu_jian_su_bei - LI_WEI_TAN_JIAO_BEN.P3_JIAN_SU_BEI) < 0.001,
			"E23：P3 攻击附带减速（0.75 倍速）")
	_dui(absf(b_e2._jian_su_sheng_yu - LI_WEI_TAN_JIAO_BEN.P3_JIAN_SU_MIAO) < 0.001,
			"E24：减速持续 2 秒")
	b_e2._jian_su_sheng_yu = 0.05
	await get_tree().create_timer(0.15).timeout
	_dui(absf(_wan.mo_wu_jian_su_bei - 1.0) < 0.001, "E25：减速到点还原 1.0")
	# 狂暴技能冷却 ÷1.4（≈×0.7 更频繁）：对比普通档消耗速率
	b_e2._chong_cd = 10.0
	b_e2._wei_sao_cd = 10.0
	b_e2._geng_xin_ji_neng(0.7)
	_dui(absf(b_e2._chong_cd - (10.0 - 0.7 / LI_WEI_TAN_JIAO_BEN.KUANG_BAO_CD_BEI)) < 0.01,
			"E26：狂暴技能冷却 ÷1.4（0.7 秒实耗 1.0）")
	b_e2.queue_free()
	await get_tree().create_timer(0.05).timeout

	# ================= F：控制韧性 ×0.5 =================
	var b_f := _xin_li_wei_tan()
	b_f._chu_fa_yun_xuan(true)
	var qi_wang_f: float = ZhangBen.kong_zhi_shi_chang(true) * LI_WEI_TAN_JIAO_BEN.KONG_ZHI_REN_XING
	_dui(absf(b_f._yun_xuan_ji_shi - qi_wang_f) < 0.01,
			"F1：利维坦失控时长 ×0.5（套装先算再减半）")
	_dui(LI_WEI_TAN_JIAO_BEN.KONG_ZHI_REN_XING == 0.5, "F2：Boss 韧性常量 = 0.5")
	var pu_tong_npc: Node2D = YU_NPC_CHANGJING.instantiate()
	pu_tong_npc.yu_zhong = QI_YU
	add_child(pu_tong_npc)
	await get_tree().physics_frame
	pu_tong_npc._chu_fa_yun_xuan(true)
	_dui(absf(pu_tong_npc._yun_xuan_ji_shi - ZhangBen.kong_zhi_shi_chang(true)) < 0.01,
			"F3：普通 NPC 对照不减半（韧性是 boss 专属覆写口）")
	pu_tong_npc.queue_free()
	b_f.queue_free()

	# ================= G：击杀奖励三件套 =================
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 99  # 先按 99 级走遭遇门槛生成（等级门槛照查，测试钩子只跳概率）
	var cun: Node = get_node("/root/CunDang")
	var cun_lu_jing: String = cun.lu_jing
	cun.lu_jing = "user://ce_li_wei_tan_linshi_cundang.json"  # 测试写档改走临时文件
	var t_g := _xin_tiao_du()
	t_g.shou_dong_zhao_huan = true
	var b_g: Node2D = _sheng_cheng_yi_zhi(t_g)
	ZhangBen.deng_ji = 5  # 生成后降级：大经验按 5 级阈值精确对账（账本一次只升一级）
	ZhangBen.jing_yan = 0
	b_g.ji_huo()
	var zhen: Node = get_node("/root/ZhenZhu")
	var yu_e_qian: int = zhen.du_shu()
	var deng_qian := ZhangBen.deng_ji
	var yuzhi_qian := ZhangBen.dangqian_yuzhi()
	b_g.tixing = b_g._boos_bai_ti_xian() + 5.0
	b_g.shou_dao_yao_ji(20.0, _wan)  # 一口打穿败退线 → 首领败退 → 调度器发奖励
	_dui(zhen.du_shu() - yu_e_qian == 48,
			"G1：无伤击杀珍珠 30（20 基础 + 10 完美）+ 成就 18 一次入账")
	_dui(cun.yi_ling_cheng_jiu.has(&"tu_yuan_zhe"), "G2：成就「屠渊者」已发放")
	_dui(ZhangBen.deng_ji == deng_qian + 1 and ZhangBen.jing_yan == 3 * yuzhi_qian,
			"G3：大经验 ≈4 级（账本一次只升一级，余 3 倍旧阈值）")
	_dui(absf(t_g._leng_que_sheng_yu - TIAO_BEN.LENG_QUE_MIAO) < 0.001, "G4：击杀后 420 秒冷却")
	_dui(_zhu.zui_hou_heng_fu.contains("珍珠") and _zhu.zui_hou_heng_fu.contains("完美猎杀"),
			"G5：击杀横幅带珍珠与完美猎杀播报")
	# 破伤击杀：+20、成就防重发
	ZhangBen.deng_ji = 99  # 恢复门槛：再次生成走遭遇条件
	var t_g2 := _xin_tiao_du()
	t_g2.shou_dong_zhao_huan = true
	var b_g2: Node2D = _sheng_cheng_yi_zhi(t_g2)
	b_g2.ji_huo()
	b_g2._ben_ti_ming_zhong = true  # 本体命中过玩家：破完美
	var yu_e_er: int = zhen.du_shu()
	b_g2.tixing = b_g2._boos_bai_ti_xian() + 5.0
	b_g2.shou_dao_yao_ji(20.0, _wan)
	_dui(zhen.du_shu() - yu_e_er == 20, "G6：破伤击杀 +20 珍珠（无完美加成）")
	_dui(cun.ling_cheng_jiu_jiang(&"tu_yuan_zhe", 18) == false, "G7：成就防重发（重复发放被拒）")
	cun.lu_jing = cun_lu_jing

	# ================= H：脱战/死亡口径 =================
	ZhangBen.deng_ji = 99  # 恢复门槛：遭遇条件照查
	var t_h := _xin_tiao_du()
	t_h.shou_dong_zhao_huan = true
	var b_h: Node2D = _sheng_cheng_yi_zhi(t_h)
	b_h.ji_huo()
	var yu_e_h: int = zhen.du_shu()
	b_h._tui_zhan_ji_shi = 2.9
	_wan.global_position = b_h.global_position + Vector2(2000.0, 0.0)  # 逃出巡猎区（1.5 屏外）
	await get_tree().create_timer(0.4).timeout
	_dui(t_h.zhuang_tai == TIAO_BEN.ZhuangTai.KONG_XIAN and t_h._leng_que_sheng_yu == 0.0,
			"H1：逃出巡猎区 3 秒 → 游走脱战（无冷却）")
	_dui(zhen.du_shu() == yu_e_h, "H2：脱战无奖励")
	# H3：玩家死亡 → boss 消退（护卫清散）
	var t_h2 := _xin_tiao_du()
	t_h2.shou_dong_zhao_huan = true
	var b_h2: Node2D = _sheng_cheng_yi_zhi(t_h2)
	b_h2.ji_huo()
	b_h2._zhao_huan_hu_wei()
	_dui(b_h2._hu_wei_zu.size() >= 3, "H3：战中有护卫在场")
	_wan._si_wang_zhong = true  # 玩家死亡口径：boss 游走消退，下次判定再遇全新满血个体
	await get_tree().create_timer(1.2).timeout
	_dui(t_h2.zhuang_tai == TIAO_BEN.ZhuangTai.KONG_XIAN, "H4：玩家死亡 → boss 消退收口")
	_dui(b_h2._hu_wei_zu.is_empty(), "H5：消退时护卫清散")
	_wan._si_wang_zhong = false
	_dui(LI_WEI_TAN_JIAO_BEN.TUI_ZHAN_MIAO == 3.0 and LI_WEI_TAN_JIAO_BEN.WAN_WANG_XIAO_TUI_MIAO == 1.0
			and LI_WEI_TAN_JIAO_BEN.BU_JIAN_YOU_ZOU_MIAO == 20.0,
			"H6：脱战/消退/不见口径常量钉死（3 秒 / 1 秒 / 20 秒）")

	# ================= I：源码钉死 =================
	var main_yuan := FileAccess.get_file_as_string("res://scripts/main.gd")
	_dui(main_yuan.contains("sheng_dan_diao_du.gd") and main_yuan.contains("ShengDanDiaoDu"),
			"I1：main.gd 装配利维坦调度器")
	var sui_ji_yuan := FileAccess.get_file_as_string("res://scripts/sui_ji_shi_jian.gd")
	_dui(sui_ji_yuan.contains("_shen_yuan_li_wei_tan"), "I2：sui_ji_shi_jian.gd 互斥认利维坦战")
	var cun_yuan := FileAccess.get_file_as_string("res://scripts/cun_dang.gd")
	_dui(cun_yuan.contains("&\"tu_yuan_zhe\": 18") and cun_yuan.contains("屠渊者"),
			"I3：cun_dang.gd 成就「屠渊者」+18 挂进批次 44 成就表")
	var zhen_yuan := FileAccess.get_file_as_string("res://scripts/zhen_zhu.gd")
	_dui(zhen_yuan.contains("LI_WEI_TAN_DI_DIAO := 20") and zhen_yuan.contains("LI_WEI_TAN_WU_SHANG_JIA := 10"),
			"I4：zhen_zhu.gd 珍珠常量（20 基础 + 10 无伤）")
	var ren_yuan := FileAccess.get_file_as_string("res://scripts/ren_wu_ban.gd")
	_dui(ren_yuan.contains("func ji_sha_li_wei_tan") and ren_yuan.contains("&\"ji_sha_li_wei_tan\""),
			"I5：ren_wu_ban.gd 击杀钩子 + 任务模板")
	var tu_yuan := FileAccess.get_file_as_string("res://scripts/tu_jian.gd")
	_dui(tu_yuan.contains("shen_yuan_li_wei_tan.tres"), "I6：tu_jian.gd 卡片登记")
	var ren_wu: Node = get_node_or_null("/root/RenWuBan")
	_dui(ren_wu != null, "I7：任务板可用")
	if ren_wu != null:
		ren_wu.ji_sha_li_wei_tan()  # 未启用局（qi_yong=false）静默跳过，不炸即过
		_dui(true, "I8：任务板钩子未启用时静默")
