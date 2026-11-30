extends RefCounted
class_name VfxActive6

## §3 通用主动替换（6 条 P0）完整程序化像素特效实现

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"yu_lei_chong_ci":
			node.setup(id, 0.65, false, 1.4,
				func(c: CanvasItem): _yu_lei_normal(node, c),
				func(c: CanvasItem): _yu_lei_add(node, c))
		"xue_xing_kuang_re":
			node.setup(id, 1.1, false, 1.2,
				func(c: CanvasItem): _xue_xing_normal(node, c),
				func(c: CanvasItem): _xue_xing_add(node, c))
		"kuang_bao_si_yao":
			node.setup(id, 0.8, false, 1.3,
				func(_c: CanvasItem): pass,
				func(c: CanvasItem): _kuang_bao_add(node, c))
		"qian_fu_tu_xi":
			node.setup(id, 0.95, false, 1.2,
				func(c: CanvasItem): _qian_fu_normal(node, c),
				func(c: CanvasItem): _qian_fu_add(node, c))
		"you_ling_qi_she":
			node.setup(id, 1.0, false, 1.6,
				func(_c: CanvasItem): pass,
				func(c: CanvasItem): _you_ling_add(node, c))
		"kong_jian_lie_feng":
			node.setup(id, 0.85, false, 1.6,
				func(c: CanvasItem): _kong_jian_normal(node, c),
				func(c: CanvasItem): _kong_jian_add(node, c))
		_:
			return false
	return true

