extends RefCounted
class_name VfxPassiveSpeciesA

## §4.1–§4.5 专属被动特效（凹凸蜗牛鱼 3 + 电鳗 3 + 旗鱼 3 + 剑鱼 3 + 蓑鲉 3 = 15 条）

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# 4.1 凹凸蜗牛鱼系
		"ning_jiao_tan_fu":
			node.setup(id, 0.9, false, 0.85, func(c): _ning_jiao_n(node, c), func(c): _ning_jiao_a(node, c))
		"ji_yin_she_lu":
			node.setup(id, 1.7, false, 1.0, func(_c): pass, func(c): _ji_yin_a(node, c))
		"xie_ya_ji_dong":
			node.setup(id, 0.7, false, 1.2, func(c): _xie_ya_n(node, c), func(c): _xie_ya_a(node, c))
		# 4.2 电鳗系
		"duo_tou_rong_cuo":
			node.setup(id, 0.85, false, 1.0, func(_c): pass, func(c): _duo_tou_a(node, c))
		"ming_lei_lin":
			node.setup(id, 1.4, false, 1.5, func(_c): pass, func(c): _ming_lei_a(node, c))
		"jin_shu_chi_li":
			node.setup(id, 1.1, false, 1.5, func(c): _jin_shu_n(node, c), func(c): _jin_shu_a(node, c))
		# 4.3 旗鱼系
		"ye_cha_fan":
			node.setup(id, 0.75, false, 1.2, func(_c): pass, func(c): _ye_cha_a(node, c))
		"hua_xiang_yi":
			node.setup(id, 1.2, true, 1.3, func(_c): pass, func(c): _hua_xiang_a(node, c))
		"you_ling_chuan_hai":
			node.setup(id, 1.4, false, 1.4, func(_c): pass, func(c): _chuan_hai_a(node, c))
		# 4.4 剑鱼系
		"wang_ling_gu_qu":
			node.setup(id, 1.0, false, 1.4, func(_c): pass, func(c): _wang_ling_a(node, c))
		"lie_kong_bu":
			node.setup(id, 0.62, false, 1.0, func(c): _lie_kong_n(node, c), func(c): _lie_kong_a(node, c))
		"po_jia_long_lin":
			node.setup(id, 0.75, false, 1.0, func(c): _po_jia_n(node, c), func(c): _po_jia_a(node, c))
		# 4.5 蓑鲉系
		"gong_sheng_hai_kui":
			node.setup(id, 0.95, false, 1.4, func(c): _hai_kui_n(node, c), func(c): _hai_kui_a(node, c))
		"jin_shen_ji_ma":
			node.setup(id, 0.7, false, 1.5, func(_c): pass, func(c): _jin_shen_a(node, c))
		"she_fa_pen_du":
			node.setup(id, 0.8, false, 1.2, func(c): _she_fa_n(node, c), func(c): _she_fa_a(node, c))
		_:
			return false
	return true

# --- 4.1 凹凸蜗牛鱼系 ---
static func _ning_jiao_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - maxf(0.0, (p - 0.65) / 0.35)
	var spring := sin(p * 16.0) * exp(-p * 3.5)
	var pts := PackedVector2Array()
	for i in 15:
		var ang := lerpf(PI * 0.55, PI * 1.45, float(i) / 14.0)
		var dent := cos((ang - PI) * 2.0) * spring * 14.0
		pts.append(n.snap(Vector2(cos(ang) * (36.0 + dent), sin(ang) * 44.0)))
	c.draw_polyline(pts, Color(0.96, 0.72, 0.76, fade * 0.92), 8.0)
	c.draw_polyline(pts, Color(1.0, 0.92, 0.94, fade * 0.8), 3.0)

static func _ning_jiao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	for k in [-1, 0, 1]:
		var sy := float(k) * 14.0
		c.draw_line(n.snap(Vector2(-32, sy)), n.snap(Vector2(-46 - p * 26.0, sy * 1.3)), Color(0.44, 0.89, 0.82, fade), 2.5)
	for i in 10:
		var ang := PI + (n.hrand(i) - 0.5) * 1.8
		n.px_dot(c, Vector2(-28, 0) + Vector2.from_angle(ang) * (p * 54.0), 3.0, Color(0.44, 0.89, 0.82, fade) if i % 2 == 0 else Color(0.96, 0.72, 0.76, fade))

