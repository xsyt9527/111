extends RefCounted
class_name VfxGeminiP2New6

## 2026-11-27 补充批 P2（Gemini 出品，6 条）：进化亮相爆发 + 孔雀幻影幻影光环 + 4 条旧像素图替换
## lei_bao_luo_lei / kuang_bao_zhao_ying / dian_gan_ming_zhong / du_tan 用于替掉 v2 旧图
## lei_bao_lei / jn_kuang_bao_zhua / jn_dian_gan / jn_du_puddle

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"jin_hua_liang_xiang":
			node.setup(id, 1.2, false, 1.0, func(_c): pass, func(c): _jin_hua_liang_xiang_a(node, c))
		"kong_que_huan_ying_aura":
			node.setup(id, 1.0, true, 1.0, func(_c): pass, func(c): _kong_que_huan_ying_aura_a(node, c))
		"lei_bao_luo_lei":
			node.setup(id, 0.3, false, 1.0, func(_c): pass, func(c): _lei_bao_luo_lei_a(node, c))
		"kuang_bao_zhao_ying":
			node.setup(id, 0.35, false, 1.0, func(_c): pass, func(c): _kuang_bao_zhao_ying_a(node, c))
		"dian_gan_ming_zhong":
			node.setup(id, 0.4, false, 1.0, func(_c): pass, func(c): _dian_gan_ming_zhong_a(node, c))
		"du_tan":
			node.setup(id, 3.0, true, 1.0, func(c): _du_tan_n(node, c), func(_c): pass)
		_:
			return false
	return true

# --- T2 进化亮相爆发（1.2s 单次：白光冲天 → 冲击环炸开 → 淡出） ---
static func _jin_hua_liang_xiang_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var pillar_t := clampf(p / 0.125, 0.0, 1.0)
	var fade := 1.0 - clampf((p - 0.5) / 0.5, 0.0, 1.0)
	var pillar_h := lerpf(32.0, 260.0, pillar_t)
	var pillar_w := lerpf(16.0, 46.0, sin(minf(1.0, p / 0.5) * PI * 0.5)) * (0.35 + 0.65 * fade)

	# 散热色阶 + 像素蚀刻消散（2026-11-28）：后半程不再整体变淡——外层按炽白→明金→橙红→暗烬硬跳，
	# 光柱碎成像素块逐格消失；内芯保持 HDR 超亮白，越到最后越像烧剩的亮芯
	var yi_xiao := 1.0 - fade
	var re_se: Color = n.px_ramp(yi_xiao, n.RE_LIE_HUO)
	var zhu_zhong := Vector2(0.0, -pillar_h * 0.5)
	n.px_dissolve(c, zhu_zhong, Vector2(pillar_w, pillar_h), Color(re_se.r, re_se.g, re_se.b, 0.75), yi_xiao, 3.0)
	n.px_dissolve(c, zhu_zhong, Vector2(pillar_w * 0.48, pillar_h), n.bai_xin(Color(1.0, 0.98, 0.86, 0.9)), yi_xiao * 1.25, 3.0)

	var core_env := sin(minf(1.0, p / 0.35) * PI)
	if core_env > 0.01:
		c.draw_circle(n.snap(Vector2.ZERO), 14.0 + 36.0 * core_env, Color(1.0, 0.96, 0.72, 0.65 * core_env))
		n.px_star(c, Vector2.ZERO, 22.0 + 58.0 * core_env, Color(1.0, 0.9, 0.42, core_env), Color.WHITE)

	if p >= 0.125 and p <= 0.65:
		var rt := clampf((p - 0.125) / 0.45, 0.0, 1.0)
		var rf := 1.0 - rt
		n.px_ring(c, Vector2.ZERO, 16.0 + rt * 118.0, Color(1.0, 0.94, 0.56, rf * 0.95), 4.0, 28, 1.0)
		n.px_ring(c, Vector2.ZERO, 10.0 + rt * 86.0, Color(1.0, 1.0, 1.0, rf * 0.85), 2.5, 24, 0.55)

	if p >= 0.125:
		var st := clampf((p - 0.125) / 0.875, 0.0, 1.0)
		var sf := 1.0 - clampf((p - 0.5) / 0.5, 0.0, 1.0)
		for i in 14:
			var h1 := sin(float(i + 1) * 12.9898) * 43758.5453
			h1 -= floor(h1)
			var h2 := sin(float(i + 31) * 78.233) * 43758.5453
			h2 -= floor(h2)
			var ang := (float(i) / 14.0) * TAU + (h1 - 0.5) * 0.35
			var dist := 14.0 + st * (72.0 + h2 * 64.0)
			var pos := Vector2.from_angle(ang) * dist + Vector2(0.0, -st * 28.0)
			var sz := (4.5 - st * 2.2) * (0.7 + h1 * 0.6)
			var col := Color(1.0, 0.98, 0.85, sf) if i % 2 == 0 else Color(1.0, 0.82, 0.28, sf * 0.95)
			n.px_dot(c, pos, maxf(1.5, sz), col)

