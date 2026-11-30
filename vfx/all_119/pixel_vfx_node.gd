extends Node2D
class_name PixelVfxNode

## 《深海食纪》程序化像素特效核心基类（Godot 4.7.2）
## 特性：
## 1. 全绘制坐标自动对齐 pixel_snap 网格，保持硬边 16-bit 像素风
## 2. 内置 _add_layer（Additive 叠亮层）与主节点（Normal 实体层），深海暗蓝底色下不发黑
## 3. 支持一次性播放自动 queue_free() 与常驻循环（loop = true）平滑淡出 stop_vfx()
## 4. 2026-11-28 手感升级（不推翻上面的架构，只在基类加能力）：
##    · HDR 超亮白芯：px_star / px_bolt 的核心自动提到辉光阈值以上（bai_xin）
##    · 散热色阶跳变 px_ramp + 像素蚀刻消散 px_dissolve / 全节点尾段自动破碎消散
##    · 残影（can_ying_zhen）+ 起始涂抹帧（tu_mo_zhen）+ 6 点历史轨迹像素丝带

@export var pixel_snap: float = 2.0
@export var vfx_id: String = ""
@export var duration: float = 1.0
@export var loop: bool = false
@export var effect_scale: float = 1.0

var elapsed: float = 0.0
var stopping: bool = false
var stop_fade: float = 1.0
var seed_val: int = 0
var _draw_normal_cb: Callable
var _draw_add_cb: Callable
var _add_layer: _PixelVfxCeng

# ---- 2026-11-28 手感升级 ----
const HDR_BAI_XIN := Color(2.2, 2.0, 1.4)  # 超亮白芯：RGB 都在 WorldEnvironment 辉光阈值（1.0）以上，核心真正「发烫」
const RE_LIE_HUO: Array[Color] = [  # 散热色阶 · 火：炽白 → 明金 → 橙红 → 暗烬（硬跳变，不插值）
	Color(1.0, 0.98, 0.9), Color(1.0, 0.8, 0.3), Color(1.0, 0.4, 0.12), Color(0.3, 0.1, 0.08),
]
const RE_LIE_DIAN: Array[Color] = [  # 散热色阶 · 电：白 → 电青 → 深紫 → 暗紫
	Color(1.0, 1.0, 1.0), Color(0.4, 0.95, 1.0), Color(0.55, 0.3, 1.0), Color(0.12, 0.05, 0.3),
]
const LI_SHI_DIAN := 6  # 历史轨迹点数：每帧记一笔（世界位置 + 进度时间）
const XIAO_RONG_QI_SHI := 0.78  # 单次特效从进度 78% 起进入像素块破碎消散（循环特效只在 stop_vfx 后）
const TU_MO_BEI := 1.8  # 涂抹帧：起始沿运动方向（本节点 +x）拉长的倍数
const XIAO_RONG_KUAI := 3.0  # 消散像素块 = pixel_snap × 3 屏幕像素
const XIAO_RONG_ZHE_SE := preload("res://vfx/all_119/shaders/xiang_su_xiao_rong.gdshader")
const XIAO_RONG_ZHE_SE_JIA := preload("res://vfx/all_119/shaders/xiang_su_xiao_rong_jia.gdshader")

static var _xiao_rong_cai: ShaderMaterial = null  # 全项目共用一份（参数走 instance uniform）
static var _xiao_rong_cai_jia: ShaderMaterial = null

var can_ying_zhen := 0  # > 0 = 开残影：两道，分别滞后 2 帧 / 4 帧，按散热色阶染色（bind 里按需打开）
var tu_mo_zhen := 0  # > 0 = 起始涂抹帧数：这几帧沿运动方向拉长 1.8 倍（bind 里按需打开）
var re_lie := 0  # 残影用的散热色阶：0 = 火（RE_LIE_HUO）/ 1 = 电（RE_LIE_DIAN）
var xiao_rong_kai := true  # 尾段像素块破碎消散总开关
var xiao_rong := 0.0  # 当前已消散比例 0~1（纯逻辑量，测试可直接读）
var _li_shi: Array[Dictionary] = []  # 历史轨迹：[{wei: 世界位置, shi: 进度时间}]，最多 LI_SHI_DIAN 笔
var _can_ying: Array[Node2D] = []
var _zhen_hao := 0  # 进树后走过的帧数（涂抹帧计时用）
var _biao_ding: Transform2D  # 第 1 帧的原始变换（涂抹结束原样还回去）
var _ji_biao_ding := false
var _tu_mo_wan := false
var _add_cai: CanvasItemMaterial