static func _ji_yin_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 旋转 DNA 双螺旋（青绿 #6FE3D0 + 紫 #B45CFF）
	var h_span := 58.0
	for i in 14:
		var u := float(i) / 13.0
		var y := lerpf(-h_span, h_span, u)
		var ang := u * TAU * 1.4 + n.elapsed * 5.0
		var amp := 24.0 * sin(p * PI)
		var x1 := cos(ang) * amp
		var x2 := cos(ang + PI) * amp
		c.draw_line(n.snap(Vector2(x1, y)), n.snap(Vector2(x2, y)), Color(0.44, 0.89, 0.82, fade * 0.7), 2.0)
		n.px_dot(c, Vector2(x1, y), 3.5, Color(0.44, 0.89, 0.82, fade))
		n.px_dot(c, Vector2(x2, y), 3.5, Color(0.71, 0.36, 1.0, fade))
	# f3 金色能力光点被吸入中心（#FFB43C）
	for i in 8:
		var ang := float(i) * (TAU / 8.0) + p * 3.0
		var dist := maxf(0.0, (1.0 - p) * 64.0)
		n.px_star(c, Vector2.from_angle(ang) * dist, 7.0 * fade, Color(1.0, 0.71, 0.24, fade), Color.WHITE)

static func _xie_ya_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var dist := p * (60.0 + n.hrand(i) * 40.0)
		var pos := Vector2(-dist, side * (8.0 + dist * 0.35))
		n.px_dot(c, pos, 5.0 + p * 4.0, Color(0.84, 0.93, 0.98, fade * 0.75))

static func _xie_ya_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_dot(c, Vector2.ZERO, 8.0 * (1.0 - p * 0.5), Color(0.29, 0.85, 0.82, fade))
	n.px_ring(c, Vector2(-12.0 - p * 36.0, 0), 16.0 + p * 26.0, Color(0.85, 1.0, 1.0, fade), 3.0, 20, 0.35)
	n.px_ring(c, Vector2(-24.0 - p * 54.0, 0), 22.0 + p * 32.0, Color(0.29, 0.85, 0.82, fade * 0.85), 2.5, 20, 0.35)

# --- 4.2 电鳗系 ---
static func _duo_tou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - maxf(0.0, (p - 0.72) / 0.28)
	var heads := [Vector2(-32, -18), Vector2(32, -18), Vector2(0, 32)]
	for i in 3:
		var lit := true if i != 1 or p > 0.45 else false
		var col := Color(0.29, 0.85, 0.82, fade) if lit else Color(0.14, 0.25, 0.38, fade)
		n.px_dot(c, heads[i], 11.0, col)
		if lit:
			n.px_dot(c, heads[i], 4.5, Color(1.0, 1.0, 1.0, fade))
	if p >= 0.2 and p < 0.72:
		var step_i := int(n.elapsed * 20.0)
		n.px_bolt(c, heads[0], heads[1], 10.0, 3, Color(0.71, 0.36, 1.0, fade), Color.WHITE, 4.0, step_i)
		n.px_bolt(c, heads[2], heads[1], 10.0, 3, Color(0.71, 0.36, 1.0, fade), Color.WHITE, 4.0, step_i + 3)
	if p >= 0.45 and p < 0.82:
		var fp := (p - 0.45) / 0.37
		n.px_ring(c, Vector2.ZERO, 34.0 + fp * 14.0, Color(0.85, 1.0, 0.98, 1.0 - fp), 3.0)
		n.px_star(c, Vector2.ZERO, 26.0 * (1.0 - fp), Color(0.29, 0.85, 0.82, 1.0 - fp), Color.WHITE)

static func _ming_lei_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 30.0, Color(0.29, 0.85, 0.82, fade), 3.0)
	n.px_ring(c, Vector2.ZERO, 30.0 + p * 44.0, Color(0.85, 1.0, 0.97, fade * 0.9), 2.5)
	var step_i := int(n.elapsed * 18.0)
	for i in 6:
		var ang := float(i) * (TAU / 6.0) + n.elapsed * 1.2
		n.px_bolt(c, Vector2.from_angle(ang) * 20.0, Vector2.from_angle(ang) * (34.0 + p * 42.0), 10.0, 3, Color(0.29, 0.85, 0.82, fade), Color(0.85, 1.0, 0.97, fade), 3.5, step_i + i)

static func _jin_shu_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p >= 0.35 and p < 0.85:
		var sp := (p - 0.35) / 0.5
		var sf := 1.0 - sp
		for i in 24:
			var ang := float(i) * (TAU / 24.0) + n.hrand(i) * 0.2
			var dist := 42.0 + sp * 46.0
			n.px_rect(c, Vector2.from_angle(ang) * dist, Vector2(5.0, 2.5), Color(1.0, 0.65, 0.16, sf))

