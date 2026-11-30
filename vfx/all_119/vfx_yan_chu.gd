extends RefCounted
class_name VfxYanChu

## 《深海食纪》批次 2：大招「三拍节奏 + Pixel-VFX-Lab 纯函数硬边像素特效」演出库（Godot 4.7.2）
## 放置路径：res://vfx/all_119/vfx_yan_chu.gd
## 严格遵循改动说明书 §1.5：
##   1.5.1 纯函数单帧绘制：YanChuJieDian 仅凭归一化 phase (0..1) + 确定性 hash 计算全部几何，不存粒子状态
##   1.5.2 五层不透明色板（shell/shadow/mid/bright/core）+ 嵌套多面体，semiAlpha = 0，衰减靠缩小与减数
##   1.5.3 冲击帧：20 道径向 lance 楔形 + 命中剪影 ±2px 错位三连（两帧 variant 0/1 交替）
##   1.5.4 完整 9 项原语：shock_ring / bolt / needle / vortex_pull / pillar_erupt / crystal_dust / spark_fan / wave_wall / bouncing_shards
##   1.5.5 预留 jie_pai 节拍表参数位（当前只挂视觉）
##   1.5.6 双层 z_index 分层：后景/蓄力层低于鱼，前景/冲击帧层高于鱼（默认 -1 / +2，可在接线时按 yu.gd 区间微调）

# ==============================================================================
# §1.5.2 三套深海基色板（五层固定槽位，全部不透明 alpha = 1.0）
# ==============================================================================
static func zhi_se_ban(shell_h: String, shadow_h: String, mid_h: String, bright_h: String, core_h: String) -> Dictionary:
	return {
		"shell": Color.html(shell_h),
		"shadow": Color.html(shadow_h),
		"mid": Color.html(mid_h),
		"bright": Color.html(bright_h),
		"core": Color.html(core_h),
	}

static func se_ban_shui() -> Dictionary:
	return zhi_se_ban("#263653", "#3b5782", "#3f95c2", "#7fe0e6", "#e5fdff")

static func se_ban_an() -> Dictionary:
	return zhi_se_ban("#342744", "#63437c", "#a45fb6", "#eb9cd6", "#ffdaf1")

static func se_ban_huo() -> Dictionary:
	return zhi_se_ban("#422a3c", "#7c3842", "#db5839", "#ff9d50", "#fff2bc")

## 从基色板按目标色相做变奏（保持五层明度/饱和度对比）
static func bian_zou_se_ban(ji_ban: Dictionary, zhu_se: Color) -> Dictionary:
	var h := zhu_se.h
	return {
		"shell": Color.from_hsv(fposmod(h + 0.04, 1.0), ji_ban["shell"].s, ji_ban["shell"].v, 1.0),
		"shadow": Color.from_hsv(fposmod(h + 0.02, 1.0), ji_ban["shadow"].s, ji_ban["shadow"].v, 1.0),
		"mid": Color.from_hsv(h, maxf(0.85, zhu_se.s), maxf(0.90, zhu_se.v), 1.0),
		"bright": Color.from_hsv(fposmod(h - 0.02, 1.0), ji_ban["bright"].s, ji_ban["bright"].v, 1.0),
		"core": Color.from_hsv(fposmod(h - 0.03, 1.0), ji_ban["core"].s, ji_ban["core"].v, 1.0),
	}

## 逐技配置表（待读取 zhang_ben.gd 的 ZHI_BIAN_FAN_WEI 与技能 .tres 后填入 14 条精确配置）
const DA_ZHAO_YAN_CHU_BIAO := {}

# ==============================================================================
# §1.5.1 确定性哈希（严格对照 pixel-vfx-lab，禁止 randi/randf）
# ==============================================================================
static func hash01(i: int, seed_val: int = 0) -> float:
	var n: int = ((i + 1) * 0x9e3779b1) ^ ((seed_val + 1) * 0x85ebca6b)
	n = n & 0xffffffff
	n = ((n ^ (n >> 16)) * 0x21f0aaad) & 0xffffffff
	n = (n ^ (n >> 15)) & 0xffffffff
	return float(n) / 4294967296.0

