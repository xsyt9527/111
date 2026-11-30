extends Node2D
# TASK-031 视觉验证：实例化玩家鱼 → 模拟进化切 rig → 依序播 you_yong / ken_shi / bei_chi
# 用 Movie Maker 录制：
#   godot --path . --write-movie res://tests/yanshi_tmp/f.png --fixed-fps 12 res://tests/yu_rig_yanshi.tscn

const DONG_HUA := preload("res://data/donghua/jinhua_tai_sui_rou_ling_zhi_shou_6zhen.tres")

var _yu: Node2D
var _rig: YuRigYingLing
var _t := 0.0
var _jie_duan := 0


func _ready() -> void:
	scale = Vector2(4.0, 4.0)  # 验证用放大：玩家开局体型本来就小，放大看细节
	_yu = (load("res://scenes/Yu.tscn") as PackedScene).instantiate()
	add_child(_yu)
	_yu.position = Vector2(160, 90)
	# 模拟“进化成太岁肉灵芝兽”：先换 6 帧序列帧（供内容宽换算），再切骨骼 rig
	var jing := _yu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	jing.sprite_frames = DONG_HUA
	jing.play("you")
	_rig = _yu.get_node("YuRig") as YuRigYingLing
	_rig.xian_shi(&"tai_sui_rou_ling_zhi_shou")
	jing.visible = false
	_yu.set_process(false)  # 关掉玩家自身 _process（它每帧按输入重设 flip_h，会覆盖测试翻转）


func _process(delta: float) -> void:
	_t += delta
	# 0.4~0.8 秒：翻转验证（朝左游时 rig 必须跟着镜像）
	var jing := _yu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	jing.flip_h = _t >= 0.4 and _t < 0.8
	if _jie_duan == 0 and _t >= 1.2:
		_jie_duan = 1
		_rig.bo_chi()  # 吃：ken_shi
	elif _jie_duan == 1 and _t >= 2.0:
		_jie_duan = 2
		_rig.bo_bei_chi()  # 被吃掉：bei_chi
	elif _jie_duan == 2 and _t >= 2.8:
		get_tree().quit()
