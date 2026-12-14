extends Node2D
# 批次 3（2026-11-30）七条用户反馈回归：
#   A 外海可游出九宫：yu.gd 新边界常量 + 夹取矩形放宽（行为断言在 ce_panding 6v3，这里钉源码与肉块夹取）
#   B 外海背景装饰 vfx_wai_hai.gd：确定性排布（同参两次逐字段相等）、全在九宫外、半径内有界、z=-15、main 已挂载
#   C 整套打击感内置 CD（批次 11）：咬击（chi）1.5s 内第二次连顿帧/微震一起拦；大招/被动仍只压闪白
#   D 剧毒突刺空放可出手：射程/半角调大 + 空放 return true（进冷却播起手音）
#   E 千眼齐射特效加大：宽吃玩家体长兜底 + 库内射线 260px/7 道
#   F 全技能范围 ×1.25：JI_NENG_FAN_WEI_BEI 常量 + 四处落点源码钉死
#   F2 批次 5 技能范围上限：范围圈 ≤1.5 体长、位移/射程 ≤3 体长（fan_wei_xiu_zheng 夹取 + 直算距离四处同口径）
#   G 大招镜头 1.2 倍：DA_ZHAO_SHI_YE_BEI 常量 + 取景式源码钉死
# 运行：Godot --headless --path . res://tests/ce_wai_hai_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；失败只 print("FAIL: ...")；收卷打印 Results 后按失败数退出

var passed := 0
var failed := 0

const WAI := preload("res://vfx/all_119/vfx_wai_hai.gd")  # 用 preload 防 --import 前全局类缓存未刷新
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # 剧毒射程角 / 范围乘数常量


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED
	await _pao()
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _deng_liu_su_hui() -> void:
	# 等顿帧走完、流速还回 1（最多 60 帧兜底，别把半速漏给收卷）
	for i in 60:
		if is_equal_approx(Engine.time_scale, 1.0) and VfxImpact.dun_zhen_sheng_yu == 0:
			break
		await get_tree().process_frame


