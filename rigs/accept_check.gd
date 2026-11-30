extends SceneTree

## 总验收: 逐个加载 rigs/generated/*.tscn, 检查 AnimationPlayer 含三动画

func _init() -> void:
	var ok := 0
	var bad: Array[String] = []
	var dir := DirAccess.open("res://rigs/generated")
	for f in dir.get_files():
		if not f.ends_with(".tscn") or f == "WoNiuYuShiDian.tscn":
			continue
		var ps: PackedScene = load("res://rigs/generated/" + f)
		if ps == null:
			bad.append(f + " LOAD_FAIL")
			continue
		var n := ps.instantiate()
		var ap: AnimationPlayer = n.get_node_or_null("AnimationPlayer")
		var names: PackedStringArray = ap.get_animation_list() if ap != null else PackedStringArray()
		var has3 := names.has("you_yong") and names.has("ken_shi") and names.has("bei_chi")
		n.free()
		if has3:
			ok += 1
		else:
			bad.append(f + " anims=" + str(names))
	print("ACCEPT_OK=", ok, " BAD=", bad.size())
	for b in bad:
		print("  BAD: ", b)
	quit(0)