# --- T4 孔雀幻影·幻影光环（1.0s 循环：虹彩轮廓光，中心透明不盖假鱼） ---
static func _kong_que_huan_ying_aura_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var phase := p * TAU
	var segs := 12
	var step := TAU / float(segs)

	for i in segs:
		var a0 := float(i) * step + phase
		var a1 := a0 + step * 0.72
		var t := fposmod(float(i) / float(segs) + p, 1.0)
		var col := Color(0.28, 0.96, 1.0, 0.78)
		if t >= 0.666:
			col = Color(1.0, 0.45, 0.86, 0.78)
		elif t >= 0.333:
			col = Color(0.72, 0.42, 1.0, 0.78)
		var r := 52.0 + sin(phase * 2.0 + float(i) * 1.0472) * 5.0
		c.draw_arc(Vector2.ZERO, r, a0, a1, 5, col, 3.0)

	n.px_ring(c, Vector2.ZERO, 46.0, Color(0.55, 0.92, 1.0, 0.22), 2.0, 24, 1.0)

	for i in 6:
		var ang := (float(i) / 6.0) * TAU - phase
		var r := 50.0 + sin(phase + float(i) * 2.0944) * 7.0
		var pos := Vector2.from_angle(ang) * r
		var col := Color(0.35, 0.98, 1.0, 0.9)
		if i % 3 == 1:
			col = Color(0.78, 0.48, 1.0, 0.9)
		elif i % 3 == 2:
			col = Color(1.0, 0.52, 0.88, 0.9)
		n.px_star(c, pos, 6.0 + sin(phase * 2.0 + float(i)) * 2.0, col, Color.WHITE)

# --- T5 雷暴落雷（0.3s 单次：白芯青蓝闪电从上方劈到锚点） ---
static func _lei_bao_luo_lei_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := 1.0 if p < 0.45 else clampf(1.0 - (p - 0.45) / 0.55, 0.0, 1.0)
	env *= env if p >= 0.45 else 1.0

	var outer := Color(0.24, 0.82, 1.0, env * 0.95)
	# 散热色阶（2026-11-28）：闪电内芯白→电青→深紫按退场进度硬跳，alpha 照旧淡出——越淡越冷，不是越淡越灰
	var re_se: Color = n.px_ramp(1.0 - env, n.RE_LIE_DIAN)
	var inner := Color(re_se.r, re_se.g, re_se.b, env)

	n.px_bolt(c, Vector2(0.0, -160.0), Vector2.ZERO, 26.0, 4, outer, inner, 6.0 * env + 1.5, 0)
	n.px_bolt(c, Vector2(-6.0, -108.0), Vector2(-28.0, -56.0), 10.0, 3, Color(0.32, 0.88, 1.0, env * 0.75), inner, 3.0, 0)
	n.px_bolt(c, Vector2(8.0, -78.0), Vector2(26.0, -28.0), 9.0, 3, Color(0.32, 0.88, 1.0, env * 0.75), inner, 3.0, 0)

	n.px_ring(c, Vector2.ZERO, 8.0 + p * 26.0, Color(0.45, 0.92, 1.0, env * 0.85), 2.5, 16, 0.55)
	n.px_star(c, Vector2.ZERO, 22.0 * env, outer, inner)

	for i in 8:
		var h := sin(float(i + 3) * 12.9898) * 43758.5453
		h -= floor(h)
		var ang := -PI + (float(i) / 7.0) * PI
		var dist := 6.0 + p * (22.0 + h * 18.0)
		var pos := Vector2(cos(ang) * dist, sin(ang) * dist * 0.65)
		n.px_dot(c, pos, 2.5 * env + 1.0, Color(0.75, 0.98, 1.0, env))

