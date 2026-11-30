extends RefCounted
class_name VfxPassiveGeneric7

## §4.10 通用被动（7 条全新 P0）完整程序化像素特效实现

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"ying_lin_fan_ji":
			node.setup(id, 0.65, false, 1.1, func(_c): pass, func(c): _ying_lin_a(node, c))
		"du_ji_hu_ti":
			node.setup(id, 1.2, false, 1.1, func(c): _du_ji_n(node, c), func(c): _du_ji_a(node, c))
		"du_xian":
			node.setup(id, 0.9, false, 0.95, func(c): _du_xian_n(node, c), func(_c): pass)
		"jue_jing_fan_yao":
			node.setup(id, 0.6, false, 1.2, func(_c): pass, func(c): _jue_jing_a(node, c))
		"shen_shang_xian":
			node.setup(id, 1.5, true, 1.3, func(_c): pass, func(c): _shen_shang_a(node, c))
		"tan_shi_hui_fu":
			node.setup(id, 1.2, false, 0.95, func(_c): pass, func(c): _tan_shi_a(node, c))
		"yin_ni_qi_xi":
			node.setup(id, 2.8, true, 1.1, func(c): _yin_ni_n(node, c), func(_c): pass)
		_:
			return false
	return true

# 1. 硬鳞反击（钢白 #F4FAFF + 青 #6FE3D0）
static func _ying_lin_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	var r := 24.0 + p * 38.0
	c.draw_arc(Vector2.ZERO, r, -PI * 0.55, PI * 0.55, 14, Color(0.96, 0.98, 1.0, fade), 5.0)
	c.draw_arc(Vector2.ZERO, r + 5.0, -PI * 0.45, PI * 0.45, 14, Color(0.44, 0.89, 0.82, fade), 3.0)
	n.px_star(c, Vector2(r, 0), 18.0 * fade, Color(0.44, 0.89, 0.82, fade), Color.WHITE)

# 2. 毒棘护体（毒绿 #B7F05A 弹出棘刺 + 毒雾 + 反伤毒爆绿环）
static func _du_ji_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 12:
		var ang := float(i) * (TAU / 12.0)
		var pos := Vector2.from_angle(ang) * (20.0 + p * 32.0)
		n.px_dot(c, pos, 5.0, Color(0.48, 0.78, 0.22, fade * 0.65))

static func _du_ji_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var pop := sin(p * PI)
	for i in 10:
		var ang := float(i) * (TAU / 10.0)
		var base := Vector2.from_angle(ang) * 20.0
		var tip := Vector2.from_angle(ang) * (22.0 + pop * 28.0)
		var perp := Vector2.from_angle(ang).orthogonal() * 4.5
		c.draw_colored_polygon(PackedVector2Array([n.snap(base - perp), n.snap(tip), n.snap(base + perp)]), Color(0.72, 0.94, 0.35, pop))
	if p > 0.35:
		var rp := (p - 0.35) / 0.65
		n.px_ring(c, Vector2.ZERO, 24.0 + rp * 44.0, Color(0.72, 0.94, 0.35, 1.0 - rp), 3.5)

# 3. 毒腺（咬击点毒绿喷泉 + 涟漪 + 毒晕气泡）
static func _du_xian_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - maxf(0.0, (p - 0.65) / 0.35)
	n.px_ring(c, Vector2.ZERO, 10.0 + p * 38.0, Color(0.72, 0.94, 0.35, fade * 0.85), 3.0)
	for i in 14:
		var ang := n.hrand(i) * TAU
		var dist := p * (24.0 + n.hrand(i + 25) * 34.0)
		var pos := Vector2.from_angle(ang) * dist + Vector2(0, p * p * 18.0)
		n.px_dot(c, pos, 4.0 * fade, Color(0.72, 0.94, 0.35, fade))

# 4. 绝境反咬（血红 #E04850 紧闪 + 獠牙白线 + 血滴飞溅）
static func _jue_jing_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	var bite_gap := lerpf(28.0, 2.0, minf(1.0, p / 0.35))
	for side in [-1.0, 1.0]:
		for k in [-1, 0, 1]:
			var fx := float(k) * 16.0
			var fy: float = side * bite_gap
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(fx - 5, fy + side * 14), Vector2(fx, fy), Vector2(fx + 5, fy + side * 14)
			]), Color(1.0, 0.96, 0.96, fade))
	n.px_ring(c, Vector2.ZERO, 14.0 + p * 52.0, Color(0.88, 0.28, 0.31, fade), 4.0)
	for i in 12:
		var ang := n.hrand(i) * TAU
		n.px_dot(c, Vector2.from_angle(ang) * (16.0 + p * 54.0), 3.0, Color(0.88, 0.28, 0.31, fade))

# 5. 肾上腺（🔁循环；橙红 #F07028 速度线 + 加速环）
static func _shen_shang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	n.px_ring(c, Vector2.ZERO, 34.0 + sin(p * TAU) * 8.0, Color(0.94, 0.44, 0.16, 0.8 * env), 3.0)
	for i in 10:
		var u := fposmod(p * 1.5 + float(i) / 10.0, 1.0)
		var lx := lerpf(36.0, -56.0, u)
		var ly := (n.hrand(i + 5) - 0.5) * 48.0
		n.px_rect(c, Vector2(lx, ly), Vector2(26.0, 3.0), Color(0.94, 0.44, 0.16, sin(u * PI) * env))

# 6. 贪食回复（绿色嫩芽 #6FE3D0 + 金色治愈心光 #FFB43C + 上升花瓣光点）
static func _tan_shi_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 绿色嫩芽从身下冒出
	var stem_h := minf(1.0, p / 0.35) * 24.0
	c.draw_line(Vector2(0, 26), Vector2(0, 26.0 - stem_h), Color(0.44, 0.89, 0.82, fade), 3.5)
	if p > 0.2:
		c.draw_line(Vector2(0, 10), Vector2(-12, 2), Color(0.44, 0.89, 0.82, fade), 3.0)
		c.draw_line(Vector2(0, 10), Vector2(12, 2), Color(0.44, 0.89, 0.82, fade), 3.0)
		n.px_star(c, Vector2(0, -6.0 - p * 12.0), 16.0 * fade, Color(1.0, 0.71, 0.24, fade), Color.WHITE)
	for i in 10:
		var u := fposmod(p + n.hrand(i) * 0.5, 1.0)
		var px := (n.hrand(i + 15) - 0.5) * 44.0
		var py := 24.0 - u * 64.0
		n.px_dot(c, Vector2(px, py), 2.5, Color(1.0, 0.71, 0.24, sin(u * PI) * fade) if i % 2 == 0 else Color(0.44, 0.89, 0.82, sin(u * PI) * fade))

# 7. 隐匿气息（🔁循环；灰蓝薄雾 #1E2630 贴底流动 + 暗影扫过）
static func _yin_ni_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var thick := 0.55 + sin(p * TAU) * 0.35
	for i in 12:
		var u := fposmod(p + float(i) / 12.0, 1.0)
		var mx := lerpf(-44.0, 44.0, u)
		var my := 10.0 + sin(u * TAU + float(i)) * 12.0
		n.px_rect(c, Vector2(mx, my), Vector2(22.0, 10.0), Color(0.12, 0.15, 0.19, 0.55 * thick * sin(u * PI) * env))
