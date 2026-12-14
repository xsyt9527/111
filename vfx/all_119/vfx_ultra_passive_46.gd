extends RefCounted
class_name VfxUltraPassive46

## 《深海食纪》全量 46 条被动技能 · Ultra 具象加强版（Godot 4.7.2）
## 覆盖：§4 鱼种被动 (27) + §4.10 通用被动 (7) + 借用键被动 (4) + 被动补全批 (8) = 46 条
## 全部告别纯光效，改为贴合鱼体的具象器官/甲片/仙山/滑翔翼/海葵/骨刺/伴游鱼群/肉块/锁定框

static func _ease3(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)

static func get_fish_pose(id: String, p: float) -> Dictionary:
	match id:
		"ning_jiao_tan_fu":
			var sq := sin(p * PI * 3.0) * exp(-p * 2.5)
			return {"offset": Vector2.ZERO, "scale": Vector2(1.0 + sq * 0.2, 1.0 - sq * 0.18), "ench_col": Color.html("#ff8fa8")}
		"you_ming_ti", "yin_ni_qi_xi":
			return {"offset": Vector2.ZERO, "scale": Vector2.ONE, "tint": Color.html("#2c4c70") if id == "you_ming_ti" else Color.html("#1e3552"), "ench_col": Color.html("#5fe0a8")}
		"bd_da_wei_wang":
			var s := 1.0 + sin(p * PI) * 0.22
			return {"offset": Vector2.ZERO, "scale": Vector2(s, s), "ench_col": Color.html("#ff8c28")}
		"lie_kong_bu":
			return {"offset": Vector2(-16.0 if p < 0.45 else 22.0, 0.0), "scale": Vector2(1.08, 0.92), "ench_col": Color.html("#b45cff")}
		"gu_zhi_zhong_jia", "shen_yuan_zhuang_jia", "du_ji_hu_ti":
			return {"offset": Vector2.ZERO, "scale": Vector2.ONE, "ench_col": Color.html("#b7f05a") if id == "du_ji_hu_ti" else Color.html("#f3e7c9")}
		_:
			return {"offset": Vector2.ZERO, "scale": Vector2.ONE, "ench_col": Color(0, 0, 0, 0)}

