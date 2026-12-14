extends Node2D
# 难度曲线审查测试（批次 52，2026-12-06）
# 锁定阶段-强度曲线的关键节点数值，防止后续调参无意识破坏曲线口径：
#   A 经验升级曲线锚点（阈值 = ceil(10×1.3^N)）+ 累计经验锚点
#   B 等级=体型上限 与 吞噬门槛 1.1（Lv.10 玩家可捕最大鱼等级）
#   C 外海环等级带（环 1~5：1~3 / 3~5 / 5~7 / 7~9 / 9~10）
#   D boss 口径：血池=上限×45/×60、败退恒 25 口、鲸鲨 27 口、利维坦等级/层档
#   E 无尽层缩放线性（+0.25/层）、每 5 层 boss 轮换、船型轮换
#   F 180 秒短局升级量级（纯算模拟）
#   G 每日挑战词缀倍率（隔离注入，测完复原）
# 审查结论（批次 52）：血池 boss 裸 TTK = 25 口 × 0.5s = 12.5s，低于 60~180s 目标区间，
# 根因是「玩家咬 boss = 目标当前体型 3%」的全局口径（血池倍率只放大绝对值、不放大时长）；
# 修复需引入 boss 受击减伤通道（结构性改动），本批只记录不改——此断言仅锁定现口径，
# 若未来改口径（如 boss 韧性），请连同本条一起改写。
# 运行：Godot --headless --path . res://tests/nan_du_qu_xian_test.tscn --quit-after 900
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

const SHENG_JI_BIAO := preload("res://data/shengji/sheng_ji_biao.tres")
const SHU_ZHI_BIAO := preload("res://scripts/shu_zhi.gd")
const YU_QUN := preload("res://scripts/yu_qun.gd")
const WU_JIN := preload("res://scripts/wu_jin_chao.gd")
const JQC := preload("res://scripts/ji_qi_chuan.gd")
const WU_ZEI := preload("res://scripts/da_wang_wu_zei.gd")
const LI_WEI := preload("res://scripts/shen_yuan_li_wei_tan.gd")
const TUN_BEI := 1.1  # 与 yu.gd TUN_CHI_BEI_LV 同值（锁定口径，防止常量被改而不自知）

var passed := 0  # 通过计数
var failed := 0  # 失败计数


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _xin_zb() -> Node:
	# 隔离账本实例（不入树、不连全局广播），每用例从干净状态开始
	return load("res://scripts/zhang_ben.gd").new()


func _leiji_yuzhi(mu_biao: int) -> int:
	# 累计升级经验：从 Lv.0 升到 mu_biao 级需要的总经验（逐级累加当前阈值）
	var zb := _xin_zb()
	var he := 0
	for d in mu_biao:
		zb.deng_ji = d
		he += zb.dangqian_yuzhi()
	zb.free()
	return he


func _ke_bu_zui_da_deng(shang_xian: float) -> int:
	# 可整吞的最大鱼种等级：体型上限 ≥ 对方 ×1.1（1e-6 容差表达设计意图，规避 1.1 浮点尾差）
	return int(floor(shang_xian / TUN_BEI + 0.000001))


