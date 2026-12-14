extends RefCounted
class_name VfxSuppP0BossAndPassives8

## 补充清单 P0：§1 机械船招（4+2 条：四招 + 批次 16 航母两招）+ §2 借用键被动专属化（4 条）= 10 条

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# §1 机械船招 (6)
		"chuan_zha_dan":
			node.setup(id, 1.0, false, 1.8, func(c): _zha_dan_n(node, c), func(c): _zha_dan_a(node, c))
		"chuan_chuan_mao":
			node.setup(id, 0.85, false, 1.8, func(c): _chuan_mao_n(node, c), func(c): _chuan_mao_a(node, c))
		"chuan_tan_zhao":
			node.setup(id, 2.0, true, 1.8, func(_c): pass, func(c): _tan_zhao_a(node, c))
		"chuan_yu_cha":
			node.setup(id, 0.85, false, 1.8, func(c): _yu_cha_n(node, c), func(c): _yu_cha_a(node, c))
		"chuan_ji_zai_ji":
			node.setup(id, 1.4, false, 1.8, func(_c): pass, func(c): _ji_zai_ji_a(node, c))
		"chuan_sheng_na":
			node.setup(id, 1.2, false, 1.8, func(_c): pass, func(c): _sheng_na_a(node, c))
		# §2 借用键被动 (4)
		"dian_gan_shou_qi":
			node.setup(id, 0.9, false, 1.3, func(_c): pass, func(c): _dian_gan_a(node, c))
		"xiu_lin":
			node.setup(id, 0.85, false, 1.1, func(c): _xiu_lin_n(node, c), func(c): _xiu_lin_a(node, c))
		"bao_shi_lian_suo":
			node.setup(id, 1.0, false, 1.2, func(_c): pass, func(c): _bao_shi_a(node, c))
		"si_lie_chi":
			node.setup(id, 0.7, false, 1.1, func(c): _si_lie_n(node, c), func(c): _si_lie_a(node, c))
		_:
			return false
	return true

# --- §1 机械船四招 ---
static func _zha_dan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.38:
		# f1-f2 弹体下坠 + 气泡柱
		var dy := lerpf(-72.0, 0.0, p / 0.38)
		c.draw_circle(n.snap(Vector2(0, dy)), 11.0, Color(0.28, 0.24, 0.22, 0.96))
		n.px_ring(c, Vector2(0, dy), 11.0, Color(0.55, 0.42, 0.24, 0.95), 2.5, 12)
		for i in 6:
			n.px_dot(c, Vector2((n.hrand(i) - 0.5) * 14.0, dy - 12.0 - float(i) * 8.0), 3.0, Color(0.55, 0.92, 1.0, 0.85))
	else:
		# f3-f4 水花碎屑与上浮气泡
		var bp := (p - 0.38) / 0.62
		var bf := 1.0 - bp
		for i in 18:
			var ang := n.hrand(i) * TAU
			var pos := Vector2.from_angle(ang) * (16.0 + bp * 72.0) - Vector2(0, bp * 24.0)
			n.px_dot(c, pos, 4.0 * bf + 1.5, Color(0.55, 0.92, 1.0, bf * 0.85))

static func _zha_dan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p >= 0.36:
		var bp := (p - 0.36) / 0.64
		var bf := 1.0 - bp
		# 白心橙红深水爆炸球 + 双层冲击波环
		c.draw_circle(Vector2.ZERO, (20.0 + sin(bp * PI) * 44.0) * bf, Color(1.0, 0.36, 0.12, bf * 0.85))
		c.draw_circle(Vector2.ZERO, (12.0 + sin(bp * PI) * 24.0) * bf, Color(1.0, 0.94, 0.72, bf))
		n.px_ring(c, Vector2.ZERO, 18.0 + bp * 84.0, Color(1.0, 0.52, 0.16, bf), 4.5, 28)
		n.px_ring(c, Vector2.ZERO, 12.0 + bp * 64.0, Color(0.65, 0.96, 1.0, bf * 0.8), 2.5, 24)

static func _chuan_mao_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 150° 铁链弧线与重锚横扫
	var ang := lerpf(-1.35, 1.35, minf(1.0, p / 0.72))
	var tip := Vector2.from_angle(ang) * 78.0
	for s in 8:
		var pt := Vector2.ZERO.lerp(tip, float(s) / 7.0)
		n.px_ring(c, pt, 4.5, Color(0.32, 0.36, 0.42, fade), 2.5, 8)
	# 锚头简化硬边轮廓
	var perp := Vector2.from_angle(ang).orthogonal()
	c.draw_line(n.snap(tip - perp * 16.0), n.snap(tip + perp * 16.0), Color(0.45, 0.36, 0.28, fade), 6.0)
	n.px_dot(c, tip, 7.0, Color(0.38, 0.42, 0.48, fade))

