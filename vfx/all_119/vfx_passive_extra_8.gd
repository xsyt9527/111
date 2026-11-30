extends RefCounted
class_name VfxPassiveExtra8

## 《深海食纪》被动补全批（8 条通用被动专属特效，全 bd_ 前缀）
## §1 P0 有明确触发瞬间 (6): bd_bei_ci_zhi_jue, bd_fu_rou_you_er, bd_lie_shou_zhi_jue, bd_ruan_lin, bd_shi_fu_zhe, bd_da_wei_wang
## §2 P1 低频循环伴随 (2): bd_ling_min_wei_qi, bd_ji_e_nai_shou

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# === §1 P0 有明确触发瞬间 (6) ===
		"bd_bei_ci_zhi_jue":
			node.setup(id, 0.75, false, 1.05, func(_c): pass, func(c): _bei_ci_a(node, c))
		"bd_fu_rou_you_er":
			node.setup(id, 1.05, false, 1.0, func(c): _fu_rou_n(node, c), func(c): _fu_rou_a(node, c))
		"bd_lie_shou_zhi_jue":
			node.setup(id, 0.95, false, 1.05, func(_c): pass, func(c): _lie_shou_a(node, c))
		"bd_ruan_lin":
			node.setup(id, 0.78, false, 1.0, func(c): _ruan_lin_n(node, c), func(c): _ruan_lin_a(node, c))
		"bd_shi_fu_zhe":
			node.setup(id, 0.85, false, 0.95, func(_c): pass, func(c): _shi_fu_a(node, c))
		"bd_da_wei_wang":
			node.setup(id, 1.0, false, 1.0, func(c): _da_wei_n(node, c), func(c): _da_wei_a(node, c))
		# === §2 P1 低频循环伴随 (2) ===
		"bd_ling_min_wei_qi":
			node.setup(id, 2.5, true, 1.0, func(_c): pass, func(c): _ling_min_a(node, c))
		"bd_ji_e_nai_shou":
			node.setup(id, 4.0, true, 1.05, func(c): _ji_e_n(node, c), func(_c): pass)
		_:
			return false
	return true