static func bind(node: PixelVfxNode, id: String) -> bool:
	match id:
		# === §4 鱼种被动 (27) ===
		"ning_jiao_tan_fu":
			node.configure_ultra("凝膠彈膚", Color.html("#ff8fa8"), Color.html("#6fe3d0"))
			node.setup(id, 0.9, false, 1.15, func(_c): pass, func(c): _ning_jiao(node, c))
		"ji_yin_she_lu":
			node.configure_ultra("基因攝錄", Color.html("#52f0dc"), Color.html("#c26eff"))
			node.setup(id, 1.5, false, 1.15, func(_c): pass, func(c): _ji_yin(node, c))
		"xie_ya_ji_dong":
			node.configure_ultra("洩壓機動", Color.html("#52f5ff"), Color.WHITE)
			node.setup(id, 0.75, false, 1.2, func(_c): pass, func(c): _xie_ya(node, c))
		"duo_tou_rong_cuo":
			node.configure_ultra("多頭容錯", Color.html("#4be8ff"), Color.html("#c45cff"))
			node.setup(id, 0.9, false, 1.15, func(_c): pass, func(c): _duo_tou(node, c))
		"ming_lei_lin":
			node.configure_ultra("鳴雷鱗", Color.html("#4ae8ff"), Color.html("#d8ffff"))
			node.setup(id, 1.25, false, 1.35, func(_c): pass, func(c): _ming_lei(node, c))
		"jin_shu_chi_li":
			node.configure_ultra("金屬斥力", Color.html("#68e8ff"), Color.html("#ffaa38"))
			node.setup(id, 1.1, false, 1.35, func(_c): pass, func(c): _jin_shu(node, c))
		"ye_cha_fan":
			node.configure_ultra("夜叉帆", Color.html("#b85cff"), Color.html("#ff6b5a"))
			node.setup(id, 0.85, false, 1.2, func(_c): pass, func(c): _ye_cha(node, c))
		"hua_xiang_yi":
			node.configure_ultra("滑翔翼", Color.html("#6fe3d0"), Color.html("#e6fffb"), 0.0)
			node.setup(id, 1.2, true, 1.25, func(_c): pass, func(c): _hua_xiang(node, c))
		"you_ling_chuan_hai":
			node.configure_ultra("幽靈船骸", Color.html("#5ac8ff"), Color.html("#b45cff"))
			node.setup(id, 1.3, false, 1.3, func(_c): pass, func(c): _chuan_hai(node, c))
		"wang_ling_gu_qu":
			node.configure_ultra("亡靈骨軀", Color.html("#f5ebd4"), Color.html("#5ac8ff"))
			node.setup(id, 1.0, false, 1.25, func(_c): pass, func(c): _wang_ling(node, c))
		"lie_kong_bu":
			node.configure_ultra("裂空步", Color.html("#b45cff"), Color.html("#52f0e8"))
			node.setup(id, 0.7, false, 1.15, func(c): _lie_kong_n(node, c), func(c): _lie_kong_a(node, c))
		"po_jia_long_lin":
			node.configure_ultra("破甲龍鱗", Color.html("#52f0d8"), Color.html("#ffb43c"))
			node.setup(id, 0.8, false, 1.15, func(_c): pass, func(c): _po_jia(node, c))
		"gong_sheng_hai_kui":
			node.configure_ultra("共生海葵", Color.html("#ff8fa3"), Color.html("#b7f05a"))
			node.setup(id, 1.0, false, 1.3, func(_c): pass, func(c): _hai_kui(node, c))
		"jin_shen_ji_ma":
			node.configure_ultra("近身即麻", Color.html("#b7f05a"), Color.html("#52f0e8"))
			node.setup(id, 0.75, false, 1.35, func(_c): pass, func(c): _jin_shen(node, c))
		"she_fa_pen_du":
			node.configure_ultra("蛇髮噴毒", Color.html("#b7f05a"), Color.html("#ff6b5a"))
			node.setup(id, 0.85, false, 1.2, func(_c): pass, func(c): _she_fa(node, c))
		"shun_feng_yi":
			node.configure_ultra("順風翼", Color.html("#e8ffff"), Color.html("#6fe3d0"), 0.0)
			node.setup(id, 1.5, true, 1.2, func(_c): pass, func(c): _shun_feng(node, c))
		"gu_zhi_zhong_jia":
			node.configure_ultra("骨質重甲", Color.html("#f3e7c9"), Color.html("#6fe3d0"))
			node.setup(id, 0.9, false, 1.15, func(_c): pass, func(c): _gu_zhi(node, c))
		"lei_yan_suo_ding":
			node.configure_ultra("雷眼鎖定", Color.html("#4ad8d0"), Color.html("#ffb43c"))
			node.setup(id, 0.95, false, 1.5, func(_c): pass, func(c): _lei_yan(node, c))
		"you_ming_ti":
			node.configure_ultra("幽冥體", Color.html("#5fe0a8"), Color.html("#3d6b99"), 0.0)
			node.setup(id, 2.6, true, 1.25, func(c): _you_ming_n(node, c), func(c): _you_ming_a(node, c))
		"xing_zuo_yu_hui":
			node.configure_ultra("星座餘暉", Color.html("#6a7bff"), Color.html("#ffb43c"), 0.0)
			node.setup(id, 1.2, true, 1.2, func(_c): pass, func(c): _xing_zuo(node, c))
		"bao_lie_ti_zhi":
			node.configure_ultra("爆裂體質", Color.html("#6fe3d0"), Color.html("#ffb43c"))
			node.setup(id, 0.65, false, 1.25, func(_c): pass, func(c): _bao_lie(node, c))
		"xian_shan_zhi_bei":
			node.configure_ultra("仙山之背", Color.html("#ffb43c"), Color.html("#4f86b8"), 0.0)
			node.setup(id, 2.8, true, 1.35, func(c): _xian_shan_n(node, c), func(c): _xian_shan_a(node, c))
		"shen_yuan_zhuang_jia":
			node.configure_ultra("深淵裝甲", Color.html("#6a7bff"), Color.html("#b45cff"))
			node.setup(id, 0.95, false, 1.25, func(c): _shen_yuan_n(node, c), func(c): _shen_yuan_a(node, c))
		"xing_yu_ling_yu":
			node.configure_ultra("星域領域", Color.html("#6a7bff"), Color.html("#c26eff"), 0.0)
			node.setup(id, 3.6, true, 1.65, func(c): _xing_yu_n(node, c), func(c): _xing_yu_a(node, c))
		"ju_qun":
			node.configure_ultra("聚群協游", Color.html("#ffb43c"), Color.html("#6fe3d0"), 0.0)
			node.setup(id, 2.0, true, 1.25, func(_c): pass, func(c): _ju_qun(node, c))
		"xing_chuan_bo_san":
			node.configure_ultra("星傳播散", Color.html("#6a7bff"), Color.html("#b7f05a"))
			node.setup(id, 1.15, false, 1.4, func(_c): pass, func(c): _xing_chuan(node, c))
		"ji_guang_gui_ji":
			node.configure_ultra("極光軌跡", Color.html("#6fe3d0"), Color.html("#b45cff"))
			node.setup(id, 1.15, false, 1.6, func(_c): pass, func(c): _ji_guang(node, c))
		# === §4.10 通用被动 (7) ===
		"ying_lin_fan_ji":
			node.configure_ultra("硬鱗反擊", Color.html("#e8fbff"), Color.html("#52f0d8"))
			node.setup(id, 0.7, false, 1.15, func(_c): pass, func(c): _ying_lin(node, c))
		"du_ji_hu_ti":
			node.configure_ultra("毒棘護體", Color.html("#b7f05a"), Color.html("#67b832"))
			node.setup(id, 1.15, false, 1.15, func(_c): pass, func(c): _du_ji(node, c))
		"du_xian":
			node.configure_ultra("毒腺噴湧", Color.html("#b7f05a"), Color.html("#88e62e"))
			node.setup(id, 0.9, false, 1.1, func(_c): pass, func(c): _du_xian(node, c))
		"jue_jing_fan_yao":
			node.configure_ultra("絕境反咬", Color.html("#ff3b4a"), Color.WHITE)
			node.setup(id, 0.65, false, 1.25, func(_c): pass, func(c): _fan_yao(node, c))
		"shen_shang_xian":
			node.configure_ultra("腎上腺素", Color.html("#ff7028"), Color.html("#ffd447"), 0.0)
			node.setup(id, 1.5, true, 1.25, func(_c): pass, func(c): _shen_shang(node, c))
		"tan_shi_hui_fu":
			node.configure_ultra("貪食回復", Color.html("#6fe3d0"), Color.html("#ffb43c"))
			node.setup(id, 1.15, false, 1.1, func(_c): pass, func(c): _tan_shi(node, c))
		"yin_ni_qi_xi":
			node.configure_ultra("隱匿氣息", Color.html("#5c7a99"), Color.html("#94b8d8"), 0.0)
			node.setup(id, 2.6, true, 1.15, func(c): _yin_ni_n(node, c), func(_c): pass)
		# === 借用键被动 (4) ===
		"dian_gan_shou_qi":
			node.configure_ultra("電感受器", Color.html("#52f0ff"), Color.WHITE)
			node.setup(id, 0.9, false, 1.25, func(_c): pass, func(c): _dian_gan(node, c))
		"xiu_lin":
			node.configure_ultra("鏽鱗剝落", Color.html("#e87828"), Color.html("#ffb842"))
			node.setup(id, 0.85, false, 1.15, func(_c): pass, func(c): _xiu_lin(node, c))
		"bao_shi_lian_suo":
			node.configure_ultra("暴食連鎖", Color.html("#ffc838"), Color.html("#fff0a6"))
			node.setup(id, 1.0, false, 1.2, func(_c): pass, func(c): _bao_shi(node, c))
		"si_lie_chi":
			node.configure_ultra("撕裂利齒", Color.html("#ff3848"), Color.WHITE)
			node.setup(id, 0.7, false, 1.15, func(_c): pass, func(c): _fan_yao(node, c))
		# === 被动补全批 (8) ===
		"bd_bei_ci_zhi_jue":
			node.configure_ultra("背刺直覺", Color.html("#ff4824"), Color.html("#ffd447"))
			node.setup(id, 0.8, false, 1.15, func(_c): pass, func(c): _bei_ci(node, c))
		"bd_fu_rou_you_er":
			node.configure_ultra("腐肉誘餌", Color.html("#90ff58"), Color.html("#d46bff"))
			node.setup(id, 1.05, false, 1.1, func(c): _fu_rou_n(node, c), func(c): _fu_rou_a(node, c))
		"bd_lie_shou_zhi_jue":
			node.configure_ultra("獵手直覺", Color.html("#ffe242"), Color.WHITE)
			node.setup(id, 0.95, false, 1.15, func(_c): pass, func(c): _lie_shou(node, c))
		"bd_ruan_lin":
			node.configure_ultra("軟鱗卸力", Color.html("#78f5ec"), Color.html("#ff8fc2"))
			node.setup(id, 0.8, false, 1.1, func(_c): pass, func(c): _ruan_lin(node, c))
		"bd_shi_fu_zhe":
			node.configure_ultra("食腐者", Color.html("#52f576"), Color.html("#f2f568"))
			node.setup(id, 0.85, false, 1.05, func(_c): pass, func(c): _shi_fu(node, c))
		"bd_da_wei_wang":
			node.configure_ultra("大胃王", Color.html("#ff8c28"), Color.html("#ffe058"))
			node.setup(id, 1.0, false, 1.1, func(c): _da_wei_n(node, c), func(c): _da_wei_a(node, c))
		"bd_ling_min_wei_qi":
			node.configure_ultra("靈敏尾鰭", Color.html("#42f0ff"), Color.html("#d4ffff"), 0.0)
			node.setup(id, 2.5, true, 1.1, func(_c): pass, func(c): _ling_min(node, c))
		"bd_ji_e_nai_shou":
			node.configure_ultra("飢餓耐受", Color.html("#ffe070"), Color.html("#fff5b8"), 0.0)
			node.setup(id, 4.0, true, 1.1, func(c): _ji_e_n(node, c), func(_c): pass)
		_:
			return false
	return true

