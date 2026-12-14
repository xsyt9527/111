extends RefCounted
class_name VfxUltraActive39

## 《深海食纪》全量 39 条主动技能 · Ultra 具象加强版（Godot 4.7.2）
## 覆盖：§3 通用主动 (6) + §5 P1 通用主动 (8) + §5 P1 鱼种专属主动 (25) = 39 条
## 特点：
##   - 水刀多段错帧锯齿水刃 + 马赫空化锥；强酸喷吐真从嘴尖喷出 + 落地持续冒泡酸池
##   - 7 条突刺/冲锋/螺旋技与流星跃支持 get_fish_pose(id, p) 驱动鱼体位移/弧跃/残影
##   - 荆冠反甲鱼身附魔荆棘刺 + 旋转王冠；孔雀幻影 2 条绕飞幻影鱼 + 三色残影；诅咒孢子真实蘑菇孢子体

static func _ease3(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)

static func _dash_pose(p: float, dist: float, arc_y: float = 0.0, spin: bool = false, tint: Color = Color.CYAN) -> Dictionary:
	var u := _ease3(minf(1.0, p / 0.62))
	var ret := clampf((p - 0.68) / 0.32, 0.0, 1.0) if p > 0.68 else 0.0
	var cur_u := lerpf(1.0, 0.0, ret * ret) if ret > 0.0 else u
	var dx := lerpf(-24.0, dist, cur_u)
	var dy := -sin(cur_u * PI) * arc_y
	var after: Array[Dictionary] = []
	if p < 0.72:
		for k in range(1, 5):
			var pu := maxf(0.0, cur_u - float(k) * 0.14)
			after.append({
				"offset": Vector2(lerpf(-24.0, dist, pu), -sin(pu * PI) * arc_y),
				"rot": pu * 0.15 if spin else 0.0,
				"scale": Vector2(1.18, 0.85),
				"tint": tint,
				"alpha": (1.0 - float(k) * 0.2) * 0.52 * (1.0 - ret),
			})
	return {
		"offset": Vector2(dx, dy),
		"rot": (( -0.32 if cur_u < 0.5 else 0.28) * (1.0 - ret)) if arc_y > 10.0 else 0.0,
		"scale": Vector2(1.24, 0.82) if p < 0.55 else Vector2.ONE,
		"ench_col": tint if p < 0.68 else Color(0, 0, 0, 0),
		"afterimages": after,
	}

