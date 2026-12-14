extends Node2D
# 批次 76（2026-12-09）裁减无作用 NPC 鱼种验收场景。
# 玩家反馈：把没有技能、作用不大的 NPC 鱼删掉，优先新图鉴里没作用的鱼。
# 裁决：四维全空（无技能行为/无任务依赖/无经济食谱作用/无收集价值）的只有幽光晶蝶鱼一条——
#   qun_you 群游机制由微光群游鱼继续承载，删它不灭任何玩法；其余 11 条区域鱼全部挂着
#   精英巢/海区集齐/独区代表/迁徙大军/boss 护卫/专属行为之一，一律保留（宁缺毋滥）。
# A 下表钉死：幽光晶蝶鱼从刷鱼池（Main.tscn）/图鉴 YU_KA/区域鱼表/收录奖励表全部移除，
#   数据 tres 保留在 data/yuzhong 不物理删除（防回滚），图鉴卡 path 全部可加载（无悬空引用）。
# B 旧档兼容：含幽光晶蝶鱼收录 id/已领奖励 id 的存档读档不崩，残留 id 被忽略——
#   海区集齐按裁减后的表判定、九区通吃按 11 条判定、收录发放口对已删 id 返回 false。
# C 保留鱼种不受影响：qun_you 群游小队仍一队落水、du_ci 反伤仍触发、
#   三条能力鱼（电鳗/狮子鱼/旗鱼）neng_li 挂载仍在。
# D 鱼潮/迁徙/boss 引用鱼种全保留：迁徙核心巡游鱼/利维坦护卫灯笼鱼/专属技四模块/无尽三 boss。
# E 精英巢口径：表内区精英仍齐且全部来自本区专属鱼表（批次 78 裁减后 4 巢，无鱼区出表）。
# 存档走临时路径；随机种子锁死；不入树节点 quit 前 free。

const YU_QUN_JIAO_BEN := preload("res://scripts/yu_qun.gd")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")
const YU_NPC_JIAO_BEN := preload("res://scripts/yu_npc.gd")

const SHAN_YU := &"you_guang_jing_die_yu"  # 被裁鱼种（唯一）
const LIN_SHI_DANG := "user://ce_pi_ci76_cai_yu_cun_dang.json"