static func range01(x: float, a: float, b: float) -> float:
	return clampf((x - a) / maxf(0.0001, b - a), 0.0, 1.0)

static func ease3(p: float) -> float:
	var u := clampf(p, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 3.0)

## 快出慢收冲击波半径曲线（前 30% 时间走 70% 半径，后 70% 时间走 30% 半径）
static func ji_suan_ban_jing(t: float, r_max: float = 110.0) -> float:
	var u := clampf(t, 0.0, 1.0)
	if u <= 0.3:
		return r_max * (0.70 * (u / 0.3))
	return r_max * (0.70 + 0.30 * ((u - 0.3) / 0.7))

# ==============================================================================
# §1.5.2 & §1.5.4 归一化顶点与 9 项纯函数硬边原语
# ==============================================================================
const LANCE_PTS: Array[Vector2] = [
	Vector2(-1.0, -0.18), Vector2(0.33, -0.46), Vector2(1.0, 0.0),
	Vector2(0.32, 0.43), Vector2(-0.69, 0.26),
]
const GEM_PTS: Array[Vector2] = [
	Vector2(-1.0, 0.25), Vector2(-0.41, -1.0), Vector2(0.42, -0.86),
	Vector2(1.0, -0.12), Vector2(0.43, 0.8), Vector2(-0.21, 1.0),
]
const BLADE_PTS: Array[Vector2] = [
	Vector2(-1.0, 0.36), Vector2(-0.64, -0.42), Vector2(0.17, -0.7),
	Vector2(1.0, -0.13), Vector2(0.47, 0.02), Vector2(-0.23, 0.35), Vector2(-0.71, 0.75),
]
const FLARE_PTS: Array[Vector2] = [
	Vector2(1.0, 0.0), Vector2(0.155, 0.155), Vector2(0.0, 1.0), Vector2(-0.155, 0.155),
	Vector2(-1.0, 0.0), Vector2(-0.155, -0.155), Vector2(0.0, -1.0), Vector2(0.155, -0.155),
]

static func _xform(pts: Array[Vector2], pos: Vector2, rx: float, ry: float, ang: float = 0.0) -> PackedVector2Array:
	var ca := cos(ang)
	var sa := sin(ang)
	var out := PackedVector2Array()
	for pt in pts:
		var dx := pt.x * rx
		var dy := pt.y * ry
		out.append(Vector2(roundf(pos.x + dx * ca - dy * sa), roundf(pos.y + dx * sa + dy * ca)))
	return out

static func facets(c: CanvasItem, pts: Array[Vector2], pos: Vector2, rx: float, ry: float, ang: float, pal: Dictionary) -> void:
	# 3px 以下不画：整数取整会把顶点挤成退化多边形（triangulation failed 刷 ERROR，门禁判红）
	if rx < 3.0 or ry < 3.0:
		return
	c.draw_colored_polygon(_xform(pts, pos, rx + 2.0, ry + 2.0, ang), pal["shell"])
	c.draw_colored_polygon(_xform(pts, pos, rx, ry, ang), pal["mid"])
	c.draw_colored_polygon(_xform(pts, pos - Vector2(1.0, 1.0), rx * 0.72, ry * 0.69, ang), pal["bright"])
	c.draw_colored_polygon(_xform(pts, pos - Vector2(1.0, 1.0), rx * 0.39, ry * 0.39, ang), pal["core"])

static func ribbon(c: CanvasItem, pts: PackedVector2Array, width: float, pal: Dictionary) -> void:
	if pts.size() < 2 or width < 1.0:
		return
	c.draw_polyline(pts, pal["shell"], width + 4.0)
	c.draw_polyline(pts, pal["mid"], width)
	c.draw_polyline(pts, pal["bright"], maxf(1.0, width * 0.43))

