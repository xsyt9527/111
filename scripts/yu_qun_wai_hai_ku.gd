class_name YuQunWaiHaiKu
extends RefCounted
# 外海块管家（批次 82 第三刀，2026-12-14 从 yu_qun.gd 分权）：祖海九宫之外四向外海的
# 分块生命周期——按环数成色惰性建块、走远弃块、记录⇄实体双向往返、块内虚拟互吃、家块夹取。
# 块记录字典 _wai_kuai_zu 与窗口计时随簇走；祖海记录 _fang_jian_yu_qun 仍在 qun
# （组件经反向引用 `qun` 跨读桥接函数），static 换算（kuai_hao/kuai_ring）留在 YuQun（HaiTu 依赖）。

var qun: Node2D = null  # 反向引用鱼群（yu_qun.gd 在 _init 注入；门面 _jie 幂等补注）
var _wai_kuai_zu := {}  # 外海块记录：Vector2i → 记录数组（祖海仍用 qun._fang_jian_yu_qun）
# 注：窗口节拍累计 _chuang_kou_ji_shi 留在 qun（_zou_wu_xian 主循环专用）


func wai_kuai_ji_lu(key: Vector2i) -> Array:
	# 测试只读接口：某个外海块的记录数组
	return _wai_kuai_zu.get(key, [])


func wai_kuai_shu() -> int:
	# 测试只读接口：当前保留的外海块数
	return _wai_kuai_zu.size()


func di_kuai_zou_yuan(dang_qian_kuai: Vector2i) -> void:
	# 弃块：超出保留半径的外海块整块丢弃（重访时按新随机重新生成；祖海九宫永不丢）
	for key in _wai_kuai_zu.keys():
		if maxi(absi(key.x - dang_qian_kuai.x), absi(key.y - dang_qian_kuai.y)) > qun.WAI_KUAI_BAO_LIU_BAN_JING:
			_wai_kuai_zu.erase(key)


func _quan_kuai_ming_dan() -> Array[Vector2i]:
	# 全部在册块号：祖海九宫 + 外海字典
	var men: Array[Vector2i] = []
	for pian in range(qun.JIU_FANG_SHU):
		men.append(Vector2i(pian % 3, pian / 3))
	men.append_array(_wai_kuai_zu.keys())
	return men


func _kuai_ji_lu_qu(key: Vector2i) -> Array:
	# 块号 → 记录数组（只读语义：外海块不存在时返回临时空数组，别往里 append）
	if _shi_he_xin(key):
		return qun._fang_jian_yu_qun[key.y * 3 + key.x]
	return _wai_kuai_zu.get(key, [])


func _bao_zheng_kuai(key: Vector2i) -> Array:
	# 块号 → 记录数组（可写语义：外海块不存在就先按环数生成）
	if _shi_he_xin(key):
		return qun._fang_jian_yu_qun[key.y * 3 + key.x]
	if not _wai_kuai_zu.has(key):
		chu_jian_wai_kuai(key)
	return _wai_kuai_zu[key]


func _fu_gai_kuai(qu: Rect2) -> Array[Vector2i]:
	# 与矩形相交的全部块号
	var qi := YuQun.kuai_hao(qu.position)
	var mo := YuQun.kuai_hao(qu.end)
	var men: Array[Vector2i] = []
	for y in range(qi.y, mo.y + 1):
		for x in range(qi.x, mo.x + 1):
			men.append(Vector2i(x, y))
	return men


func chu_jian_wai_kuai(key: Vector2i) -> void:
	# 外海块成色：按环数定等级区间，越远越大越凶；只建记录，实体等窗口加载
	var fan := YuQun.wai_hai_deng_ji_fan_wei(YuQun.kuai_ring(key))
	var ji_lu: Array = []
	var qu: Rect2 = qun.kuai_rect(key)
	for i in range(qun.WAI_KUAI_MEI_KUAI_TIAO):
		var zhong := _chou_wai_hai_zhong(fan.y)
		if zhong == null:
			break
		var deng := randi_range(maxi(fan.x, int(zhong.dengji)), fan.y)
		var rec: Dictionary = qun._xin_ji_lu(zhong, qun._sui_ji_fang_nei_dian(qu),
				1.0 if randf() < 0.5 else -1.0,
				randf_range(zhong.sudu_fanwei.x, zhong.sudu_fanwei.y))
		rec["ti"] = float(deng)
		rec["nei_deng"] = deng
		ji_lu.append(rec)
	_wai_kuai_zu[key] = ji_lu


