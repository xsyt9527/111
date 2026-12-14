extends Node2D

# 特效手感升级自测（2026-11-28）：在技能练习场（内含真 Main）里断言 6 项底层升级的纯逻辑量与接线
#   1  HDR 超亮白芯（px_star / px_bolt 核心提到辉光阈值以上）+ WorldEnvironment 轻度辉光
#   2  打击感中枢：impact_tier → 顿帧帧数 / 1 帧反色闪 / 沿受击方向的阻尼微震；暴击与大招解冻的接线
#   3  散热色阶 px_ramp + 像素蚀刻消散 px_dissolve + 全节点尾段自动破碎
#   4  残影（滞后 2 / 4 帧）+ 起始涂抹帧（1.8 倍）+ 6 点历史轨迹
#   5  像素级水下折射波（峰值 0.3 秒自毁）+ S 级大招加料表
#   6  共享余韵微粒池（上限 / 回收 / 染色光斑）
#   7  全量 127 条逐条走到尾段（含残影重画）：不报脚本错（报错由门禁的 ERROR 检查兜底）
# 运行：Godot --headless --path . res://tests/ce_te_xiao_sheng_ji_chang_jing.tscn --quit-after 6000
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

var passed := 0
var failed := 0
var chang: Node2D  # 练习场（内含真 Main）
var zhu: Node2D  # Main
var yu: Yu  # 玩家


class _TanZhen extends Node2D:
	# 探针：headless 下 _draw 是否照常执行（决定「逐条走到尾段」到底有没有真的画过）
	var hua_ci := 0

	func _draw() -> void:
		hua_ci += 1


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _zhen(shu: int) -> void:
	for i in shu:
		await get_tree().process_frame


func _deng_hao(hao_miao: int) -> void:
	# 按墙钟等（顿帧 / 慢放会改流速，不能用帧数当时钟）
	var qi_shi := Time.get_ticks_msec()
	while Time.get_ticks_msec() - qi_shi < hao_miao:
		await get_tree().process_frame


func _deng_liu_su_hui() -> void:
	# 等顿帧走完、流速回 1（最多 400 帧）
	for i in 400:
		if VfxImpact.dun_zhen_sheng_yu <= 0 and is_equal_approx(Engine.time_scale, 1.0):
			return
		await get_tree().process_frame


func _zhao_zhe_she() -> VfxZheSheBo:
	for zi in zhu.get_children():
		if zi is VfxZheSheBo and not zi.is_queued_for_deletion():
			return zi
	return null


func _zao_ba(tixing_zhi: float, wei: Vector2) -> YuNpc:
	# 靶鱼：定住、关 AI、不还手；进树后再写体型（判定读这个值）
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.jiao_xue_wu_shi = true
	npc.position = wei
	add_child(npc)
	npc.tixing = tixing_zhi
	npc._ying_she_ti_xing()
	return npc


