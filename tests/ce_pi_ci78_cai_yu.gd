extends Node2D
# 批次 78（2026-12-09）按用户新口径裁减轻作用区域鱼验收场景。
# 玩家反馈原话重复：把没有作用、作用不大的 NPC 鱼删掉，优先之前新加入图鉴的那些——
# 批次 76 只裁幽光晶蝶鱼 1 条不合预期，本批次把只挂精英巢驻守/海区集齐凑数/普通群游的
# 6 条轻作用区域鱼全部下表（图鉴 22→16 卡、鱼种 20→14）：
#   锚链剃刀鱼 / 钟楼灯诱鱼 / 荧光洞鲶 / 森林荧光鲹 / 宝库守卫鱼（无任何专属行为，纯巢驻守+凑数）
#   + 微光群游鱼（仅 qun_you 普通群游小队载体）。
# 硬保留：boss 三鱼、钻光鱼（lan_yu）、五能力鱼（电鳗/狮子鱼/大眼金枪鱼/旗鱼/剑鱼）、灯笼鱼
#   + 五条强专属区域鱼（珊瑚毒刺鲉/热泉喷口鱼/核心巡游鱼/晶刺毒鲉/盲眼祭鱼）。
# A 下表钉死：6 鱼从刷鱼池（Main.tscn）/图鉴 YU_KA/海区专属鱼表/收录奖励表全部移除，
#   tres 保留 data/yuzhong 防回滚，图鉴 16 卡 path 全部可加载（无悬空引用）。
# B 旧档兼容：6 个被裁 id 残留读档不崩；海区集齐/九区通吃按裁减后新表判定；无鱼区
#   （0/2/3/5/6）不集齐不白给；收录发放口对已删 id 静默拒绝；显示名兜底；旧档裁区猎杀
#   残留不顶数、表内四区全猎杀才发成就、无鱼区猎杀记档拒绝。
# C 精英巢自洽：只按 JING_YING_YU_ZU 铺 4 巢（1/4/7/8），无鱼区删巢；保留巢位置仍落本区；
#   每巢常驻精英=表内驻守鱼、鱼王口径；可打（掉珍珠+记档+冷却）、冷却归零重生（链路走完）。
# D 引用全保留：迁徙大军核心巡游鱼、boss 护卫灯笼鱼、专属技四模块、五能力鱼挂载。
# E 保留鱼行为抽查：du_ci 反伤仍触发、mang_yan 大警觉感知放大。
# F 计数与接线钉死：刷鱼池 12、图鉴 16 卡、奖励表 15 档、海区表 5 条 4 区、精英 4 巢、
#   成就分母=4、删巢/记档拒绝/成就分母接线源码钉死、成群立绘特殊位随卡移除（资产保留）。
# 存档走临时路径；随机种子锁死；不入树节点 quit 前 free；测试打印不带 ERROR 字样。

const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")
const YU_NPC_JIAO_BEN := preload("res://scripts/yu_npc.gd")
const CHAO_JIAO_BEN := preload("res://scripts/jing_ying_chao.gd")
const SHI_JIAN_QIAN_XI_JIAO_BEN := preload("res://scripts/shi_jian_qian_xi.gd")

const CAI_MING_DAN: Array[StringName] = [
	&"mao_lian_ti_dao_yu", &"wei_guang_qun_yu", &"zhong_lou_deng_yu",
	&"ying_guang_dong_nian", &"ying_guang_sen_lin_yu", &"bao_ku_shou_wei_yu",
]
const CAI_EXT_ID := {
	&"mao_lian_ti_dao_yu": "41_maolian", &"wei_guang_qun_yu": "41_weiguang",
	&"zhong_lou_deng_yu": "41_zhonglou", &"ying_guang_dong_nian": "41_yingdong",
	&"ying_guang_sen_lin_yu": "41_yingsen", &"bao_ku_shou_wei_yu": "41_baoku",
}
const BAO_LIU_QU := {1: &"shan_hu_du_wei_yu", 4: &"he_xin_xun_you_yu",
	7: &"jing_ci_du_wei_yu", 8: &"mang_yan_ji_yu"}
