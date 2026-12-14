extends Node2D
class_name TeXiaoGenSuiXin
# TASK-032 新程序特效库跟随容器：每帧贴着目标走，PixelVfxNode 挂它下面保持相对位置
# 旧 v2 用 te_xiao_gen_sui（换脚本实现）；新库节点脚本不可换，改用这层壳节点等价跟随

var mu_biao: Node2D
var pian_yi := Vector2.ZERO

func _process(_d: float) -> void:
	if mu_biao == null or not is_instance_valid(mu_biao):
		queue_free()
		return
	if get_child_count() == 0:
		# 批次 8（2026-12-01）防泄漏：子特效到点自毁后，包壳不能跟着鱼空转一辈子
		queue_free()
		return
	if is_queued_for_deletion():
		return
	global_position = mu_biao.global_position + pian_yi