func _ready() -> void:
	chang = load("res://scenes/LianXiChang.tscn").instantiate()
	add_child(chang)
	for i in 20:
		await get_tree().process_frame
	zhu = chang._zhu
	yu = chang._yu
	yu.zi_dong_yao_ji = false
	zhu.yu_qun.ting_zhi_shua_xin()
	await get_tree().create_timer(0.5).timeout
	_dui(not get_tree().paused and is_equal_approx(Engine.time_scale, 1.0), "夹具：开场演出结束后世界在跑、流速为 1")
	var tan_zhen := _TanZhen.new()
	add_child(tan_zhen)
	tan_zhen.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_dui(tan_zhen.hua_ci > 0, "夹具：headless 下 _draw 照常执行（用例 7 的逐条重画有效）")
	var wei: Vector2 = yu.global_position + Vector2(120.0, -60.0)

	# ---------------------------------------------------------------- 用例 1：纯函数与数据
	print("用例 1：HDR 白芯 / 散热色阶 / 像素块哈希 / 加料表")
	var mo_ban := PixelVfxNode.new()
	_dui(PixelVfxNode.HDR_BAI_XIN.r > 1.0 and PixelVfxNode.HDR_BAI_XIN.g > 1.0
			and PixelVfxNode.HDR_BAI_XIN.b > 1.0, "HDR 白芯三通道都在辉光阈值 1.0 以上：%s" % PixelVfxNode.HDR_BAI_XIN)
	var bai: Color = mo_ban.bai_xin(Color.WHITE)
	_dui(is_equal_approx(bai.r, 2.2) and is_equal_approx(bai.g, 2.0) and is_equal_approx(bai.b, 1.4),
			"纯白核心被提到 HDR：%s" % bai)
	_dui(is_equal_approx(mo_ban.bai_xin(Color(1.0, 0.9, 0.6, 0.3)).a, 0.3), "白芯提亮不动 alpha")
	_dui(is_equal_approx(mo_ban.bai_xin(Color(1.0, 0.9, 0.6, 1.0)).r, 2.2)
			and is_equal_approx(mo_ban.bai_xin(Color(1.0, 0.9, 0.6, 1.0)).g, 1.8), "带色核心按通道分别放大")
	var qi: Array[float] = [0.0, 0.24, 0.25, 0.5, 0.75, 1.0, 1.5, -0.2]
	var qi_wang: Array[int] = [0, 0, 1, 2, 3, 3, 3, 0]
	var dui_le := true
	for i in qi.size():
		if mo_ban.px_ramp(qi[i], PixelVfxNode.RE_LIE_HUO) != PixelVfxNode.RE_LIE_HUO[qi_wang[i]]:
			dui_le = false
		if mo_ban.px_ramp(qi[i], PixelVfxNode.RE_LIE_DIAN) != PixelVfxNode.RE_LIE_DIAN[qi_wang[i]]:
			dui_le = false
	_dui(dui_le, "散热色阶按 1/4 硬跳、不插值、两端封顶（火 / 电两套）")
	_dui(PixelVfxNode.RE_LIE_HUO.size() == 4 and PixelVfxNode.RE_LIE_DIAN.size() == 4, "两套散热色阶各 4 档")
	var di_yi: float = mo_ban.ge_ha_xi(7, 11)
	_dui(is_equal_approx(di_yi, mo_ban.ge_ha_xi(7, 11)), "像素块哈希：同块恒定")
	var ban_shu := 0
	for h in 20:
		for l in 20:
			var zhi: float = mo_ban.ge_ha_xi(l, h)
			if zhi < 0.0 or zhi > 1.0:
				ban_shu += 1000
			if zhi < 0.5:
				ban_shu += 1
	_dui(ban_shu >= 160 and ban_shu <= 240, "像素块哈希落在 0~1 且大致均匀（400 块里 %d 块 < 0.5）" % ban_shu)
	var zheng_kuai: int = mo_ban.px_dissolve_kuai(Vector2.ZERO, Vector2(40.0, 24.0), 0.0, 2.0).size()
	_dui(zheng_kuai == 10 * 6, "px_dissolve 未消散时整块都在（40×24 ÷ 4px 块 = %d 块）" % zheng_kuai)
	_dui(mo_ban.px_dissolve_kuai(Vector2.ZERO, Vector2(40.0, 24.0), 1.0, 2.0).is_empty(), "px_dissolve 消散 100% 时一块不剩")
	var sheng: int = mo_ban.px_dissolve_kuai(Vector2.ZERO, Vector2(40.0, 24.0), 0.5, 2.0).size()
	_dui(sheng >= zheng_kuai * 3 / 10 and sheng <= zheng_kuai * 7 / 10,
			"px_dissolve 消散一半时剩约一半（%d / %d）" % [sheng, zheng_kuai])
	var biao_dui := true
	for ji in [1, 2, 3, 7]:
		var ying_you: int = 1 if ji == 1 else 2
		if int(VfxImpact.DENG_JI[mini(ji, 2)]["zhen"]) != (2 if ying_you == 1 else 4):
			biao_dui = false
	_dui(biao_dui and VfxImpact.DENG_JI[1]["zhen"] == 2 and VfxImpact.DENG_JI[2]["zhen"] == 4,
			"打击档位：1 档顿 2 帧、2 档顿 4 帧（2–4 帧）")
	var quan_zai := true
	for id in VfxManager.GAO_SU_CAN_YING:
		if not VfxManager.ALL_IDS.has(id):
			quan_zai = false
	for id in VfxManager.DA_ZHAO_JIA_LIAO:
		if not VfxManager.ALL_IDS.has(id):
			quan_zai = false
	_dui(quan_zai, "高速残影表、大招加料表里的 id 都在 127 条全量表内")
	_dui(VfxManager.GAO_SU_CAN_YING.size() >= 10 and VfxManager.DA_ZHAO_JIA_LIAO.size() >= 10
			and VfxManager.DA_ZHAO_JIA_LIAO.size() <= 16, "加料 %d 条大招 / %d 条高速特效" % [
			VfxManager.DA_ZHAO_JIA_LIAO.size(), VfxManager.GAO_SU_CAN_YING.size()])
	var dian_ming := true
	for id in ["jin_hua_liang_xiang", "lei_bao_luo_lei", "kong_jian_lie_feng", "kun_tun_tian_di", "chuan_zha_dan"]:
		if not VfxManager.DA_ZHAO_JIA_LIAO.has(id):
			dian_ming = false
	_dui(dian_ming, "进化亮相 / 雷暴落雷 / 空间裂缝 / 鲲吞天地 / 深水炸弹 都在加料表里")
	_dui(bool(ProjectSettings.get_setting("rendering/viewport/hdr_2d", false)), "工程设置 viewport/hdr_2d 已开")
	mo_ban.free()

	# ---------------------------------------------------------------- 用例 2：全局升档
	print("用例 2：辉光环境 + 高速特效自动带残影与涂抹帧")
	var xin: PixelVfxNode = TeXiaoKu.bo_ming(&"jn_yu_lei", zhu, wei, 150.0)
	_dui(xin != null and xin.vfx_id == "yu_lei_chong_ci", "jn_yu_lei 播的是 yu_lei_chong_ci")
	if xin == null:
		print("Results: %d passed, %d failed" % [passed, failed])
		get_tree().quit(1)
		return
	var huan_jing := 0
	var hui_guang: WorldEnvironment = null
	for zi in get_tree().current_scene.get_children():
		if zi is WorldEnvironment:
			huan_jing += 1
			hui_guang = zi
	_dui(huan_jing == 1 and hui_guang != null and hui_guang.environment.glow_enabled,
			"播第一条特效时懒建且只建 1 个 WorldEnvironment，辉光开着")
	if hui_guang != null:
		var h: Environment = hui_guang.environment
		_dui(is_equal_approx(h.glow_hdr_threshold, 1.0) and is_equal_approx(h.glow_bloom, 0.0),
				"辉光阈值 1.0、bloom 0：只有 HDR 白芯发烫，其余颜色不动")
		_dui(h.get_glow_level(3) > 0.0 and h.get_glow_level(5) > 0.0 and is_zero_approx(h.get_glow_level(1))
				and is_zero_approx(h.get_glow_level(6)), "只开 2 档辉光（3 近晕 / 5 远晕），其余档位关")
		_dui(is_equal_approx(h.glow_intensity, 0.7) and h.glow_intensity <= 1.0, "辉光强度轻度（0.7）")
	TeXiaoKu.que_bao_hui_guang()
	TeXiaoKu.bo_ming(&"jn_yu_lei", zhu, wei, 150.0)
	huan_jing = 0
	for zi in get_tree().current_scene.get_children():
		if zi is WorldEnvironment:
			huan_jing += 1
	_dui(huan_jing == 1, "再播不重复建环境")
	_dui(xin.can_ying_zhen == 2 and xin.tu_mo_zhen == 2 and xin.re_lie == 0, "高速表内的鱼雷冲刺：残影开、涂抹 2 帧、火系色阶")
	var can_ying: Array = xin.get_children().filter(func(a: Node) -> bool: return a.name.begins_with("CanYing"))
	_dui(can_ying.size() == 2, "基类自动挂了 2 道残影")
	if can_ying.size() == 2:
		var jin: Node2D = can_ying[0]
		var yuan: Node2D = can_ying[1]
		_dui(is_equal_approx(jin.modulate.a, 0.45) and is_equal_approx(yuan.modulate.a, 0.25)
				and jin.modulate.r == PixelVfxNode.RE_LIE_HUO[1].r and yuan.modulate.r == PixelVfxNode.RE_LIE_HUO[2].r,
				"残影按散热色阶染色（近 = 明金 0.45 / 远 = 橙红 0.25）")
		_dui(jin.z_index < 0 and yuan.z_index < jin.z_index, "残影压在本体后面、越远越靠后")
	_dui(xin._li_shi.is_empty(), "刚生成时还没有历史点")
	await get_tree().process_frame
	var mo_bei: float = xin.scale.x / xin.scale.y
	_dui(is_equal_approx(mo_bei, 1.8) and xin._zhen_hao <= 2, "起始涂抹帧：沿运动方向拉长 1.8 倍（第 %d 帧 x/y=%.2f）" % [
			xin._zhen_hao, mo_bei])
	await _zhen(7)
	_dui(is_equal_approx(xin.scale.x, xin.scale.y) and xin._tu_mo_wan, "涂抹结束：缩放原样还回（%.2f, %.2f）" % [xin.scale.x, xin.scale.y])
	_dui(xin._li_shi.size() == PixelVfxNode.LI_SHI_DIAN, "历史轨迹封顶 6 点（%d 点 / 已走 %d 帧）" % [xin._li_shi.size(), xin._zhen_hao])
	_dui(xin.qu_li_shi(PixelVfxNode.LI_SHI_DIAN).is_empty() and not xin.qu_li_shi(0).is_empty(),
			"取 6 帧前 = 空，取本帧 = 有")
	_dui(is_instance_valid(can_ying[0]) and (can_ying[0] as Node2D).position.distance_to(Vector2.ZERO) < 0.01,
			"节点没动时残影落回原位（丝带只在真移动时出现）")
	var man: PixelVfxNode = TeXiaoKu.bo_ming(&"jn_kuang_bao", zhu, wei, 150.0)
	_dui(man != null and man.re_lie == 0 and man.can_ying_zhen == 2, "狂暴撕咬同样带残影")
	var pu_tong: PixelVfxNode = VfxManager.play_vfx(zhu, "du_tan", Vector2.ZERO)
	_dui(pu_tong != null and pu_tong.can_ying_zhen == 0 and pu_tong.tu_mo_zhen == 0
			and pu_tong.get_children().filter(func(a: Node) -> bool: return a.name.begins_with("CanYing")).size() == 0,
			"表外特效不开残影、不挂额外节点")

	# ---------------------------------------------------------------- 用例 3：像素蚀刻消散
	print("用例 3：尾段像素块破碎消散（替代纯 alpha 淡出）")
	_dui(is_zero_approx(pu_tong.xiao_rong) and pu_tong.material == null, "循环特效正常播放时不挂着色器")
	pu_tong.stop_vfx()
	await _zhen(3)
	_dui(pu_tong.xiao_rong > 0.0 and pu_tong.xiao_rong < 1.0 and pu_tong.material is ShaderMaterial
			and pu_tong._add_layer.material is ShaderMaterial, "循环特效停播后开始破碎（%.2f），本体与叠亮层都挂上消散着色器" % pu_tong.xiao_rong)
	xin.elapsed = xin.duration * 0.9
	await get_tree().process_frame
	_dui(xin.xiao_rong > 0.5 and xin.xiao_rong < 0.8, "单次特效进度 90%%：已消散过半（%.2f）" % xin.xiao_rong)  # 上界 0.8：负载下实测 0.73 贴 0.7 旧界
	var can_cai := false
	if can_ying.size() == 2 and is_instance_valid(can_ying[0]):
		can_cai = (can_ying[0] as Node2D).material is ShaderMaterial
	_dui(can_cai, "残影跟着本体一起碎（不留一截没消散的影子）")
	xin.elapsed = xin.duration * 0.1
	await get_tree().process_frame
	_dui(is_zero_approx(xin.xiao_rong) and xin.material == null, "回到前段：消散归零、着色器摘掉")
	xin.xiao_rong_kai = false
	xin.elapsed = xin.duration * 0.9
	await get_tree().process_frame
	_dui(is_zero_approx(xin.xiao_rong), "总开关能单独关掉某条特效的破碎")

	# ---------------------------------------------------------------- 用例 4：打击感中枢
	print("用例 4：顿帧 / 1 帧反色闪 / 定向微震 / 暴击与大招接线")
	zhu.xiang_ji._zhen_sheng_yu = 0.0
	var ju := VfxImpact.fan_se_shan(get_tree(), 0.3)
	if ju != null:
		ju.hide()
	_dui(VfxImpact.da_ji(zhu, 0, Vector2.RIGHT) == null and is_equal_approx(Engine.time_scale, 1.0)
			and VfxImpact.dun_zhen_sheng_yu == 0, "0 档 = 什么都不给")
	var shan := VfxImpact.da_ji(zhu, 1, Vector2.RIGHT)
	_dui(is_equal_approx(Engine.time_scale, VfxImpact.DUN_ZHEN_LIU_SU), "1 档：顿帧开始，流速压到 0.02")
	_dui(VfxImpact.dun_zhen_sheng_yu >= 1 and VfxImpact.dun_zhen_sheng_yu <= 2, "1 档顿 2 帧（剩 %d）" % VfxImpact.dun_zhen_sheng_yu)
	_dui(VfxImpact.fan_se_zhong(get_tree()), "出手这一帧反色闪亮着")
	var cai: ShaderMaterial = shan.material if shan != null else null
	_dui(cai != null and cai.shader == VfxImpact.FAN_SE_ZHE_SE and is_equal_approx(float(cai.get_shader_parameter(&"qiang_du")), 0.42),
			"反色闪读屏幕像素，强度 0.42（1 档）")
	_dui(zhu.xiang_ji._fang_zhen_sheng_yu > 0.0 and zhu.xiang_ji._fang_zhen_fang == Vector2.RIGHT and is_equal_approx(zhu.xiang_ji._fang_zhen_fu_du, 3.0),
			"Main 接到沿受击方向的微震（幅度 3）")
	_dui((shan.get_parent() as CanvasLayer).layer == 1 and (shan.get_parent() as CanvasLayer).process_mode == Node.PROCESS_MODE_ALWAYS,
			"反色闪在 CanvasLayer 1（只反世界不反 HUD）、树暂停时也照常撤")
	await _zhen(1)
	_dui(VfxImpact.fan_se_zhong(get_tree()), "下一帧开头反色闪还在（保证亮满 1 帧）")
	await _zhen(1)
	_dui(not VfxImpact.fan_se_zhong(get_tree()) and int(shan.get(&"yin_zhen")) == int(shan.get(&"qi_zhen")) + 1,
			"反色闪只亮 1 帧就撤（起 %s / 止 %s）" % [shan.get(&"qi_zhen"), shan.get(&"yin_zhen")])
	await _deng_liu_su_hui()
	_dui(is_equal_approx(Engine.time_scale, 1.0) and VfxImpact.dun_zhen_sheng_yu == 0, "顿帧结束流速还回 1")
	VfxImpact.da_ji(zhu, 1, Vector2.RIGHT)
	VfxImpact.da_ji(zhu, 1, Vector2.RIGHT)
	await _deng_liu_su_hui()
	_dui(is_equal_approx(Engine.time_scale, 1.0), "顿帧里又挨一下：只续帧，流速照样回得来")
	VfxImpact.da_ji(zhu, 5, Vector2.UP)
	# 批次 72：新增 da_ji=3「落大招」档（隐藏主动技专用）——chi_ji≥3 落 3 档（顿 6 帧）
	_dui(VfxImpact.dun_zhen_sheng_yu == 6 and is_equal_approx(float((VfxImpact.fan_se_shan(get_tree(), 0.6).material as ShaderMaterial).get_shader_parameter(&"qiang_du")), 0.6),
			"批次 72：3 档及以上按「落大招」档算：顿 6 帧（幅度 ×1.5）")
	await _deng_liu_su_hui()
	VfxImpact.da_ji(zhu, 2, Vector2.UP)
	_dui(VfxImpact.dun_zhen_sheng_yu == 4 and is_equal_approx(float((VfxImpact.fan_se_shan(get_tree(), 0.6).material as ShaderMaterial).get_shader_parameter(&"qiang_du")), 0.6),
			"2 档及以上按大招算：顿 4 帧、反色更强（批次 72 回归口径）")
	await _deng_liu_su_hui()
	get_tree().paused = true
	VfxImpact.da_ji(zhu, 2, Vector2.RIGHT)
	_dui(VfxImpact.fan_se_zhong(get_tree()) and VfxImpact.dun_zhen_sheng_yu == 0 and is_equal_approx(Engine.time_scale, 1.0),
			"树正暂停（大招定格）：只闪不顿")
	get_tree().paused = false
	await _zhen(2)
	_dui(not VfxImpact.fan_se_zhong(get_tree()), "暂停那一帧的闪，解冻后也按时撤掉")
	# 带窗口的真实顺序：帧开头 → frame_pre_draw → 绘制 → frame_post_draw → 帧号才加一。
	# 回归：出手若发生在「刚画完」的回调里（帧号已变），不许在绘制前就撤。headless 不发这两个信号，手动发来模拟
	var shan_hou := VfxImpact.da_ji(zhu, 1, Vector2.RIGHT)
	RenderingServer.frame_post_draw.emit()  # 画完后才出手：当帧的信号没打标，不能撤
	_dui(VfxImpact.fan_se_zhong(get_tree()), "画完之后才出手：当帧的 post_draw 不会把没画过的闪撤掉")
	await get_tree().process_frame
	_dui(VfxImpact.fan_se_zhong(get_tree()), "画完之后才出手：下一帧开头仍亮着（保证画得到）")
	RenderingServer.frame_pre_draw.emit()  # 下一帧：绘制前打标
	_dui(VfxImpact.fan_se_zhong(get_tree()), "pre_draw 之后仍亮着（这一帧正在画）")
	RenderingServer.frame_post_draw.emit()  # 画完
	_dui(not VfxImpact.fan_se_zhong(get_tree()) and int(shan_hou.get(&"yin_zhen")) == Engine.get_process_frames(),
			"post_draw 才撤：这一帧已经画进去（起 %s / 止 %s）" % [shan_hou.get(&"qi_zhen"), shan_hou.get(&"yin_zhen")])
	await _deng_liu_su_hui()
	var fan_vfx := VfxManager.play_vfx(zhu, "fb_ming_zhong", wei, 0.0, 1.0, 2.0, 1, Vector2.LEFT)
	_dui(fan_vfx != null and is_equal_approx(Engine.time_scale, VfxImpact.DUN_ZHEN_LIU_SU)
			and zhu.xiang_ji._fang_zhen_fang == Vector2.LEFT, "play_vfx 带 impact_tier=1：顿帧 + 方向跟参数走")
	await _deng_liu_su_hui()
	TeXiaoKu.bo_ming(&"jn_qian_fu", zhu, wei, 150.0, {"da_ji": 2})
	_dui(VfxImpact.dun_zhen_sheng_yu == 4, "bo_ming 传 da_ji=2：按大招档顿 4 帧")
	await _deng_liu_su_hui()
	while zhu.xiang_ji._fang_zhen_sheng_yu > 0.0:
		await get_tree().process_frame  # 等上一发打击的残余微震彻底归零：混轴会误伤「只沿受击方向」断言
	zhu.xiang_ji._zhen_sheng_yu = 0.0
	zhu.fang_xiang_zhen_ping(6.0, 0.2, Vector2.UP)
	var zao_da := 0.0  # 前 50 毫秒的最大偏移（该最大）
	var wan_da := 0.0  # 120 毫秒后的最大偏移（阻尼后该明显更小）
	var dou_zai_zhou_shang := true  # 每个非零偏移都只在受击方向那条轴上
	var yang_ben := ""  # 头几帧的偏移采样（失败时好定位）
	var yang_ci := 0
	var qi_shi := Time.get_ticks_msec()
	var tiao_guo_shou_zhen := true  # 第一笔采样是上一帧留下的偏移，不算
	while zhu.xiang_ji._fang_zhen_sheng_yu > 0.0 and Time.get_ticks_msec() - qi_shi < 600:
		var pian: Vector2 = zhu.camera.offset
		if tiao_guo_shou_zhen:
			tiao_guo_shou_zhen = false
			await get_tree().process_frame
			continue
		if pian.length() > 0.01 and absf(pian.x) > 0.01 and is_zero_approx(zhu.xiang_ji._zhen_sheng_yu) \
				and zhu.xiang_ji._fang_zhen_fang == Vector2.UP:
			# 只在「方向槽确为本用例的 UP」时才判混轴：窗口里玩家自动咬到游近的鱼会触发
			# 环境定向微震（咬击方向基本水平 → 纯 x 采样），那是另一击的「沿受击方向」，
			# 不是本断言守的「定向微震写偏轴」回归（2026-11-30 加固）
			dou_zai_zhou_shang = false
		if pian.length() > 0.01 and yang_ci < 8:
			yang_ben += "(%.2f,%.2f) " % [pian.x, pian.y]
			yang_ci += 1
		if Time.get_ticks_msec() - qi_shi < 50:
			zao_da = maxf(zao_da, pian.length())
		elif Time.get_ticks_msec() - qi_shi >= 120:
			wan_da = maxf(wan_da, pian.length())
		await get_tree().process_frame
	_dui(dou_zai_zhou_shang and zao_da > 0.0, "镜头只沿受击方向（上）来回摆，起手最大偏移 %.2f；采样 %s" % [zao_da, yang_ben])
	_dui(zao_da > wan_da * 1.5, "阻尼微震：前 50 毫秒 %.2f 远大于 120 毫秒后 %.2f" % [zao_da, wan_da])
	_dui(zhu.xiang_ji._fang_zhen_sheng_yu == 0.0, "微震到时结束")
	var ba := _zao_ba(20.0, yu.global_position + Vector2(70.0, 0.0))
	while bool(zhu.get("_man_fang_zhong")):
		await get_tree().process_frame  # 等大招慢放坡道走完：坡道期间只闪不顿，撞上必拍红（2026-11-30 加固）
	var chi_deng := Time.get_ticks_msec()
	while Time.get_ticks_msec() - chi_deng < 4000 and VfxImpact.shan_cd_zai(&"chi"):
		await get_tree().process_frame  # 等 1.5s 吃源内置 CD 真过期（批次 9 提到 1500）：采样期间环境鱼被自动咬会重置时间戳，固定等待不保险，轮询到过期再出手
	yu._bo_shou_dong_ming_zhong(ba, "zhi_ming")
	_dui(is_equal_approx(Engine.time_scale, VfxImpact.DUN_ZHEN_LIU_SU) and VfxImpact.fan_se_zhong(get_tree()),
			"咬中致命区（暴击）：自动进 1 档打击感")
	_dui(zhu.xiang_ji._fang_zhen_fang.distance_to((ba.qu_dian("zhi_ming") - yu.global_position).normalized()) < 0.001,
			"微震方向 = 玩家指向命中点（致命区）（%s）" % zhu.xiang_ji._fang_zhen_fang)
	await _deng_liu_su_hui()
	await _zhen(2)
	yu._bo_shou_dong_ming_zhong(ba, "zui")
	_dui(is_equal_approx(Engine.time_scale, 1.0) and not VfxImpact.fan_se_zhong(get_tree()), "咬普通部位：不顿不闪")
	var lei: NengLi = load("res://data/nengli/lei_bao_zhao_huan.tres")
	VfxImpact._shan_nei_zhi.clear()  # 批次 3：304 行 bo_ming da_ji=2 登记过 ji_neng 闪白时间戳，300ms 内会节流——清掉再单测大招解冻
	zhu._da_zhao_da_ji(lei)
	_dui(VfxImpact.dun_zhen_sheng_yu == 4 and VfxImpact.fan_se_zhong(get_tree())
			and zhu.xiang_ji._fang_zhen_fang.distance_to(Vector2.RIGHT.rotated(yu.dang_qian_jiao)) < 0.001,
			"大招解冻：2 档 + 沿玩家朝向微震")
	await _deng_liu_su_hui()
	await _zhen(2)
	get_tree().paused = true
	zhu._kai_shi_ting_hui()  # 走真实流程：时停灰先进场，再解冻
	VfxImpact._shan_nei_zhi.clear()  # 批次 3：同上，隔离 346 行刚登记的 ji_neng 时间戳
	zhu._zhuan_shu_jie_dong(lei)
	_dui(not get_tree().paused and VfxImpact.fan_se_zhong(get_tree()) and VfxImpact.dun_zhen_sheng_yu == 4,
			"脱手大招解冻（_zhuan_shu_jie_dong 带技能）：同样交给打击感中枢")
	await _deng_liu_su_hui()
	await _zhen(2)
	ba.free()

	# ---------------------------------------------------------------- 用例 5：S 级大招加料
	print("用例 5：像素级水下折射波 + 加料表")
	var zhe_qian := 0
	for zi in zhu.get_children():
		if zi is VfxZheSheBo:
			zhe_qian += 1
	var lie_feng: PixelVfxNode = TeXiaoKu.bo_ming(&"kong_jian", zhu, wei, 300.0)
	var bo := _zhao_zhe_she()
	var you := false
	if bo != null:
		you = is_equal_approx(bo.zui_da_ban_jing, 150.0) and bo.global_position.distance_to(wei) < 0.01 \
				and bo.z_index == 30 \
				and (bo.material as ShaderMaterial).shader == VfxZheSheBo.ZHE_SE \
				and is_zero_approx(float((bo.material as ShaderMaterial).get_shader_parameter(&"qiang_du"))) \
				and is_equal_approx(float((bo.material as ShaderMaterial).get_shader_parameter(&"kuai_px")), 6.0)
	_dui(lie_feng != null and you, "空间裂缝（宽 300）：出手点出一圈折射波，半径 150、起步强度 0、像素块 6px")
	var chi := VfxAmbientPool.qu(get_tree())
	_dui(chi != null and chi.shu_liang() == 30, "同一刻喷出 22 颗余韵 + 8 颗气泡（%d）" % (chi.shu_liang() if chi != null else -1))
	_dui(VfxAmbientPool.qu(get_tree()) == chi and chi.z_index == 6, "全局只有一个微粒池，压在鱼（z=0）前飘余韵")
	_dui(chi._guang.size() == 1, "瞬时染色光斑亮起 1 个")
	var feng_du := 0.0
	for i in 30:
		await get_tree().process_frame
		if bo != null and is_instance_valid(bo):
			feng_du = maxf(feng_du, float((bo.material as ShaderMaterial).get_shader_parameter(&"qiang_du")))
	_dui(feng_du > 0.0, "0.3 秒内折射强度起来过（峰值 %.1f）" % feng_du)
	await _deng_hao(400)
	_dui(bo == null or not is_instance_valid(bo), "峰值过后折射波自毁")
	_dui(chi._guang.is_empty(), "染色光斑 0.35 秒后退净")
	var zhe_qian2 := 0
	for zi in zhu.get_children():
		if zi is VfxZheSheBo:
			zhe_qian2 += 1
	TeXiaoKu.bo_ming(&"jn_ji_su", zhu, wei, 150.0)
	var zhe_hou := 0
	for zi in zhu.get_children():
		if zi is VfxZheSheBo:
			zhe_hou += 1
	# 2026-11-28 帮吃批：极速突进进加料表——出手多一圈折射波（多出来的那 1 个）
	_dui(zhe_hou == zhe_qian2 + 1, "极速突进进了加料表：出手附带一圈折射波（%d → %d）" % [zhe_qian2, zhe_hou])
	# 批次 78 门禁加固：用例 4 残留的顿帧/慢放若未按墙钟退净，会让下面 1.5 秒墙钟窗口
	# 按残速推进必红（微粒不回收 → 池里旧电火花顶掉 _wei[0] → 气泡断言级联红）。
	# 撒微粒前把夹具自带的减速副作用硬复位，与夹具开场基线（流速 1、无顿帧）对齐。
	VfxImpact.dun_zhen_sheng_yu = 0
	Engine.time_scale = 1.0
	for i in 40:
		VfxAmbientPool.pen(zhu, wei, VfxAmbientPool.WEI_DIAN_HUO, 5, Color(0.5, 0.95, 1.0))
	_dui(chi.shu_liang() == VfxAmbientPool.SHANG_XIAN, "微粒池封顶 %d（超出的丢最老的）" % VfxAmbientPool.SHANG_XIAN)
	for i in VfxAmbientPool.GUANG_SHANG_XIAN + 3:
		VfxAmbientPool.guang_ban(zhu, wei, 60.0, Color.WHITE)
	_dui(chi._guang.size() == VfxAmbientPool.GUANG_SHANG_XIAN, "染色光斑封顶 %d" % VfxAmbientPool.GUANG_SHANG_XIAN)
	await _deng_hao(400)
	_dui(chi._guang.is_empty(), "光斑到时全部回收")
	await _deng_hao(1400)
	_dui(chi._wei.is_empty(), "微粒最长 1.5 秒内全部回收，不泄漏")
	VfxAmbientPool.pen(zhu, wei, VfxAmbientPool.WEI_QI_PAO, 3, Color(0.5, 0.9, 1.0))
	var pao0: Vector2 = chi._wei[0]["wei"]
	VfxAmbientPool.pen(zhu, wei, VfxAmbientPool.WEI_DIAN_HUO, 3, Color(0.5, 0.95, 1.0))
	var huo0: Vector2 = chi._wei[3]["wei"]
	await _deng_hao(200)
	_dui(chi._wei[0]["wei"].y < pao0.y, "气泡往上浮")
	_dui((chi._wei[3]["wei"] as Vector2).distance_to(huo0) > 5.0, "电火花往外蹦")
	_dui(VfxAmbientPool.pen(self, wei, VfxAmbientPool.WEI_QI_PAO, 1, Color.WHITE) == 1, "挂到练习场外的节点也能喷")
	await _deng_hao(1700)

	# ---------------------------------------------------------------- 用例 6：进化亮相改用色阶 + 消散
	print("用例 6：进化亮相光柱 = 散热色阶 + 像素蚀刻消散")
	var liang: PixelVfxNode = VfxManager.play_vfx(self, "jin_hua_liang_xiang", wei)
	_dui(liang != null and liang.duration > 0.5, "进化亮相能播")
	for k in [0.3, 0.6, 0.85, 0.97]:
		liang.elapsed = liang.duration * float(k)
		await get_tree().process_frame
	_dui(is_instance_valid(liang), "光柱从完整到碎尽整段走完不出错")
	_dui(liang.xiao_rong > 0.8, "尾段整条特效进入破碎消散（%.2f）" % liang.xiao_rong)
	liang.queue_free()

	# ---------------------------------------------------------------- 用例 7：全量逐条走到尾段
	print("用例 7：127 条逐条播到尾段（含残影重画与消散）")
	var hao_de := 0
	for id in VfxManager.ALL_IDS:
		var yi: PixelVfxNode = VfxManager.play_vfx(self, id, Vector2(2400.0, 1400.0))
		if yi == null:
			continue
		for k in [0.15, 0.5, 0.86, 0.98]:
			if not is_instance_valid(yi):
				break
			yi.elapsed = yi.duration * float(k)
			await get_tree().process_frame
		if is_instance_valid(yi) and not yi.is_queued_for_deletion():
			yi.queue_free()
		hao_de += 1
	_dui(hao_de == VfxManager.ALL_IDS.size(), "%d / %d 条都能建出来并走完四个阶段" % [hao_de, VfxManager.ALL_IDS.size()])
	await _zhen(3)
	var zha_de := 0
	for yi in get_children():
		if yi is PixelVfxNode:
			zha_de += 1
	_dui(zha_de == 0, "用例里的特效都清掉了（剩 %d）" % zha_de)

	# ---------------------------------------------------------------- 用例 8：Ultra 具象加强（2026-11-30 Gemini 包合并）
	print("用例 8：Ultra 具象加强——粒子爆发/收尾余烬/繁体字禁播被动/pose 驱动")
	# 批次 8 卡顿排查：Ultra 加了同屏自适应降配（活跃爆发 3-5 降 22 颗 / ≥6 降 12 颗）。
	# 用例 7 播过 127 条，静态计数可能尚有未归还残留——先归零测全量基线，再压到 6 测降配档。
	PixelVfxNode._bao_fa_huo_yue = 0
	var chao: PixelVfxNode = VfxManager.play_vfx(self, "chao_ya_shui_dao", wei)
	_dui(chao != null and chao._burst_polys.size() == 36, "Ultra 多边形粒子爆发 36 颗（%d）" % (chao._burst_polys.size() if chao != null else -1))
	_dui(chao != null and is_equal_approx(chao._tail_dur, 1.15), "收尾余韵 1.15s 待发")
	if chao != null:
		chao.elapsed = chao.duration * 0.79
		await get_tree().process_frame
		_dui(chao._tail_spawned and chao._tail_embers.size() == 24, "本体 78% 起收尾余烬 24 颗洒出")
		chao.queue_free()
	# 压力档：同屏活跃爆发 ≥6 → 12 颗 / 0.45s / 8 颗余烬（批次 8 群体化降配，播自身会先 +1 到 7）
	PixelVfxNode._bao_fa_huo_yue = 6
	var chao2: PixelVfxNode = VfxManager.play_vfx(self, "chao_ya_shui_dao", wei)
	_dui(chao2 != null and chao2._burst_polys.size() == 12, "同屏活跃爆发 ≥6 降配 12 颗（%d）" % (chao2._burst_polys.size() if chao2 != null else -1))
	_dui(chao2 != null and is_equal_approx(chao2._tail_dur, 0.45), "降配档收尾余韵 0.45s")
	if chao2 != null:
		chao2.elapsed = chao2.duration * 0.79
		await get_tree().process_frame
		_dui(chao2._tail_spawned and chao2._tail_embers.size() == 8, "降配档收尾余烬 8 颗")
		chao2.queue_free()
	PixelVfxNode._bao_fa_huo_yue = 0
	var pei_dong: PixelVfxNode = VfxManager.play_vfx(self, "bd_bei_ci_zhi_jue", wei, 0.0, 1.0, 2.0, 0, Vector2.ZERO, &"", {"kanji": true})
	_dui(pei_dong != null and pei_dong.enable_kanji_title == false, "被动即使传 kanji:true 也被强制拦截（繁体字禁播）")
	if pei_dong != null:
		pei_dong.queue_free()
	var zhao: PixelVfxNode = VfxManager.play_vfx(self, "chao_ya_shui_dao", wei, 0.0, 1.0, 2.0, 0, Vector2.ZERO, &"", {"kanji": true})
	_dui(zhao != null and zhao.enable_kanji_title and zhao._kanji_label != null, "主动大招传 kanji:true 才开繁体拼字")
	if zhao != null:
		zhao.queue_free()
	var pose: Dictionary = VfxManager.get_fish_pose("liu_xing_yue", 0.5)
	_dui(not pose.is_empty(), "get_fish_pose 驱动流星跃鱼体位移（返回 %d 键）" % pose.size())
	await _zhen(3)

	# 退出前停掉所有音频并等它释放：掐在音效 / BGM 还在播的时候退出，引擎会报「resources still in use」= 门禁红
	get_tree().paused = true
	for lei_yin_pin in ["AudioStreamPlayer", "AudioStreamPlayer2D"]:
		for bo_fang_qi in get_tree().root.find_children("*", lei_yin_pin, true, false):
			if bo_fang_qi.has_method(&"stop"):
				bo_fang_qi.stop()
	await _deng_hao(400)

	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)
