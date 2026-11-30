extends RefCounted
class_name VfxP1SpeciesB12

## §5 P1 鱼种主动特效下篇（金枪鱼 3 + 灯笼鱼 3 + 鲸鲨 3 + 钻光鱼 3 = 12 条）

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# 金枪鱼 (3)
		"liu_xing_yue":
			node.setup(id, 0.9, false, 1.6, func(_c): pass, func(c): _liu_xing_a(node, c))
		"shen_ju_chong_feng":
			node.setup(id, 0.85, false, 1.6, func(_c): pass, func(c): _shen_ju_a(node, c))
		"qian_yan_qi_she":
			node.setup(id, 1.0, false, 1.7, func(_c): pass, func(c): _qian_yan_a(node, c))
		# 灯笼鱼 (3)
		"gui_huo_yin_lu":
			node.setup(id, 1.8, true, 1.3, func(_c): pass, func(c): _gui_huo_a(node, c))
		"xing_chen_yin_xing":
			node.setup(id, 1.5, true, 1.3, func(c): _xing_chen_n(node, c), func(c): _xing_chen_a(node, c))
		"lin_guang_bao_shan":
			node.setup(id, 0.55, false, 1.6, func(_c): pass, func(c): _lin_guang_a(node, c))
		# 鲸鲨 (3)
		"kun_tun_tian_di":
			node.setup(id, 1.3, false, 2.0, func(c): _kun_tun_n(node, c), func(c): _kun_tun_a(node, c))
		"shen_yuan_xuan_wo":
			node.setup(id, 2.0, true, 2.0, func(c): _shen_yuan_xw_n(node, c), func(c): _shen_yuan_xw_a(node, c))
		"tun_xing":
			node.setup(id, 1.4, false, 2.0, func(c): _tun_xing_n(node, c), func(c): _tun_xing_a(node, c))
		# 钻光鱼 (3)
		"ying_ju_cheng_long":
			node.setup(id, 6.0, false, 1.6, func(c): _ying_ju_n(node, c), func(c): _ying_ju_a(node, c))
		"zu_zhou_bao_zi":
			node.setup(id, 1.2, false, 1.5, func(c): _zu_zhou_n(node, c), func(c): _zu_zhou_a(node, c))
		"deng_li_zi_qi_she":
			node.setup(id, 0.9, false, 1.8, func(_c): pass, func(c): _deng_li_zi_a(node, c))
		_:
			return false
	return true

# --- 金枪鱼系 ---
static func _liu_xing_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 金白流星弧线跃起 + 拖尾星尘
	var pts := PackedVector2Array()
	for s in 14:
		var u := clampf(p - float(s) * 0.04, 0.0, 1.0)
		var x := lerpf(-60.0, 110.0, u)
		var y := -sin(u * PI) * 58.0
		pts.append(n.snap(Vector2(x, y)))
	c.draw_polyline(pts, Color(1.0, 0.78, 0.25, fade), 6.0)
	c.draw_polyline(pts, Color.WHITE, 2.5)
	n.px_star(c, pts[0], 24.0 * fade, Color(1.0, 0.78, 0.25, fade), Color.WHITE)

static func _shen_ju_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 雷青+金白冲锋破障巨弧（左中朝右）
	var x := lerpf(16.0, 96.0, p)
	c.draw_arc(n.snap(Vector2(x, 0)), 44.0, -PI * 0.52, PI * 0.52, 16, Color(0.29, 0.85, 0.98, fade), 7.0)
	c.draw_arc(n.snap(Vector2(x + 4.0, 0)), 44.0, -PI * 0.45, PI * 0.45, 16, Color(1.0, 0.86, 0.35, fade), 3.0)
	for i in 5:
		var ly := -32.0 + float(i) * 16.0
		n.px_rect(c, Vector2(x - 42.0, ly), Vector2(46.0, 3.0), Color(1.0, 0.9, 0.55, fade * 0.85))

static func _qian_yan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 扇形 7 道青金雷眼激光齐射向右（批次 3，2026-11-30：5→7 道、射线/星芒加大，特效太小看不见）
	var len_x := minf(1.0, p / 0.3) * 260.0
	for k in [-3, -2, -1, 0, 1, 2, 3]:
		var ang := float(k) * 0.13
		var end_pt := Vector2.from_angle(ang) * len_x
		c.draw_line(Vector2.ZERO, n.snap(end_pt), Color(0.29, 0.85, 0.98, fade * 0.9), 6.5)
		c.draw_line(Vector2.ZERO, n.snap(end_pt), Color(1.0, 0.92, 0.65, fade), 3.0)
		n.px_star(c, end_pt, 14.0 * fade, Color(1.0, 0.78, 0.25, fade), Color.WHITE)

