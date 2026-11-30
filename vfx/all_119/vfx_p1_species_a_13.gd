extends RefCounted
class_name VfxP1SpeciesA13

## §5 P1 鱼种主动特效上篇（蜗牛鱼 3 + 电鳗 3 + 旗鱼 2 + 剑鱼 2 + 蓑鲉 3 = 13 条）

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# 蜗牛鱼 (3)
		"tai_sui_ge_rou":
			node.setup(id, 0.95, false, 1.3, func(c): _tai_sui_n(node, c), func(c): _tai_sui_a(node, c))
		"qiang_suan_pen_tu":
			node.setup(id, 0.9, false, 1.5, func(c): _qiang_suan_n(node, c), func(c): _qiang_suan_a(node, c))
		"chao_ya_shui_dao":
			node.setup(id, 0.8, false, 1.8, func(_c): pass, func(c): _shui_dao_a(node, c))
		# 电鳗 (3)
		"lei_bao_zhao_huan":
			node.setup(id, 1.2, false, 1.8, func(c): _lei_bao_n(node, c), func(c): _lei_bao_a(node, c))
		"jiu_tou_dian_wang":
			node.setup(id, 1.3, false, 1.7, func(_c): pass, func(c): _dian_wang_a(node, c))
		"ci_chang_hu_bi":
			node.setup(id, 1.8, true, 1.5, func(_c): pass, func(c): _ci_chang_a(node, c))
		# 旗鱼 (2)
		"huan_feng":
			node.setup(id, 1.1, false, 1.6, func(_c): pass, func(c): _huan_feng_a(node, c))
		"po_kong_fu_chong":
			node.setup(id, 0.85, false, 1.7, func(_c): pass, func(c): _po_kong_a(node, c))
		# 剑鱼 (2)
		"ju_du_tu_ci":
			node.setup(id, 0.75, false, 1.5, func(c): _ju_du_n(node, c), func(c): _ju_du_a(node, c))
		"luo_xuan_zuan_tu":
			node.setup(id, 0.8, false, 1.6, func(_c): pass, func(c): _luo_xuan_a(node, c))
		# 蓑鲉 (3)
		"ji_guan_fan_jia":
			node.setup(id, 1.4, true, 1.3, func(_c): pass, func(c): _ji_guan_a(node, c))
		"kong_que_huan_ying":
			node.setup(id, 1.1, false, 1.5, func(_c): pass, func(c): _kong_que_a(node, c))
		"shi_hua_zhi_tong":
			node.setup(id, 1.0, false, 1.6, func(c): _shi_hua_n(node, c), func(c): _shi_hua_a(node, c))
		_:
			return false
	return true

# --- 蜗牛鱼系 ---
static func _tai_sui_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 肉粉太岁团分裂飞出（#F6B7C1）
	for i in 10:
		var ang := float(i) * (TAU / 10.0) + p * 1.2
		var dist := 10.0 + p * 44.0
		n.px_dot(c, Vector2.from_angle(ang) * dist, 6.0 * (1.0 - p * 0.4), Color(0.96, 0.62, 0.7, fade * 0.9))

static func _tai_sui_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 16.0 + p * 48.0, Color(0.96, 0.72, 0.76, fade), 3.0)
	n.px_star(c, Vector2.ZERO, 24.0 * fade, Color(0.44, 0.89, 0.82, fade), Color.WHITE)

static func _qiang_suan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var len_x := minf(1.0, p / 0.35) * 145.0
	# 朝右喷射的荧光酸液锥与腐蚀气泡（#B7F05A）
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(0, -6), Vector2(len_x, -26.0 * fade), Vector2(len_x, 26.0 * fade), Vector2(0, 6)
	]), Color(0.62, 0.92, 0.25, fade * 0.75))
	for i in 14:
		var u := n.hrand(i)
		var pos := Vector2(u * len_x, (n.hrand(i + 30) - 0.5) * (10.0 + u * 44.0))
		n.px_dot(c, pos, 4.5, Color(0.72, 0.96, 0.35, fade))

static func _qiang_suan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 8:
		var u := fposmod(p * 1.5 + float(i) / 8.0, 1.0)
		n.px_ring(c, Vector2(u * 145.0, (n.hrand(i + 50) - 0.5) * 36.0), 4.0, Color(0.88, 1.0, 0.55, sin(u * PI) * fade), 2.0, 10)