static func _jin_shu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var r := 38.0 + sin(p * PI) * 14.0
	n.px_ring(c, Vector2.ZERO, r, Color(0.29, 0.85, 0.82, fade), 3.5, 6) # 六边形磁壁
	n.px_ring(c, Vector2.ZERO, r * 0.82, Color(0.73, 0.65, 0.91, fade * 0.9), 2.5, 6)
	for i in 6:
		var ang := float(i) * (TAU / 6.0)
		n.px_dot(c, Vector2.from_angle(ang) * r, 4.5, Color(0.73, 0.65, 0.91, fade))

# --- 4.3 旗鱼系 ---
static func _ye_cha_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 背帆轮廓 + 紫鬼面亮纹 + 珊瑚红鬼火拖尾（#FF6B5A）
	var sail := PackedVector2Array([Vector2(-24, 16), Vector2(0, -40), Vector2(30, -28), Vector2(22, 12)])
	c.draw_colored_polygon(sail, Color(0.35, 0.12, 0.62, fade * 0.65))
	c.draw_polyline(sail, Color(0.71, 0.36, 1.0, fade), 3.0)
	n.px_ring(c, Vector2.ZERO, 36.0 + p * 18.0, Color(0.71, 0.36, 1.0, fade * 0.85), 3.0, 20)
	for i in 12:
		var t := fposmod(p * 1.4 + n.hrand(i), 1.0)
		var pos := Vector2(12.0 + t * 44.0, -28.0 + n.hrand(i + 11) * 38.0 - t * 14.0)
		n.px_dot(c, pos, 4.5 * (1.0 - t), Color(1.0, 0.42, 0.35, (1.0 - t) * fade))

static func _hua_xiang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁常驻循环：青绿翼状鳍 + 上升白青气流线 + 气流环
	var glow := 0.72 + sin(p * TAU) * 0.25
	for side in [-1.0, 1.0]:
		var wing := PackedVector2Array([
			Vector2(28, 0), Vector2(-10, side * 34), Vector2(-26, side * 26), Vector2(-4, side * 12)
		])
		c.draw_colored_polygon(wing, Color(0.44, 0.89, 0.82, 0.55 * glow * env))
		c.draw_polyline(wing, Color(0.9, 1.0, 0.98, 0.9 * glow * env), 2.5)
	for i in 6:
		var u := fposmod(p + float(i) / 6.0, 1.0)
		var wx := lerpf(24.0, -56.0, u)
		var wy := 26.0 - u * 44.0 + sin(u * PI) * 8.0
		n.px_rect(c, Vector2(wx, wy), Vector2(18.0, 2.5), Color(0.9, 1.0, 1.0, sin(u * PI) * env))

static func _chuan_hai_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 幽灵船肋骨弧线（#5AC8FF）+ 紫色灵质涟漪（#B45CFF）
	for i in 5:
		var rx := -28.0 + float(i) * 14.0
		var rh := 26.0 + sin((float(i) / 4.0) * PI) * 14.0
		c.draw_arc(n.snap(Vector2(rx, 0)), rh, PI * 0.2, PI * 0.8, 10, Color(0.35, 0.78, 1.0, fade), 3.0)
	c.draw_line(Vector2(-38, 18), Vector2(38, 18), Color(0.35, 0.78, 1.0, fade), 3.5)
	n.px_ring(c, Vector2.ZERO, 20.0 + p * 44.0, Color(0.71, 0.36, 1.0, fade), 3.0, 24, 0.45)

# --- 4.4 剑鱼系 ---
static func _wang_ling_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var jolt := sin(p * PI * 3.0) * 6.0 if p < 0.5 else 0.0
	c.draw_line(Vector2(-36, 0), Vector2(36, 0), Color(0.94, 0.89, 0.81, fade), 4.0)
	for i in 5:
		var x := -20.0 + float(i) * 10.0 + jolt * (1.0 if i % 2 == 0 else -1.0)
		c.draw_line(Vector2(x, -16), Vector2(x, 16), Color(0.94, 0.89, 0.81, fade), 3.0)
	if p > 0.38:
		var rp := (p - 0.38) / 0.62
		n.px_ring(c, Vector2.ZERO, 24.0 + rp * 38.0, Color(0.35, 0.78, 1.0, 1.0 - rp), 3.5)

