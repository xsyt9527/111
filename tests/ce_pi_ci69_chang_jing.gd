extends Node
# 批次 69（玩家实测反馈修复包）常景测试：
# A 任务板可达性——条件任务依赖实体在场才上板（RenWuBan.zai_chang / MO_BAN_CHI.yi_lai）
# B 图鉴深海异物页——非鱼实体（宝箱/机械船/珍珠矿/热泉岩/精英巢）进图鉴
# C 随机进化面板入口——正常进化面板与升级 3 选 1 弹窗共享每局 1 次计数与结算
# 测试纪律：退出码唯一门禁语言；不入树的节点 quit 前 free；演出等待用同步 await。

var _tong := 0
var _guo := 0
var _hong: Array[String] = []


func _du(tiao_jian: bool, shuo: String) -> bool:
	_tong += 1
	if tiao_jian:
		_guo += 1
		print("  [绿] ", shuo)
	else:
		_hong.append(shuo)
		printerr("  [红] ", shuo)
	return tiao_jian


func _dui(a, b, shuo: String) -> bool:
	return _du(a == b, "%s（实际 %s / 期望 %s）" % [shuo, str(a), str(b)])


func _ready() -> void:
	print("== 批次 69 常景：任务可达性 / 图鉴深海异物 / 随机进化面板入口 ==")
	_chang_jing_A()
	await _chang_jing_B()
	await _chang_jing_C()
	print("批次69 汇总：%d/%d 绿" % [_guo, _tong])
	print("Results: %d passed, %d failed" % [_guo, _hong.size()])
	if _hong.is_empty():
		print("全绿：批次 69 可以交付")
		get_tree().quit(0)
	else:
		for x in _hong:
			printerr("红项：", x)
		printerr("批次 69 有红项，退出码 1")
		get_tree().quit(1)


