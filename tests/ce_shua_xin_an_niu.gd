extends Node2D
# 批次 30：升级三选一「刷新」按钮验收——每局基础 1 次 + 成就加成（每解锁 10 个成就 +1，
# 封顶 +2）、用完置灰、刷新重随机（排除已出现的组合）、局内计数不存档（场景重载即复位）。
# 成就口径 = 形态解锁（免费/广告/累计成就值/累计通关四种来源，CunDang.shi_fou_jie_suo 统一判定；
# 成就加成在弹窗 _ready 按存档解锁状态推算，不新增存档字段）。
# 时序无关原则：不赌墙钟；随机断言只断「有/无/互异」，不断「恰好某组合」。
# 存档安全：CunDang.lu_jing 重定向到临时文件，测试完恢复内存状态并删临时档。

var shi_bai := 0
var tong_guo := 0
var _dan_jiao_ben: GDScript = load("res://scripts/neng_li_dan_chuang.gd")  # 弹窗脚本（取常量/纯函数）
# CunDang 内存状态备份（不写回正式存档）
var _bei_fen_sheng_li := 0
var _bei_fen_cheng_jiu_zhi := 0
var _bei_fen_lei_ji := 0
var _bei_fen_ya_li := 0
var _bei_fen_bao_di := false
var _bei_fen_shou_ju := false
var _bei_fen_bian_hao: StringName = &""
var _bei_fen_yong_jiu: Array[StringName] = []
var _bei_fen_guang_gao: Array[StringName] = []
var _bei_fen_dian_liang: Array[StringName] = []
var _bei_fen_yi_chi: Array[StringName] = []


func _dui(msg: String, tiao_jian: bool) -> void:
	if tiao_jian:
		tong_guo += 1
		print("PASS: " + msg)
	else:
		shi_bai += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)


func _zhen(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _zu_bian_hao(zu: Array) -> Array:
	# 三张卡的 bian_hao 列表（排序后比较多重集：顺序无关地判断「是否同一组合」）
	var jie_guo := []
	for neng in zu:
		jie_guo.append((neng as NengLi).bian_hao)
	jie_guo.sort()
	return jie_guo


func _cun_dang_bei_fen() -> void:
	_bei_fen_sheng_li = CunDang.sheng_li_ci_shu
	_bei_fen_cheng_jiu_zhi = CunDang.cheng_jiu_zhi
	_bei_fen_lei_ji = CunDang.lei_ji_cheng_jiu_zhi
	_bei_fen_ya_li = CunDang.ya_li_xiu_zheng
	_bei_fen_bao_di = CunDang.you_dai_zhu_dong_bao_di
	_bei_fen_shou_ju = CunDang.shou_ju_jiao_ben_yi_zhi_xing
	_bei_fen_bian_hao = CunDang.dang_qian_bian_hao
	_bei_fen_yong_jiu.assign(CunDang.yong_jiu_xing_tai)
	_bei_fen_guang_gao.assign(CunDang.yi_kan_guang_gao)
	_bei_fen_dian_liang.assign(CunDang.yi_dian_liang_jin_hua)
	_bei_fen_yi_chi.assign(CunDang.yi_chi_yu_zhong)
	# 临时档路径：本测试的所有 bao_cun() 都写这里，正式存档不被碰
	CunDang.lu_jing = "user://ce_shua_xin_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func _cun_dang_hui_fu() -> void:
	CunDang.sheng_li_ci_shu = _bei_fen_sheng_li
	CunDang.cheng_jiu_zhi = _bei_fen_cheng_jiu_zhi
	CunDang.lei_ji_cheng_jiu_zhi = _bei_fen_lei_ji
	CunDang.ya_li_xiu_zheng = _bei_fen_ya_li
	CunDang.you_dai_zhu_dong_bao_di = _bei_fen_bao_di
	CunDang.shou_ju_jiao_ben_yi_zhi_xing = _bei_fen_shou_ju
	CunDang.dang_qian_bian_hao = _bei_fen_bian_hao
	CunDang.yong_jiu_xing_tai = _bei_fen_yong_jiu.duplicate()
	CunDang.yi_kan_guang_gao = _bei_fen_guang_gao.duplicate()
	CunDang.yi_dian_liang_jin_hua = _bei_fen_dian_liang.duplicate()
	CunDang.yi_chi_yu_zhong = _bei_fen_yi_chi.duplicate()
	var lu_jing := CunDang.lu_jing
	if FileAccess.file_exists(lu_jing):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(lu_jing))
	CunDang.lu_jing = "user://shenhaishiji_jin_du.json"  # 恢复正式路径（此后不再写档）