# --- 灯笼鱼系 ---
static func _gui_huo_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：5 团幽绿青鬼火环绕漂浮
	for i in 5:
		var ang := p * TAU + float(i) * (TAU / 5.0)
		var pos := Vector2(cos(ang) * 44.0, sin(ang) * 28.0 + sin(p * TAU * 2.0 + float(i)) * 5.0)
		n.px_dot(c, pos, 7.0, Color(0.37, 0.88, 0.66, 0.85 * env))
		n.px_dot(c, pos + Vector2(0, -5.0), 4.0, Color(0.45, 0.95, 1.0, 0.7 * env))
		n.px_dot(c, pos, 3.0, Color(1.0, 1.0, 1.0, env))

static func _xing_chen_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	c.draw_circle(Vector2.ZERO, 38.0, Color(0.06, 0.1, 0.22, 0.45 * env))

static func _xing_chen_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：星蓝星尘闪烁隐身光幕（#6A7BFF）
	n.px_ring(c, Vector2.ZERO, 40.0, Color(0.42, 0.48, 1.0, (0.55 + sin(p * TAU) * 0.3) * env), 2.5, 24)
	for i in 12:
		var ang := p * TAU * 0.5 + n.hrand(i) * TAU
		var rad := 14.0 + n.hrand(i + 20) * 32.0
		var tw := absf(sin(p * TAU * 2.0 + float(i)))
		n.px_star(c, Vector2.from_angle(ang) * rad, 6.0 * tw * env, Color(0.42, 0.48, 1.0, tw * env), Color.WHITE)

static func _lin_guang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := 1.0 - p
	# 极速磷光致盲爆闪（白 + 荧光青绿）
	n.px_ring(c, Vector2.ZERO, 16.0 + p * 82.0, Color(0.44, 0.95, 0.82, fade), 5.0)
	n.px_star(c, Vector2.ZERO, 32.0 + p * 64.0, Color(0.44, 0.95, 0.82, fade), Color.WHITE)
	for i in 8:
		var ang := float(i) * (TAU / 8.0) + 0.39
		c.draw_line(Vector2.ZERO, n.snap(Vector2.from_angle(ang) * (24.0 + p * 74.0)), Color(0.9, 1.0, 0.95, fade), 3.0)

# --- 鲸鲨系 ---
static func _kun_tun_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 巨型深渊吞噬黑蓝空洞（朝右大口吸力扇区）
	c.draw_circle(Vector2(28.0, 0), 34.0 * fade, Color(0.04, 0.07, 0.14, 0.88 * fade))

static func _kun_tun_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 鲲吞天地：金色神纹吸力漏斗 + 20 颗被急速吸入的流光颗粒
	c.draw_arc(Vector2(28.0, 0), 42.0 * fade, -PI * 0.6, PI * 0.6, 16, Color(1.0, 0.74, 0.24, fade), 4.0)
	for i in 18:
		var u := fposmod(1.0 - p * 1.4 + float(i) / 18.0, 1.0)
		var ang := (n.hrand(i) - 0.5) * 1.35
		var pos := Vector2(28.0, 0) + Vector2.from_angle(ang) * (u * 135.0)
		var col := Color(0.42, 0.48, 1.0, sin(u * PI) * fade) if i % 2 == 0 else Color(1.0, 0.78, 0.28, sin(u * PI) * fade)
		n.px_rect(c, pos, Vector2(10.0 * u + 3.0, 3.0), col)

static func _shen_yuan_xw_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	c.draw_circle(Vector2.ZERO, 52.0, Color(0.04, 0.06, 0.14, 0.72 * env))

static func _shen_yuan_xw_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 🔁循环：紫蓝深渊巨型黑洞旋臂
	for arm in 5:
		var pts := PackedVector2Array()
		var base_ang := p * TAU + float(arm) * (TAU / 5.0)
		for s in 16:
			var u := float(s) / 15.0
			var rad := lerpf(12.0, 86.0, u)
			pts.append(n.snap(Vector2.from_angle(base_ang + u * 3.1) * rad))
		c.draw_polyline(pts, Color(0.42, 0.48, 1.0, 0.85 * env) if arm % 2 == 0 else Color(0.71, 0.36, 1.0, 0.85 * env), 4.5)

static func _tun_xing_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	c.draw_circle(Vector2.ZERO, 28.0 + sin(p * PI) * 24.0, Color(0.03, 0.04, 0.1, 0.92 * fade))

static func _tun_xing_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 吞星：四周金紫星辰坍缩吸入中心奇点 + 紫金事件视界环
	n.px_ring(c, Vector2.ZERO, 28.0 + sin(p * PI) * 24.0, Color(0.71, 0.36, 1.0, fade), 4.0, 28)
	n.px_ring(c, Vector2.ZERO, 24.0 + sin(p * PI) * 20.0, Color(1.0, 0.78, 0.28, fade), 2.5, 28)
	for i in 16:
		var u := maxf(0.0, 1.0 - p * 1.15 + n.hrand(i) * 0.25)
		var ang := float(i) * (TAU / 16.0) + p * 3.2
		n.px_star(c, Vector2.from_angle(ang) * (u * 96.0), 7.0 * fade, Color(1.0, 0.82, 0.35, fade) if i % 2 == 0 else Color(0.42, 0.48, 1.0, fade), Color.WHITE)

