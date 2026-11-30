extends Node2D
# 无限世界（2026-11-29）验收：四向外海分块生成/回收、越远越大越凶、
# 出生点温和生态不受影响、外海植物确定性重生成。
# 时序无关原则：轮询到位、不赌墙钟；数量类断言只断「有/无/区间」，不断「恰好 N」。

var shi_bai := 0
var tong_guo := 0
var _tou: Array[int] = []


func _ready() -> void:
	print("========== 无限世界验收开始 ==========")
	await _wu_xian_shou_ling()
	print("Results: %d passed, %d failed" % [tong_guo, shi_bai])
	print("========== 无限世界验收结束：失败 %d 项 ==========" % shi_bai)
	if shi_bai > 0:
		get_tree().quit(1)
	else:
		get_tree().quit(0)


func _cuo(wen: String) -> void:
	shi_bai += 1
	_tou.append(1)
	push_error("FAIL: " + wen)
	print("FAIL: " + wen)


func _dui(msg: String, tiao_jian: bool) -> void:
	if tiao_jian:
		tong_guo += 1
		print("PASS: " + msg)
	else:
		_cuo(msg)


func _zhen(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wu_xian_shou_ling() -> void:
	# ---- 用例 1：分块纯函数 ----
	print("用例 1：块号 / 环数 / 外海成色区间")
	_dui("块号换算四向无界", YuQun.kuai_hao(Vector2(-1, -1)) == Vector2i(-1, -1)
			and YuQun.kuai_hao(Vector2(1376 * 10, 768 * 5)) == Vector2i(10, 5))
	_dui("祖海内环数 0", YuQun.kuai_ring(Vector2i(0, 0)) == 0 and YuQun.kuai_ring(Vector2i(2, 2)) == 0)
	_dui("紧贴祖海是第 1 环", YuQun.kuai_ring(Vector2i(-1, 3)) == 1 and YuQun.kuai_ring(Vector2i(3, 3)) == 1)
	_dui("对角环数取大", YuQun.kuai_ring(Vector2i(-2, 5)) == 3)
	_dui("环 1 成色 1~3 级", YuQun.wai_hai_deng_ji_fan_wei(1) == Vector2i(1, 3))
	_dui("环 2 成色 3~5 级", YuQun.wai_hai_deng_ji_fan_wei(2) == Vector2i(3, 5))
	_dui("环 3 成色 5~7 级", YuQun.wai_hai_deng_ji_fan_wei(3) == Vector2i(5, 7))
	_dui("环 4 成色 7~9 级", YuQun.wai_hai_deng_ji_fan_wei(4) == Vector2i(7, 9))
	_dui("环 5+ 封顶 9~10 级", YuQun.wai_hai_deng_ji_fan_wei(5) == Vector2i(9, 10)
			and YuQun.wai_hai_deng_ji_fan_wei(50) == Vector2i(9, 10))

	# ---- 夹具：YuQun + 假玩家 + 相机（场景模式，Autoload 齐全）----
	ZhangBen.deng_ji = 0
	ZhangBen.ju_nei_shi_jian = 0.0
	var qun: YuQun = load("res://scripts/yu_qun.gd").new()
	var ds := Timer.new()
	ds.name = "Dingshi"
	qun.add_child(ds)
	add_child(qun)
	var zhong: Array[YuZhong] = []
	for ming in ["lan_yu", "qi_yu", "cheng_yu", "lv_yu", "zong_yu", "jian_yu", "fen_yu", "ye_deng_long_yu"]:
		var z := load("res://data/yuzhong/%s.tres" % ming) as YuZhong
		if z != null:
			zhong.append(z)
	_dui("夹具：鱼种表 ≥5 条", zhong.size() >= 5)
	qun.yu_zhong_zu = zhong
	var wan_jia := Node2D.new()
	wan_jia.add_to_group("player")
	wan_jia.global_position = Vector2(2064, 1152)  # 出生点：祖海中心
	add_child(wan_jia)
	var xiang_ji := Camera2D.new()
	xiang_ji.position = wan_jia.global_position
	add_child(xiang_ji)
	xiang_ji.make_current()  # 先进树再设当前，否则取不到视口相机
	qun.kai_qi_wu_xian(wan_jia)
	await _zhen(10)

	# ---- 用例 2：出生点温和生态 + 固定物不动 ----
	print("用例 2：出生点温和生态（祖海九宫照旧）")
	var he_xin_ok := true
	for pian in range(9):
		var ji: Array = qun.fang_jian_ji_lu(pian)
		if ji.size() != 50:  # 批次 6：同屏上限 35→50，祖海预置同步抬
			he_xin_ok = false
	_dui("祖海九宫每房 50 条预置记录（口径不变）", he_xin_ok)
	var zui_da := 0.0
	for pian in range(9):
		for rec in qun.fang_jian_ji_lu(pian):
			zui_da = maxf(zui_da, float(rec.get("ti", 1.0)))
	_dui("祖海开局记录全温和（ti ≤ 3）", zui_da <= 3.0)
	# 设计：开局玩家周围半径 2 的外海块就预生成（四向开放），但全是贴着祖海的第 1 环温和带
	var wai_1_kuai := qun.wai_kuai_ji_lu(Vector2i(3, 1))
	var wai_1_max := 0.0
	for rec in wai_1_kuai:
		wai_1_max = maxf(wai_1_max, float(rec.get("ti", 1.0)))
	_dui("开局环形预生成的外海块成色 ≤ 3 级（出生点四周温和）", wai_1_max <= 3.0)
	var shi_ti := 0
	for pian in range(9):
		for rec in qun.fang_jian_ji_lu(pian):
			if typeof(rec.get("node")) != TYPE_NIL:
				shi_ti += 1
	_dui("视野内记录已实体化（> 0）", shi_ti > 0)
	_dui("实体数不破上限（≤ 62）", qun._dangqian_yu_shu() <= 62)  # 批次 6：42→62，随同屏上限 50 抬

	# ---- 用例 3：越游越有鱼 + 越远越大越凶 ----
	print("用例 3：东游 6 块（第 4 环）：外海分块生成、成色随环数抬升")
	wan_jia.global_position = Vector2(1376 * 6.5, 768 * 1.5)  # 块 (6,1)：第 4 环
	xiang_ji.position = wan_jia.global_position
	await _zhen(40)
	_dui("外海块已按需生成（> 0）", qun.wai_kuai_shu() > 0)
	_dui("脚下第 4 环块有记录", qun.wai_kuai_ji_lu(Vector2i(6, 1)).size() > 0)
	# 成色断言用「无实体污染」的纯净块：脚下块里的活鱼会互吃成长（实测见过 8 吃 7 长到 15），
	# 而外海纯记录不参与虚拟互吃/暗池/补底，档位恒为生成时的环数区间
	var chun_4 := qun.wai_kuai_ji_lu(Vector2i(6, -1))  # 第 4 环、玩家北边隔 1 块，加载圈外
	_dui("第 4 环纯净邻块已按需生成", chun_4.size() > 0)
	var di_4 := 99.0
	var gao_4 := 0.0
	for rec in chun_4:
		di_4 = minf(di_4, float(rec.get("ti", 1.0)))
		gao_4 = maxf(gao_4, float(rec.get("ti", 1.0)))
	_dui("第 4 环成色 7~9 级（纯净块 min ≥ 7）", di_4 >= 7.0)
	_dui("第 4 环成色不越顶（纯净块 max ≤ 9）", gao_4 <= 9.0)
	# 回撤到第 1 环做温和对照
	wan_jia.global_position = Vector2(1376 * 3.5, 768 * 1.5)  # 块 (3,1)：第 1 环
	xiang_ji.position = wan_jia.global_position
	await _zhen(40)
	_dui("第 1 环块有记录", qun.wai_kuai_ji_lu(Vector2i(3, 1)).size() > 0)
	var chun_1 := qun.wai_kuai_ji_lu(Vector2i(1, -1))  # 第 1 环、玩家西北方向，加载圈外
	_dui("第 1 环纯净邻块已按需生成", chun_1.size() > 0)
	var gao_1 := 0.0
	for rec in chun_1:
		gao_1 = maxf(gao_1, float(rec.get("ti", 1.0)))
	_dui("第 1 环成色 ≤ 3 级（贴着祖海仍温和）", gao_1 <= 3.0)
	_dui("越远越凶：第 4 环纯净块最小体型 > 第 1 环纯净块最大体型", di_4 > gao_1)

	# ---- 用例 4：屏外回收 + 远块丢弃 + 出生点不受影响 ----
	print("用例 4：游回出生点——屏外实体回收、超出保留半径的外海块丢弃")
	var shi_ti_wai := qun._dangqian_yu_shu()
	_dui("外海在场实体 > 0（回收前）", shi_ti_wai > 0)
	wan_jia.global_position = Vector2(2064, 1152)
	xiang_ji.position = wan_jia.global_position
	await _zhen(60)  # 走完几个窗口节拍：实体写回、外海块按半径丢弃
	_dui("第 4 环块已丢弃（超出保留半径 3）", qun.wai_kuai_ji_lu(Vector2i(6, 1)).is_empty())
	_dui("第 1 环块仍在保留半径内", qun.wai_kuai_ji_lu(Vector2i(3, 1)).size() > 0)
	_dui("屏外实体已回收（在场数 ≤ 62）", qun._dangqian_yu_shu() <= 62)
	var he_xin_2 := true
	for pian in range(9):
		if qun.fang_jian_ji_lu(pian).is_empty():
			he_xin_2 = false
	_dui("游一圈回来祖海九宫记录都在（核心永不整块丢弃）", he_xin_2)

	# ---- 用例 5：外海植物分块 + 确定性重生成 ----
	print("用例 5：外海植物跟着块走、同块重访长得一模一样")
	var zhi_wu: ZhiWuQun = load("res://scripts/zhi_wu_qun.gd").new()
	add_child(zhi_wu)
	zhi_wu.kai_qi_wu_xian()
	wan_jia.global_position = Vector2(1376 * 5.5, 768 * 2.5)  # 块 (5,2)：第 3 环
	xiang_ji.position = wan_jia.global_position
	await _zhen(90)
	_dui("外海块植物已生成（> 0 块）", zhi_wu.wai_kuai_zhu_shu() > 0)
	var jian_1: Array = zhi_wu.wai_kuai_zhu(Vector2i(5, 2))
	_dui("脚下块有植物（4 株）", jian_1.size() == 4)
	var wei_1: Array[Vector2] = []
	for zhu in jian_1:
		if is_instance_valid(zhu):
			wei_1.append((zhu as Node2D).global_position)
	_dui("块内 4 株位置都已落位", wei_1.size() == 4)
	# 走远 → 块回收；回来 → 同一种子重生成
	wan_jia.global_position = Vector2(2064, 1152)
	xiang_ji.position = wan_jia.global_position
	await _zhen(90)
	_dui("走远后外海植物块已回收", zhi_wu.wai_kuai_zhu(Vector2i(5, 2)).is_empty())
	wan_jia.global_position = Vector2(1376 * 5.5, 768 * 2.5)
	xiang_ji.position = wan_jia.global_position
	await _zhen(90)
	var jian_2: Array = zhi_wu.wai_kuai_zhu(Vector2i(5, 2))
	var tong_yang: bool = jian_2.size() == 4
	if tong_yang:
		for i in range(4):
			var zhu_2 := jian_2[i] as Node2D
			if zhu_2 == null or zhu_2.global_position.distance_to(wei_1[i]) > 0.5:
				tong_yang = false
	_dui("重访同一块：植物位置分毫不差（确定性种子）", tong_yang)

	# ---- 收尾 ----
	zhi_wu.queue_free()
	wan_jia.queue_free()
	qun.queue_free()