## 可选供 yu.gd / vfx_gallery_test.gd 调用：返回当前进度下鱼体的位移/旋转/附魔色与残影列表
static func get_fish_pose(id: String, p: float) -> Dictionary:
	match id:
		"yu_lei_chong_ci": return _dash_pose(p, 110.0, 0.0, false, Color(0.22, 0.91, 1.0))
		"ji_su_tu_jin": return _dash_pose(p, 120.0, 0.0, false, Color(0.26, 0.94, 1.0))
		"chang_mao_chuan_ci": return _dash_pose(p, 105.0, 0.0, false, Color(0.36, 0.91, 1.0))
		"po_kong_fu_chong": return _dash_pose(p, 108.0, 36.0, false, Color(0.30, 0.96, 1.0))
		"ju_du_tu_ci": return _dash_pose(p, 98.0, 0.0, false, Color(0.66, 1.0, 0.23))
		"luo_xuan_zuan_tu": return _dash_pose(p, 106.0, 0.0, true, Color(0.26, 0.91, 1.0))
		"shen_ju_chong_feng": return _dash_pose(p, 118.0, 16.0, false, Color(1.0, 0.85, 0.29))
		"kuang_bao_si_yao": return _dash_pose(p, 48.0, 0.0, false, Color(1.0, 0.12, 0.24))
		"qian_fu_tu_xi":
			if p < 0.52:
				return {"offset": Vector2(-14, 0), "rot": 0.0, "scale": Vector2(0.94, 0.94), "tint": Color(0.07, 0.15, 0.21), "afterimages": []}
			return _dash_pose(clampf((p - 0.52) / 0.48, 0.0, 1.0), 92.0, 0.0, false, Color(0.28, 0.96, 0.88))
		"ni_liu_shan_bi":
			var u := _ease3(minf(1.0, p / 0.55))
			var after: Array[Dictionary] = []
			for k in range(1, 4):
				var pu := maxf(0.0, minf(1.0, p / 0.55) - float(k) * 0.16)
				after.append({"offset": Vector2(lerpf(16.0, -60.0, pu), 0.0), "rot": 0.0, "scale": Vector2.ONE, "tint": Color(0.37, 0.96, 1.0), "alpha": (1.0 - float(k) * 0.25) * 0.5})
			return {"offset": Vector2(lerpf(16.0, -60.0, u), 0.0), "rot": 0.0, "scale": Vector2(1.12, 0.9), "ench_col": Color(0.37, 0.96, 1.0), "afterimages": after}
		"liu_xing_yue":
			var fly_t := clampf((p - 0.08) / 0.62, 0.0, 1.0)
			var ret_t := clampf((p - 0.78) / 0.22, 0.0, 1.0) if p > 0.78 else 0.0
			var u := lerpf(1.0, 0.0, ret_t * ret_t) if ret_t > 0.0 else fly_t
			var after: Array[Dictionary] = []
			if p < 0.75:
				for k in range(1, 6):
					var pu := maxf(0.0, u - float(k) * 0.09)
					after.append({"offset": Vector2(lerpf(-72.0, 86.0, pu), -sin(pu * PI) * 82.0), "rot": cos(pu * PI) * -0.55, "scale": Vector2(1.15, 0.88), "tint": Color(1.0, 0.96, 0.72) if k <= 2 else Color(1.0, 0.56, 0.14), "alpha": (1.0 - float(k) * 0.17) * 0.65})
			return {"offset": Vector2(lerpf(-72.0, 86.0, u), -sin(u * PI) * 82.0), "rot": 0.0 if ret_t > 0.0 else cos(u * PI) * -0.55, "scale": Vector2(1.18, 0.86) if p < 0.7 else Vector2.ONE, "ench_col": Color(1.0, 0.75, 0.24) if p < 0.72 else Color(0, 0, 0, 0), "afterimages": after}
		"ji_guan_fan_jia":
			return {"offset": Vector2.ZERO, "rot": 0.0, "scale": Vector2.ONE, "ench_col": Color(1.0, 0.26, 0.35), "afterimages": []}
		_:
			return {"offset": Vector2.ZERO, "rot": 0.0, "scale": Vector2.ONE, "ench_col": Color(0, 0, 0, 0), "afterimages": []}

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"yu_lei_chong_ci":
			node.configure_ultra("魚雷衝刺", Color.html("#38e8ff"), Color.html("#ff8c24"))
			node.setup(id, 0.75, false, 1.35, func(_c): pass, func(c): _yu_lei(node, c))
		"xue_xing_kuang_re":
			node.configure_ultra("血腥狂熱", Color.html("#ff2644"), Color.html("#ff9e44"))
			node.setup(id, 1.1, false, 1.25, func(_c): pass, func(c): _xue_xing(node, c))
		"kuang_bao_si_yao":
			node.configure_ultra("狂暴撕咬", Color.html("#ff1e3c"), Color.html("#ffd8e0"))
			node.setup(id, 0.85, false, 1.3, func(_c): pass, func(c): _kuang_bao(node, c))
		"qian_fu_tu_xi":
			node.configure_ultra("潛伏突襲", Color.html("#48f5e0"), Color.html("#ff2a48"))
			node.setup(id, 0.95, false, 1.25, func(c): _qian_fu_n(node, c), func(c): _qian_fu_a(node, c))
		"you_ling_qi_she":
			node.configure_ultra("幽靈齊射", Color.html("#5cd6ff"), Color.html("#c45cff"))
			node.setup(id, 1.0, false, 1.45, func(_c): pass, func(c): _you_ling(node, c))
		"kong_jian_lie_feng":
			node.configure_ultra("空間裂縫", Color.html("#b85cff"), Color.html("#4cf2ff"))
			node.setup(id, 0.95, false, 1.45, func(c): _kong_jian_n(node, c), func(c): _kong_jian_a(node, c))
		"chang_mao_chuan_ci":
			node.configure_ultra("長矛穿刺", Color.html("#5ce8ff"), Color.html("#ffd447"))
			node.setup(id, 0.78, false, 1.4, func(_c): pass, func(c): _chang_mao(node, c))
		"fang_dian_ma_bi":
			node.configure_ultra("放電麻痺", Color.html("#ffe033"), Color.html("#66f5ff"))
			node.setup(id, 0.9, false, 1.3, func(_c): pass, func(c): _fang_dian(node, c))
		"ji_su_tu_jin":
			node.configure_ultra("極速突進", Color.html("#42f0ff"), Color.WHITE)
			node.setup(id, 0.68, false, 1.35, func(_c): pass, func(c): _ji_su(node, c))
		"ruo_dian_dong_cha":
			node.configure_ultra("弱點洞察", Color.html("#ff4a38"), Color.html("#ffd447"))
			node.setup(id, 1.05, false, 1.2, func(_c): pass, func(c): _ruo_dian(node, c))
		"xuan_wo":
			node.configure_ultra("深海漩渦", Color.html("#38d4ff"), Color.html("#a8fbff"), 0.0)
			node.setup(id, 1.5, true, 1.45, func(c): _xuan_wo_n(node, c), func(c): _xuan_wo_a(node, c))
		"ni_liu_shan_bi":
			node.configure_ultra("逆流閃避", Color.html("#5ef5ff"), Color.html("#a6ffea"))
			node.setup(id, 0.7, false, 1.2, func(_c): pass, func(c): _ni_liu(node, c))
		"ying_ke_hu_ti":
			node.configure_ultra("硬殼護體", Color.html("#52f0d4"), Color.html("#ffd15c"), 0.0)
			node.setup(id, 1.4, true, 1.2, func(_c): pass, func(c): _ying_ke(node, c))
		"you_er_qi_pao":
			node.configure_ultra("誘餌氣泡", Color.html("#ff78b8"), Color.html("#75f8ff"), 0.0)
			node.setup(id, 1.8, true, 1.15, func(_c): pass, func(c): _you_er(node, c))
		"tai_sui_ge_rou":
			node.configure_ultra("歲星綻爆", Color.html("#ff74b4"), Color.html("#ffd954"))
			node.setup(id, 1.05, false, 1.3, func(_c): pass, func(c): _tai_sui(node, c))
		"qiang_suan_pen_tu":
			node.configure_ultra("強酸噴吐", Color.html("#9eff38"), Color.html("#e8ff75"))
			node.setup(id, 1.05, false, 1.4, func(_c): pass, func(c): _qiang_suan(node, c))
		"chao_ya_shui_dao":
			node.configure_ultra("超壓水刀", Color.html("#3ee8ff"), Color.html("#e8ffff"))
			node.setup(id, 0.9, false, 1.5, func(_c): pass, func(c): _shui_dao(node, c))
		"lei_bao_zhao_huan":
			node.configure_ultra("雷暴召喚", Color.html("#42c8ff"), Color.html("#b86eff"))
			node.setup(id, 1.2, false, 1.5, func(c): _lei_bao_n(node, c), func(c): _lei_bao_a(node, c))
		"jiu_tou_dian_wang":
			node.configure_ultra("九頭電網", Color.html("#42e8ff"), Color.html("#c45cff"))
			node.setup(id, 1.3, false, 1.45, func(_c): pass, func(c): _dian_wang(node, c))
		"ci_chang_hu_bi":
			node.configure_ultra("磁場護壁", Color.html("#52f0e8"), Color.html("#c294ff"), 0.0)
			node.setup(id, 1.8, true, 1.35, func(_c): pass, func(c): _ci_chang(node, c))
		"huan_feng":
			node.configure_ultra("喚風破浪", Color.html("#5ef5dc"), Color.html("#e8fffb"))
			node.setup(id, 1.1, false, 1.45, func(_c): pass, func(c): _huan_feng(node, c))
		"po_kong_fu_chong":
			node.configure_ultra("破空俯衝", Color.html("#4cf5ff"), Color.html("#fff0a6"))
			node.setup(id, 0.85, false, 1.45, func(_c): pass, func(c): _po_kong(node, c))
		"ju_du_tu_ci":
			node.configure_ultra("劇毒突刺", Color.html("#a8ff3b"), Color.html("#c45cff"))
			node.setup(id, 0.85, false, 1.4, func(_c): pass, func(c): _ju_du(node, c))
		"luo_xuan_zuan_tu":
			node.configure_ultra("螺旋鑽突", Color.html("#42e8ff"), Color.WHITE)
			node.setup(id, 0.88, false, 1.45, func(_c): pass, func(c): _luo_xuan(node, c))
		"ji_guan_fan_jia":
			node.configure_ultra("棘冠反甲", Color.html("#ff5c6c"), Color.html("#b8ff4a"), 0.0)
			node.setup(id, 1.4, true, 1.25, func(_c): pass, func(c): _ji_guan(node, c))
		"kong_que_huan_ying":
			node.configure_ultra("孔雀幻影", Color.html("#ff68c4"), Color.html("#52f5e6"))
			node.setup(id, 1.35, false, 1.4, func(_c): pass, func(c): _kong_que(node, c))
		"shi_hua_zhi_tong":
			node.configure_ultra("石化之瞳", Color.html("#f0c86e"), Color.html("#ff6b88"))
			node.setup(id, 1.0, false, 1.45, func(_c): pass, func(c): _shi_hua(node, c))
		"liu_xing_yue":
			node.configure_ultra("流星躍", Color.html("#ffd242"), Color.html("#ff7b24"))
			node.setup(id, 1.15, false, 1.45, func(_c): pass, func(c): _liu_xing(node, c))
		"shen_ju_chong_feng":
			node.configure_ultra("神駒衝鋒", Color.html("#42e6ff"), Color.html("#ffd84a"))
			node.setup(id, 0.9, false, 1.45, func(_c): pass, func(c): _shen_ju(node, c))
		"qian_yan_qi_she":
			node.configure_ultra("千眼齊射", Color.html("#42d8ff"), Color.html("#ffe052"))
			node.setup(id, 1.0, false, 1.5, func(_c): pass, func(c): _qian_yan(node, c))
		"gui_huo_yin_lu":
			node.configure_ultra("鬼火引路", Color.html("#4affb4"), Color.html("#66f5ff"), 0.0)
			node.setup(id, 1.8, true, 1.25, func(_c): pass, func(c): _gui_huo(node, c))
		"xing_chen_yin_xing":
			node.configure_ultra("星辰隱形", Color.html("#758aff"), Color.html("#d4e0ff"), 0.0)
			node.setup(id, 1.5, true, 1.25, func(c): _xing_chen_n(node, c), func(c): _xing_chen_a(node, c))
		"lin_guang_bao_shan":
			node.configure_ultra("磷光爆閃", Color.html("#52ffca"), Color.WHITE)
			node.setup(id, 0.65, false, 1.5, func(_c): pass, func(c): _lin_guang(node, c))
		"kun_tun_tian_di":
			node.configure_ultra("鯤吞天地", Color.html("#ffbf38"), Color.html("#6e7dff"))
			node.setup(id, 1.35, false, 1.65, func(c): _kun_tun_n(node, c), func(c): _kun_tun_a(node, c))
		"shen_yuan_xuan_wo":
			node.configure_ultra("深淵漩渦", Color.html("#7d66ff"), Color.html("#c85cff"), 0.0)
			node.setup(id, 2.0, true, 1.65, func(c): _shen_yuan_n(node, c), func(c): _shen_yuan_a(node, c))
		"tun_xing":
			node.configure_ultra("吞星滅域", Color.html("#c45cff"), Color.html("#ffd44a"))
			node.setup(id, 1.4, false, 1.65, func(c): _tun_xing_n(node, c), func(c): _tun_xing_a(node, c))
		"ying_ju_cheng_long":
			node.configure_ultra("螢聚成龍", Color.html("#ffe042"), Color.html("#4cffca"))
			node.setup(id, 6.0, false, 1.45, func(_c): pass, func(c): _ying_ju(node, c))
		"zu_zhou_bao_zi":
			node.configure_ultra("詛咒孢子", Color.html("#c254ff"), Color.html("#a8ff42"))
			node.setup(id, 1.25, false, 1.4, func(_c): pass, func(c): _zu_zhou(node, c))
		"deng_li_zi_qi_she":
			node.configure_ultra("等離子齊射", Color.html("#52fff0"), Color.html("#c25cff"))
			node.setup(id, 0.95, false, 1.5, func(_c): pass, func(c): _deng_li_zi(node, c))
		_:
			return false
	return true

