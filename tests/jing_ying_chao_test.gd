extends Node2D
# 批次 54（2026-12-06）区域精英巢验收场景；批次 78（2026-12-09）适配裁鱼口径：
# 无鱼区（0/2/3/5/6）删巢出表，精英表只剩 4 个有鱼区（1/4/7/8，pian 非连续），
# 全部遍历改按 JING_YING_YU_ZU 现存键，巢位查找改 _zhao_chao（不再按数组下标=区号）。
# A 巢配置齐全：JING_YING_YU_ZU 表内区每区一条、全部 ∈ HAI_QU_YU_ZU 对应海区、资源可加载；
#   布点表内 4 巢单槽结构齐全，巢点落在所属海区内且确定性；无鱼区无巢。
# B 精英强化参数区间：体型 = 鱼种等级 × 1.3~1.5（纯函数夹取 + 实体落位）；游速 = 鱼种上限 ×1.2；
#   鱼王口径强化三证（yu_wang / 组成员 / 推挤层开启）。
# C 击杀掉落与冷却：掉落量 8~15 全覆盖；击杀结算掉珍珠 + 图鉴标记 + 巢穴 90 秒冷却；冷却归零重置。
# D 同区唯一：表内区同时各 1 只（总数 4、逐区 1）；占用槽位再生成被拒绝。
# E 旧存档默认值兼容：无 yi_sha_jing_ying 键的旧档读回空表不炸；写档带上新键；坏值剔除。
# F 成就奖励发放：表内区全猎杀自动发 lie_sha_jing_ying（+15 珍珠），重复不重发；跨局读档不重发。
# G 次件渲染：成就页形态卡/新成就卡带珍珠奖励徽标（未领/已领区分 + 猎杀精英 x/y 进度）；
#   图鉴精英鱼卡带「精英巢：驻守中/已猎杀」标记。
# H 批次55：体型显眼下限（视觉倍率层 ≥ max(绝对下限, 区普通成鱼最大体型 ×1.6)，血量口径不动）
#   + 常驻金色罩身光环（增益环变体层：挂上 / gen_sui 跟随 / 随死亡消失 / 重生重挂 / 到阈值自动续挂；
#     淡光环罩身可见层：挂本体 / 金色 / 直径随体型 / 死亡同收 / 重生重挂 / 续期不重建）。
# 全部断言在 _ready 单帧内完成（_process 尚未介入，巡巢不会干扰）；存档走临时路径；随机种子锁死。

const CUN_JIAO_BEN := preload("res://scripts/cun_dang.gd")
const CHAO_JIAO_BEN := preload("res://scripts/jing_ying_chao.gd")

const LIN_SHI_DANG := "user://jing_ying_chao_cun_dang.json"

var cuo_wu_shu := 0
var ce_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		push_error("断言失败：%s" % shuo_ming)


func _jing_ying_pian_zu() -> Array:
	# 批次 78：表内精英区（裁掉五区无鱼区后 4 区，pian 非连续）
	return CunDang.JING_YING_YU_ZU.keys()


func _zhao_chao(guan: Node2D, pian: int) -> Dictionary:
	# 批次 78：巢位按区号查找（删巢后数组下标 ≠ 区号）
	for chao in guan.chao_men:
		if int(chao["pian"]) == pian:
			return chao
	return {}


