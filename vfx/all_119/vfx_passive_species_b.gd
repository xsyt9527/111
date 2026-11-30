extends RefCounted
class_name VfxPassiveSpeciesB

## §4.6–§4.9 专属被动特效（大眼金枪鱼 3 + 灯笼鱼 3 + 鲸鲨 3 + 钻光鱼 3 = 12 条）

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# 4.6 大眼金枪鱼系
		"shun_feng_yi":
			node.setup(id, 1.6, true, 1.2, func(_c): pass, func(c): _shun_feng_a(node, c))
		"gu_zhi_zhong_jia":
			node.setup(id, 0.9, false, 0.85, func(c): _gu_zhi_n(node, c), func(c): _gu_zhi_a(node, c))
		"lei_yan_suo_ding":
			node.setup(id, 0.9, false, 1.8, func(_c): pass, func(c): _lei_yan_a(node, c))
		# 4.7 灯笼鱼系
		"you_ming_ti":
			node.setup(id, 3.0, true, 1.3, func(c): _you_ming_n(node, c), func(c): _you_ming_a(node, c))
		"xing_zuo_yu_hui":
			node.setup(id, 1.0, true, 1.2, func(_c): pass, func(c): _xing_zuo_a(node, c))
		"bao_lie_ti_zhi":
			node.setup(id, 0.5, false, 1.2, func(_c): pass, func(c): _bao_lie_a(node, c))
		# 4.8 鲸鲨系
		"xian_shan_zhi_bei":
			node.setup(id, 3.0, true, 1.4, func(c): _xian_shan_n(node, c), func(c): _xian_shan_a(node, c))
		"shen_yuan_zhuang_jia":
			node.setup(id, 0.9, false, 1.3, func(c): _shen_yuan_n(node, c), func(c): _shen_yuan_a(node, c))
		"xing_yu_ling_yu":
			node.setup(id, 4.0, true, 2.0, func(c): _xing_yu_n(node, c), func(c): _xing_yu_a(node, c))
		# 4.9 钻光鱼系
		"ju_qun":
			node.setup(id, 2.0, true, 1.2, func(_c): pass, func(c): _ju_qun_a(node, c))
		"xing_chuan_bo_san":
			node.setup(id, 1.2, false, 1.5, func(c): _xing_chuan_n(node, c), func(c): _xing_chuan_a(node, c))
		"ji_guang_gui_ji":
			node.setup(id, 1.2, false, 2.2, func(_c): pass, func(c): _ji_guang_a(node, c))
		_:
			return false
	return true

# --- 4.6 大眼金枪鱼系 ---
static func _shun_feng_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：冰白尾鳍翼 + 青绿勾边风线向右拉长 + 速度环
	var glow := 0.75 + sin(p * TAU) * 0.25
	c.draw_arc(Vector2(-24, 0), 26.0, -PI * 0.45, PI * 0.45, 12, Color(0.96, 1.0, 1.0, glow * env), 5.0)
	c.draw_arc(Vector2(-24, 0), 26.0, -PI * 0.45, PI * 0.45, 12, Color(0.44, 0.89, 0.82, glow * env), 2.5)
	for k in [-1, 1]:
		var u := fposmod(p + (0.0 if k < 0 else 0.5), 1.0)
		var lx := lerpf(-18.0, 56.0, u)
		n.px_rect(c, Vector2(lx, float(k) * 14.0), Vector2(30.0, 3.0), Color(0.96, 1.0, 1.0, sin(u * PI) * env))
		n.px_rect(c, Vector2(lx, float(k) * 14.0 + 3.0), Vector2(26.0, 2.0), Color(0.44, 0.89, 0.82, sin(u * PI) * env))
	n.px_ring(c, Vector2(8.0, 0), 18.0 + sin(p * TAU) * 6.0, Color(0.44, 0.89, 0.82, 0.65 * env), 2.0, 20, 0.35)

static func _gu_zhi_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 奶油白骨质重甲弧盾（#F3E7C9）
	for i in 3:
		var r := 24.0 + float(i) * 8.0
		c.draw_arc(Vector2.ZERO, r, -PI * 0.42, PI * 0.42, 12, Color(0.95, 0.91, 0.79, fade * 0.92), 5.0)

static func _gu_zhi_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	n.px_ring(c, Vector2.ZERO, 20.0 + p * 36.0, Color(0.44, 0.89, 0.82, fade), 2.5)
	for i in 10:
		var ang := (n.hrand(i) - 0.5) * 1.8
		n.px_dot(c, Vector2.from_angle(ang) * (24.0 + p * 44.0), 3.0, Color(0.44, 0.89, 0.82, fade))

