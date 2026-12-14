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
## 5. 2026-11-30 Ultra 具象加强（Gemini 包合并，不推翻 11-28 架构）：
##    · 多边形粒子爆发（3/4/6 边形填充）+ 收尾 1.15s 慢散余韵（缓扩虚线光环 + 上浮余烬）
##    · 可选屏幕闪白（enable_screen_flash，默认关）/ 可选繁体大招拼字（enable_kanji_title，默认关；
##      被动类绝不开——VfxManager 已按 bd_*/zt_* 前缀强制拦截）

@export var pixel_snap: float = 2.0
@export var vfx_id: String = ""
@export var duration: float = 1.0
@export var loop: bool = false
@export var effect_scale: float = 1.0

# ---- 2026-11-30 Ultra 加强开关（检视器可调；VfxManager.play_vfx 的 ultra_opts 可按需开）----
@export var enable_ultra_boost: bool = true
@export var enable_poly_particles: bool = true
@export var enable_tail_out: bool = true
@export var enable_screen_flash: bool = false
@export var enable_kanji_title: bool = false
@export var trad_title: String = ""
@export var primary_color: Color = Color(0.26, 0.94, 1.0, 1.0)
@export var secondary_color: Color = Color(1.0, 0.83, 0.28, 1.0)

var elapsed: float = 0.0
var stopping: bool = false
var stop_fade: float = 1.0
var seed_val: int = 0
var _draw_normal_cb: Callable
var _draw_add_cb: Callable
var _add_layer: _PixelVfxCeng
var _tail_dur: float = 1.15  # Ultra 收尾余韵时长：本体破碎后余烬继续散这么久
var _burst_polys: Array[Dictionary] = []  # Ultra 多边形粒子
var _tail_embers: Array[Dictionary] = []  # Ultra 收尾余烬
var _tail_spawned: bool = false
var _flash_layer: CanvasLayer
var _flash_rect: ColorRect
var _flash_alpha: float = 0.0
var _kanji_label: Label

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

# ---- 2026-12-01 卡顿排查（批次 8）：同屏爆发压力自适应降配 ----
# 批次 7 Ultra（36 粒子爆发 + 1.15s 余烬）+ 批次 8 群体化（一次技能对 N 个目标各播一份 bo_ming）
# 叠起来：同屏 5-8 个爆发节点 × 每节点每帧约 60+ 次 draw_* 调用（双层 canvas + 残影）→ 帧耗时叠乘。
# 按同屏活跃一次性爆发数分三档：少 → 全量；中 → 22 粒子 / 0.8s；多 → 12 粒子 / 0.45s。
# 循环光环（bd_*/zt_*）同样按档降但起点低（18 颗）。视觉主体不变，只削最贵的峰值帧。
static var _bao_fa_huo_yue: int = 0  # 同屏活跃的一次性爆发节点数（loop 不计）
const BAO_FANG_LIANG: Array[int] = [36, 22, 12]  # 档位 → 爆发粒子数
const XUN_HUAN_LIANG: Array[int] = [18, 12, 8]  # 档位 → 循环光环粒子数
const YU_JIN_MIAO: Array[float] = [1.15, 0.8, 0.45]  # 档位 → 收尾余烬时长
const YU_JIN_SHU: Array[int] = [24, 16, 8]  # 档位 → 收尾余烂数量


static func bao_fa_dang() -> int:
	if _bao_fa_huo_yue >= 6:
		return 2
	if _bao_fa_huo_yue >= 3:
		return 1
	return 0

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
		if zhu.enable_ultra_boost:
			zhu._draw_ultra_overlay(self)  # Ultra 叠亮层上再铺多边形粒子/余韵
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
	# ---- 2026-11-30 Ultra 初始化：粒子爆发 / 可选屏幕闪白 / 可选繁体拼字 ----
	# 2026-12-01 卡顿排查（批次 8）：按同屏活跃爆发数分档降粒子数与余烬时长（见 bao_fa_dang）
	if enable_ultra_boost and enable_poly_particles and not loop:
		_bao_fa_huo_yue += 1
	if enable_ultra_boost and enable_poly_particles:
		var dang: int = bao_fa_dang()
		_spawn_poly_burst(BAO_FANG_LIANG[dang] if not loop else XUN_HUAN_LIANG[dang])
		_tail_dur = minf(_tail_dur, YU_JIN_MIAO[dang])  # 调用方传 0 时保持 0；configure_ultra 均在 add_child 前调用，此刻钳不丢
	if enable_screen_flash and not loop:
		_trigger_screen_flash(0.55)
	if enable_kanji_title and trad_title != "":
		_spawn_kanji_title()