const WU_QU := [0, 2, 3, 5, 6]  # 裁后无鱼区
const LIN_SHI_DANG := "user://ce_pi_ci78_cai_yu_cun_dang.json"

var cuo_wu_shu := 0
var ce_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		print("  ✗ 断言失败：", shuo_ming)


func _ready() -> void:
	# 存档走临时路径：先清残留临时档（防上轮成就/猎杀状态泄漏进本轮），再读默认档
	var quan_ju_lu := ProjectSettings.globalize_path(LIN_SHI_DANG)
	if FileAccess.file_exists(LIN_SHI_DANG):
		DirAccess.remove_absolute(quan_ju_lu)
	CunDang.lu_jing = LIN_SHI_DANG
	CunDang.zai_ru()
	ZhangBen.chong_zhi()
	await _du_ce_shi()
	CunDang.qing_chu_zhong_tu()
	if FileAccess.file_exists(LIN_SHI_DANG):
		DirAccess.remove_absolute(quan_ju_lu)
	var hao := cuo_wu_shu == 0
	print("CE_PI_CI78_CAI_YU OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（批次 78 裁鱼）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	print("=== A 被裁 6 鱼全部下表 ===")
	_ce_xia_biao()
	print("=== B 旧档兼容 ===")
	_ce_jiu_dang()
	print("=== C 精英巢自洽 ===")
	await _ce_jing_ying()
	print("=== D 引用全保留 ===")
	_ce_yin_liu_bao_liu()
	print("=== E 保留鱼行为抽查 ===")
	await _ce_bao_liu_xing_wei()
	print("=== F 计数与接线钉死 ===")
	_ce_ji_shu_ding_si()


# ---------- A 被裁 6 鱼全部下表 ----------
func _ce_xia_biao() -> void:
	# 刷鱼池：Main.tscn 源码不再引用被裁鱼种（ext_resource + 鱼池数组两处都断）
	var zhu_yuan := FileAccess.get_file_as_string("res://scenes/Main.tscn")
	for id in CAI_MING_DAN:
		_du(not zhu_yuan.contains(CAI_EXT_ID[id]), "Main.tscn 刷鱼池已移除 %s" % id)
		_du(ResourceLoader.exists("res://data/yuzhong/%s.tres" % id),
				"被裁鱼 %s tres 保留 data 目录防回滚" % id)
	for jie_xian in [&"41_shandu", &"41_requan", &"41_hexin", &"41_jingci", &"41_mangyan"]:
		_du(zhu_yuan.contains(String(jie_xian)), "保留区域鱼 %s 刷鱼池接线完好" % jie_xian)
	var chi_yin := zhu_yuan.find("yu_zhong_zu = ")
	var chi_xing := zhu_yuan.find("\n", chi_yin)
	var chi_yuan := zhu_yuan.substr(chi_yin, chi_xing - chi_yin)
	_du(chi_yuan.count("ExtResource(") == 13, "刷鱼池鱼池数组收缩为 12 条（13=12 项+1 类型注解，实际 %d）" % chi_yuan.count("ExtResource("))
	# 图鉴：YU_KA 不再显示被裁鱼种，其余 16 张卡全部指向真实存在的资源（无悬空引用）
	var ka_ji := {}
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		ka_ji[ka["id"]] = ka
	for id in CAI_MING_DAN:
		_du(not ka_ji.has(id), "图鉴 YU_KA 已移除 %s" % id)
	_du(TU_JIAN_JIAO_BEN.YU_KA.size() == 16, "图鉴鱼卡 16 张（22-6）")
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		var z: Resource = load(String(ka["path"]))
		_du(z != null, "图鉴卡 %s 资源可加载（无悬空引用）" % ka["id"])
	# 海区专属鱼表：裁后 5 条、无鱼区出表、被裁鱼不在任何区、保留鱼归属正确
	var zong := 0
	for pian in range(9):
		var ming_dan: Array = CunDang.HAI_QU_YU_ZU.get(pian, [])
		zong += ming_dan.size()
		for id in CAI_MING_DAN:
			_du(not ming_dan.has(id), "海区 %d 专属鱼表不含被裁鱼 %s" % [pian, id])
		if CunDang.HAI_QU_YU_ZU.has(pian):
			_du(ming_dan.size() >= 1, "海区 %d 在表且非空" % pian)
		else:
			_du(WU_QU.has(pian), "海区 %d 为无鱼区（出表口径一致）" % pian)
	_du(zong == 5, "海区专属鱼表共 5 条（11-6，实际 %d）" % zong)
	for pian in BAO_LIU_QU:
		_du(CunDang.HAI_QU_YU_ZU.has(pian) and (CunDang.HAI_QU_YU_ZU[pian] as Array).has(BAO_LIU_QU[pian]),
				"海区 %d 保留鱼 %s 仍在表" % [pian, BAO_LIU_QU[pian]])
	# 收录奖励表：被裁鱼不在表里（15 档），数量与图鉴卡对齐
	for id in CAI_MING_DAN:
		_du(not CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU.has(id), "收录奖励表不含 %s 档位" % id)
	_du(CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU.size() == 15, "收录奖励表 15 档（21-6）")


# ---------- B 旧档兼容 ----------
func _ce_jiu_dang() -> void:
	# 旧档里留着 6 个被裁 id 的收录/已领痕迹：读档不崩，残留 id 被忽略（判定全走裁减后的表）
	CunDang.qing_chu_zhong_tu()
	CunDang.zhen_zhu_shu = 0
	CunDang.yi_chi_yu_zhong.assign(CAI_MING_DAN)
	CunDang.yi_ling_tu_jian_jiang.assign(CAI_MING_DAN)
	CunDang.yi_ling_hai_qu.assign([])
	CunDang.bao_cun()
	# 模拟重开：读回旧档
	CunDang.yi_chi_yu_zhong.clear()
	CunDang.yi_ling_tu_jian_jiang.clear()
	CunDang.yi_ling_hai_qu.clear()
	CunDang.zai_ru()
	for id in CAI_MING_DAN:
		_du(CunDang.yi_chi_yu_zhong.has(id), "旧档残留已吃 %s 读档不崩（判定只按新表）" % id)
	# 海区集齐按裁减后口径：区 1 只吃珊瑚毒刺鲉即集齐（微光群游鱼残留不顶数）
	_du(CunDang.shi_fou_hai_qu_ji_qi(1, CunDang._chi_guo_he_ji()) == false,
			"只吃残留 id 不满足区 1 集齐（判定按新表）")
	CunDang.yi_chi_yu_zhong.append(&"shan_hu_du_wei_yu")
	_du(CunDang.shi_fou_hai_qu_ji_qi(1, CunDang._chi_guo_he_ji()),
			"区 1 吃珊瑚毒刺鲉即集齐（新表单条口径）")
	# 区 4 双条：吃一条不集齐、吃满两条集齐（链路走完）
	CunDang.yi_chi_yu_zhong.append(&"re_quan_pen_kou_yu")
	_du(not CunDang.shi_fou_hai_qu_ji_qi(4, CunDang._chi_guo_he_ji()), "区 4 只吃热泉喷口鱼不集齐")
	CunDang.yi_chi_yu_zhong.append(&"he_xin_xun_you_yu")
	_du(CunDang.shi_fou_hai_qu_ji_qi(4, CunDang._chi_guo_he_ji()), "区 4 吃满两条集齐")
	# 无鱼区永远不集齐、不白给矿加成
	for pian in WU_QU:
		_du(not CunDang.shi_fou_hai_qu_ji_qi(pian, CunDang._chi_guo_he_ji()),
				"无鱼区 %d 不集齐不白给" % pian)
	# 九区通吃：吃满裁减后的 5 条即达成（残留 id 不参与判定）
	var he_ji := {}
	for pian in CunDang.HAI_QU_YU_ZU:
		for id in CunDang.HAI_QU_YU_ZU[pian]:
			he_ji[id] = true
	_du(CunDang._jiu_qu_da_wei_yi_man(he_ji), "九区通吃按 5 条判定（吃满裁减后全表即达成）")
	# 端到端：吃满新表（含区 7/8 双条区）→ 恰好 4 个海区发集齐奖励，无鱼区不发
	CunDang.yi_chi_yu_zhong.append(&"jing_ci_du_wei_yu")
	CunDang.yi_chi_yu_zhong.append(&"mang_yan_ji_yu")
	CunDang.yi_ling_hai_qu.clear()
	var fa_fang: Array = CunDang.jian_cha_hai_qu_ji_qi()
	_du(fa_fang.size() == 4, "吃满新表恰好 4 个海区发集齐奖励（实际 %d）" % fa_fang.size())
	_du(CunDang.yi_ling_hai_qu.size() == 4, "海区加成落 4 区")
	for pian in WU_QU:
		_du(not CunDang.yi_ling_hai_qu.has(pian), "无鱼区 %d 不入海区加成" % pian)
	# 收录发放口：被裁鱼种再来收录 → 奖励表无档位，静默拒绝不发放
	for id in CAI_MING_DAN:
		_du(not CunDang.ji_tu_jian_shou_lu(id), "收录发放口对 %s 返回 false（不崩不发放）" % id)
	# 横幅名解析不崩：tres 保留，能回显示名
	for id in CAI_MING_DAN:
		var _ming: String = CunDang._yu_zhong_ming(id)
		_du(_ming != "", "被裁鱼种 %s 显示名兜底解析不崩" % id)
	# 旧档裁区猎杀残留不顶数：残留 [0,2,3,5,6] 后只杀表内 1 区不发成就
	CunDang.yi_sha_jing_ying.assign(WU_QU)
	CunDang.ji_sha_jing_ying(1)
	_du(not CunDang.yi_ling_cheng_jiu.has(&"lie_sha_jing_ying"),
			"旧档裁区猎杀残留不顶数（仅杀 1 表内区不发成就）")
	_du(CunDang.ji_sha_jing_ying(4) and CunDang.ji_sha_jing_ying(7)
			and CunDang.ji_sha_jing_ying(8), "表内其余三区猎杀记档成功")
	_du(CunDang.yi_ling_cheng_jiu.has(&"lie_sha_jing_ying"),
			"表内 4 区全猎杀发 lie_sha_jing_ying 成就（残留不碍事）")
	# 无鱼区猎杀记档拒绝（防成就提前误发的守门口径）
	CunDang.yi_sha_jing_ying.clear()
	CunDang.yi_ling_cheng_jiu.erase(&"lie_sha_jing_ying")
	_du(not CunDang.ji_sha_jing_ying(0), "无鱼区 0 猎杀记档拒绝")
	_du(not CunDang.ji_sha_jing_ying(6), "无鱼区 6 猎杀记档拒绝")
	CunDang.qing_chu_zhong_tu()


# ---------- C 精英巢自洽（真实节点）----------
func _ce_jing_ying() -> void:
	seed(20261209)
	CunDang.yi_sha_jing_ying.clear()
	CunDang.yi_ling_cheng_jiu.erase(&"lie_sha_jing_ying")
	var guan: Node2D = CHAO_JIAO_BEN.new()
	guan.name = "JingYingChao78Ce"
	guan.rng.seed = 7878
	add_child(guan)
	guan.geng_xin(0.0)  # 真实重置：常驻精英立即上巢（巢有鱼链路从 geng_xin 起走）
	_du(guan.chao_men.size() == 4, "精英巢只铺 4 巢（无鱼区删巢，实际 %d）" % guan.chao_men.size())
	var chao_pians := {}
	for chao in guan.chao_men:
		chao_pians[int(chao["pian"])] = true
	for pian in BAO_LIU_QU:
		_du(chao_pians.has(pian), "海区 %d 巢在位" % pian)
	for pian in WU_QU:
		_du(not chao_pians.has(pian), "无鱼区 %d 已删巢" % pian)
	for chao in guan.chao_men:
		var pian := int(chao["pian"])
		_du(guan._hai_qu_pian(chao["dian"]) == pian, "海区 %d 巢点仍落本区（公式不漂移）" % pian)
		var yu: YuNpc = chao["jing_ying"]
		_du(yu != null and not yu.si_le, "海区 %d 巢有常驻精英" % pian)
		_du(CunDang.JING_YING_YU_ZU[pian] == yu.yu_zhong.bian_hao,
				"海区 %d 精英鱼种=表内驻守（%s）" % [pian, yu.yu_zhong.bian_hao])
		_du(yu.yu_wang and yu.is_in_group("yu_wang"), "海区 %d 精英走鱼王口径" % pian)
	# 可打：击杀 → 掉珍珠 + 猎杀记档 + 进冷却 → 冷却归零重生新精英（链路走完，拿区 1 的巢）
	guan.qiang_zhi_diao_luo = 10.0
	var chao1 := _zhao_chao(guan, 1)
	var qian_shu: int = CunDang.zhen_zhu_shu
	var jing_yu: YuNpc = chao1["jing_ying"]
	jing_yu.si_le = true
	guan.geng_xin(0.0)
	_du(CunDang.zhen_zhu_shu == qian_shu + 10, "击杀区 1 精英掉珍珠 +10")
	_du(CunDang.yi_sha_jing_ying.has(1), "击杀区 1 精英记档")
	_du(float(chao1["leng_que_sheng_yu"]) > 0.0, "区 1 巢进冷却")
	guan.geng_xin(CHAO_JIAO_BEN.CHAO_LENG_QUE + 0.1)
	var xin_yu: YuNpc = chao1["jing_ying"]
	_du(xin_yu != null and xin_yu != jing_yu and not xin_yu.si_le, "冷却归零重生新精英（链路走完）")
	# 区 4 巢驻守=核心巡游鱼（与迁徙大军同源引用，换驻后仍自洽）
	var chao4 := _zhao_chao(guan, 4)
	_du(chao4["jing_ying"].yu_zhong.bian_hao == &"he_xin_xun_you_yu",
			"区 4 巢驻守=核心巡游鱼（与迁徙大军同源）")
	guan.queue_free()
	await get_tree().process_frame


func _zhao_chao(guan: Node2D, pian: int) -> Dictionary:
	for chao in guan.chao_men:
		if int(chao["pian"]) == pian:
			return chao
	return {}


# ---------- D 引用全保留 ----------
func _ce_yin_liu_bao_liu() -> void:
	# 迁徙大军：时间迁徙事件鱼种 = 核心巡游鱼（未换空，preload 同源）
	var qian_xi_yuan_wen := FileAccess.get_file_as_string("res://scripts/shi_jian_qian_xi.gd")
	_du(qian_xi_yuan_wen.contains("he_xin_xun_you_yu.tres"), "迁徙大军仍 preload 核心巡游鱼")
	var qian_xi: YuZhong = SHI_JIAN_QIAN_XI_JIAO_BEN.YU_ZHONG
	_du(qian_xi != null and qian_xi.qu_yu == 4, "迁徙大军引用鱼种（核心巡游鱼）保留且归属区 4")
	_du(CunDang.HAI_QU_YU_ZU[4].has(&"he_xin_xun_you_yu"), "迁徙引用鱼仍在海区专属鱼表")
	# boss 演出：利维坦护卫鱼 = 灯笼鱼；鲸鲨吞星发光体 = 灯笼鱼
	var hu_wei := load("res://data/yuzhong/ye_deng_long_yu.tres") as YuZhong
	_du(hu_wei != null and hu_wei.dengji == 8, "boss 演出引用鱼种（灯笼鱼）保留")
	# 五能力鱼 neng_li 挂载仍在：电鳗/狮子鱼/大眼金枪鱼/旗鱼/剑鱼
	var qi_wang := {
		&"lv_yu": &"fang_dian_ma_bi", &"cheng_yu": &"du_ji_hu_ti",
		&"zong_yu": &"ruo_dian_dong_cha", &"qi_yu": &"ji_su_tu_jin",
		&"jian_yu": &"chang_mao_chuan_ci",
	}
	for id in qi_wang:
		var z := load("res://data/yuzhong/%s.tres" % id) as YuZhong
		_du(z != null and z.neng_li != null and z.neng_li.bian_hao == qi_wang[id],
				"能力鱼 %s 技能挂载仍在（%s）" % [id, qi_wang[id]])
	# 鱼潮/事件/精英演出的掠食者与 boss 鱼种全保留
	for id in [&"jian_yu", &"fen_yu", &"da_wang_wu_zei", &"shen_yuan_li_wei_tan", &"lan_yu"]:
		_du(load("res://data/yuzhong/%s.tres" % id) != null, "引用鱼种 %s 保留" % id)
	# 专属技四模块引用鱼种全保留（模块按鱼种 id 分派）
	var ku_yuan := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku.gd")
	for id in [&"zong_yu", &"ye_deng_long_yu", &"fen_yu", &"lan_yu"]:
		_du(ku_yuan.contains("zhuan_shu_ku/%s.gd" % id), "专属技模块引用鱼种 %s 保留" % id)


# 假吃者：只记录直伤通道收到的反伤
class JiaChiZhe extends Node2D:
	var fan_shang := 0.0
	var fan_shang_ji_shu := 0

	func shou_zhi_jie_shang(liang: float) -> void:
		fan_shang += liang
		fan_shang_ji_shu += 1


# ---------- E 保留鱼行为抽查 ----------
func _ce_bao_liu_xing_wei() -> void:
	# du_ci 反伤仍触发：珊瑚毒刺鲉被吞 → 吃者受反伤（链路走完）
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
			and chi_zhe.fan_shang_ji_shu == 1, "珊瑚毒刺鲉 du_ci 反伤仍触发（%.1f）" % chi_zhe.fan_shang)
	yu.queue_free()
	chi_zhe.queue_free()
	await get_tree().process_frame
	# mang_yan 大警觉：盲眼祭鱼感知半径按大警觉常量放大
	var mang_yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	mang_yu.yu_zhong = load("res://data/yuzhong/mang_yan_ji_yu.tres")
	mang_yu.sudu = float(mang_yu.yu_zhong.sudu_fanwei.x)
	mang_yu.ai_kai_qi = false
	mang_yu.position = Vector2(300, 300)
	add_child(mang_yu)
	_du(mang_yu.gan_zhi >= YU_NPC_JIAO_BEN.MANG_YAN_GAN_ZHI,
			"盲眼祭鱼 mang_yan 大警觉感知放大（%.0f）" % mang_yu.gan_zhi)
	mang_yu.queue_free()
	await get_tree().process_frame


