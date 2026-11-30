extends Node2D
# 冒烟测试（2026-11-27 批次）：进化形态判定区跟随外观
# 1) 切 rig 形态：吃/咬区挪到嘴尖（朝右时偏移 x>0），被吃区半径换成躯干实测值
# 2) 左右翻转：嘴区偏移 x 随 flip_h 取反（y 不变）
# 3) 回基础形态：判定区归零、半径还原 55（旧行为不回退）
# 纪律：退出码是唯一门禁语言

var passed := 0
var failed := 0


func _ready() -> void:
	await _pao()
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _pao() -> void:
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(500.0, 500.0)
	yu.zi_dong_yao_ji = false
	add_child(yu)
	await get_tree().physics_frame
	await get_tree().process_frame
	var rig := yu.get_node("YuRig") as YuRigYingLing

	# ---- 基线：基础形态判定区在中心 ----
	_dui(yu.zui_qu.position == Vector2.ZERO, "基础形态：吃区在中心（旧行为）")
	var shang_xing := yu.shang_qu.get_node("CollisionShape2D") as CollisionShape2D
	var yuan_ban_jing := (shang_xing.shape as CircleShape2D).radius
	_dui(absf(yuan_ban_jing - yu._shang_yuan_xing_ban_jing) < 0.5,
			"基础形态：被吃区半径=原值 %.0f" % yuan_ban_jing)

	# ---- 用例 1：切巨鲲 rig，判定区跟到嘴尖 ----
	yu._geng_xin_jin_hua_rig(&"bei_ming_ju_kun")
	for i in 3:
		await get_tree().process_frame  # _process 每帧搬运判定区
	_dui(rig.zai_bo(), "巨鲲 rig 已显示")
	var zui := yu.zui_qu.position
	_dui(zui.x > 40.0, "巨鲲朝右：吃区挪到嘴尖 x=%.0f（>40）" % zui.x)
	_dui(absf(zui.y) < 60.0, "巨鲲吃区 y 不离谱（%.0f）" % zui.y)
	_dui(yu.yao_qu.position == zui, "咬击区与吃区同源（都在嘴上）")
	var qu_zhong := yu.shang_qu.position
	_dui(absf(qu_zhong.length()) > 1.0, "被吃区中心贴躯干质心（%s）" % str(qu_zhong))
	var xin_ban_jing := (shang_xing.shape as CircleShape2D).radius
	_dui(xin_ban_jing >= 42.0 and xin_ban_jing <= 92.0 and
			absf(xin_ban_jing - yuan_ban_jing) > 0.5,
			"被吃区半径换成躯干实测（%.0f）" % xin_ban_jing)

	# ---- 用例 2：翻转朝左，偏移 x 取反 ----
	# 游戏内 flip_h 由移动逻辑每帧按朝向重置（静止=朝右），测试关掉 _process 手动驱动
	var rig_zui := rig.zui_pian_yi()
	_dui(rig_zui.x > 0.0, "rig 偏移接口：朝右 x>0（%.0f）" % rig_zui.x)
	yu.set_process(false)
	yu.get_node("AnimatedSprite2D").flip_h = true
	yu._geng_xin_pan_ding_qu()
	var zui_zuo := yu.zui_qu.position
	_dui(zui_zuo.x < -40.0, "巨鲲朝左：吃区 x 取反（%.0f）" % zui_zuo.x)
	_dui(absf(zui_zuo.y - zui.y) < 0.5, "翻转只动 x 不动 y")
	_dui(rig.zui_pian_yi().x < 0.0, "rig 偏移接口：朝左 x<0")
	yu.set_process(true)

	# ---- 用例 3：回基础形态全部还原 ----
	yu.get_node("AnimatedSprite2D").flip_h = false
	yu._geng_xin_jin_hua_rig(&"")
	for i in 3:
		await get_tree().process_frame
	_dui(not rig.zai_bo(), "rig 已收起")
	_dui(yu.zui_qu.position == Vector2.ZERO and yu.shang_qu.position == Vector2.ZERO,
			"回基础形态：判定区归零")
	var hui_ban_jing := (shang_xing.shape as CircleShape2D).radius
	_dui(absf(hui_ban_jing - yu._shang_yuan_xing_ban_jing) < 0.5,
			"回基础形态：被吃区半径还原 %.0f" % hui_ban_jing)

	yu.queue_free()
	await get_tree().process_frame

	# ---- 用例 4：全 30 形态实测表齐全且量级合理 ----
	var que := []
	for bian in JinHuaRigKu.RIG_LU.keys():
		var pan := JinHuaRigKu.pan_ding(bian)
		var z: Vector2 = pan[&"zui"]
		var g: float = pan[&"qu_gan_gao"]
		if z.x < 700.0 or z.x > 1024.0 or z.y < 0.0 or z.y > 1024.0:
			que.append(String(bian) + " 嘴位越界")
		if g < 300.0 or g > 900.0:
			que.append(String(bian) + " 躯干厚度越界")
	_dui(que.size() == 0, "30 形态判定数据都在画布内且量级合理 %s" % [", ".join(que)])