# 1. bd_bei_ci_zhi_jue（背刺直觉）：Additive 单次
# f1 白色刺青纹路 -> f2 尾到头斜向背刺箭头纹 -> f3 红金暴击星芒+斜切光带 -> f4 纹路碎成光点消散
static func _bei_ci_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f1 白色刺青菱纹在咬合点浮现
	if p < 0.55:
		var t1 := clampf(p / 0.22, 0.0, 1.0)
		var a1 := t1 * (1.0 - maxf(0.0, (p - 0.35) / 0.20))
		var r := lerpf(10.0, 26.0, t1)
		var dia := PackedVector2Array([
			n.snap(Vector2(-r * 1.4, 0.0)), n.snap(Vector2(0.0, -r * 0.7)),
			n.snap(Vector2(r * 1.4, 0.0)), n.snap(Vector2(0.0, r * 0.7)),
			n.snap(Vector2(-r * 1.4, 0.0))
		])
		c.draw_polyline(dia, Color(1.0, 0.98, 0.94, a1 * 0.95), 2.5)
		n.px_dot(c, Vector2.ZERO, 4.0, Color(1.0, 1.0, 1.0, a1))
	# f2 从尾到头的斜向背刺箭头纹亮起
	if p >= 0.18 and p < 0.78:
		var t2 := clampf((p - 0.18) / 0.28, 0.0, 1.0)
		var a2 := clampf(t2 * 1.5, 0.0, 1.0) * (1.0 - maxf(0.0, (p - 0.58) / 0.20))
		var tail_p := Vector2(-66.0, 24.0)
		var head_p := tail_p.lerp(Vector2(64.0, -22.0), t2)
		var dir := Vector2(64.0 + 66.0, -22.0 - 24.0).normalized()
		var perp := dir.orthogonal()
		c.draw_line(n.snap(tail_p), n.snap(head_p), Color(1.0, 0.42, 0.18, a2 * 0.95), 4.0)
		c.draw_line(n.snap(tail_p), n.snap(head_p), Color(1.0, 0.94, 0.72, a2), 2.0)
		# 双层箭头倒刺纹
		for k in 2:
			var tip := tail_p.lerp(head_p, 1.0 - float(k) * 0.28)
			c.draw_line(n.snap(tip), n.snap(tip - dir * 16.0 + perp * 11.0), Color(1.0, 0.82, 0.28, a2), 3.0)
			c.draw_line(n.snap(tip), n.snap(tip - dir * 16.0 - perp * 11.0), Color(1.0, 0.82, 0.28, a2), 3.0)
	# f3 红金暴击星芒峰值 + 伤害斜切光带
	if p >= 0.44 and p < 0.86:
		var t3 := (p - 0.44) / 0.42
		var peak := sin(t3 * PI)
		var slash_l := 74.0 * peak
		var dir := Vector2(0.94, -0.34)
		var perp := dir.orthogonal()
		var band := PackedVector2Array([
			n.snap(-dir * slash_l), n.snap(perp * (10.0 * peak)),
			n.snap(dir * slash_l), n.snap(-perp * (10.0 * peak))
		])
		c.draw_colored_polygon(band, Color(1.0, 0.22, 0.16, peak * 0.82))
		c.draw_line(n.snap(-dir * slash_l * 0.9), n.snap(dir * slash_l * 0.9), Color(1.0, 0.95, 0.65, peak), 3.5)
		n.px_star(c, Vector2.ZERO, 42.0 * peak, Color(1.0, 0.35, 0.15, peak), Color(1.0, 0.96, 0.75, peak))
		n.px_star(c, Vector2(18.0, -6.0), 22.0 * peak, Color(1.0, 0.85, 0.25, peak * 0.9), Color.WHITE)
		n.px_ring(c, Vector2.ZERO, 16.0 + t3 * 46.0, Color(1.0, 0.55, 0.18, peak * 0.75), 2.5, 20)
	# f4 纹路碎成红金与白色光点消散
	if p >= 0.68:
		var t4 := (p - 0.68) / 0.32
		var f4 := 1.0 - t4
		for i in 16:
			var ang := n.hrand(i) * TAU
			var dist := 12.0 + t4 * (36.0 + n.hrand(i + 20) * 38.0)
			var col := Color(1.0, 0.86, 0.35, f4) if i % 2 == 0 else Color(1.0, 0.34, 0.22, f4 * 0.95)
			n.px_dot(c, Vector2.from_angle(ang) * dist, 2.5 * f4 + 1.0, col)

# 2. bd_fu_rou_you_er（腐肉诱饵）：腐气 Normal + 光晕 Additive，单次
static func _fu_rou_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f1 咬合处冒出绿紫腐气小团 -> f2-f3 托起肉块 -> f4 腐气飘散
	var fade := clampf(p / 0.18, 0.0, 1.0) * (1.0 - maxf(0.0, (p - 0.68) / 0.32))
	for i in 12:
		var ang := (float(i) / 12.0) * TAU + p * 0.8
		var spread := lerpf(10.0, 56.0, clampf(p / 0.85, 0.0, 1.0)) * (0.65 + n.hrand(i) * 0.55)
		var lift := -p * (18.0 + n.hrand(i + 15) * 26.0)
		var pos := Vector2(cos(ang) * spread, sin(ang) * spread * 0.65 + lift)
		var col := Color(0.36, 0.14, 0.46, fade * 0.78) if i % 2 == 0 else Color(0.24, 0.62, 0.30, fade * 0.72)
		var rad := (6.5 + n.hrand(i + 30) * 4.5) * (1.0 - p * 0.35)
		n.px_dot(c, pos, rad, col)