static func _chuan_mao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	c.draw_arc(Vector2.ZERO, 76.0, -1.35, lerpf(-1.35, 1.35, minf(1.0, p / 0.72)), 18, Color(0.55, 0.95, 1.0, fade * 0.85), 8.0)
	c.draw_arc(Vector2.ZERO, 76.0, -1.35, lerpf(-1.35, 1.35, minf(1.0, p / 0.72)), 18, Color.WHITE, 3.0)
	if p > 0.4 and p < 0.85:
		var sp := (p - 0.4) / 0.45
		for i in 10:
			var a := (n.hrand(i) - 0.5) * 2.0
			n.px_dot(c, Vector2(76.0, 0) + Vector2.from_angle(a) * (sp * 42.0), 3.0, Color(1.0, 0.75, 0.24, 1.0 - sp))

static func _tan_zhao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：半透明金黄探照灯 ±18° 扫描光锥 + 边缘亮边抖动
	var spread := (0.24 + sin(p * TAU) * 0.08)
	var len_x := 175.0
	var top := Vector2.from_angle(-spread) * len_x
	var bot := Vector2.from_angle(spread) * len_x
	c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, n.snap(top), n.snap(bot)]), Color(1.0, 0.84, 0.22, 0.28 * env))
	c.draw_line(Vector2.ZERO, n.snap(top), Color(1.0, 0.92, 0.45, 0.85 * env), 3.0)
	c.draw_line(Vector2.ZERO, n.snap(bot), Color(1.0, 0.92, 0.45, 0.85 * env), 3.0)
	n.px_dot(c, Vector2.ZERO, 9.0, Color(1.0, 0.95, 0.65, env))

static func _yu_cha_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - maxf(0.0, (p - 0.72) / 0.28)
	var x := lerpf(16.0, 165.0, minf(1.0, p / 0.65))
	for k in [-22.0, 0.0, 22.0]:
		c.draw_line(n.snap(Vector2(x - 32.0, k)), n.snap(Vector2(x, k)), Color(0.55, 0.65, 0.75, fade), 4.0)
		c.draw_colored_polygon(PackedVector2Array([
			n.snap(Vector2(x - 8, k - 6)), n.snap(Vector2(x + 8, k)), n.snap(Vector2(x - 8, k + 6))
		]), Color(0.75, 0.82, 0.9, fade))

static func _yu_cha_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var x := lerpf(16.0, 165.0, minf(1.0, p / 0.65))
	for k in [-22.0, 0.0, 22.0]:
		c.draw_line(n.snap(Vector2(maxf(0.0, x - 75.0), k)), n.snap(Vector2(x, k)), Color(0.45, 0.92, 1.0, fade * 0.8), 2.5)
		if p > 0.55:
			n.px_star(c, Vector2(x + 6.0, k), 12.0 * (1.0 - p) * 2.2, Color(0.85, 0.98, 1.0, fade), Color.WHITE)

# --- §2 借用键被动 ---
static func _dian_gan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_dot(c, Vector2.ZERO, 6.0, Color(0.85, 1.0, 1.0, fade))
	n.px_ring(c, Vector2.ZERO, 16.0 + p * 52.0, Color(0.29, 0.85, 0.92, fade), 2.5)
	n.px_bolt(c, Vector2.ZERO, Vector2(24.0 + p * 86.0, 0), 7.0, 3, Color(0.44, 0.92, 0.96, fade), Color.WHITE, 3.0, int(n.elapsed * 20.0))

static func _xiu_lin_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 12:
		var ang := n.hrand(i) * TAU
		n.px_rect(c, Vector2.from_angle(ang) * (16.0 + p * 44.0) + Vector2(0, p * 18.0), Vector2(5.0, 5.0), Color(0.76, 0.38, 0.14, fade))

static func _xiu_lin_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 22.0 + p * 34.0, Color(0.92, 0.48, 0.18, fade), 3.0)
	n.px_star(c, Vector2.ZERO, 20.0 * fade, Color(1.0, 0.72, 0.25, fade), Color.WHITE)