# 原语 1: shockRing（三笔画环：6px 壳 / 3px 面 / 1px 亮）
static func shock_ring(c: CanvasItem, pos: Vector2, rx: float, ry: float, pal: Dictionary, sides: int = 24, tilt: float = 0.0) -> void:
	if rx < 2.0 or ry < 2.0:
		return
	var ca := cos(tilt)
	var sa := sin(tilt)
	var pts := PackedVector2Array()
	for i in sides + 1:
		var a := (float(i) / float(sides)) * TAU
		var dx := cos(a) * rx
		var dy := sin(a) * ry
		pts.append(Vector2(roundf(pos.x + dx * ca - dy * sa), roundf(pos.y + dx * sa + dy * ca)))
	c.draw_polyline(pts, pal["shell"], 6.0)
	c.draw_polyline(pts, pal["mid"], 3.0)
	c.draw_polyline(pts, pal["bright"], 1.0)

# 原语 2: bolt（8 段 hash 折线 ribbon 画闪电）
static func bolt(c: CanvasItem, a: Vector2, b: Vector2, seed_val: int, pal: Dictionary, width: float = 4.0) -> void:
	var pts := PackedVector2Array([a.round()])
	for i in range(1, 8):
		var t := float(i) / 8.0
		var j := (hash01(i, seed_val) - 0.5) * 36.0
		pts.append(Vector2(roundf(lerpf(a.x, b.x, t) + j * 0.34), roundf(lerpf(a.y, b.y, t) + j)))
	pts.append(b.round())
	ribbon(c, pts, width, pal)

# 原语 3: needle（beamPierce 式长矛嵌套多面体）
static func needle(c: CanvasItem, pos: Vector2, length: float, width: float, ang: float, pal: Dictionary) -> void:
	facets(c, LANCE_PTS, pos, length, width, ang, pal)

# 原语 4: vortexPull（5 条螺旋 ribbon 向圆心收拢 + 确定性聚能粒子）
static func vortex_pull(c: CanvasItem, pos: Vector2, prep: float, pal: Dictionary, max_r: float = 116.0) -> void:
	var p := clampf(prep, 0.0, 1.0)
	# 5 条克制细螺旋线随 prep 收进圆心
	var arm_r := lerpf(max_r, 14.0, p * p)
	for arm in 5:
		var pts := PackedVector2Array()
		var base_a := (float(arm) / 5.0) * TAU + p * 3.2
		for s in 8:
			var u := float(s) / 7.0
			var rad := lerpf(arm_r * 0.28, arm_r, u)
			var ang := base_a + u * 1.45
			pts.append(Vector2(roundf(pos.x + cos(ang) * rad), roundf(pos.y + sin(ang) * rad)))
		c.draw_polyline(pts, pal["shell"], 3.0)
		c.draw_polyline(pts, pal["mid"], 1.5)
	# 20 粒 1-2px 硬边聚能粒随 prep 单调向施法点收拢
	for i in 20:
		var t0 := (float(i) / 20.0) * 0.62
		if p < t0:
			continue
		var loc := clampf((p - t0) / maxf(0.15, 1.0 - t0), 0.0, 1.0)
		var ang := hash01(i, 101) * TAU + loc * 0.65
		var r0 := lerpf(54.0, max_r, hash01(i, 102))
		var r := r0 * (1.0 - loc * loc)
		var pt := Vector2(roundf(pos.x + cos(ang) * r), roundf(pos.y + sin(ang) * r))
		var sz := 2.0 if hash01(i, 103) > 0.45 else 1.0
		c.draw_rect(Rect2(pt - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), pal["bright"] if i % 3 == 0 else pal["mid"])

# 原语 5: pillarErupt（竖列 needle，sin(PI * age) 起伏）
static func pillar_erupt(c: CanvasItem, pos: Vector2, age: float, pal: Dictionary, count: int = 5) -> void:
	var env := sin(clampf(age, 0.0, 1.0) * PI)
	if env <= 0.04:
		return
	for i in count:
		var ox := (float(i) - float(count - 1) * 0.5) * 24.0
		var h := (34.0 + hash01(i, 211) * 38.0) * env
		needle(c, pos + Vector2(ox, -h * 0.5), h, 7.0 * env + 1.0, -PI * 0.5, pal)

