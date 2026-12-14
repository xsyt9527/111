extends Node2D
# 进化逼真演出测试（2026-11-27）：三段式（聚能 → 白闪换装 → 落定）+ 进化专属双音效
# 1) 直连路径不回归：无演出标志 jin_hua_wei → 外观立即换新
# 2) 演出路径：换装推迟到白闪时刻（3.0s，演出 5 秒 + 时停灰 + 世界冻结），账本先行、外观压后
# 3) 演出层契约：分支光立即可见、形态名就位、白闪不提前；白闪后换装完成
# 4) 守卫：演出中账本复位 → 延迟换装作废，不污染新局
# 5) 音效接线：jin_hua_qi / jin_hua_bao 在册；演出时长放宽到三段式
# 纪律：退出码是唯一门禁语言

var passed := 0
var failed := 0


class _ZhenZhuang extends Node2D:
	# 震屏桩：演出的父节点。真 Main 靠 has_method(&"zhen_ping") 被探测，这里把调用参数记下来
	var ji_lu: Array = []

	func zhen_ping(fu_du: float, shi_chang: float) -> void:
		ji_lu.append([fu_du, shi_chang])


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _jia_ju() -> Array:
	# 夹具：清账本 → 蜗牛鱼开局 → Lv.6 → 新玩家鱼。返回 [yu, ben]
	for hai in get_tree().get_nodes_in_group("player"):
		hai.queue_free()
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(ZhangBen.MO_REN_XING_TAI)
	ZhangBen.deng_ji = 6
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	add_child(yu)
	for i in 5:
		await get_tree().process_frame
	return [yu, yu.get_node("AnimatedSprite2D")]