static func _bao_shi_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for side in [-1.0, 1.0]:
		for i in 5:
			var x: float = side * (16.0 + float(i) * 14.0 * minf(1.0, p / 0.45))
			n.px_ring(c, Vector2(x, 0), 6.0, Color(1.0, 0.78, 0.22, fade), 2.5, 8, 0.65)
	n.px_star(c, Vector2.ZERO, 28.0 * fade, Color(1.0, 0.82, 0.25, fade), Color.WHITE)

static func _si_lie_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	for i in 10:
		var ang := n.hrand(i) * TAU
		n.px_dot(c, Vector2.from_angle(ang) * (12.0 + p * 44.0), 3.0, Color(0.92, 0.18, 0.26, fade))

static func _si_lie_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	for k in [-1, 0, 1]:
		var off := Vector2(0, float(k) * 12.0)
		c.draw_line(n.snap(Vector2(-36, 20) + off), n.snap(Vector2(36, -20) + off), Color(1.0, 0.24, 0.3, fade), 4.5)
		c.draw_line(n.snap(Vector2(-36, 20) + off), n.snap(Vector2(36, -20) + off), Color.WHITE, 2.0)

# --- §1b 批次 16 航母两招 ---
static func _ji_zai_ji_a(n: PixelVfxNode, c: CanvasItem) -> void:
	# 舰载机俯冲（朝 +X 飞，节点由调用方转角对准走廊）：机影掠过 + 扫射弹雨 + 音爆
	var p := n.get_progress()
	var fade := sin(p * PI)
	var x: float = -110.0 + p * 220.0  # 机沿走廊推进
	var ji_ying := Vector2(x, -6.0)
	# 机身剪影：尖头 + 机腹深色 + 翼面横条
	c.draw_colored_polygon(PackedVector2Array([n.snap(ji_ying + Vector2(34, 0)), n.snap(ji_ying + Vector2(-10, -9)),
			n.snap(ji_ying + Vector2(-26, -6)), n.snap(ji_ying + Vector2(-26, 6)), n.snap(ji_ying + Vector2(-10, 9))]),
			Color(0.10, 0.13, 0.20, fade * 0.9))
	c.draw_line(n.snap(ji_ying + Vector2(-20, -16)), n.snap(ji_ying + Vector2(2, -16)), Color(0.10, 0.13, 0.20, fade * 0.75), 6.0)
	c.draw_line(n.snap(ji_ying + Vector2(-20, 16)), n.snap(ji_ying + Vector2(2, 16)), Color(0.10, 0.13, 0.20, fade * 0.75), 6.0)
	# 尾焰 + 音爆圈
	n.px_dot(c, ji_ying + Vector2(-34, 0), 8.0 * fade, Color(0.72, 0.55, 1.0, fade))
	n.px_ring(c, ji_ying + Vector2(-46, 0), 5.0 + p * 14.0, Color(0.85, 0.78, 1.0, fade * 0.8), 2.0, 8)
	# 扫射弹雨：机腹撒斜下弹道短线
	for i in 7:
		var t := n.hrand(i)
		var dan := ji_ying + Vector2(-18.0 + t * 40.0, 12.0 + p * 46.0)
		c.draw_line(n.snap(dan), n.snap(dan + Vector2(-6, 14)), Color(1.0, 0.92, 0.55, fade * 0.85), 2.5)

static func _sheng_na_a(n: PixelVfxNode, c: CanvasItem) -> void:
	# 声呐爆波起手（船心）：三圈扩散声呐环 + 刻度短线 + 中心脉冲
	var p := n.get_progress()
	var fade := sin(p * PI)
	var r0 := 8.0 + p * 92.0
	n.px_ring(c, Vector2.ZERO, r0, Color(0.45, 1.0, 0.78, fade), 3.5)
	n.px_ring(c, Vector2.ZERO, r0 * 0.62, Color(0.45, 1.0, 0.78, fade * 0.7), 2.5)
	n.px_ring(c, Vector2.ZERO, r0 * 0.3, Color(0.85, 1.0, 0.95, fade * 0.8), 2.0, 8)
	for i in 6:
		var ang := TAU * float(i) / 6.0 + p * 0.9
		var a := Vector2.from_angle(ang)
		c.draw_line(n.snap(a * r0), n.snap(a * (r0 + 10.0)), Color(0.85, 1.0, 0.95, fade * 0.85), 2.5)
	n.px_dot(c, Vector2.ZERO, 7.0 * fade, Color(0.85, 1.0, 0.95, fade))