func _exit_tree() -> void:
	# 2026-12-01 卡顿排查（批次 8）：离开树时归还爆发计数（一次性爆发节点才计）
	if enable_ultra_boost and enable_poly_particles and not loop:
		_bao_fa_huo_yue -= 1


func configure_ultra(p_trad: String, p_c1: Color, p_c2: Color, p_tail_dur: float = 1.15) -> void:
	# Ultra 配色/标题/余韵时长（Gemini 包接口）：trad_title 只在 enable_kanji_title 开启时才绘制
	trad_title = p_trad
	primary_color = p_c1
	secondary_color = p_c2
	_tail_dur = maxf(0.0, p_tail_dur)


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
	# ---- 2026-11-30 Ultra 推进：屏幕闪白衰减 / 繁体拼字动画 / 粒子爆发 / 收尾余烬 ----
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 4.5)
		if is_instance_valid(_flash_rect):
			_flash_rect.color = Color(1.0, 1.0, 1.0, _flash_alpha * 0.55)
			if _flash_alpha <= 0.0 and is_instance_valid(_flash_layer):
				_flash_layer.queue_free()
	if is_instance_valid(_kanji_label):
		var kt := clampf(elapsed / 1.35, 0.0, 1.0)
		var ka := clampf(kt / 0.18, 0.0, 1.0) if kt < 0.72 else clampf(1.0 - (kt - 0.72) / 0.28, 0.0, 1.0)
		_kanji_label.modulate = Color(1.0, 0.96, 0.85, ka)
		_kanji_label.position.y = lerpf(-96.0, -112.0, kt)
		if kt >= 1.0:
			_kanji_label.queue_free()
	for i in range(_burst_polys.size() - 1, -1, -1):
		var pt: Dictionary = _burst_polys[i]
		pt["life"] = float(pt["life"]) + delta
		if float(pt["life"]) >= float(pt["max_life"]):
			_burst_polys.remove_at(i)
			continue
		var vel: Vector2 = pt["vel"] * pow(0.28, delta)
		vel.y -= 36.0 * delta
		pt["vel"] = vel
		pt["pos"] = Vector2(pt["pos"]) + vel * delta
		pt["rot"] = float(pt["rot"]) + float(pt["vrot"]) * delta
	if not loop and enable_ultra_boost and enable_tail_out and not _tail_spawned and elapsed >= duration * 0.78:
		_tail_spawned = true
		_spawn_tail_embers(YU_JIN_SHU[bao_fa_dang()])  # 2026-12-01 卡顿排查：余烬数量随同屏档位降
	for i in range(_tail_embers.size() - 1, -1, -1):
		var em: Dictionary = _tail_embers[i]
		em["life"] = float(em["life"]) + delta
		if float(em["life"]) >= float(em["max_life"]):
			_tail_embers.remove_at(i)
			continue
		var ev: Vector2 = em["vel"]
		ev.x *= pow(0.45, delta)
		em["vel"] = ev
		var sway := sin(elapsed * 3.2 + float(em["ph"])) * 14.0
		em["pos"] = Vector2(em["pos"]) + Vector2(ev.x + sway, ev.y) * delta
		em["rot"] = float(em["rot"]) + float(em["vrot"]) * delta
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
	elif not loop:
		# Ultra 收尾：本体在 duration 全碎，余烬继续散 _tail_dur 秒再自毁
		var total_end := duration + (_tail_dur if (enable_ultra_boost and enable_tail_out) else 0.0)
		if elapsed >= total_end:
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

# ---- 2026-11-30 Ultra 具象层 ----

func _draw_ultra_overlay(c: CanvasItem) -> void:
	# 画在叠亮层：1) 多边形填充粒子爆发  2) 收尾慢散余韵（缓扩虚线光环 + 上浮余烬）
	for pt in _burst_polys:
		var u := clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var r_now := float(pt["r"]) * (1.0 - u * 0.80)
		var col: Color = pt["col"]
		col.a = clampf((1.0 - u) * 1.2, 0.0, 1.0)
		px_poly(c, Vector2(pt["pos"]), r_now, int(pt["sides"]), float(pt["rot"]), col)
	if not loop and enable_tail_out and elapsed >= duration * 0.78:
		var tail_start := duration * 0.78
		var tu := clampf((elapsed - tail_start) / maxf(0.2, duration + _tail_dur - tail_start), 0.0, 1.0)
		var tf := pow(1.0 - tu, 1.5)
		px_ring(c, Vector2.ZERO, 36.0 + (1.0 - pow(1.0 - tu, 3.0)) * 105.0, Color(primary_color.r, primary_color.g, primary_color.b, 0.55 * tf), 2.5, 24)
		for em in _tail_embers:
			var u2 := clampf(float(em["life"]) / float(em["max_life"]), 0.0, 1.0)
			var ef := sin(minf(1.0, u2 / 0.15) * PI * 0.5) * pow(1.0 - u2, 1.35)
			var col2: Color = em["col"]
			col2.a = ef * 0.9
			px_poly(c, Vector2(em["pos"]), maxf(1.0, float(em["r"]) * (1.0 - u2 * 0.7)), int(em["sides"]), float(em["rot"]), col2)