# --- 具体演出实现（每条均对应网页验证版，零泛型敷衍） ---

static func _yu_lei(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 if p < 0.7 else clampf(1.0 - (p - 0.7) / 0.3, 0.0, 1.0)
	var fx: float = get_fish_pose("yu_lei_chong_ci", p)["offset"].x
	var nose := fx + 34.0
	c.draw_line(n.snap(Vector2(nose - 52.0, -32.0)), n.snap(Vector2(nose, 0.0)), Color(0.44, 0.98, 1.0, fade * 0.9), 4.0)
	c.draw_line(n.snap(Vector2(nose - 52.0, 32.0)), n.snap(Vector2(nose, 0.0)), Color(0.44, 0.98, 1.0, fade * 0.9), 4.0)
	c.draw_line(n.snap(Vector2(nose - 40.0, -22.0)), n.snap(Vector2(nose + 6.0, 0.0)), Color(1, 1, 1, fade), 2.0)
	c.draw_line(n.snap(Vector2(nose - 40.0, 22.0)), n.snap(Vector2(nose + 6.0, 0.0)), Color(1, 1, 1, fade), 2.0)
	for k in 5:
		n.px_poly(c, Vector2(fx - 26.0 - float(k) * 15.0, sin(p * 30.0 + float(k)) * 4.0), (11.0 - float(k) * 1.8) * fade, 4, 0.0, Color(1.0, 0.92, 0.65, fade) if k < 2 else Color(1.0, 0.48, 0.14, fade))
	for i in 8:
		var ly := (n.hrand(i + 41) - 0.5) * 62.0
		var lx := fx - 18.0 - fposmod(p * 300.0 + float(i) * 32.0, 130.0)
		n.px_rect(c, Vector2(lx, ly), Vector2(38.0, 2.5), Color(0.36, 0.95, 1.0, fade * 0.75))

static func _xue_xing(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2(0.0, 26.0), 42.0 + p * 26.0, Color(1.0, 0.15, 0.27, fade * 0.85), 3.0, 24, 0.3)
	for i in 14:
		var a := p * 9.0 + float(i) * (TAU / 14.0)
		var rise := fposmod(p * 80.0 + float(i) * 11.0, 72.0) - 24.0
		n.px_poly(c, Vector2(cos(a) * (30.0 + p * 18.0), -rise + sin(a) * 9.0), 4.5 * fade, 4, a, Color(1.0, 0.62, 0.27, fade) if i % 3 == 0 else Color(1.0, 0.15, 0.27, fade))

static func _kuang_bao(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fx: float = get_fish_pose("kuang_bao_si_yao", p)["offset"].x
	var slashes := [
		{"a": Vector2(-48, 38), "b": Vector2(48, -38), "s": 0.0},
		{"a": Vector2(-48, -38), "b": Vector2(48, 38), "s": 0.2},
		{"a": Vector2(-60, 0), "b": Vector2(60, 0), "s": 0.42},
	]
	for sl in slashes:
		var sp := clampf((p - float(sl["s"])) / 0.5, 0.0, 1.0)
		if sp <= 0.0 or sp >= 1.0: continue
		var grow := minf(1.0, sp / 0.25)
		var sf := 1.0 - maxf(0.0, (sp - 0.35) / 0.65)
		var pa: Vector2 = Vector2(fx, 0.0) + sl["a"]
		var pb: Vector2 = pa.lerp(Vector2(fx, 0.0) + sl["b"], grow)
		for k in [-10.0, 0.0, 10.0]:
			c.draw_line(n.snap(pa + Vector2(0, k)), n.snap(pb + Vector2(0, k)), Color(1.0, 0.12, 0.24, sf), 6.0 if k == 0.0 else 3.5)
			c.draw_line(n.snap(pa + Vector2(0, k)), n.snap(pb + Vector2(0, k)), Color(1, 1, 1, sf), 2.0)
	if p >= 0.4 and p < 0.85:
		n.px_poly(c, Vector2(fx + 12.0, 0.0), 30.0 * (1.0 - (p - 0.4) / 0.45), 4, 0.0, Color(1.0, 0.28, 0.38, 1.0))

static func _qian_fu_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.54:
		for i in 12:
			var a := p * 5.0 + float(i) * (TAU / 12.0)
			n.px_poly(c, Vector2(cos(a) * lerpf(54.0, 20.0, minf(1.0, p / 0.35)), sin(a) * 24.0), 11.0, 6, a, Color(0.04, 0.1, 0.14, 0.85))

static func _qian_fu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.54 and p > 0.18:
		n.px_poly(c, Vector2(-8.0, -4.0), 5.0, 4, 0.0, Color(1.0, 0.16, 0.28, 1.0))
		n.px_poly(c, Vector2(4.0, -4.0), 5.0, 4, 0.0, Color(1.0, 0.16, 0.28, 1.0))
	elif p >= 0.54:
		var bp := (p - 0.54) / 0.46
		var fx: float = get_fish_pose("qian_fu_tu_xi", p)["offset"].x
		n.px_poly(c, Vector2(fx + 16.0, 0.0), 38.0 * (1.0 - bp), 4, 0.0, Color(0.28, 0.96, 0.88, 1.0 - bp))

static func _you_ling(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var lanes: Array[float] = [-24.0, 0.0, 24.0]
	if p < 0.62:
		var fp := p / 0.62
		for i in 3:
			var hx := 18.0 + _ease3(fp) * 165.0 + (16.0 if i == 1 else 0.0)
			var hy := lanes[i] + sin(fp * 10.0 + float(i) * 2.0) * 6.0
			var pts := PackedVector2Array()
			for s in 8:
				pts.append(n.snap(Vector2(hx - float(s) * 8.0, hy + sin(fp * 14.0 - float(s) * 0.9 + float(i)) * 4.5)))
			c.draw_polyline(pts, Color(0.77, 0.36, 1.0, 0.85), 5.0)
			n.px_poly(c, Vector2(hx, hy), 9.0, 6, 0.0, Color(0.36, 0.84, 1.0, 1.0))
	else:
		var bp := (p - 0.62) / 0.38
		for i in 3:
			var cx := 185.0 + (16.0 if i == 1 else 0.0)
			n.px_ring(c, Vector2(cx, lanes[i]), 12.0 + bp * 32.0, Color(0.36, 0.84, 1.0, 1.0 - bp), 3.0)
			n.px_poly(c, Vector2(cx, lanes[i]), 18.0 * (1.0 - bp), 4, bp * 4.0, Color(0.77, 0.36, 1.0, 1.0 - bp))

static func _kong_jian_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var open := minf(1.0, p / 0.25) if p < 0.72 else maxf(0.0, 1.0 - (p - 0.72) / 0.28)
	if open <= 0.04: return
	var top := PackedVector2Array(); var bot := PackedVector2Array()
	for s in 13:
		var u := float(s) / 12.0; var x := 30.0 + u * 155.0
		var w := sin(u * PI) * (22.0 + (4.0 if s % 2 == 0 else -4.0)) * open  # 锯齿随 open 缩放：防止 open 小时上下边交叉成自交多边形
		top.append(n.snap(Vector2(x, -w))); bot.insert(0, n.snap(Vector2(x, w)))
	top.append_array(bot)
	PixelVfxNode.an_quan_tian_chong(c, top, Color(0.03, 0.02, 0.09, 0.96))

static func _kong_jian_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var open := minf(1.0, p / 0.25) if p < 0.72 else maxf(0.0, 1.0 - (p - 0.72) / 0.28)
	if open > 0.04:
		var top := PackedVector2Array(); var bot := PackedVector2Array()
		for s in 13:
			var u := float(s) / 12.0; var x := 30.0 + u * 155.0
			var w := sin(u * PI) * (22.0 + (4.0 if s % 2 == 0 else -4.0)) * open  # 锯齿随 open 缩放：防止 open 小时上下边交叉成自交多边形
			top.append(n.snap(Vector2(x, -w))); bot.append(n.snap(Vector2(x, w)))
		c.draw_polyline(top, Color(0.72, 0.36, 1.0, open), 4.0)
		c.draw_polyline(bot, Color(0.72, 0.36, 1.0, open), 4.0)
		for i in 10:
			n.px_poly(c, Vector2(lerpf(40.0, 175.0, n.hrand(i + 5)), (n.hrand(i + 19) - 0.5) * 24.0 * open), 4.0 * open, 4, p * 4.0 + float(i), Color(0.3, 0.95, 1.0, open))

static func _chang_mao(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 if p < 0.72 else clampf(1.0 - (p - 0.72) / 0.28, 0.0, 1.0)
	var fx: float = get_fish_pose("chang_mao_chuan_ci", p)["offset"].x
	var tip_x := fx + 90.0
	PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([n.snap(Vector2(fx - 34.0, -16.0 * fade)), n.snap(Vector2(tip_x, 0.0)), n.snap(Vector2(fx - 34.0, 16.0 * fade))]), Color(0.36, 0.91, 1.0, fade * 0.52))
	c.draw_line(n.snap(Vector2(fx - 24.0, 0.0)), n.snap(Vector2(tip_x + 10.0, 0.0)), Color(1, 1, 1, fade), 3.0)
	for i in 3:
		n.px_ring(c, Vector2(fx + 18.0 + float(i) * 22.0, 0.0), (16.0 + float(i) * 4.0) * fade, Color(0.72, 0.98, 1.0, fade * 0.85), 2.5, 16, 0.35)
	n.px_poly(c, Vector2(tip_x, 0.0), 16.0 * fade, 4, 0.0, Color(1.0, 0.83, 0.28, fade))

static func _fang_dian(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var st := int(p * 24.0)
	for i in 8:
		var a := float(i) * (TAU / 8.0) + p * 1.4
		n.px_bolt(c, Vector2.from_angle(a) * 16.0, Vector2.from_angle(a) * (44.0 + p * 52.0), 10.0, 3, Color(1.0, 0.88, 0.2, fade), Color.WHITE, 3.5, st + i)

static func _ji_su(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var fx: float = get_fish_pose("ji_su_tu_jin", p)["offset"].x
	for k in 3:
		var ax := fx + 24.0 - float(k) * 26.0; var w := 24.0 + float(k) * 7.0
		c.draw_polyline(PackedVector2Array([n.snap(Vector2(ax - 26.0, -w)), n.snap(Vector2(ax + 16.0, 0.0)), n.snap(Vector2(ax - 26.0, w))]), Color(1, 1, 1, fade) if k == 0 else Color(0.26, 0.94, 1.0, fade), 4.0 - float(k))

static func _ruo_dian(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var r := lerpf(72.0, 26.0, minf(1.0, p / 0.45))
	n.px_ring(c, Vector2.ZERO, r, Color(0.26, 0.94, 1.0, fade), 3.0)
	for i in 4:
		var a := float(i) * (PI * 0.5) + p * 0.8
		c.draw_line(n.snap(Vector2.from_angle(a) * (r * 0.45)), n.snap(Vector2.from_angle(a) * (r + 14.0)), Color(1.0, 0.29, 0.22, fade), 3.5)
	n.px_poly(c, Vector2.ZERO, 15.0 * fade, 4, 0.0, Color(1.0, 0.29, 0.22, fade))

static func _xuan_wo_n(n: PixelVfxNode, c: CanvasItem) -> void:
	c.draw_circle(Vector2.ZERO, 34.0, Color(0.02, 0.08, 0.17, 0.72 * n.stop_fade))

static func _xuan_wo_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for arm in 4:
		var pts := PackedVector2Array()
		for s in 16:
			var u := float(s) / 15.0; var rad := lerpf(10.0, 78.0, u); var a := p * TAU * 2.0 + float(arm) * (PI * 0.5) + u * 3.0
			pts.append(n.snap(Vector2(cos(a) * rad, sin(a) * rad * 0.82)))
		c.draw_polyline(pts, Color(0.22, 0.83, 1.0, 0.88 * env), 4.0)

static func _ni_liu(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := 1.0 - p
	var fx: float = get_fish_pose("ni_liu_shan_bi", p)["offset"].x
	for k in 3:
		c.draw_arc(n.snap(Vector2(fx + 18.0 + float(k) * 14.0, 0.0)), 26.0 + float(k) * 7.0, -1.2, 1.2, 14, Color(0.37, 0.96, 1.0, fade * (1.0 - float(k) * 0.25)), 4.0)

static func _ying_ke(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 6:
		var a := float(i) * (TAU / 6.0)
		n.px_poly(c, Vector2(cos(a) * 32.0, sin(a) * 22.0), 13.0, 6, a, Color(0.32, 0.94, 0.83, 0.65 * env))
	var sa := p * TAU
	n.px_poly(c, Vector2(cos(sa) * 42.0, sin(sa) * 28.0), 10.0, 4, sa, Color(1.0, 0.82, 0.36, env))

static func _you_er(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	var pos := Vector2(52.0 + sin(p * TAU) * 5.0, cos(p * TAU * 2.0) * 4.0)
	c.draw_circle(n.snap(pos), 22.0, Color(0.32, 0.91, 1.0, 0.28 * env))
	n.px_ring(c, pos, 22.0, Color(0.66, 0.98, 1.0, 0.95 * env), 3.0, 20)
	var rp := fposmod(p * 2.0, 1.0)
	n.px_ring(c, pos, 22.0 + rp * 40.0, Color(1.0, 0.47, 0.72, (1.0 - rp) * env), 2.5, 20)

static func _tai_sui(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var u := _ease3(minf(1.0, p / 0.35))
	var pos := Vector2(lerpf(16.0, 84.0, u), -sin(minf(1.0, p / 0.35) * PI) * 30.0)
	if p < 0.52:
		n.px_poly(c, pos, 12.0, 6, p * 8.0, Color(1.0, 0.45, 0.71, 1.0))
		n.px_ring(c, pos + Vector2(0, 12.0), 26.0, Color(1.0, 0.85, 0.33, 0.85), 2.5, 18, 0.35)
	else:
		var bp := (p - 0.52) / 0.48; var bf := 1.0 - bp
		for i in 10:
			var a := float(i) * (TAU / 10.0) + bp
			n.px_poly(c, pos + Vector2.from_angle(a) * (bp * 64.0), 9.0 * bf, 4, a, Color(1.0, 0.45, 0.71, bf) if i % 2 == 0 else Color(1.0, 0.85, 0.33, bf))
		n.px_poly(c, pos, 28.0 * bf, 4, bp * 2.0, Color(1.0, 0.85, 0.33, bf))

static func _qiang_suan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := 1.0 if p < 0.78 else clampf(1.0 - (p - 0.78) / 0.22, 0.0, 1.0)
	var reach := _ease3(minf(1.0, p / 0.35)) * 185.0
	n.px_poly(c, Vector2(24.0, 2.0), 11.0 * fade, 6, p * 6.0, Color(0.66, 1.0, 0.23, fade * 0.75))
	for i in 12:
		var u := fposmod(p * 1.4 + float(i) / 12.0, 1.0)
		var pos := Vector2(24.0 + u * reach, 2.0 + (8.0 + u * 42.0) * (n.hrand(i + 31) - 0.5) * 1.5 + u * u * 16.0)
		n.px_poly(c, pos, (4.5 + u * 12.0) * fade * sin(u * PI), 6, u * 5.0 + float(i), Color(0.52, 0.96, 0.14, 0.75 * fade))
	if p >= 0.2:
		var pf := clampf((p - 0.2) / 0.2, 0.0, 1.0) * fade
		var lx := 24.0 + reach * 0.88
		n.px_ring(c, Vector2(lx, 30.0), 48.0 * pf, Color(0.85, 1.0, 0.43, 0.85 * pf), 2.5, 20, 0.3)
		for b in 6:
			var bu := fposmod(p * 2.5 + float(b) / 6.0, 1.0)
			n.px_ring(c, Vector2(lx + (n.hrand(b + 91) - 0.5) * 64.0, 30.0 - bu * 28.0), 3.0 + bu * 4.5, Color(0.92, 1.0, 0.54, (1.0 - bu) * pf), 2.0, 10)

static func _shui_dao(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := 1.0 if p < 0.78 else clampf(1.0 - (p - 0.78) / 0.22, 0.0, 1.0)
	var delays := [0.0, 0.08, 0.16]
	for d_i in delays.size():
		var sp := clampf((p - float(delays[d_i])) / 0.75, 0.0, 1.0)
		if sp <= 0.0 or sp >= 1.0: continue
		var sf := sin(sp * PI); var lx := _ease3(minf(1.0, sp / 0.22)) * 210.0; var yo := 0.0 if d_i == 0 else (-12.0 if d_i == 1 else 12.0)
		c.draw_line(n.snap(Vector2(20.0, yo)), n.snap(Vector2(20.0 + lx + 12.0, yo)), Color(1, 1, 1, sf * fade) if d_i == 0 else Color(0.24, 0.91, 1.0, sf * fade * 0.8), 6.0 if d_i == 0 else 3.0)
	var ml := _ease3(minf(1.0, p / 0.24)) * 205.0
	for i in 4:
		var rx := 48.0 + float(i) * 44.0
		if rx <= 20.0 + ml:
			n.px_ring(c, Vector2(rx, 0.0), (22.0 - float(i) * 3.0) * fade, Color(0.72, 1.0, 1.0, 0.85 * fade), 2.5, 16, 0.35)
	if p >= 0.16 and p < 0.9:
		var ef := 1.0 - (p - 0.16) / 0.74
		n.px_poly(c, Vector2(20.0 + ml, 0.0), 24.0 * ef, 4, 0.0, Color(1, 1, 1, ef))

static func _lei_bao_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var fade := sin(n.get_progress() * PI)
	for i in 7:
		n.px_poly(c, Vector2(-48.0 + float(i) * 16.0, -68.0 + sin(float(i)) * 5.0), 14.0, 6, 0.0, Color(0.07, 0.14, 0.27, 0.9 * fade))

static func _lei_bao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var st := int(p * 24.0)
	for kx in [-38.0, 0.0, 38.0]:
		n.px_bolt(c, Vector2(kx, -64.0), Vector2(kx * 0.85, 42.0), 14.0, 4, Color(0.26, 0.78, 1.0, fade), Color.WHITE, 4.0, st + int(kx))
	n.px_ring(c, Vector2(0.0, 42.0), 24.0 + p * 50.0, Color(0.72, 0.43, 1.0, fade), 3.0, 24, 0.32)

static func _dian_wang(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var st := int(p * 20.0); var r := 32.0 + p * 44.0
	var pts: Array[Vector2] = []
	for i in 9:
		pts.append(Vector2.from_angle(float(i) * (TAU / 9.0) + p * 0.7) * r)
	for i in 9:
		n.px_bolt(c, pts[i], pts[(i + 1) % 9], 6.0, 2, Color(0.26, 0.91, 1.0, fade), Color.WHITE, 2.5, st + i)
		if i % 3 == 0:
			n.px_bolt(c, pts[i], pts[(i + 4) % 9], 9.0, 3, Color(0.77, 0.36, 1.0, fade), Color.WHITE, 2.0, st + i + 10)
		n.px_poly(c, pts[i], 5.5 * fade, 6, p * 4.0, Color(0.26, 0.91, 1.0, fade))

static func _ci_chang(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 6:
		var a := p * TAU + float(i) * (TAU / 6.0)
		var pos := Vector2(cos(a) * 52.0, sin(a) * 38.0)
		n.px_poly(c, pos, 10.0, 6, a, Color(0.32, 0.94, 0.91, 0.85 * env))
		n.px_poly(c, pos, 4.5, 4, a, Color(1.0, 0.31, 0.47, env) if i % 2 == 0 else Color.WHITE)

static func _huan_feng(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var bx := 22.0 + p * 135.0
	c.draw_arc(n.snap(Vector2(bx, 0.0)), 44.0, -1.45, 1.45, 16, Color(0.37, 0.96, 0.86, fade), 7.0)
	c.draw_arc(n.snap(Vector2(bx + 4.0, 0.0)), 44.0, -1.25, 1.25, 16, Color(1, 1, 1, fade), 3.0)
	for k in 2:
		var vpos := Vector2(bx - 34.0 - float(k) * 30.0, -22.0 if k == 0 else 22.0)
		var pts := PackedVector2Array()
		for s in 12:
			var u := float(s) / 11.0; var a := p * 18.0 + u * 7.0
			pts.append(n.snap(vpos + Vector2.from_angle(a) * (u * 16.0)))
		c.draw_polyline(pts, Color(0.72, 1.0, 0.97, 0.85 * fade), 2.5)

static func _po_kong(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var fx: float = get_fish_pose("po_kong_fu_chong", p)["offset"].x
	var fy: float = get_fish_pose("po_kong_fu_chong", p)["offset"].y
	c.draw_polyline(PackedVector2Array([n.snap(Vector2(fx - 30.0, fy - 32.0)), n.snap(Vector2(fx + 40.0, fy)), n.snap(Vector2(fx - 30.0, fy + 32.0))]), Color(0.3, 0.96, 1.0, fade), 4.0)
	n.px_ring(c, Vector2(fx + 10.0, fy), 28.0 * fade, Color(1, 1, 1, fade), 2.5, 18, 0.35)

static func _ju_du(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var fx: float = get_fish_pose("ju_du_tu_ci", p)["offset"].x
	var tip_x := fx + 82.0
	PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([n.snap(Vector2(fx - 20.0, -22.0)), n.snap(Vector2(tip_x, 0.0)), n.snap(Vector2(fx - 20.0, 22.0))]), Color(0.52, 0.96, 0.14, 0.55 * fade))
	PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([n.snap(Vector2(fx - 8.0, -10.0)), n.snap(Vector2(tip_x - 8.0, 0.0)), n.snap(Vector2(fx - 8.0, 10.0))]), Color(0.95, 1.0, 0.47, 0.85 * fade))
	n.px_ring(c, Vector2(fx + 28.0, 0.0), 26.0 * fade, Color(0.77, 0.36, 1.0, 0.85 * fade), 3.0, 16, 0.35)

static func _luo_xuan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := 1.0 if p < 0.76 else clampf(1.0 - (p - 0.76) / 0.24, 0.0, 1.0)
	var fx: float = get_fish_pose("luo_xuan_zuan_tu", p)["offset"].x
	for strand in 2:
		var pts := PackedVector2Array()
		for s in 24:
			var u := float(s) / 23.0; var x := fx - 40.0 + u * 135.0; var rad := (1.0 - u * 0.78) * 28.0
			pts.append(n.snap(Vector2(x, sin(u * PI * 7.0 - p * 34.0 + float(strand) * PI) * rad)))
		c.draw_polyline(pts, Color(0.26, 0.91, 1.0, fade) if strand == 0 else Color(1, 1, 1, fade), 4.5 if strand == 0 else 2.2)
	n.px_poly(c, Vector2(fx + 92.0, 0.0), 16.0 * fade, 4, p * 12.0, Color.WHITE)

static func _ji_guan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade; var pulse := 0.75 + sin(p * TAU * 3.0) * 0.25
	var thorns := [[-18,-12,-2.1],[-4,-15,-1.7],[10,-14,-1.3],[22,-8,-0.7],[-16,12,2.1],[0,15,1.6],[16,12,1.0],[-28,0,PI]]
	for th in thorns:
		var b := Vector2(float(th[0]), float(th[1])); var a := float(th[2]); var tip := b + Vector2.from_angle(a) * (18.0 * pulse)
		var perp := Vector2.from_angle(a).orthogonal() * 4.5
		PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([n.snap(b - perp), n.snap(tip), n.snap(b + perp)]), Color(1.0, 0.22, 0.31, 0.88 * env))
		n.px_poly(c, tip, 3.0, 4, a, Color(0.72, 1.0, 0.29, env))
	for i in 6:
		var a := p * TAU + float(i) * (TAU / 6.0)
		n.px_poly(c, Vector2(cos(a) * 48.0, sin(a) * 32.0), 6.0, 4, a, Color(1.0, 0.29, 0.38, env) if i % 2 == 0 else Color(0.72, 1.0, 0.29, env))

static func _kong_que(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := 1.0 if p < 0.85 else clampf(1.0 - (p - 0.85) / 0.15, 0.0, 1.0)
	for i in 9:
		var a := PI + lerpf(-1.05, 1.05, float(i) / 8.0); var tip := Vector2.from_angle(a) * ((40.0 + sin(p * PI) * 30.0) * fade)
		c.draw_line(Vector2(-8, 0), n.snap(tip), Color(1.0, 0.41, 0.77, fade) if i % 3 == 0 else (Color(0.72, 0.36, 1.0, fade) if i % 3 == 1 else Color(0.26, 0.96, 0.9, fade)), 3.5)
		n.px_ring(c, tip, 6.5 * fade, Color(1.0, 0.83, 0.28, fade), 2.0, 10)
	var cols := [Color.html("#ff68c4"), Color.html("#b85cff"), Color.html("#42f5e6")]
	for ph in 2:
		var ba := p * TAU * 2.0 + float(ph) * PI
		for k in range(4, 0, -1):
			var ta := ba - float(k) * 0.28
			n.px_poly(c, Vector2(cos(ta) * 68.0, sin(ta) * 44.0), 8.0, 6, ta, Color(cols[(k + ph) % 3].r, cols[(k + ph) % 3].g, cols[(k + ph) % 3].b, (1.0 - float(k) * 0.18) * 0.55 * fade))
		n.px_poly(c, Vector2(cos(ba) * 68.0, sin(ba) * 44.0), 11.0, 4, ba, cols[ph])

static func _shi_hua(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var rad := 30.0 + _ease3(p) * 135.0
	c.draw_arc(Vector2(14, 0), rad, -0.6, 0.6, 18, Color(0.91, 0.89, 0.93, 0.9 * fade), 5.0)
	for k in 5:
		var a := -0.5 + float(k) * 0.25
		n.px_bolt(c, Vector2(14, 0) + Vector2.from_angle(a) * maxf(18.0, rad - 34.0), Vector2(14, 0) + Vector2.from_angle(a) * rad, 5.0, 3, Color(0.94, 0.78, 0.43, fade), Color.WHITE, 2.5, k * 7)

static func _liu_xing(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fly_t := clampf((p - 0.08) / 0.62, 0.0, 1.0)
	var pos := Vector2(lerpf(-72.0, 86.0, fly_t), -sin(fly_t * PI) * 82.0)
	if p < 0.76:
		n.px_ring(c, Vector2(pos.x, 22.0), 26.0, Color(1.0, 0.82, 0.26, 0.35), 4.0, 16, 0.28)
	if p >= 0.08 and p < 0.72:
		n.px_poly(c, pos, 24.0, 6, p * 10.0, Color(1.0, 0.48, 0.14, 0.65))
		n.px_poly(c, pos + Vector2(6, 0), 13.0, 4, p * 12.0, Color.WHITE)
	if p >= 0.66:
		var lt := (p - 0.66) / 0.34; var lf := 1.0 - lt
		n.px_ring(c, Vector2(86.0, 12.0), 16.0 + _ease3(lt) * 86.0, Color(1.0, 0.56, 0.14, lf), 4.0, 22, 0.4)
		n.px_poly(c, Vector2(86.0, 12.0), 26.0 * lf, 4, 0.0, Color(1.0, 0.82, 0.26, lf))

static func _shen_ju(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var fx: float = get_fish_pose("shen_ju_chong_feng", p)["offset"].x
	c.draw_arc(n.snap(Vector2(fx + 14.0, 0.0)), 44.0, -1.45, 1.45, 16, Color(0.26, 0.9, 1.0, fade), 7.0)
	c.draw_arc(n.snap(Vector2(fx + 20.0, 0.0)), 44.0, -1.25, 1.25, 16, Color(1.0, 0.85, 0.29, fade), 3.5)

static func _qian_yan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var lx := minf(1.0, p / 0.25) * 165.0
	for k in range(-3, 4):
		var a := float(k) * 0.19; var ep := Vector2(18, 0) + Vector2.from_angle(a) * lx
		c.draw_line(Vector2(18, 0), n.snap(ep), Color(0.26, 0.85, 1.0, fade), 4.5)
		c.draw_line(Vector2(18, 0), n.snap(ep), Color(1, 1, 1, fade), 2.0)
		n.px_poly(c, ep, 7.5 * fade, 4, a, Color(1.0, 0.88, 0.32, fade))
	n.px_bolt(c, Vector2(18, 0) + Vector2.from_angle(-0.57) * lx, Vector2(18, 0) + Vector2.from_angle(0.57) * lx, 7.0, 3, Color(0.62, 0.96, 1.0, fade), Color.WHITE, 3.0, int(p * 20.0))

static func _gui_huo(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 5:
		var a := p * TAU + float(i) * (TAU / 5.0)
		var pos := Vector2(cos(a) * 52.0, sin(a) * 32.0 + sin(p * TAU * 2.0 + float(i)) * 5.0)
		n.px_poly(c, pos + Vector2(0, -5), 7.0, 3, -PI * 0.5, Color(0.4, 0.96, 1.0, env))
		n.px_poly(c, pos, 8.5, 6, 0.0, Color(0.29, 1.0, 0.71, env))

static func _xing_chen_n(n: PixelVfxNode, c: CanvasItem) -> void:
	c.draw_circle(Vector2.ZERO, 38.0, Color(0.06, 0.1, 0.22, 0.45 * n.stop_fade))

static func _xing_chen_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 12:
		var a := p * PI + n.hrand(i + 21) * TAU; var r := 18.0 + n.hrand(i + 37) * 36.0
		var tw := 0.4 + 0.6 * absf(sin(p * TAU * 2.0 + float(i)))
		n.px_poly(c, Vector2.from_angle(a) * r, 5.5 * tw * env, 4, a, Color(0.46, 0.54, 1.0, env))

static func _lin_guang(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	for i in 8:
		var a := float(i) * (TAU / 8.0) + 0.3
		c.draw_line(Vector2.ZERO, n.snap(Vector2.from_angle(a) * (28.0 + p * 84.0)), Color(0.32, 1.0, 0.79, f), 4.0)
	n.px_poly(c, Vector2.ZERO, 38.0 * f, 4, p * 2.0, Color(0.32, 1.0, 0.79, f))

static func _kun_tun_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var f := sin(n.get_progress() * PI)
	c.draw_circle(Vector2(48, 0), 36.0 * f, Color(0.02, 0.04, 0.09, 0.9 * f))

static func _kun_tun_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	c.draw_arc(Vector2(48, 0), 42.0 * f, -1.7, 1.7, 18, Color(1.0, 0.75, 0.22, f), 4.0)
	for i in 12:
		var u := fposmod(1.0 - p * 1.4 + float(i) / 12.0, 1.0); var a := (n.hrand(i + 9) - 0.5) * 1.5
		n.px_poly(c, Vector2(48, 0) + Vector2.from_angle(a) * (u * 125.0), 5.0 * u * f, 4, a, Color(0.43, 0.49, 1.0, f) if i % 2 == 0 else Color(1.0, 0.75, 0.22, f))

static func _shen_yuan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	c.draw_circle(Vector2.ZERO, 44.0, Color(0.02, 0.03, 0.09, 0.85 * n.stop_fade))

static func _shen_yuan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for arm in 5:
		var pts := PackedVector2Array()
		for s in 16:
			var u := float(s) / 15.0; var rad := lerpf(12.0, 86.0, u); var a := p * TAU * 2.0 + float(arm) * (TAU / 5.0) + u * 3.1
			pts.append(n.snap(Vector2(cos(a) * rad, sin(a) * rad * 0.8)))
		c.draw_polyline(pts, Color(0.49, 0.4, 1.0, 0.9 * env) if arm % 2 == 0 else Color(0.78, 0.36, 1.0, 0.9 * env), 4.5)

static func _tun_xing_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var f := sin(n.get_progress() * PI)
	c.draw_circle(Vector2.ZERO, 24.0 + f * 18.0, Color(0.02, 0.02, 0.09, 0.88 * f))

static func _tun_xing_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 26.0 + f * 18.0, Color(1.0, 0.83, 0.29, f), 3.5, 24)
	for i in 16:
		var u := maxf(0.0, 1.0 - p * 1.1 + n.hrand(i + 3) * 0.25); var a := float(i) * (TAU / 16.0) + p * 3.5
		n.px_poly(c, Vector2(cos(a) * u * 102.0, sin(a) * u * 84.0), 6.5 * f, 4, a, Color(1.0, 0.83, 0.29, f) if i % 2 == 0 else Color(0.49, 0.4, 1.0, f))

static func _ying_ju(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := minf(1.0, p / 0.08) * minf(1.0, (1.0 - p) / 0.1) * n.stop_fade
	var bite_c := fposmod(n.elapsed, 0.5) / 0.5; var bite_i := int(floor(n.elapsed / 0.5)) % 5
	for i in 5:
		var ba := n.elapsed * 2.8 + float(i) * (TAU / 5.0)
		var lunge := sin((bite_c / 0.36) * PI) * 26.0 if (i == bite_i and bite_c < 0.36) else 0.0
		var pos := Vector2(cos(ba) * (56.0 + lunge), sin(ba) * (36.0 + lunge * 0.7))
		var tail := PackedVector2Array()
		for s in 7:
			var ta := ba - float(s) * 0.2
			tail.append(n.snap(Vector2(cos(ta) * 56.0, sin(ta) * 36.0)))
		c.draw_polyline(tail, Color(0.3, 1.0, 0.79, 0.82 * env), 4.0)
		n.px_poly(c, pos, 8.5, 4, ba, Color(1.0, 0.88, 0.26, env))
		if lunge > 6.0:
			var dir := pos.normalized()
			n.px_bolt(c, pos, pos + dir * 28.0, 7.0, 3, Color(1.0, 0.88, 0.26, env), Color.WHITE, 3.0, int(n.elapsed * 24.0) + i)

static func _zu_zhou(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 26.0 + p * 72.0, Color(0.76, 0.33, 1.0, 0.65 * fade), 2.5)
	for i in 9:
		var a := float(i) * (TAU / 9.0) + p * 0.8; var d := 20.0 + _ease3(minf(1.0, p * 1.15)) * (52.0 + float(i % 3) * 18.0)
		var sp := Vector2(cos(a) * d, sin(a) * d * 0.78 - p * 12.0); var sz := (8.5 + float(i % 2) * 2.5) * (0.4 + 0.6 * fade)
		c.draw_arc(n.snap(sp), sz, PI, TAU, 10, Color(0.72, 0.26, 1.0, 0.9 * fade), sz)
		n.px_poly(c, sp + Vector2(-sz * 0.3, -sz * 0.35), sz * 0.25, 4, 0.0, Color(0.66, 1.0, 0.26, fade))
		for leg in [-3.0, 3.0]:
			c.draw_line(n.snap(sp + Vector2(leg, 0)), n.snap(sp + Vector2(leg + sin(p * 18.0 + float(i)) * 4.0, sz * 1.4)), Color(0.66, 1.0, 0.26, 0.85 * fade), 2.0)

static func _deng_li_zi(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var hx := 20.0 + minf(1.0, p / 0.55) * 165.0
	for k in [-22.0, 0.0, 22.0]:
		c.draw_line(Vector2(14, k), n.snap(Vector2(hx, k)), Color(0.76, 0.36, 1.0, 0.85 * fade), 7.0)
		c.draw_line(Vector2(14, k), n.snap(Vector2(hx, k)), Color(0.32, 1.0, 0.94, fade), 3.0)
		n.px_poly(c, Vector2(hx, k), 10.0 * fade, 6, p * 8.0, Color(0.32, 1.0, 0.94, fade))
