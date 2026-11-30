extends SceneTree

## TASK-031 接入检查（headless）：
## 1) 30 个进化形态注册项全部存在且场景可加载
## 2) 每个 rig 场景含 you_yong / ken_shi / bei_chi 三动画
## 3) Yu.tscn 含 YuRig 节点（脚本挂对）
## 4) YuRigYingLing.jian_ui 能建出 UI 预览容器


func _init() -> void:
	var bad: Array[String] = []
	var lu := JinHuaRigKu.quan_bu()
	print("注册形态数: ", lu.size())
	if lu.size() != 30:
		bad.append("注册数不是 30: %d" % lu.size())
	for bh in lu:
		var ps: PackedScene = JinHuaRigKu.chang_jing(bh)
		if ps == null:
			bad.append("无法加载 " + str(bh))
			continue
		var n := ps.instantiate()
		var ap: AnimationPlayer = n.get_node_or_null("AnimationPlayer")
		if ap == null:
			bad.append(str(bh) + " 缺 AnimationPlayer")
		else:
			for dong in [&"you_yong", &"ken_shi", &"bei_chi"]:
				if not ap.has_animation(dong):
					bad.append(str(bh) + " 缺动画 " + str(dong))
		n.free()

	# Yu.tscn 的 YuRig 节点
	var yu_ps: PackedScene = load("res://scenes/Yu.tscn")
	var yu := yu_ps.instantiate()
	var rig := yu.get_node_or_null("YuRig")
	if rig == null:
		bad.append("Yu.tscn 缺 YuRig 节点")
	elif not rig is YuRigYingLing:
		bad.append("YuRig 脚本类型不对: " + rig.get_class())
	yu.free()

	# 显示层：临时给一个 AnimatedSprite2D 当基准，切 rig 后应 zai_bo()=true
	var yl := YuRigYingLing.new()
	var jing := AnimatedSprite2D.new()
	jing.sprite_frames = load("res://data/donghua/jinhua_tai_sui_rou_ling_zhi_shou_6zhen.tres")
	yl.add_child(jing)
	yl.ben_ti = jing
	if not yl.xian_shi(&"tai_sui_rou_ling_zhi_shou"):
		bad.append("YuRigYingLing 切 rig 失败")
	elif not yl.zai_bo():
		bad.append("YuRigYingLing.zai_bo 异常")
	yl.xian_shi_kong()
	yl.free()

	# UI 预览容器
	var ui := YuRigYingLing.jian_ui(&"tai_sui_rou_ling_zhi_shou", 248.0)
	if ui == null:
		bad.append("jian_ui 返回 null")
	else:
		ui.free()

	if bad.is_empty():
		print("RIG_JIERU_OK")
	else:
		print("RIG_JIERU_BAD=", bad.size())
		for b in bad:
			print("  BAD: ", b)
	quit(0 if bad.is_empty() else 1)
