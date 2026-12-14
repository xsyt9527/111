extends Node2D
# 批次 36（2026-12-04）随机事件系统测试（场景模式，无 Main 依赖，调度器手动喂时间）
# 批次 67（2026-12-07）扩展：新增第 7 事件「迁徙大军」——慢速横穿、无伤害、可追着吃
#   A 调度纪律：事件池 7 条登记齐全、时长 20~40、600 秒快进模拟内任意两次触发间隔 > 60 秒
#     （= 任意 60 秒窗口 0~1 次）、同一事件不连续出现两次
#   B 战斗顺延：船战阶段 / 鲸鲨追击中不触发不计时；恢复后立即放行
#   C 七事件逐项：迁徙密度 ×2 与还原、顺风移速 ×1.4 与还原、宝箱咬 3 口三档掉落、
#     猎杀鱼生成参数（玩家体型 ×1.5 / 优先追玩家 / 非首领）与奖励（大经验 + 刷新 +1）、
#     污染区进出掉血与经验 ×2、风暴鱼潮吃到（经验 9）/ 被撞（掉 5% 上限）两路、
#     迁徙大军真鱼慢速横穿【无伤害】（4 波×4~5 条共 12~20、速度 160~260、bei_chi 真鱼经验入口）
#   D 还原纪律：七事件全过一遍后所有标记回 1.0、实体全清；调度器退场兜底还原
#   E 源码钉死：yu.gd 三处经验入口 / 移速倍率、yu_qun 三处密度、main 装配、弹窗免费口
# 运行：Godot --headless --path . res://tests/ce_shi_jian_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const TIAO_BEN := preload("res://scripts/sui_ji_shi_jian.gd")
const BAO_XIANG := preload("res://scripts/shi_jian_bao_xiang.gd")
const XIAO_YU := preload("res://scripts/shi_jian_yu_chao_xiao_yu.gd")
const QIAN_XI_YU_ZHONG := preload("res://data/yuzhong/he_xin_xun_you_yu.tres")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const FEN_YU := preload("res://data/yuzhong/fen_yu.tres")
const DAN_CHUANG := preload("res://scripts/neng_li_dan_chuang.gd")

# 假主场景：只带调度器要读的两个属性（船/鲸鲨），横幅由 JiaZhuChangHengFu 版本补
class JiaZhuChang extends Node:
	var ji_qi_chuan = null
	var _jing_sha = null


class JiaZhuChangHengFu extends JiaZhuChang:
	var zui_hou_heng_fu := ""
	func _xian_shi_xiao_xi(wen: String) -> void:
		zui_hou_heng_fu = wen


var passed := 0
var failed := 0
var _wan: Yu = null
var _qun: YuQun = null  # 不进树：只当数值载体（密度口径是纯函数）
var _zhu: JiaZhuChangHengFu = null  # 假主场景（横幅接住）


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


func _xin_tiao_du(dai_wan_jia: bool) -> Node:
	# 新调度器：手动模式 + 定种子（可复现）；横幅走假主场景。
	# dai_wan_jia=false 用于调度纪律/战斗顺延组：事件照常翻转状态机，但不生成实体、不动玩家标记
	var t := TIAO_BEN.new()
	t.shou_dong_mo_shi = true
	t.rng.seed = 20261204
	if dai_wan_jia:
		t.wan_jia = _wan
	t.yu_qun_guan = _qun
	t.zhu_chang = _zhu
	add_child(t)
	return t