static func _fu_rou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f2 腐气托起一块脉动发光肉块核心 -> f3 亮度峰值 + 引诱波纹 -> f4 沉暗定格
	if p >= 0.14:
		var t := (p - 0.14) / 0.86
		var pulse := 0.78 + sin(t * PI * 5.0) * 0.22
		var lift_y := lerpf(8.0, -10.0, minf(1.0, t * 1.6)) + maxf(0.0, t - 0.72) * 22.0
		var center := Vector2(0.0, lift_y)
		var core_a := clampf(t / 0.2, 0.0, 1.0) * lerpf(1.0, 0.25, maxf(0.0, (t - 0.68) / 0.32))
		# 发光诱饵光核
		c.draw_circle(n.snap(center), 16.0 * pulse, Color(0.55, 0.96, 0.42, core_a * 0.55))
		n.px_rect(c, center, Vector2(14.0, 10.0) * pulse, Color(0.96, 0.88, 0.42, core_a * 0.95))
		n.px_dot(c, center + Vector2(-2.0, -2.0), 3.0, Color(1.0, 1.0, 0.88, core_a))
		# f3 向外荡出引诱波纹（半径感）
		if p >= 0.40 and p < 0.92:
			var wp := (p - 0.40) / 0.52
			var wf := 1.0 - wp
			n.px_ring(c, center, 16.0 + wp * 62.0, Color(0.62, 1.0, 0.45, wf * 0.9), 3.0, 26)
			n.px_ring(c, center, 10.0 + wp * 44.0, Color(0.95, 0.55, 1.0, wf * 0.75), 2.0, 22)
			if wp < 0.6:
				n.px_star(c, center, 24.0 * sin((wp / 0.6) * PI), Color(0.75, 1.0, 0.52, wf), Color.WHITE)

# 3. bd_lie_shou_zhi_jue（猎手直觉）：Additive 单次
# f1 淡黄描边点阵 -> f2 猎物轮廓虚线+四角锁定框 -> f3 锁定框收缩咬合+黄色泛光峰值 -> f4 淡出留余晖
static func _lie_shou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var rx := 54.0
	var ry := 32.0
	# f1 淡黄描边点阵浮现
	if p < 0.72:
		var a1 := clampf(p / 0.22, 0.0, 1.0) * (1.0 - maxf(0.0, (p - 0.52) / 0.20))
		for i in 16:
			var ang := (float(i) / 16.0) * TAU
			var pt := Vector2(cos(ang) * rx, sin(ang) * ry)
			n.px_dot(c, pt, 2.5, Color(1.0, 0.92, 0.45, a1 * 0.9))
	# f2 轮廓虚线 + 四角锁定框出现并收缩咬合
	if p >= 0.20:
		var t2 := clampf((p - 0.20) / 0.30, 0.0, 1.0)
		var lock_t := clampf((p - 0.48) / 0.24, 0.0, 1.0)
		var fade_out := 1.0 - maxf(0.0, (p - 0.74) / 0.26)
		# 轮廓虚线（8 段短线）
		for i in 8:
			var a_s := (float(i) / 8.0) * TAU + p * 0.35
			var a_e := a_s + 0.42
			var p0 := Vector2(cos(a_s) * rx, sin(a_s) * ry)
			var p1 := Vector2(cos(a_e) * rx, sin(a_e) * ry)
			c.draw_line(n.snap(p0), n.snap(p1), Color(1.0, 0.88, 0.32, t2 * fade_out * 0.85), 2.5)
		# 四角锁定框收缩咬合
		var bx := lerpf(68.0, 48.0, lock_t)
		var by := lerpf(44.0, 29.0, lock_t)
		var arm := 15.0
		var bcol := Color(1.0, 0.94, 0.38, t2 * fade_out)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := Vector2(sx * bx, sy * by)
				c.draw_line(n.snap(corner), n.snap(corner + Vector2(-sx * arm, 0.0)), bcol, 3.5)
				c.draw_line(n.snap(corner), n.snap(corner + Vector2(0.0, -sy * arm)), bcol, 3.5)
				if p >= 0.50 and p < 0.82:
					n.px_dot(c, corner, 3.0, Color(1.0, 1.0, 0.85, fade_out))
	# f3 黄色泛光峰值
	if p >= 0.48 and p < 0.84:
		var t3 := (p - 0.48) / 0.36
		var peak := sin(t3 * PI)
		n.px_ring(c, Vector2.ZERO, 44.0, Color(1.0, 0.86, 0.22, peak * 0.72), 4.0, 24, 0.6)
		n.px_star(c, Vector2.ZERO, 22.0 * peak, Color(1.0, 0.92, 0.35, peak), Color.WHITE)
	# f4 框线淡出后的余晖
	if p >= 0.72:
		var f4 := 1.0 - (p - 0.72) / 0.28
		c.draw_circle(Vector2.ZERO, 34.0 * f4 + 8.0, Color(1.0, 0.88, 0.35, f4 * 0.28))