static func _shui_dao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var beam := sin(p * PI)
	var len_x := 190.0
	# 超压水刀：极细炽白高压水刃 + 青蓝剪切水雾线
	n.px_rect(c, Vector2(len_x * 0.5, 0), Vector2(len_x, 12.0 * beam), Color(0.29, 0.85, 0.95, beam * 0.85))
	n.px_rect(c, Vector2(len_x * 0.5, 0), Vector2(len_x, 4.5 * beam), Color(1.0, 1.0, 1.0, beam))
	for i in 5:
		var rx := 22.0 + float(i) * 34.0
		n.px_ring(c, Vector2(rx, 0), 16.0 * beam, Color(0.8, 1.0, 1.0, beam * 0.8), 2.5, 16, 0.3)

# --- 电鳗系 ---
static func _lei_bao_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 顶部雷云暗影
	for i in 7:
		var cx := -48.0 + float(i) * 16.0
		n.px_dot(c, Vector2(cx, -54.0 + sin(float(i)) * 5.0), 14.0, Color(0.08, 0.14, 0.28, fade * 0.85))

static func _lei_bao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var step_i := int(n.elapsed * 20.0)
	for k in [-34.0, 0.0, 34.0]:
		n.px_bolt(c, Vector2(k, -52.0), Vector2(k + sin(p * 10.0) * 8.0, 42.0), 14.0, 4, Color(0.29, 0.85, 0.98, fade), Color.WHITE, 4.5, step_i + int(k))
	n.px_ring(c, Vector2(0, 42.0), 22.0 + p * 46.0, Color(0.45, 0.95, 1.0, fade), 3.0, 24, 0.32)

static func _dian_wang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var step_i := int(n.elapsed * 18.0)
	var r := 24.0 + p * 46.0
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(Vector2.from_angle(float(i) * (TAU / 9.0) + p * 0.6) * r)
	for i in 9:
		n.px_bolt(c, pts[i], pts[(i + 1) % 9], 7.0, 2, Color(0.29, 0.85, 0.95, fade), Color.WHITE, 3.0, step_i + i)
		if i % 3 == 0:
			n.px_bolt(c, pts[i], pts[(i + 4) % 9], 10.0, 3, Color(0.71, 0.36, 1.0, fade * 0.85), Color.WHITE, 2.5, step_i + i + 20)

static func _ci_chang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var pulse := 0.72 + sin(p * TAU) * 0.28
	n.px_ring(c, Vector2.ZERO, 48.0, Color(0.29, 0.85, 0.92, pulse * env), 4.0, 6)
	n.px_ring(c, Vector2.ZERO, 38.0, Color(0.73, 0.65, 0.91, pulse * env), 2.5, 6)
	for i in 6:
		var ang := float(i) * (TAU / 6.0) + p * TAU * 0.25
		n.px_star(c, Vector2.from_angle(ang) * 48.0, 9.0 * env, Color(0.73, 0.65, 0.91, env), Color.WHITE)

# --- 旗鱼系 ---
static func _huan_feng_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 朝右推进的青白新月风刃 + 旋转气旋带
	var bx := lerpf(10.0, 145.0, p)
	c.draw_arc(n.snap(Vector2(bx, 0)), 44.0, -PI * 0.48, PI * 0.48, 16, Color(0.44, 0.89, 0.82, fade), 7.0)
	c.draw_arc(n.snap(Vector2(bx + 3.0, 0)), 44.0, -PI * 0.42, PI * 0.42, 16, Color.WHITE, 3.0)
	for i in 6:
		var wy := -34.0 + float(i) * 14.0
		n.px_rect(c, Vector2(bx - 28.0 - float(i % 2) * 16.0, wy), Vector2(30.0, 2.5), Color(0.8, 1.0, 0.98, fade * 0.8))

static func _po_kong_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 破空俯冲：尖锐青白音爆破空锥 + 双层音爆环 + 速度芒线
	var tip := Vector2(64.0 + p * 28.0, 0)
	c.draw_polyline(PackedVector2Array([Vector2(tip.x - 58, -36), tip, Vector2(tip.x - 58, 36)]), Color(0.44, 0.92, 0.95, fade), 5.0)
	c.draw_polyline(PackedVector2Array([Vector2(tip.x - 46, -24), tip, Vector2(tip.x - 46, 24)]), Color.WHITE, 2.5)
	n.px_ring(c, Vector2(tip.x - 28, 0), 28.0 * (0.7 + p * 0.5), Color(0.85, 1.0, 1.0, fade), 3.0, 20, 0.3)
	n.px_ring(c, Vector2(tip.x - 54, 0), 38.0 * (0.7 + p * 0.5), Color(0.44, 0.89, 0.82, fade * 0.8), 2.5, 20, 0.3)

