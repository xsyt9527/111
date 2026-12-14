extends Node2D
# 商店经济复盘测试（批次 53，2026-12-06；批次 55 扩品后同步更新锚点）
# 锁定珍珠产出常数与 19 件商品价格表不变式，防后续调参无意识破坏经济曲线：
#   A 商品表结构：19 件、id 唯一、字段齐全、非皮肤件价格逐级递增、基础价=0 级价
#   B 产出途径常数锚点：吃鱼/矿/任务板/连击/宝箱/猎杀/三 boss/成就/每日首通/海区矿加成
#   C 回本曲线不变式：首件门槛 ≤ 一局「一矿一任务」、最贵件 ≤ 2×首小时产出下限、
#     满级总价锚点 2286 ∈ [1000,2500]、首级价阶梯相邻比 ≤ 2.0（无断层）、步长 ≤ 2×基础价
#   D 嗅觉作用面口径：珍珠嗅觉只乘吃鱼/乌贼咬口，不进矿产量（复盘记录项；
#     批次 55 缺口补位改由「矿脉感应」承担，嗅觉本身不动）
#   E 批次 55 扩品口径：七件新品换算（矿感应/护盾/复活/双倍卡/连击钟/磁石/任务加急）
#     + 矿产量行为断言 + 新品价格区间抽查
# 复盘结论（批次 53）：零调参——首件 3~10 分钟解锁 ✓、最贵件 1~2 小时入手 ✓、
# 满级总盘 1490 ≈ 活跃 4~7 小时买空 ✓、无优先级断层 ✓；批次 55 扩品后总盘 2286 仍在
# 10 小时产出覆盖区间内；记录项见 docs/技能总表_2026-11-27.md。
# 运行：Godot --headless --path . res://tests/jing_ji_fu_pan_test.tscn --quit-after 900
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

const SHANG_DIAN := preload("res://scripts/shang_dian.gd")
const KUANG := preload("res://scripts/zhen_zhu_kuang.gd")
const LIAN_JI := preload("res://scripts/lian_ji.gd")  # 批次 55：连击窗口换算断言用
const WU_GUAN := preload("res://scripts/qu_yu_wu_guan.gd")

var passed := 0  # 通过计数
var failed := 0  # 失败计数


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _man_ji_zong_jia(shang_pin: Dictionary) -> int:
	# 从 0 级买满到封顶的总价（基础价 + 逐级步长累加）
	var he := 0
	for lv in int(shang_pin.zui_duo):
		he += int(shang_pin.ji_chu_jia) + int(shang_pin.bu_zhang) * lv
	return he


