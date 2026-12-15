extends Node2D
# 批次 71/72（2026-12-07）需求落地包测试（场景模式，需求稿批准后的功能包 4 项 + 门禁）
#   G 需求2：NPC 刷鱼出生带外移——无限世界普通刷新 80% 走随机方向环带 [2200,4400]（屏对角×1.5~3）、
#     20% 近带（视口外 120~240px）补密度；落点距离分布断言；鱼潮 ±900 口径源码钉死不动
#   H 需求3：隐藏主动技增强（C 组合）——范围统一乘数 ×1.5（常量区间断言）、tres 数值上调
#     （单跳 0.20/压强 0.6/海啸 0.5+300px/时停 4s/陨星 8 颗）、五主动技 ↔ 玩家自产特效接线源码钉死、
#     VfxImpact 新增 da_ji=3「落大招」档（幅度 ×1.5、时长 +0.1s）、0.2s 慢动作开/收+互斥（时停闸门/
#     专属技慢放让位）、音效三段复用现有音源（无新音频）
#   I 需求5：任务目标屏幕边缘追踪箭头——目标在场才显示、方向角度正确、距离数值随位置变化、
#     目标撤回隐藏、多活跃任务取最近一枚
#   J 需求6：开局 1 分钟隐藏发育 buff——0~60s 吃鱼经验 ×1.5 无提示；按吞下时刻锁倍率
#     （59s 吞下 + 3s 消化结算仍 ×1.5）；70s 恢复 ×1.0；咬伤线实时口径天然正确
# 运行：Godot --headless --path . res://tests/ce_pi_ci71_chang_jing.tscn --quit-after 1200
# 纪律：禁用裸 assert()；不入树节点 quit 前 free()；测试打印不含「ERROR」字样

const YU_CHANGJING := preload("res://scenes/Yu.tscn")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const CHENG_YU := preload("res://data/yuzhong/cheng_yu.tres")
const YU_QUN_JIAO_BEN := preload("res://scripts/yu_qun.gd")
const YING_YANG := preload("res://scripts/ying_yang.gd")  # 与 yu.gd 同口径：营养修正纯逻辑层

var passed := 0
var failed := 0
var yu: Node2D = null            # 测试根即 current_scene：追踪箭头经 _zhao_wan_jia 读本属性（需求5 夹具）
var _man_fang_zhong := false     # 需求3 夹具：模拟 Main 专属技慢放标志（互斥判定沿树读属性）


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


func _pao() -> void:
	_ce_xu_qiu_2_shua_yu_huan_dai()
	_ce_xu_qiu_3_yin_cang_zhu_dong()
	_ce_xu_qiu_5_zhui_zong_jian_tou()
	_ce_xu_qiu_6_kai_ju_buff()


# ================= G：需求2 刷鱼出生带外移 =================