func _jie_shu() -> void:
	if cuo_wu_shu == 0:
		print("CE_JING_YING_CHAO OK=1（共 %d 断言，失败 0）" % ce_shu)
	else:
		print("CE_JING_YING_CHAO OK=0（共 %d 断言，失败 %d）" % [ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（区域精英巢：巢配置/强化参数/掉落冷却/同区唯一/旧档兼容/成就发放/渲染徽标/精英显眼与光环）"
			% [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(1 if cuo_wu_shu > 0 else 0)


func _ready() -> void:
	CunDang.lu_jing = LIN_SHI_DANG
	CunDang.zai_ru()
	CunDang.yi_sha_jing_ying.clear()
	CunDang.yi_ling_cheng_jiu.clear()
	CunDang.zhen_zhu_shu = 0
	var guan: Node2D = CHAO_JIAO_BEN.new()
	guan.name = "JingYingChaoCeShi"
	guan.rng.seed = 5400  # 种子锁死：布点偏移与掉落掷骰可复现
	add_child(guan)
	_ce_chao_pei_zhi_qi_quan(guan)
	_ce_qiang_hua_qu_jian(guan)
	_ce_diao_luo_yu_leng_que(guan)
	_ce_tong_qu_wei_yi(guan)
	_ce_jiu_dang_jian_rong(guan)
	_ce_cheng_jiu_fa_fang(guan)
	_ce_ci_jian_xuan_ran()
	_ce_pi_ci_55(guan)
	_jie_shu()


# —— A 巢配置齐全 ——

func _ce_chao_pei_zhi_qi_quan(guan: Node2D) -> void:
	_du(CunDang.JING_YING_YU_ZU.size() == 4, "精英鱼表覆盖 4 个有鱼区（批次 78 裁减后，实际 %d）" % CunDang.JING_YING_YU_ZU.size())
	for pian in _jing_ying_pian_zu():
		var id: StringName = CunDang.JING_YING_YU_ZU[pian]
		_du(CunDang.HAI_QU_YU_ZU.get(pian, []).has(id),
				"精英鱼 %s ∈ 海区 %d 专属鱼表" % [id, pian])
		var zi_yuan := load("res://data/yuzhong/%s.tres" % id)
		_du(zi_yuan != null and int(zi_yuan.qu_yu) == pian, "资源 %s qu_yu=海区 %d" % [id, pian])
	# 批次 78：无鱼区（0/2/3/5/6）删巢不铺
	var chao_pians := {}
	for chao in guan.chao_men:
		chao_pians[int(chao["pian"])] = true
	for pian in [0, 2, 3, 5, 6]:
		_du(not chao_pians.has(pian), "无鱼区 %d 已删巢（批次 78 裁减）" % pian)
	_du(guan.chao_men.size() == 4, "布点后表内 4 巢单槽结构齐全（实际 %d）" % guan.chao_men.size())
	for chao in guan.chao_men:
		var pian := int(chao["pian"])
		_du(guan._hai_qu_pian(chao["dian"]) == pian, "海区 %d 巢点落在所属海区内" % pian)
		_du(chao["jing_ying"] == null and float(chao["leng_que_sheng_yu"]) == 0.0,
				"海区 %d 巢初始为空槽、无冷却（开局即常驻）" % pian)
		var dian: Vector2 = guan.chao_dian(pian)
		_du(dian == guan.chao_dian(pian), "海区 %d 巢点确定性（两次计算一致）" % pian)


# —— B 精英强化参数区间 ——

func _ce_qiang_hua_qu_jian(guan: Node2D) -> void:
	# 纯函数夹取：1.3~1.5 窗口原样、越界回夹
	for pian in _jing_ying_pian_zu():
		var zhong: YuZhong = guan._jing_ying_yu_zhong(pian)
		_du(zhong != null, "海区 %d 精英鱼种可加载" % pian)
		if zhong == null:
			continue
		var ji := int(zhong.dengji)
		_du(absf(CHAO_JIAO_BEN.jing_ying_ti_xing(ji, 1.3) - float(ji) * 1.3) < 0.001,
				"纯函数下限 = 鱼种等级 ×1.3")
		_du(absf(CHAO_JIAO_BEN.jing_ying_ti_xing(ji, 1.5) - float(ji) * 1.5) < 0.001,
				"纯函数上限 = 鱼种等级 ×1.5")
		_du(absf(CHAO_JIAO_BEN.jing_ying_ti_xing(ji, 0.1) - float(ji) * 1.3) < 0.001,
				"纯函数越界下夹回 1.3")
		_du(absf(CHAO_JIAO_BEN.jing_ying_ti_xing(ji, 9.0) - float(ji) * 1.5) < 0.001,
				"纯函数越界上夹回 1.5")
	# 实体落位：表内 4 巢重置后逐条核对体型/游速/身份
	guan.qiang_zhi_ti_xing_bei = 1.4
	for pian in _jing_ying_pian_zu():
		guan.sheng_jing_ying(_zhao_chao(guan, pian))
		var yu: YuNpc = _zhao_chao(guan, pian)["jing_ying"]
		_du(yu != null, "海区 %d 精英实体已常驻" % pian)
		if yu == null:
			continue
		var xia := float(int(guan._jing_ying_yu_zhong(pian).dengji)) * 1.3 - 0.001
		var shang := float(int(guan._jing_ying_yu_zhong(pian).dengji)) * 1.5 + 0.001
		_du(yu.tixing >= xia and yu.tixing <= shang,
				"海区 %d 精英体型 %.2f ∈ [%.2f, %.2f]（×1.3~1.5）" % [pian, yu.tixing, xia, shang])
		_du(absf(yu.sudu - float(guan._jing_ying_yu_zhong(pian).sudu_fanwei.y) * 1.2) < 0.01,
				"海区 %d 精英游速 = 鱼种上限 ×1.2（%.1f）" % [pian, yu.sudu])
		_du(yu.yu_wang, "海区 %d 精英已置鱼王口径身份（不可整吞/不逃跑锁仇/残血败退）" % pian)
		_du(yu.is_in_group("yu_wang"), "海区 %d 精英在 yu_wang 组" % pian)
		var tui := yu.get_node_or_null("BossPengZhuangQu") as Area2D
		_du(tui != null and tui.monitoring, "海区 %d 精英推挤层已开启" % pian)
	# 占用槽位再调 sheng_jing_ying 被拒：同区唯一（结构性；批次 78 用表内区 4）
	var jiu: YuNpc = _zhao_chao(guan, 4)["jing_ying"]
	guan.sheng_jing_ying(_zhao_chao(guan, 4))
	_du(_zhao_chao(guan, 4)["jing_ying"] == jiu, "占用槽位再调 sheng_jing_ying 不加鱼（同区唯一）")


# —— C 击杀掉落与冷却 ——

func _ce_diao_luo_yu_leng_que(guan: Node2D) -> void:
	# 掉落区间 8~15 + 覆盖宽度
	guan.qiang_zhi_diao_luo = -1.0
	var zui_xiao := 99
	var zui_da := 0
	for _i in 300:
		var diao := int(guan.diao_luo_shu())
		zui_xiao = mini(zui_xiao, diao)
		zui_da = maxi(zui_da, diao)
		_du(diao >= CHAO_JIAO_BEN.DI_DIAO_XIA and diao <= CHAO_JIAO_BEN.DI_DIAO_SHANG,
				"掉落量 %d ∈ [%d, %d]" % [diao, CHAO_JIAO_BEN.DI_DIAO_XIA, CHAO_JIAO_BEN.DI_DIAO_SHANG])
	_du(zui_da - zui_xiao >= 6, "掉落区间覆盖宽度 ≥6（min %d / max %d）" % [zui_xiao, zui_da])
	# 击杀结算：真掉珍珠 + 图鉴标记 + 90 秒冷却（批次 78 用表内区 1）
	guan.qiang_zhi_diao_luo = 10.0
	CunDang.zhen_zhu_shu = 0
	var qian := CunDang.zhen_zhu_shu
	var yu0: YuNpc = _zhao_chao(guan, 1)["jing_ying"]
	yu0.si_le = true  # 模拟鱼王残血败退置位（真实路径 _yu_wang_bai_tui 同款置位）
	guan.geng_xin(0.0)
	_du(CunDang.zhen_zhu_shu == qian + 10, "击杀结算珍珠 +10（余额 %d）" % CunDang.zhen_zhu_shu)
	_du(guan.diao_luo_shi_jian == 10, "结算观察口记录掉落量")
	_du(CunDang.yi_sha_jing_ying.has(1), "图鉴精英标记：海区 1 已进猎杀记档")
	_du(absf(float(_zhao_chao(guan, 1)["leng_que_sheng_yu"]) - CHAO_JIAO_BEN.CHAO_LENG_QUE) < 0.001,
			"巢穴进 %d 秒冷却" % int(CHAO_JIAO_BEN.CHAO_LENG_QUE))
	_du(_zhao_chao(guan, 1)["jing_ying"] == null, "结算后槽位清空")
	# 冷却倒数：89.9 秒内不重置，补 0.1 秒归零重置
	guan.geng_xin(89.9)
	_du(_zhao_chao(guan, 1)["jing_ying"] == null, "冷却未到不重置精英")
	guan.geng_xin(0.1)
	var xin: YuNpc = _zhao_chao(guan, 1)["jing_ying"]
	_du(xin != null and not xin.si_le, "冷却归零精英重置常驻")
	_du(absf(float(_zhao_chao(guan, 1)["leng_que_sheng_yu"])) < 0.001, "重置后冷却清零")
	# 同区重复猎杀不掉档（第一只已记 1），掉珍珠照常
	xin.si_le = true
	guan.geng_xin(0.0)
	_du(CunDang.yi_sha_jing_ying.count(1) == 1, "同区重复猎杀不重复记档")
	_du(CunDang.zhen_zhu_shu == qian + 20, "重复猎杀掉珍珠照常入账（余额 %d）" % CunDang.zhen_zhu_shu)
	# 恢复常驻：清冷却重置，供 D 组同区唯一断言
	_zhao_chao(guan, 1)["leng_que_sheng_yu"] = 0.0
	guan.geng_xin(0.0)
	_du(_zhao_chao(guan, 1)["jing_ying"] != null, "C 组收尾恢复海区 1 常驻")


# —— D 同区唯一 ——

func _ce_tong_qu_wei_yi(guan: Node2D) -> void:
	var an_qu: Dictionary = {}
	var zong := 0
	for chao in guan.chao_men:
		var yu = chao["jing_ying"]
		if yu == null or not is_instance_valid(yu) or (yu as YuNpc).si_le:
			continue
		zong += 1
		var pian: int = guan._hai_qu_pian((yu as YuNpc).global_position)
		an_qu[pian] = int(an_qu.get(pian, 0)) + 1
	_du(zong == CunDang.JING_YING_YU_ZU.size(), "同一时间全场精英总数 4（实际 %d）" % zong)
	for pian in _jing_ying_pian_zu():
		_du(int(an_qu.get(pian, 0)) == 1, "海区 %d 同区唯一（%d 只）" % [pian, int(an_qu.get(pian, 0))])


# —— E 旧存档默认值兼容 ——

func _ce_jiu_dang_jian_rong(_guan: Node2D) -> void:
	# 旧档：无 yi_sha_jing_ying 键（批次 53 及以前的 JSON）→ 读回空表不炸
	var jiu_dang := {
		"ban_ben": CunDang.BAN_BEN,
		"sheng_li_ci_shu": 3,
		"cheng_jiu_zhi": 25,
		"zhen_zhu_shu": 44,
		"yi_ling_cheng_jiu": ["kai_kuang_10"],
		"last_ri_qi": "2026-12-05",
		"dang_qian_xing_tai": "ao_tu_wo_niu_yu",
	}
	CunDang.lu_jing = LIN_SHI_DANG
	var wen_jian := FileAccess.open(LIN_SHI_DANG, FileAccess.WRITE)
	wen_jian.store_string(JSON.stringify(jiu_dang))
	wen_jian.close()
	CunDang.zai_ru()
	_du(CunDang.yi_sha_jing_ying.is_empty(), "旧档缺新键：精英猎杀记档读回空表")
	_du(CunDang.zhen_zhu_shu == 44, "旧档其余字段照常还原（余额 %d）" % CunDang.zhen_zhu_shu)
	_du(CunDang.yi_ling_cheng_jiu.has(&"kai_kuang_10"), "旧档其余字段照常还原（已领成就）")
	CunDang.bao_cun()
	_du(_wen_jian_bao_han_xin_jian(), "读旧档后写档带上新键")
	# 坏值剔除：越界/非数字混在数组里
	var huai_dang := jiu_dang.duplicate()
	huai_dang["yi_sha_jing_ying"] = [0, 99, -3, "x", 4, 4]
	wen_jian = FileAccess.open(LIN_SHI_DANG, FileAccess.WRITE)
	wen_jian.store_string(JSON.stringify(huai_dang))
	wen_jian.close()
	CunDang.zai_ru()
	_du(CunDang.yi_sha_jing_ying.size() == 2, "坏值剔除只留合法项（实际 %d）" % CunDang.yi_sha_jing_ying.size())
	_du(CunDang.yi_sha_jing_ying.has(0) and CunDang.yi_sha_jing_ying.has(4), "合法项保留且去重")


func _wen_jian_bao_han_xin_jian() -> bool:
	var wen_jian := FileAccess.open(LIN_SHI_DANG, FileAccess.READ)
	if wen_jian == null:
		return false
	var wen := wen_jian.get_as_text()
	wen_jian.close()
	return wen.contains("yi_sha_jing_ying")


# —— F 成就奖励发放 ——

func _ce_cheng_jiu_fa_fang(guan: Node2D) -> void:
	# 重建干净档：先把 E 组读回的状态清掉
	CunDang.yi_sha_jing_ying.clear()
	CunDang.yi_ling_cheng_jiu.clear()
	CunDang.zhen_zhu_shu = 0
	_du(int(CunDang.CHENG_JIU_ZHEN_ZHU[&"lie_sha_jing_ying"]) == 15, "成就表：猎杀精英奖励 15 颗珍珠")
	_du(CunDang.CHENG_JIU_MING.has(&"lie_sha_jing_ying"), "成就表：猎杀精英有显示名")
	# 首杀记档 + 未满全部表内区不发成就（槽位手动置空让 8 区重置，与数据层断言互不干扰）
	_zhao_chao(guan, 8)["jing_ying"] = null
	guan.geng_xin(0.0)
	var qian := CunDang.zhen_zhu_shu
	_du(CunDang.ji_sha_jing_ying(8), "海区 8 首杀记档返回 true")
	_du(not CunDang.yi_ling_cheng_jiu.has(&"lie_sha_jing_ying"), "未满全部表内区不发成就")
	# 剩余表内区补满 → 自动发 +15
	for pian in _jing_ying_pian_zu():
		if pian == 8:
			continue
		_du(CunDang.ji_sha_jing_ying(pian), "海区 %d 首杀记档返回 true" % pian)
	_du(CunDang.yi_ling_cheng_jiu.has(&"lie_sha_jing_ying"), "表内区全猎杀自动发猎杀精英成就")
	_du(CunDang.zhen_zhu_shu == qian + 15, "成就奖励 +15 珍珠入账（余额 %d）" % CunDang.zhen_zhu_shu)
	_du(not CunDang.ji_sha_jing_ying(1), "同区重复猎杀记档返回 false")
	_du(CunDang.zhen_zhu_shu == qian + 15, "防重发：重复触发 0 入账")
	# 跨局读档不重发
	CunDang.bao_cun()
	CunDang.zai_ru()
	_du(CunDang.yi_sha_jing_ying.size() == CunDang.JING_YING_YU_ZU.size(), "跨局读档：表内区猎杀记档还原")
	_du(not CunDang.ji_sha_jing_ying(4), "跨局读档后同区记档仍幂等")
	_du(CunDang.zhen_zhu_shu == qian + 15, "跨局读档后成就不重发（余额 %d）" % CunDang.zhen_zhu_shu)


# —— G 次件渲染：成就页珍珠徽标 + 图鉴精英标记 ——

func _ce_ci_jian_xuan_ran() -> void:
	# G1 未领态：清状态后实例化成就页
	CunDang.yi_sha_jing_ying.clear()
	CunDang.yi_ling_cheng_jiu.clear()
	var ye := (load("res://scenes/ChengJiu.tscn") as PackedScene).instantiate()
	add_child(ye)
	var wen_ben: Array[String] = []
	_zou_biao_qian(ye.get_node("GunDong/WangGe"), wen_ben)
	_du(_zu_biao_qian_duo(wen_ben, "珍珠") >= CunDang.suo_you_xing_tai().size() + CunDang.CHENG_JIU_MING.size(),
			"成就页每张形态卡 + 新成就卡都有珍珠奖励徽标（实得 %d）" % _zu_biao_qian_duo(wen_ben, "珍珠"))
	_du(_zu_biao_qian_duo(wen_ben, "奖励 15 珍珠") >= 2,
			"「奖励 15 珍珠」未领态可见（猎杀精英 + 单局连击同额）")
	_du(_zu_biao_qian_duo(wen_ben, "猎杀精英 0 / 4") == 1, "新成就卡展示「猎杀精英 0 / 4」进度")
	_du(_zu_biao_qian_duo(wen_ben, "已领奖励 ✓") == 0, "未领态无「已领奖励 ✓」")
	ye.queue_free()
	# G2 已领态：表内区标记 + 已领成就后再刷
	CunDang.yi_sha_jing_ying.clear()
	for pian in _jing_ying_pian_zu():
		CunDang.yi_sha_jing_ying.append(pian)
	CunDang.yi_ling_cheng_jiu.append(&"lie_sha_jing_ying")
	ye = (load("res://scenes/ChengJiu.tscn") as PackedScene).instantiate()
	add_child(ye)
	wen_ben.clear()
	_zou_biao_qian(ye.get_node("GunDong/WangGe"), wen_ben)
	_du(_zu_biao_qian_duo(wen_ben, "已领奖励 ✓ 15 珍珠") == 1, "表内区全猎杀后徽标转已领态")
	_du(_zu_biao_qian_duo(wen_ben, "猎杀精英 4 / 4") == 1, "新成就卡进度 4/4")
	_du(_zu_biao_qian_duo(wen_ben, "猎杀精英 0 / 4") == 0, "已领态不回退进度")
	ye.queue_free()
	# G3 图鉴精英标记
	CunDang.yi_sha_jing_ying.clear()
	var tu := (load("res://scenes/TuJian.tscn") as PackedScene).instantiate()
	add_child(tu)
	tu.call("_qie_huan", &"yu")
	var tu_wen: Array[String] = []
	_zou_biao_qian(tu.get_node("GunDong/WangGe"), tu_wen)
	_du(_zu_biao_qian_duo(tu_wen, "精英巢：驻守中") == CunDang.JING_YING_YU_ZU.size(),
			"图鉴表内区精英鱼卡带「驻守中」标记（实得 %d）" % _zu_biao_qian_duo(tu_wen, "精英巢：驻守中"))
	_du(_zu_biao_qian_duo(tu_wen, "精英巢：已猎杀") == 0, "未猎杀时无「已猎杀」标记")
	CunDang.yi_sha_jing_ying = [1] as Array[int]
	tu.call("_qie_huan", &"yu")
	tu_wen.clear()
	_zou_biao_qian(tu.get_node("GunDong/WangGe"), tu_wen)
	_du(_zu_biao_qian_duo(tu_wen, "精英巢：已猎杀") == 1, "猎杀后该区精英卡转「已猎杀」")
	_du(_zu_biao_qian_duo(tu_wen, "精英巢：驻守中") == CunDang.JING_YING_YU_ZU.size() - 1, "其余表内区仍「驻守中」")
	tu.queue_free()


func _zou_biao_qian(gen: Node, wen_ben: Array[String]) -> void:
	# 深度遍历收 Label 文案（成就页/图鉴网格通用）
	for zi in gen.get_children():
		if zi is Label:
			wen_ben.append(String((zi as Label).text))
		_zou_biao_qian(zi, wen_ben)


func _zu_biao_qian_duo(wen_ben: Array[String], guan_jian: String) -> int:
	var shu := 0
	for wen in wen_ben:
		if wen.contains(guan_jian):
			shu += 1
	return shu


# —— H 批次55：体型显眼下限 + 常驻金色罩身光环（增益环变体层 + 淡光环罩身可见层）——

func _ce_pi_ci_55(guan: Node2D) -> void:
	# H1 纯函数口径：下限 = max(绝对下限常量, 区普通成鱼最大体型 × 1.6)——两口径取更显眼的
	_du(absf(CHAO_JIAO_BEN.shi_jue_xia_xian(1) - CHAO_JIAO_BEN.SHI_JUE_BEI_JUE_DUI) < 0.001,
			"小鱼区兜底：区最大=1 时下限取绝对下限常量")
	_du(absf(CHAO_JIAO_BEN.shi_jue_xia_xian(9) - CHAO_JIAO_BEN.SHI_JUE_BEI_QU * 9.0) < 0.001,
			"大鱼区更显眼：区最大=9 时 1.6× 口径压过绝对下限")
	var qu_da: int = guan.qu_cheng_yu_zui_da(4)
	_du(qu_da == 4, "海区 4 普通成鱼最大体型 = 区专属鱼表最大鱼种等级（实际 %d）" % qu_da)
	# H2 实体落位：表内区精英视觉体型 ≥ 下限；血量口径不动（批次54「区等级+2」战力不变式）
	for pian in _jing_ying_pian_zu():
		var yu: YuNpc = _zhao_chao(guan, pian)["jing_ying"]
		_du(yu != null and not yu.si_le, "海区 %d 精英健在（承接 B~G 组状态）" % pian)
		if yu == null:
			continue
		var ji := int(guan._jing_ying_yu_zhong(pian).dengji)
		var qu_zui: int = guan.qu_cheng_yu_zui_da(pian)
		var xia_xian := CHAO_JIAO_BEN.shi_jue_xia_xian(qu_zui)
		var bei_shi := yu.ti_xing_shi_jue_bei
		_du(yu.tixing * bei_shi >= xia_xian - 0.001,
				"海区 %d 视觉体型 %.2f ≥ 下限 %.2f（视觉倍率 %.3f）" % [pian, yu.tixing * bei_shi, xia_xian, bei_shi])
		_du(absf(bei_shi - CHAO_JIAO_BEN.shi_jue_fang_da_bei(ji, 1.4, qu_zui)) < 0.001,
				"海区 %d 视觉倍率与纯函数一致（bei=1.4）" % pian)
		_du(yu.tixing >= float(ji) * 1.3 - 0.001 and yu.tixing <= float(ji) * 1.5 + 0.001,
				"海区 %d 血量口径不变式：%.2f ∈ ×1.3~1.5（战力不动）" % [pian, yu.tixing])
		_du(absf(yu.scale.x - ZhangBen.ti_xing_dao_chi_du(yu.tixing) * yu.xing_xiang_bi * bei_shi) < 0.001,
				"海区 %d 缩放含视觉放大层（视觉/碰撞体感同步）" % pian)
		_du(yu.yu_wang, "海区 %d 鱼王口径未被体型变化破坏（不可整吞等）" % pian)
	# H3 光环挂上：金色 / 循环常驻 / gen_sui 跟随 / 半径随体型
	for pian in _jing_ying_pian_zu():
		var yu: YuNpc = _zhao_chao(guan, pian)["jing_ying"]
		if yu == null:
			continue
		var huan: Node2D = _zhao_chao(guan, pian)["guang_huan"]
		_du(huan != null and is_instance_valid(huan), "海区 %d 精英已挂罩身光环" % pian)
		if huan == null:
			continue
		_du(String(huan.get_meta(&"texiao_key")) == String(CHAO_JIAO_BEN.GUANG_HUAN_JIAN),
				"海区 %d 光环用批次51 增益环资源键" % pian)
		_du(huan.loop, "海区 %d 光环循环播放（常驻持续型不闪断）" % pian)
		_du(huan.modulate.is_equal_approx(CHAO_JIAO_BEN.GUANG_HUAN_SE), "海区 %d 光环金色" % pian)
		var bao: Node2D = huan.get_parent() as Node2D
		_du(bao != null and bao.get(&"mu_biao") == yu, "海区 %d 光环 gen_sui 跟随精英本体" % pian)
		var mu_kuan := yu.ti_chang() * CHAO_JIAO_BEN.GUANG_HUAN_BEI
		_du(absf(huan.effect_scale - mu_kuan / TeXiaoKu.XIN_KU_JI_ZHUN) < 0.01,
				"海区 %d 光环半径随体型（目标宽 %.0f = 体长 × %.1f）" % [pian, mu_kuan, CHAO_JIAO_BEN.GUANG_HUAN_BEI])
		# 淡光环罩身可见层：批次27 bo_dan_guang_huan 静态金环（增益环程序特效是脉冲碎光，肉眼罩身靠这层）
		var dan: Sprite2D = yu.get_meta(&"dan_guang_huan_" + String(CHAO_JIAO_BEN.GUANG_HUAN_DAN_BIAN), null)
		_du(dan is Sprite2D and is_instance_valid(dan) and not dan.is_queued_for_deletion(),
				"海区 %d 罩身淡光环已挂（常驻可见层）" % pian)
		if dan is Sprite2D and is_instance_valid(dan):
			_du(dan.get_parent() == yu, "海区 %d 淡光环挂本体随行（子节点零成本跟随）" % pian)
			var dan_kuan := float((dan.texture.get_width() if dan.texture != null else 0)) * dan.scale.x
			_du(absf(dan_kuan - mu_kuan) < 2.0,
					"海区 %d 淡光环直径随体型（%.0f ≈ 体长 × %.1f）" % [pian, dan_kuan, CHAO_JIAO_BEN.GUANG_HUAN_BEI])
			_du(absf(dan.modulate.r - CHAO_JIAO_BEN.GUANG_HUAN_SE.r) < 0.01 \
					and absf(dan.modulate.g - CHAO_JIAO_BEN.GUANG_HUAN_SE.g) < 0.01,
					"海区 %d 淡光环金色（与增益环变体同色）" % pian)
	# H4 光环随死亡消失 → 重生后新鱼重新挂（增益环层 + 淡光环层同收同挂；批次 78 用表内区 1）
	guan.qiang_zhi_diao_luo = 0.0  # 结算掉落直取 0，不动珍珠余额
	var chao0: Dictionary = _zhao_chao(guan, 1)
	var jiu_yu: YuNpc = chao0["jing_ying"]
	var jiu_huan: Node2D = chao0["guang_huan"]
	var jiu_dan: Sprite2D = jiu_yu.get_meta(&"dan_guang_huan_" + String(CHAO_JIAO_BEN.GUANG_HUAN_DAN_BIAN), null)
	jiu_yu.si_le = true
	guan.geng_xin(0.0)
	_du(chao0["guang_huan"] == null, "精英死亡：光环随结算消失（槽位引用清空）")
	_du(float(chao0["guang_huan_sheng_yu"]) == 0.0, "精英死亡：光环寿命计数清零")
	_du(jiu_huan != null and is_instance_valid(jiu_huan), "旧光环节点已置停（平滑淡出中）")
	_du(chao0["dan_huan"] == null, "精英死亡：淡光环层槽位引用同清")
	_du(jiu_dan != null and jiu_dan.is_queued_for_deletion(), "旧罩身淡光环已随结算释放")
	chao0["leng_que_sheng_yu"] = 0.0
	guan.geng_xin(0.0)
	var xin_yu: YuNpc = chao0["jing_ying"]
	_du(xin_yu != null and xin_yu != jiu_yu, "冷却归零精英重生（新鱼）")
	var xin_huan: Node2D = chao0["guang_huan"]
	_du(xin_huan != null and is_instance_valid(xin_huan), "重生后新鱼重新挂光环")
	if xin_huan != null:
		_du((xin_huan.get_parent() as Node2D).get(&"mu_biao") == xin_yu, "新光环跟随新精英")
	var xin_dan: Sprite2D = xin_yu.get_meta(&"dan_guang_huan_" + String(CHAO_JIAO_BEN.GUANG_HUAN_DAN_BIAN), null)
	_du(xin_dan is Sprite2D and is_instance_valid(xin_dan) and xin_dan.get_parent() == xin_yu,
			"重生新鱼重新挂罩身淡光环")
	# H5 寿命到阈值自动续挂（常驻不闪断，两层都活着）
	chao0["guang_huan_sheng_yu"] = CHAO_JIAO_BEN.GUANG_HUAN_XU
	guan.geng_xin(0.0)
	_du(absf(float(chao0["guang_huan_sheng_yu"]) - CHAO_JIAO_BEN.GUANG_HUAN_DUAN) < 0.001,
			"寿命到阈值自动续挂（单段寿命复位 %.1f 秒）" % CHAO_JIAO_BEN.GUANG_HUAN_DUAN)
	_du(chao0["guang_huan"] != null and is_instance_valid(chao0["guang_huan"]), "续挂后光环仍有效")
	_du(chao0["dan_huan"] != null and is_instance_valid(chao0["dan_huan"]) \
			and not (chao0["dan_huan"] as Sprite2D).is_queued_for_deletion(),
			"续挂后罩身淡光环仍有效（续期不重建不闪断）")