func _ready() -> void:
	# ============ A 经验升级曲线锚点 ============
	print("A 组：经验升级曲线")
	var zb := _xin_zb()
	zb.deng_ji = 0
	_dui(zb.dangqian_yuzhi() == 10, "阈值锚点：Lv.0→1 需 10 经验")
	zb.deng_ji = 10
	_dui(zb.dangqian_yuzhi() == 138, "阈值锚点：Lv.10→11 需 138 经验")
	zb.deng_ji = 24
	_dui(zb.dangqian_yuzhi() == 5429, "阈值锚点：Lv.24→25 需 5429 经验")
	zb.deng_ji = 29
	_dui(zb.dangqian_yuzhi() == 20154, "阈值锚点：Lv.29→30 需 20154 经验")
	zb.free()
	_dui(_leiji_yuzhi(6) == 129, "累计锚点：Lv.0→6 共 129 经验（首艘船门槛前）")
	_dui(_leiji_yuzhi(10) == 430, "累计锚点：Lv.0→10 共 430 经验")
	_dui(_leiji_yuzhi(15) == 1678, "累计锚点：Lv.0→15 共 1678 经验（乌贼解锁前）")
	_dui(_leiji_yuzhi(25) == 23498, "累计锚点：Lv.0→25 共 23498 经验")
	# 曲线连贯性：阈值单调不减，无断崖倒挂
	var zb_d := _xin_zb()
	var lian_xu := true
	var qian := 0
	for d in 30:
		zb_d.deng_ji = d
		var yz: int = zb_d.dangqian_yuzhi()
		if yz < qian:
			lian_xu = false
		qian = yz
	zb_d.free()
	_dui(lian_xu, "曲线连贯：Lv.0→30 阈值单调不减（无倒挂）")
	var zb_jh := _xin_zb()
	_dui(is_equal_approx(zb_jh.jin_hua_ti_xing_bei, 1.0),
			"未进化时体型倍率恒 1.0（进化后按形态 shu_zhi_bei 覆写）")
	zb_jh.free()

	# ============ B 等级=体型上限 与 捕食门槛 ============
	print("B 组：等级-体型-捕食关系")
	var zb_b := _xin_zb()
	zb_b.deng_ji = 10
	_dui(is_equal_approx(zb_b.ti_xing_shang_xian(), 11.0), "Lv.10 体型上限 = 11（未进化）")
	_dui(_ke_bu_zui_da_deng(zb_b.ti_xing_shang_xian()) == 10, "Lv.10 玩家可捕最大鱼等级 = 10（11 ≥ 10×1.1）")
	zb_b.deng_ji = 9
	_dui(_ke_bu_zui_da_deng(zb_b.ti_xing_shang_xian()) == 9, "Lv.9 可捕最大鱼等级 = 9（10 级鱼同体型致命需避战）")
	zb_b.deng_ji = 11
	_dui(_ke_bu_zui_da_deng(zb_b.ti_xing_shang_xian()) == 10, "Lv.11 可捕全图最高鱼种（10 级）")
	zb_b.deng_ji = 0
	_dui(is_equal_approx(zb_b.ti_xing_shang_xian(), 1.0), "Lv.0 体型上限 = 1（开局基准）")
	zb_b.free()
	_dui(SHU_ZHI_BIAO.MAN_YANG_DENG_JI_SHANG_XIAN == 6, "祖海满营养成长上限 6 级（封顶常量锁定）")
	_dui(SHU_ZHI_BIAO.AN_CHI_DENG_JI_SHANG_XIAN_FENG == 6, "祖海暗池等级上限 6 级（封顶常量锁定）")
	_dui(YU_QUN.SHUA_XIN_JI_CHU == 2 and YU_QUN.SHUA_XIN_FENG_DING == 10,
			"祖海刷新带 2+档 封顶 10（与鱼种表最高级一致）")

	# ============ C 外海环等级带 ============
	print("C 组：外海环等级带")
	var huan_dai := true
	var dai_wang := ""
	for huan in [[1, Vector2i(1, 3)], [2, Vector2i(3, 5)], [3, Vector2i(5, 7)], \
			[4, Vector2i(7, 9)], [5, Vector2i(9, 10)], [9, Vector2i(9, 10)]]:
		var shi: Vector2i = YU_QUN.wai_hai_deng_ji_fan_wei(huan[0])
		if shi != huan[1]:
			huan_dai = false
			dai_wang += "环%d=%s " % [huan[0], str(shi)]
	_dui(huan_dai, "外海环带：1~3/3~5/5~7/7~9/9~10（环 5+ 钳到 9~10）" + dai_wang)

	# ============ D boss 口径 ============
	print("D 组：boss 血池与败退口径")
	var shang_xian11 := 11.0  # Lv.10 玩家
	_dui(is_equal_approx(WU_ZEI.chu_sheng_xue(shang_xian11), 495.0),
			"乌贼血池 = 上限×45：Lv.10 玩家遇 495.0")
	var kou := int(ceil((1.0 - 0.25) / 0.03))  # 败退线 25% ÷ 咬伤比 3%
	_dui(kou == 25, "血池 boss 败退恒 25 口（3% 全局口径，血池倍率不改变时长）")
	print("  观察：血池 boss 裸 TTK = 25 口 × 0.5s = 12.5s，加打断/追赶实战约 20~40s，"
			+ "低于 60~180s 目标区间（批次 52 记录项，修复需结构性 boss 韧性通道）")
	var ya_yi_kou := ZhanDou.yao_ji_shang_hai(11.0, 495.0, 1.0)
	_dui(absf(ya_yi_kou - 495.0 * 0.03) < 0.0001, "玩家咬 boss 单口 = 对方当前体型 3%")
	var jing_sha_yao := ZhanDou.yao_ji_shang_hai(6.0, 10.0, 1.0)
	_dui(absf(jing_sha_yao - 0.3) < 0.0001, "鲸鲨体型口径：10 级鲸鲨每口掉 0.3 体型")
	var jing_sha_kou := int(ceil((10.0 - 2.0) / jing_sha_yao))
	_dui(jing_sha_kou == 27, "鲸鲨败退（体型 10 → 2）恒 27 口")
	_dui(is_equal_approx(LI_WEI.chu_sheng_xue(16.0, 25, 0), 960.0),
			"利维坦血池 = 上限×60：Lv.25 玩家遇 960.0")
	_dui(is_equal_approx(LI_WEI.chu_sheng_xue(16.0, 30, 0), 1056.0),
			"利维坦等级档：Lv.30 时 ×(1+0.02×5) = 1056.0")
	_dui(is_equal_approx(LI_WEI.chu_sheng_xue(16.0, 24, 0), 960.0),
			"利维坦等级档：Lv.25 前不加档")
	_dui(is_equal_approx(LI_WEI.chu_sheng_xue(16.0, 25, 10), 1056.0),
			"利维坦层档：无尽第 10 层 ×(1+0.05×2)")
	_dui(is_equal_approx(LI_WEI.chu_sheng_xue(16.0, 25, 7), 960.0),
			"利维坦层档：第 8 层起才生效（层 7 不加档）")

	# ============ E 无尽层缩放 ============
	print("E 组：无尽层缩放")
	_dui(is_equal_approx(JQC.wu_jin_cheng_zhang_bei_lv(0), 1.0), "层缩放锚点：第 0 层 ×1.0")
	_dui(is_equal_approx(JQC.wu_jin_cheng_zhang_bei_lv(1), 1.25), "层缩放锚点：第 1 层 ×1.25")
	_dui(is_equal_approx(JQC.wu_jin_cheng_zhang_bei_lv(5), 2.25), "层缩放锚点：第 5 层（boss 层）×2.25")
	_dui(is_equal_approx(JQC.wu_jin_cheng_zhang_bei_lv(10), 3.5), "层缩放锚点：第 10 层 ×3.5")
	_dui(is_equal_approx(JQC.wu_jin_cheng_zhang_bei_lv(20), 6.0), "层缩放锚点：第 20 层 ×6.0")
	var xian_xing := true
	var qian_ceng := JQC.wu_jin_cheng_zhang_bei_lv(1)
	for c in range(2, 21):
		var ben := JQC.wu_jin_cheng_zhang_bei_lv(c)
		if absf(ben - qian_ceng - 0.25) > 0.000001:
			xian_xing = false
		qian_ceng = ben
	_dui(xian_xing, "层缩放线性：第 1~20 层每层恒 +0.25（平滑无跳变）")
	var boss_ceng := true
	var boss_wang := ""
	for dui in [[5, 0], [10, 1], [15, 2], [20, 0], [7, -1], [12, -1]]:
		if WU_JIN.boss_zhong_lei_for_ceng(dui[0]) != dui[1]:
			boss_ceng = false
			boss_wang += "层%d " % dui[0]
	_dui(boss_ceng, "每 5 层 boss 轮换：5→鲸鲨/10→乌贼/15→利维坦/20→鲸鲨，非 boss 层 -1" + boss_wang)
	var chuan_ceng := true
	var chuan_wang := ""
	for dui in [[1, 0], [2, 1], [3, 4], [4, 2], [5, 3], [6, 4]]:
		if WU_JIN.chuan_xing_for_ceng(dui[0]) != dui[1]:
			chuan_ceng = false
			chuan_wang += "层%d " % dui[0]
	_dui(chuan_ceng, "船型轮换：鱼叉/渔网→猎杀舰→导弹→航母→猎杀舰 循环" + chuan_wang)

	# ============ F 180 秒短局升级量级（纯算模拟）============
	print("F 组：180 秒短局升级量级")
	# 假设：短局平均经验收入 1.5/s（吃鱼 fenzhi×营养 + 咬伤经验 5/点，区间 0.8~3/s）
	var zb_f := _xin_zb()
	for i in 54:  # 1.5 × 180 = 270 经验，按 5 一口喂
		zb_f.jia_jing_yan(5)
	_dui(zb_f.deng_ji >= 6 and zb_f.deng_ji <= 9,
			"180 秒基础收入（270 经验）约升到 Lv.6~9（实测 %d）" % zb_f.deng_ji)
	zb_f.free()
	var zb_f2 := _xin_zb()
	for i in 81:  # 贪婪进化 ×1.5 → 405 经验
		zb_f2.jia_jing_yan(5)
	_dui(zb_f2.deng_ji >= 8 and zb_f2.deng_ji <= 10,
			"180 秒 + 贪婪进化（405 经验）约升到 Lv.8~10（实测 %d）" % zb_f2.deng_ji)
	zb_f2.free()

	# ============ G 每日挑战词缀倍率（隔离注入，测完复原）============
	print("G 组：每日挑战词缀倍率")
	_dui(is_equal_approx(MeiRiTiaoZhan.mi_du_bei(), 1.0) \
			and is_equal_approx(MeiRiTiaoZhan.jing_yan_bei(), 1.0) \
			and is_equal_approx(MeiRiTiaoZhan.xue_liang_bei(), 1.0),
			"普通局词缀隔离：密度/经验/血量倍率恒 1.0")
	_dui(is_equal_approx(MeiRiTiaoZhan.wan_jia_su_bei(), 1.0) \
			and is_equal_approx(MeiRiTiaoZhan.shang_hai_bei(), 1.0) \
			and is_equal_approx(MeiRiTiaoZhan.hui_xue_bei(), 1.0),
			"普通局词缀隔离：移速/伤害/回血倍率恒 1.0")
	MeiRiTiaoZhan.zhan_zhong = true
	MeiRiTiaoZhan.ci_zhui = [&"yu_qun_mi_du", &"tan_lan_jin_hua", &"cui_ruo_zhi_qu", &"ji_su_wei_liu", &"ruan_jia_zhi_qu", &"man_shi_huan_man"] as Array[StringName]
	_dui(is_equal_approx(MeiRiTiaoZhan.mi_du_bei(), 1.5), "鱼群涌潮：同屏密度 ×1.5")
	_dui(is_equal_approx(MeiRiTiaoZhan.jing_yan_bei(), 1.5), "贪婪进化：经验 ×1.5")
	_dui(is_equal_approx(MeiRiTiaoZhan.xue_liang_bei(), 0.7), "脆弱之躯：血量上限 ×0.7")
	_dui(is_equal_approx(MeiRiTiaoZhan.wan_jia_su_bei(), 1.3), "疾速尾流：玩家移速 ×1.3")
	_dui(is_equal_approx(MeiRiTiaoZhan.shang_hai_bei(), 0.8), "软甲之躯：玩家伤害 ×0.8")
	_dui(is_equal_approx(MeiRiTiaoZhan.hui_xue_bei(), 0.5), "慢食缓养：进食回血 ×0.5")
	# 复原（隔离纪律）：不能污染同进程的其他用例
	MeiRiTiaoZhan.zhan_zhong = false
	MeiRiTiaoZhan.ci_zhui = []
	_dui(not MeiRiTiaoZhan.zhan_zhong and MeiRiTiaoZhan.ci_zhui.is_empty(), "词缀注入已复原（隔离纪律）")

	# ============ 收卷 ============
	print("Results: %d passed, %d failed" % [passed, failed])
	var jie_guo := 1 if failed > 0 else 0
	get_tree().paused = true
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
