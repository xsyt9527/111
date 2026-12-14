extends Node2D
# 批次56（2026-12-06）UI 文案生物名一致性测试（场景模式）：防「文案提到游戏里不存在的生物」回归。
# A 实体表对账：data/yuzhong + data/xingtai + data/jinhua 全部 .tres 可加载且 ming_zi 非空，
#   实体名集合动态收集（新增鱼/形态自动入册）；图鉴 YU_KA 每张卡 path 可加载、
#   卡名与资源 ming_zi 双向前缀一致（涵盖「狮子鱼（蓑鲉）」式学名括注）。
# B 文案生物名全名一致：任务板 MO_BAN_CHI / 每日词缀 CI_ZHUI_CHI 的玩家可读文案里
#   出现「乌贼/利维坦」必为「大王乌贼/深渊利维坦」全名（裸简称 = 图鉴里找不到的名字）；
#   无尽 boss 轮换表 BOSS_MING 与任务文案里的「鲸鲨」∈ 动态实体名集合。
# C boss 门槛对齐（批次56 修复）：任务模板 zui_xiao_deng_ji 与遭遇调度常量钉死
#   （乌贼 15 = wu_zei_zao_yu.JIE_SUO_DENG_JI、利维坦 25 = sheng_dan_diao_du.JIE_SUO_DENG_JI）；
#   行为断言：Lv1 抽任务永不抽到 boss 门槛模板、Lv12 可抽乌贼不可抽利维坦、Lv30 全池可抽 boss。
# D 主界面氛围层：zhu_jie_mian.gd 源码引用的全部贴图 res:// 路径真实存在（防幽灵贴图）。
# 校验模式：断言失败计数进 cuo_wu_shu，结尾打印 OK=0/1，非 0 即红。

var cuo_wu_shu := 0
var ce_shu := 0

const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")
const WU_ZEI_JIAO_BEN := preload("res://scripts/wu_zei_zao_yu.gd")
const LI_WEI_TAN_JIAO_BEN := preload("res://scripts/sheng_dan_diao_du.gd")

# 批次56：boss 门槛任务 id ↔ 各自遭遇调度脚本（门槛常量唯一来源）
const BOSS_MEN_JIAN := [
	[&"wu_shang_sha_zei", WU_ZEI_JIAO_BEN],
	[&"ji_sha_wu_zei", WU_ZEI_JIAO_BEN],
	[&"ji_sha_li_wei_tan", LI_WEI_TAN_JIAO_BEN],
]


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		print("  ✗ 断言失败：", shuo_ming)