static func _lei_yan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 左侧雷眼亮起（#4AD8D0）+ 雷电准星线射向右侧目标 + 金色锁定火花（#FFB43C）
	n.px_ring(c, Vector2.ZERO, 14.0, Color(0.29, 0.85, 0.82, fade), 3.0)
	n.px_rect(c, Vector2.ZERO, Vector2(4.0, 12.0), Color(1.0, 1.0, 1.0, fade))
	var beam_len := minf(1.0, p / 0.3) * 165.0
	if beam_len > 10.0:
		n.px_bolt(c, Vector2(14.0, 0), Vector2(beam_len, 0), 8.0, 4, Color(0.29, 0.85, 0.82, fade), Color.WHITE, 3.5, int(n.elapsed * 20.0))
	if p > 0.3:
		var lp := clampf((p - 0.3) / 0.4, 0.0, 1.0)
		var ret_r := lerpf(28.0, 14.0, lp)
		n.px_ring(c, Vector2(165.0, 0), ret_r, Color(1.0, 0.71, 0.24, fade), 3.0, 16)
		n.px_star(c, Vector2(165.0, 0), 18.0 * fade, Color(1.0, 0.71, 0.24, fade), Color.WHITE)

# --- 4.7 灯笼鱼系 ---
static func _you_ming_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：深蓝暗雾（#16243A）周期呼吸聚散
	var thick := 0.5 + sin(p * TAU) * 0.35
	for i in 14:
		var ang := p * TAU + float(i) * (TAU / 14.0)
		var pos := Vector2(cos(ang) * (26.0 + sin(ang * 2.0) * 8.0), sin(ang) * 18.0)
		n.px_dot(c, pos, 11.0 * thick, Color(0.09, 0.14, 0.23, 0.65 * thick * env))

static func _you_ming_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var pulse := 0.65 + sin(p * TAU) * 0.35
	# 两点幽绿微光眼（#5FE0A8）
	n.px_dot(c, Vector2(-8, -2), 3.5, Color(0.37, 0.88, 0.66, pulse * env))
	n.px_dot(c, Vector2(8, -2), 3.5, Color(0.37, 0.88, 0.66, pulse * env))

static func _xing_zuo_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：星蓝星座连线（#6A7BFF）+ 金色护盾轮廓（#FFB43C）+ 白色星芒
	var pts := PackedVector2Array()
	for i in 6:
		var ang := p * TAU * 0.5 + float(i) * (TAU / 6.0)
		pts.append(n.snap(Vector2.from_angle(ang) * 38.0))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(0.42, 0.48, 1.0, 0.8 * env), 2.5)
	n.px_ring(c, Vector2.ZERO, 44.0, Color(1.0, 0.71, 0.24, (0.65 + sin(p * TAU) * 0.3) * env), 3.0, 24)
	for i in 6:
		n.px_star(c, pts[i], (6.0 + sin(p * TAU + float(i)) * 3.0) * env, Color(0.42, 0.48, 1.0, env), Color.WHITE)

static func _bao_lie_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	# 爆裂白青闪 + 致盲金色星芒峰值
	n.px_star(c, Vector2.ZERO, 24.0 + p * 52.0, Color(0.44, 0.89, 0.82, fade), Color.WHITE)
	n.px_star(c, Vector2.ZERO, 16.0 + p * 34.0, Color(1.0, 0.71, 0.24, fade), Color.WHITE)
	n.px_ring(c, Vector2.ZERO, 12.0 + p * 68.0, Color(1.0, 1.0, 1.0, fade), 4.0)
	for i in 12:
		var ang := float(i) * (TAU / 12.0) + 0.25
		n.px_dot(c, Vector2.from_angle(ang) * (18.0 + p * 66.0), 3.0, Color(0.44, 0.89, 0.82, fade))

# --- 4.8 鲸鲨系 ---
static func _xian_shan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	# 🔁循环：墨蓝山影剪影（#101A26）
	var mtn := PackedVector2Array([
		Vector2(-52, 8), Vector2(-28, -22), Vector2(-10, -10),
		Vector2(6, -34), Vector2(26, -12), Vector2(40, -24), Vector2(54, 8)
	])
	c.draw_colored_polygon(mtn, Color(0.06, 0.1, 0.15, 0.72 * env))

static func _xian_shan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	var pulse := 0.6 + sin(p * TAU) * 0.4
	var ridge := PackedVector2Array([
		Vector2(-52, 8), Vector2(-28, -22), Vector2(-10, -10),
		Vector2(6, -34), Vector2(26, -12), Vector2(40, -24), Vector2(54, 8)
	])
	c.draw_polyline(ridge, Color(1.0, 0.71, 0.24, pulse * env), 3.0)
	n.px_ring(c, Vector2(0, -12), 26.0 + p * 36.0, Color(1.0, 0.71, 0.24, (1.0 - p) * 0.7 * env), 2.5, 24, 0.55)

