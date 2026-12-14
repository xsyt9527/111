extends Node2D
# 批次 41（2026-12-05）区域专属内容验收场景（[35/35]）；批次 78（2026-12-09）适配裁鱼口径。
# A 数据表：5 条保留区域专属鱼 .tres 加载、qu_yu 落在祖海九宫、特性键合法（批次 76 裁 1 + 批次 78 裁 6）。
# B 抽鱼区域过滤：_chou_yu_zhong(pian) 只抽到「全域通用 + 本区专属」；有专属海区抽得到专属；
#   外海 _chou_wai_hai_zhong 一条区域鱼都抽不到；_dang_qian_qu_pian 三种情形解析。
# C 九房预置：_chu_shi_hua_jiu_fang 后每房记录只含本区/全域鱼——跨区刷新为 0。
# D 区域特性抽测：群游机制直喂样本鱼仍一次落水一小队（QUN_YOU_TIAO_SHU，机制层面测试；
#   游戏内 qun_you 载体鱼已随批次 78 裁减下表）；毒刺鱼被吞反伤 DU_CI_FAN_SHANG；
#   热泉鱼近泉加速 ×RE_QUAN_JIA_SU、离开还原；盲眼鱼警觉半径 ≥ MANG_YAN_GAN_ZHI。
# E 珍珠矿：掉落 3~8、咬满两口才开采、珍珠走 ZhenZhu 入账、采空即冷却一次性、冷却结束重生可再采。
# F 物件管理器：每海区矿点 1~2 个、热泉喷口恰好在热泉海区（pian 4）。
# G 图鉴同步：5 个保留新鱼 id 全注册、注册表「区域」标注与资源 qu_yu 一致、区域名可解析；
#   微光群游鱼成群特殊位随卡移除（成群立绘资产保留防回滚）。
# 存档走临时路径；随机种子锁死；珍珠掉落用 qiang_zhi_diao_luo 钩子；冷却用 geng_xin 手动喂时间。

const YU_QUN_JIAO_BEN := preload("res://scripts/yu_qun.gd")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const KUANG_JIAO_BEN := preload("res://scripts/zhen_zhu_kuang.gd")
const RE_QUAN_JIAO_BEN := preload("res://scripts/re_quan_yan.gd")
const GUAN_JIAO_BEN := preload("res://scripts/qu_yu_wu_guan.gd")
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")
const ZHU_CHANG_JIAO_BEN := preload("res://scripts/main.gd")
const YU_NPC_JIAO_BEN := preload("res://scripts/yu_npc.gd")

# 批次 41 区域专属鱼保留名单（id → pian）；批次 76 裁幽光晶蝶鱼、批次 78 裁六条轻作用鱼后为 5 种
const XIN_YU_ZU := {
	&"shan_hu_du_wei_yu": 1, &"re_quan_pen_kou_yu": 4,
	&"he_xin_xun_you_yu": 4, &"jing_ci_du_wei_yu": 7, &"mang_yan_ji_yu": 8,
}

var cuo_wu_shu := 0
var ce_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		print("  ✗ 断言失败：", shuo_ming)