# ================= A：任务板可达性（依赖实体在场才上板） =================
func _chang_jing_A() -> void:
	print("---- A：任务板可达性 ----")
	var kai_ju: Array = [&"chi_yu_yi_kou_qi", &"lian_ji_da_dao", &"shou_ji_zhen_zhu"]
	var he_fa_yi_lai: Array = [&"bao_xiang", &"jing_sha", &"wu_zei", &"li_wei_tan", &"xie_chuan"]
	for mo in RenWuBan.MO_BAN_CHI:
		var yi_lai: StringName = mo.get("yi_lai", &"")
		if kai_ju.has(mo.id):
			_du(yi_lai == &"", "开局可达模板 %s 不带依赖键（开局即可推进）" % String(mo.id))
		else:
			_du(he_fa_yi_lai.has(yi_lai), "条件模板 %s 依赖键合法：%s" % [String(mo.id), String(yi_lai)])
	# A2：在场表数据行为
	RenWuBan.zai_chang.clear()
	RenWuBan.zai_chang_bian(&"bao_xiang", true)
	_du(RenWuBan.zai_chang.has(&"bao_xiang"), "zai_chang_bian(true) 放行依赖键")
	RenWuBan.zai_chang_bian(&"bao_xiang", false)
	_du(not RenWuBan.zai_chang.has(&"bao_xiang"), "zai_chang_bian(false) 撤回依赖键")
	# A3：开局（Lv0、无实体在场）挂 3 条——全部开局可达，条件类不上板
	RenWuBan.zai_chang.clear()
	RenWuBan.rng.seed = 69001
	ZhangBen.chong_zhi()
	var jia_ji_deng_ji: int = int(CunDang.shang_dian_deng_ji.get(&"ren_wu_jia_ji", 0))  # 批次 77：真档已购「任务加急」挂 4 条，本段钉默认 3 条口径，段内压 0 不碰真档
	if jia_ji_deng_ji >= 1:
		CunDang.shang_dian_deng_ji[&"ren_wu_jia_ji"] = 0
	RenWuBan.kai_qi()
	var chou_ji := {}
	for ren in RenWuBan.ren_wu_zu:
		chou_ji[ren.mo_ban.id] = true
		_du(kai_ju.has(ren.mo_ban.id),
				"开局任务 %s 开局可达（无实体依赖在场才抽到）" % String(ren.mo_ban.id))
	_du(RenWuBan.ren_wu_zu.size() == 3 and chou_ji.size() == 3, "开局挂 3 条互不重复任务")
	RenWuBan.guan_bi()
	if jia_ji_deng_ji >= 1:
		CunDang.shang_dian_deng_ji[&"ren_wu_jia_ji"] = jia_ji_deng_ji  # 还原商店等级
	# A4：宝箱在场 → 开箱任务可上板；宝箱离场 → 不再上板
	RenWuBan.zai_chang_bian(&"bao_xiang", true)
	var jian_kai_xiang := false
	for _i in 120:
		if RenWuBan._chou_mo_ban({}).id == &"kai_bao_xiang":
			jian_kai_xiang = true
	_du(jian_kai_xiang, "宝箱在场：Lv0 候选池可抽到「开宝箱」任务")
	RenWuBan.zai_chang_bian(&"bao_xiang", false)
	var you_kai_xiang := false
	for _i in 120:
		if RenWuBan._chou_mo_ban({}).id == &"kai_bao_xiang":
			you_kai_xiang = true
	_du(not you_kai_xiang, "宝箱离场：候选池不再出「开宝箱」任务")
	# A5：鲸鲨生成即放行（开局常驻祭坛）——放行后 Lv0 可抽；被击败撤回后不再抽
	RenWuBan.zai_chang_bian(&"jing_sha", true)
	var jian_jing_sha := false
	for _i in 120:
		if RenWuBan._chou_mo_ban({}).id == &"ji_sha_jing_sha":
			jian_jing_sha = true
	_du(jian_jing_sha, "鲸鲨在场（开局常驻）：Lv0 可抽到「击杀鲸鲨」任务")
	RenWuBan.zai_chang_bian(&"jing_sha", false)
	var you_jing_sha := false
	for _i in 120:
		if RenWuBan._chou_mo_ban({}).id == &"ji_sha_jing_sha":
			you_jing_sha = true
	_du(not you_jing_sha, "鲸鲨被击败撤回：不再抽「击杀鲸鲨」（防死局任务）")
	# A6：机械船/乌贼/利维坦依赖——未放行一律不上板（乌贼/利维坦另有等级门槛双闸）
	ZhangBen.deng_ji = 30
	var lou := {}
	for _i in 200:
		var id: StringName = RenWuBan._chou_mo_ban({}).id
		if [&"chen_ji_xie_chuan", &"wu_shang_sha_zei", &"ji_sha_wu_zei", &"ji_sha_li_wei_tan"].has(id):
			lou[id] = true
	_du(lou.is_empty(), "Lv30 无实体在场：机械船/乌贼/利维坦任务全部不上板")
	RenWuBan.zai_chang_bian(&"xie_chuan", true)
	var jian_chuan := false
	for _i in 120:
		if RenWuBan._chou_mo_ban({}).id == &"chen_ji_xie_chuan":
			jian_chuan = true
	_du(jian_chuan, "机械船进场：候选池可抽到「击沉机械船」任务")
	RenWuBan.zai_chang.clear()
	ZhangBen.chong_zhi()
	# A7：调度方接线钉死——在场通知不在树上就断（源码检查）
	# 批次 72：放行调用统一带第三参（实体引用供追踪箭头），钉死串改为前缀匹配（去尾括号）
	var jie_xian := {
		# 批次 80 分权：鲸鲨/沉船的 zai_chang_bian 接线在编排层 zao_yu_bian_pai.gd（main 留门面）
		"res://scripts/zhu_chang_ku/zao_yu_bian_pai.gd": [
			'zai_chang_bian(&"jing_sha", true', 'zai_chang_bian(&"jing_sha", false)',
			'zai_chang_bian(&"xie_chuan", true', 'zai_chang_bian(&"xie_chuan", false)',
		],
		"res://scripts/wu_zei_zao_yu.gd": ['zai_chang_bian(&"wu_zei", true', 'zai_chang_bian(&"wu_zei", false)'],
		"res://scripts/sheng_dan_diao_du.gd": ['zai_chang_bian(&"li_wei_tan", true', 'zai_chang_bian(&"li_wei_tan", false)'],
		"res://scripts/shi_jian_bao_xiang.gd": ['zai_chang_bian(&"bao_xiang", true', 'zai_chang_bian(&"bao_xiang", false)'],
		"res://scripts/sui_ji_shi_jian.gd": ['zai_chang_bian(&"bao_xiang", true', 'zai_chang_bian(&"bao_xiang", false)'],
	}
	for lu in jie_xian:
		var yuan := FileAccess.get_file_as_string(lu)
		for dian in jie_xian[lu]:
			_du(yuan.contains(dian), "调度接线钉死：%s 含 %s" % [String(lu).get_file(), dian])