func _pao() -> void:
	var yuan_yu := FileAccess.get_file_as_string("res://scripts/yu.gd")
	var yuan_zhuan := FileAccess.get_file_as_string("res://scripts/yu_zhuan_shu_ku.gd")
	var yuan_miao := FileAccess.get_file_as_string("res://scripts/yu_miao_zhun_ku.gd")
	var yuan_npc := FileAccess.get_file_as_string("res://scripts/yu_npc.gd")
	var yuan_main := FileAccess.get_file_as_string("res://scripts/main.gd")
	# 批次 80 分权：海洋布景/演出镜头实现在 zhu_chang_ku/ 两个管家里
	var yuan_hy := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/hai_yang_bu_jing.gd")
	var yuan_yc := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/yan_chu_guan.gd")
	var yuan_zong := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku/zong_yu.gd")
	var yuan_lan := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku/lan_yu.gd")
	var yuan_shu := FileAccess.get_file_as_string("res://scripts/shu_zhi.gd")
	var yuan_yu_qun := FileAccess.get_file_as_string("res://scripts/yu_qun.gd")
	var yuan_ku := FileAccess.get_file_as_string("res://scripts/te_xiao_ku.gd")
	var yuan_yan := FileAccess.get_file_as_string("res://vfx/all_119/vfx_p1_species_b_12.gd")
	var yuan_wai := FileAccess.get_file_as_string("res://vfx/all_119/vfx_wai_hai.gd")

	# ---- A：外海可游出九宫 ----
	# 批次 68（玩家实测「某个方向一端走不下去」）：活动半径 5000 → 20000
	_dui(yuan_yu.contains("const WAI_HAI_HUO_DONG_BAN_JING := 20000.0"), "yu：外海活动半径常量 20000px（批次 68 放宽）")
	_dui(yuan_yu.contains("- WAI_HAI_HUO_DONG_BAN_JING") and yuan_yu.contains("+ WAI_HAI_HUO_DONG_BAN_JING"),
			"yu：玩家夹取矩形向四向外海各放宽 20000px")
	_dui(yuan_yu.count("WAI_HAI_HUO_DONG_BAN_JING") + yuan_zhuan.count("WAI_HAI_HUO_DONG_BAN_JING") >= 9,
			"yu：常量在边界与肉块夹取多处落地（批次85 肉块夹取搬 yu_zhuan_shu_ku.gd）")
	_dui(yuan_npc.count("Yu.WAI_HAI_HUO_DONG_BAN_JING") >= 4, "yu_npc：两处掉肉夹取同口径放宽（咬肉 + 营养肉）")
	_dui(yuan_yu.contains("TeXiaoKu.bian_jie(Vector2(signf("), "yu：边界警告照新边界算「朝外」方向")

	# ---- B：外海背景装饰 ----
	_dui(WAI.hash01(7, 3) == WAI.hash01(7, 3)
			and WAI.hash01(8, 3) != WAI.hash01(7, 3), "VfxWaiHai：hash 确定性 + 分散性")
	var jiu := Rect2(Vector2.ZERO, Vector2(4128.0, 2304.0))
	var lie_1 := WAI.sheng_cheng_yuan_su(jiu, 12000.0)
	var lie_2 := WAI.sheng_cheng_yuan_su(jiu, 12000.0)
	_dui(lie_1.size() == WAI.YUAN_SU_SHU, "外海元素数量 = %d" % WAI.YUAN_SU_SHU)
	_dui(lie_1 == lie_2, "同参数生成两次逐字段相等（确定性排布，禁 randi/randf）")
	var quan_wai := true
	var quan_zai := true
	var lei_he_fa := true
	var zhong_xin := jiu.get_center()
	for yuan in lie_1:
		if jiu.grow(WAI.HU_CHONG_BIAN_JU).has_point(yuan["wei"]):
			quan_wai = false
		if (yuan["wei"] as Vector2).distance_to(zhong_xin) > 12000.0 + 1.0:
			quan_zai = false
		if int(yuan["lei"]) < 0 or int(yuan["lei"]) > 2:
			lei_he_fa = false
	_dui(quan_wai, "所有元素都在九宫（含缓冲带）之外：外海层只画外面")
	_dui(quan_zai, "所有元素都在九宫中心 12000px 半径内")
	_dui(lei_he_fa, "元素类型只有岩石/沙斑/海草三种")
	var wai: WAI = WAI.new()
	wai.jiu_gong = jiu
	add_child(wai)
	await get_tree().process_frame
	_dui(wai.z_index == -15, "装饰层 z=-15：海图(-10)之下、底盘(-20)之上")
	wai.queue_free()
	await get_tree().process_frame
	_dui(yuan_wai.contains("z_index = -15"), "vfx_wai_hai：源码钉 z=-15")
	_dui(not yuan_wai.contains("randi()") and not yuan_wai.contains("randf()"), "vfx_wai_hai：零全局随机")
	_dui(yuan_hy.contains("VfxWaiHai.new()") and yuan_hy.contains("WaiHaiZhuangShi"), "main：无限海挂载外海装饰层——批次80 实现在 hai_yang_bu_jing.gd")

	# ---- B17：批次 17 背景改单张无缝平铺无限延伸 ----
	_dui(yuan_hy.contains('load("res://assets/sucai/shenhai_beijing/haidi_wuxian_2048x2048.png")'),
			"main：背景换单张 2048 无缝海图（祖海 3×3 整图与视差包退役）——批次80 实现在 hai_yang_bu_jing.gd")
	_dui(yuan_hy.contains("CanvasItem.TEXTURE_REPEAT_ENABLED")
			and yuan_hy.contains("region_enabled = true")
			and yuan_hy.contains("region_rect = Rect2(0, 0, WU_XIAN_DI_PAN_BAN_JING * 2.0, WU_XIAN_DI_PAN_BAN_JING * 2.0)"),
			"main：Haodi 用 region+repeat 铺满 ±10 万 px（与底色盘同界）——批次80 实现在 hai_yang_bu_jing.gd")
	_dui(not yuan_main.contains("Parallax2D.new()") and not yuan_main.contains("assets/bizhi"),
			"main：四层视差与旧贴图引用删干净（不透明海图下纯烧 overdraw）")
	_dui(ResourceLoader.exists("res://assets/sucai/shenhai_beijing/haidi_wuxian_2048x2048.png"),
			"平铺海图在工程内可加载")
	var ping_tu := load("res://assets/sucai/shenhai_beijing/haidi_wuxian_2048x2048.png") as Texture2D
	_dui(ping_tu != null and ping_tu.get_size() == Vector2(2048, 2048), "平铺海图原生 2048×2048")

	# ---- C：闪白内置 CD（行为断言）----
	VfxImpact._shan_nei_zhi.clear()
	Engine.time_scale = 1.0
	var shan_1 := VfxImpact.da_ji(self, 1, Vector2.RIGHT, &"chi")
	_dui(shan_1 != null and VfxImpact.fan_se_zhong(get_tree()), "吃类第一次：闪白亮起")
	await _deng_liu_su_hui()
	var dun_qian := VfxImpact.dun_zhen_sheng_yu
	var shan_2 := VfxImpact.da_ji(self, 1, Vector2.RIGHT, &"chi")
	_dui(shan_2 == null and not VfxImpact.fan_se_zhong(get_tree()), "咬击同类 1.5s 内第二次：整套拦截（闪白不亮，返回 null）")
	_dui(VfxImpact.dun_zhen_sheng_yu == dun_qian, "咬击同类节流那一下：顿帧也拦（批次 11 整套打击感 1.5s 一次，连咬不再每口顿）")
	await _deng_liu_su_hui()
	_dui(dun_qian == 0 or VfxImpact.dun_zhen_sheng_yu == 0, "顿帧收尾：流速回正，不泄漏半速")
	var shan_3 := VfxImpact.da_ji(self, 1, Vector2.RIGHT, &"ji_neng")
	_dui(shan_3 != null, "异类不互斥：吃类刚闪完，技能类照常闪白")
	await _deng_liu_su_hui()
	var shan_4 := VfxImpact.da_ji(self, 1, Vector2.RIGHT)
	var shan_5 := VfxImpact.da_ji(self, 1, Vector2.RIGHT)
	_dui(shan_4 != null and shan_5 != null, "lai_yuan 为空 = 不限（旧行为，ce_te_xiao_sheng_ji 的旧断言不受影响）")
	await _deng_liu_su_hui()
	VfxImpact._shan_nei_zhi.clear()
	var yuan_impact := FileAccess.get_file_as_string("res://vfx/all_119/vfx_impact.gd")
	_dui(yuan_impact.contains("const SHAN_NEI_ZHI_CD := 1500"), "vfx_impact：整套打击感内置 CD = 1.5s（批次 11：咬击顿帧/微震/闪白一起算）")
	_dui(yuan_impact.contains("_man_fang_zhong"), "vfx_impact：大招慢放让位逻辑仍在（回归坑④）")

	# ---- D：剧毒突刺空放可出手 ----
	_dui(is_equal_approx(SHU_ZHI.JU_DU_TU_CI_JU_LI, 2.2) and is_equal_approx(SHU_ZHI.JU_DU_TU_CI_BAN_JIAO, 40.0),
			"剧毒突刺：射程 2.2 身位 / 半角 40°（批次 3 调大）")
	_dui(yuan_zhuan.contains("空放：只演不伤"), "剧毒突刺：无目标也朝朝向刺毒牙（不再无反馈白按）——批次85 实现搬 yu_zhuan_shu_ku.gd")
	_dui(not yuan_yu.contains("if not _shi_fang_ju_du(neng, dang)"), "剧毒突刺：分派处不再按空放拦截（照常进冷却/播音）")

	# ---- E：千眼齐射特效加大 ----
	_dui(yuan_zong.contains("maxf(TeXiaoKu.ti_kuan(yu), TeXiaoKu.ti_kuan(mu) if mu != null else 0.0)"),
			"千眼齐射：电束宽吃玩家体长兜底（不再跟小目标缩成几十像素）")
	_dui(yuan_yan.contains("* 260.0") and yuan_yan.contains("[-3, -2, -1, 0, 1, 2, 3]"),
			"千眼库内演出：射线 260px、7 道齐射（原 165px/5 道）")

	# ---- F：全技能范围 ×1.25 ----
	_dui(is_equal_approx(SHU_ZHI.JI_NENG_FAN_WEI_BEI, 1.25), "shu_zhi：JI_NENG_FAN_WEI_BEI = 1.25")
	_dui(yuan_yu.contains("fan_wei_xiu_zheng(shijie * SHU_ZHI.JI_NENG_FAN_WEI_BEI"), "yu：ji_neng_ban_jing 乘范围乘数（判定/特效/镜头唯一入口）")
	_dui(yuan_zhuan.contains('yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei()'),
			"yu：空间裂缝释放 + 脱手射程同乘（口径一致）——批次85 实现搬 yu_zhuan_shu_ku.gd")
	_dui(yuan_zong.contains("SHU_ZHI.JI_NENG_FAN_WEI_BEI") and yuan_lan.contains("SHU_ZHI.JI_NENG_FAN_WEI_BEI"),
			"zong_yu / lan_yu：释放函数同乘范围乘数")

	# ---- F2：批次 5 技能范围上限（范围圈 1.5 体长 / 位移射程 3 体长）----
	_dui(yuan_yu.contains("const FAN_WEI_SHANG_BEI := 1.5") and yuan_yu.contains("const WEI_YI_SHANG_BEI := 3.0"),
			"yu：范围上限常量（圈 1.5 体长 / 位移 3 体长）")
	_dui(yuan_yu.contains("clampf(shijie_ban_jing, ti_chang() * maxf(zui_xiao_bei, 0.0), shang_xian)"),
			"yu：fan_wei_xiu_zheng 上下限夹取（一处封顶全局生效）")
	_dui(yuan_yu.contains("WEI_YI_SHANG_BEI if zui_xiao_bei >= 1.0 else FAN_WEI_SHANG_BEI"),
			"yu：上限按语义分档（范围圈/位移）")
	_dui(yuan_yu.count("ti_chang() * WEI_YI_SHANG_BEI")
					+ yuan_zhuan.count("yu.ti_chang() * yu.WEI_YI_SHANG_BEI")
					+ yuan_miao.count("yu.ti_chang() * yu.WEI_YI_SHANG_BEI") >= 5,
			"yu：空间裂缝/水刀/幽灵齐射落点等直算距离同上限（口径一致）——批次85 部分实现搬组件库")
	_dui(yuan_yu.count("ti_chang() * FAN_WEI_SHANG_BEI")
					+ yuan_zhuan.count("yu.ti_chang() * yu.FAN_WEI_SHANG_BEI")
					+ yuan_miao.count("yu.ti_chang() * yu.FAN_WEI_SHANG_BEI") >= 2,
			"yu：幽灵齐射爆圈/散布圈直算同上限——批次85 部分实现搬组件库")

	# ---- F3：批次 6 五连修（2026-11-30）----
	_dui(yuan_yu.contains("const SHANG_HAI_TI_XING_JIA := 0.5")
			and yuan_zhuan.contains("liang += ZhangBen.ti_xing_shang_xian() * yu.SHANG_HAI_TI_XING_JIA"),
			"yu：专属技统一入口加「体型上限×0.5」级数伤害（批次25：基数=等级对应上限体型，纯控制技 liang<=0 不加）——批次85 实现搬 yu_zhuan_shu_ku.gd")
	_dui(yuan_yu.contains("jia * bi") and yuan_yu.count("shou_dao_ji_neng\", jia") >= 1,
			"yu：百分比直伤通道（水刀/空间裂缝）两条分支同款加成（首领减半）")
	_dui(yuan_zhuan.contains("var qi: Vector2 = yu.zui_jian_dian()  # 批次 6：水刃从嘴尖喷出")
			and yuan_miao.contains("return yu.zui_jian_dian()"),
			"yu：水刀判定矩形与直线技起点都从嘴尖起（不再隔空）——批次85 实现搬组件库")
	_dui(yuan_yu_qun.contains("zuida_shuliang := 50")
			and yuan_yu_qun.contains("const WAI_KUAI_MEI_KUAI_TIAO := 18")
			and yuan_yu_qun.contains("const WU_XIAN_SHI_TI_SHANG_XIAN := 62"),
			"yu_qun：鱼群密度上调（同屏 50 / 外海块 18 / 实体上限 62）")
	_dui(yuan_yu_qun.contains("const ZUI_XIAO_JIAN_GE := 0.4")
			and yuan_yu_qun.contains("const ZUI_DA_JIAN_GE := 1.2"),
			"yu_qun：刷新间隔 0.4~1.2s（密度；批次 22 起饵料鱼层已删，ER_LIAO 常量不再存在）")
	_dui(yuan_ku.contains("var ban := maxf(fan_wei * 0.5 - dan_kuan * 0.5, dan_kuan * 0.5)"),
			"te_xiao_ku：圈周填充份中心内收半份宽，特效外缘贴齐技能判定圈（磁场不再大一圈）")

	# ---- G：大招镜头 1.2 倍 ----
	_dui(yuan_yc.contains("const DA_ZHAO_SHI_YE_BEI := 1.2") and yuan_yc.contains("zhi_jing * DA_ZHAO_SHI_YE_BEI"),
			"main：大招/专属技镜头取景 = 技能圆直径 ×1.2（原 2 倍太远）——批次80 实现在 yan_chu_guan.gd")
	_dui(yuan_yc.contains("VfxImpact.da_ji(zhu_chang, 2, Vector2.RIGHT.rotated(yu.dang_qian_jiao), &\"ji_neng\")"),
			"main：大招闪白按「技能」归类内置 CD——批次80 实现在 yan_chu_guan.gd（节点参数改走 zhu_chang）")

	# ---- 收卷 ----
	print("Results: %d passed, %d failed" % [passed, failed])