func _ready() -> void:
	# 存档走临时路径：价格表按全新档（0 级）核算，绝不读真实进度
	CunDang.lu_jing = "user://jing_ji_fu_pan_cun_dang.json"
	CunDang.zai_ru()
	CunDang.shang_dian_deng_ji.clear()
	_du_ce_shi()
	var hao := failed == 0
	print("Results: %d/%d 断言通过（批次53 商店经济复盘）" % [passed, passed + failed])
	# 尾巴清理：临时档删掉，测试不留脏存档
	if FileAccess.file_exists(CunDang.lu_jing):
		DirAccess.remove_absolute(CunDang.lu_jing)
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	# ============ A 商品表结构与价格递增 ============
	print("A 组：商品表结构与价格递增")
	_dui(SHANG_DIAN.SHANG_PIN.size() == 19, "商品共 19 件（批次 45 扩品 8 + 批次 55 扩品 7）")
	var id_ji := {}
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		id_ji[shang_pin.id] = true
	_dui(id_ji.size() == 19, "商品 id 全局唯一")
	var zi_duan_quan := true
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		if not shang_pin.has_all(["id", "ming", "miao", "mei_ji", "zui_duo", "ji_chu_jia", "bu_zhang"]):
			zi_duan_quan = false
	_dui(zi_duan_quan, "每件商品字段齐全（id/ming/miao/mei_ji/zui_duo/ji_chu_jia/bu_zhang）")
	var di_zeng_quan := true
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		if SHANG_DIAN.shi_pi_fu(shang_pin.id):
			if int(shang_pin.bu_zhang) != 0 or int(shang_pin.zui_duo) != 1:
				di_zeng_quan = false
		elif int(shang_pin.bu_zhang) < 1:
			di_zeng_quan = false
	_dui(di_zeng_quan, "非皮肤件步长 ≥1（每级严格递增）；皮肤件零步长单级买断")
	var ji_chu_yi_zhi := true
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		if SHANG_DIAN.jia_ge(shang_pin.id) != int(shang_pin.ji_chu_jia):
			ji_chu_yi_zhi = false
	_dui(ji_chu_yi_zhi, "0 级价格 = 基础价（jia_ge 纯函数与 SHANG_PIN 表一致）")

	# ============ B 产出途径常数锚点 ============
	print("B 组：产出途径常数锚点")
	_dui(is_equal_approx(ZhenZhu.CHI_YU_JI_CHU, 0.02), "吃鱼基础掉率 2%")
	_dui(is_equal_approx(ZhenZhu.JING_YING_JIA, 0.04), "精英鱼 +4%")
	_dui(is_equal_approx(ZhenZhu.DA_YU_JIA, 0.06), "大鱼 +6%")
	_dui(is_equal_approx(ZhenZhu.CHI_YU_FENG_DING, 0.50), "吃鱼单次掉率封顶 50%")
	_dui(is_equal_approx(ZhenZhu.WU_ZEI_YAO_GAI_LV, 0.05), "乌贼咬口掉率 5%")
	_dui(int(ZhenZhu.JING_SHA_DI_DIAO) == 15, "鲸鲨击杀必掉 15")
	_dui(int(ZhenZhu.WU_ZEI_DI_DIAO) == 12, "大王乌贼击杀必掉 12")
	_dui(int(ZhenZhu.LI_WEI_TAN_DI_DIAO) == 20, "深渊利维坦击杀必掉 20")
	_dui(int(ZhenZhu.LI_WEI_TAN_WU_SHANG_JIA) == 10, "利维坦无伤击杀额外 +10")
	_dui(int(ZhenZhu.BAO_XIANG_DI_DIAO) == 3, "沉船宝箱开箱必掉 3")
	_dui(int(ZhenZhu.LIE_SHA_DI_DIAO) == 5, "突发猎杀击杀必掉 5")
	_dui(is_equal_approx(float(KUANG.DI_XIAN), 3.0), "珍珠矿产量下限 3")
	_dui(is_equal_approx(float(KUANG.SHANG_XIAN), 8.0), "珍珠矿产量上限 8")
	_dui(int(KUANG.KOU_KAI_CAI) == 2, "矿咬 2 口破裂开采")
	_dui(is_equal_approx(float(KUANG.KUANG_LENGQUE), 45.0), "矿采空冷却 45 秒重生")
	_dui(WU_GUAN.MEI_QU_KUANG_FAN == Vector2i(1, 2), "祖海每区矿点 1~2 个（九区共 9~18 矿）")
	var ren_wu_jiang: Array = []
	for mo in RenWuBan.MO_BAN_CHI:
		ren_wu_jiang.append(int(mo.jiang_li))
	_dui(RenWuBan.MO_BAN_CHI.size() == 9, "任务板模板 9 种")
	_dui(ren_wu_jiang.min() == 3 and ren_wu_jiang.max() == 8, "任务奖励区间 3~8 珍珠（单条）")
	_dui(int(LianJi.MEI_DANG_ZHEN_ZHU) == 2, "连击每档 +2 珍珠")
	_dui(LianJi.DANG_WEI.size() == 5, "连击 5 档 → 单局档位奖励封顶 10")
	var cheng_jiu_he := 0
	for jiang in CunDang.CHENG_JIU_ZHEN_ZHU.values():
		cheng_jiu_he += int(jiang)
	_dui(CunDang.CHENG_JIU_ZHEN_ZHU.size() == 15, "成就珍珠 15 条（9 形态 + 6 新成就，一次性首奖；批次54新增猎杀精英 15）")
	_dui(cheng_jiu_he == 188, "成就珍珠总量锚点 188（批次53口径 173 + 批次54猎杀精英 15）")
	_dui(int(CunDang.HAI_QU_KUANG_JIA) == 1, "图鉴集齐海区 → 该区矿产量永久 +1（不发珍珠）")
	_dui(int(MeiRiTiaoZhan.JI_CHU_JIANG) == 5 and int(MeiRiTiaoZhan.LIANG_HAO_JIANG) == 10 \
			and int(MeiRiTiaoZhan.YOU_XIU_JIANG) == 15,
			"每日挑战首通奖励 5/10/15（每日一次，重复 0）")

	# ============ C 回本曲线不变式 ============
	print("C 组：回本曲线不变式")
	var shou_ji_biao: Array = []
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		shou_ji_biao.append(int(shang_pin.ji_chu_jia))
	var zui_pian_yi: int = shou_ji_biao.min()
	var zui_gui: int = shou_ji_biao.max()
	_dui(zui_pian_yi == 10, "最便宜首级件 = 珍珠嗅觉 10（入门引导件设计口径）")
	_dui(zui_gui == 90, "最贵首级件 = 浴血重生 90（批次 55 高价买断件接替鎏金皮肤 80）")
	# 判据一：首件 ≤ 一局「一矿 + 一任务」可得（单矿上限 8 + 最便宜任务 3 = 11 ≥ 10）→ 3~10 分钟解锁
	_dui(zui_pian_yi <= int(KUANG.SHANG_XIAN) + ren_wu_jiang.min(),
			"首件门槛 ≤ 单矿上限 8 + 最便宜任务 3 = 11（一局一矿一任务可解锁，<30 分钟）")
	# 备选口径：最坏组合（矿下限 + 任务下限 + 连击一档 + 开箱）也够首件
	_dui(zui_pian_yi <= int(KUANG.DI_XIAN) + ren_wu_jiang.min() + int(LianJi.MEI_DANG_ZHEN_ZHU) \
			+ int(ZhenZhu.BAO_XIANG_DI_DIAO),
			"首件门槛 ≤ 矿 3 + 任务 3 + 连击档 2 + 开箱 3 = 11（多路径可达）")
	# 判据二：最贵件 ≤ 2 × 首小时产出下限 → 1~2 小时入手，远低于 8 小时脱节线
	# 单局下限 = 2 矿×3 + 2 任务×3 + 360 鱼×2% + 2 档连击×2 + 1 箱×3 = 26；首小时 = 3 局 = 78
	var dan_ju_xia_xian: int = 2 * int(KUANG.DI_XIAN) + 2 * int(ren_wu_jiang.min()) \
			+ int(360.0 * ZhenZhu.CHI_YU_JI_CHU) + 2 * int(LianJi.MEI_DANG_ZHEN_ZHU) \
			+ int(ZhenZhu.BAO_XIANG_DI_DIAO)
	_dui(dan_ju_xia_xian == 26, "单局产出下限锚点 26（2 矿 + 2 任务 + 吃鱼 2%×360 + 2 档连击 + 1 箱）")
	_dui(zui_gui <= 2 * 3 * dan_ju_xia_xian,
			"最贵首级件 90 ≤ 首小时下限 78 × 2（1~2 小时可入手，不脱节）")
	# 判据三：满级总价锚点与区间（总价须落在 10 小时产出可覆盖的范围）
	var zong_jia := 0
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		zong_jia += _man_ji_zong_jia(shang_pin)
	_dui(zong_jia == 2286, "全 19 件满级总价锚点 2286（批次 53 口径 1490 + 批次 55 七件 796；调价须连同本断言与复盘表一起改）")
	_dui(zong_jia >= 1000 and zong_jia <= 2500, "总价 ∈ [1000,2500]：10 小时产出（1500~3500+）覆盖总价")
	# 判据四：首级价阶梯平滑（相邻比 ≤2.0 无优先级断层断崖；现值最大 1.5 = 10→15）
	shou_ji_biao.sort()
	var zui_da_bi := 0.0
	for i in range(1, shou_ji_biao.size()):
		zui_da_bi = maxf(zui_da_bi, float(shou_ji_biao[i]) / float(shou_ji_biao[i - 1]))
	_dui(zui_da_bi <= 2.0, "首级价阶梯相邻比 ≤ 2.0（现最大 1.5，无断崖断层）")
	# 步长健康：多级件步长 ≤ 2×基础价（灵光一闪 60 = 2×30 踩线，全表最陡，记录项）
	var bu_chang_jian_kang := true
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		if not SHANG_DIAN.shi_pi_fu(shang_pin.id) \
				and int(shang_pin.bu_zhang) > 2 * int(shang_pin.ji_chu_jia):
			bu_chang_jian_kang = false
	_dui(bu_chang_jian_kang, "多级件步长 ≤ 2×基础价（灵光一闪 60=2×30 踩线，全表最陡，记录项）")

	# ============ D 嗅觉作用面口径（记录项钉死） ============
	print("D 组：嗅觉作用面口径")
	_dui(is_equal_approx(SHANG_DIAN.diao_luo_jia_cheng(), 0.0), "0 级嗅觉加成 0")
	CunDang.shang_dian_deng_ji[&"diao_luo"] = 5
	_dui(is_equal_approx(SHANG_DIAN.diao_luo_jia_cheng(), 1.0), "满级嗅觉 +100%")
	_dui(is_equal_approx(ZhenZhu.diao_luo_jia_bei(), 2.0), "满级嗅觉 × 普通局 → 吃鱼掉率倍率 2.0")
	CunDang.shang_dian_deng_ji.clear()
	var kuang_yuan := FileAccess.get_file_as_string("res://scripts/zhen_zhu_kuang.gd")
	_dui(not kuang_yuan.contains("diao_luo_jia_cheng")
			and kuang_yuan.contains("kuang_mai_gan_ying"),
			"矿产量仍不吃珍珠嗅觉；批次 55 缺口补位改走「矿脉感应」（嗅觉本身不动）")

	# ============ E 批次 55 扩品口径（七件新品换算与矿产量行为） ============
	print("E 组：批次 55 扩品口径")
	_dui(int(SHANG_DIAN.zhao_shang_pin(&"kuang_mai_gan_ying").zui_duo) == 3
			and is_equal_approx(SHANG_DIAN.jia_cheng_zhi(&"kuang_mai_gan_ying", 3), 3.0),
			"E1：矿脉感应 Lv3 → 矿产量 +3（每级 +1，封顶 3）")
	# 矿产量行为：矿体挂树 + 强制掉落钩子，矿感应逐级生效
	var kuang_ji := KUANG.new()
	add_child(kuang_ji)
	kuang_ji.qiang_zhi_diao_luo = 5.0
	_dui(kuang_ji.diao_luo_shu() == 5, "E2：矿感应 0 级：强制掉落 5 维持钩子值（海区未集齐无加成）")
	CunDang.shang_dian_deng_ji[&"kuang_mai_gan_ying"] = 2
	_dui(kuang_ji.diao_luo_shu() == 7, "E3：矿感应 Lv2：矿产量 5+2=7（与海区/每日词缀叠加口径一致）")
	CunDang.shang_dian_deng_ji.erase(&"kuang_mai_gan_ying")
	kuang_ji.free()
	_dui(int(SHANG_DIAN.zhao_shang_pin(&"kai_ju_hu_dun").zui_duo) == 2,
			"E4：开局护盾封顶 2 级（每级 3 秒，满级 6 秒）")
	CunDang.shang_dian_deng_ji[&"kai_ju_hu_dun"] = 2
	_dui(is_equal_approx(SHANG_DIAN.kai_ju_hu_dun_miao(), 6.0),
			"E5：开局护盾 Lv2 → 免咬 6 秒（yu.gd 开局 jin_ru_wudi 口径）")
	CunDang.shang_dian_deng_ji.erase(&"kai_ju_hu_dun")
	CunDang.shang_dian_deng_ji[&"yu_xue_chong_sheng"] = 1
	_dui(SHANG_DIAN.yu_xue_chong_sheng_yi_gou(),
			"E6：浴血重生 1 级买断 → 已购判定真（zhang_ben.shou_shang 致死拦截用）")
	CunDang.shang_dian_deng_ji.erase(&"yu_xue_chong_sheng")
	_dui(not SHANG_DIAN.yu_xue_chong_sheng_yi_gou(), "E7：未购浴血重生 → 已购判定假（旧死亡口径不变）")
	CunDang.shang_dian_deng_ji[&"shuang_bei_zhen_zhu"] = 3
	_dui(SHANG_DIAN.shuang_bei_sheng_yu_pian() == 3,
			"E8：双倍珍珠卡囤票口径与 dai_ji 一致（等级表当库存，封顶 3 张）")
	CunDang.shang_dian_deng_ji.erase(&"shuang_bei_zhen_zhu")
	_dui(is_equal_approx(LIAN_JI.chuang_kou_shi_chang(), 4.0),
			"E9：连击时钟 0 级：窗口维持基础 4 秒（旧口径不变）")
	CunDang.shang_dian_deng_ji[&"lian_ji_shi_zhong"] = 4
	_dui(is_equal_approx(LIAN_JI.chuang_kou_shi_chang(), 6.0),
			"E10：连击时钟 Lv4 → 窗口 4+0.5×4=6 秒（+0.5 秒/级封顶）")
	CunDang.shang_dian_deng_ji.erase(&"lian_ji_shi_zhong")
	_dui(is_equal_approx(SHANG_DIAN.shi_qu_ci_shi_bei(), 1.0),
			"E11：拾取磁石 0 级：磁吸圈范围倍率 1.0（旧口径不变）")
	CunDang.shang_dian_deng_ji[&"shi_qu_ci_shi"] = 3
	_dui(is_equal_approx(SHANG_DIAN.shi_qu_ci_shi_bei(), 1.3),
			"E12：拾取磁石 Lv3 → 磁吸圈范围 ×1.3（+10%/级）")
	CunDang.shang_dian_deng_ji.erase(&"shi_qu_ci_shi")
	_dui(SHANG_DIAN.ren_wu_tong_shi_tiao_shu() == 3,
			"E13：任务加急 0 级：任务板同局 3 条（旧口径不变）")
	CunDang.shang_dian_deng_ji[&"ren_wu_jia_ji"] = 1
	_dui(SHANG_DIAN.ren_wu_tong_shi_tiao_shu() == 4,
			"E14：任务加急 1 级买断：任务板同局 4 条")
	CunDang.shang_dian_deng_ji.erase(&"ren_wu_jia_ji")
	var xin_jia := {}
	for xin_id: StringName in [&"kuang_mai_gan_ying", &"kai_ju_hu_dun", &"yu_xue_chong_sheng",
			&"shuang_bei_zhen_zhu", &"lian_ji_shi_zhong", &"shi_qu_ci_shi", &"ren_wu_jia_ji"]:
		xin_jia[str(xin_id)] = SHANG_DIAN.jia_ge(xin_id)
	_dui(xin_jia["kuang_mai_gan_ying"] == 30 and xin_jia["kai_ju_hu_dun"] == 25
			and xin_jia["yu_xue_chong_sheng"] == 90 and xin_jia["shuang_bei_zhen_zhu"] == 40
			and xin_jia["lian_ji_shi_zhong"] == 20 and xin_jia["shi_qu_ci_shi"] == 15
			and xin_jia["ren_wu_jia_ji"] == 50,
			"E15：七件新品首级价 30/25/90/40/20/15/50（入门 10~30 / 中档 30~60 / 高档 60~100 曲线内）")
	var xin_zong := 0
	for xin_id2: StringName in [&"kuang_mai_gan_ying", &"kai_ju_hu_dun", &"yu_xue_chong_sheng",
			&"shuang_bei_zhen_zhu", &"lian_ji_shi_zhong", &"shi_qu_ci_shi", &"ren_wu_jia_ji"]:
		xin_zong += _man_ji_zong_jia(SHANG_DIAN.zhao_shang_pin(xin_id2))
	_dui(xin_zong == 796, "批次 55 七件满级总价 796（150+75+90+180+170+81+50，C 组总盘差额来源）")