class _PixelVfxCeng extends Node2D:
	# 绘制层：yong_add = 叠亮层；tui_shi >= 0 = 把进度时间拨回历史点再画（残影用）
	var zhu: PixelVfxNode
	var yong_add := false
	var tui_shi := -1.0

	func _draw() -> void:
		if zhu == null:
			return
		var e := zhu.elapsed
		if tui_shi >= 0.0:
			zhu.elapsed = tui_shi
		var cb := zhu._draw_add_cb if yong_add else zhu._draw_normal_cb
		if cb.is_valid():
			cb.call(self)
		zhu.elapsed = e


class _PixelVfxCanYing extends Node2D:
	# 残影：按 zhen 帧前的历史点把本体重画一遍（位置和进度都回到那一刻），颜色由 modulate 按散热色阶染
	var zhu: PixelVfxNode
	var zhen := 2
	var _ceng: _PixelVfxCeng

	func _ready() -> void:
		_ceng = _PixelVfxCeng.new()
		_ceng.zhu = zhu
		_ceng.yong_add = true
		_ceng.material = PixelVfxNode.xin_add_cai()
		add_child(_ceng)

	func geng_xin() -> void:
		# 每帧由本体推进度后调用：回到 zhen 帧前的位置，并让两层都按那一刻的进度时间重画
		var dian: Dictionary = zhu.qu_li_shi(zhen)
		if dian.is_empty():
			return  # 历史还不够：这道残影先不画
		position = zhu.to_local(dian["wei"])
		_ceng.tui_shi = float(dian["shi"])
		queue_redraw()
		_ceng.queue_redraw()

	func _draw() -> void:
		if zhu == null or zhu._draw_normal_cb == null:
			return
		var e := zhu.elapsed
		if _ceng.tui_shi >= 0.0:
			zhu.elapsed = _ceng.tui_shi
		if zhu._draw_normal_cb.is_valid():
			zhu._draw_normal_cb.call(self)
		zhu.elapsed = e


static func xin_add_cai() -> CanvasItemMaterial:
	# 叠亮材质：每个绘制层各一份（CanvasItemMaterial 不可跨不同混合需求的节点复用语义）
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return mat


static func xiao_rong_cai(jia: bool) -> ShaderMaterial:
	# 消散材质（懒建、共用）：jia = true 取叠亮版
	if jia:
		if _xiao_rong_cai_jia == null:
			_xiao_rong_cai_jia = ShaderMaterial.new()
			_xiao_rong_cai_jia.shader = XIAO_RONG_ZHE_SE_JIA
		return _xiao_rong_cai_jia
	if _xiao_rong_cai == null:
		_xiao_rong_cai = ShaderMaterial.new()
		_xiao_rong_cai.shader = XIAO_RONG_ZHE_SE
	return _xiao_rong_cai


func _ready() -> void:
	seed_val = randi()
	scale = Vector2.ONE * effect_scale
	_li_shi.clear()
	_add_cai = xin_add_cai()
	_add_layer = _PixelVfxCeng.new()
	_add_layer.zhu = self
	_add_layer.yong_add = true
	_add_layer.material = _add_cai
	add_child(_add_layer)
	if can_ying_zhen > 0:
		# 两道残影：近的一道滞后 2 帧（色阶第 2 档）、远的一道滞后 4 帧（色阶第 3 档）
		var lie := RE_LIE_DIAN if re_lie == 1 else RE_LIE_HUO
		for k in 2:
			var ying := _PixelVfxCanYing.new()
			ying.name = "CanYing%d" % k
			ying.zhu = self
			ying.zhen = can_ying_zhen * (k + 1)
			var se: Color = lie[k + 1]
			ying.modulate = Color(se.r, se.g, se.b, 0.45 if k == 0 else 0.25)
			ying.z_index = -1 - k  # 压在本体后面
			add_child(ying)
			_can_ying.append(ying)


