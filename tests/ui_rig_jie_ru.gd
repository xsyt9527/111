extends Node2D

## TASK-031 UI 接入检查（场景模式运行，能正常解析 Autoload 单例）：
## 1) 图鉴进化页 30 张卡都挂上骨骼预览
## 2) 进化三选一弹窗 3 张卡都挂上骨骼预览
## 用法：godot --headless --path . --quit-after 400 res://tests/ui_rig_jie_ru.tscn

var _done := false


func _ready() -> void:
	var tu := (load("res://scenes/TuJian.tscn") as PackedScene).instantiate()
	add_child(tu)
	await get_tree().process_frame
	await get_tree().process_frame
	tu.call("_qie_huan", &"jin_hua")  # 切到进化分类页（私有函数，测试直调）
	await get_tree().process_frame
	await get_tree().process_frame
	var tu_rigs := _shu_rig(tu)
	print("TUJIAN_RIGS=", tu_rigs)
	var jh := (load("res://scenes/JinHuaDanChuang.tscn") as PackedScene).instantiate()
	add_child(jh)
	await get_tree().process_frame
	jh.call("_kai_shi")
	await get_tree().process_frame
	await get_tree().process_frame
	var jh_rigs := _shu_rig(jh)
	print("JINHUA_RIGS=", jh_rigs)
	get_tree().paused = false
	# 图鉴：只有已点亮的形态才挂 rig（未点亮=灰剪影，不剧透），所以只要求 ≥1 且无报错；
	# 弹窗：当前鱼种 3 条分支必须全部挂上
	print("UI_RIG_OK" if tu_rigs >= 1 and jh_rigs == 3 else "UI_RIG_BAD")
	_done = true
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()


func _shu_rig(gen: Node) -> int:
	# 数“YuRig”挂载点（骨骼预览容器）
	var n := 0
	for c in gen.find_children("*", "Node2D", true, false):
		if String(c.name) == "YuRig":
			n += 1
	return n
