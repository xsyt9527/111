class_name YinCangSeCeng
extends CanvasLayer
# 批次 74 任务①：隐藏技能全屏色调层（独立全屏色层控件）。
# 挂法对齐批次 72 慢动作/震屏的表现层口径：由 yin_cang_ji_ku.shi_fang 施放入口懒建
# （YinCangSeCeng.qi_dong），挂在场景根（与 HUD CanvasLayer 同级、layer=100 压最顶）。
# 全屏 ColorRect：mouse_filter=忽略（不挡点按/拖动，手机端同口径）、锚点全屏。
# 节奏（批次 74 设计稿定稿）：淡入 0.15s → 维持技能生效时长（施放侧按技传入）→ 淡出 0.4s，
# 峰值 alpha 0.20~0.25 档（入口 clamp 0.25 封顶）；非循环、结束 alpha 归零不残留。
# 与时停/慢动作共存不冲突：进程模式 ALWAYS + 墙钟（Time.get_ticks_msec）推进，
# Engine.time_scale 下调或世界冻结都不拖慢/中断色层节奏；重触发改走「最后一手为准」重启时间轴。

const CENG_MING := "YinCangSeCeng"
const DAN_RU := 0.15   # 淡入秒
const DAN_CHU := 0.4   # 淡出秒
const A_FENG_DING := 0.25  # 批次 74：峰值 alpha 上限（0.20~0.25 档）
const KONG_SE := Color(1.0, 1.0, 1.0, 0.0)

var _kuai: ColorRect
var _qi_wang_se := Color(1.0, 1.0, 1.0)
var _qi_wang_a := 0.0
var _chi_xu := 0.0     # 维持秒：= 技能生效时长（yin_cang_ji_ku.se_ceng_chi_xu 按技传入）
var _qi_shi_hao := 0
var _huo_yue := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kuai = ColorRect.new()
	_kuai.name = "QuanPingSe"
	_kuai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kuai.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kuai.color = KONG_SE
	add_child(_kuai)


## 施放入口调这个：gen 取玩家节点即可（用它的树找/建色层）；chi_xu_miao = 技能生效时长
static func qi_dong(gen: Node, se: Color, a: float, chi_xu_miao: float) -> void:
	if gen == null or not is_instance_valid(gen) or gen.get_tree() == null:
		return
	var gen_root: Node = gen.get_tree().root
	var ceng: YinCangSeCeng = gen_root.get_node_or_null(CENG_MING) as YinCangSeCeng
	if ceng == null:
		ceng = YinCangSeCeng.new()
		ceng.name = CENG_MING
		gen_root.add_child(ceng)
	ceng._kai(se, a, chi_xu_miao)


func _kai(se: Color, a: float, chi_xu_miao: float) -> void:
	_qi_wang_se = se
	_qi_wang_a = clampf(a, 0.0, A_FENG_DING)
	_chi_xu = maxf(chi_xu_miao, 0.0)
	_qi_shi_hao = Time.get_ticks_msec()  # 重触发=重启时间轴（最后一手为准）
	_huo_yue = true
	_kuai.color = Color(se.r, se.g, se.b, 0.0)


func _process(_delta: float) -> void:
	if not _huo_yue:
		return
	var t := float(Time.get_ticks_msec() - _qi_shi_hao) / 1000.0
	var a := 0.0
	if t < DAN_RU:
		a = _qi_wang_a * (t / DAN_RU)
	elif t < DAN_RU + _chi_xu:
		a = _qi_wang_a
	elif t < DAN_RU + _chi_xu + DAN_CHU:
		a = _qi_wang_a * (1.0 - (t - DAN_RU - _chi_xu) / DAN_CHU)
	else:
		a = 0.0
		_huo_yue = false  # 播完收摊：alpha 归零不残留，色层留着复用
	_kuai.color = Color(_qi_wang_se.r, _qi_wang_se.g, _qi_wang_se.b, a)