func _ready() -> void:
	CunDang.lu_jing = "user://wen_an_yi_zhi_cun_dang.json"
	CunDang.zai_ru()
	_du_ce_shi()
	var hao := cuo_wu_shu == 0
	print("WEN_AN_YI_ZHI OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（文案生物名一致性）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	# ---------- A 实体表对账（动态收集：新增鱼/形态自动入册） ----------
	var shi_ti_ming := {}
	var yu_zhong_ming := {}
	for mu_lu in ["res://data/yuzhong", "res://data/xingtai", "res://data/jinhua"]:
		var wen_jian_zu := DirAccess.get_files_at(mu_lu)
		_du(wen_jian_zu != null and wen_jian_zu.size() > 0, "实体数据目录可列举：" + mu_lu)
		for wen_jian in wen_jian_zu:
			if not String(wen_jian).ends_with(".tres"):
				continue
			var zi_yuan = load(mu_lu + "/" + String(wen_jian))
			_du(zi_yuan != null, "实体资源可加载：%s/%s" % [mu_lu, wen_jian])
			if zi_yuan == null:
				continue
			var ming := String(zi_yuan.ming_zi)
			_du(ming != "", "实体有显示名：%s/%s" % [mu_lu, wen_jian])
			shi_ti_ming[ming] = true
			if mu_lu.contains("yuzhong"):
				yu_zhong_ming[ming] = true
	_du(yu_zhong_ming.size() == 22, "鱼种表恰好 22 行（当前 %d）" % yu_zhong_ming.size())
	_du(shi_ti_ming.has("鲸鲨") and shi_ti_ming.has("大王乌贼") and shi_ti_ming.has("深渊利维坦"),
			"三大 boss 都在实体名集合")
	# 图鉴卡 ↔ 数据资源：path 可加载 + 名字双向前缀一致（括号学名注不算名实不符）
	_du(TU_JIAN_JIAO_BEN.YU_KA.size() == 16, "图鉴鱼卡 16 张（批次 76+78 裁减后；当前 %d）" % TU_JIAN_JIAO_BEN.YU_KA.size())
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		var zi_yuan = load(String(ka.path))
		_du(zi_yuan != null, "图鉴卡资源可加载：" + String(ka.ming))
		if zi_yuan == null:
			continue
		var ka_ming := String(ka.ming)
		var zi_ming := String(zi_yuan.ming_zi)
		_du(ka_ming.begins_with(zi_ming) or zi_ming.begins_with(ka_ming),
				"图鉴名与资源名一致：%s ↔ %s" % [ka_ming, zi_ming])

	# ---------- B 文案生物名全名一致 ----------
	for mo in RenWuBan.MO_BAN_CHI:
		var ming := String(mo.ming)
		_du(not ming.replace("大王乌贼", "").contains("乌贼"),
				"任务文案无裸「乌贼」（必为全名）：`%s`" % ming)
		_du(not ming.replace("深渊利维坦", "").contains("利维坦"),
				"任务文案无裸「利维坦」（必为全名）：`%s`" % ming)
	for tiao in MeiRiTiaoZhan.CI_ZHUI_CHI:
		var shuo := String(tiao.shuo)
		_du(not shuo.replace("大王乌贼", "").contains("乌贼"),
				"词缀说明无裸「乌贼」（必为全名）：`%s`" % shuo)
		_du(not shuo.replace("深渊利维坦", "").contains("利维坦"),
				"词缀说明无裸「利维坦」（必为全名）：`%s`" % shuo)
	for ming in WuJinChao.BOSS_MING:
		_du(shi_ti_ming.has(String(ming)), "无尽 boss 轮换名是真实实体：" + String(ming))
	# 成就进度文案：屠渊者引用全名 + 等级提示与调度常量一致
	var cheng_jiu_wen := FileAccess.get_file_as_string("res://scripts/cheng_jiu.gd")
	_du(cheng_jiu_wen.contains("击杀深渊利维坦（Lv.%d 起遭遇）" % LI_WEI_TAN_JIAO_BEN.JIE_SUO_DENG_JI),
			"成就「屠渊者」文案带全名 + 等级提示（与调度常量同步）")

	# ---------- C boss 门槛对齐（批次56 修复） ----------
	for men in BOSS_MEN_JIAN:
		var mo_ban: Dictionary = RenWuBan.zhao_mo_ban(men[0])
		_du(mo_ban.id == men[0], "任务模板存在：" + String(men[0]))
		_du(int(mo_ban.zui_xiao_deng_ji) == int(men[1].JIE_SUO_DENG_JI),
				"任务门槛 %s = 遭遇解锁等级 %d" % [String(men[0]), int(men[1].JIE_SUO_DENG_JI)])
	_du(int(RenWuBan.zhao_mo_ban(&"ji_sha_jing_sha").zui_xiao_deng_ji) == 0,
			"鲸鲨任务无门槛（开局常驻祭坛，任意等级可挑战）")
	# 行为：Lv1 / Lv12 / Lv30 抽任务过滤（固定种子做确定性抽样）
	# 批次69：条件任务（yi_lai）只看等级门槛不够——还要依赖实体在场（zai_chang 表）；
	# 测试场景没跑 main.gd 调度，行为用例按需手动放行/撤回依赖。
	var boss_ids: Array = [&"wu_shang_sha_zei", &"ji_sha_wu_zei", &"ji_sha_li_wei_tan"]
	RenWuBan.rng.seed = 20261206
	RenWuBan.zai_chang.clear()  # 批次69：清残留依赖，纯开局口径
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 1
	for _i in 120:
		var chou = RenWuBan._chou_mo_ban({})
		_du(not boss_ids.has(chou.id), "Lv1 抽任务不出 boss 门槛模板（抽到 %s）" % String(chou.id))
		_du(not [&"kai_bao_xiang", &"chen_ji_xie_chuan"].has(chou.id),
				"Lv1 无实体在场不抽条件任务（抽到 %s）" % String(chou.id))
	ZhangBen.deng_ji = 12
	for _i in 60:
		var chou2 = RenWuBan._chou_mo_ban({})
		_du(chou2.id != &"ji_sha_li_wei_tan", "Lv12 不出利维坦任务（25 级门槛）")
		_du(not boss_ids.has(chou2.id), "Lv12（<乌贼 15 级门槛）也不出乌贼任务")
	RenWuBan.zai_chang_bian(&"wu_zei", true)  # 批次69：乌贼在场，等级+在场双闸同验
	ZhangBen.deng_ji = 15
	var jian_zei2 := false
	for _i in 60:
		if RenWuBan._chou_mo_ban({}).id in [&"wu_shang_sha_zei", &"ji_sha_wu_zei"]:
			jian_zei2 = true
	_du(jian_zei2, "Lv15（达门槛+乌贼在场）可抽到乌贼任务")
	RenWuBan.zai_chang_bian(&"wu_zei", false)
	RenWuBan.zai_chang_bian(&"li_wei_tan", true)
	RenWuBan.zai_chang_bian(&"jing_sha", true)
	ZhangBen.deng_ji = 30
	var jian_boss := false
	for _i in 120:
		if boss_ids.has(RenWuBan._chou_mo_ban({}).id):
			jian_boss = true
	_du(jian_boss, "Lv30 全池（boss 在场放行）可抽到 boss 任务")
	RenWuBan.zai_chang.clear()
	# 开局抽 3 条（Lv0）：全部非 boss 任务且互不重复
	ZhangBen.deng_ji = 0
	RenWuBan.rng.seed = 7
	RenWuBan.kai_qi()
	var chou_ji := {}
	for ren in RenWuBan.ren_wu_zu:
		chou_ji[ren.mo_ban.id] = true
		_du(not boss_ids.has(ren.mo_ban.id), "Lv0 开局任务非 boss：`%s`" % String(ren.mo_ban.id))
		_du(not [&"kai_bao_xiang", &"chen_ji_xie_chuan"].has(ren.mo_ban.id),
				"Lv0 开局任务非条件类（无实体在场）：`%s`" % String(ren.mo_ban.id))
	_du(RenWuBan.ren_wu_zu.size() == 3 and chou_ji.size() == 3, "Lv0 开局挂 3 条互不重复任务")
	RenWuBan.guan_bi()
	ZhangBen.chong_zhi()

	# ---------- D 主界面氛围层贴图全存在（防幽灵贴图） ----------
	var zhu_wen := FileAccess.get_file_as_string("res://scripts/zhu_jie_mian.gd")
	var lu_jing_ji := {}
	var zheng_ze_su_cai := RegEx.new()
	zheng_ze_su_cai.compile('su_cai \\+ "([^"]+\\.png)"')
	for pi_pei in zheng_ze_su_cai.search_all(zhu_wen):
		lu_jing_ji["res://assets/ui_zhu_jie_mian/" + pi_pei.get_string(1)] = true
	var zheng_ze_wan_zheng := RegEx.new()
	zheng_ze_wan_zheng.compile('"(res://[^"]+\\.png)"')
	for pi_pei in zheng_ze_wan_zheng.search_all(zhu_wen):
		lu_jing_ji[pi_pei.get_string(1)] = true
	_du(lu_jing_ji.size() >= 12, "氛围层贴图引用 ≥12 处（当前 %d）" % lu_jing_ji.size())
	for lu_jing in lu_jing_ji:
		_du(FileAccess.file_exists(lu_jing), "氛围层贴图存在：" + lu_jing)

	# 尾巴清理：临时档删掉，测试不留脏存档
	if FileAccess.file_exists(CunDang.lu_jing):
		DirAccess.remove_absolute(CunDang.lu_jing)