func _pao() -> void:
	# —— 场地：玩家（高等级免升级弹窗）+ 鱼群数值载体 + 假主场景 ——
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 99  # 上限 100：污染掉 1% 恰好 1 点、鱼潮撞掉 5 恰好 5 点
	ZhangBen.dang_qian_ti_xing = 100.0
	_wan = load("res://scenes/Yu.tscn").instantiate()
	_wan.position = Vector2(400.0, 400.0)
	_wan.zi_dong_yao_ji = false
	_wan.wudi = true  # 接触伤免疫；账本级掉血（毒雾/鱼潮）不受它挡，正合断言口径
	_wan._fu_chong_li_chang = true
	add_child(_wan)
	await get_tree().physics_frame
	_wan.scale = _wan._ti_xing_vector()
	_qun = load("res://scripts/yu_qun.gd").new()
	_zhu = JiaZhuChangHengFu.new()
	_zhu.name = "JiaZhuChang"
	add_child(_zhu)

	# ================= A：调度纪律（不生成实体，防鱼潮/猎杀搅局） =================
	var tiao_a := _xin_tiao_du(false)
	_dui(TIAO_BEN.SHI_JIAN_CHOU.size() == 7 and TIAO_BEN.SHI_JIAN_MING.size() == 7,
			"A1：事件池恰好 7 个（配置表与抽取名单一致）")
	var shi_chang_he_fa := true
	for ming in TIAO_BEN.SHI_JIAN_CHOU:
		var pei: Dictionary = TIAO_BEN.SHI_JIAN_MING[ming]
		if float(pei["miao"]) < 20.0 or float(pei["miao"]) > 40.0:
			shi_chang_he_fa = false
	_dui(shi_chang_he_fa, "A2：七事件自带时长全部落在 20~40 秒区间")
	# 600 秒快进模拟：任意两次触发间隔 > 60 秒（= 60 秒窗口 0~1 次）；总量合理（3~9 次）
	var chu_fa_shi_ke: Array[float] = []
	var mo_ni_miao := 0.0
	var shang_yi_zhuang_tai: int = tiao_a.zhuang_tai
	while mo_ni_miao < 600.0:
		tiao_a.tui_jin(0.5)
		mo_ni_miao += 0.5
		if shang_yi_zhuang_tai != tiao_a.ZhuangTai.JIN_XING \
				and tiao_a.zhuang_tai == tiao_a.ZhuangTai.JIN_XING:
			chu_fa_shi_ke.append(mo_ni_miao)
		shang_yi_zhuang_tai = tiao_a.zhuang_tai
	if tiao_a.zhuang_tai != tiao_a.ZhuangTai.KONG_XIAN:
		tiao_a.jie_shu_shi_jian()
	var jian_ge_he_fa := chu_fa_shi_ke.size() >= 2
	for i in range(1, chu_fa_shi_ke.size()):
		if chu_fa_shi_ke[i] - chu_fa_shi_ke[i - 1] <= 60.0:
			jian_ge_he_fa = false
	_dui(jian_ge_he_fa, "A3：600 秒模拟内任意两次触发间隔 > 60 秒（60 秒窗口 0~1 次）")
	_dui(chu_fa_shi_ke.size() >= 3 and chu_fa_shi_ke.size() <= 9,
			"A3b：600 秒模拟触发次数在合理区间（%d 次，3~9）" % chu_fa_shi_ke.size())
	# 不连续重复：快速过 40 次触发，相邻两次必须不同
	var bu_zhong_fu := true
	var lian_xu_yi_chang := false
	var shang_ge: StringName = &""
	for i in 40:
		if tiao_a.zhuang_tai != tiao_a.ZhuangTai.KONG_XIAN:
			tiao_a.jie_shu_shi_jian()
		tiao_a._ji_shi_miao = 9999.0
		tiao_a.tui_jin(0.01)
		if tiao_a.zhuang_tai != tiao_a.ZhuangTai.JIN_XING:
			lian_xu_yi_chang = true
			break
		var ming: StringName = tiao_a.dang_qian_shi_jian
		if ming == shang_ge:
			bu_zhong_fu = false
		shang_ge = ming
		tiao_a.jie_shu_shi_jian()
	_dui(bu_zhong_fu and not lian_xu_yi_chang,
			"A4：连续 40 次触发无一相邻重复（同一事件不连续出现两次）")
	_dui(_zhu.zui_hou_heng_fu.contains("结束"), "A5：开始/结束横幅各弹一条（复用 Main 横幅口）")

	# ================= B：战斗顺延（同样不带玩家，只验状态机与判定） =================
	var tiao_b := _xin_tiao_du(false)
	var yuan_jie_duan := ZhangBen.jie_duan
	ZhangBen.jie_duan = ZhangBen.JieDuan.REN_LEI_ZHAN
	tiao_b._ji_shi_miao = 9999.0
	tiao_b.tui_jin(1.0)
	_dui(tiao_b.zhuang_tai == tiao_b.ZhuangTai.KONG_XIAN and tiao_b._ji_shi_miao == 9999.0,
			"B1：船战阶段不触发不计时（间隔原样顺延）")
	ZhangBen.jie_duan = yuan_jie_duan
	# 鲸鲨追击中同样顺延；追击结束立即放行
	var sha: YuNpc = YU_NPC_CHANGJING.instantiate()
	sha.yu_zhong = FEN_YU
	sha.sudu = 0.0
	sha.ai_kai_qi = false
	sha.position = Vector2(1400.0, 400.0)
	add_child(sha)
	_zhu._jing_sha = sha
	sha.zhuang_tai = YuNpc.ZhuangTai.ZHUI_ZHU
	_dui(tiao_b.zai_zhan_dou_zhong(), "B2：鲸鲨追击玩家 = 大战进行中")
	tiao_b._ji_shi_miao = 9999.0
	tiao_b.tui_jin(1.0)
	_dui(tiao_b.zhuang_tai == tiao_b.ZhuangTai.KONG_XIAN and tiao_b._ji_shi_miao == 9999.0,
			"B2b：鲸鲨战期间不触发不计时")
	sha.zhuang_tai = YuNpc.ZhuangTai.YOU_DANG
	_dui(not tiao_b.zai_zhan_dou_zhong(), "B3：鲸鲨脱离追击 → 事件放行")
	tiao_b._ji_shi_miao = 9999.0
	tiao_b.tui_jin(0.01)
	_dui(tiao_b.zhuang_tai == tiao_b.ZhuangTai.JIN_XING, "B3b：放行后立刻能触发")
	tiao_b.jie_shu_shi_jian()
	sha.queue_free()
	await get_tree().process_frame

	# ================= C：七事件效果与还原 =================
	var tiao := _xin_tiao_du(true)
	# C1 鱼群迁徙
	_dui(_qun.shi_jian_mi_du_bei == 1.0 and _qun.dang_qian_shang_xian() == 50,
			"C1：基准密度倍率 1.0、同屏上限 50")
	_dui(tiao.chu_fa(&"yu_qun_qian_xi"), "C1b：鱼群迁徙点名触发成功")
	_dui(_qun.shi_jian_mi_du_bei == 2.0 and _qun.dang_qian_shang_xian() == 100,
			"C1c：迁徙生效——生成密度 ×2（上限 50→100）")
	tiao.jie_shu_shi_jian()
	_dui(_qun.shi_jian_mi_du_bei == 1.0 and _qun.dang_qian_shang_xian() == 50,
			"C1d：迁徙结束还原（多余鱼自然消化，不回收存量）")
	# C2 顺风洋流
	_dui(tiao.chu_fa(&"yang_liu_shun_feng") and _wan.shi_jian_su_du_bei == 1.4,
			"C2：顺风洋流生效——玩家移速 +40%")
	tiao.jie_shu_shi_jian()
	_dui(_wan.shi_jian_su_du_bei == 1.0, "C2b：顺风结束移速还原 1.0")
	# C3 沉船宝箱
	_dui(tiao.chu_fa(&"chen_chuan_bao_xiang") and tiao._bao_xiang != null,
			"C3：宝箱事件触发、实体生成")
	var xiang_ju: float = tiao._bao_xiang.global_position.distance_to(_wan.global_position)
	_dui(xiang_ju < 600.0, "C3b：宝箱刷在玩家附近（<600px）")
	tiao.jie_shu_shi_jian()
	await get_tree().process_frame
	_dui(tiao._bao_xiang == null, "C3c：超时未咬开 → 宝箱实体离场")
	var bao_xiang_hao := await _ce_bao_xiang()
	_dui(bao_xiang_hao, "C3d：宝箱三档掉落与咬 3 口开箱（经验/回血/免费三选一）")
	# C4 突发猎杀
	_dui(tiao.chu_fa(&"tu_ran_lie_sha") and tiao._lie_sha_yu != null,
			"C4：猎杀事件触发、掠食鱼生成")
	var sha_yu: YuNpc = tiao._lie_sha_yu
	sha_yu.ai_kai_qi = false  # 断言完参数就关 AI：防测试窗口里咬到玩家
	var wan_da_xiao := _wan.tixing  # 玩家体型 = 账本当级血量（随事件过程浮动，按现场值对账）
	_dui(is_equal_approx(sha_yu.tixing, wan_da_xiao * 1.5),
			"C4b：掠食鱼体型 = 玩家当前 %.1f ×1.5 = %.1f" % [wan_da_xiao, sha_yu.tixing])
	_dui(sha_yu._chou_hen == _wan and sha_yu.gong_ji_yu_wang and not sha_yu.shi_boss,
			"C4c：掠食鱼优先追玩家（复仇链注入）、带攻击欲、非首领")
	ZhangBen.jing_yan = 0  # 清本级余量：奖励经验按「连升 1 级 + 本级满额」精确对账
	var deng_qian := ZhangBen.deng_ji
	var yuzhi_qian := ZhangBen.dangqian_yuzhi()
	sha_yu.si_le = true
	tiao._geng_xin_shi_jian(0.01)
	_dui(tiao._lie_sha_yi_jiang and ZhangBen.deng_ji == deng_qian + 1
			and ZhangBen.jing_yan == yuzhi_qian,
			"C4d：打死掠食鱼发大经验（≈2 级：连升 1 级 + 本级满额）")
	_dui(_zhu.zui_hou_heng_fu.contains("刷新次数"), "C4e：奖励横幅带刷新次数提示")
	tiao.jie_shu_shi_jian()
	await get_tree().process_frame
	_dui(tiao._lie_sha_yu == null, "C4f：事件收口掠食鱼离场（打死发奖 / 没打死自行游走）")
	# C5 污染水域（关掉实体自动推进：全部手动喂时间，断言零漂移；上限按当级动态对账）
	_dui(tiao.chu_fa(&"wu_ran_shui_yu") and tiao._wu_ran_qu != null,
			"C5：污染事件触发、毒雾圈生成")
	tiao._wu_ran_qu.set_process(false)
	tiao._wu_ran_qu.jie_suan_yi_zhen(0.01)
	_dui(_wan.shi_jian_jing_yan_bei == 2.0 and tiao._wu_ran_qu.zai_qu_nei,
			"C5b：玩家在圈内 → 经验倍率 ×2 标记生效")
	var shang_xian := ZhangBen.ti_xing_shang_xian()
	ZhangBen.dang_qian_ti_xing = shang_xian
	tiao._wu_ran_qu.jie_suan_yi_zhen(1.0)
	var quan_wai_xue := ZhangBen.dang_qian_ti_xing
	_dui(is_equal_approx(quan_wai_xue, shang_xian * 0.99),
			"C5c：圈内持续掉血 1%%/秒（%.0f → %.2f）" % [shang_xian, quan_wai_xue])
	_wan.global_position = tiao._wu_ran_qu.global_position + Vector2(600.0, 0.0)
	tiao._wu_ran_qu.jie_suan_yi_zhen(0.5)
	_dui(is_equal_approx(ZhangBen.dang_qian_ti_xing, quan_wai_xue)
			and _wan.shi_jian_jing_yan_bei == 1.0 and not tiao._wu_ran_qu.zai_qu_nei,
			"C5d：出圈即停伤 + 经验倍率还原（风险换收益两清）")
	_wan.global_position = tiao._wu_ran_qu.global_position
	tiao._wu_ran_qu.jie_suan_yi_zhen(0.1)
	_dui(_wan.shi_jian_jing_yan_bei == 2.0 and ZhangBen.dang_qian_ti_xing < quan_wai_xue,
			"C5e：回圈重新生效（倍率 + 掉血）")
	tiao.jie_shu_shi_jian()
	await get_tree().process_frame
	_dui(tiao._wu_ran_qu == null and _wan.shi_jian_jing_yan_bei == 1.0,
			"C5f：事件结束毒雾消散、经验倍率无条件还原")
	# 批次 72：开局隐藏发育 buff（0~60s 经验 ×1.5）会叠进本组断言——拨局内时钟出窗保事件倍率基础口径
	ZhangBen.ju_nei_shi_jian = 100.0
	_dui(_wan.shi_jian_jing_yan(100) == 100, "C5g：倍率出口在 1.0 时不放水（100 → 100）")
	_wan.shi_jian_jing_yan_bei = 2.0
	var jing_yan_chu := _wan.shi_jian_jing_yan(100)
	_wan.shi_jian_jing_yan_bei = 1.0
	_dui(jing_yan_chu == 200, "C5h：倍率出口 ×2 生效（100 → 200，消化/吃食/咬伤三入口共用）")
	# C6 风暴鱼潮（关控制器自动推进：手动放波、手动结算吃/撞）
	_dui(tiao.chu_fa(&"feng_bao_yu_chao") and tiao._yu_chao != null,
			"C6：鱼潮事件触发、控制器生成")
	tiao._yu_chao.set_process(false)
	tiao._yu_chao.shua_yi_bo()
	var xiao_shu := 0
	for zi in tiao._yu_chao.get_children():
		if zi is Node2D:
			xiao_shu += 1
	_dui(xiao_shu == 3, "C6b：一波放出 3 条小鱼横冲全屏")
	for zi in tiao._yu_chao.get_children():
		zi.queue_free()  # 清掉这波：防小鱼游过来干扰后续掉血断言
	await get_tree().process_frame
	# 吃到：经验 9（基础 3 × 3），只结算一次
	var chi_yu: Node2D = XIAO_YU.new()
	chi_yu.mu_biao = _wan
	chi_yu.fang_xiang = Vector2.RIGHT
	chi_yu.set_process(false)
	add_child(chi_yu)
	var jing_yu_qian := ZhangBen.jing_yan
	chi_yu.global_position = _wan.global_position
	chi_yu.jie_suan_peng_zhuang()
	var chi_dao: bool = ZhangBen.jing_yan - jing_yu_qian == 9 and chi_yu.yi_jie_suan
	chi_yu.jie_suan_peng_zhuang()  # 第二次：不再结算
	chi_dao = chi_dao and ZhangBen.jing_yan - jing_yu_qian == 9
	_dui(chi_dao, "C6c：吃到 = 经验 ×3（9），一次结算后不再重复给")
	# 被撞：掉 5% 上限，同样只结算一次（上限按当级动态对账）
	var chao_shang_xian := ZhangBen.ti_xing_shang_xian()
	ZhangBen.dang_qian_ti_xing = chao_shang_xian
	var zhuang_yu: Node2D = XIAO_YU.new()
	zhuang_yu.mu_biao = _wan
	zhuang_yu.fang_xiang = Vector2.RIGHT
	zhuang_yu.set_process(false)
	add_child(zhuang_yu)
	zhuang_yu.global_position = _wan.global_position + Vector2(_wan.ti_chang() * 0.7, 0.0)
	zhuang_yu.jie_suan_peng_zhuang()
	var zhuang_dao: bool = is_equal_approx(ZhangBen.dang_qian_ti_xing, chao_shang_xian * 0.95)
	zhuang_yu.jie_suan_peng_zhuang()
	zhuang_dao = zhuang_dao and is_equal_approx(ZhangBen.dang_qian_ti_xing, chao_shang_xian * 0.95)
	_dui(zhuang_dao, "C6d：被撞掉 5%% 上限（%.0f → %.2f），一次结算"
			% [chao_shang_xian, ZhangBen.dang_qian_ti_xing])
	tiao.jie_shu_shi_jian()
	await get_tree().process_frame
	_dui(tiao._yu_chao == null, "C6e：潮头过去控制器离场（剩余小鱼随节点清掉）")
	# C7 迁徙大军（关控制器自动推进：手动喂时间放波；真鱼关 AI 直线横穿、无伤害、可追着吃）
	var qian_pei: Dictionary = TIAO_BEN.SHI_JIAN_MING[&"qian_xi_da_jun"]
	_dui(qian_pei["ming"] == "迁徙大军" and is_equal_approx(float(qian_pei["miao"]), 35.0),
			"C7：迁徙大军登记齐全（显示名 + 35 秒时长口径）")
	_dui(tiao.chu_fa(&"qian_xi_da_jun") and tiao._qian_xi != null
			and _zhu.zui_hou_heng_fu.contains("迁徙大军"),
			"C7b：迁徙大军点名触发、控制器生成、横幅含「迁徙大军」")
	tiao._qian_xi.set_process(false)
	tiao._qian_xi.rng.seed = 20261207
	tiao._qian_xi.jie_suan_yi_zhen(0.5)  # 手动喂半秒：放出一波（间隔 10 秒，首波起手即放）
	var qian_shu := 0
	var su_du_he_fa := true
	var san_kai_he_fa := true
	var ce_yu: YuNpc = null
	for zi in tiao._qian_xi.get_children():
		if zi is YuNpc:
			qian_shu += 1
			if zi.sudu < 160.0 or zi.sudu > 260.0:
				su_du_he_fa = false
			if absf(zi.global_position.y - _wan.global_position.y) > 450.0:
				san_kai_he_fa = false
			if ce_yu == null:
				ce_yu = zi
	_dui(qian_shu >= 4 and qian_shu <= 6,
			"C7c：喂半秒放出一波（每波 4~5 条真鱼，实测 %d 条）" % qian_shu)
	_dui(su_du_he_fa, "C7d：鱼速全部落在 160~260（远慢于鱼潮 460~580，追得上）")
	_dui(san_kai_he_fa, "C7e：入潮 y 在玩家 ±450 内散开")
	# 侧向纪律：cong_zuo 定入场侧与朝向；玩家挪走后直线巡游不改航（不追玩家）
	var ce_zuo: bool = tiao._qian_xi.cong_zuo
	var ce_ru_xiao: bool = is_equal_approx(ce_yu.global_position.x,
			_wan.global_position.x - 900.0) if ce_zuo \
			else is_equal_approx(ce_yu.global_position.x, _wan.global_position.x + 900.0)
	_dui(ce_ru_xiao and is_equal_approx(ce_yu.fangxiang, 1.0 if ce_zuo else -1.0),
			"C7f：鱼从一侧入场（玩家水平 ±900px）且朝向对侧（cong_zuo 定侧）")
	var x0: float = ce_yu.global_position.x
	var y0: float = ce_yu.global_position.y
	var wan_yuan: Vector2 = _wan.global_position
	_wan.global_position += Vector2(1500.0, 800.0)  # 玩家挪走：迁徙鱼也不改航线
	for i in 5:
		ce_yu._you_dang(0.4)  # 手动喂直线巡游（测试夹具惯用喂拍口）
	var bu_zhui: bool = (ce_yu.global_position.x - x0) * (1.0 if ce_zuo else -1.0) > 0.0 \
			and is_equal_approx(ce_yu.global_position.y, y0) \
			and ce_yu.zhuang_tai == YuNpc.ZhuangTai.YOU_DANG and ce_yu._mu_biao == null
	_wan.global_position = wan_yuan
	_dui(bu_zhui, "C7g：直线横穿不追玩家——玩家挪走后 x 仍单调朝对侧、y 不变、非追击态")
	# 全程总量：继续喂 30 秒（第 21/41/61 拍放出波 2/3/4，共 4 波），累计条数落 12~20 区间
	for i in 60:
		tiao._qian_xi.jie_suan_yi_zhen(0.5)
	var zong_shu := 0
	for zi in tiao._qian_xi.get_children():
		if zi is YuNpc:
			zong_shu += 1
	_dui(zong_shu >= 12 and zong_shu <= 20,
			"C7h：全程 4 波累计 %d 条，落在策划 12~20 区间（每波 4~5 × 4 波）" % zong_shu)
	# 真鱼口径：核心巡游鱼（非首领）、无攻击欲望、关 AI 直线巡游、托管标记防出生即回收
	_dui(ce_yu.yu_zhong == QIAN_XI_YU_ZHONG and not ce_yu.shi_boss
			and not ce_yu.gong_ji_yu_wang and not ce_yu.ai_kai_qi
			and ce_yu.you_yu_qun_guan_li,
			"C7i：真鱼口径——核心巡游鱼非首领、无攻击欲望、关 AI 巡游、托管防出屏回收")
	# 捕食结算：真鱼走正常规则——先咬小（体型扣减）再吃掉（bei_chi 统一入口记 fenzhi 经验）
	var jing_qian := ZhangBen.jing_yan
	var ti_qian: float = ce_yu.tixing
	ce_yu.shou_dao_yao_ji(1.5, _wan, "zui")  # 玩家咬一口：体型变小（正常咬击通道）
	var yao_dao: bool = ce_yu.tixing < ti_qian
	ce_yu.bei_chi(true, _wan)  # 被吃：统一入口记 fenzhi 经验 + 自毁
	var qian_chi_dao: bool = yao_dao and ZhangBen.jing_yan - jing_qian == int(QIAN_XI_YU_ZHONG.fenzhi) \
			and ce_yu.si_le
	ce_yu.bei_chi(true, _wan)  # 第二次：已 si_le 不再结算
	qian_chi_dao = qian_chi_dao and ZhangBen.jing_yan - jing_qian == int(QIAN_XI_YU_ZHONG.fenzhi)
	_dui(qian_chi_dao, "C7j：咬一口掉体型、吃掉走 bei_chi 记 fenzhi 经验（%d），一次结算不再重复给"
			% int(QIAN_XI_YU_ZHONG.fenzhi))
	# 无伤害：迁徙鱼永不咬人——AI 已关（咬击路径不可达），活鱼按真实出生距离放开推进跑真实帧。
	# 测试玩家体型 100：嘴圈/吸附圈碰撞体巨大，罩住 ±900 出生带（真实帧里会整吞鱼群）——
	# 借 yu.gd 内置测试豁免口关掉两圈侦测（_chi_zui_bian 遇关侦测直返），只验「鱼自身不咬人」。
	var mo_yu: YuNpc = null
	for zi in tiao._qian_xi.get_children():
		if zi is YuNpc and zi != ce_yu:
			mo_yu = zi
			break
	for zi in tiao._qian_xi.get_children():
		zi.set_process(zi == mo_yu)  # 只放开 mo_yu：其余鱼全部冻结
	_wan.zui_qu.monitoring = false  # 关嘴圈整吞（测试豁免口，收口段跑完再恢复）
	_wan.chi_qu.monitoring = false  # 关吸附圈标记（鱼不被吸向玩家，航线保持直线）
	var mo_xue := ZhangBen.dang_qian_ti_xing
	for i in 12:
		await get_tree().physics_frame
	var wu_shang: bool = is_instance_valid(mo_yu) \
			and is_equal_approx(ZhangBen.dang_qian_ti_xing, mo_xue) \
			and mo_yu._mu_biao == null and mo_yu.zhuang_tai == YuNpc.ZhuangTai.YOU_DANG \
			and not mo_yu.gong_ji_yu_wang and not mo_yu.ai_kai_qi
	mo_yu.set_process(false)
	_dui(wu_shang, "C7k：迁徙大军【无伤害】——活鱼放开推进不索敌不咬人，玩家不掉血")
	# 收口：35 秒潮头到点控制器自毁、剩余鱼随节点离场；调度收口清引用（嘴圈仍关着，防夹带吞鱼）
	var shou_kong: Node2D = tiao._qian_xi
	var shou_yu: YuNpc = null
	for zi in tiao._qian_xi.get_children():
		if zi is YuNpc:
			shou_yu = zi
			break
	var shou_yu_xuan_dao := shou_yu != null  # 释放前先记录：释放后引用与 null 相等（Godot 4），事后判不了
	tiao._qian_xi._sheng_yu = 0.01
	tiao._qian_xi.jie_suan_yi_zhen(0.02)  # 潮头到点：queue_free
	await get_tree().process_frame
	_dui(shou_yu_xuan_dao and not is_instance_valid(shou_kong)
			and not is_instance_valid(shou_yu),
			"C7l：35 秒潮头到点控制器自毁，剩余鱼随节点一起离场（is_instance_valid=false）")
	tiao.jie_shu_shi_jian()
	_dui(tiao._qian_xi == null and tiao.zhuang_tai == tiao.ZhuangTai.KONG_XIAN,
			"C7m：调度收口清死引用（_qian_xi 归空、状态回空闲）")
	_wan.zui_qu.monitoring = true  # 恢复嘴圈/吸附圈侦测（D 组与后续不受 fixture 干扰）
	_wan.chi_qu.monitoring = true

	# ================= D：还原纪律 =================
	var hai_yuan := _qun.shi_jian_mi_du_bei == 1.0 and _wan.shi_jian_su_du_bei == 1.0 \
			and _wan.shi_jian_jing_yan_bei == 1.0
	for ming in TIAO_BEN.SHI_JIAN_CHOU:
		if tiao.zhuang_tai != tiao.ZhuangTai.KONG_XIAN:
			tiao.jie_shu_shi_jian()
		tiao.chu_fa(ming)
		if tiao._wu_ran_qu != null:
			tiao._wu_ran_qu.set_process(false)
		if tiao._yu_chao != null:
			tiao._yu_chao.set_process(false)
		if tiao._qian_xi != null:
			tiao._qian_xi.set_process(false)
		if tiao._lie_sha_yu != null:
			tiao._lie_sha_yu.ai_kai_qi = false
		tiao.jie_shu_shi_jian()
	hai_yuan = hai_yuan and _qun.shi_jian_mi_du_bei == 1.0 and _wan.shi_jian_su_du_bei == 1.0 \
			and _wan.shi_jian_jing_yan_bei == 1.0 and tiao._bao_xiang == null \
			and tiao._lie_sha_yu == null and tiao._wu_ran_qu == null and tiao._yu_chao == null \
			and tiao._qian_xi == null
	_dui(hai_yuan, "D1：七事件全过一遍后所有标记回 1.0、实体全清")
	tiao.queue_free()
	await get_tree().process_frame
	_dui(_qun.shi_jian_mi_du_bei == 1.0 and _wan.shi_jian_su_du_bei == 1.0
			and _wan.shi_jian_jing_yan_bei == 1.0,
			"D2：调度器退场兜底还原（场景重开不泄漏倍率到下一局）")
	_qun.free()  # 不进树的数值载体：测完即焚，防 ObjectDB 泄漏报警

	# ================= E：源码钉死 =================
	var yu_wen := _du_wen_jian("res://scripts/yu.gd")
	var qun_wen := _du_wen_jian("res://scripts/yu_qun.gd")
	var zhu_wen := _du_wen_jian("res://scripts/main.gd")
	var chuang_wen := _du_wen_jian("res://scripts/neng_li_dan_chuang.gd")
	var dan_chuang_yang: Node = DAN_CHUANG.new()  # 不进树：只验脚本方法存在
	var yao_wen := _du_wen_jian("res://scripts/yu_yao_ji_ku.gd")
	_dui(yu_wen.contains("ZhangBen.jia_jing_yan(shi_jian_jing_yan(int(dang_qian[\"fen\"]),")
			and yu_wen.contains("float(dang_qian.get(\"kai_ju_bei\", 0.0))")
			and yao_wen.contains("ZhangBen.jia_jing_yan(shi_jian_jing_yan(")
			and yao_wen.contains("ZhangBen.jia_jing_yan(shi_jian_jing_yan(zheng))"),
			"E1：消化/吃食/咬伤三条经验入口全走事件倍率出口（批次 72 消化线带吞下锁存倍率；批次85 吃食/咬伤实现搬 yu_yao_ji_ku.gd）")
	_dui(yu_wen.contains("mu_biao_su_du *= shi_jian_su_du_bei")
			and yu_wen.contains("var shi_jian_su_du_bei := 1.0")
			and yu_wen.contains("var shi_jian_jing_yan_bei := 1.0"),
			"E2：yu.gd 移速倍率进速度结算 + 两枚事件标记带 1.0 默认值")
	_dui(qun_wen.contains("int(WU_XIAN_SHI_TI_SHANG_XIAN * shi_jian_mi_du_bei)")
			and qun_wen.contains("/ shi_jian_mi_du_bei / MeiRiTiaoZhan.mi_du_bei())")
			and qun_wen.contains("* shi_jian_mi_du_bei\n\t\t\t* MeiRiTiaoZhan.mi_du_bei())))"),
			"E3：yu_qun.gd 三处密度挂点（无限世界实体帽 / 刷新间隔 / 同屏上限；批次46 挑战倍率并联且普通局恒 1.0）")
	_dui(zhu_wen.contains("sui_ji_shi_jian.gd") and zhu_wen.contains("yu_qun_guan = yu_qun")
			and zhu_wen.contains("zhu_chang = self"),
			"E4：main.gd _ready 装配调度器（玩家/鱼群/主场景三注入）")
	_dui(chuang_wen.contains("func mian_fei_san_xuan_yi")
			and dan_chuang_yang.has_method("mian_fei_san_xuan_yi"),
			"E5：3 选 1 弹窗开免费口（宝箱档 2 / 猎杀奖励刷新次数共用）")
	dan_chuang_yang.free()  # 不进树的脚本样张：验完即焚，防 ObjectDB 泄漏报警