# 4. bd_ruan_lin（软鳞）：胶质主体 Normal + 波纹 Additive，单次
static func _ruan_lin_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f1 受击点鳞面凹陷色斑 -> f2-f3 胶质卸力形变 -> f4 胶质回弹合拢淡出
	var fade := clampf(p / 0.16, 0.0, 1.0) * (1.0 - maxf(0.0, (p - 0.70) / 0.30))
	var squash := sin(p * PI)
	var sx := lerpf(24.0, 52.0, squash)
	var sy := lerpf(22.0, 14.0, squash)
	# 柔粉/软青胶质缓冲团
	n.px_rect(c, Vector2.ZERO, Vector2(sx, sy), Color(0.42, 0.82, 0.80, fade * 0.52))
	n.px_rect(c, Vector2(-4.0, 0.0), Vector2(sx * 0.68, sy * 0.72), Color(0.94, 0.58, 0.76, fade * 0.56))
	# f1 凹陷鳞面压痕
	if p < 0.35:
		var a1 := 1.0 - p / 0.35
		n.px_ring(c, Vector2.ZERO, 12.0, Color(0.24, 0.45, 0.52, a1 * 0.85), 3.0, 12, 0.75)

static func _ruan_lin_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f2 柔粉/软青胶质波纹荡开 -> f3 波纹最宽+反光小星 -> f4 回弹淡出
	if p >= 0.16:
		var t := (p - 0.16) / 0.84
		var env := sin(t * PI)
		var r1 := lerpf(16.0, 70.0, sin(minf(1.0, t * 1.15) * PI * 0.65))
		var r2 := r1 * 0.72
		n.px_ring(c, Vector2.ZERO, r1, Color(0.55, 0.96, 0.92, env * 0.92), 3.5, 24, 0.68)
		n.px_ring(c, Vector2.ZERO, r2, Color(1.0, 0.68, 0.85, env * 0.88), 2.5, 20, 0.72)
		# f3 受击点反光小星
		if p >= 0.42 and p < 0.84:
			var sp := sin(((p - 0.42) / 0.42) * PI)
			n.px_star(c, Vector2(0.0, -2.0), 22.0 * sp, Color(0.75, 1.0, 0.98, sp), Color.WHITE)
			n.px_star(c, Vector2(22.0, -12.0), 12.0 * sp, Color(1.0, 0.76, 0.90, sp * 0.9), Color.WHITE)
			n.px_star(c, Vector2(-20.0, 10.0), 10.0 * sp, Color(0.62, 0.98, 0.94, sp * 0.85), Color.WHITE)

# 5. bd_shi_fu_zhe（食腐者）：Additive 单次
# f1 口部吸起绿色腐气螺旋 -> f2 收紧成经验粒流卷入口中 -> f3 绿金短闪光+小气泡 -> f4 气泡上浮消散
static func _shi_fu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f1-f2 绿色腐气螺旋向口部收紧卷入
	if p < 0.66:
		var t := p / 0.66
		var a := clampf(t / 0.2, 0.0, 1.0) * (1.0 - maxf(0.0, (t - 0.78) / 0.22))
		for arm in 2:
			var base_ang := float(arm) * PI
			for i in 12:
				var frac := float(i) / 11.0
				var rad := lerpf(64.0, 6.0, clampf(t * 0.85 + frac * 0.35, 0.0, 1.0))
				var ang := base_ang + frac * 3.6 + t * 5.2
				var pos := Vector2(cos(ang) * rad, sin(ang) * rad * 0.72)
				var col := Color(0.32, 0.96, 0.46, a * 0.92) if i % 3 != 0 else Color(0.95, 0.96, 0.42, a)
				n.px_dot(c, pos, 3.2 - frac * 1.2, col)
	# f3 口部绿金短闪光峰值
	if p >= 0.52 and p < 0.84:
		var sp := sin(((p - 0.52) / 0.32) * PI)
		c.draw_circle(Vector2.ZERO, 20.0 * sp, Color(0.45, 1.0, 0.48, sp * 0.6))
		n.px_star(c, Vector2.ZERO, 34.0 * sp, Color(0.95, 0.96, 0.42, sp), Color.WHITE)
		n.px_ring(c, Vector2.ZERO, 12.0 + (p - 0.52) * 90.0, Color(0.52, 1.0, 0.58, sp * 0.85), 2.5, 20)
	# f3-f4 小气泡上浮消散
	if p >= 0.58:
		var bt := (p - 0.58) / 0.42
		var bf := 1.0 - bt
		for i in 9:
			var bx := (n.hrand(i) - 0.5) * 44.0 + sin(bt * 6.0 + float(i)) * 4.0
			var by := -bt * (26.0 + n.hrand(i + 12) * 40.0)
			n.px_ring(c, Vector2(bx, by), 3.0 + n.hrand(i + 25) * 3.0, Color(0.75, 1.0, 0.65, bf * 0.95), 2.0, 10)