# 原语 6: crystalDust（碎片沿 hash 角度散开、19*t*t 重力下坠、尺寸随 t 缩小）
static func crystal_dust(c: CanvasItem, pos: Vector2, age: float, count: int, seed_val: int, pal: Dictionary, reach: float = 98.0, suck_back: bool = true) -> void:
	for i in count:
		var t := range01(age, hash01(i, seed_val + 1) * 0.18, 0.72 + hash01(i, seed_val + 2) * 0.28)
		if t <= 0.0 or t >= 1.0:
			continue
		var ang := hash01(i, seed_val) * TAU
		var r_peak := reach * (0.3 + hash01(i, seed_val + 3) * 0.7)
		var pt := pos
		if suck_back and t > 0.6:
			var u := (t - 0.6) / 0.4
			var peak_p := pos + Vector2(cos(ang) * r_peak, sin(ang) * r_peak * 0.71 + 19.0)
			pt = peak_p.lerp(pos, u * u)
		else:
			var u := (t / 0.6) if suck_back else t
			var d := ease3(u) * r_peak
			pt = pos + Vector2(cos(ang) * d, sin(ang) * d * 0.71 + 19.0 * u * u)
		var sz := (1.0 - t) * (2.5 + hash01(i, seed_val + 4) * 5.0)
		facets(c, GEM_PTS, pt, sz * 0.63, sz, ang + 5.0 * t, pal)

# 原语 7: sparkFan（needle 扇形喷射，前 60% 炸开 + 后 40% 吸回）
static func spark_fan(c: CanvasItem, pos: Vector2, angle: float, spread: float, age: float, count: int, pal: Dictionary, reach: float = 92.0) -> void:
	var a_cl := clampf(age, 0.0, 1.0)
	if a_cl <= 0.0 or a_cl >= 1.0:
		return
	for i in count:
		var a := angle + (hash01(i, 18) - 0.5) * spread
		var r_peak := 14.0 + hash01(i, 23) * reach
		var d := ease3(a_cl / 0.6) * r_peak if a_cl <= 0.6 else lerpf(r_peak, 0.0, pow((a_cl - 0.6) / 0.4, 2.0))
		var length := (6.0 + hash01(i, 27) * 12.0) * (1.0 - a_cl)
		needle(c, pos + Vector2(cos(a) * d, sin(a) * d), length, 2.0 * (1.0 - a_cl) + 1.0, a, pal)

# 原语 8: waveWall（锯齿水墙多面体）
static func wave_wall(c: CanvasItem, pos: Vector2, width: float, height: float, tick: int, pal: Dictionary, teeth: int = 11) -> void:
	if width < 4.0 or height < 4.0:
		return
	var pts: Array[Vector2] = [Vector2(-1.0, 0.0)]
	for i in teeth + 1:
		var u := float(i) / float(teeth)
		var ridge := 0.23 + 0.77 * sin(u * PI)
		var h_fac := 0.43 if (i % 2 == 1) else (0.88 + hash01(i, tick) * 0.12)
		pts.append(Vector2(2.0 * u - 1.0, -h_fac * ridge))
	pts.append(Vector2(1.0, 0.0))
	pts.append(Vector2(0.47, 0.11))
	pts.append(Vector2(-0.61, 0.08))
	c.draw_colored_polygon(_xform(pts, pos, width + 3.0, height + 3.0), pal["shell"])
	c.draw_colored_polygon(_xform(pts, pos, width, height), pal["mid"])
	c.draw_colored_polygon(_xform(pts, pos + Vector2(4.0, -4.0), width * 0.89, height * 0.74), pal["bright"])
	c.draw_colored_polygon(_xform(pts, pos + Vector2(2.0, -5.0), width * 0.69, height * 0.39), pal["core"])

# 原语 9: bouncingShards（落地弹跳碎片）
static func bouncing_shards(c: CanvasItem, pos: Vector2, floor_y: float, age: float, count: int, seed_val: int, pal: Dictionary) -> void:
	for i in count:
		var t := range01(age, hash01(i, seed_val) * 0.14, 0.74 + hash01(i, seed_val + 9) * 0.26)
		if t <= 0.0 or t >= 1.0:
			continue
		var jump := absf(sin(t * TAU * 1.3)) * (1.0 - t) * (floor_y - pos.y + 28.0)
		var px := pos.x + (hash01(i, seed_val + 1) - 0.5) * 200.0 * t
		var py := lerpf(pos.y, floor_y - 3.0, ease3(t)) - jump
		var sz := (1.0 - t) * (3.5 + hash01(i, seed_val + 2) * 6.5)
		facets(c, GEM_PTS, Vector2(px, py), sz * 0.63, sz, float(i) + t * 6.0, pal)