# --- 具体具象实现 ---

static func _ning_jiao(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var sq := sin(p * PI * 3.0) * exp(-p * 2.5)
	n.px_ring(c, Vector2.ZERO, 40.0 + sq * 12.0, Color(0.44, 0.89, 0.82, 0.9 * fade), 3.5, 24, 0.65 - sq * 0.15)
	for i in 8:
		var a := PI + (n.hrand(i + 3) - 0.5) * 1.9; var d := 22.0 + p * 64.0
		n.px_poly(c, Vector2(-12, 0) + Vector2.from_angle(a) * d, 5.0 * (1.0 - p), 6, a, Color(1.0, 0.56, 0.66, 1.0 - p) if i % 2 == 0 else Color(0.44, 0.89, 0.82, 1.0 - p))

static func _ji_yin(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 14:
		var u := float(i) / 13.0; var y := lerpf(-54.0, 54.0, u); var a := u * PI * 3.0 + p * 8.0; var amp := 24.0 * fade
		var x1 := cos(a) * amp; var x2 := cos(a + PI) * amp
		c.draw_line(n.snap(Vector2(x1, y)), n.snap(Vector2(x2, y)), Color(0.32, 0.94, 0.86, 0.65 * fade), 2.0)
		n.px_poly(c, Vector2(x1, y), 4.5, 6, a, Color(0.32, 0.94, 0.86, fade))
		n.px_poly(c, Vector2(x2, y), 4.5, 6, -a, Color(0.76, 0.43, 1.0, fade))
	for i in 6:
		var a := float(i) * (TAU / 6.0) + p * 4.0; var d := (1.0 - p) * 72.0
		n.px_poly(c, Vector2.from_angle(a) * d, 6.0 * fade, 4, a, Color(1.0, 0.83, 0.28, fade))

static func _xie_ya(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var f := 1.0 - p
	for k in 3:
		n.px_ring(c, Vector2(-24.0 - float(k) * 22.0 - p * 42.0, 0.0), 16.0 + float(k) * 6.0, Color(0.32, 0.96, 1.0, f * 0.9), 3.0, 16, 0.45)
	for i in 12:
		var d := 16.0 + p * (60.0 + n.hrand(i + 9) * 40.0); var s := -1.0 if i % 2 == 0 else 1.0
		n.px_ring(c, Vector2(-d, s * (10.0 + d * 0.25)), 3.0 + float(i % 3), Color(0.78, 0.97, 1.0, f), 2.0, 8)

static func _duo_tou(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var st := int(p * 20.0)
	var heads := [Vector2(-42, -26), Vector2(42, -26), Vector2(0, 40)]
	for i in 3:
		n.px_poly(c, heads[i], 10.0, 6, p * 3.0, Color(0.3, 0.91, 1.0, fade))
	n.px_bolt(c, heads[0], heads[1], 9.0, 3, Color(0.77, 0.36, 1.0, fade), Color.WHITE, 3.0, st)
	n.px_bolt(c, heads[2], heads[1], 9.0, 3, Color(0.3, 0.91, 1.0, fade), Color.WHITE, 3.0, st + 5)

static func _ming_lei(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var st := int(p * 22.0)
	for i in 6:
		var a := float(i) * (TAU / 6.0) + p * 1.5
		n.px_bolt(c, Vector2.from_angle(a) * 18.0, Vector2.from_angle(a) * (40.0 + p * 42.0), 9.0, 3, Color(0.29, 0.91, 1.0, fade), Color.WHITE, 3.0, st + i)

static func _jin_shu(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 6:
		var a := p * TAU + float(i) * (TAU / 6.0); var pos := Vector2(cos(a) * 46.0, sin(a) * 36.0)
		n.px_poly(c, pos, 9.0 * fade, 6, a, Color(0.23, 0.51, 0.96, 0.85 * fade))
		n.px_poly(c, pos, 4.0 * fade, 4, a, Color(1.0, 0.31, 0.41, fade))
	for i in 14:
		var a := float(i) * (TAU / 14.0) + n.hrand(i + 7) * 0.2
		n.px_poly(c, Vector2.from_angle(a) * (44.0 + p * 48.0), 4.5 * (1.0 - p), 3, a + p * 6.0, Color(1.0, 0.67, 0.22, fade))

static func _ye_cha(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var sail := PackedVector2Array([Vector2(-20, -10), Vector2(-12, -52), Vector2(26, -36), Vector2(16, -8)])
	PixelVfxNode.an_quan_tian_chong(c, sail, Color(0.35, 0.12, 0.61, 0.78 * fade))
	c.draw_polyline(sail, Color(1.0, 0.42, 0.35, fade), 3.0)
	n.px_poly(c, Vector2(-2, -30), 4.0 * fade, 4, 0.0, Color(1.0, 0.42, 0.35, fade))
	n.px_poly(c, Vector2(10, -28), 4.0 * fade, 4, 0.0, Color(1.0, 0.42, 0.35, fade))

static func _hua_xiang(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for side in [-1.0, 1.0]:
		var wing := PackedVector2Array([Vector2(18, side * 4.0), Vector2(-8, side * 46.0), Vector2(-34, side * 34.0), Vector2(-10, side * 12.0)])
		PixelVfxNode.an_quan_tian_chong(c, wing, Color(0.44, 0.89, 0.82, 0.48 * env))
		c.draw_polyline(wing, Color(0.9, 1.0, 0.98, 0.9 * env), 2.5)
		var pts := PackedVector2Array()
		for s in 10:
			pts.append(n.snap(Vector2(-34.0 - float(s) * 7.0, side * 34.0 + sin(p * TAU * 2.0 - float(s) * 0.7) * 5.0)))
		c.draw_polyline(pts, Color(0.62, 0.99, 0.94, 0.78 * env), 2.0)

static func _chuan_hai(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	c.draw_line(Vector2(-48, 24), Vector2(48, 24), Color(0.35, 0.78, 1.0, fade), 4.0)
	for i in 5:
		c.draw_arc(Vector2(-34.0 + float(i) * 17.0, 8.0), 32.0 + sin((float(i) / 4.0) * PI) * 14.0, 0.3, PI - 0.3, 10, Color(0.35, 0.78, 1.0, fade), 3.0)
	n.px_poly(c, Vector2(0, -22), 9.0 * fade, 4, p * 4.0, Color(0.71, 0.36, 1.0, fade))

static func _wang_ling(n: PixelVfxNode, c: CanvasItem) -> void:
	var fade := sin(n.get_progress() * PI)
	c.draw_line(Vector2(-28, 0), Vector2(24, 0), Color(0.96, 0.92, 0.83, fade), 4.5)
	for i in 5:
		var bx := -16.0 + float(i) * 9.0
		c.draw_line(Vector2(bx, -13), Vector2(bx, 13), Color(0.96, 0.92, 0.83, fade), 3.0)
	n.px_poly(c, Vector2(16, -2), 4.0 * fade, 6, 0.0, Color(0.35, 0.78, 1.0, fade))

static func _lie_kong_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var fade := sin(n.get_progress() * PI)
	PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([Vector2(-10, -44), Vector2(-2, -12), Vector2(-8, 14), Vector2(-10, 44), Vector2(4, 14), Vector2(8, -14)]), Color(0.07, 0.03, 0.15, 0.92 * fade))

static func _lie_kong_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var fade := sin(n.get_progress() * PI)
	c.draw_polyline(PackedVector2Array([Vector2(-10, -44), Vector2(-2, -12), Vector2(-8, 14), Vector2(-10, 44), Vector2(4, 14), Vector2(8, -14), Vector2(-10, -44)]), Color(0.71, 0.36, 1.0, fade), 3.5)

static func _po_jia(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	for i in 6:
		var a := (n.hrand(i + 21) - 0.5) * 1.8; var d := 18.0 + p * 64.0
		n.px_poly(c, Vector2(22, 0) + Vector2.from_angle(a) * d + Vector2(0, p * p * 24.0), 6.5 * (1.0 - p * 0.5), 6, a + p * 8.0, Color(1.0, 0.71, 0.24, 1.0 - p) if i % 2 == 0 else Color(0.32, 0.94, 0.85, 1.0 - p))

static func _hai_kui(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 7:
		var bx := -18.0 + float(i) * 6.0; var sway := sin(p * TAU * 2.0 + float(i) * 0.9) * 9.0
		var tip := Vector2(bx + float(i - 3) * 7.0 + sway, -36.0 - float(i % 2) * 9.0)
		c.draw_line(Vector2(bx, -10), n.snap(tip), Color(1.0, 0.56, 0.64, 0.92 * fade), 4.0)
		n.px_poly(c, tip, 4.5 * fade, 6, p * 4.0, Color(0.72, 0.94, 0.35, fade))

static func _jin_shen(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var st := int(p * 24.0)
	for i in 5:
		var a := float(i) * (TAU / 5.0) + p * 2.0
		var p0 := Vector2(cos(a) * 24.0, sin(a) * 16.0); var p1 := Vector2(cos(a) * 54.0, sin(a) * 40.0)
		n.px_bolt(c, p0, p1, 7.0, 3, Color(0.72, 0.94, 0.35, fade), Color.WHITE, 2.5, st + i)
		n.px_poly(c, p1, 4.0 * fade, 4, a, Color(0.32, 0.94, 0.91, fade))

static func _she_fa(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for k in [-1.0, 0.0, 1.0]:
		var head := Vector2(18.0 + sin(p * 12.0 + k) * 4.0, -16.0 + k * 13.0)
		c.draw_line(Vector2(-4, -10.0 + k * 5.0), n.snap(head), Color(1.0, 0.42, 0.35, fade), 4.0)
		n.px_poly(c, head, 4.5 * fade, 3, k * 0.3, Color(1.0, 0.42, 0.35, fade))
		n.px_poly(c, head + Vector2(p * 64.0, k * 14.0 + p * p * 18.0), 4.0 * (1.0 - p * 0.4), 6, p * 6.0, Color(0.72, 0.94, 0.35, fade))

static func _shun_feng(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for side in [-1.0, 1.0]:
		var wing := PackedVector2Array([Vector2(-18, 0), Vector2(-44, side * 30.0), Vector2(-30, side * 10.0)])
		PixelVfxNode.an_quan_tian_chong(c, wing, Color(0.91, 1.0, 1.0, 0.72 * env))
		c.draw_polyline(wing, Color(0.44, 0.89, 0.82, env), 2.5)
	for i in 4:
		var u := fposmod(p * 1.5 + float(i) / 4.0, 1.0)
		n.px_rect(c, Vector2(-24.0 - u * 70.0, (float(i) - 1.5) * 12.0), Vector2(26.0, 2.5), Color(0.44, 0.89, 0.82, sin(u * PI) * env))

static func _gu_zhi(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 4:
		n.px_poly(c, Vector2(-14.0 + float(i) * 10.0, -4.0), 11.0 * fade, 6, 0.2, Color(0.95, 0.91, 0.79, 0.88 * fade))
	for i in 8:
		var a := (n.hrand(i + 41) - 0.5) * 2.0
		n.px_poly(c, Vector2.from_angle(a) * (22.0 + p * 50.0), 4.0 * (1.0 - p), 3, a + p * 6.0, Color(0.95, 0.91, 0.79, fade))

static func _lei_yan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var tx := 120.0
	c.draw_line(Vector2(14, -2), Vector2(tx, 0), Color(0.29, 0.85, 0.82, 0.85 * fade), 2.5)
	var rl := lerpf(30.0, 15.0, _ease3(minf(1.0, p / 0.5)))
	c.draw_rect(Rect2(tx - rl, -rl, rl * 2.0, rl * 2.0), Color(1.0, 0.71, 0.24, fade), false, 3.0)
	n.px_poly(c, Vector2(tx, 0), 8.0 * fade, 4, 0.0, Color(1.0, 0.71, 0.24, fade))

static func _you_ming_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 10:
		var a := p * TAU + float(i) * (TAU / 10.0)
		n.px_poly(c, Vector2(cos(a) * 32.0, sin(a) * 18.0), 8.5, 6, a, Color(0.12, 0.23, 0.37, 0.55 * env))

static func _you_ming_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	n.px_poly(c, Vector2(10, -4), 4.0, 4, 0.0, Color(0.37, 0.88, 0.66, env))
	n.px_poly(c, Vector2(-6, -4), 4.0, 4, 0.0, Color(0.37, 0.88, 0.66, env))

static func _xing_zuo(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	var pts := PackedVector2Array()
	for i in 6:
		var a := p * PI + float(i) * (TAU / 6.0)
		pts.append(n.snap(Vector2(cos(a) * 42.0, sin(a) * 28.0)))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(0.42, 0.48, 1.0, 0.85 * env), 2.0)
	for i in 6:
		n.px_poly(c, pts[i], 5.5, 4, p * 4.0 + float(i), Color(1.0, 0.71, 0.24, env))

static func _bao_lie(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress()
	for i in 12:
		var a := float(i) * (TAU / 12.0) + 0.2
		n.px_poly(c, Vector2.from_angle(a) * (14.0 + _ease3(p) * 70.0), 6.5 * (1.0 - p * 0.7), 3, a, Color(1.0, 0.71, 0.24, 1.0 - p) if i % 2 == 0 else Color(0.44, 0.89, 0.82, 1.0 - p))

static func _xian_shan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var env := n.stop_fade
	PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([Vector2(-36,-8),Vector2(-20,-32),Vector2(-9,-19),Vector2(2,-46),Vector2(17,-21),Vector2(28,-30),Vector2(38,-8)]), Color(0.1, 0.2, 0.32, 0.92 * env))

static func _xian_shan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	c.draw_polyline(PackedVector2Array([Vector2(-36,-8),Vector2(-20,-32),Vector2(-9,-19),Vector2(2,-46),Vector2(17,-21),Vector2(28,-30),Vector2(38,-8)]), Color(1.0, 0.71, 0.24, 0.95 * env), 3.0)
	for i in 3:
		n.px_rect(c, Vector2(-22.0 + fposmod(p * 60.0 + float(i) * 22.0, 60.0), -22.0 - float(i) * 8.0), Vector2(16, 3), Color(1.0, 0.88, 0.47, 0.65 * env))

static func _shen_yuan_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var r := lerpf(54.0, 34.0, fade)
	for i in 6:
		var a := float(i) * (TAU / 6.0)
		n.px_poly(c, Vector2(cos(a) * r, sin(a) * r * 0.78), 11.0 * fade, 6, a, Color(0.16, 0.14, 0.32, 0.9 * fade))

static func _shen_yuan_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var r := lerpf(54.0, 34.0, fade)
	for i in 6:
		var a := float(i) * (TAU / 6.0)
		n.px_ring(c, Vector2(cos(a) * r, sin(a) * r * 0.78), 11.0 * fade, Color(0.71, 0.36, 1.0, fade), 2.0, 6)

static func _xing_yu_n(n: PixelVfxNode, c: CanvasItem) -> void:
	n.px_ring(c, Vector2.ZERO, 82.0, Color(0.42, 0.48, 1.0, 0.45 * n.stop_fade), 2.5, 28, 0.72)

static func _xing_yu_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 14:
		var a := p * PI * 0.5 + n.hrand(i + 17) * TAU; var r := 22.0 + n.hrand(i + 29) * 54.0
		var tw := 0.5 + 0.5 * absf(sin(p * TAU * 2.0 + float(i)))
		n.px_poly(c, Vector2(cos(a) * r, sin(a) * r * 0.72), 5.0 * tw * env, 4, a, Color(0.42, 0.48, 1.0, env) if i % 2 == 0 else Color(0.76, 0.43, 1.0, env))

static func _ju_qun(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 4:
		var a := p * TAU + float(i) * (TAU / 4.0); var pos := Vector2(cos(a) * 52.0, sin(a) * 32.0)
		n.px_poly(c, pos, 9.0, 3, cos(a) * 0.25, Color(1.0, 0.71, 0.24, 0.92 * env) if i % 2 == 0 else Color(0.44, 0.89, 0.82, 0.92 * env))

static func _xing_chuan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 8:
		var a := float(i) * (TAU / 8.0) + p
		n.px_poly(c, Vector2.from_angle(a) * (18.0 + p * 60.0), 6.0 * fade, 4, a, Color(0.72, 0.94, 0.35, fade))

static func _ji_guang(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for pair in [[-8.0, Color.html("#b45cff")], [0.0, Color.html("#6fe3d0")], [8.0, Color.WHITE]]:
		var pts := PackedVector2Array()
		for s in 16:
			var u := float(s) / 15.0
			pts.append(n.snap(Vector2(-12.0 - u * 125.0, float(pair[0]) + sin(u * 8.0 - p * 14.0) * 11.0)))
		c.draw_polyline(pts, Color(pair[1].r, pair[1].g, pair[1].b, 0.85 * fade), 6.0 if float(pair[0]) == 0.0 else 3.0)

static func _ying_lin(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([Vector2(26, -30), Vector2(40, 0), Vector2(26, 30), Vector2(16, 0)]), Color(0.32, 0.94, 0.85, 0.72 * fade))
	for i in 6:
		var a := (n.hrand(i + 5) - 0.5) * 1.6
		n.px_poly(c, Vector2(34, 0) + Vector2.from_angle(a) * (p * 50.0), 4.5 * (1.0 - p), 4, a, Color(1.0, 0.83, 0.28, 1.0 - p))

static func _du_ji(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 10:
		var a := float(i) * (TAU / 10.0); var r0 := 22.0; var r1 := 26.0 + fade * 26.0
		var b := Vector2(cos(a) * r0, sin(a) * r0 * 0.72); var t := Vector2(cos(a) * r1, sin(a) * r1 * 0.72)
		var perp := Vector2.from_angle(a).orthogonal() * 4.0
		PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([n.snap(b - perp), n.snap(t), n.snap(b + perp)]), Color(0.72, 0.94, 0.35, 0.9 * fade))

static func _du_xian(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 12:
		var a := -PI * 0.8 + n.hrand(i + 8) * PI * 0.6; var d := 16.0 + p * 60.0
		n.px_poly(c, Vector2(18, 0) + Vector2.from_angle(a) * d + Vector2(0, p * p * 32.0), 4.5 * (1.0 - p * 0.5), 6, a, Color(0.72, 0.94, 0.35, fade))

static func _fan_yao(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var gap := lerpf(30.0, 3.0, minf(1.0, p / 0.35)); var f := 1.0 - p * 0.7
	for side in [-1.0, 1.0]:
		for k in [-1, 0, 1]:
			var tp := Vector2(18.0 + float(k) * 14.0, side * gap)
			PixelVfxNode.an_quan_tian_chong(c, PackedVector2Array([tp + Vector2(-5, side * 14), tp, tp + Vector2(5, side * 14)]), Color(1, 1, 1, f))
	for i in 10:
		var a := n.hrand(i + 15) * TAU
		n.px_poly(c, Vector2(18, 0) + Vector2.from_angle(a) * (p * 56.0), 4.0 * (1.0 - p), 4, a, Color(1.0, 0.22, 0.28, 1.0 - p))

static func _shen_shang(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 10:
		var u := fposmod(p * 2.0 + float(i) / 10.0, 1.0)
		n.px_rect(c, Vector2(26.0 - u * 105.0, (n.hrand(i + 3) - 0.5) * 52.0), Vector2(30, 3), Color(1.0, 0.44, 0.16, sin(u * PI) * 0.9 * env) if i % 2 == 0 else Color(1.0, 0.83, 0.28, sin(u * PI) * 0.9 * env))

static func _tan_shi(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var h := minf(1.0, p / 0.35) * 26.0
	c.draw_line(Vector2(0, 24), Vector2(0, 24.0 - h), Color(0.44, 0.89, 0.82, fade), 3.5)
	if p > 0.2:
		n.px_poly(c, Vector2(-10, 10), 6.5 * fade, 4, -0.5, Color(0.44, 0.89, 0.82, fade))
		n.px_poly(c, Vector2(10, 10), 6.5 * fade, 4, 0.5, Color(0.44, 0.89, 0.82, fade))
		n.px_poly(c, Vector2(0, -10.0 - p * 20.0), 9.0 * fade, 4, 0.0, Color(1.0, 0.71, 0.24, fade))

static func _yin_ni_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for i in 10:
		var u := fposmod(p + float(i) / 10.0, 1.0)
		n.px_rect(c, Vector2(lerpf(-50.0, 50.0, u), 6.0 + sin(u * 6.0 + float(i)) * 10.0), Vector2(28, 9), Color(0.23, 0.36, 0.51, sin(u * PI) * 0.45 * env))

static func _dian_gan(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 3:
		var r := 16.0 + fposmod(p * 2.0 + float(i) * 0.33, 1.0) * 62.0
		c.draw_arc(Vector2(20, 0), r, -0.75, 0.75, 12, Color(0.32, 0.94, 1.0, (1.0 - (r - 16.0) / 62.0) * fade), 2.5)
	n.px_bolt(c, Vector2(22, 0), Vector2(88, 0), 7.0, 3, Color(0.32, 0.94, 1.0, fade), Color.WHITE, 2.5, int(p * 20.0))

static func _xiu_lin(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 14:
		var a := n.hrand(i + 9) * TAU
		n.px_poly(c, Vector2(cos(a) * (16.0 + p * 44.0), sin(a) * (12.0 + p * 32.0) + p * p * 34.0), 5.0 * (1.0 - p * 0.4), 4, a + p * 6.0, Color(0.91, 0.47, 0.16, fade) if i % 2 == 0 else Color(1.0, 0.72, 0.26, fade))

static func _bao_shi(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for side in [-1.0, 1.0]:
		for i in 4:
			n.px_ring(c, Vector2(side * (26.0 + float(i) * 16.0 * minf(1.0, p / 0.4)), 0), 8.0, Color(1.0, 0.78, 0.22, fade), 2.5, 10, 0.55)

static func _bei_ci(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	var tp := Vector2(-60, 24); var hp := tp.lerp(Vector2(60, -22), minf(1.0, p / 0.45))
	c.draw_line(n.snap(tp), n.snap(hp), Color(1.0, 0.28, 0.14, fade), 4.5)
	c.draw_line(n.snap(hp), n.snap(hp + Vector2(-15, -7)), Color(1.0, 0.83, 0.28, fade), 2.5)
	c.draw_line(n.snap(hp), n.snap(hp + Vector2(-9, 13)), Color(1.0, 0.83, 0.28, fade), 2.5)
	if p >= 0.42:
		n.px_poly(c, Vector2.ZERO, 28.0 * sin(((p - 0.42) / 0.58) * PI), 4, -0.38, Color(1.0, 0.83, 0.28, 1.0))

static func _fu_rou_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 8:
		var a := float(i) * (TAU / 8.0) + p * 2.0
		n.px_poly(c, Vector2(cos(a) * 30.0, sin(a) * 16.0 - p * 14.0), 6.5 * fade, 6, a, Color(0.45, 0.2, 0.58, 0.72 * fade) if i % 2 == 0 else Color(0.25, 0.69, 0.35, 0.72 * fade))

static func _fu_rou_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var my := -12.0 + sin(p * PI * 4.0) * 3.0
	n.px_rect(c, Vector2(-1, my), Vector2(18, 12), Color(1.0, 0.47, 0.41, 0.95 * fade))
	n.px_rect(c, Vector2(9, my), Vector2(7, 6), Color(1.0, 0.96, 0.84, fade))
	n.px_ring(c, Vector2(0, my), 22.0 + p * 36.0, Color(0.56, 1.0, 0.35, fade), 2.5, 20, 0.6)

static func _lie_shou(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var lt := _ease3(minf(1.0, p / 0.55))
	var bx := lerpf(60.0, 40.0, lt); var by := lerpf(38.0, 24.0, lt)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var pt := Vector2(sx * bx, sy * by)
			c.draw_line(n.snap(pt), n.snap(pt + Vector2(-sx * 13.0, 0)), Color(1.0, 0.89, 0.26, fade), 3.5)
			c.draw_line(n.snap(pt), n.snap(pt + Vector2(0, -sy * 13.0)), Color(1.0, 0.89, 0.26, fade), 3.5)

static func _ruan_lin(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var r1 := 16.0 + _ease3(p) * 54.0
	n.px_ring(c, Vector2.ZERO, r1, Color(0.47, 0.96, 0.93, fade), 3.5, 20, 0.65)
	n.px_ring(c, Vector2.ZERO, r1 * 0.7, Color(1.0, 0.56, 0.76, fade), 2.5, 16, 0.65)

static func _shi_fu(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for arm in 2:
		for i in 10:
			var rad := lerpf(60.0, 6.0, clampf(p * 0.9 + (float(i) / 10.0) * 0.3, 0.0, 1.0))
			var a := float(arm) * PI + float(i) * 0.4 + p * 6.0
			n.px_poly(c, Vector2(16, 0) + Vector2(cos(a) * rad, sin(a) * rad * 0.7), 3.8 * fade, 4, a, Color(0.95, 0.96, 0.41, fade) if i % 3 == 0 else Color(0.32, 0.96, 0.46, fade))

static func _da_wei_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI); var sw := 1.0 + sin(p * PI) * 0.35
	c.draw_circle(Vector2(0, 6), 24.0 * sw, Color(1.0, 0.55, 0.16, 0.45 * fade))

static func _da_wei_a(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var fade := sin(p * PI)
	for i in 6:
		var cyc := fposmod(p * 1.8 + float(i) * 0.2, 1.0)
		n.px_ring(c, Vector2((n.hrand(i + 7) - 0.5) * 30.0, 14.0 - cyc * 24.0), lerpf(6.0, 2.0, cyc), Color(1.0, 0.88, 0.35, (1.0 - cyc * 0.5) * fade), 2.0, 10)

static func _ling_min(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade
	for lane in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for s in 12:
			var u := float(s) / 11.0
			pts.append(n.snap(Vector2(-24.0 - u * 68.0, lane * (4.0 + u * 12.0) + sin(u * 5.0 - p * TAU * 2.0) * 5.0 * u)))
		c.draw_polyline(pts, Color(0.26, 0.94, 1.0, 0.9 * env), 3.0)

static func _ji_e_n(n: PixelVfxNode, c: CanvasItem) -> void:
	var p := n.get_progress(); var env := n.stop_fade; var br := 1.0 + sin(p * TAU * 2.0) * 0.08
	n.px_ring(c, Vector2.ZERO, 44.0 * br, Color(1.0, 0.88, 0.44, 0.55 * env), 2.5, 22, 0.62)
	for i in 8:
		var a := p * TAU + float(i) * (TAU / 8.0)
		n.px_poly(c, Vector2(cos(a) * 32.0, sin(a) * 19.0), 3.0, 4, a, Color(1.0, 0.96, 0.72, 0.7 * env))