# 批次 41 区域专属鱼（批次 76 裁减后 11 条，id → pian）
const XIN_YU_ZU := {
	&"mao_lian_ti_dao_yu": 0, &"wei_guang_qun_yu": 1, &"shan_hu_du_wei_yu": 1,
	&"zhong_lou_deng_yu": 2, &"ying_guang_dong_nian": 3, &"re_quan_pen_kou_yu": 4,
	&"he_xin_xun_you_yu": 4, &"ying_guang_sen_lin_yu": 5, &"bao_ku_shou_wei_yu": 6,
	&"jing_ci_du_wei_yu": 7, &"mang_yan_ji_yu": 8,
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
	CunDang.lu_jing = LIN_SHI_DANG
	CunDang.zai_ru()
	ZhangBen.chong_zhi()
	await _du_ce_shi()
	var hao := cuo_wu_shu == 0
	print("CE_PI_CI76_CAI_YU OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（批次 76 裁鱼）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	print("=== A 被裁鱼种全部下表 ===")
	_ce_xia_biao()
	print("=== B 旧档兼容 ===")
	_ce_jiu_dang()
	print("=== C 保留鱼种不受影响 ===")
	await _ce_qun_you()
	await _ce_du_ci()
	_ce_neng_li_gua_zai()
	print("=== D 鱼潮/迁徙/boss 引用全保留 ===")
	_ce_yin_yong_bao_liu()
	print("=== E 精英巢口径 ===")
	_ce_jing_ying()


func _ce_xia_biao() -> void:
	# 刷鱼池：Main.tscn 源码不再引用被裁鱼种（ext_resource + 鱼池数组两处都断）
	var zhu_yuan := FileAccess.get_file_as_string("res://scenes/Main.tscn")
	_du(not zhu_yuan.contains("41_jingdie"), "Main.tscn 刷鱼池已移除幽光晶蝶鱼（无 41_jingdie 引用）")
	# 批次 78：锚链剃刀鱼等 6 条轻作用区域鱼已裁，抽查接线改用保留鱼
	_du(zhu_yuan.contains("41_mangyan") and zhu_yuan.contains("41_shandu"),
			"Main.tscn 其余区域鱼接线完好（抽查保留鱼两条）")
	# 图鉴：YU_KA 不再显示被裁鱼种，其余 22 张卡全部指向真实存在的资源（无悬空引用）
	var ka_ji := {}
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		ka_ji[ka["id"]] = ka
	_du(not ka_ji.has(SHAN_YU), "图鉴 YU_KA 不再显示幽光晶蝶鱼")
	_du(TU_JIAN_JIAO_BEN.YU_KA.size() == 16, "图鉴鱼卡 16 张（批次 78 裁减后）")
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		# 凹凸蜗牛鱼卡走形态资源路径，其余走鱼种资源——统一按 Resource 校验无悬空引用
		var z: Resource = load(String(ka["path"]))
		_du(z != null, "图鉴卡 %s 资源可加载（无悬空引用）" % ka["id"])
	# 区域鱼表：批次 78 后 5 条、被裁鱼不在任何区、无鱼区出表（口径与批次 78 测试一致）
	var zong := 0
	for pian in range(9):
		var ming_dan: Array = CunDang.HAI_QU_YU_ZU.get(pian, [])
		zong += ming_dan.size()
		_du(not ming_dan.has(SHAN_YU), "海区 %d 专属鱼表不含幽光晶蝶鱼" % pian)
		if CunDang.HAI_QU_YU_ZU.has(pian):
			_du(ming_dan.size() >= 1, "海区 %d 在表且非空" % pian)
		else:
			_du([0, 2, 3, 5, 6].has(pian), "海区 %d 为批次 78 无鱼区（出表口径一致）" % pian)
	_du(zong == 5, "区域专属鱼表共 5 条（批次 78 裁减后，实际 %d）" % zong)
	# 收录奖励表：被裁鱼不在表里（批次 78 后 15 档），数量与图鉴卡对齐
	_du(not CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU.has(SHAN_YU), "收录奖励表不含幽光晶蝶鱼档位")
	_du(CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU.size() == 15, "收录奖励表 15 档（批次 78 裁减后）")
	# 数据文件防回滚：tres 保留在 data 目录且能加载（只断引用，不物理删除）
	var shan_zhong := load("res://data/yuzhong/%s.tres" % SHAN_YU) as YuZhong
	_du(shan_zhong != null and shan_zhong.qu_yu == 7, "幽光晶蝶鱼 tres 保留在 data 目录可加载（防回滚）")


func _ce_jiu_dang() -> void:
	# 旧档里留着幽光晶蝶鱼的收录/奖励/食谱痕迹：读档不崩，残留 id 被忽略（列表口径全走裁减后的表）
	CunDang.qing_chu_zhong_tu()
	CunDang.zhen_zhu_shu = 0
	CunDang.yi_chi_yu_zhong.assign([&"you_guang_jing_die_yu", &"jing_ci_du_wei_yu", &"lan_yu"])
	CunDang.yi_ling_tu_jian_jiang.assign([&"you_guang_jing_die_yu"])
	CunDang.yi_ling_hai_qu.assign([])
	CunDang.bao_cun()
	# 模拟重开：读回旧档
	CunDang.yi_chi_yu_zhong.clear()
	CunDang.yi_ling_tu_jian_jiang.clear()
	CunDang.yi_ling_hai_qu.clear()
	CunDang.zai_ru()
	_du(CunDang.yi_chi_yu_zhong.has(SHAN_YU), "旧档含幽光晶蝶鱼收录 id：读档不崩")
	# 海区集齐：pian 7 只吃晶刺毒鲉就算集齐（被裁鱼不算数）
	_du(CunDang.shi_fou_hai_qu_ji_qi(7, CunDang._chi_guo_he_ji()),
			"海区 7 集齐判定按裁减后口径（晶刺毒鲉一条即集齐）")
	# 九区通吃：吃满裁减后的 11 条即达成（幽光晶蝶鱼残留 id 不参与判定）
	var he_ji := {}
	for pian in CunDang.HAI_QU_YU_ZU:
		for id in CunDang.HAI_QU_YU_ZU[pian]:
			he_ji[id] = true
	_du(CunDang._jiu_qu_da_wei_yi_man(he_ji), "九区通吃按 11 条判定（吃满裁减后全表即达成）")
	# 收录发放口：被裁鱼种再来收录 → 奖励表无档位，静默拒绝不发放
	_du(not CunDang.ji_tu_jian_shou_lu(SHAN_YU), "收录发放口对已裁鱼种返回 false（不崩不发放）")
	# 横幅名解析不崩：tres 保留，能回显示名
	var _ming: String = CunDang._yu_zhong_ming(SHAN_YU)
	_du(_ming != "", "被裁鱼种显示名兜底解析不崩（%s）" % _ming)
	CunDang.qing_chu_zhong_tu()


func _jia_yu_qun() -> YuQun:
	var qun: YuQun = YU_QUN_JIAO_BEN.new()
	var ds := Timer.new()
	ds.name = "Dingshi"
	qun.add_child(ds)
	return qun


func _ce_qun_you() -> void:
	# 群游行为仍触发：微光群游鱼（qun_you 机制裁减后的唯一载体）一次落水一小队
	seed(20261209)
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
			"群游小队仍触发（%d 条，实际 %d）" % [YU_QUN_JIAO_BEN.QUN_YOU_TIAO_SHU, shu])
	qun.queue_free()
	await get_tree().process_frame


# 假吃者：只记录直伤通道收到的反伤
class JiaChiZhe extends Node2D:
	var fan_shang := 0.0
	var fan_shang_ji_shu := 0

	func shou_zhi_jie_shang(liang: float) -> void:
		fan_shang += liang
		fan_shang_ji_shu += 1


func _ce_du_ci() -> void:
	# 毒刺行为仍触发：珊瑚毒刺鲉被吞 → 吃者受反伤（链路走完）
	var du_ci := load("res://data/yuzhong/shan_hu_du_wei_yu.tres") as YuZhong
	var yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	yu.yu_zhong = du_ci
	yu.sudu = float(du_ci.sudu_fanwei.x)
	yu.ai_kai_qi = false
	yu.position = Vector2(300, 300)
	add_child(yu)
	var chi_zhe := JiaChiZhe.new()
	add_child(chi_zhe)
	yu.bei_chi(true, chi_zhe)
	_du(is_equal_approx(chi_zhe.fan_shang, YU_NPC_JIAO_BEN.DU_CI_FAN_SHANG)
			and chi_zhe.fan_shang_ji_shu == 1, "毒刺反伤仍触发（%.1f）" % chi_zhe.fan_shang)
	yu.queue_free()
	chi_zhe.queue_free()
	await get_tree().process_frame


func _ce_neng_li_gua_zai() -> void:
	# 三条能力鱼 neng_li 挂载仍在：吃它们后升级三选一才会出对应能力
	var qi_wang := {
		&"lv_yu": &"fang_dian_ma_bi",
		&"cheng_yu": &"du_ji_hu_ti",
		&"qi_yu": &"ji_su_tu_jin",
	}
	for id in qi_wang:
		var z := load("res://data/yuzhong/%s.tres" % id) as YuZhong
		_du(z != null and z.neng_li != null and z.neng_li.bian_hao == qi_wang[id],
				"能力鱼 %s 技能挂载仍在（%s）" % [id, qi_wang[id]])


func _ce_yin_yong_bao_liu() -> void:
	# 迁徙大军：时间迁徙事件鱼种 = 核心巡游鱼
	var qian_xi := load("res://data/yuzhong/he_xin_xun_you_yu.tres") as YuZhong
	_du(qian_xi != null and qian_xi.qu_yu == 4, "迁徙大军引用鱼种（核心巡游鱼）保留")
	# boss 演出：利维坦护卫鱼 = 灯笼鱼；鲸鲨吞星发光体 = 灯笼鱼
	var hu_wei := load("res://data/yuzhong/ye_deng_long_yu.tres") as YuZhong
	_du(hu_wei != null and hu_wei.dengji == 8, "boss 演出引用鱼种（灯笼鱼）保留")
	# 鱼潮/事件/精英演出的掠食者与 boss 鱼种全保留
	for id in [&"jian_yu", &"fen_yu", &"da_wang_wu_zei", &"shen_yuan_li_wei_tan"]:
		_du(load("res://data/yuzhong/%s.tres" % id) != null, "引用鱼种 %s 保留" % id)
	# 专属技四模块引用鱼种全保留（模块按鱼种 id 分派）
	var ku_yuan := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku.gd")
	for id in [&"zong_yu", &"ye_deng_long_yu", &"fen_yu", &"lan_yu"]:
		_du(ku_yuan.contains("zhuan_shu_ku/%s.gd" % id), "专属技模块引用鱼种 %s 保留" % id)


func _ce_jing_ying() -> void:
	# 精英表口径（批次 78）：表内区仍有精英且全部来自本区专属鱼表，无鱼区出表
	for pian in range(9):
		var jing_ying: StringName = CunDang.JING_YING_YU_ZU.get(pian, &"")
		if CunDang.JING_YING_YU_ZU.has(pian):
			_du(jing_ying != &"", "海区 %d 精英鱼仍在表" % pian)
			_du(CunDang.HAI_QU_YU_ZU.get(pian, []).has(jing_ying),
					"海区 %d 精英 %s 来自本区专属鱼表" % [pian, jing_ying])
		else:
			_du([0, 2, 3, 5, 6].has(pian), "海区 %d 为批次 78 无鱼区（精英出表口径一致）" % pian)
	_du(CunDang.JING_YING_YU_ZU.size() == 4, "精英表共 4 巢（批次 78 裁减后）")
	_du(not CunDang.JING_YING_YU_ZU.values().has(SHAN_YU), "精英表不含被裁鱼种")