func _ready() -> void:
	print("========== 三选一刷新按钮验收开始 ==========")
	# _kai_shi 会暂停整棵树：测试根节点设 ALWAYS 保证验收流程不被冻住（结局画面用例同口径）
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cun_dang_bei_fen()
	await _jia_cheng_chun_han_shu()
	await _jie_suo_shu_tui_suan()
	await _shua_xin_shi_zhan()
	_cun_dang_hui_fu()
	# 收卷（与其余场景测试同口径）：停 BGM/音效再退，防 AudioStreamWAV still-in-use 报红
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	await get_tree().create_timer(0.3).timeout
	YinXiang.quan_ting()
	await get_tree().create_timer(0.1).timeout
	print("Results: %d passed, %d failed" % [tong_guo, shi_bai])
	print("========== 三选一刷新按钮验收结束：失败 %d 项 ==========" % shi_bai)
	get_tree().quit(1 if shi_bai > 0 else 0)


# ---------- 用例组 1：加成纯函数（10/20/30 档位 + 封顶） ----------

func _jia_cheng_chun_han_shu() -> void:
	print("用例组 1：成就加成纯函数（每解锁 10 个成就 +1 次，封顶 +2）")
	_dui("0 成就：加成 +0", _dan_jiao_ben.cheng_jiu_jia_cheng(0) == 0)
	_dui("9 成就：加成 +0", _dan_jiao_ben.cheng_jiu_jia_cheng(9) == 0)
	_dui("10 成就：加成 +1", _dan_jiao_ben.cheng_jiu_jia_cheng(10) == 1)
	_dui("19 成就：加成 +1", _dan_jiao_ben.cheng_jiu_jia_cheng(19) == 1)
	_dui("20 成就：加成 +2", _dan_jiao_ben.cheng_jiu_jia_cheng(20) == 2)
	_dui("30 成就：封顶仍 +2", _dan_jiao_ben.cheng_jiu_jia_cheng(30) == 2)
	_dui("40 成就：防溢出仍 +2", _dan_jiao_ben.cheng_jiu_jia_cheng(40) == 2)
	_dui("每局刷新总数 = 基础 1 次 + 成就加成",
			_dan_jiao_ben.ben_ju_shua_xin_zong_shu(0) == 1
			and _dan_jiao_ben.ben_ju_shua_xin_zong_shu(10) == 2
			and _dan_jiao_ben.ben_ju_shua_xin_zong_shu(20) == 3
			and _dan_jiao_ben.ben_ju_shua_xin_zong_shu(30) == 3)


# ---------- 用例组 2：成就解锁数推算（清进度 / 全解锁两态） ----------

func _jie_suo_shu_tui_suan() -> void:
	print("用例组 2：成就解锁数推算（弹窗 _ready 按存档状态定死，中途解锁不追溯）")
	var zong_shu := CunDang.suo_you_xing_tai().size()
	CunDang.tiao_shi_qing_chu_jin_du()  # 进度归零（写临时档）
	var dan: CanvasLayer = load("res://scenes/NengLiDanChuang.tscn").instantiate()
	add_child(dan)
	await get_tree().process_frame
	var qing_kong_shu: int = dan._cheng_jiu_jie_suo_shu()
	_dui("清进度：解锁数不超总数", qing_kong_shu <= zong_shu)
	_dui("清进度：本局刷新次数 = 基础 1 次（加成 0）",
			dan._ben_ju_sheng_yu == _dan_jiao_ben.SHUA_XIN_JI_CHU)
	dan.queue_free()
	await get_tree().process_frame
	# 全解锁：成就加成按解锁数档位自动推算（形态总数 11 → 达 10 档 +1）
	CunDang.tiao_shi_jie_suo_quan_bu()
	var dan2: CanvasLayer = load("res://scenes/NengLiDanChuang.tscn").instantiate()
	add_child(dan2)
	await get_tree().process_frame
	_dui("全解锁：解锁数 = 形态总数", dan2._cheng_jiu_jie_suo_shu() == zong_shu)
	_dui("全解锁：本局刷新次数 = 基础 1 + 加成（按解锁数档位推算）",
			dan2._ben_ju_sheng_yu == _dan_jiao_ben.ben_ju_shua_xin_zong_shu(zong_shu)
			and dan2._ben_ju_sheng_yu == _dan_jiao_ben.SHUA_XIN_JI_CHU
					+ _dan_jiao_ben.cheng_jiu_jia_cheng(zong_shu))
	# 成就中途解锁不追溯本局：dan2 实例化后改解锁状态，剩余次数不变（开窗时定死）
	CunDang.tiao_shi_qing_chu_jin_du()
	_dui("成就中途解锁不追溯本局",
			dan2._ben_ju_sheng_yu == _dan_jiao_ben.ben_ju_shua_xin_zong_shu(zong_shu))
	# 刷新次数不进存档（局内计数，重开场景即复位；存档只走既有字段）
	var cun_wen := FileAccess.open(CunDang.lu_jing, FileAccess.READ)
	var quan_wen: String = cun_wen.get_as_text() if cun_wen != null else ""
	_dui("刷新次数不进存档（无新增字段）", not quan_wen.contains("shua_xin")
			and not quan_wen.contains("sheng_yu"))
	dan2.queue_free()
	await get_tree().process_frame


