extends RefCounted
class_name VfxChiHuoP3

## 2026-11-28 补充批 P3（帮吃，2 条）：技能把鱼/肉送进嘴的那一下要看得见
## si_lie_rou_kuai / tun_shi_bao_fa —— 掉肉撕块 / 技能整吞爆发

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		"si_lie_rou_kuai":
			node.setup(id, 0.45, false, 1.0, func(_c): pass, func(c): _si_lie_rou_kuai_a(node, c))
		"tun_shi_bao_fa":
			node.setup(id, 0.4, false, 1.0, func(_c): pass, func(c): _tun_shi_bao_fa_a(node, c))
		_:
			return false
	return true

# --- 撕肉块（0.45s 单次：红十字星闪一下，粉红肉块从中心弹开、边飞边缩） ---
static func _si_lie_rou_kuai_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.5:
		var t := clampf(p / 0.5, 0.0, 1.0)
		n.px_star(c, Vector2.ZERO, 8.0 + 22.0 * t, Color(1.0, 0.86, 0.9, 1.0 - t),
				n.bai_xin(Color(1.0, 0.25, 0.35)))
	for i in 8:
		var h1 := n.hrand(i)
		var h2 := n.hrand(i + 50)
		var dist := (6.0 + p * (26.0 + h2 * 30.0)) * (1.0 - 0.35 * p)
		var pos := Vector2.from_angle(h1 * TAU) * dist + Vector2(0.0, -p * (6.0 + h2 * 10.0))
		var sz := maxf(2.0, (5.0 - p * 3.0) * (0.7 + h2 * 0.6))
		var col := Color(1.0, 0.45, 0.58) if i % 3 != 0 else Color(1.0, 0.78, 0.82)
		c.draw_rect(Rect2(n.snap(pos) - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)

# --- 吞食爆发（0.4s 单次：白芯十字星 + 金环扩散 + 碎光从外圈往中心收） ---
static func _tun_shi_bao_fa_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	if p < 0.6:
		var rt := clampf(p / 0.6, 0.0, 1.0)
		n.px_ring(c, Vector2.ZERO, 6.0 + rt * 44.0, Color(1.0, 0.84, 0.36, (1.0 - rt) * 0.95), 3.0, 24, 1.0)
		n.px_ring(c, Vector2.ZERO, 3.0 + rt * 30.0, Color(1.0, 1.0, 1.0, (1.0 - rt) * 0.85), 2.0, 20, 0.55)
	var star := clampf(p / 0.18, 0.0, 1.0) * (1.0 - clampf((p - 0.3) / 0.5, 0.0, 1.0))
	if star > 0.01:
		n.px_star(c, Vector2.ZERO, 10.0 + 30.0 * star, Color(1.0, 0.9, 0.5, star),
				n.bai_xin(Color(1.0, 0.97, 0.85)))
	for i in 8:
		var h1 := n.hrand(i + 7)
		var rt := clampf((p - h1 * 0.2) / 0.6, 0.0, 1.0)
		var pos := Vector2.from_angle(h1 * TAU) * (40.0 * (1.0 - rt))
		n.px_dot(c, pos, maxf(1.0, 3.0 * (1.0 - rt)), Color(1.0, 0.95, 0.8, 1.0 - rt * 0.5))