# ================= B：图鉴深海异物页 =================
func _chang_jing_B() -> void:
	print("---- B：图鉴深海异物 ----")
	var TuJianJiaoBen := load("res://scripts/tu_jian.gd")
	_du(TuJianJiaoBen != null, "图鉴脚本可加载")
	var yi_wu: Array = TuJianJiaoBen.YI_WU_KA
	_du(yi_wu.size() >= 5, "深海异物页 >= 5 条（实际 %d）" % yi_wu.size())
	var dong_hua = TuJianJiaoBen.CHUAN_DONG_HUA
	for ka in yi_wu:
		_du(String(ka["ming"]) != "" and String(ka["miao"]) != "",
				"异物卡「%s」名称与介绍齐全" % String(ka["ming"]))
		if ka["tu"] == "chuan":
			_du(dong_hua != null and dong_hua.get_frame_texture(&"dong", 0) != null,
					"异物卡「%s」机械船动画帧非空" % String(ka["ming"]))
		else:
			_du(TuJianJiaoBen.YI_WU_KA_TU.has(ka["tu"]),
					"异物卡「%s」贴图键已登记（现有美术资源复用）" % String(ka["ming"]))
	# 鱼页不缩水：批次 56 文案一致性按 16 张卡对账（批次 76 裁 1 + 批次 78 裁 6 后 22→16），这里双保险
	_dui(TuJianJiaoBen.YU_KA.size(), 16, "鱼页卡数保持 16 张不动（批次 78 裁减后）")
	# 实例化图鉴场景：6 个页签按钮 + 深海异物页渲染无错
	var tu_jian = load("res://scenes/TuJian.tscn").instantiate()
	add_child(tu_jian)
	await get_tree().process_frame
	_dui(tu_jian.an_niu.size(), 6, "图鉴分类按钮 6 个（新增深海异物页签）")
	tu_jian._qie_huan(&"yi_wu")
	await get_tree().process_frame
	var ka_shu: int = tu_jian.wang_ge.get_child_count()
	_dui(ka_shu, yi_wu.size(), "深海异物页渲染卡数 == 注册条数（%d）" % ka_shu)
	tu_jian._qie_huan(&"yu")
	await get_tree().process_frame
	var yu_shu: int = tu_jian.wang_ge.get_child_count()
	_dui(yu_shu, 16, "切回鱼页仍渲染 16 张卡（批次 78 裁减后）")
	tu_jian.queue_free()
	await get_tree().process_frame


