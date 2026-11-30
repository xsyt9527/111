extends RefCounted
class_name VfxSuppP1Feedback16

## 补充清单 P1：§3 通用战斗反馈（16 条）完整程序化像素实现

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"fb_ming_zhong":
			node.setup(id, 0.35, false, 1.0, func(_c): pass, func(c): _ming_zhong_a(node, c))
		"fb_zhi_ming":
			node.setup(id, 0.55, false, 1.4, func(_c): pass, func(c): _zhi_ming_a(node, c))
		"fb_zhi_ming_shu":
			node.setup(id, 0.75, false, 1.2, func(_c): pass, func(c): _zhi_ming_shu_a(node, c))
		"fb_shou_ji":
			node.setup(id, 0.35, false, 1.0, func(_c): pass, func(c): _shou_ji_a(node, c))
		"fb_bao_lie":
			node.setup(id, 0.65, false, 1.5, func(_c): pass, func(c): _bao_lie_a(node, c))
		"fb_fan_shang":
			node.setup(id, 0.5, false, 1.1, func(_c): pass, func(c): _fan_shang_a(node, c, Color(0.44, 0.92, 0.96)))
		"fb_fan_shang_fen":
			node.setup(id, 0.5, false, 1.0, func(_c): pass, func(c): _fan_shang_a(node, c, Color(0.96, 0.62, 0.78)))
		"fb_tun_shui":
			node.setup(id, 0.5, false, 1.1, func(c): _tun_shui_n(node, c), func(_c): pass)
		"fb_tun_yan":
			node.setup(id, 0.5, false, 1.0, func(c): _tun_yan_n(node, c), func(_c): pass)
		"fb_bei_yao_si":
			node.setup(id, 0.85, false, 1.6, func(_c): pass, func(c): _bei_yao_si_a(node, c))
		"fb_si_wang":
			node.setup(id, 0.75, false, 1.2, func(c): _si_wang_n(node, c), func(_c): pass)
		"fb_sheng_ji":
			node.setup(id, 1.1, false, 1.4, func(_c): pass, func(c): _sheng_ji_a(node, c))
		"fb_xiao_hua":
			node.setup(id, 0.7, false, 1.0, func(c): _xiao_hua_n(node, c), func(_c): pass)
		"fb_chi_rou":
			node.setup(id, 0.5, false, 0.9, func(_c): pass, func(c): _chi_rou_a(node, c))
		"fb_lian_suo":
			node.setup(id, 0.85, false, 1.1, func(_c): pass, func(c): _lian_suo_a(node, c))
		"fb_bian_jie":
			node.setup(id, 0.9, true, 1.2, func(_c): pass, func(c): _bian_jie_a(node, c))
		_:
			return false
	return true

static func _ming_zhong_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_star(c, Vector2.ZERO, 12.0 + p * 22.0, Color(1.0, 0.88, 0.45, f), Color.WHITE)
	n.px_ring(c, Vector2.ZERO, 8.0 + p * 28.0, Color(1.0, 1.0, 1.0, f), 2.5)

static func _zhi_ming_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_star(c, Vector2.ZERO, 24.0 + p * 48.0, Color(1.0, 0.22, 0.28, f), Color.WHITE)
	n.px_ring(c, Vector2.ZERO, 14.0 + p * 56.0, Color(1.0, 0.78, 0.24, f), 4.0)
	c.draw_line(Vector2(-48, -28), Vector2(48, 28), Color(1.0, 0.95, 0.8, f), 3.0)
	c.draw_line(Vector2(-48, 28), Vector2(48, -28), Color(1.0, 0.95, 0.8, f), 3.0)

static func _zhi_ming_shu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	var oy := -p * 34.0
	n.px_ring(c, Vector2(0, oy), 12.0 + p * 28.0, Color(1.0, 0.35, 0.2, f), 3.0, 16)
	for i in 8:
		var ang := float(i) * (TAU / 8.0)
		n.px_star(c, Vector2(0, oy) + Vector2.from_angle(ang) * (10.0 + p * 24.0), 6.0 * f, Color(1.0, 0.82, 0.25, f), Color.WHITE)

static func _shou_ji_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_ring(c, Vector2.ZERO, 14.0 + p * 32.0, Color(1.0, 0.28, 0.32, f), 3.5)
	for i in 8:
		var a := n.hrand(i) * TAU
		n.px_dot(c, Vector2.from_angle(a) * (12.0 + p * 34.0), 2.5, Color(1.0, 0.85, 0.85, f))

