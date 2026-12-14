extends Node2D
# 门禁测试：位图增强层库（2026-11-30 拍板走 B：程序特效打底，位图叠上面）
# 1) 契约：bo() 对 8 个注册键各起一层（组/元数据/帧数/缩放），z_index=6 压在鱼与程序特效（同层 z=0）之上
# 2) 生命周期：一次性层播完自毁；循环层 chi_xu 到点自毁；未注册键 / 关总开关 → null
# 3) 接线钉死：8 个技能源码里都写了对应的 zq_* 调用（防止后续改动悄悄拔掉增强层）
# 纪律：退出码是唯一门禁语言

var passed := 0
var failed := 0


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _ready() -> void:
	await get_tree().process_frame  # 等场景装配完：_ready 里直接 add_child 会撞 "parent busy"
	# ---- 用例 1：8 个注册键逐一起层 ----
	var mu_biao := {
		&"zq_tai_sui_bao": 10, &"zq_tai_sui_halo": 4, &"zq_liu_xing_wei": 8,
		&"zq_feng_juan_er": 6, &"zq_qian_yan_sao": 6, &"zq_tun_xing_yun": 4,
		&"zq_shi_hua_bo": 8, &"zq_qiang_suan_pao": 4,
	}
	var qi_dian := Vector2(500.0, 500.0)
	for jian: StringName in mu_biao:
		var ceng := TeXiaoZengQiang.bo(jian, self, qi_dian, 200.0,
				{"jiao": 0.5, "chi_xu": 5.0})  # 循环层给足存活时间，别在断言中途自毁
		_dui(ceng != null, "%s：增强层节点存在" % String(jian))
		if ceng == null:
			continue
		_dui(ceng.is_in_group(&"zeng_qiang_ceng"), "%s：进组 zeng_qiang_ceng" % String(jian))
		_dui(ceng.get_meta(&"zeng_qiang_key", &"") == jian, "%s：元数据键一致" % String(jian))
		_dui(ceng.z_index == 6, "%s：z_index=6 压在玩家鱼与程序特效（z=0）之上做位图精修" % String(jian))
		var zhen_shu: int = ceng.sprite_frames.get_frame_count(&"default")
		_dui(zhen_shu == mu_biao[jian], "%s：帧数 %d（期望 %d）" % [String(jian), zhen_shu, mu_biao[jian]])
		var zhen_kuan: float = float(ceng.sprite_frames.get_frame_texture(&"default", 0).get_width())
		_dui(absf(ceng.scale.x - 200.0 / zhen_kuan) < 0.01,
				"%s：缩放按目标宽 200px 换算（%.2f）" % [String(jian), ceng.scale.x])
		_dui(absf(wrapf(ceng.rotation - 0.5, -PI, PI)) < 0.01, "%s：jiao 朝向生效" % String(jian))
		_dui(ceng.is_playing(), "%s：已在播放" % String(jian))
		ceng.queue_free()

	# ---- 用例 2：未注册键 / 素材兜底 ----
	_dui(TeXiaoZengQiang.bo(&"bu_cun_zai_de_jian", self, qi_dian, 100.0) == null,
			"未注册键安静返回 null（调用方零负担）")
	_dui(TeXiaoZengQiang.bo(&"zq_tai_sui_bao", null, qi_dian, 100.0) == null,
			"gen 无效时返回 null")

	# ---- 用例 3：生命周期（一次性播完自毁 / 循环层到点自毁）----
	var yi_ci := TeXiaoZengQiang.bo(&"zq_liu_xing_wei", self, qi_dian, 150.0)
	_dui(yi_ci != null, "一次性层（流星跃落地环）已起")
	await get_tree().create_timer(1.2).timeout  # 8 帧 @12fps ≈ 0.67 秒，留余量
	_dui(not is_instance_valid(yi_ci) or yi_ci.is_queued_for_deletion(),
			"一次性层播完 animation_finished 自毁")
	var xun_huan := TeXiaoZengQiang.bo(&"zq_tai_sui_halo", self, qi_dian, 120.0,
			{"chi_xu": 0.2})
	_dui(xun_huan != null, "循环层（诱饵星晕）已起")
	await get_tree().create_timer(0.6).timeout
	_dui(not is_instance_valid(xun_huan) or xun_huan.is_queued_for_deletion(),
			"循环层 chi_xu=0.2 秒后到点自毁")

	# ---- 用例 4：接线钉死（源码里必须有 zq_* 调用，防悄悄拔掉）----
	var jie_xian := {
		"res://scripts/yu_zhuan_shu_ku.gd": [&"zq_tai_sui_bao", &"zq_feng_juan_er",
			&"zq_shi_hua_bo", &"zq_qiang_suan_pao"],
		"res://scripts/zhuan_shu_ku/zong_yu.gd": [&"zq_liu_xing_wei", &"zq_qian_yan_sao"],
		"res://scripts/zhuan_shu_ku/fen_yu.gd": [&"zq_tun_xing_yun"],
		"res://scripts/rou_kuai.gd": [&"zq_tai_sui_halo"],
	}
	for lu: String in jie_xian:
		var wen := FileAccess.open(lu, FileAccess.READ)
		_dui(wen != null, "源码可读：" + lu)
		if wen == null:
			continue
		var quan: String = wen.get_as_text()
		for jian: StringName in jie_xian[lu]:
			_dui(quan.contains(String(jian)), "%s 已接线 %s" % [lu.get_file(), String(jian)])

	print("Results: %d passed, %d failed" % [passed, failed])
	var jie_guo := 1 if failed > 0 else 0
	get_tree().create_timer(0.3).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