static func _shen_yuan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 28.0 + p * 38.0, Color(0.06, 0.1, 0.15, fade * 0.88), 7.0)

static func _shen_yuan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 28.0 + p * 38.0, Color(0.42, 0.48, 1.0, fade), 3.0)
	n.px_ring(c, Vector2.ZERO, 18.0 + p * 28.0, Color(0.71, 0.36, 1.0, fade * 0.8), 2.0, 8)

static func _xing_yu_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	# 🔁循环：暗蓝星域暗场（#101A26）
	c.draw_circle(Vector2.ZERO, 86.0, Color(0.06, 0.1, 0.15, 0.55 * env))

static func _xing_yu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	n.px_ring(c, Vector2.ZERO, 86.0, Color(0.42, 0.48, 1.0, 0.85 * env), 3.0, 32)
	n.px_ring(c, Vector2.ZERO, 54.0, Color(0.71, 0.36, 1.0, 0.65 * env), 2.0, 28)
	for i in 18:
		var ang := p * TAU * 0.35 + n.hrand(i) * TAU
		var rad := 18.0 + n.hrand(i + 20) * 62.0
		var tw := 0.4 + 0.6 * absf(sin(p * TAU * 2.0 + float(i)))
		var col := Color(0.42, 0.48, 1.0, tw * env) if i % 2 == 0 else Color(0.71, 0.36, 1.0, tw * env)
		n.px_star(c, Vector2.from_angle(ang) * rad, 5.0 * tw, col, Color.WHITE)

# --- 4.9 钻光鱼系 ---
static func _ju_qun_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：5 颗金色光点（#FFB43C）+ 青绿共鸣连线（#6FE3D0）
	var pts := PackedVector2Array()
	for i in 5:
		var ang := p * TAU + float(i) * (TAU / 5.0)
		pts.append(n.snap(Vector2.from_angle(ang) * (34.0 + sin(p * TAU + float(i)) * 6.0)))
	for i in 5:
		c.draw_line(pts[i], pts[(i + 1) % 5], Color(0.44, 0.89, 0.82, 0.75 * env), 2.5)
		n.px_star(c, pts[i], 8.0 * env, Color(1.0, 0.71, 0.24, env), Color.WHITE)

static func _xing_chuan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 毒绿孢子云扩散（#B7F05A）
	for i in 16:
		var ang := float(i) * (TAU / 16.0)
		var pos := Vector2.from_angle(ang) * (10.0 + p * 54.0) + Vector2(0, p * 12.0)
		n.px_dot(c, pos, 6.0 + sin(p * PI) * 5.0, Color(0.72, 0.94, 0.35, fade * 0.65))

static func _xing_chuan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_dot(c, Vector2.ZERO, 10.0 * fade, Color(0.71, 0.36, 1.0, fade))
	n.px_ring(c, Vector2.ZERO, 18.0 + p * 52.0, Color(0.42, 0.48, 1.0, fade), 3.0)
	for i in 8:
		var ang := float(i) * (TAU / 8.0) + p * 1.5
		n.px_star(c, Vector2.from_angle(ang) * (16.0 + p * 44.0), 6.0 * fade, Color(0.42, 0.48, 1.0, fade), Color.WHITE)

static func _ji_guang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 左中朝右：青绿（#6FE3D0）+ 紫边（#B45CFF）流动极光带 + 白色星点
	var len_x := minf(1.0, p / 0.35) * 190.0
	var pts_top := PackedVector2Array()
	var pts_mid := PackedVector2Array()
	var pts_bot := PackedVector2Array()
	for s in 19:
		var u := float(s) / 18.0
		var x := u * len_x
		var wave := sin(u * 8.0 - n.elapsed * 9.0) * 12.0
		pts_top.append(n.snap(Vector2(x, wave - 9.0)))
		pts_mid.append(n.snap(Vector2(x, wave)))
		pts_bot.append(n.snap(Vector2(x, wave + 9.0)))
	c.draw_polyline(pts_top, Color(0.71, 0.36, 1.0, fade * 0.85), 4.0)
	c.draw_polyline(pts_mid, Color(0.44, 0.89, 0.82, fade * 0.95), 7.0)
	c.draw_polyline(pts_bot, Color(0.71, 0.36, 1.0, fade * 0.85), 4.0)
	for i in 10:
		var sx := n.hrand(i) * len_x
		var sy := sin((sx / 190.0) * 8.0 - n.elapsed * 9.0) * 12.0 + (n.hrand(i + 20) - 0.5) * 16.0
		n.px_star(c, Vector2(sx, sy), 5.0 * fade, Color.WHITE)