# --- 剑鱼系 ---
static func _ju_du_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 12:
		var u := n.hrand(i)
		n.px_dot(c, Vector2(u * 140.0, (n.hrand(i + 10) - 0.5) * 30.0), 4.0, Color(0.72, 0.94, 0.35, fade))

static func _ju_du_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var tip := lerpf(30.0, 160.0, minf(1.0, p / 0.3))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(0, -10), Vector2(tip, 0), Vector2(0, 10)
	]), Color(0.72, 0.94, 0.35, fade * 0.85))
	c.draw_line(Vector2.ZERO, Vector2(tip, 0), Color(0.95, 1.0, 0.75, fade), 3.0)
	n.px_ring(c, Vector2(tip * 0.7, 0), 18.0 + p * 18.0, Color(0.71, 0.36, 1.0, fade), 3.0, 16, 0.35)

static func _luo_xuan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var len_x := 155.0
	# 螺旋钻突：双螺旋高速旋转青白钻头光带
	for strand in 2:
		var pts := PackedVector2Array()
		for s in 22:
			var u := float(s) / 21.0
			var x := u * len_x
			var rad := (1.0 - u) * 26.0
			var ang := u * TAU * 3.0 - n.elapsed * 22.0 + float(strand) * PI
			pts.append(n.snap(Vector2(x, sin(ang) * rad)))
		c.draw_polyline(pts, Color(0.29, 0.85, 0.95, fade) if strand == 0 else Color(0.9, 1.0, 1.0, fade), 4.0)
	n.px_star(c, Vector2(len_x, 0), 20.0 * fade, Color(0.45, 0.95, 1.0, fade), Color.WHITE)

# --- 蓑鲉系 ---
static func _ji_guan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var pulse := 0.7 + sin(p * TAU) * 0.3
	n.px_ring(c, Vector2.ZERO, 36.0, Color(1.0, 0.42, 0.35, 0.8 * pulse * env), 3.0, 16)
	for i in 12:
		var ang := float(i) * (TAU / 12.0) + p * TAU * 0.2
		var base := Vector2.from_angle(ang) * 32.0
		var tip := Vector2.from_angle(ang) * (48.0 + pulse * 10.0)
		c.draw_line(n.snap(base), n.snap(tip), Color(1.0, 0.56, 0.64, env), 4.0)
		n.px_dot(c, tip, 3.0, Color(0.72, 0.94, 0.35, env))

static func _kong_que_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 孔雀幻影：扇形展开的绚丽粉紫青羽屏 + 幻彩眼斑
	for i in 9:
		var ang := lerpf(-PI * 0.72, PI * 0.72, float(i) / 8.0)
		var len_f := (32.0 + sin(p * PI) * 38.0)
		var tip := Vector2.from_angle(ang) * len_f
		var col := Color(0.44, 0.89, 0.82, fade * 0.85) if i % 2 == 0 else Color(0.71, 0.36, 1.0, fade * 0.85)
		c.draw_line(Vector2.ZERO, n.snap(tip), col, 4.0)
		n.px_ring(c, tip, 7.0, Color(1.0, 0.56, 0.78, fade), 2.5, 10)
		n.px_dot(c, tip, 2.5, Color(1.0, 0.88, 0.35, fade))

static func _shi_hua_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 灰粉石化碎岩波纹（#B9A3A8 / #6D7784）
	for i in 12:
		var ang := (n.hrand(i) - 0.5) * 1.1
		var dist := 30.0 + p * 115.0
		n.px_rect(c, Vector2.from_angle(ang) * dist, Vector2(7.0, 7.0), Color(0.55, 0.58, 0.64, fade * 0.9))

static func _shi_hua_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 左侧石化之瞳 + 朝右展开的灰粉石化凝视光锥
	n.px_ring(c, Vector2.ZERO, 16.0, Color(0.88, 0.72, 0.78, fade), 3.0)
	n.px_rect(c, Vector2.ZERO, Vector2(4.0, 14.0), Color(1.0, 0.42, 0.55, fade))
	var cone_l := minf(1.0, p / 0.35) * 145.0
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(12, 0), Vector2(cone_l, -42.0), Vector2(cone_l, 42.0)
	]), Color(0.82, 0.72, 0.78, fade * 0.42))