func _chou_wai_hai_zhong(zui_gao: int) -> YuZhong:
	# 外海鱼种：从上限往下 4 级里抽，等级越高权重越大（远处是猛兽的领地）
	# 批次 41：区域专属鱼是祖海九宫的土著，外海一律不出现
	var ke_xuan: Array[YuZhong] = []
	var zong := 0.0
	for z in qun.yu_zhong_zu:
		if z == null or z.dengji > zui_gao or z.dengji < maxi(1, zui_gao - 4):
			continue
		if z.qu_yu >= 0:
			continue
		ke_xuan.append(z)
		zong += pow(float(z.dengji), 1.5)
	if ke_xuan.is_empty() or zong <= 0.0:
		return null
	var dian := randf() * zong
	for z in ke_xuan:
		dian -= pow(float(z.dengji), 1.5)
		if dian <= 0.0:
			return z
	return ke_xuan.back()


func _shi_ti_hua(rec: Dictionary) -> void:
	# 记录 → 实体：按记录恢复鱼种/速度/朝向/体型/隐藏成长；贴脸记录沿远离方向推开
	var zhong = rec.get("zhong")
	if zhong == null:
		return
	var xin_yu: YuNpc = qun.YU_NPC_CHANGJING.instantiate()
	xin_yu.yu_zhong = zhong
	xin_yu.sudu = float(rec.get("su", 100.0))
	xin_yu.fangxiang = float(rec.get("fang", -1.0))
	var luo_dian := tui_kai_wan_jia(rec.get("wei", qun.fang_jian_qu.get_center()))
	xin_yu.position = luo_dian
	xin_yu.zai_ru_ti_xing(float(rec.get("ti", 1.0)),
			int(rec.get("nei_deng", 1)), int(rec.get("nei_jing_yan", 0)),
			float(rec.get("ying_yang", -1.0)), bool(rec.get("man_yang", false)))
	xin_yu.you_yu_qun_guan_li = true
	qun.add_child(xin_yu)
	rec["node"] = xin_yu
	rec["wei"] = luo_dian


func tui_kai_wan_jia(luo: Vector2) -> Vector2:
	# 贴脸保护（无房间可夹版）：离玩家不足 240px 的落点沿远离方向推到 240px
	var wan_jia: Node2D = qun._wu_xian_wan_jia
	if not is_instance_valid(wan_jia):
		return luo
	var tui := luo - wan_jia.global_position
	if tui.length() >= qun.JIA_ZAI_AN_QUAN_JIAN_JU:
		return luo
	if tui.length_squared() < 0.001:
		tui = Vector2.RIGHT
	return wan_jia.global_position + tui.normalized() * qun.JIA_ZAI_AN_QUAN_JIAN_JU


func _xie_hui_shi_ti(rec: Dictionary) -> void:
	# 实体 → 记录：回写全部状态字段并释放节点（记录保留，窗口再回来时恢复）
	var yu = rec.get("node")
	if typeof(yu) == TYPE_NIL:
		return
	if not is_instance_valid(yu):
		rec["node"] = null
		return
	if yu.si_le:
		return  # 死鱼交给同步清理
	rec["wei"] = yu.position
	rec["ti"] = yu.tixing
	rec["nei_deng"] = yu.deng_ji_nei
	rec["nei_jing_yan"] = yu.jing_yan_nei
	rec["ying_yang"] = yu.ying_yang_zhi
	rec["man_yang"] = yu.man_yang_pin
	rec["su"] = yu.sudu
	rec["fang"] = yu.fangxiang
	rec["node"] = null
	if yu.get_parent() == qun:
		qun.remove_child(yu)
	yu.queue_free()