# 6. bd_da_wei_wang（大胃王）：主体 Normal + 气泡 Additive，单次
static func _da_wei_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f1 腹部鼓起暖橙光斑 -> f2 光斑内翻涌消化气泡纹 -> f3-f4 消化收束
	var env := clampf(p / 0.22, 0.0, 1.0) * (1.0 - maxf(0.0, (p - 0.68) / 0.32))
	var swell := 0.82 + sin(p * PI) * 0.34
	c.draw_circle(Vector2(0.0, 4.0), 34.0 * swell, Color(0.94, 0.46, 0.14, env * 0.48))
	c.draw_circle(Vector2(0.0, 4.0), 22.0 * swell, Color(1.0, 0.68, 0.22, env * 0.52))
	# f2 消化气泡纹（大->小循环感）
	if p >= 0.18 and p < 0.82:
		var dt := (p - 0.18) / 0.64
		for i in 6:
			var cyc := fposmod(dt * 1.6 + float(i) * 0.22, 1.0)
			var bx := (n.hrand(i) - 0.5) * 42.0
			var by := 12.0 - cyc * 24.0
			var br := lerpf(8.5, 2.5, cyc)
			n.px_ring(c, Vector2(bx, by), br, Color(1.0, 0.82, 0.36, env * (1.0 - cyc * 0.5) * 0.85), 2.0, 12)

static func _da_wei_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f3 橙金热浪峰值沿腹线扫过
	if p >= 0.40 and p < 0.80:
		var t3 := (p - 0.40) / 0.40
		var peak := sin(t3 * PI)
		var sx := lerpf(-58.0, 58.0, t3)
		var wave := PackedVector2Array([
			n.snap(Vector2(sx - 22.0, -14.0)), n.snap(Vector2(sx + 10.0, -18.0)),
			n.snap(Vector2(sx + 22.0, 4.0)), n.snap(Vector2(sx + 10.0, 22.0)),
			n.snap(Vector2(sx - 22.0, 18.0))
		])
		c.draw_colored_polygon(wave, Color(1.0, 0.66, 0.18, peak * 0.62))
		c.draw_line(n.snap(Vector2(sx + 12.0, -16.0)), n.snap(Vector2(sx + 18.0, 18.0)), Color(1.0, 0.96, 0.68, peak), 3.5)
		n.px_star(c, Vector2(sx + 6.0, 2.0), 18.0 * peak, Color(1.0, 0.85, 0.28, peak), Color.WHITE)
	# f4 热浪化成上浮小气泡散去
	if p >= 0.66:
		var bt := (p - 0.66) / 0.34
		var bf := 1.0 - bt
		for i in 10:
			var bx := (n.hrand(i + 5) - 0.5) * 64.0
			var by := 6.0 - bt * (24.0 + n.hrand(i + 18) * 38.0)
			n.px_dot(c, Vector2(bx, by), 2.5 * bf + 1.0, Color(1.0, 0.86, 0.38, bf * 0.95))

