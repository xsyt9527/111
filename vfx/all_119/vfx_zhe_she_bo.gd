extends Node2D
class_name VfxZheSheBo

## 《深海食纪》像素级水下折射波（2026-11-28，S 级大招专用）
## 冲击波经过的一圈海水按 pixel_snap 量化做硬边像素错位折射 + 轻微色散 + 瞬时染色。
## 只在峰值 CHI_XU 秒内开启（强度 sin 包络：起于 0、峰值最猛、归零自毁），之后不存在任何开销。
## 一行调用：VfxZheSheBo.bo_fang(父节点, 世界位置, 最大半径, 主色)

const CHI_XU := 0.3  # 开启时长（秒）：强度包络走一个完整的 sin
const ZHE_SE := preload("res://vfx/all_119/shaders/shui_xia_zhe_she.gdshader")
const QI_SHI_BAN_JING := 0.18  # 波前起点（相对最大半径）

var pixel_snap: float = 2.0
var zui_da_ban_jing: float = 200.0  # 波的最大半径（世界像素）；绘制的正方形 = 以它为半宽
var qiang_du_zui_da: float = 14.0  # 峰值折射强度（屏幕像素）
var elapsed: float = 0.0


static func bo_fang(parent: Node, wei: Vector2, ban_jing: float, se: Color, pixel_snap: float = 2.0,
		qiang: float = 14.0) -> VfxZheSheBo:
	# 在世界坐标 wei 放一圈折射波；parent = 特效所在的容器（与程序特效同处一个坐标系）
	if parent == null or not parent.is_inside_tree():
		return null
	var bo := VfxZheSheBo.new()
	bo.pixel_snap = pixel_snap
	bo.zui_da_ban_jing = maxf(ban_jing, 4.0)
	bo.qiang_du_zui_da = qiang
	bo.position = wei
	var cai := ShaderMaterial.new()
	cai.shader = ZHE_SE
	cai.set_shader_parameter(&"kuai_px", maxf(pixel_snap, 1.0) * 3.0)
	cai.set_shader_parameter(&"zhu_se", se)
	cai.set_shader_parameter(&"qiang_du", 0.0)
	cai.set_shader_parameter(&"ban_jing", QI_SHI_BAN_JING)
	bo.material = cai
	bo.z_index = 30  # 罩住整个世界（鱼与技能特效同层 z=0）：折射波是全屏演出，只折射世界与特效，不碰 HUD（HUD 在 CanvasLayer 上）
	parent.add_child(bo)
	return bo


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= CHI_XU:
		queue_free()
		return
	var p := elapsed / CHI_XU
	var cai := material as ShaderMaterial
	cai.set_shader_parameter(&"ban_jing", lerpf(QI_SHI_BAN_JING, 1.0, p))
	cai.set_shader_parameter(&"qiang_du", qiang_du_zui_da * sin(p * PI))
	queue_redraw()


func _draw() -> void:
	# 一整块正方形：着色器只在波带上落笔（带外 discard），矩形半宽 = 最大半径
	var r := zui_da_ban_jing
	draw_rect(Rect2(Vector2(-r, -r), Vector2(r * 2.0, r * 2.0)), Color.WHITE)