func _ce_bao_xiang() -> bool:
	# 宝箱三档：0 大量经验（连升 1 级 + 本级满额）/ 1 回满血 / 2 免费三选一（无弹窗场景静默）
	var quan_bu := true
	# 档 0：经验
	var x0: Node2D = BAO_XIANG.new()
	x0.qiang_zhi_dang = 0
	x0.position = Vector2(2600.0, 400.0)
	add_child(x0)
	var deng_qian := ZhangBen.deng_ji
	var yuzhi_qian := ZhangBen.dangqian_yuzhi()
	for i in 2:
		x0.shou_dao_yao_ji(1.0, null, "shen")
	quan_bu = quan_bu and x0.yi_yao_kou == 2 and not x0.yi_kai  # 咬 2 口还没开
	x0.shou_dao_yao_ji(1.0, null, "shen")
	quan_bu = quan_bu and x0.yi_kai and ZhangBen.deng_ji == deng_qian + 1 \
			and ZhangBen.jing_yan == yuzhi_qian
	x0.queue_free()
	# 档 1：回满血（上限随等级走：升级后断言按当级上限对账）
	var x1: Node2D = BAO_XIANG.new()
	x1.qiang_zhi_dang = 1
	x1.position = Vector2(3000.0, 400.0)
	add_child(x1)
	ZhangBen.dang_qian_ti_xing = 40.0
	for i in 3:
		x1.shou_dao_yao_ji(1.0, null, "shen")
	quan_bu = quan_bu and x1.yi_kai \
			and is_equal_approx(ZhangBen.dang_qian_ti_xing, ZhangBen.ti_xing_shang_xian())
	x1.queue_free()
	# 档 2：免费三选一（测试场景没有弹窗：静默跳过不炸）
	var x2: Node2D = BAO_XIANG.new()
	x2.qiang_zhi_dang = 2
	x2.position = Vector2(3400.0, 400.0)
	add_child(x2)
	for i in 3:
		x2.shou_dao_yao_ji(1.0, null, "shen")
	quan_bu = quan_bu and x2.yi_kai
	x2.queue_free()
	# 咬击契约：qu_dian / shou_dao_yao_ji 齐备，咬点即本体
	var x3: Node2D = BAO_XIANG.new()
	x3.position = Vector2(3800.0, 400.0)
	add_child(x3)
	quan_bu = quan_bu and x3.has_method("qu_dian") and x3.has_method("shou_dao_yao_ji") \
			and x3.qu_dian("zui") == x3.global_position
	x3.queue_free()
	await get_tree().process_frame
	return quan_bu


func _du_wen_jian(lu: String) -> String:
	# 源码钉死用：直接读脚本全文（测试跑在工程里，res:// 可读）
	return FileAccess.get_file_as_string(lu)