# 1. 鱼雷冲刺（左中喷口，朝右；中空青蓝马赫锥 + 冲击钻尾焰 + 空化气泡与烟尾）
static func _yu_lei_normal(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var env := sin(p * PI)
	# 气泡串与轻白烟向后（左）甩出
	for i in 18:
		var t := fposmod(p * 1.6 + n.hrand(i), 1.0)
		var bx := -t * 110.0 - 8.0
		var by := (n.hrand(i + 30) - 0.5) * (16.0 + t * 28.0) - t * 14.0
		var col := Color(0.75, 0.88, 0.96, (1.0 - t) * env * 0.7) if i % 3 == 0 else Color(0.29, 0.85, 0.92, (1.0 - t) * env * 0.9)
		n.px_dot(c, Vector2(bx, by), 2.0 + n.hrand(i + 70) * 2.5, col)

static func _yu_lei_add(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var surge := minf(1.0, p / 0.2) if p < 0.72 else maxf(0.0, 1.0 - (p - 0.72) / 0.28)
	if surge <= 0.01: return
	# 中空青蓝马赫水压锥（包住鱼头前方）
	var nose := Vector2(46.0 + p * 18.0, 0.0)
	var cone_h := 28.0 * surge
	var outer := PackedVector2Array([
		n.snap(nose), n.snap(nose + Vector2(-34.0, -cone_h)),
		n.snap(nose + Vector2(-42.0, -cone_h * 0.82)), n.snap(nose + Vector2(-14.0, 0.0)),
		n.snap(nose + Vector2(-42.0, cone_h * 0.82)), n.snap(nose + Vector2(-34.0, cone_h))
	])
	c.draw_colored_polygon(outer, Color(0.29, 0.85, 0.92, 0.78 * surge))
	n.px_ring(c, Vector2(nose.x - 36.0, 0.0), cone_h * 1.05, Color(0.85, 1.0, 0.98, 0.85 * surge), 2.5, 20, 0.28)
	# 尾部橙黄冲击钻尾焰
	var fl := (36.0 + sin(n.elapsed * 55.0) * 10.0) * surge
	var tail := Vector2(-14.0, 0.0)
	c.draw_colored_polygon(PackedVector2Array([
		n.snap(tail + Vector2(0, -11.0 * surge)), n.snap(tail + Vector2(-fl, 0)), n.snap(tail + Vector2(0, 11.0 * surge))
	]), Color(1.0, 0.45, 0.1, 0.92 * surge))
	for k in 3:
		var dx := -8.0 - float(k) * (fl * 0.26)
		n.px_star(c, Vector2(tail.x + dx, 0.0), (7.0 - float(k) * 1.5) * surge, Color(1.0, 0.88, 0.4, surge))
	# 高速水线撕裂
	for k in [-2, -1, 1, 2]:
		var ly := float(k) * 16.0
		var lx := -fposmod(n.elapsed * 220.0 + absf(float(k)) * 27.0, 90.0) + 18.0
		n.px_rect(c, Vector2(lx, ly), Vector2(36.0, 2.0), Color(0.44, 0.95, 0.92, 0.75 * surge))

# 2. 血腥狂热（鱼身中心；白红心口闪 + 3D螺旋上升血珠 + 地面血环）
static func _xue_xing_normal(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# 后半圈暗红血雾
	for i in 12:
		var ang := n.elapsed * 7.0 + float(i) * (TAU / 12.0)
		if sin(ang) < 0.0:
			var rise := fposmod(n.elapsed * 48.0 + float(i) * 9.0, 64.0) - 28.0
			n.px_dot(c, Vector2(cos(ang) * (28.0 + p * 22.0), -rise + sin(ang) * 8.0), 3.0, Color(0.55, 0.06, 0.12, fade * 0.75))

static func _xue_xing_add(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var fade := sin(p * PI)
	# f1 心口白红闪光 + 冲击环
	if p < 0.35:
		var fp := 1.0 - p / 0.35
		n.px_star(c, Vector2.ZERO, 28.0 * fp, Color(1.0, 0.2, 0.28, fp), Color.WHITE)
		n.px_ring(c, Vector2.ZERO, 16.0 + (1.0 - fp) * 52.0, Color(0.95, 0.15, 0.22, fp), 3.0)
	# 脚下椭圆地面血环
	n.px_ring(c, Vector2(0, 28.0), 36.0 + p * 26.0, Color(0.95, 0.18, 0.25, fade * 0.9), 3.0, 24, 0.3)
	# 前半圈亮红血珠螺旋上升与峰值四散
	for i in 16:
		var ang := n.elapsed * 8.5 + float(i) * (TAU / 16.0)
		var rad := 28.0 + p * 24.0
		var rise := fposmod(n.elapsed * 54.0 + float(i) * 8.0, 68.0) - 30.0
		var pos := Vector2(cos(ang) * rad, -rise + sin(ang) * 8.0)
		if p > 0.55:
			pos += Vector2.from_angle(ang) * (p - 0.55) * 45.0
		n.px_dot(c, pos, 3.0 if sin(ang) >= 0.0 else 2.0, Color(1.0, 0.24, 0.3, fade))

# 3. 狂暴撕咬（鱼身中心；三道依次交叠的白边血红爪痕 + 中心白闪）
static func _kuang_bao_add(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var slashes := [
		{"start": 0.0, "a": Vector2(-46, 38), "b": Vector2(46, -38)},
		{"start": 0.22, "a": Vector2(-46, -38), "b": Vector2(46, 38)},
		{"start": 0.45, "a": Vector2(-56, 0), "b": Vector2(56, 0)}
	]
	for idx in slashes.size():
		var sl: Dictionary = slashes[idx]
		var sp := (p - float(sl.start)) / 0.55
		if sp <= 0.0 or sp >= 1.0: continue
		var grow := minf(1.0, sp / 0.25)
		var fade := 1.0 - maxf(0.0, (sp - 0.35) / 0.65)
		var pa: Vector2 = sl.a
		var pb: Vector2 = pa.lerp(sl.b, grow)
		var dir := (pb - pa).normalized()
		var perp := dir.orthogonal()
		for k in [-1, 0, 1]:
			var off := perp * float(k) * 12.0
			var col := Color(0.95, 0.12, 0.2, fade) if sp < 0.4 else Color(0.55, 0.05, 0.1, fade)
			c.draw_line(n.snap(pa + off), n.snap(pb + off), col, 6.0 if k == 0 else 4.0)
			if sp < 0.35:
				c.draw_line(n.snap(pa + off), n.snap(pb + off), Color(1.0, 0.92, 0.94, fade), 2.0)
	# f3 中心狂暴白闪 + 血点迸出
	if p >= 0.45 and p < 0.85:
		var bp := (p - 0.45) / 0.4
		var bfade := 1.0 - bp
		n.px_star(c, Vector2.ZERO, 36.0 * (0.4 + bp * 0.8), Color(1.0, 0.28, 0.32, bfade), Color.WHITE)
		for i in 14:
			var ang := n.hrand(i) * TAU
			n.px_dot(c, Vector2.from_angle(ang) * (14.0 + bp * 58.0), 2.5, Color(0.95, 0.18, 0.25, bfade))

# 4. 潜伏突袭（鱼身中心；暗青绿阴影内卷 -> 两点猩红眼 -> 白闪炸碎暗影）
static func _qian_fu_normal(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.55:
		var gather := minf(1.0, p / 0.32)
		var rad := lerpf(58.0, 26.0, gather)
		for i in 18:
			var ang := n.elapsed * 4.5 + float(i) * (TAU / 18.0)
			var pos := Vector2.from_angle(ang) * (rad + sin(ang * 3.0) * 6.0)
			n.px_dot(c, pos, 7.0 + gather * 5.0, Color(0.05, 0.16, 0.18, 0.82))
		if p > 0.22:
			c.draw_circle(Vector2.ZERO, 24.0 * gather, Color(0.03, 0.08, 0.11, 0.88))
	else:
		var sp := (p - 0.55) / 0.45
		var fade := 1.0 - sp
		for i in 20:
			var ang := float(i) * (TAU / 20.0) + n.hrand(i) * 0.3
			var dist := 20.0 + sp * 76.0
			n.px_rect(c, Vector2.from_angle(ang) * dist + Vector2(0, sp * 16.0), Vector2(8.0 * fade, 4.0 * fade), Color(0.06, 0.22, 0.24, fade * 0.9))

static func _qian_fu_add(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	# f2 暗幕中两点血红眼睛
	if p >= 0.22 and p < 0.56:
		var ep := sin(((p - 0.22) / 0.34) * PI)
		n.px_rect(c, Vector2(-10, -2), Vector2(8, 4), Color(1.0, 0.15, 0.22, ep))
		n.px_rect(c, Vector2(10, -2), Vector2(8, 4), Color(1.0, 0.15, 0.22, ep))
		n.px_dot(c, Vector2(-9, -2), 1.5, Color(1.0, 0.85, 0.88, ep))
		n.px_dot(c, Vector2(9, -2), 1.5, Color(1.0, 0.85, 0.88, ep))
	# f3 突袭白青闪光炸开
	if p >= 0.54 and p < 0.86:
		var bp := (p - 0.54) / 0.32
		var bf := 1.0 - bp
		n.px_star(c, Vector2.ZERO, 52.0 * (0.3 + bp * 0.9), Color(0.45, 0.95, 1.0, bf), Color.WHITE)

# 5. 幽灵齐射（左中朝右；三发幽蓝鬼火拖紫蛇形尾向右飞出并命中爆开）
static func _you_ling_add(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var lanes := [-22.0, 0.0, 22.0]
	var offsets := [0.0, 14.0, -4.0]
	if p < 0.58:
		var fp := p / 0.58
		for i in 3:
			var hx := lerpf(10.0, 145.0, fp) + float(offsets[i])
			var hy := float(lanes[i]) + sin(fp * 10.0 + float(i) * 2.1) * 5.0
			# 蛇形紫尾
			var tail_pts := PackedVector2Array()
			for s in 8:
				var tx := hx - float(s) * 8.0
				var ty := hy + sin(fp * 14.0 - float(s) * 0.9 + float(i)) * 4.5
				tail_pts.append(n.snap(Vector2(tx, ty)))
			c.draw_polyline(tail_pts, Color(0.71, 0.36, 1.0, 0.85), 5.0)
			c.draw_polyline(tail_pts, Color(0.35, 0.78, 1.0, 0.95), 2.5)
			n.px_dot(c, Vector2(hx, hy), 7.0, Color(0.35, 0.78, 1.0, 0.95))
			n.px_dot(c, Vector2(hx, hy), 4.0, Color.WHITE)
	else:
		var bp := (p - 0.58) / 0.42
		var bf := 1.0 - bp
		for i in 3:
			var cx := 148.0 + float(offsets[i])
			var cy := float(lanes[i])
			n.px_ring(c, Vector2(cx, cy), 12.0 + bp * 32.0, Color(0.35, 0.78, 1.0, bf), 3.0)
			n.px_star(c, Vector2(cx, cy), 22.0 * bf, Color(0.71, 0.36, 1.0, bf), Color.WHITE)
			if i == 1:
				n.px_bolt(c, Vector2(cx - 18, cy - 16), Vector2(cx + 18, cy + 16), 8.0, 3, Color(0.71, 0.36, 1.0, bf), Color.WHITE, 3.0, int(n.elapsed * 18.0))

# 6. 空间裂缝（左中朝右；细白热线 -> 锯齿紫黑星空空腔撕开 -> 碎片飘落+两端亮星 -> 猛然合拢）
static func _kong_jian_normal(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var open := minf(1.0, p / 0.25) if p < 0.72 else maxf(0.0, 1.0 - (p - 0.72) / 0.2)
	# 防退化：开度过小或撕宽低于 2px 时上下边会交叉，多边形三角化必失败（引擎报 ERROR）
	if open <= 0.12: return
	var len_x := 150.0
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for s in 17:
		var u := float(s) / 16.0
		var x := u * len_x
		var w := maxf(sin(u * PI) * 18.0 * open, 2.0)
		var jag := (n.hrand(s + int(n.elapsed * 12.0)) - 0.5) * w * 0.4
		top_pts.append(n.snap(Vector2(x, -w + jag)))
		bot_pts.insert(0, n.snap(Vector2(x, w + jag)))
	top_pts.append_array(bot_pts)
	c.draw_colored_polygon(top_pts, Color(0.03, 0.02, 0.08, 0.96))

static func _kong_jian_add(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	var open := minf(1.0, p / 0.25) if p < 0.72 else maxf(0.0, 1.0 - (p - 0.72) / 0.2)
	var len_x := 150.0
	if open > 0.02:
		var upper := PackedVector2Array()
		var lower := PackedVector2Array()
		for s in 17:
			var u := float(s) / 16.0
			var x := u * len_x
			var w := sin(u * PI) * 18.0 * open
			var jag := (n.hrand(s + int(n.elapsed * 12.0)) - 0.5) * 6.0 * sin(u * PI)
			upper.append(n.snap(Vector2(x, -w + jag)))
			lower.append(n.snap(Vector2(x, w + jag)))
		c.draw_polyline(upper, Color(0.71, 0.36, 1.0, 0.95), 5.0)
		c.draw_polyline(lower, Color(0.71, 0.36, 1.0, 0.95), 5.0)
		c.draw_polyline(upper, Color.WHITE, 2.0)
		c.draw_polyline(lower, Color.WHITE, 2.0)
		# 内部星点与外逸空间碎屑
		for i in 12:
			var u := n.hrand(i + 5)
			var sx := u * len_x
			var sy := (n.hrand(i + 40) - 0.5) * (14.0 + p * 38.0)
			n.px_rect(c, Vector2(sx, sy), Vector2(4.0, 4.0), Color(0.45, 0.95, 1.0, open) if i % 2 == 0 else Color(0.71, 0.36, 1.0, open))
		# 两端尖角亮星
		if open > 0.55:
			n.px_star(c, Vector2(0, 0), 16.0 * open, Color(0.45, 0.95, 1.0, open), Color.WHITE)
			n.px_star(c, Vector2(len_x, 0), 16.0 * open, Color(0.45, 0.95, 1.0, open), Color.WHITE)
	else:
		# f4 合拢白闪
		var cf := maxf(0.0, 1.0 - (p - 0.72) / 0.28)
		c.draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(1.0, 0.9, 1.0, cf), 3.0)
		n.px_star(c, Vector2(len_x * 0.5, 0), 26.0 * cf, Color(0.71, 0.36, 1.0, cf), Color.WHITE)
