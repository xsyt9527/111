extends RefCounted
class_name VfxSuppP1SysAndStatus14

## 补充清单 P1：§4 全屏/界面/系统（8 条）+ §5 头顶常驻状态光环（6 条 🔁循环）= 14 条

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# §4 全屏 / 界面 / 系统 (8)
		"fb_san_xuan":
			node.setup(id, 1.2, false, 1.5, func(_c): pass, func(c): _san_xuan_a(node, c))
		"fb_jing_sha":
			node.setup(id, 1.8, false, 2.2, func(c): _jing_sha_n(node, c), func(c): _jing_sha_a(node, c))
		"sys_jin_hua":
			node.setup(id, 1.8, false, 1.8, func(_c): pass, func(c): _jin_hua_a(node, c))
		"sys_xuan_jiao":
			node.setup(id, 1.2, false, 1.5, func(_c): pass, func(c): _xuan_jiao_a(node, c))
		"sys_shi_rou":
			node.setup(id, 0.45, false, 0.55, func(_c): pass, func(c): _shi_rou_a(node, c))
		"sys_zhuan_chang":
			node.setup(id, 1.0, false, 2.5, func(c): _zhuan_chang_n(node, c), func(_c): pass)
		"sys_cheng_jiu":
			node.setup(id, 1.3, false, 1.4, func(_c): pass, func(c): _cheng_jiu_a(node, c))
		"sys_xue_tiao":
			node.setup(id, 0.45, false, 0.9, func(_c): pass, func(c): _xue_tiao_a(node, c))
		# §5 状态光环 (6, 全部🔁循环)
		"zt_shi_hua":
			node.setup(id, 1.6, true, 1.0, func(c): _zt_shi_hua_n(node, c), func(_c): pass)
		"zt_feng_kuang":
			node.setup(id, 1.0, true, 1.0, func(_c): pass, func(c): _zt_feng_kuang_a(node, c))
		"zt_kong_ju":
			node.setup(id, 1.6, true, 1.0, func(c): _zt_kong_ju_n(node, c), func(c): _zt_kong_ju_a(node, c))
		"zt_mei_huo":
			node.setup(id, 1.6, true, 1.0, func(_c): pass, func(c): _zt_mei_huo_a(node, c))
		"zt_dian_ma":
			node.setup(id, 0.9, true, 1.0, func(_c): pass, func(c): _zt_dian_ma_a(node, c))
		"zt_du_yun":
			node.setup(id, 1.5, true, 1.0, func(c): _zt_du_yun_n(node, c), func(_c): pass)
		_:
			return false
	return true

# --- §4 全屏 / 界面 / 系统 ---
static func _san_xuan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	# 中性白三根光柱（方便运行时 modulate 上色）
	for k in [-54.0, 0.0, 54.0]:
		n.px_rect(c, Vector2(k, 0), Vector2(22.0 * f, 160.0), Color(1.0, 1.0, 1.0, f * 0.55))
		n.px_rect(c, Vector2(k, 0), Vector2(8.0 * f, 160.0), Color(1.0, 1.0, 1.0, f * 0.95))

static func _jing_sha_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	c.draw_circle(Vector2.ZERO, 90.0 * f, Color(0.04, 0.08, 0.16, 0.65 * f))

static func _jing_sha_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 30.0 + p * 95.0, Color(0.42, 0.48, 1.0, f), 5.0, 32)
	n.px_ring(c, Vector2.ZERO, 20.0 + p * 70.0, Color(1.0, 0.78, 0.25, f), 3.0, 28)
	for i in 16:
		var a := float(i) * (TAU / 16.0) + p * 0.8
		n.px_star(c, Vector2.from_angle(a) * (34.0 + p * 68.0), 8.0 * f, Color(0.45, 0.92, 1.0, f), Color.WHITE)

static func _jin_hua_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.65:
		var gp := p / 0.65
		for i in 14:
			var a := float(i) * (TAU / 14.0) + gp * 4.5
			var dist := lerpf(86.0, 6.0, gp)
			n.px_star(c, Vector2.from_angle(a) * dist, 7.0, Color(0.44, 0.92, 0.85, gp) if i % 2 == 0 else Color(1.0, 0.78, 0.25, gp), Color.WHITE)
	else:
		var bp := (p - 0.65) / 0.35; var bf := 1.0 - bp
		n.px_ring(c, Vector2.ZERO, 16.0 + bp * 96.0, Color(1.0, 0.86, 0.35, bf), 5.0)
		n.px_star(c, Vector2.ZERO, 40.0 + bp * 64.0, Color(0.44, 0.95, 0.9, bf), Color.WHITE)