func _ready() -> void:
	# 分支表要先定下开局形态再取（dang_qian_yu_zhong 依赖开局）
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(ZhangBen.MO_REN_XING_TAI)
	var fen_zhi: Array = JinHuaKu.wan_jia_fen_zhi(ZhangBen.dang_qian_yu_zhong())
	_dui(fen_zhi.size() >= 2, "夹具：蜗牛鱼至少 2 条可用进化分支（实测 %d）" % fen_zhi.size())

	# ---- 用例 1：直连路径不回归（无演出标志 → 立即换装）----
	var jia: Array = await _jia_ju()
	var yu1: Yu = jia[0]
	var ben1: AnimatedSprite2D = jia[1]
	var jiu_wai1 := ben1.sprite_frames
	_dui(not ZhangBen.jin_hua_yan_chu_zhong, "前置：直连路径无演出标志")
	_dui(ZhangBen.jin_hua_wei(fen_zhi[0]), "直连 jin_hua_wei 放行")
	await get_tree().process_frame
	_dui(ben1.sprite_frames != jiu_wai1, "直连路径：外观立即换新")
	_dui(ZhangBen.dang_qian_jin_hua == fen_zhi[0], "直连路径：账本记下形态")
	yu1.queue_free()

	# ---- 用例 2：演出路径（弹窗同款：先立标志再入账 → 换装推迟）----
	jia = await _jia_ju()
	var yu2: Yu = jia[0]
	var ben2: AnimatedSprite2D = jia[1]
	# 震屏桩：演出层的父节点。真 Main 的震屏靠 has_method 探测，这里记下调用参数
	var zhuang := _ZhenZhuang.new()
	add_child(zhuang)
	var yan_chu: CanvasLayer = load("res://scenes/JinHuaYanChu.tscn").instantiate()
	zhuang.add_child(yan_chu)
	await get_tree().process_frame
	# 进场初始态：暗幕必须全透明。暗幕是在 _jin_zhi() 之后才建的，默认 alpha=1，
	# 不显式归零的话一进 Main 整个世界就被它盖黑（2026-11-27 实机复现）
	var an_mu: ColorRect = yan_chu.get_child(0) as ColorRect
	_dui(an_mu != null and an_mu.modulate.a == 0.0, "演出层：未演出时暗幕全透明（进场不黑屏）")
	var hui: ColorRect = TeXiaoKu.shi_ting_hui_ju()
	_dui(hui != null and not hui.visible, "时停灰：未演出时灰屏隐藏")
	var ceng := hui.get_parent() as CanvasLayer
	_dui(ceng.layer == 1 and ceng.get_parent().get_child(0) == ceng,
			"时停灰：层 1 且排在场景最前（只盖世界、先于 HUD 绘制）")
	var form2: JinHua = fen_zhi[1]
	ZhangBen.kai_shi_jin_hua_yan_chu()  # 弹窗选分支前的同款手续
	var jiu_wai2 := ben2.sprite_frames
	_dui(ZhangBen.jin_hua_wei(form2), "演出路径 jin_hua_wei 放行")
	await get_tree().process_frame
	_dui(ben2.sprite_frames == jiu_wai2, "演出路径：白闪前外观未换（推迟换装）")
	_dui(ZhangBen.dang_qian_jin_hua == form2, "演出路径：账本已先行记形态")
	_dui(yu2.wudi, "演出路径：全程免伤已立")
	_dui(yan_chu.fen_zhi_guang.modulate.a > 0.0, "演出层：分支光开场即可见")
	_dui(yan_chu.ming_zi.text == "进化 · " + form2.ming_zi, "演出层：形态名开场就位")
	_dui(yan_chu.bai_shan.modulate.a == 0.0, "演出层：白闪未提前")
	_dui(ZhangBen.jin_hua_dong_jie, "进化时停：演出中立起世界冻结开关")
	# 聚能中段（1.0s）：T3 着色器已挂上并在发白；灰屏铺满；计时全停
	await get_tree().create_timer(1.0).timeout
	var cai2 := ben2.material as ShaderMaterial
	_dui(cai2 != null and cai2.shader == yu2.JIN_HUA_JU_NENG_ZHE_SE, "聚能：鱼身挂上 T3 聚能着色器")
	_dui(cai2 != null and float(cai2.get_shader_parameter(&"white_out")) > 0.05,
			"聚能：鱼身发白强度在升（实测 %.2f）" % (float(cai2.get_shader_parameter(&"white_out")) if cai2 != null else -1.0))
	_dui(cai2 != null and float(cai2.get_shader_parameter(&"rim_intensity")) > 0.1, "聚能：金边描边光在亮")
	_dui(hui != null and is_instance_valid(hui) and hui.visible
			and float((hui.material as ShaderMaterial).get_shader_parameter(&"desat_amount")) > 0.5,
			"时停灰：聚能中全屏去色已铺满")
	_dui(float((hui.material as ShaderMaterial).get_shader_parameter(&"keep_px")) > 0.0,
			"时停灰：主角周围保留原色（keep_px > 0）")
	var shi_qian := ZhangBen.ju_nei_shi_jian
	await get_tree().create_timer(0.5).timeout
	_dui(is_equal_approx(ZhangBen.ju_nei_shi_jian, shi_qian), "进化时停：局内计时 0.5 秒内不走")
	_dui(zhuang.ji_lu.is_empty(), "震屏：换装前不震")
	_dui(ben2.sprite_frames == jiu_wai2, "演出路径：3 秒前外观仍未换")
	# 等过换装时刻（3.0s）+ 余量
	await get_tree().create_timer(1.1).timeout  # 此刻约 2.6s：换装前夕
	var cai_m := ben2.material as ShaderMaterial
	_dui(cai_m != null and float(cai_m.get_shader_parameter(&"white_out")) > 0.5,
			"聚能：换装前夕鱼身已发白过半（实测 %.2f）" % (float(cai_m.get_shader_parameter(&"white_out")) if cai_m != null else -1.0))
	_dui(yan_chu.bai_shan.modulate.a == 0.0, "演出层：换装前夕白闪仍未亮")
	await get_tree().create_timer(0.6).timeout  # 换装后 0.2 秒：白光正在退（0.5s 退净）
	_dui(ben2.sprite_frames != jiu_wai2, "演出路径：白闪后外观已换新")
	_dui(yan_chu.bai_shan.modulate.a > 0.0, "演出层：白闪正亮/衰减中")
	_dui(yan_chu.ming_zi.modulate.a > 0.0, "演出层：形态名已浮现")
	_dui(yu2.wudi, "白闪后免伤仍在（覆盖全程 5s）")
	_dui(ben2.material == null, "换装：T3 聚能着色器已摘掉，新形态原色亮相")
	var bao_fa := false
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if is_instance_valid(jie) and jie.get_meta(&"texiao_key", &"") == &"jin_hua_bao_fa":
			bao_fa = true
	_dui(bao_fa, "换装：T2 进化亮相爆发在播")
	_dui(zhuang.ji_lu.size() == 1 and is_equal_approx(zhuang.ji_lu[0][0], 9.0),
			"震屏：换装那一刻镜头震一下（幅度 9，共 %d 次）" % zhuang.ji_lu.size())
	ZhangBen.jie_shu_jin_hua_yan_chu()
	_dui(not ZhangBen.jin_hua_dong_jie, "进化时停：演出结束解冻")
	ZhangBen.jin_hua_dong_jie = true
	ZhangBen.jie_shu_jin_hua_yan_chu()
	_dui(not ZhangBen.jin_hua_dong_jie, "进化时停：不在演出中调用结束也解冻（开关不残留）")
	await get_tree().create_timer(2.1).timeout  # 等演出自己走完 5 秒（此刻约 3.2s）
	_dui(not is_instance_valid(hui) or not hui.visible, "时停灰：演出收尾后整张隐藏")
	yan_chu.queue_free()  # 演出层收走：下面还要用 yu2 算镜头倍率，玩家稍后再放

	# ---- 用例 2b：Main 震屏本体 + 专属技镜头倍率（纯逻辑，不进树）----
	var jing_tou := Camera2D.new()
	var zhu_ban: Node2D = Node2D.new()
	zhu_ban.set_script(load("res://scripts/main.gd"))
	zhu_ban.camera = jing_tou
	zhu_ban.yu = yu2
	zhu_ban.zhen_ping(8.0, 0.2)
	var zui_da := 0.0
	for i in 12:
		zhu_ban._zou_zhen_ping(0.016)
		zui_da = maxf(zui_da, jing_tou.offset.length())
	_dui(zui_da > 0.0 and zui_da <= 8.0, "震屏：抖动幅度在 0~8 之间（实测 %.2f）" % zui_da)
	for i in 20:
		zhu_ban._zou_zhen_ping(0.05)
	_dui(jing_tou.offset == Vector2.ZERO, "震屏：震完 offset 归零，不留残偏移")
	var kong_que: NengLi = load("res://data/nengli/kong_que_huan_ying.tres")
	var ban_kq := yu2.ji_neng_ban_jing(kong_que, 1)
	# 批次 10：探索基准随等级拉远（×1.04/级），「装得下就不动」的不动点 = 基准 zoom 1/_shi_jiao_bei()，不再是恒 1.0
	var ji_bei: float = 1.0 / zhu_ban._shi_jiao_bei()
	var bei_kq := float(zhu_ban.zhuan_shu_jing_tou_bei(kong_que, Vector2(1280.0, 720.0)))
	_dui(is_equal_approx(bei_kq, minf(ji_bei, 720.0 / (ban_kq * 4.0))),
			"专属技镜头：倍率 = min(基准, 短边 ÷（技能圆直径 × 2）)（半径 %.1f → %.3f）" % [ban_kq, bei_kq])
	_dui(720.0 / bei_kq >= ban_kq * 4.0 - 0.01, "专属技镜头：拉远后画面短边 ≥ 技能圆直径 × 2")
	var bei_da := float(zhu_ban.zhuan_shu_jing_tou_bei(kong_que, Vector2(99999.0, 99999.0)))
	_dui(is_equal_approx(bei_da, ji_bei), "专属技镜头：装得下就不动（保持探索基准），只拉远不拉近（倍率 %.3f）" % bei_da)
	jing_tou.free()
	zhu_ban.free()
	zhuang.queue_free()
	yu2.queue_free()

	# ---- 用例 3：守卫 —— 演出中账本复位，延迟换装作废 ----
	jia = await _jia_ju()
	var yu3: Yu = jia[0]
	var ben3: AnimatedSprite2D = jia[1]
	await get_tree().process_frame
	var form3: JinHua = fen_zhi[0]
	ZhangBen.kai_shi_jin_hua_yan_chu()
	var jiu_wai3 := ben3.sprite_frames
	_dui(ZhangBen.jin_hua_wei(form3), "守卫用例 jin_hua_wei 放行")
	await get_tree().process_frame
	ZhangBen.chong_zhi()  # 模拟测试收卷/重开局：演出中账本归零
	_dui(ZhangBen.dang_qian_jin_hua == null, "守卫：复位后形态引用清空")
	_dui(not ZhangBen.jin_hua_dong_jie, "守卫：账本复位连同时停冻结一起清掉")
	await get_tree().create_timer(3.25).timeout  # 等过换装时刻（3.0s），确认作废分支真的走过
	_dui(ben3.sprite_frames == jiu_wai3, "守卫：延迟换装作废，旧外观未被污染")
	_dui(ben3.material == null, "守卫：作废时聚能着色器一并摘掉")
	yu3.queue_free()

	# ---- 用例 4：音效接线与时长 ----
	_dui(YinXiang.YIN_XIAO_BIAO.has(&"jin_hua_qi") and YinXiang.YIN_XIAO_BIAO[&"jin_hua_qi"] != null,
			"音效：进化聚能 riser（jin_hua_qi）在册")
	_dui(YinXiang.YIN_XIAO_BIAO.has(&"jin_hua_bao") and YinXiang.YIN_XIAO_BIAO[&"jin_hua_bao"] != null,
			"音效：进化亮相乐句（jin_hua_bao）在册")
	_dui(is_equal_approx(ZhangBen.jin_hua_yan_chu_shi_chang, 5.0) and is_equal_approx(Yu.JIN_HUA_HUAN_ZHUANG_SHI_KE, 3.0),
			"演出时长 5 秒、换装在第 3 秒（实测 %.1fs）" % ZhangBen.jin_hua_yan_chu_shi_chang)

	print("Results: %d passed, %d failed" % [passed, failed])
	# 掐断的流要墙钟时间才被音频线程释放引用（与 ce_panding 收卷同一道手续）
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	var jie_guo := 1 if failed > 0 else 0
	get_tree().create_timer(0.3).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