func _ce_xu_qiu_2_shua_yu_huan_dai() -> void:
	print("G：需求2 NPC 刷鱼出生带外移")
	# G1 批次 89：带宽改屏幕对角动态口径——环带 [对角×2.0, 对角×3.0]（用户拍板「刷鱼距离=2 倍屏幕」）、
	# 近带概率 20% 保留（近带同样外移到对角×1.2~1.5）
	_dui(YuQun.SHUA_XIN_JIN_DAI_GAI_LV - 0.2 < 0.001,
			"G1：近带概率 20% 常量保留；环带/近带距离改屏幕对角动态口径（源码内联）")
	var yq_wen := FileAccess.get_file_as_string("res://scripts/yu_qun.gd")
	_dui(yq_wen.contains("dui_jiao * 2.0") and yq_wen.contains("dui_jiao * 3.0"),
			"G1b：刷鱼环带 = 视口对角 ×2.0~×3.0（批次 89 用户拍板刷新距离=2 倍屏幕）")
	# G3 鱼潮/迁徙 ±900 口径不受影响（源码钉死：shi_jian_yu_chao.gd 仍按 ±900 入场）
	var chao_yuan := FileAccess.get_file_as_string("res://scripts/shi_jian_yu_chao.gd")
	_dui(chao_yuan.contains("900.0"), "G3：鱼潮 ±900px 口径源码未动（不受需求2 影响）")
	# G4 落点距离分布：200 次抽样，环带 [2200,4400] ≥72%、近带 12%~30%（0.2 概率 200 样本的 2.8σ 容差）
	ZhangBen.chong_zhi()
	var wan := Node2D.new()
	add_child(wan)
	var qun: YuQun = YU_QUN_JIAO_BEN.new()
	var ds := Timer.new()
	ds.name = "Dingshi"
	qun.add_child(ds)
	for _j in 9:
		qun._fang_jian_yu_qun.append([])  # 夹具补九宫记录区（生产走 _ready 建齐；.new() 不跑 _ready）
	add_child(qun)
	qun._wu_xian = true
	qun._wu_xian_wan_jia = wan
	var luo_dian: Array[Vector2] = []
	qun.child_entered_tree.connect(func(xiao: Node) -> void:
		if xiao is Node2D and xiao.name != "Dingshi":
			luo_dian.append((xiao as Node2D).position))
	var chou_yang := 200
	for _i in chou_yang:
		qun._sheng_yu_dan(CHENG_YU)
		for xiao in qun.get_children():
			if xiao is YuNpc:
				xiao.free()  # 同步释放复位实体计数，保证 200 次全走生成路径
	var huan := 0
	var jin := 0
	for luo in luo_dian:
		var ju := luo.distance_to(wan.global_position)
		if ju >= YuQun.SHUA_XIN_HUAN_JIN and ju <= YuQun.SHUA_XIN_HUAN_YUAN:
			huan += 1
		else:
			jin += 1
	_dui(luo_dian.size() == chou_yang, "G4：200 次抽样全部成功生成（%d 条）" % luo_dian.size())
	_dui(float(huan) / float(chou_yang) >= 0.72,
			"G5：环带 [2200,4400] 落点占比 %.2f ≥ 0.72（设计 0.8±2.8σ）" % [float(huan) / float(chou_yang)])
	var jin_bi := float(jin) / float(chou_yang)
	_dui(jin_bi >= 0.12 and jin_bi <= 0.30, "G6：近带落点占比 %.2f ∈ [0.12, 0.30]（设计 0.2±2.8σ）" % jin_bi)
	var jin_he_fa := true
	var shi: Rect2 = qun._shi_jiao_fan_wei()
	for luo in luo_dian:
		var ju := luo.distance_to(wan.global_position)
		if ju >= YuQun.SHUA_XIN_HUAN_JIN:
			continue
		# 近带合法性：左右两侧、视口外 120~240px、y 在视口纵向内
		var zai_zuo := luo.x >= shi.position.x - YuQun.SHUA_XIN_JIN_DAI_YUAN - 1.0 \
				and luo.x <= shi.position.x - YuQun.SHUA_XIN_JIN_DAI_JIN + 1.0
		var zai_you := luo.x >= shi.end.x + YuQun.SHUA_XIN_JIN_DAI_JIN - 1.0 \
				and luo.x <= shi.end.x + YuQun.SHUA_XIN_JIN_DAI_YUAN + 1.0
		if not (zai_zuo or zai_you) or luo.y < shi.position.y or luo.y > shi.end.y:
			jin_he_fa = false
	_dui(jin_he_fa, "G7：近带落点全部落在左右视口外 120~240px 合法带内")
	qun.free()
	wan.free()


# ================= H：需求3 隐藏主动技增强 =================