static func _xuan_jiao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 22.0 + p * 48.0, Color(1.0, 0.82, 0.25, f), 4.0)
	for i in 12:
		var a := float(i) * (TAU / 12.0)
		c.draw_line(Vector2.ZERO, n.snap(Vector2.from_angle(a) * (26.0 + p * 54.0)), Color(1.0, 0.92, 0.55, f * 0.8), 3.0)

static func _shi_rou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_star(c, Vector2(0, -p * 16.0), 14.0 * f, Color(1.0, 0.82, 0.24, f), Color.WHITE)

static func _zhuan_chang_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var cols := 16; var rows := 10
	var tile := 24.0
	for gx in cols:
		for gy in rows:
			var thr := n.hrand(gx * 31 + gy * 17)
			if sin(p * PI) > thr:
				var pos := Vector2((float(gx) - cols * 0.5) * tile, (float(gy) - rows * 0.5) * tile)
				c.draw_rect(Rect2(pos, Vector2(tile, tile)), Color(0.03, 0.06, 0.12, 0.95))

static func _cheng_jiu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 28.0 + p * 34.0, Color(1.0, 0.82, 0.25, f), 4.0, 6)
	for i in 6:
		var a := float(i) * (TAU / 6.0) + p * 1.4
		n.px_star(c, Vector2.from_angle(a) * (32.0 + p * 22.0), 10.0 * f, Color(1.0, 0.88, 0.4, f), Color.WHITE)

static func _xue_tiao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	n.px_rect(c, Vector2.ZERO, Vector2(88.0, 14.0 * (0.6 + f * 0.6)), Color(1.0, 0.18, 0.24, f * 0.9))
	n.px_rect(c, Vector2.ZERO, Vector2(84.0, 4.0), Color(1.0, 0.9, 0.9, f))

# --- §5 状态光环（6 条全部 🔁无缝循环） ---
static func _zt_shi_hua_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	n.px_ring(c, Vector2.ZERO, 24.0, Color(0.65, 0.68, 0.72, 0.85 * env), 3.0, 8)
	for i in 4:
		var a := float(i) * (PI * 0.5) + 0.4
		var j := sin(p * TAU + float(i)) * 3.0
		c.draw_line(n.snap(Vector2.from_angle(a) * 14.0), n.snap(Vector2.from_angle(a) * (24.0 + j)), Color(0.9, 0.86, 0.88, env), 2.5)

static func _zt_feng_kuang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	n.px_ring(c, Vector2.ZERO, 22.0 + sin(p * TAU) * 4.0, Color(1.0, 0.2, 0.28, 0.9 * env), 3.0, 16)
	for i in 6:
		var a := p * TAU + float(i) * (TAU / 6.0)
		c.draw_line(n.snap(Vector2.from_angle(a) * 18.0), n.snap(Vector2.from_angle(a) * 30.0), Color(1.0, 0.45, 0.55, env), 2.5)

static func _zt_kong_ju_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 8:
		var a := p * TAU + float(i) * (TAU / 8.0)
		n.px_dot(c, Vector2.from_angle(a) * 24.0, 6.0, Color(0.18, 0.08, 0.28, 0.8 * env))

static func _zt_kong_ju_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	var pulse := 0.6 + 0.4 * sin(p * TAU)
	n.px_ring(c, Vector2.ZERO, 24.0, Color(0.65, 0.25, 0.95, pulse * env), 2.5, 16)

static func _zt_mei_huo_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 4:
		var u := fposmod(p + float(i) / 4.0, 1.0)
		var pos := Vector2(sin(u * TAU + float(i)) * 18.0, 14.0 - u * 34.0)
		var col := Color(1.0, 0.35, 0.68, sin(u * PI) * env)
		n.px_dot(c, pos + Vector2(-3, -2), 2.5, col)
		n.px_dot(c, pos + Vector2(3, -2), 2.5, col)
		n.px_dot(c, pos + Vector2(0, 2), 2.5, col)

static func _zt_dian_ma_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	var step_i := int(n.elapsed * 22.0)
	for i in 4:
		var a0 := float(i) * (PI * 0.5)
		var a1 := a0 + PI * 0.5
		n.px_bolt(c, Vector2.from_angle(a0) * 22.0, Vector2.from_angle(a1) * 22.0, 5.0, 2, Color(1.0, 0.86, 0.16, env), Color.WHITE, 2.5, step_i + i)

static func _zt_du_yun_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 6:
		var u := fposmod(p + float(i) / 6.0, 1.0)
		var ang := u * TAU + float(i)
		var pos := Vector2(cos(ang) * 20.0, 12.0 - u * 28.0)
		n.px_ring(c, pos, 4.5, Color(0.55, 0.92, 0.25, sin(u * PI) * env), 2.0, 8)