func _ready() -> void:
	# 存档走临时路径：临时档不存在 → 全默认，绝不污染真实进度
	CunDang.lu_jing = "user://ce_qu_yu_zhuan_shu_cun_dang.json"
	CunDang.zai_ru()
	ZhangBen.chong_zhi()
	await _du_ce_shi()
	var hao := cuo_wu_shu == 0
	print("CE_QU_YU_ZHUAN_SHU OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（区域专属鱼+珍珠矿）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	print("=== A 数据表：五条保留区域专属鱼（批次 76+78 裁 7） ===")
	_ce_shu_ju_biao()
	print("=== B 抽鱼区域过滤 ===")
	_ce_chou_yu_guo_lv()
	print("=== C 九房预置只落本区 ===")
	_ce_jiu_fang_yu_zhi()
	print("=== D 区域特性抽测 ===")
	_ce_qun_you()
	_ce_du_ci()
	_ce_re_quan()
	_ce_mang_yan()
	print("=== E 珍珠矿 ===")
	_ce_zhen_zhu_kuang()
	print("=== F 物件管理器 ===")
	_ce_wu_guan()
	print("=== G 图鉴同步 ===")
	_ce_tu_jian()
	print("=== H 批次57 美术接线（物件贴图） ===")
	_ce_wu_jian_tie_tu()


func _jia_yu_qun() -> YuQun:
	# 夹具：YuQun（脚本 .new() 必须先挂 Dingshi 子节点，@onready 才能解析）
	var qun: YuQun = YU_QUN_JIAO_BEN.new()
	var ds := Timer.new()
	ds.name = "Dingshi"
	qun.add_child(ds)
	var zhong: Array[YuZhong] = []
	for ming in ["lan_yu", "cheng_yu", "jian_yu"]:
		var z := load("res://data/yuzhong/%s.tres" % ming) as YuZhong
		if z != null:
			zhong.append(z)
	for id in XIN_YU_ZU:
		var z := load("res://data/yuzhong/%s.tres" % id) as YuZhong
		if z != null:
			zhong.append(z)
	qun.yu_zhong_zu = zhong
	add_child(qun)
	return qun


func _jia_yu(zhong: YuZhong, wei: Vector2) -> YuNpc:
	# 夹具：一只指定鱼种的 NPC（关 AI 处理，测试手动调用思考函数保证确定性）
	var yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	yu.yu_zhong = zhong
	yu.sudu = float(zhong.sudu_fanwei.x)
	yu.ai_kai_qi = false
	yu.position = wei
	add_child(yu)
	return yu


func _ce_shu_ju_biao() -> void:
	seed(20261205)
	var qu_ji := {}
	for id in XIN_YU_ZU:
		var z := load("res://data/yuzhong/%s.tres" % id) as YuZhong
		_du(z != null, "区域鱼 %s 能从 data/yuzhong 加载" % id)
		if z == null:
			continue
		_du(String(z.ming_zi) != "", "区域鱼 %s 有名字：%s" % [id, z.ming_zi])
		_du(z.qu_yu == int(XIN_YU_ZU[id]), "区域鱼 %s 的 qu_yu = %d（与注册表一致）" % [id, z.qu_yu])
		_du(z.dengji >= 1 and z.dengji <= 5, "区域鱼 %s 等级 %d 落在 1~5（经验曲线 1.3 兼容）" % [id, z.dengji])
		_du(z.fenzhi >= 1, "区域鱼 %s 分值 ≥1" % id)
		_du(z.tie_tu != null and z.dong_hua != null, "区域鱼 %s 贴图与动画齐" % id)
		# 批次59：专属立绘到位——tie_tu 指向本鱼 id 命名的新图、动画为同图 4 帧；
		# cai_se 归白（真图不需调色；缺图恢复调色复用的回退路径保留在 yu_npc）
		_du(z.cai_se == Color.WHITE, "区域鱼 %s 真图到位 cai_se 归白（批次59）" % id)
		var tie_tu := z.tie_tu
		_du(tie_tu != null and (tie_tu as Texture2D).resource_path.contains(String(id)),
				"区域鱼 %s tie_tu 指向专属立绘（%s）" % [id, "" if tie_tu == null else (tie_tu as Texture2D).resource_path])
		var dong := z.dong_hua
		_du(dong != null and dong.has_animation(&"you") and dong.get_frame_count(&"you") >= 4
				and dong.get_frame_texture(&"you", 0) != null, "区域鱼 %s you 动画 ≥4 帧且首帧可用" % id)
		qu_ji[z.qu_yu] = true
	_du(qu_ji.size() == 4, "有专属鱼的海区全覆盖（批次 78 后 4 区，实际覆盖 %d 区）" % qu_ji.size())
	# 特性键合法 + 覆盖抽测
	var he_fa := {&"qun_you": true, &"du_ci": true, &"re_quan": true, &"mang_yan": true, &"fa_guang": true}
	var te_ji := {}
	for id in XIN_YU_ZU:
		var z := load("res://data/yuzhong/%s.tres" % id) as YuZhong
		if z == null:
			continue
		_du(z.te_xing == &"" or he_fa.has(z.te_xing), "区域鱼 %s 特性键合法（%s）" % [id, z.te_xing])
		te_ji[z.te_xing] = true
	for yao in [&"du_ci", &"re_quan", &"mang_yan"]:
		_du(te_ji.has(yao), "特性 %s 至少挂一种保留区域鱼" % yao)


func _ce_chou_yu_guo_lv() -> void:
	seed(20261206)
	var qun := _jia_yu_qun()
	ZhangBen.ju_nei_shi_jian = 600.0  # 过 A12 保护窗，保护上限不参与
	ZhangBen.deng_ji = 3
	qun._dang = 5  # 上限 mini(5+5,10)=10、下限恒 1：全池可抽
	# 单元：_qu_yu_ke_shua 三情形
	var mao_lian := load("res://data/yuzhong/mao_lian_ti_dao_yu.tres") as YuZhong
	var lan_yu := load("res://data/yuzhong/lan_yu.tres") as YuZhong
	_du(qun._qu_yu_ke_shua(mao_lian, 0), "锚链剃刀鱼（pian 0）在 pian 0 可抽")
	_du(not qun._qu_yu_ke_shua(mao_lian, 1), "锚链剃刀鱼在 pian 1 不可抽（跨区过滤）")
	_du(not qun._qu_yu_ke_shua(mao_lian, -1), "锚链剃刀鱼在外海（-1）不可抽")
	_du(qun._qu_yu_ke_shua(lan_yu, 4) and qun._qu_yu_ke_shua(lan_yu, -1), "全域鱼（钻光鱼）在哪都能抽")
	# 当前海区解析：九房 / 无限祖海 / 无限外海
	qun._wu_xian = false
	qun._dang_qian_fang_jian = 5
	_du(qun._dang_qian_qu_pian() == 5, "九房模式：当前房号 5 → pian 5")
	qun._dang_qian_fang_jian = -1
	_du(qun._dang_qian_qu_pian() == -1, "九房未接管：pian -1（抽不到区域鱼）")
	qun._wu_xian = true
	qun._dang_qian_kuai = Vector2i(1, 2)
	_du(qun._dang_qian_qu_pian() == 7, "无限模式祖海块 (1,2) → pian 7")
	qun._dang_qian_kuai = Vector2i(4, 0)
	_du(qun._dang_qian_qu_pian() == -1, "无限模式外海块 → pian -1")
	qun._wu_xian = false
	qun._dang_qian_fang_jian = 0
	# 主断言：每个海区抽样 500 次，只出现「全域通用 + 本区专属」鱼；专属鱼至少抽到一次
	for pian in range(9):
		var zhong_ji := {}
		for _i in 500:
			var z := qun._chou_yu_zhong(pian)
			_du(z != null, "海区 %d 抽鱼不落空" % pian)
			if z == null:
				continue
			_du(z.qu_yu == -1 or z.qu_yu == pian,
					"海区 %d 只抽到全域/本区鱼（抽到 %s，qu_yu=%d）" % [pian, z.bian_hao, z.qu_yu])
			zhong_ji[z.bian_hao] = true
		# 本区专属至少抽到一次（批次 78：仅按保留专属表 XIN_YU_ZU 判定，无鱼区不要求）
		var ben_qu_you := false
		for id in XIN_YU_ZU:
			if int(XIN_YU_ZU[id]) == pian and zhong_ji.has(id):
				ben_qu_you = true
		if XIN_YU_ZU.values().has(pian):
			_du(ben_qu_you, "海区 %d 的专属鱼在 500 次抽样中至少出现一次" % pian)
	# 外海：区域鱼一条都不出现
	var wai_ji := {}
	for _i in 500:
		var z := qun._chou_wai_hai_zhong(10)
		if z == null:
			continue
		wai_ji[z.bian_hao] = z.qu_yu
		_du(z.qu_yu < 0, "外海抽不到区域专属鱼（抽到 %s，qu_yu=%d）" % [z.bian_hao, z.qu_yu])
	_du(wai_ji.size() >= 1, "外海抽样能抽到普通鱼（池不空）")
	qun.queue_free()


func _ce_jiu_fang_yu_zhi() -> void:
	seed(20261207)
	var qun := _jia_yu_qun()
	ZhangBen.ju_nei_shi_jian = 600.0
	qun._dang = 5
	qun._chu_shi_hua_jiu_fang()
	_du(qun._fang_jian_yu_qun.size() == 9, "九房预置：9 个房都有记录")
	var zong := 0
	for pian in range(9):
		var ji_lu: Array = qun._fang_jian_yu_qun[pian]
		zong += ji_lu.size()
		for rec in ji_lu:
			var z: YuZhong = rec.get("zhong")
			_du(z != null and (z.qu_yu == -1 or z.qu_yu == pian),
					"房 %d 的记录鱼种只落在全域/本区（抽到 %s，qu_yu=%d）" % [pian, z.bian_hao, z.qu_yu])
	_du(zong >= 9 * 8, "九房预置记录量正常（共 %d 条）" % zong)
	qun.queue_free()


func _ce_qun_you() -> void:
	seed(20261208)
	var qun := _jia_yu_qun()
	ZhangBen.ju_nei_shi_jian = 600.0
	qun._dang = 5
	var qun_you := load("res://data/yuzhong/wei_guang_qun_yu.tres") as YuZhong
	qun._sheng_yu(qun_you)
	var shu := 0
	for zi in qun.get_children():
		if zi is YuNpc and zi.yu_zhong == qun_you:
			shu += 1
	_du(shu == YU_QUN_JIAO_BEN.QUN_YOU_TIAO_SHU,
			"群游鱼一次落水一小队（%d 条，实际 %d）" % [YU_QUN_JIAO_BEN.QUN_YOU_TIAO_SHU, shu])
	# 对照：普通鱼（全域钻光鱼）只出 1 条
	var lan_yu := load("res://data/yuzhong/lan_yu.tres") as YuZhong
	qun._sheng_yu(lan_yu)
	var lan_shu := 0
	for zi in qun.get_children():
		if zi is YuNpc and zi.yu_zhong == lan_yu:
			lan_shu += 1
	_du(lan_shu == 1, "普通鱼一次只落 1 条（对照，实际 %d）" % lan_shu)
	qun.queue_free()


func _ce_du_ci() -> void:
	seed(20261209)
	var du_ci := load("res://data/yuzhong/shan_hu_du_wei_yu.tres") as YuZhong
	var yu := _jia_yu(du_ci, Vector2(300, 300))
	var chi_zhe := JiaChiZhe.new()
	add_child(chi_zhe)
	yu.bei_chi(true, chi_zhe)
	_du(is_equal_approx(chi_zhe.fan_shang, YU_NPC_JIAO_BEN.DU_CI_FAN_SHANG),
			"毒刺鱼被吞：吃者受反伤 %.1f（实际 %.1f）" % [YU_NPC_JIAO_BEN.DU_CI_FAN_SHANG, chi_zhe.fan_shang])
	_du(chi_zhe.fan_shang_ji_shu == 1, "反伤走直伤通道恰好一次（实际 %d 次）" % chi_zhe.fan_shang_ji_shu)
	await get_tree().process_frame
	# 对照：普通鱼被吞不反伤
	var lan_yu := load("res://data/yuzhong/lan_yu.tres") as YuZhong
	var yu2 := _jia_yu(lan_yu, Vector2(400, 300))
	var chi_zhe2 := JiaChiZhe.new()
	add_child(chi_zhe2)
	yu2.bei_chi(true, chi_zhe2)
	_du(is_equal_approx(chi_zhe2.fan_shang, 0.0), "普通鱼被吞：不反伤（对照）")
	await get_tree().process_frame


func _ce_re_quan() -> void:
	seed(20261210)
	var yan: Node2D = RE_QUAN_JIAO_BEN.new()
	add_child(yan)
	yan.position = Vector2(1000, 1000)
	var re_quan := load("res://data/yuzhong/re_quan_pen_kou_yu.tres") as YuZhong
	var yu := _jia_yu(re_quan, Vector2(1050, 1000))  # 泉边 50px（< RE_QUAN_BAN_JING）
	var yuan_su := yu.sudu
	yu._si_kao()
	_du(is_equal_approx(yu.sudu, yuan_su * YU_NPC_JIAO_BEN.RE_QUAN_JIA_SU),
			"热泉鱼近泉：游速 ×%.1f（%.1f→%.1f）" % [YU_NPC_JIAO_BEN.RE_QUAN_JIA_SU, yuan_su, yu.sudu])
	yu.position = Vector2(1700, 1000)  # 出半径（距泉 700px）
	yu._si_kao()
	_du(is_equal_approx(yu.sudu, yuan_su), "热泉鱼离泉：游速还原 %.1f" % yu.sudu)
	_du(yu.get_tree().get_nodes_in_group(&"re_quan_yan").has(yan), "热泉喷口进 re_quan_yan 组（YuNpc 扫描源）")
	yu.queue_free()
	yan.queue_free()
	await get_tree().process_frame


func _ce_mang_yan() -> void:
	seed(20261211)
	var mang_yan := load("res://data/yuzhong/mang_yan_ji_yu.tres") as YuZhong
	var yu := _jia_yu(mang_yan, Vector2(300, 500))
	_du(yu.gan_zhi >= YU_NPC_JIAO_BEN.MANG_YAN_GAN_ZHI,
			"盲眼鱼警觉半径 ≥%.0f（实际 %.0f）" % [YU_NPC_JIAO_BEN.MANG_YAN_GAN_ZHI, yu.gan_zhi])
	var lan_yu := load("res://data/yuzhong/lan_yu.tres") as YuZhong
	var yu2 := _jia_yu(lan_yu, Vector2(300, 500))
	_du(yu2.gan_zhi < YU_NPC_JIAO_BEN.MANG_YAN_GAN_ZHI,
			"普通鱼警觉半径走公式（%.0f，对照）" % yu2.gan_zhi)
	_du(mang_yan.sudu_fanwei.y >= 200.0, "盲眼鱼游速上限 ≥200（游速快）")
	yu.queue_free()
	yu2.queue_free()
	await get_tree().process_frame


func _ce_zhen_zhu_kuang() -> void:
	seed(20261212)
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	# 掉落量：3~8 区间（200 次掷）
	var kuang: Node2D = KUANG_JIAO_BEN.new()
	add_child(kuang)
	await get_tree().process_frame  # 等 _ready 建好判定圈
	kuang.qiang_zhi_diao_luo = -1.0
	var zui_xiao := 99
	var zui_da := -1
	for _i in 200:
		var s: int = kuang.diao_luo_shu()
		zui_xiao = mini(zui_xiao, s)
		zui_da = maxi(zui_da, s)
		_du(s >= 3 and s <= 8, "珍珠矿掉落在 3~8（掷出 %d）" % s)
	_du(zui_da - zui_xiao >= 4, "200 次掷覆盖区间够宽（%d~%d）" % [zui_xiao, zui_da])
	# 咬两口开采 + 入账
	kuang.qiang_zhi_diao_luo = 5.0
	var qian := ZhenZhu.du_shu()
	kuang.shou_dao_yao_ji(1.0, null)
	_du(ZhenZhu.du_shu() == qian and kuang.leng_que_sheng_yu <= 0.0,
			"咬第 1 口：不破裂不入账（口数 %d/%d）" % [kuang.yi_yao_kou, KUANG_JIAO_BEN.KOU_KAI_CAI])
	kuang.shou_dao_yao_ji(1.0, null)
	_du(ZhenZhu.du_shu() == qian + 5, "咬第 2 口破裂：掉 5 颗珍珠入账（%d→%d）" % [qian, ZhenZhu.du_shu()])
	_du(kuang.diao_luo_shi_jian == 5, "开采记录（diao_luo_shi_jian）= 5")
	# 冷却/一次性：采空后不可再采，喂满冷却时间重生
	_du(not kuang.visible, "采空后矿体消失（一次性开采）")
	var qian2 := ZhenZhu.du_shu()
	kuang.visible = true
	kuang.qiang_zhi_diao_luo = 9.0  # 越界钩子：冷却期根本不受理
	kuang.shou_dao_yao_ji(99.0, null)
	_du(ZhenZhu.du_shu() == qian2, "冷却期咬击不受理（不重复入账）")
	kuang.geng_xin(30.0)
	_du(kuang.leng_que_sheng_yu > 0.0, "喂 30 秒：仍在冷却（剩 %.0f 秒）" % kuang.leng_que_sheng_yu)
	kuang.geng_xin(15.0)
	_du(kuang.leng_que_sheng_yu <= 0.0 and kuang.visible, "喂满 45 秒：矿体重生")
	_du(kuang.yi_yao_kou == 0, "重生后口数清零（可再开采）")
	kuang.queue_free()
	await get_tree().process_frame


func _ce_wu_guan() -> void:
	seed(20261213)
	var guan: Node2D = GUAN_JIAO_BEN.new()
	add_child(guan)
	var zong := 0
	for pian in range(9):
		var shu: int = guan.kuang_shu(pian)
		zong += shu
		_du(shu >= 1 and shu <= 2, "海区 %d 矿点数 1~2（实际 %d）" % [pian, shu])
	_du(guan.kuang_men.size() == zong, "矿点总数与分区汇总一致（%d）" % zong)
	_du(guan.re_quan != null and is_instance_valid(guan.re_quan), "热泉喷口已布点")
	_du(guan._hai_qu_pian((guan.re_quan as Node2D).position) == GUAN_JIAO_BEN.RE_QUAN_PIAN,
			"热泉喷口落在热泉海区 pian %d" % GUAN_JIAO_BEN.RE_QUAN_PIAN)
	# 幂等重跑：清旧铺新，不重复堆积（重置同一随机流，重跑结果与首次铺点一致）
	seed(20261213)
	guan.bu_shu()
	_du(guan.kuang_men.size() == zong, "bu_shu 重跑幂等（矿点仍 %d 个）" % zong)
	# 玩家咬击扫描契约（yu.gd _zui_jin_bu_wei 调 qu_dian(部位)，_chang_shi_yao_ji 取 float(get("tixing"))——
	# 2026-12-05 门禁实测：qu_dian 0 参/缺 tixing 会让玩家在矿区每帧炸脚本，宝箱同款契约锁死）
	var yang_kuang: Node2D = guan.kuang_men[0]
	_du(yang_kuang.call(&"qu_dian", "zui") is Vector2, "矿 qu_dian 兼容咬击部位参数（宝箱同款契约）")
	_du(yang_kuang.get("tixing") is float, "矿 tixing 数值可取（float(null) 会炸咬击扫描）")
	guan.queue_free()
	await get_tree().process_frame


func _ce_tu_jian() -> void:
	var ka_ji := {}
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		ka_ji[ka["id"]] = ka
	_du(TU_JIAN_JIAO_BEN.YU_KA.size() == 16, "图鉴鱼卡 16 张（10 旧卡 + 批次 41 保留 5 条[批次 76 裁 1 + 批次 78 裁 6] + 批次 47 利维坦）")
	for id in XIN_YU_ZU:
		_du(ka_ji.has(id), "图鉴已注册区域鱼 %s" % id)
		if not ka_ji.has(id):
			continue
		var ka: Dictionary = ka_ji[id]
		_du(ka.has("qu") and int(ka["qu"]) == int(XIN_YU_ZU[id]),
				"图鉴 %s 的区域标注 = %d（与资源 qu_yu 一致）" % [id, int(ka.get("qu", -1))])
		_du(ka.has("miao") and String(ka["miao"]) != "", "图鉴 %s 有介绍文案" % id)
		var qu := int(ka["qu"])
		_du(qu >= 0 and qu < ZHU_CHANG_JIAO_BEN.DI_TU_MING.size(),
				"图鉴 %s 的区域序号能解析出海区名（%s）" % [id, ZHU_CHANG_JIAO_BEN.DI_TU_MING[qu]])
		# 资源真实加载且 qu_yu 一致（图鉴卡不是空壳）
		var z := load(String(ka["path"])) as YuZhong
		_du(z != null and z.qu_yu == qu, "图鉴 %s 指向的资源真实存在且 qu_yu 一致" % id)
	# 旧卡没有区域标注（fu_ming 保持「鱼 · 图鉴」口径）
	var lan_ka: Dictionary = ka_ji[&"lan_yu"]
	_du(not lan_ka.has("qu"), "旧卡不带区域键（fu_ming 保持原口径）")
	# 批次 78：微光群游鱼已裁——成群特殊位随卡移除；成群立绘资产保留防回滚
	var qun_lu := "res://assets/sucai/shenhai_yu/wei_guang_qun_yu_cheng_qun.png"
	_du(ResourceLoader.exists(qun_lu), "群游小队帧资产保留防回滚：%s" % qun_lu)
	_du(not FileAccess.get_file_as_string("res://scripts/tu_jian.gd").contains("cheng_qun"),
			"图鉴成群特殊位随卡移除（批次 78 裁减口径）")


func _ce_wu_jian_tie_tu() -> void:
	# 批次 57：场景物件美术贴图接线——贴图存在、加载成功、节点接上；
	# 贴图加载失败回退程序绘制（源码含回退分支），节点名/信号契约不动
	var wu_jian := {
		&"bao_xiang": "res://assets/sucai/chang_jing/bao_xiang.png",
		&"zhen_zhu_kuang": "res://assets/sucai/chang_jing/zhen_zhu_kuang.png",
		&"zhen_zhu_kuang_sui": "res://assets/sucai/chang_jing/zhen_zhu_kuang_sui.png",
		&"re_quan_yan": "res://assets/sucai/chang_jing/re_quan_yan.png",
		&"jing_ying_chao": "res://assets/sucai/chang_jing/jing_ying_chao.png",
	}
	for id in wu_jian:
		var lu: String = wu_jian[id]
		_du(ResourceLoader.exists(lu), "物件贴图已导入：%s" % lu)
		_du(load(lu) is Texture2D, "物件贴图可加载为 Texture2D：%s" % id)
	# 珍珠矿：贴图态挂 KuangTie 精灵，缩放对齐原占位（直径 ≈ 68px）
	var kuang: Node2D = KUANG_JIAO_BEN.new()
	add_child(kuang)
	var kuang_tie := kuang.get_node_or_null(^"KuangTie") as Sprite2D
	_du(kuang_tie != null and kuang_tie.texture != null, "珍珠矿挂 KuangTie 贴图精灵（完整态）")
	if kuang_tie != null and kuang_tie.texture != null:
		var zhi_jing := kuang_tie.scale.x * float(kuang_tie.texture.get_width())
		_du(absf(zhi_jing - 2.0 * 34.0) < 4.0, "矿贴图缩放对齐原占位直径 68px（实际 %.0f）" % zhi_jing)
	# 碎裂态：开采时原地留碎裂残骸（0.6 秒淡出），矿体本体契约不变（立即隐藏）
	CunDang.zhen_zhu_shu = 0
	kuang.qiang_zhi_diao_luo = 3.0
	kuang.shou_dao_yao_ji(1.0, null)
	kuang.shou_dao_yao_ji(1.0, null)
	_du(not kuang.visible, "批次57 开采后矿体仍立即隐藏（契约不变）")
	kuang.queue_free()
	# 热泉喷口：贴图态挂 ReQuanTie，缩放对齐原占位（直径 ≈ 92px）
	var yan: Node2D = RE_QUAN_JIAO_BEN.new()
	add_child(yan)
	var quan_tie := yan.get_node_or_null(^"ReQuanTie") as Sprite2D
	_du(quan_tie != null and quan_tie.texture != null, "热泉喷口挂 ReQuanTie 贴图精灵")
	if quan_tie != null and quan_tie.texture != null:
		var zhi_jing2 := quan_tie.scale.x * float(quan_tie.texture.get_width())
		_du(absf(zhi_jing2 - 2.0 * 46.0) < 4.0, "热泉贴图缩放对齐原占位直径 92px（实际 %.0f）" % zhi_jing2)
	_du(yan.is_in_group(&"re_quan_yan"), "热泉喷口仍进 re_quan_yan 组（YuNpc 扫描源）")
	yan.queue_free()
	# 宝箱：贴图接线（_tie 挂上），贴图缺失回退程序绘制分支仍在源码
	var bao: Node2D = load("res://scripts/shi_jian_bao_xiang.gd").new()
	add_child(bao)
	_du((bao.get("_tie") as Texture2D) != null, "宝箱 _tie 贴图已加载")
	bao.queue_free()
	# 精英巢：贴图态 + 冷却期 modulate 暗淡逻辑
	var chao_ji_ben := load("res://scripts/jing_ying_chao.gd")
	var yin: Node2D = chao_ji_ben.ChaoYin.new()
	add_child(yin)
	_du((yin.get("_tie") as Texture2D) != null, "精英巢 ChaoYin 贴图已加载")
	yin.call(&"she_leng_que", true)
	_du(yin.get("leng_que") == true and yin.modulate == chao_ji_ben.ChaoYin.LENG_QUE_AN,
			"精英巢冷却期 modulate 调暗（LENG_QUE_AN）")
	yin.call(&"she_leng_que", false)
	_du(yin.modulate == Color.WHITE, "精英巢解除冷却恢复原色")
	yin.queue_free()
	# 回退分支仍在源码（贴图缺失时程序绘制兜底，不炸）
	var kuang_yuan := FileAccess.get_file_as_string("res://scripts/zhen_zhu_kuang.gd")
	var yan_yuan := FileAccess.get_file_as_string("res://scripts/re_quan_yan.gd")
	var bao_yuan := FileAccess.get_file_as_string("res://scripts/shi_jian_bao_xiang.gd")
	var chao_yuan := FileAccess.get_file_as_string("res://scripts/jing_ying_chao.gd")
	_du(kuang_yuan.contains("KuangKe"), "珍珠矿保留 KuangKe 程序绘制回退分支")
	_du(yan_yuan.contains("YanQuan"), "热泉保留 YanQuan 程序绘制回退分支")
	_du(bao_yuan.contains("draw_rect(Rect2(-34"), "宝箱保留程序绘制回退分支")
	_du(chao_yuan.contains("draw_arc"), "精英巢保留程序绘制回退分支")
	await get_tree().process_frame


# 假吃者：只记录直伤通道收到的反伤（bei_chi 走 shou_zhi_jie_shang）
class JiaChiZhe extends Node2D:
	var fan_shang := 0.0
	var fan_shang_ji_shu := 0

	func shou_zhi_jie_shang(liang: float) -> void:
		fan_shang += liang
		fan_shang_ji_shu += 1