func tong_bu_shi_ti() -> void:
	# 每帧同步：视野附近各块的有实体记录回写状态、清死鱼；跨块迁移的记录归入新块
	if not is_instance_valid(qun._wu_xian_wan_jia):
		return
	var fang_wei: Rect2 = qun._shi_jiao_fan_wei().grow(qun.WU_XIAN_HUI_SHOU_BIAN_JU + 400.0)
	for key in _fu_gai_kuai(fang_wei):
		var ji_lu: Array = _kuai_ji_lu_qu(key)
		for i in range(ji_lu.size() - 1, -1, -1):
			var rec: Dictionary = ji_lu[i]
			var yu = rec.get("node")
			if typeof(yu) == TYPE_NIL:
				continue
			if not is_instance_valid(yu) or yu.si_le:
				ji_lu.remove_at(i)
				continue
			rec["wei"] = yu.position
			rec["ti"] = yu.tixing
			rec["nei_deng"] = yu.deng_ji_nei
			rec["nei_jing_yan"] = yu.jing_yan_nei
			rec["ying_yang"] = yu.ying_yang_zhi
			rec["man_yang"] = yu.man_yang_pin
			rec["su"] = yu.sudu
			rec["fang"] = yu.fangxiang
			jia_zhu_dao_kuai(yu, key)  # 家块外扩 60px 缓冲带：越界夹回并翻转
			var xin_kuai := YuQun.kuai_hao(yu.position)
			if xin_kuai != key:
				ji_lu.remove_at(i)
				_bao_zheng_kuai(xin_kuai).append(rec)


func jia_zhu_dao_kuai(yu: YuNpc, key: Vector2i) -> void:
	# 无限世界版边界夹取：托管鱼留在自己家块外扩 60px 的缓冲带内（与祖海房间规则同款）
	var bian: Rect2 = qun.kuai_rect(key).grow(qun.FANG_JIAN_WAI_BIAN_JU)
	var wei: Vector2 = yu.position
	if wei.x < bian.position.x:
		wei.x = bian.position.x
		yu.fangxiang = 1.0
	elif wei.x > bian.end.x:
		wei.x = bian.end.x
		yu.fangxiang = -1.0
	if wei.y < bian.position.y:
		wei.y = bian.position.y
	elif wei.y > bian.end.y:
		wei.y = bian.end.y
	if wei != yu.position:
		yu.position = wei


func xu_ni_hu_chi_wai_kuai() -> void:
	# 外海块虚拟互吃：与 A14 实体互吃同口径（140px / 1.1 倍 / 35%），按块内记录结算
	if _wai_kuai_zu.is_empty():
		return
	for key in _wai_kuai_zu.keys():
		var ji_lu: Array = _wai_kuai_zu[key]
		var i := 0
		while i < ji_lu.size():
			var chi: Dictionary = ji_lu[i]
			var chi_huo = chi.get("node")
			if typeof(chi_huo) != TYPE_NIL and is_instance_valid(chi_huo) and not chi_huo.si_le:
				i += 1
				continue
			var zui_xiao_idx := -1
			var zui_ti := INF
			for j in range(ji_lu.size()):
				if j == i:
					continue
				var mu: Dictionary = ji_lu[j]
				var mu_huo = mu.get("node")
				if typeof(mu_huo) != TYPE_NIL and is_instance_valid(mu_huo) and not mu_huo.si_le:
					continue
				if float(chi.get("ti", 1.0)) < float(mu.get("ti", 1.0)) * qun.SHU_ZHI.TUN_CHI_BEI_LV:
					continue
				var ju: float = (mu.get("wei", Vector2.ZERO) as Vector2).distance_to(
						chi.get("wei", Vector2.ZERO))
				if ju > qun.SHU_ZHI.NPC_HU_CHI_BAN_JING:
					continue
				if float(mu.get("ti", 1.0)) < zui_ti - 0.0001:
					zui_ti = float(mu.get("ti", 1.0))
					zui_xiao_idx = j
			if zui_xiao_idx >= 0 and randf() < qun.SHU_ZHI.NPC_HU_CHI_GAI_LV:
				qun._xu_ni_chi_diao(chi, ji_lu[zui_xiao_idx], -1)
				ji_lu.remove_at(zui_xiao_idx)
				if zui_xiao_idx < i:
					i -= 1
			i += 1


func zhao_shi_ti_ji_lu(yu: Node) -> Dictionary:
	# 全表找某实体的记录（即时回写用）：按块扫，找不到返回空字典
	for key in _quan_kuai_ming_dan():
		for rec in _kuai_ji_lu_qu(key):
			if rec.get("node") == yu:
				return rec
	return {}


static func _shi_he_xin(key: Vector2i) -> bool:
	# 是否祖海核心九宫（0..2 × 0..2）
	return key.x >= 0 and key.x <= 2 and key.y >= 0 and key.y <= 2


func wai_kuai_you(key: Vector2i) -> bool:
	# 块是否已在册（惰性建块判重用）
	return _wai_kuai_zu.has(key)