# --- T6 狂暴撕咬爪影（0.35s 单次：三道斜向猩红爪痕带白芯） ---
static func _kuang_bao_zhao_ying_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := clampf(p / 0.143, 0.0, 1.0) if p < 0.143 else clampf(1.0 - (p - 0.143) / 0.857, 0.0, 1.0)
	var slash_t := clampf(p / 0.18, 0.0, 1.0)

	var crimson := Color(0.96, 0.08, 0.16, env)
	# 散热色阶（2026-11-28）：爪痕白芯随进度炽白→明金→橙红→暗烬硬跳，像一道刚划过的烫痕在冷却
	var core_re: Color = n.px_ramp(p, n.RE_LIE_HUO)
	var core := Color(core_re.r, core_re.g, core_re.b, env)
	var dir := Vector2(0.86, 0.51)
	var perp := Vector2(-0.51, 0.86)

	for k in 3:
		var offset_y := (float(k) - 1.0) * 18.0
		var half_len := (40.0 if k == 1 else 34.0) * slash_t
		var w := (5.0 if k == 1 else 4.0) * (0.45 + 0.55 * env)
		var center := Vector2(0.0, offset_y)
		var tip_f := center + dir * half_len
		var tip_b := center - dir * half_len
		var outer_poly := PackedVector2Array([
			n.snap(tip_b),
			n.snap(center + perp * w),
			n.snap(tip_f),
			n.snap(center - perp * w)
		])
		c.draw_colored_polygon(outer_poly, crimson)
		var inner_poly := PackedVector2Array([
			n.snap(center - dir * (half_len * 0.72)),
			n.snap(center + perp * maxf(1.5, w * 0.42)),
			n.snap(center + dir * (half_len * 0.78)),
			n.snap(center - perp * maxf(1.5, w * 0.42))
		])
		c.draw_colored_polygon(inner_poly, core)

# --- T7 电感放电命中（0.4s 单次：青白电火花向外蹦，约 0.08s 跳一次形态） ---
static func _dian_gan_ming_zhong_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := clampf(1.0 - maxf(0.0, (p - 0.25) / 0.75), 0.0, 1.0)
	var step := int(minf(4.0, floor(p * 5.0)))

	var outer := Color(0.30, 0.92, 1.0, env * 0.95)
	var dian_re: Color = n.px_ramp(1.0 - env, n.RE_LIE_DIAN)  # 散热色阶（2026-11-28）
	var inner := Color(dian_re.r, dian_re.g, dian_re.b, env)
	n.px_star(c, Vector2.ZERO, 10.0 * env + 3.0, outer, inner)

	for i in 5:
		var h := sin(float(i * 11 + step * 7 + 1) * 12.9898) * 43758.5453
		h -= floor(h)
		var ang := (float(i) / 5.0) * TAU + float(step) * 0.95 + (h - 0.5) * 0.5
		var rad := 14.0 + h * 11.0
		var end_p := Vector2.from_angle(ang) * rad
		n.px_bolt(c, Vector2.ZERO, end_p, 6.0, 2, outer, inner, 2.5, step + i * 3)
		n.px_dot(c, end_p, 2.0, inner)

# --- T8 毒潭（3.0s 循环：半径 60 的正圆，亮绿边缘 = 伤害判定半径） ---
static func _du_tan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var phase := p * TAU

	c.draw_circle(Vector2.ZERO, 60.0, Color(0.24, 0.52, 0.26, 0.30))

	for i in 4:
		var ang := (float(i) / 4.0) * TAU + phase
		var orbit := 22.0 + sin(phase * 2.0 + float(i) * 1.5708) * 8.0
		var pos := Vector2(cos(ang) * orbit, sin(ang) * orbit)
		var col := Color(0.42, 0.18, 0.54, 0.34) if i % 2 == 0 else Color(0.28, 0.72, 0.30, 0.32)
		c.draw_circle(n.snap(pos), 16.0 + sin(phase + float(i) * 1.5708) * 3.0, col)

	for i in 6:
		var h1 := sin(float(i + 5) * 12.9898) * 43758.5453
		h1 -= floor(h1)
		var h2 := sin(float(i + 19) * 78.233) * 43758.5453
		h2 -= floor(h2)
		var cyc := fposmod(p + float(i) / 6.0, 1.0)
		var base_pos := Vector2.from_angle(h1 * TAU) * (10.0 + h2 * 36.0)
		var pos := base_pos + Vector2(0.0, -cyc * 12.0)
		if cyc < 0.78:
			var r := lerpf(2.5, 7.0, cyc / 0.78)
			n.px_ring(c, pos, r, Color(0.58, 0.96, 0.42, 0.75), 2.0, 10, 1.0)
		else:
			var pop_t := (cyc - 0.78) / 0.22
			n.px_ring(c, pos, 7.0 + pop_t * 6.0, Color(0.68, 1.0, 0.50, (1.0 - pop_t) * 0.8), 2.0, 10, 1.0)

	n.px_ring(c, Vector2.ZERO, 60.0, Color(0.42, 1.0, 0.38, 0.95), 2.5, 36, 1.0)