static func _lie_kong_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var open := sin(clampf((p - 0.15) / 0.7, 0.0, 1.0) * PI)
	if open > 0.05:
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(0, -38), Vector2(10 * open, 0), Vector2(0, 38), Vector2(-10 * open, 0)
		]), Color(0.03, 0.02, 0.08, 0.95))

static func _lie_kong_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var open := sin(clampf((p - 0.15) / 0.7, 0.0, 1.0) * PI)
	if open > 0.02:
		var pts := PackedVector2Array([Vector2(0, -40), Vector2(12 * open, 0), Vector2(0, 40), Vector2(-12 * open, 0), Vector2(0, -40)])
		c.draw_polyline(pts, Color(0.71, 0.36, 1.0, open), 4.5)
		c.draw_polyline(pts, Color.WHITE, 2.0)
	if p >= 0.35 and p < 0.85:
		var bp := (p - 0.35) / 0.5
		n.px_star(c, Vector2(44.0, 0), 28.0 * (1.0 - bp), Color(0.29, 0.85, 0.82, 1.0 - bp), Color.WHITE)

static func _po_jia_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p >= 0.42:
		var sp := (p - 0.42) / 0.58
		var sf := 1.0 - sp
		for i in 12:
			var ang := (n.hrand(i) - 0.5) * 2.2
			var pos := Vector2(36.0, 0) + Vector2.from_angle(ang) * (sp * 58.0) + Vector2(0, sp * sp * 28.0)
			n.px_rect(c, pos, Vector2(6.0, 4.0), Color(0.91, 0.96, 1.0, sf))

static func _po_jia_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 5:
		var x := -26.0 + float(i) * 14.0
		var h := 14.0 - float(i) * 2.0
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(x, -h), Vector2(x + 14.0, 0), Vector2(x, h)
		]), Color(0.44, 0.89, 0.82, fade * 0.9))
	n.px_star(c, Vector2(42.0, 0), 26.0 * fade, Color(1.0, 0.71, 0.24, fade), Color.WHITE)

# --- 4.5 蓑鲉系 ---
static func _hai_kui_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 毒绿雾团（#B7F05A）
	for i in 16:
		var ang := float(i) * (TAU / 16.0)
		var dist := 14.0 + p * 44.0
		var pos := Vector2.from_angle(ang) * dist + Vector2(0, p * 12.0)
		n.px_dot(c, pos, 7.0 + sin(p * PI) * 5.0, Color(0.72, 0.94, 0.35, fade * 0.65))
	# 珊瑚粉触手（#FF8FA3）
	for i in 7:
		var ang := lerpf(-PI * 0.85, -PI * 0.15, float(i) / 6.0)
		var len_t := 22.0 + sin(p * PI) * 14.0
		c.draw_line(Vector2(0, 14), n.snap(Vector2(0, 14) + Vector2.from_angle(ang) * len_t), Color(1.0, 0.56, 0.64, fade), 4.0)

static func _hai_kui_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 10:
		var ang := n.hrand(i) * TAU
		n.px_ring(c, Vector2.from_angle(ang) * (18.0 + p * 46.0), 4.5, Color(0.72, 0.94, 0.35, fade), 2.0, 10)

static func _jin_shen_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 48.0, Color(0.44, 0.89, 0.82, fade), 3.0)
	n.px_ring(c, Vector2.ZERO, lerpf(48.0, 16.0, p), Color(0.72, 0.94, 0.35, fade), 2.5)
	var step_i := int(n.elapsed * 22.0)
	for i in 5:
		var ang := float(i) * (TAU / 5.0)
		n.px_bolt(c, Vector2.from_angle(ang) * 46.0, Vector2.from_angle(ang) * 14.0, 7.0, 3, Color(0.72, 0.94, 0.35, fade), Color.WHITE, 3.0, step_i + i)

static func _she_fa_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for k in [-1, 0, 1]:
		var y := float(k) * 12.0
		c.draw_line(Vector2(-18, y), Vector2(4, y - 4), Color(1.0, 0.42, 0.35, fade), 5.0)
		if p > 0.18:
			var sp := minf(1.0, (p - 0.18) / 0.4)
			c.draw_line(Vector2(4, y - 4), Vector2(4.0 + sp * 68.0, y + float(k) * 14.0), Color(0.72, 0.94, 0.35, fade), 4.5)

static func _she_fa_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p > 0.35:
		var rp := (p - 0.35) / 0.65
		n.px_ring(c, Vector2(68.0, 0), 14.0 + rp * 28.0, Color(0.71, 0.36, 1.0, 1.0 - rp), 3.5)
