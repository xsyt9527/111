extends RefCounted
class_name VfxP1Generic8

## §5 P1 通用主动特效（8 条）完整程序化像素实现

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"chang_mao_chuan_ci":
			node.setup(id, 0.7, false, 1.5, func(_c): pass, func(c): _chang_mao_a(node, c))
		"fang_dian_ma_bi":
			node.setup(id, 0.9, false, 1.3, func(_c): pass, func(c): _fang_dian_a(node, c))
		"ji_su_tu_jin":
			node.setup(id, 0.6, false, 1.4, func(c): _ji_su_n(node, c), func(c): _ji_su_a(node, c))
		"ruo_dian_dong_cha":
			node.setup(id, 1.1, false, 1.2, func(_c): pass, func(c): _ruo_dian_a(node, c))
		"xuan_wo":
			node.setup(id, 1.5, true, 1.6, func(c): _xuan_wo_n(node, c), func(c): _xuan_wo_a(node, c))
		"ni_liu_shan_bi":
			node.setup(id, 0.6, false, 1.2, func(c): _ni_liu_n(node, c), func(c): _ni_liu_a(node, c))
		"ying_ke_hu_ti":
			node.setup(id, 1.4, true, 1.2, func(c): _ying_ke_n(node, c), func(c): _ying_ke_a(node, c))
		"you_er_qi_pao":
			node.setup(id, 1.8, true, 1.1, func(c): _you_er_n(node, c), func(c): _you_er_a(node, c))
		_:
			return false
	return true

# 1. 长矛穿刺（左中朝右；银蓝高速穿刺枪芒 + 锥形破风环 + 尖端金白闪）
static func _chang_mao_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var thrust := minf(1.0, p / 0.25)
	var fade := 1.0 - maxf(0.0, (p - 0.55) / 0.45)
	var tip_x := lerpf(24.0, 165.0, thrust)
	c.draw_colored_polygon(PackedVector2Array([
		n.snap(Vector2(0, -10.0 * fade)), n.snap(Vector2(tip_x, 0)), n.snap(Vector2(0, 10.0 * fade))
	]), Color(0.45, 0.85, 1.0, fade * 0.85))
	c.draw_line(Vector2.ZERO, n.snap(Vector2(tip_x, 0)), Color(1.0, 1.0, 1.0, fade), 3.0)
	for i in 3:
		var rx := lerpf(28.0, tip_x * 0.72, float(i) / 2.0)
		n.px_ring(c, Vector2(rx, 0), (14.0 + float(i) * 7.0) * fade, Color(0.8, 0.96, 1.0, fade * 0.85), 2.5, 16, 0.35)
	n.px_star(c, Vector2(tip_x, 0), 22.0 * fade, Color(1.0, 0.85, 0.35, fade), Color.WHITE)

# 2. 放电麻痹（鱼身中心；金黄高压电球 + 8 向锯齿分形闪电）
static func _fang_dian_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 20.0 + p * 54.0, Color(1.0, 0.86, 0.2, fade), 3.5)
	var step_i := int(n.elapsed * 22.0)
	for i in 8:
		var ang := float(i) * (TAU / 8.0) + n.elapsed * 1.5
		n.px_bolt(c, Vector2.from_angle(ang) * 12.0, Vector2.from_angle(ang) * (34.0 + p * 46.0), 10.0, 3, Color(1.0, 0.84, 0.18, fade), Color.WHITE, 4.0, step_i + i)

# 3. 极速突进（左中朝右；青白双翼气流箭 + 密集流线速度纹）
static func _ji_su_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 12:
		var u := fposmod(p * 2.0 + n.hrand(i), 1.0)
		n.px_dot(c, Vector2(lerpf(24.0, -90.0, u), (n.hrand(i + 20) - 0.5) * 44.0), 2.5, Color(0.45, 0.92, 1.0, (1.0 - u) * fade))

static func _ji_su_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for k in 3:
		var ox := 38.0 - float(k) * 20.0
		var w := 22.0 + float(k) * 6.0
		var pts := PackedVector2Array([Vector2(ox - 18.0, -w), Vector2(ox + 16.0, 0), Vector2(ox - 18.0, w)])
		c.draw_polyline(pts, Color(0.35, 0.9, 1.0, fade * (1.0 - float(k) * 0.22)), 4.5)
		c.draw_polyline(pts, Color.WHITE, 2.0)
	for i in 6:
		var ly := -30.0 + float(i) * 12.0
		var lx := -fposmod(n.elapsed * 260.0 + float(i) * 23.0, 86.0) + 12.0
		n.px_rect(c, Vector2(lx, ly), Vector2(34.0, 2.5), Color(0.85, 1.0, 1.0, fade * 0.8))

