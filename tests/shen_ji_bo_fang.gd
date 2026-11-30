extends SceneTree
# 新库运行时播放审计：逐 id 实际调用 VfxManager.play_vfx，抓"注册表有但播放失败"的 id
# （映射命中但播放失败 → bo_ming 返回 null → 静默回退旧图集特效 = 用户看到的"旧特效"）

func _init() -> void:
	var quai := 0
	for id in VfxManager.ALL_IDS:
		var gen := Node2D.new()
		root.add_child(gen)
		var jie: Node2D = VfxManager.play_vfx(gen, String(id), Vector2.ZERO, 0.0, 1.0)
		if jie == null:
			quai += 1
			print("PLAY_FAIL %s" % String(id))
		else:
			jie.queue_free()
		gen.queue_free()
	print("==== 播放审计：总数 %d，失败 %d ====" % [VfxManager.ALL_IDS.size(), quai])
	quit(0)