func _spawn_poly_burst(count: int) -> void:
	for i in count:
		var ang := hrand(i + 7) * TAU
		var spd := 55.0 + hrand(i + 19) * 175.0
		_burst_polys.append({
			"pos": Vector2((hrand(i + 3) - 0.5) * 20.0, (hrand(i + 5) - 0.5) * 20.0),
			"vel": Vector2.from_angle(ang) * spd - Vector2(0.0, 26.0),
			"rot": hrand(i + 23) * TAU,
			"vrot": (hrand(i + 31) - 0.5) * 10.0,
			"sides": 6 if i % 3 == 0 else (4 if i % 3 == 1 else 3),
			"r": 3.5 + hrand(i + 41) * 5.5,
			"life": 0.0,
			"max_life": 0.5 + hrand(i + 53) * 0.65,
			"col": Color.WHITE if i % 4 == 0 else (primary_color if i % 2 == 0 else secondary_color),
		})

func _spawn_tail_embers(count: int) -> void:
	for i in count:
		var ang := hrand(i + 101) * TAU
		var rad := 16.0 + hrand(i + 113) * 72.0
		_tail_embers.append({
			"pos": Vector2(cos(ang) * rad, sin(ang) * rad * 0.72),
			"vel": Vector2(cos(ang) * (8.0 + hrand(i + 127) * 22.0), -(14.0 + hrand(i + 139) * 28.0)),
			"ph": hrand(i + 149) * TAU,
			"rot": hrand(i + 157) * TAU,
			"vrot": (hrand(i + 163) - 0.5) * 3.0,
			"sides": 6 if i % 2 == 0 else 4,
			"r": 2.2 + hrand(i + 173) * 3.5,
			"life": 0.0,
			"max_life": 0.85 + hrand(i + 181) * 0.5,
			"col": Color.WHITE if i % 5 == 0 else (primary_color if i % 2 == 0 else secondary_color),
		})

func _trigger_screen_flash(strength: float) -> void:
	# 可选屏幕闪白：独立 CanvasLayer（115 层，血条 z=100 之下 UI 之上），0.55 强度 4.5/s 衰减
	_flash_alpha = strength
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 115
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 1.0, 1.0, strength * 0.55)
	_flash_layer.add_child(_flash_rect)
	add_child(_flash_layer)

func _spawn_kanji_title() -> void:
	# 可选繁体大招拼字：仅 enable_kanji_title=true 且调用方显式传 trad_title 才出现（被动禁用）
	_kanji_label = Label.new()
	_kanji_label.text = trad_title
	_kanji_label.position = Vector2(-90.0, -96.0)
	_kanji_label.custom_minimum_size = Vector2(180.0, 32.0)
	_kanji_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kanji_label.add_theme_font_size_override("font_size", 22)
	_kanji_label.add_theme_color_override("font_color", primary_color)
	_kanji_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.14, 1.0))
	_kanji_label.add_theme_constant_override("outline_size", 4)
	add_child(_kanji_label)

func px_poly(canvas: CanvasItem, center: Vector2, radius: float, sides: int, rot: float, col: Color) -> void:
	if radius < 1.0 or col.a <= 0.01:
		return
	var pts := PackedVector2Array()
	for i in sides:
		var a := rot + (float(i) / float(sides)) * TAU
		var rad := (radius if i % 2 == 0 else radius * 0.62) if sides == 4 else radius
		pts.append(snap(center + Vector2(cos(a) * rad, sin(a) * rad)))
	an_quan_tian_chong(canvas, pts, col)

static func an_quan_tian_chong(canvas: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	# 防退化守卫：剔除重合点 + 鞋带面积检查，杜绝 triangulation failed 刷 stderr；
	# 面积退化时降级为描线（塌缩三角形不可见，丝带类至少保留轮廓）
	var v := PackedVector2Array()
	for p in pts:
		if v.size() == 0 or v[v.size() - 1] != p:
			v.append(p)
	if v.size() < 2:
		return
	# 首尾重合的闭合环去掉尾点再填（重复顶点会让三角化报错）
	if v.size() >= 4 and v[0] == v[v.size() - 1]:
		v.remove_at(v.size() - 1)
	if v.size() >= 3:
		var area2 := 0.0
		for i in v.size():
			area2 += v[i].cross(v[(i + 1) % v.size()])
		if absf(area2) >= 0.5:
			canvas.draw_colored_polygon(v, col)
			return
	canvas.draw_polyline(v, col, 2.0, true)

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
