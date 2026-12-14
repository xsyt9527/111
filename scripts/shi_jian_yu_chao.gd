extends Node2D
# 批次 36（2026-12-04）风暴鱼潮控制器：随机事件「feng_bao_yu_chao」的主体
# 25 秒潮头：每 0.55 秒从随机一侧放一小波（3 条）小鱼横冲全屏；
# 到点收尾：控制器自毁，剩余小鱼随子节点一起离场。

const CHI_XU := 25.0   # 潮头时长（秒）
const BO_JIAN_GE := 0.55
const MEI_BO := 3
const XIAO_YU := preload("res://scripts/shi_jian_yu_chao_xiao_yu.gd")
var wan_jia: Yu = null     # 玩家（生成位置参考 + 小鱼结算目标）
var cong_zuo := true       # 潮从哪一侧来（调度器随机定）
var _bo_ji_shi := 0.0
var _sheng_yu := CHI_XU
var _fang_xiang := Vector2.RIGHT


func _ready() -> void:
	_fang_xiang = Vector2.RIGHT if cong_zuo else Vector2.LEFT


func _process(delta: float) -> void:
	jie_suan_yi_zhen(minf(delta, 0.25))


func jie_suan_yi_zhen(delta: float) -> void:
	# 单帧推进（测试可手动喂时间）：放波 + 到点收尾
	_sheng_yu -= delta
	if _sheng_yu <= 0.0:
		queue_free()  # 潮头过去：剩余小鱼随控制器一起离场
		return
	_bo_ji_shi -= delta
	if _bo_ji_shi <= 0.0:
		_bo_ji_shi = BO_JIAN_GE
		shua_yi_bo()


func shua_yi_bo() -> void:
	# 放一小波：玩家水平 ±900px 处入场，y 在玩家上下 ±450px 内散开
	if wan_jia == null or not is_instance_valid(wan_jia):
		return
	var qi_dian_x := (wan_jia.global_position.x - 900.0) if cong_zuo \
			else (wan_jia.global_position.x + 900.0)
	for i in MEI_BO:
		var xiao: Node2D = XIAO_YU.new()
		xiao.mu_biao = wan_jia
		xiao.fang_xiang = _fang_xiang
		xiao.su_du = randf_range(460.0, 580.0)
		add_child(xiao)
		xiao.global_position = Vector2(qi_dian_x,
				wan_jia.global_position.y + randf_range(-450.0, 450.0))
