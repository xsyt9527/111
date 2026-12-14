extends SceneTree
# 新库映射覆盖审计：逐键检查 xin_ku_id 是否命中 all_119（未命中 = 静默回退旧图集特效）
# 输出三类：OK（新库）/ MISS_XIN_KU（映射表有但库里没有）/ MISS_MAP（映射表都没有）

func _init() -> void:
	var hao := 0
	var huai := 0
	print("==== JI_NENG_KU（42 主动技）====")
	for neng in TeXiaoKu.JI_NENG_KU:
		var jian: StringName = TeXiaoKu.JI_NENG_KU[neng]
		var xin := TeXiaoKu.xin_ku_id(jian)
		if xin == "":
			huai += 1
			print("MISS %s (v2键=%s) → 回退旧图集" % [String(neng), String(jian)])
		else:
			hao += 1
	print("==== CHUAN_KU（机械船八招，批次 18 贴图本体）====")
	# 批次 18 口径：chuan_* 本体已改为 v2 贴图特效，xin_ku_id 故意不命中程序库
	#（见 te_xiao_ku.xin_ku_id 的 chuan_ 前缀豁免），断言改为
	# 「ZI_YUAN 有图集且 qu_lu 能解析出 SpriteFrames」
	for jian in TeXiaoKu.CHUAN_KU:
		if TeXiaoKu.you(jian):
			hao += 1
		else:
			huai += 1
			print("MISS %s → 贴图本体缺失（图集/json 未生成或未导入）" % String(jian))
	print("==== BEI_DONG_KU（全部被动）====")
	for pei in TeXiaoKu.BEI_DONG_KU:
		var jian: StringName = TeXiaoKu.BEI_DONG_KU[pei]["key"]
		var xin := TeXiaoKu.xin_ku_id(jian)
		if xin == "":
			huai += 1
			print("MISS %s (v2键=%s) → 回退旧图集" % [String(pei), String(jian)])
		else:
			hao += 1
	print("==== FAN_KUI / ZHUANG_TAI / JIE_MIAN ====")
	for ming in TeXiaoKu.FAN_KUI:
		var jian: StringName = TeXiaoKu.FAN_KUI[ming]["key"]
		if TeXiaoKu.xin_ku_id(jian) == "":
			huai += 1
			print("MISS fk %s (v2键=%s)" % [String(ming), String(jian)])
	for ming in TeXiaoKu.ZHUANG_TAI_KU:
		if TeXiaoKu.xin_ku_id(TeXiaoKu.ZHUANG_TAI_KU[ming]) == "":
			huai += 1
			print("MISS zt %s" % String(ming))
	for ming in TeXiaoKu.JIE_MIAN_KU:
		var jian: StringName = TeXiaoKu.JIE_MIAN_KU[ming]["key"]
		if TeXiaoKu.xin_ku_id(jian) == "":
			huai += 1
			print("MISS jm %s (v2键=%s)" % [String(ming), String(jian)])
	print("==== 结果：命中 %d，回退旧图集 %d ====" % [hao, huai])
	quit(0)