# --- 钻光鱼系 ---
static func _ying_ju_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := minf(1.0, p / 0.08) * minf(1.0, (1.0 - p) / 0.1) * n.stop_fade
	# 5个分身环绕轨道的幽青龙影底环
	n.px_ring(c, Vector2.ZERO, 48.0, Color(0.08, 0.28, 0.32, 0.45 * env), 4.0, 28, 0.72)

static func _ying_ju_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := minf(1.0, p / 0.08) * minf(1.0, (1.0 - p) / 0.1) * n.stop_fade
	# 贴合实机机制：5个金青荧光分身环绕6s，每0.5s轮流扑咬并迸发电麻黄弧
	var bite_cycle := fposmod(n.elapsed, 0.5) / 0.5
	var bite_idx := int(floor(n.elapsed / 0.5)) % 5
	var clone_pos: Array[Vector2] = []
	for i in 5:
		var base_ang := n.elapsed * 2.8 + float(i) * (TAU / 5.0)
		var lunge := 0.0
		if i == bite_idx and bite_cycle < 0.36:
			lunge = sin((bite_cycle / 0.36) * PI) * 26.0
		var rx := cos(base_ang) * (48.0 + lunge)
		var ry := sin(base_ang) * (34.0 + lunge * 0.75)
		var pos := Vector2(rx, ry)
		clone_pos.append(pos)
		# 每个分身的青金荧光拖尾
		var tail := PackedVector2Array()
		for s in 6:
			var ta := base_ang - float(s) * 0.18
			tail.append(n.snap(Vector2(cos(ta) * 48.0, sin(ta) * 34.0)))
		c.draw_polyline(tail, Color(0.44, 0.92, 0.78, 0.8 * env), 4.0)
		c.draw_polyline(tail, Color(1.0, 0.85, 0.32, 0.9 * env), 2.0)
		# 分身核心光球（金边白心）
		n.px_dot(c, pos, 7.5 if lunge > 2.0 else 5.5, Color(1.0, 0.78, 0.24, env))
		n.px_dot(c, pos, 3.5, Color(1.0, 1.0, 0.92, env))
		# 每0.5s触发啃咬金牙闪 + 电麻黄电弧！
		if lunge > 6.0:
			var bf := 1.0 - (bite_cycle / 0.36)
			var dir := pos.normalized()
			var perp := dir.orthogonal()
			var jaw_tip := pos + dir * 16.0
			c.draw_line(n.snap(pos + perp * 9.0), n.snap(jaw_tip), Color(1.0, 0.92, 0.45, bf * env), 3.0)
			c.draw_line(n.snap(pos - perp * 9.0), n.snap(jaw_tip), Color(1.0, 0.92, 0.45, bf * env), 3.0)
			n.px_bolt(c, pos, jaw_tip + dir * 12.0, 7.0, 3, Color(1.0, 0.9, 0.2, bf * env), Color.WHITE, 3.0, int(n.elapsed * 24.0) + i)
	# 5分身之间以龙纹青金光丝相连，形成“萤聚成龙”盘龙阵
	for i in 5:
		c.draw_line(n.snap(clone_pos[i]), n.snap(clone_pos[(i + 1) % 5]), Color(0.44, 0.89, 0.82, 0.42 * env), 2.0)

static func _zu_zhou_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	for i in 14:
		var ang := float(i) * (TAU / 14.0) + p * 0.8
		var pos := Vector2.from_angle(ang) * (14.0 + p * 54.0)
		n.px_dot(c, pos, 6.0, Color(0.58, 0.24, 0.82, fade * 0.72))

static func _zu_zhou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	n.px_ring(c, Vector2.ZERO, 18.0 + p * 52.0, Color(0.71, 0.36, 1.0, fade), 3.0)
	for i in 10:
		var ang := float(i) * (TAU / 10.0) - p * 1.4
		n.px_dot(c, Vector2.from_angle(ang) * (12.0 + p * 58.0), 3.5, Color(0.72, 0.94, 0.35, fade))

static func _deng_li_zi_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 等离子齐射：三道紫青高能等离子光束 + 球状弹头向右齐射
	for k in [-22.0, 0.0, 22.0]:
		var head_x := lerpf(16.0, 175.0, minf(1.0, p / 0.55))
		c.draw_line(Vector2(0, k), n.snap(Vector2(head_x, k)), Color(0.71, 0.36, 1.0, fade * 0.85), 6.0)
		c.draw_line(Vector2(0, k), n.snap(Vector2(head_x, k)), Color(0.44, 0.95, 0.92, fade), 3.0)
		n.px_dot(c, Vector2(head_x, k), 7.0 * fade, Color(0.44, 0.95, 0.92, fade))
		n.px_dot(c, Vector2(head_x, k), 3.5 * fade, Color.WHITE)