# ================= C：随机进化面板入口（共享计数与结算） =================
func _chang_jing_C() -> void:
	print("---- C：随机进化面板入口 ----")
	# C1：场景/源码钉死
	var jin_tscn := FileAccess.get_file_as_string("res://scenes/JinHuaDanChuang.tscn")
	_du(jin_tscn.contains('name="SuiJiJinHuaAnNiu"'), "进化面板场景含 SuiJiJinHuaAnNiu 按钮")
	var jin_yuan := FileAccess.get_file_as_string("res://scripts/jin_hua_dan_chuang.gd")
	_du(jin_yuan.contains("func _on_sui_ji_dian"), "进化面板含 _on_sui_ji_dian 回调")
	_du(jin_yuan.contains("func _geng_xin_sui_ji_an_niu"), "进化面板含 _geng_xin_sui_ji_an_niu 状态刷新")
	var neng_yuan := FileAccess.get_file_as_string("res://scripts/neng_li_dan_chuang.gd")
	_du(neng_yuan.contains("func sui_ji_jin_hua_jie_suan"), "升级弹窗公开结算 sui_ji_jin_hua_jie_suan")
	_du(neng_yuan.contains("func sui_ji_sheng_yu"), "升级弹窗公开读数 sui_ji_sheng_yu")
	# C2：双弹窗同父（真局 Main 结构）——面板点击走同一结算，共享每局 1 次
	var yuan_dian_liang = CunDang.yi_dian_liang_jin_hua.duplicate(true)  # 图鉴备份：测试点亮不落档
	var jin = load("res://scenes/JinHuaDanChuang.tscn").instantiate()
	var neng = load("res://scenes/NengLiDanChuang.tscn").instantiate()
	add_child(neng)
	add_child(jin)
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60
	_du(jin.sui_ji_an_niu.visible and not jin.sui_ji_an_niu.disabled,
			"双弹窗同父：面板随机进化入口可见可用（初始剩 1 次）")
	jin._kai_shi()
	_du(jin.visible and get_tree().paused, "进化面板打开（全场暂停）")
	jin._on_sui_ji_dian()
	_dui(neng.sui_ji_sheng_yu(), 0, "面板点击扣减升级弹窗同一计数（剩 0）")
	_du(not jin.visible and jin.dang_qian_san_zhang.is_empty(), "面板结算后收起（随机三件套接管）")
	_du(not get_tree().paused, "结算里先解冻（同弹窗口径，演出时间流动）")
	_du(ZhangBen.dang_qian_jin_hua != null, "随机三件套①——形态随机进化入账")
	_du(ZhangBen.zhu_dong_dang.size() >= 1, "随机三件套②——随机主动技入账")
	_du(ZhangBen.bei_dong_ceng.size() >= 1, "随机三件套③——随机被动入账")
	_du(ZhangBen.jin_hua_yan_chu_zhong, "走既有进化演出收口（演出中免伤冻结）")
	# C3：共享计数双向置灰——升级弹窗与面板谁先用掉，另一边都置灰且点击无效
	neng._geng_xin_sui_ji_an_niu()
	_du(neng._sui_ji_an_niu.disabled and String(neng._sui_ji_an_niu.text).contains("剩 0"),
			"升级弹窗按钮同步置灰（剩 0 文案）")
	neng.visible = true
	var ding_yi_xing: JinHua = ZhangBen.dang_qian_jin_hua
	neng._on_sui_ji_jin_hua_dian()
	neng.visible = false
	_du(ZhangBen.dang_qian_jin_hua == ding_yi_xing and neng.sui_ji_sheng_yu() == 0,
			"次数耗尽后升级弹窗点击无效（共享计数不重置）")
	jin._kai_shi()
	_du(jin.sui_ji_an_niu.disabled, "面板入口同步置灰（同一计数已耗尽）")
	jin._on_sui_ji_dian()
	_du(ZhangBen.dang_qian_jin_hua == ding_yi_xing and jin.visible,
			"次数耗尽后面板点击无效（面板不关、不再入账）")
	get_tree().paused = false
	jin.visible = false  # 手动清场：jin 随后 free（typed 数组属性跨脚本赋值不可行，直接丢弃实例）
	# C4：独立场景找不到升级弹窗兄弟 → 入口隐藏不炸
	jin.queue_free()
	neng.queue_free()
	await get_tree().process_frame
	var jin2 = load("res://scenes/JinHuaDanChuang.tscn").instantiate()
	add_child(jin2)
	await get_tree().process_frame
	_du(not jin2.sui_ji_an_niu.visible, "无升级弹窗兄弟时面板入口隐藏（测试/独立场景不炸）")
	jin2.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(5.4).timeout  # 等既有进化演出收口（5 秒墙钟）
	_du(not ZhangBen.jin_hua_yan_chu_zhong, "演出到点解冻（jie_shu_jin_hua_yan_chu 收口）")
	CunDang.yi_dian_liang_jin_hua = yuan_dian_liang  # 图鉴还原
	ZhangBen.chong_zhi()