# §1.5.3 冲击帧：20 根径向 lance 楔形 + 命中剪影 ±2px 水平错位三连（variant 0/1 交替）
static func impact_frame(c: CanvasItem, pos: Vector2, variant: int, pal: Dictionary, strength: float = 1.0) -> void:
	var plate: Color = pal["shadow"] if variant == 1 else pal["shell"]
	var face: Color = pal["core"] if variant == 1 else pal["shadow"]
	var count := int(round(20.0 * strength))
	for i in count:
		var a := (float(i) / float(max(1, count))) * TAU + hash01(i, 97) * 0.18
		var length := 8.0 + hash01(i, 43) * 30.0
		var rad := 46.0 + hash01(i, 93) * 125.0
		var wpos := pos + Vector2(cos(a) * rad, sin(a) * rad * 0.62)
		var wcol: Color = (pal["core"] if variant == 1 else pal["bright"]) if (i % 3 == 0) else plate
		c.draw_colored_polygon(_xform(LANCE_PTS, wpos, length, 2.0 + float(i % 4), a), wcol)
	# ±2px 三层水平错位剪影（-2px 亮色 / +2px 中色 / 0px 芯色）
	c.draw_colored_polygon(_xform(FLARE_PTS, pos + Vector2(-2.0, 0.0), 56.0, 48.0, 0.2), pal["shadow"] if variant == 1 else pal["bright"])
	c.draw_colored_polygon(_xform(FLARE_PTS, pos + Vector2(2.0, 0.0), 56.0, 48.0, 0.2), pal["mid"] if variant == 1 else pal["core"])
	c.draw_colored_polygon(_xform(FLARE_PTS, pos, 56.0, 48.0, 0.2), face)


# ==============================================================================
# §3.1 静态便捷入口（兼容 qi_dong 与分拍接口）
# ==============================================================================
static func qi_dong(shu: Node, dian: Vector2, se_ban: Dictionary, yang_shi: Dictionary = {}, shi_chang: float = 2.5, jie_pai: Array = []) -> YanChuJieDian:
	if shu == null:
		return null
	var jie_dian := YanChuJieDian.new()
	jie_dian.name = "VfxYanChuJieDian"
	jie_dian.se_ban = se_ban if not se_ban.is_empty() else se_ban_shui()
	jie_dian.chong_ji_yang_shi = yang_shi.get("yang_shi", "dan_huan")
	jie_dian.yu_yun_li_zi = yang_shi.get("li_zi_xing", "crystal_dust")
	jie_dian.zong_shi_chang = maxf(0.2, shi_chang)
	jie_dian.jie_pai = jie_pai
	jie_dian.process_mode = Node.PROCESS_MODE_ALWAYS
	shu.add_child(jie_dian)
	jie_dian.global_position = dian  # 必须入树后再设：不在树里 global_position 不生效
	return jie_dian