# 7. bd_ling_min_wei_qi（灵敏尾鳍）：Additive 循环 (2.5s 一轮)
# f1 尾尖聚起细流线 -> f2 流线拉长拖尾 -> f3 流线甩出小涡旋 -> f4 涡旋散开接回 f1
static func _ling_min_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 柔和脉冲包络，使 f4 无缝接回 f1
	var pulse := sin(p * PI)
	# f1-f3 两条青色流线拖尾（尾鳍向左后方甩出）
	var trail_len := lerpf(18.0, 82.0, clampf(sin(minf(1.0, p / 0.78) * PI * 0.72), 0.0, 1.0))
	var line_a := clampf(p / 0.18, 0.0, 1.0) * (1.0 - maxf(0.0, (p - 0.74) / 0.26)) * env
	for lane in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 12:
			var frac := float(i) / 11.0
			var x := -frac * trail_len
			var y: float = lane * (5.0 + frac * 12.0) + sin(frac * 5.2 - p * TAU * 1.5) * (6.0 * frac)
			pts.append(n.snap(Vector2(x, y)))
		c.draw_polyline(pts, Color(0.28, 0.94, 0.98, line_a * 0.85), 3.0)
		c.draw_polyline(pts, Color(0.85, 1.0, 1.0, line_a * 0.75), 1.5)
	# 尾尖聚光点
	n.px_dot(c, Vector2.ZERO, 3.0 + pulse * 2.0, Color(0.75, 1.0, 1.0, (0.35 + pulse * 0.65) * env))
	# f3-f4 尾端甩出青色小涡旋并散开
	if p >= 0.46:
		var vt := (p - 0.46) / 0.54
		var vf := sin(vt * PI) * env
		for k in 2:
			var vc := Vector2(-58.0 - float(k) * 18.0 - vt * 14.0, (1.0 if k == 0 else -1.0) * (14.0 + vt * 10.0))
			var vrad := lerpf(6.0, 16.0, vt)
			for s in 8:
				var ang := (float(s) / 8.0) * TAU + vt * 7.0 + float(k) * 1.5
				var r_s := vrad * (0.35 + float(s) / 8.0 * 0.65)
				n.px_dot(c, vc + Vector2(cos(ang) * r_s, sin(ang) * r_s), 2.2, Color(0.45, 0.98, 1.0, vf * 0.9))

# 8. bd_ji_e_nai_shou（饥饿耐受）：Normal 半透明 循环 (4.0s 一轮)
# 极淡暖黄保温薄雾：f1 腹部升起 -> f2 贴身扩散到最宽 -> f3 微光呼吸感 -> f4 沉回体内接回 f1
static func _ji_e_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := n.stop_fade
	# 四段呼吸包络：平滑起、稳态微呼吸、平滑沉回
	var expand := sin(p * PI)
	var breathe := 1.0 + sin(p * TAU * 3.0) * 0.06
	var alpha_base := (0.08 + expand * 0.16) * breathe * env
	var rx := lerpf(26.0, 68.0, expand) * breathe
	var ry := lerpf(16.0, 42.0, expand) * breathe
	var y_off := lerpf(14.0, -2.0, expand)
	# 极淡保温双层暖黄椭圆薄雾环
	n.px_ring(c, Vector2(0.0, y_off), rx, Color(1.0, 0.88, 0.46, alpha_base * 1.35), 4.0, 26, ry / maxf(1.0, rx))
	n.px_ring(c, Vector2(0.0, y_off), rx * 0.72, Color(1.0, 0.94, 0.62, alpha_base * 1.15), 3.0, 20, ry / maxf(1.0, rx))
	# 腹部升起/沉回的极淡暖黄微尘
	for i in 12:
		var ang := (float(i) / 12.0) * TAU + p * 1.2
		var r_fac := 0.45 + n.hrand(i) * 0.52
		var px := cos(ang) * rx * r_fac
		var py := y_off + sin(ang) * ry * r_fac - sin(p * PI) * 6.0
		n.px_dot(c, Vector2(px, py), 3.0 + n.hrand(i + 14) * 2.5, Color(1.0, 0.90, 0.52, alpha_base * 1.45))