func setup(p_id: String, p_dur: float, p_loop: bool, p_scale: float, p_normal_cb: Callable, p_add_cb: Callable) -> void:
	vfx_id = p_id
	duration = maxf(0.1, p_dur)
	loop = p_loop
	effect_scale = p_scale
	_draw_normal_cb = p_normal_cb
	_draw_add_cb = p_add_cb


func stop_vfx() -> void:
	stopping = true
	loop = false


func get_progress() -> float:
	if loop:
		return fposmod(elapsed, duration) / duration
	return clampf(elapsed / duration, 0.0, 1.0)


func get_envelope() -> float:
	var p := get_progress()
	var env := 1.0 if loop else sin(p * PI)
	return env * stop_fade


func qu_li_shi(zhen: int) -> Dictionary:
	# 取 zhen 帧前的历史点（0 = 本帧）；历史不够返回空字典
	if zhen < 0 or zhen >= _li_shi.size():
		return {}
	return _li_shi[_li_shi.size() - 1 - zhen]


func _process(delta: float) -> void:
	elapsed += delta
	_li_shi.append({"wei": global_position, "shi": elapsed})
	if _li_shi.size() > LI_SHI_DIAN:
		_li_shi.pop_front()
	_zhen_hao += 1
	if not _ji_biao_ding:
		_biao_ding = transform
		_ji_biao_ding = true
	if tu_mo_zhen > 0 and not _tu_mo_wan:
		# 涂抹帧：起始 tu_mo_zhen 帧沿运动方向（本节点 +x）拉长 1.8 倍，到点原样还回原始变换
		if _zhen_hao > tu_mo_zhen:
			transform = _biao_ding
			_tu_mo_wan = true
		else:
			transform = _biao_ding * Transform2D(Vector2(TU_MO_BEI, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	if stopping:
		stop_fade = maxf(0.0, stop_fade - delta * 3.5)
		if stop_fade <= 0.0:
			queue_free()
			return
	elif not loop and elapsed >= duration:
		queue_free()
		return
	_geng_xin_xiao_rong()
	queue_redraw()
	if _add_layer:
		_add_layer.queue_redraw()
	for ying in _can_ying:
		(ying as _PixelVfxCanYing).geng_xin()


func _geng_xin_xiao_rong() -> void:
	# 已消散比例：单次特效走完 78% 起线性破碎；循环特效随 stop_fade 一起碎。纯 alpha 淡出改成「像素块逐格消失」
	var xr := 0.0
	if xiao_rong_kai:
		if stopping:
			xr = clampf(1.0 - stop_fade, 0.0, 1.0)
		elif not loop:
			xr = clampf((elapsed / duration - XIAO_RONG_QI_SHI) / (1.0 - XIAO_RONG_QI_SHI), 0.0, 1.0)
	if is_equal_approx(xr, xiao_rong):
		return
	xiao_rong = xr
	if xr <= 0.0:
		# 没在消散：不挂着色器，零额外开销
		material = null
		if _add_layer:
			_add_layer.material = _add_cai
		for ying in _can_ying:
			ying.material = null
			for zi in ying.get_children():
				zi.material = _add_cai
		return
	material = xiao_rong_cai(false)
	if _add_layer:
		_add_layer.material = xiao_rong_cai(true)
	for ying in _can_ying:
		ying.material = xiao_rong_cai(false)
		for zi in ying.get_children():
			zi.material = xiao_rong_cai(true)
	_she_xiao_rong_canshu(self, xr)
	if _add_layer:
		_she_xiao_rong_canshu(_add_layer, xr)
	for ying in _can_ying:
		_she_xiao_rong_canshu(ying, xr)
		for zi in ying.get_children():
			_she_xiao_rong_canshu(zi, xr)


func _she_xiao_rong_canshu(jie: CanvasItem, zhi: float) -> void:
	jie.set_instance_shader_parameter(&"xiao_rong", zhi)
	jie.set_instance_shader_parameter(&"kuai_px", maxf(pixel_snap, 1.0) * XIAO_RONG_KUAI)
	jie.set_instance_shader_parameter(&"kuai_zhong_zi", Vector2(float(seed_val % 97), float((seed_val / 97) % 89)))


func _draw() -> void:
	if _draw_normal_cb.is_valid():
		_draw_normal_cb.call(self)
	if can_ying_zhen > 0 and _li_shi.size() >= 2:
		_hua_gui_ji()


func _hua_gui_ji() -> void:
	# 历史轨迹像素丝带：节点在世界里真的移动过才画（相邻历史点重合 = 没动，不出丝带）；
	# 越旧越暗，按散热色阶从亮到暗硬跳
	var lie := RE_LIE_DIAN if re_lie == 1 else RE_LIE_HUO
	var ge := maxf(pixel_snap, 1.0) * 2.0
	for i in range(1, _li_shi.size()):
		var qian: Vector2 = to_local(_li_shi[i - 1]["wei"])
		var hou: Vector2 = to_local(_li_shi[i]["wei"])
		if qian.distance_to(hou) < ge:
			continue
		var u := float(i) / float(_li_shi.size())
		var se: Color = lie[3 - mini(int(u * float(lie.size())), lie.size() - 1)]
		px_rect(self, (qian + hou) * 0.5, Vector2(ge, ge), Color(se.r, se.g, se.b, 0.25 + u * 0.45))

# ================= 像素硬边绘图辅助函数 =================

func snap(v: Vector2) -> Vector2:
	return v.snapped(Vector2(pixel_snap, pixel_snap))

func px_rect(canvas: CanvasItem, center: Vector2, size: Vector2, col: Color) -> void:
	var s := Vector2(maxf(pixel_snap, snappedf(size.x, pixel_snap)), maxf(pixel_snap, snappedf(size.y, pixel_snap)))
	var tl := snap(center - s * 0.5)
	canvas.draw_rect(Rect2(tl, s), col)

func px_dot(canvas: CanvasItem, pos: Vector2, radius_px: float, col: Color) -> void:
	var d := maxf(pixel_snap, snappedf(radius_px * 2.0, pixel_snap))
	canvas.draw_rect(Rect2(snap(pos) - Vector2(d * 0.5, d * 0.5), Vector2(d, d)), col)

func bai_xin(col: Color) -> Color:
	# 白芯提亮（2026-11-28）：RGB 乘到 HDR 辉光阈值以上，alpha 不动——核心越淡越「烫」而不是越淡越灰
	return Color(col.r * HDR_BAI_XIN.r, col.g * HDR_BAI_XIN.g, col.b * HDR_BAI_XIN.b, col.a)

func px_star(canvas: CanvasItem, center: Vector2, arm_len: float, col: Color, core_col: Color = Color.WHITE) -> void:
	var c := snap(center)
	var a := maxf(pixel_snap, snappedf(arm_len, pixel_snap))
	var t := pixel_snap
	canvas.draw_rect(Rect2(c.x - a, c.y - t * 0.5, a * 2.0, t), col)
	canvas.draw_rect(Rect2(c.x - t * 0.5, c.y - a, t, a * 2.0), col)
	canvas.draw_rect(Rect2(c.x - t, c.y - t, t * 2.0, t * 2.0), bai_xin(core_col))

func px_ring(canvas: CanvasItem, center: Vector2, radius: float, col: Color, thickness: float = 2.0, segs: int = 24, squash_y: float = 1.0) -> void:
	var pts := PackedVector2Array()
	for i in segs + 1:
		var ang := (float(i) / float(segs)) * TAU
		pts.append(snap(center + Vector2(cos(ang) * radius, sin(ang) * radius * squash_y)))
	canvas.draw_polyline(pts, col, maxf(pixel_snap, thickness))

func px_bolt(canvas: CanvasItem, a: Vector2, b: Vector2, disp: float, depth: int, outer_col: Color, inner_col: Color = Color.WHITE, width: float = 4.0, time_step: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + time_step * 97 + int(a.x * 13.0 + b.y * 29.0)
	var pts: Array[Vector2] = [snap(a), snap(b)]
	var cur_d := disp
	for _d in depth:
		var next: Array[Vector2] = [pts[0]]
		for i in range(pts.size() - 1):
			var p0 := pts[i]
			var p1 := pts[i + 1]
			var mid := (p0 + p1) * 0.5
			var normal := (p1 - p0).normalized().orthogonal()
			mid += normal * rng.randf_range(-cur_d, cur_d)
			next.append(snap(mid))
			next.append(p1)
		pts = next
		cur_d *= 0.55
	var packed := PackedVector2Array(pts)
	canvas.draw_polyline(packed, outer_col, maxf(pixel_snap * 1.5, width))
	canvas.draw_polyline(packed, bai_xin(inner_col), maxf(pixel_snap, width * 0.42))

func px_ramp(p: float, lie: Array[Color] = RE_LIE_HUO) -> Color:
	# 散热色阶跳变（2026-11-28）：按进度 p（0→1 = 亮→暗）硬切到下一档，不插值——像素风的「冷却」是台阶不是渐变
	var i := clampi(int(clampf(p, 0.0, 1.0) * float(lie.size())), 0, lie.size() - 1)
	return lie[i]

func ge_ha_xi(lie: int, hang: int) -> float:
	# 像素块哈希（0~1，同节点同块恒定）：px_dissolve 按它决定每一块第几个消失
	var x := (lie * 73856093) ^ (hang * 19349663) ^ seed_val
	x = (x ^ (x >> 13)) & 0xFFFFFFFF
	x = (x * 1274126177) & 0xFFFFFF
	return float(x) / 16777216.0

func px_dissolve_kuai(center: Vector2, size: Vector2, yi_xiao: float, kuai := 3.0) -> Array[Rect2]:
	# 算出还活着的像素块（纯逻辑，测试可直接数）：把矩形切成 kuai×pixel_snap 的块，
	# 块哈希 < 已消散比例的整块剔除。yi_xiao = 0 完整；= 1 全碎
	var kuais: Array[Rect2] = []
	if yi_xiao >= 1.0 or size.x <= 0.0 or size.y <= 0.0:
		return kuais
	var ge := maxf(pixel_snap, 1.0) * maxf(kuai, 1.0)
	var lie := maxi(1, int(ceil(size.x / ge)))
	var hang := maxi(1, int(ceil(size.y / ge)))
	var tl := snap(center - size * 0.5)
	for h in hang:
		for l in lie:
			if yi_xiao > 0.0 and ge_ha_xi(l, h) < yi_xiao:
				continue
			var kuai_da := Vector2(minf(ge, size.x - float(l) * ge), minf(ge, size.y - float(h) * ge))
			if kuai_da.x <= 0.0 or kuai_da.y <= 0.0:
				continue
			kuais.append(Rect2(tl + Vector2(float(l), float(h)) * ge, kuai_da))
	return kuais

func px_dissolve(canvas: CanvasItem, center: Vector2, size: Vector2, col: Color, yi_xiao: float, kuai := 3.0) -> void:
	# 像素蚀刻消散（2026-11-28）：alpha 不变，用「碎块变少」代替「整体变淡」
	for r in px_dissolve_kuai(center, size, yi_xiao, kuai):
		canvas.draw_rect(r, col)

func hrand(idx: int) -> float:
	var x := sin(float(idx + seed_val) * 12.9898) * 43758.5453
	return x - floor(x)