func _ce_xu_qiu_3_yin_cang_zhu_dong() -> void:
	print("H：需求3 隐藏主动技增强（数值+特效+打击感+慢动作+音效）")
	# H1 范围乘数：×1.5~2 区间（A 数值口径，取 ×1.5 档）
	_dui(YinCangJiKu.YIN_CANG_FAN_WEI_BEI >= 1.5 and YinCangJiKu.YIN_CANG_FAN_WEI_BEI <= 2.0,
			"H1：范围乘数 YIN_CANG_FAN_WEI_BEI=%.1f ∈ [1.5, 2.0]" % YinCangJiKu.YIN_CANG_FAN_WEI_BEI)
	var fang := YinCangJiKu.SHI_YE_BAN_JING * YinCangJiKu.YIN_CANG_FAN_WEI_BEI
	_dui(fang >= 1350.0 and fang <= 1800.0, "H2：万鱼朝宗收编视野 %d ∈ [1350, 1800]" % int(fang))
	# H3 tres 数值上调（×1.5~2 档取下限）
	var qi_dian: NengLi = load("res://data/nengli/qi_dian_tan_suo.tres")
	var ya_qiang: NengLi = load("res://data/nengli/shen_hai_ya_qiang.tres")
	var hai_xiao: NengLi = load("res://data/nengli/yun_xing_hai_xiao.tres")
	var shi_zhi: NengLi = load("res://data/nengli/shi_zhi_hui_you.tres")
	_dui(absf(qi_dian.shu_zhi - 0.2) < 0.001, "H3：奇点坍缩单跳 ×0.15 → ×0.20")
	_dui(absf(ya_qiang.shu_zhi - 0.6) < 0.001, "H4：深海压强全屏 ×0.5 → ×0.6")
	_dui(hai_xiao.ban_jing == 300.0 and absf(hai_xiao.fu_shu_zhi - 0.5) < 0.001,
			"H5：陨星砸中 200 → 300px、海啸波 ×0.4 → ×0.5")
	_dui(shi_zhi.chi_xu == 4.0, "H6：时之洄游时停 3 → 4 秒")
	_dui(YinCangJiKu.YUN_XING_SHU == 8, "H7：陨星颗数 6 → 8")
	# H8 五主动技 ↔ 玩家自产特效接线表（源码钉死：施放对应技能播对应特效）
	var te_xiao: Dictionary = YinCangJiKu.DA_ZHAO_TE_XIAO
	_dui(te_xiao.get(&"qi_dian_tan_suo", &"") == &"tx_hei_dong_xi_ji"
			and te_xiao.get(&"wan_yu_chao_zong", &"") == &"tx_yun_xing_wei_yan"
			and te_xiao.get(&"shi_zhi_hui_you", &"") == &"tx_shou_bian_guang_huan"
			and te_xiao.get(&"shen_hai_ya_qiang", &"") == &"tx_hai_xiao_pao_mo"
			and te_xiao.get(&"yun_xing_hai_xiao", &"") == &"jn_da_zhao_chong_ji_bo"
			and te_xiao.size() == 5,
			"H8：五主动技特效接线表 5/5（黑洞/尾焰/光环/泡沫/冲击波）")
	var ji_yuan := FileAccess.get_file_as_string("res://scripts/yin_cang_ji_ku.gd")
	_dui(ji_yuan.count("_da_zhao_jie_ru(yu, &\"") >= 4
			and ji_yuan.contains("jn_da_zhao_chong_ji_bo"),
			"H9：四技起手 + 海啸落点均接玩家自产特效（源码钉死）")
	# H10 打击感：da_ji=3「落大招」档（顿帧 ×1.5=6 帧、微震幅度 ×1.5=9px、时长 +0.1s=0.3s）
	_dui(VfxImpact.DENG_JI.has(3)
			and int(VfxImpact.DENG_JI[3]["zhen"]) == 6
			and float(VfxImpact.DENG_JI[3]["zhen_fu"]) == 9.0
			and float(VfxImpact.DENG_JI[3]["zhen_shi"]) == 0.3,
			"H10：DENG_JI[3] = 6 帧 / 9px / 0.3s（×1.5 + +0.1s 口径）")
	var jia: Node2D = Node2D.new()
	add_child(jia)
	VfxImpact.da_ji(jia, 3, Vector2.RIGHT, &"ce_pi_ci71")
	_dui(VfxImpact.dun_zhen_sheng_yu == 6, "H11：da_ji(3) 运行链路走完——顿帧 6 帧生效")
	VfxImpact.dun_zhen_sheng_yu = 0  # 还原，别把顿帧带进后续断言
	# H12 慢动作：0.2s 开→墙钟收，流速 0.3→1.0（ignore_time_scale 真实秒恢复）
	Engine.time_scale = 1.0
	ZhangBen.jin_hua_dong_jie = false
	_man_fang_zhong = false
	YinCangJiKu._man_dong_qi_dong(jia)
	_dui(absf(Engine.time_scale - YinCangJiKu.DA_ZHAO_MAN_DONG_LIU_SU) < 0.001,
			"H12：大招起手慢动作开闸——time_scale=%.1f" % Engine.time_scale)
	await get_tree().create_timer(0.45, true, false, true).timeout  # 真实秒等待 > 0.2s
	_dui(absf(Engine.time_scale - 1.0) < 0.001,
			"H13：0.2s 后慢动作恢复——time_scale 回 1.0（ignore_time_scale 墙钟）")
	# H14 慢动作互斥：时停闸门（时之洄游/进化演出）进行中让位不叠
	Engine.time_scale = 1.0
	ZhangBen.jin_hua_dong_jie = true
	YinCangJiKu._man_dong_qi_dong(jia)
	_dui(absf(Engine.time_scale - 1.0) < 0.001,
			"H14：时停闸门中起手慢动作被拦——流速不叠压")
	ZhangBen.jin_hua_dong_jie = false
	# H15 专属技慢放互斥（Main._man_fang_zhong 让位）：夹具沿树向上读到该属性即让位
	_man_fang_zhong = true
	Engine.time_scale = 1.0
	YinCangJiKu._man_dong_qi_dong(jia)
	_dui(absf(Engine.time_scale - 1.0) < 0.001,
			"H15：专属技大招慢放（_man_fang_zhong）中起手慢动作让位")
	_man_fang_zhong = false
	# H16 音效三段：复用现有音源（jin_hua_qi / jin_hua_bao / sheng_na），无新音频
	var yin_yuan := FileAccess.get_file_as_string("res://scripts/yin_xiang.gd")
	_dui(yin_yuan.contains("jin_hua_qi") and yin_yuan.contains("jin_hua_bao")
			and yin_yuan.contains("sheng_na"),
			"H16：三段音源（蓄力 riser/爆发琶音钟/余韵声呐）均为现有音频")
	_dui(ji_yuan.contains("jin_hua_qi") and ji_yuan.contains("jin_hua_bao")
			and ji_yuan.contains("sheng_na") and ji_yuan.contains("create_timer(DA_ZHAO_MAN_DONG, true, false, true)"),
			"H17：三段音效排程 + ignore_time_scale 恢复（源码钉死）")
	jia.free()
	Engine.time_scale = 1.0


