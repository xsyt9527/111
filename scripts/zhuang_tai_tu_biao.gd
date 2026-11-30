extends Sprite2D
class_name ZhuangTaiTuBiao
# 头顶状态图标：电麻/毒晕「被控制」状态的图标化表现（替代旧光环爆闪）
# top_level 脱离鱼/船的体型缩放，屏幕恒定大小；跟随目标头顶，到时淡出自清。
# 用法：new() → 设 texture/mu_biao/gao_pian/sheng_yu → 挂到世界节点（get_parent()）。

const SIZE_PX := 32.0  # 屏幕显示边长（像素）

var mu_biao: Node2D = null  # 跟随的目标（鱼/船）
var gao_pian := 44.0  # 头顶偏移（像素，向上）
var sheng_yu := 2.0  # 剩余显示时长（秒）


func _ready() -> void:
	top_level = true
	z_index = 90
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 像素图标保持清晰
	scale = Vector2.ONE * (SIZE_PX / maxf(texture.get_width() if texture != null else SIZE_PX, 1.0))


func _process(delta: float) -> void:
	if not is_instance_valid(mu_biao):
		queue_free()
		return
	sheng_yu -= delta
	global_position = mu_biao.global_position + Vector2(0.0, -gao_pian)
	modulate.a = clampf(sheng_yu / 0.3, 0.0, 1.0)  # 最后 0.3 秒淡出
	if sheng_yu <= 0.0:
		queue_free()