# 4. 弱点洞察（中心；金青扫描瞳环收缩 + 十字准星红金弱点锁定）
static func _ruo_dian_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	var r := lerpf(58.0, 24.0, minf(1.0, p / 0.45))
	n.px_ring(c, Vector2.ZERO, r, Color(0.29, 0.85, 0.92, fade), 3.0)
	n.px_ring(c, Vector2.ZERO, r * 0.72, Color(1.0, 0.75, 0.22, fade), 2.5, 16)
	for i in 4:
		var ang := float(i) * (PI * 0.5) + p * 0.8
		c.draw_line(n.snap(Vector2.from_angle(ang) * (r * 0.5)), n.snap(Vector2.from_angle(ang) * (r + 12.0)), Color(1.0, 0.35, 0.25, fade), 3.0)
	n.px_star(c, Vector2.ZERO, 16.0 * fade, Color(1.0, 0.32, 0.22, fade), Color(1.0, 0.95, 0.65, fade))

# 5. 漩涡（🔁循环；中心深蓝吸力漩涡 + 螺旋白青水带 + 卷入气泡）
static func _xuan_wo_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	c.draw_circle(Vector2.ZERO, 34.0, Color(0.05, 0.14, 0.28, 0.55 * env))

static func _xuan_wo_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	for arm in 4:
		var pts := PackedVector2Array()
		var base_ang := p * TAU + float(arm) * (PI * 0.5)
		for s in 14:
			var u := float(s) / 13.0
			var rad := lerpf(8.0, 68.0, u)
			var ang := base_ang + u * 2.8
			pts.append(n.snap(Vector2.from_angle(ang) * rad))
		c.draw_polyline(pts, Color(0.29, 0.85, 0.95, 0.85 * env), 4.0)
		c.draw_polyline(pts, Color(0.9, 1.0, 1.0, 0.7 * env), 1.8)
	for i in 10:
		var u := fposmod(1.0 - p + float(i) / 10.0, 1.0)
		var ang := u * TAU * 1.5 + float(i)
		n.px_dot(c, Vector2.from_angle(ang) * (u * 66.0), 3.0, Color(0.75, 0.98, 1.0, sin(u * PI) * env))

# 6. 逆流闪避（中心；反向水幕弧线 + 虚化泡影闪撤残影）
static func _ni_liu_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	for i in 12:
		var ang := n.hrand(i) * TAU
		n.px_dot(c, Vector2.from_angle(ang) * (10.0 + p * 44.0), 3.5 * fade, Color(0.35, 0.78, 0.95, fade * 0.85))

static func _ni_liu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	for k in 3:
		var ox := -float(k) * 18.0 * p
		c.draw_arc(n.snap(Vector2(ox, 0)), 26.0 + float(k) * 6.0, -PI * 0.65, PI * 0.65, 14, Color(0.55, 0.95, 1.0, fade * (1.0 - float(k) * 0.25)), 4.0)

# 7. 硬壳护体（🔁循环；青金厚重龟甲六边能量罩 + 表面流光扫过）
static func _ying_ke_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	n.px_ring(c, Vector2.ZERO, 42.0, Color(0.18, 0.36, 0.48, 0.7 * env), 6.0, 8)

static func _ying_ke_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var pulse := 0.72 + sin(p * TAU) * 0.28
	n.px_ring(c, Vector2.ZERO, 42.0, Color(0.44, 0.89, 0.82, pulse * env), 3.0, 8)
	n.px_ring(c, Vector2.ZERO, 34.0, Color(1.0, 0.78, 0.32, 0.65 * pulse * env), 2.0, 8)
	var shine_ang := p * TAU
	n.px_star(c, Vector2.from_angle(shine_ang) * 42.0, 12.0 * env, Color(1.0, 0.92, 0.6, env), Color.WHITE)

# 8. 诱饵气泡（🔁循环；晃动高亮珠光诱饵大泡 + 粉青吸引力涟漪）
static func _you_er_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var bob := Vector2(sin(p * TAU) * 4.0, cos(p * TAU * 2.0) * 3.0)
	c.draw_circle(n.snap(bob), 20.0, Color(0.35, 0.85, 0.95, 0.35 * env))

static func _you_er_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var bob := Vector2(sin(p * TAU) * 4.0, cos(p * TAU * 2.0) * 3.0)
	n.px_ring(c, bob, 20.0, Color(0.65, 0.98, 1.0, 0.95 * env), 3.0, 20)
	n.px_rect(c, bob + Vector2(-7, -7), Vector2(6, 4), Color(1.0, 1.0, 1.0, 0.95 * env))
	# 周期向外扩散的诱惑粉青波纹
	var rp := fposmod(p * 2.0, 1.0)
	n.px_ring(c, bob, 20.0 + rp * 34.0, Color(1.0, 0.56, 0.78, (1.0 - rp) * 0.85 * env), 2.5, 20)