# ================= I：需求5 任务目标追踪箭头 =================

func _ce_xu_qiu_5_zhui_zong_jian_tou() -> void:
	print("I：需求5 任务目标屏幕边缘追踪箭头")
	var ban: CanvasLayer = get_node("/root/RenWuBan")
	ban.qi_yong = true
	ban.shi_dong = true  # 测试钩子：_process 不自动走表，geng_xin 手动喂帧
	# 夹具：一条带依赖的活跃任务 + 玩家（本场景 yu 属性）+ 目标实体
	var mo_ban := {}
	for mo in RenWuBan.MO_BAN_CHI:
		if String(mo.get("yi_lai", &"")) == "bao_xiang":
			mo_ban = mo
			break
	_dui(not mo_ban.is_empty(), "I0：任务模板池含宝箱依赖模板（yi_lai=bao_xiang）")
	if mo_ban.is_empty():
		ban.qi_yong = false
		return
	var ren: RefCounted = RenWuBan.RenWu.new()
	ren.mo_ban = mo_ban
	ren.mu_biao = 1
	ban.ren_wu_zu = [ren]
	var wan_jia := Node2D.new()
	add_child(wan_jia)
	yu = wan_jia  # _zhao_wan_jia 读 current_scene.yu
	var mu_biao := Node2D.new()
	add_child(mu_biao)
	mu_biao.global_position = Vector2(1200.0, -2400.0)
	ban.zai_chang_bian(&"bao_xiang", true, mu_biao)
	_dui(ban.zai_chang_jie_dian.get(&"bao_xiang") == mu_biao,
			"I1：放行携带实体引用 → zai_chang_jie_dian 登记")
	ban.geng_xin(0.016)  # 喂一帧
	var chao: Vector2 = mu_biao.global_position - wan_jia.global_position
	_dui(ban._zhi_jian.visible and ban._zhi_jian_ju.visible,
			"I2：目标在场 → 箭头+距离小字显示")
	_dui(absf(ban._zhi_jian.rotation - chao.angle()) < 0.001,
			"I3：箭头指向目标方向（rotation = chao.angle()）")
	var qi_wang_ju := int(round(chao.length() / RenWuBan.ZHI_JIAN_JU_LI_BI))
	_dui(ban._zhi_jian_ju.text == "%dm" % qi_wang_ju,
			"I4：距离数值 = px/10 换算（%s）" % ban._zhi_jian_ju.text)
	# I5 贴边定位：箭头位置落在屏幕边距带上
	var shi_kou := get_viewport().get_visible_rect().size
	var wei: Vector2 = ban._zhi_jian.position
	var tie_bian := wei.x <= RenWuBan.ZHI_JIAN_BIAN_JU + 1.0 or wei.x >= shi_kou.x - RenWuBan.ZHI_JIAN_BIAN_JU - 1.0 \
			or wei.y <= RenWuBan.ZHI_JIAN_BIAN_JU + 1.0 or wei.y >= shi_kou.y - RenWuBan.ZHI_JIAN_BIAN_JU - 1.0
	_dui(tie_bian, "I5：箭头贴屏幕边缘（52px 边距带）")
	# I6 目标移动 → 距离数值随位置变化
	mu_biao.global_position = Vector2(300.0, -600.0)
	ban.geng_xin(0.016)
	_dui(ban._zhi_jian_ju.text != "%dm" % qi_wang_ju, "I6：目标移动后距离数值随位置变化（%s）" % ban._zhi_jian_ju.text)
	# I7 多活跃任务取最近一枚：远处的乌贼任务 vs 近处的宝箱任务
	var mu_biao_yuan := Node2D.new()
	add_child(mu_biao_yuan)
	mu_biao_yuan.global_position = Vector2(6000.0, 6000.0)
	var ren2: RefCounted = RenWuBan.RenWu.new()
	ren2.mo_ban = {"id": &"ce_pi_ci71_wu_zei", "ming": "测试乌贼", "yi_lai": &"wu_zei"}
	ren2.mu_biao = 1
	ban.ren_wu_zu = [ren, ren2]
	ban.zai_chang_jie_dian[&"wu_zei"] = mu_biao_yuan
	_dui(ban._zui_jin_yi_lai_jian(wan_jia) == &"bao_xiang",
			"I7：多活跃依赖任务 → 取最近一枚（近的宝箱胜过远的乌贼）")
	# I8 目标撤回 → 两表擦除 + 箭头隐藏（先清掉 I7 的多任务夹具，只留宝箱任务验证本断言）
	ban.ren_wu_zu = [ren]
	ban.zai_chang_jie_dian.erase(&"wu_zei")
	ban.zai_chang_bian(&"bao_xiang", false)
	_dui(not ban.zai_chang.has(&"bao_xiang") and not ban.zai_chang_jie_dian.has(&"bao_xiang"),
			"I8：撤回 → zai_chang / zai_chang_jie_dian 双表擦除")
	ban.geng_xin(0.016)
	_dui(not ban._zhi_jian.visible and not ban._zhi_jian_ju.visible,
			"I9：目标离场 → 箭头与距离小字隐藏")
	# I10 实体失效防御：引用残留但节点已 free → 不追踪不炸
	ban.zai_chang_bian(&"bao_xiang", true, mu_biao)
	mu_biao.free()
	ban.geng_xin(0.016)
	_dui(not ban._zhi_jian.visible, "I10：实体引用失效（free 后）→ 箭头安全隐藏不炸")
	# 还原
	ban.ren_wu_zu.clear()
	ban.zai_chang.clear()
	ban.zai_chang_jie_dian.clear()
	ban.qi_yong = false
	ban.shi_dong = false
	wan_jia.free()
	mu_biao_yuan.free()
	yu = null