static func _bao_lie_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_ring(c, Vector2.ZERO, 16.0 + p * 68.0, Color(1.0, 0.55, 0.2, f), 4.5)
	n.px_star(c, Vector2.ZERO, 22.0 + p * 44.0, Color(1.0, 0.32, 0.22, f), Color.WHITE)
	for i in 14:
		var a := float(i) * (TAU / 14.0)
		n.px_rect(c, Vector2.from_angle(a) * (12.0 + p * 66.0), Vector2(6.0 * f, 4.0 * f), Color(1.0, 0.78, 0.3, f))

static func _fan_shang_a(n: PixelVfxNode, c: CanvasItem, col: Color) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	c.draw_arc(Vector2.ZERO, 18.0 + p * 38.0, -PI * 0.5, PI * 0.5, 14, Color(col.r, col.g, col.b, f), 4.5)
	n.px_star(c, Vector2(18.0 + p * 38.0, 0), 14.0 * f, Color(col.r, col.g, col.b, f), Color.WHITE)

static func _tun_shui_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	for i in 12:
		var a := (n.hrand(i) - 0.5) * 2.2
		n.px_dot(c, Vector2.from_angle(a) * (8.0 + p * 42.0), 4.0 * f + 1.5, Color(0.45, 0.88, 1.0, f * 0.9))

static func _tun_yan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, lerpf(36.0, 8.0, p), Color(0.45, 0.92, 0.96, f * 0.85), 3.0)

static func _bei_yao_si_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_ring(c, Vector2.ZERO, 14.0 + p * 78.0, Color(0.95, 0.14, 0.22, f), 5.0)
	n.px_star(c, Vector2.ZERO, 36.0 + p * 44.0, Color(1.0, 0.18, 0.25, f), Color.WHITE)

static func _si_wang_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	for i in 16:
		var a := n.hrand(i) * TAU
		var pos := Vector2.from_angle(a) * (10.0 + p * 46.0) - Vector2(0, p * 26.0)
		n.px_dot(c, pos, 4.0 * f + 1.5, Color(0.68, 0.86, 0.95, f * 0.85))

static func _sheng_ji_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	# 金色上升光柱 + 底部升级环 + 上飘星尘
	n.px_rect(c, Vector2(0, -10.0), Vector2(36.0 * f, 120.0), Color(1.0, 0.82, 0.28, f * 0.45))
	n.px_ring(c, Vector2(0, 26.0), 26.0 + p * 34.0, Color(1.0, 0.86, 0.35, f), 3.5, 24, 0.35)
	for i in 12:
		var u := fposmod(p + float(i) / 12.0, 1.0)
		n.px_star(c, Vector2((n.hrand(i) - 0.5) * 44.0, 32.0 - u * 96.0), 6.0 * f, Color(1.0, 0.9, 0.45, f), Color.WHITE)

static func _xiao_hua_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	for i in 8:
		var ang := p * TAU + float(i) * (TAU / 8.0)
		n.px_dot(c, Vector2.from_angle(ang) * lerpf(28.0, 6.0, p), 3.5, Color(0.44, 0.89, 0.72, f * 0.85))

static func _chi_rou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	for i in 8:
		var a := float(i) * (TAU / 8.0)
		n.px_dot(c, Vector2.from_angle(a) * (8.0 + p * 26.0) - Vector2(0, p * 12.0), 3.0, Color(1.0, 0.82, 0.28, f))

static func _lian_suo_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 20.0 + p * 34.0, Color(1.0, 0.82, 0.24, f), 3.5, 16)
	for i in 4:
		var a := float(i) * (PI * 0.5) + p * 1.6
		n.px_star(c, Vector2.from_angle(a) * (24.0 + p * 18.0), 9.0 * f, Color(1.0, 0.88, 0.35, f), Color.WHITE)

static func _bian_jie_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	var pulse := 0.45 + 0.55 * absf(sin(p * TAU))
	var r := lerpf(42.0, 26.0, absf(sin(p * PI)))
	n.px_ring(c, Vector2.ZERO, r, Color(1.0, 0.22, 0.22, pulse * env), 4.0, 4)
	n.px_rect(c, Vector2(0, -6), Vector2(5, 14), Color(1.0, 0.9, 0.35, pulse * env))
	n.px_dot(c, Vector2(0, 10), 2.5, Color(1.0, 0.9, 0.35, pulse * env))