# ---------- 用例组 3：刷新实战（消耗/重随机/排除组合/用完置灰/局内复位） ----------

func _shua_xin_shi_zhan() -> void:
	print("用例组 3：刷新实战（每局 1 次、用完变灰、刷新重随机、场景重载复位）")
	var dan: CanvasLayer = load("res://scenes/NengLiDanChuang.tscn").instantiate()
	add_child(dan)
	await get_tree().process_frame
	dan._rng.seed = 20260430  # 固定种子：随机断言仍只断有/无/互异，不赌具体组合
	dan._kai_shi()  # 开一轮三选一（visible + 全场暂停）
	_dui("弹窗打开且全场暂停", dan.visible and get_tree().paused)
	_dui("首轮抽出 3 张", dan.dang_qian_san_zhang.size() == 3)
	var jiu_zu := _zu_bian_hao(dan.dang_qian_san_zhang)
	var shi_qian: int = dan._ben_ju_sheng_yu
	dan._on_shua_xin_dian()
	_dui("刷新消耗一次", dan._ben_ju_sheng_yu == shi_qian - 1)
	_dui("刷新后仍是 3 张", dan.dang_qian_san_zhang.size() == 3)
	_dui("刷新重随机：组合已变（排除已出现的组合）",
			not (_zu_bian_hao(dan.dang_qian_san_zhang) == jiu_zu))
	var ka_ming: Array = [
		dan.get_node("KaPianZu/Ka1/KaZhong1/MingCheng").text,
		dan.get_node("KaPianZu/Ka2/KaZhong2/MingCheng").text,
		dan.get_node("KaPianZu/Ka3/KaZhong3/MingCheng").text,
	]
	var ka_ming_qi := true
	for i in dan.dang_qian_san_zhang.size():
		# 批次31：卡面文案走 _ka_mian_ming_cheng——已拥有的技能会标「<技能名> · 升级」
		if ka_ming[i] != dan._ka_mian_ming_cheng(dan.dang_qian_san_zhang[i]):
			ka_ming_qi = false
	_dui("刷新后卡面文案同步重写", ka_ming_qi)
	var wu_sheng_ji := true
	for neng in dan.dang_qian_san_zhang:
		if dan._ka_mian_ming_cheng(neng) != neng.ming_zi:
			wu_sheng_ji = false
	_dui("空局（未装备任何技能）不应出现「· 升级」卡", wu_sheng_ji)
	_dui("刷新后仍保持暂停且弹窗可见", dan.visible and get_tree().paused)
	_dui("按钮文案带剩余次数", dan._shua_xin_an_niu.text.contains(str(dan._ben_ju_sheng_yu)))
	# 用完置灰：连续按到 0
	while dan._ben_ju_sheng_yu > 0:
		dan._on_shua_xin_dian()
	_dui("次数耗尽", dan._ben_ju_sheng_yu == 0)
	_dui("用完置灰", dan._shua_xin_an_niu.disabled)
	var zui_hou_zu := _zu_bian_hao(dan.dang_qian_san_zhang)
	dan._on_shua_xin_dian()  # 耗尽后再按：无效果
	_dui("耗尽后再按不消耗不重随机",
			dan._ben_ju_sheng_yu == 0 and _zu_bian_hao(dan.dang_qian_san_zhang) == zui_hou_zu)
	_dui("按钮文案归 0", dan._shua_xin_an_niu.text.contains("0"))
	# 弹窗关着按刷新无效果（防误触）
	dan.visible = false
	dan._ben_ju_sheng_yu = 1
	dan._on_shua_xin_dian()
	_dui("弹窗关着按刷新无效果", dan._ben_ju_sheng_yu == 1)
	dan._ben_ju_sheng_yu = 0
	get_tree().paused = false  # 收摊：解开暂停再销毁
	dan.queue_free()
	await get_tree().process_frame
	# 局内重置：场景重载（重开一局）即复位——重新实例化计数回满，与上局用掉无关
	var dan3: CanvasLayer = load("res://scenes/NengLiDanChuang.tscn").instantiate()
	add_child(dan3)
	await get_tree().process_frame
	_dui("局内重置：场景重载后刷新次数回满（不存档）",
			dan3._ben_ju_sheng_yu == _dan_jiao_ben.ben_ju_shua_xin_zong_shu(dan3._cheng_jiu_jie_suo_shu()))
	dan3.queue_free()
	await get_tree().process_frame