# ================= J：需求6 开局隐藏发育 buff =================

func _ce_xu_qiu_6_kai_ju_buff() -> void:
	print("J：需求6 开局 1 分钟隐藏发育 buff（吞下锁倍率）")
	_dui(Yu.KAI_JU_YIN_CANG_JIA_CHENG == 1.5 and Yu.KAI_JU_JIA_CHENG_MIAO == 60.0,
			"J1：常量钉死——倍率 1.5、窗口 60s")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 30  # 抬升级线：断言纯经验增量，不被升级扣减干扰
	ZhangBen.jing_yan = 0
	var yu_wan: Yu = YU_CHANGJING.instantiate()
	add_child(yu_wan)
	var fish: YuNpc = YU_NPC_CHANGJING.instantiate()
	fish.yu_zhong = CHENG_YU
	add_child(fish)
	# 入槽基准与 _chi_diao 同口径：基础分经营养修正后进消化槽
	var fen_shi_ji: int = YING_YANG.jing_yan_cheng_shu(fish.yu_zhong.fenzhi, fish.ying_yang_zhi)
	# J2 30s 吞鱼：基础 ×1.5
	ZhangBen.ju_nei_shi_jian = 30.0
	yu_wan._chi_diao(fish)
	_dui(yu_wan._xiao_hua.size() == 1 and absf(float(yu_wan._xiao_hua[0].get("kai_ju_bei", 0.0)) - 1.5) < 0.001,
			"J2：30s 吞下 → 消化槽锁存倍率 ×1.5")
	yu_wan._zou_xiao_hua(3.1)  # 一次喂过消化时长（3s）→ 结算
	_dui(ZhangBen.jing_yan == int(round(float(fen_shi_ji) * 1.5)),
			"J3：30s 吞鱼经验 = 基础 %d × 1.5 = %d（实得 %d）" % [fen_shi_ji, int(round(float(fen_shi_ji) * 1.5)), ZhangBen.jing_yan])
	# J4 59s 吞下 + 3s 消化结算（结算钟已过 60s）仍吃 ×1.5（吞下时刻锁倍率口径）
	ZhangBen.jing_yan = 0
	ZhangBen.ju_nei_shi_jian = 59.0
	var fish2: YuNpc = YU_NPC_CHANGJING.instantiate()
	fish2.yu_zhong = CHENG_YU
	add_child(fish2)
	yu_wan._chi_diao(fish2)
	ZhangBen.ju_nei_shi_jian = 62.0  # 消化 3s 期间过了 60s 边缘
	yu_wan._zou_xiao_hua(3.1)
	_dui(ZhangBen.jing_yan == int(round(float(fen_shi_ji) * 1.5)),
			"J5：59s 吞下 + 3s 结算（钟已 62s）仍 ×1.5 = %d（锁倍率生效）" % ZhangBen.jing_yan)
	# J6 70s 吞鱼恢复 ×1.0
	ZhangBen.jing_yan = 0
	ZhangBen.ju_nei_shi_jian = 70.0
	var fish3: YuNpc = YU_NPC_CHANGJING.instantiate()
	fish3.yu_zhong = CHENG_YU
	add_child(fish3)
	yu_wan._chi_diao(fish3)
	yu_wan._zou_xiao_hua(3.1)
	_dui(ZhangBen.jing_yan == fen_shi_ji,
			"J7：70s 吞鱼经验 = 基础 %d（×1.0，窗口外不叠）" % ZhangBen.jing_yan)
	# J8 咬伤等实时线：缺省参数实时查钟——30s 内 ×1.5、62s ×1.0
	ZhangBen.ju_nei_shi_jian = 30.0
	_dui(yu_wan.shi_jian_jing_yan(100) == 150, "J8：实时口径 30s → ×1.5（100→150）")
	ZhangBen.ju_nei_shi_jian = 62.0
	_dui(yu_wan.shi_jian_jing_yan(100) == 100, "J9：实时口径 62s → ×1.0（100→100）")
	_dui(yu_wan.shi_jian_jing_yan(100, 1.5) == 150,
			"J10：显式锁存倍率在 62s 结算仍 ×1.5（消化槽口径不双乘不丢 buff）")
	ZhangBen.ju_nei_shi_jian = 0.0
	ZhangBen.jing_yan = 0
	fish.free()
	yu_wan.free()