# ---------- F 计数与接线钉死 ----------
func _ce_ji_shu_ding_si() -> void:
	# 删巢接线：铺巢按表推导（无鱼区删巢最小侵入）
	var chao_yuan_wen := FileAccess.get_file_as_string("res://scripts/jing_ying_chao.gd")
	_du(chao_yuan_wen.contains("for pian in CunDang.JING_YING_YU_ZU"),
			"精英巢铺巢接线按表推导（删巢最小侵入）")
	# 记档拒绝接线：无鱼区不记档（防裁区残留顶数）
	var cun_yuan_wen := FileAccess.get_file_as_string("res://scripts/cun_dang.gd")
	_du(cun_yuan_wen.contains("not JING_YING_YU_ZU.has(pian)"),
			"猎杀记档拒绝接线钉死（无鱼区不记档）")
	# 成就进度分母接线：从精英表推导（9→4）
	var cheng_yuan_wen := FileAccess.get_file_as_string("res://scripts/cheng_jiu.gd")
	_du(cheng_yuan_wen.contains("CunDang.JING_YING_YU_ZU.size()"),
			"猎杀精英成就进度分母接线按表推导")
	_du(CunDang.JING_YING_YU_ZU.size() == 4, "精英总数收缩为 4（成就分母=4）")
	for pian in CunDang.JING_YING_YU_ZU:
		_du((CunDang.HAI_QU_YU_ZU[pian] as Array).has(CunDang.JING_YING_YU_ZU[pian]),
				"精英表 %d 与海区表对齐" % pian)
	# 成群卡面特殊位随卡移除；成群立绘资产保留防回滚
	var tu_yuan_wen := FileAccess.get_file_as_string("res://scripts/tu_jian.gd")
	_du(not tu_yuan_wen.contains("cheng_qun"), "微光群游鱼成群卡面特殊位随卡移除")
	_du(ResourceLoader.exists("res://assets/sucai/shenhai_yu/wei_guang_qun_yu_cheng_qun.png"),
			"成群立绘资产保留防回滚")
	# 最终计数钉死
	_du(TU_JIAN_JIAO_BEN.YU_KA.size() == 16 and CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU.size() == 15,
			"图鉴 16 卡/奖励表 15 档计数钉死")