# ==============================================================================
# §1.5.1 纯函数单帧绘制演出节点（不存粒子状态，同 phase 必出同几何）
# 双层 z_index：_hou_jing_ceng（低于鱼，蓄力/后景环） + _qian_jing_ceng（高于鱼，冲击帧/前景余韵）
# ==============================================================================
class YanChuJieDian extends Node2D:
	## 整招归一化进度 0..1（0~0.60 蓄力拍 1.5s，0.58~0.62 冲击拍 2 帧，0.60~1.0 余韵拍 1.0s）
	var phase: float = 0.0
	var se_ban: Dictionary = {}
	var chong_ji_yang_shi: String = "dan_huan" # dan_huan | shuang_huan | wave_wall | liu_xiang
	var yu_yun_li_zi: String = "crystal_dust"  # crystal_dust | spark_fan | qi_pao | bouncing_shards
	var zong_shi_chang: float = 2.5
	var zi_dong_tui_jin: bool = true
	var jie_pai: Array = [] # 预留音效节拍表参数位

	## §1.5.6 分层 z_index（实测鱼本体 z=0、技能特效层 4-6：蓄力/背景低于鱼，冲击帧/前景高于特效层）
	var hou_jing_z: int = -3
	var qian_jing_z: int = 7

	var _shang_ci_ms: int = 0
	var _yi_yong_qiang_zhong: float = 0.0
	var _yu_yun_jin_du: float = 0.0
	var _hou_jing_ceng: _CengDraw
	var _qian_jing_ceng: _CengDraw

	class _CengDraw extends Node2D:
		var zhu: YanChuJieDian
		var shi_qian_jing: bool = false
		func _draw() -> void:
			if zhu:
				zhu._hua_ceng(self, shi_qian_jing)

	func _ready() -> void:
		if se_ban.is_empty():
			se_ban = VfxYanChu.se_ban_shui()
		_shang_ci_ms = Time.get_ticks_msec()
		_hou_jing_ceng = _CengDraw.new()
		_hou_jing_ceng.name = "HouJingCeng"
		_hou_jing_ceng.zhu = self
		_hou_jing_ceng.shi_qian_jing = false
		_hou_jing_ceng.z_index = hou_jing_z
		add_child(_hou_jing_ceng)

		_qian_jing_ceng = _CengDraw.new()
		_qian_jing_ceng.name = "QianJingCeng"
		_qian_jing_ceng.zhu = self
		_qian_jing_ceng.shi_qian_jing = true
		_qian_jing_ceng.z_index = qian_jing_z
		add_child(_qian_jing_ceng)

	## 外部手动驱动纯函数帧（用于 headless 确定性测试）
	func she_phase(p: float) -> void:
		phase = clampf(p, 0.0, 1.0)
		_yu_yun_jin_du = VfxYanChu.range01(phase, 0.60, 1.0)
		if _hou_jing_ceng:
			_hou_jing_ceng.queue_redraw()
		if _qian_jing_ceng:
			_qian_jing_ceng.queue_redraw()

	## 纯函数几何采样接口（供 §4 断言 1/3/4 校验：同 phase 必返回完全一致的几何数据）
	func cai_yang_xu_li_ju_li(p_override: float = -1.0) -> float:
		var p := phase if p_override < 0.0 else p_override
		var prep := VfxYanChu.range01(p, 0.0, 0.60)
		var zong := 0.0
		var ji_shu := 0
		for i in 20:
			var t0 := (float(i) / 20.0) * 0.62
			if prep < t0:
				continue
			var loc := clampf((prep - t0) / maxf(0.15, 1.0 - t0), 0.0, 1.0)
			var r0 := lerpf(54.0, 116.0, VfxYanChu.hash01(i, 102))
			zong += r0 * (1.0 - loc * loc)
			ji_shu += 1
		return zong / float(max(1, ji_shu))

	func _process(_delta: float) -> void:
		if not zi_dong_tui_jin:
			return
		var xian_zai_ms := Time.get_ticks_msec()
		var dt := clampf(float(xian_zai_ms - _shang_ci_ms) / 1000.0, 0.0, 0.05)
		_shang_ci_ms = xian_zai_ms
		_yi_yong_qiang_zhong += dt
		phase = clampf(_yi_yong_qiang_zhong / zong_shi_chang, 0.0, 1.0)
		if phase >= 0.60:
			# 余韵拍随 Engine.time_scale 同步推进
			_yu_yun_jin_du = clampf(_yu_yun_jin_du + dt * Engine.time_scale / maxf(0.1, zong_shi_chang * 0.40), 0.0, 1.0)
		if _hou_jing_ceng:
			_hou_jing_ceng.queue_redraw()
		if _qian_jing_ceng:
			_qian_jing_ceng.queue_redraw()
		# 墙钟到点还不够：余韵拍乘 time_scale 跟坡道，慢放期间走得慢，演完才收（否则余韵被腰斩）
		if _yi_yong_qiang_zhong >= zong_shi_chang and _yu_yun_jin_du >= 1.0:
			queue_free()

	func _hua_ceng(c: CanvasItem, shi_qian_jing: bool) -> void:
		var prep := VfxYanChu.range01(phase, 0.0, 0.60)
		var wave_t := VfxYanChu.range01(phase, 0.58, 0.74)
		var age := _yu_yun_jin_du if zi_dong_tui_jin else VfxYanChu.range01(phase, 0.60, 1.0)

		if not shi_qian_jing:
			# 后景层（z 低于鱼）：蓄力拍收拢 + 冲击波外环 / 水墙
			if phase < 0.60:
				VfxYanChu.vortex_pull(c, Vector2.ZERO, prep, se_ban, 116.0)
			if wave_t > 0.0 and wave_t < 1.0:
				var r := VfxYanChu.ji_suan_ban_jing(wave_t, 110.0)
				var shrink := 1.0 if wave_t < 0.8 else clampf(1.0 - (wave_t - 0.8) / 0.2, 0.0, 1.0)
				if chong_ji_yang_shi == "wave_wall":
					VfxYanChu.wave_wall(c, Vector2(0.0, 24.0), r * 0.85 * shrink, 64.0 * shrink, int(wave_t * 10.0), se_ban, 11)
				elif chong_ji_yang_shi == "shuang_huan":
					VfxYanChu.shock_ring(c, Vector2.ZERO, r * shrink, r * 0.72 * shrink, se_ban, 28, -0.1)
					VfxYanChu.shock_ring(c, Vector2.ZERO, r * 0.68 * shrink, r * 0.50 * shrink, se_ban, 22, 0.1)
				elif chong_ji_yang_shi == "liu_xiang":
					for i in 6:
						var ang := (float(i) / 6.0) * TAU
						VfxYanChu.needle(c, Vector2.from_angle(ang) * (r * 0.62), 26.0 * shrink, 4.5 * shrink, ang, se_ban)
					VfxYanChu.shock_ring(c, Vector2.ZERO, r * 0.72 * shrink, r * 0.72 * shrink, se_ban, 24, 0.0)
				else:
					VfxYanChu.shock_ring(c, Vector2.ZERO, r * shrink, r * shrink, se_ban, 28, 0.0)
			return

		# 前景层（z 高于鱼）：冲击拍两帧错位剪影（phase 0.58~0.62） + 余韵拍先炸后收粒子
		if phase >= 0.58 and phase < 0.62:
			var variant := 0 if phase < 0.60 else 1
			VfxYanChu.impact_frame(c, Vector2.ZERO, variant, se_ban, 1.0)
			return

		if phase >= 0.60 and age < 1.0:
			if yu_yun_li_zi == "spark_fan":
				VfxYanChu.spark_fan(c, Vector2.ZERO, 0.0, TAU, age, 16, se_ban, 96.0)
			elif yu_yun_li_zi == "bouncing_shards":
				VfxYanChu.bouncing_shards(c, Vector2.ZERO, 52.0, age, 16, 41, se_ban)
			elif yu_yun_li_zi == "qi_pao":
				for i in 14:
					var t := VfxYanChu.range01(age, VfxYanChu.hash01(i, 301) * 0.18, 0.78 + VfxYanChu.hash01(i, 302) * 0.22)
					if t <= 0.0 or t >= 1.0:
						continue
					var ang := VfxYanChu.hash01(i, 303) * TAU
					var r_peak := 38.0 + VfxYanChu.hash01(i, 304) * 62.0
					var pt := Vector2.from_angle(ang) * (VfxYanChu.ease3(t / 0.6) * r_peak if t <= 0.6 else lerpf(r_peak, 0.0, pow((t - 0.6) / 0.4, 2.0))) + Vector2(0.0, -24.0 * t)
					var br := (1.0 - t) * 7.5 + 1.5
					VfxYanChu.shock_ring(c, pt, br, br, se_ban, 10, 0.0)
			else:
				VfxYanChu.crystal_dust(c, Vector2.ZERO, age, 18, 61, se_ban, 102.0, true)
