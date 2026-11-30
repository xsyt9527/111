extends Node2D
# 冒烟测试：技能练习场（2026-11-27 批次）
# 1) 稻草人：站桩不游动、不索敌、体型会回满
# 2) 通用技装备：主动入槽、被动叠层
# 3) 专属技：点它自动换鱼种+进化形态，且已装的通用技保留
# 4) 练习场冻结：局内时钟/经验归零、饥饿拉满
# 5) 清空：回初始、专属卸下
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


func _shu_shen_shang(yu: Node) -> int:
	# 玩家身上的特效数：跟随目标==玩家（含跟随容器里的）、或直接挂在玩家子树里的；已在渐隐的不算
	var shu := 0
	for jie in get_tree().get_nodes_in_group(TeXiaoKu.ZU_V2):
		if not is_instance_valid(jie) or jie.is_queued_for_deletion():
			continue
		if jie is PixelVfxNode and jie.stopping:
			continue
		var shu_ge := false
		if yu.is_ancestor_of(jie):
			shu_ge = true
		else:
			var fu := jie.get_parent()
			for hou_xuan in [jie, fu]:
				if hou_xuan == null:
					continue
				var mu = hou_xuan.get(&"mu_biao") if hou_xuan.get(&"mu_biao") != null else null
				if mu != null and is_instance_valid(mu) and mu == yu:
					shu_ge = true
		if shu_ge:
			shu += 1
	return shu


func _ready() -> void:
	var chang: Node2D = load("res://scenes/LianXiChang.tscn").instantiate()
	add_child(chang)
	for i in 20:
		await get_tree().process_frame  # 等 Main/稻草人/面板就绪

	# ---- 用例 1：稻草人站桩 ----
	var cao: YuNpc = chang._dao_cao
	_dui(cao != null and is_instance_valid(cao), "稻草人已摆放")
	_dui(not cao.ai_kai_qi and cao.jiao_xue_wu_shi, "稻草人：AI 关闭 + 教学无视（不还手）")
	var wei_qian := cao.position
	for i in 45:
		await get_tree().process_frame
	_dui(cao.position.distance_to(wei_qian) < 8.0, "稻草人站桩：1 秒内位移 < 8px")
	# 打掉一半体型 → 等 2.5 秒 → 回满
	cao.tixing = 1.0
	await get_tree().create_timer(2.5).timeout
	_dui(absf(cao.tixing - chang.DAO_CAO_TI_XING) < 0.01, "稻草人体型自动回满（%.1f）" % cao.tixing)

	# ---- 用例 2：通用技装备 ----
	var kuang: NengLi = chang._zhao_neng(&"kuang_bao_si_yao")
	var du_xian: NengLi = chang._zhao_neng(&"du_xian")
	chang._dian_ji_neng(kuang)
	_dui(ZhangBen.zhuang_lei(&"kuang_bao_si_yao"), "主动装备：狂暴撕咬入槽")
	chang._dian_ji_neng(du_xian)
	chang._dian_ji_neng(du_xian)
	_dui(ZhangBen.dang_qian_bei_dong_ceng(&"du_xian") == 2, "被动叠层：毒腺 ×2")

	# ---- 用例 3：专属技换形态（跨鱼种），通用技与层数保留 ----
	_dui(not get_tree().paused, "练习场启动后全树未暂停（等级后置拉高绕开开局弹窗）")
	chang._dian_ji_neng(chang._zhao_neng(&"po_kong_fu_chong"))
	await get_tree().process_frame
	_dui(ZhangBen.dang_qian_jin_hua != null
			and ZhangBen.dang_qian_jin_hua.bian_hao == &"lie_kong_fei_yu",
			"专属技：自动进化成裂空飞鱼")
	_dui(ZhangBen.dang_qian_yu_zhong() == &"qi_yu" and chang._ji_yu_bian_hao == &"qi_yu",
			"专属技：鱼种跟随切换（蜗牛鱼→旗鱼）")
	_dui(ZhangBen.zhuang_lei(&"kuang_bao_si_yao"), "换形态后通用主动保留")
	_dui(ZhangBen.dang_qian_bei_dong_ceng(&"du_xian") == 2, "换形态后通用被动层数保留（×2）")
	_dui(ZhangBen.zhuang_lei(&"po_kong_fu_chong"), "破空俯冲随形态装配")

	# ---- 用例 4：练习场冻结 ----
	chang._process(0.016)
	_dui(ZhangBen.ju_nei_shi_jian == 0.0, "局内时钟冻结（不出机器船/不结算）")
	_dui(ZhangBen.jing_yan == 0, "经验冻结（不弹升级三选一）")
	_dui(ZhangBen.ji_e == ZhangBen.JI_E_SHANG_XIAN, "饥饿冻结拉满")
	_dui(chang._yu != null and chang._yu.wudi, "玩家无敌开启")

	# ---- 用例 5：无冷却开关（训练营式）----
	# 关着：冷却正常倒数
	chang._yu.zhu_dong_leng_que[&"kuang_bao_si_yao"] = 5.0
	chang._process(0.1)
	_dui(chang._yu.zhu_dong_leng_que.get(&"kuang_bao_si_yao", 0.0) > 0.0,
			"无冷却关：冷却正常倒数（未清空）")
	# 打开：填进冷却表的条目当帧被清空
	chang._qie_wu_leng_que()
	chang._yu.zhu_dong_leng_que[&"kuang_bao_si_yao"] = 5.0
	chang._process(0.1)
	_dui(chang._wu_leng_que and chang._wu_leng_btn.text == "无冷却：开", "无冷却开：开关状态与按钮文案同步")
	_dui(chang._yu.zhu_dong_leng_que.is_empty(), "无冷却开：冷却表每帧清空（技能随时可放）")
	# 关掉：恢复倒数
	chang._qie_wu_leng_que()
	chang._yu.zhu_dong_leng_que[&"kuang_bao_si_yao"] = 5.0
	chang._process(0.1)
	_dui(not chang._wu_leng_que and chang._yu.zhu_dong_leng_que.get(&"kuang_bao_si_yao", 0.0) > 0.0,
			"无冷却关（再切回）：冷却恢复正常倒数")

	# ---- 用例 6：清空 ----
	chang._qing_kong()
	await get_tree().process_frame
	_dui(ZhangBen.dang_qian_jin_hua == null, "清空：专属卸下")
	_dui(not ZhangBen.zhuang_lei(&"kuang_bao_si_yao"), "清空：主动卸下")
	_dui(ZhangBen.dang_qian_bei_dong_ceng(&"du_xian") == 0, "清空：被动层数归零")
	_dui(ZhangBen.dang_qian_yu_zhong() == &"ao_tu_wo_niu_yu", "清空：回初始鱼种")

	# ---- 用例 7：#3 重建不累乘 / #12 身上旧特效清干净（2026-11-27 玩家反馈） ----
	var po: NengLi = chang._zhao_neng(&"po_kong_fu_chong")
	var gua := TeXiaoKu.bo_ming(TeXiaoKu.ji_neng_key(&"xing_chen_yin_xing"),
			chang._yu.get_parent(), chang._yu.global_position,
			120.0, {"gen_sui": chang._yu, "chi_xu": 30.0})
	_dui(gua != null, "夹具：玩家身上挂一条跟随循环特效")
	_dui(_shu_shen_shang(chang._yu) == 1, "夹具：跟随特效计数为 1")
	chang._dian_ji_neng(po)
	var yu: Yu = chang._yu
	var su: float = yu.yidong_sudu
	var zui_ba: float = yu.zui_ba
	var zhuan: float = yu.zhuanxiang_ji_su
	var form: JinHua = ZhangBen.dang_qian_jin_hua
	var xt: XingTai = ZhangBen.dang_qian_xing_tai
	var bei := maxf(1.0, form.shu_zhi_bei)
	_dui(absf(su - xt.yi_dong_su_du * bei) < 0.01, "首建速度 = 开局形态基准 × 进化倍率（%.1f）" % su)
	_dui(absf(zui_ba - xt.zui_ba * bei) < 0.0001, "首建嘴巴系数 = 形态基准 × 进化倍率（%.3f）" % zui_ba)
	_dui(absf(zhuan - xt.zhuan_xiang_ji_su * bei) < 0.0001, "首建转向 = 形态基准 × 进化倍率（%.3f）" % zhuan)
	_dui(_shu_shen_shang(yu) == 0, "#12 换形态：玩家身上的跟随循环特效被收掉")
	for i in 5:
		chang._dian_ji_neng(po)  # 每点一次专属技都重建账本 + 重走 jin_hua_wei
	_dui(absf(yu.yidong_sudu - su) < 0.01, "#3 重建 5 次后速度 = 首建值（%.1f）" % yu.yidong_sudu)
	_dui(absf(yu.zui_ba - zui_ba) < 0.0001, "#3 重建 5 次后嘴巴系数 = 首建值")
	_dui(absf(yu.zhuanxiang_ji_su - zhuan) < 0.0001, "#3 重建 5 次后转向 = 首建值")
	_dui(absf(yu.yidong_sudu - xt.yi_dong_su_du * bei) < 0.01,
			"#3 重建后速度仍 = 形态基准 × 进化倍率（不漂移）")
	chang._qing_kong()
	_dui(absf(yu.yidong_sudu - ZhangBen.MO_REN_XING_TAI.yi_dong_su_du) < 0.01,
			"#3 清空后速度 = 初始形态基准（进化倍率不再残留）")

	print("Results: %d passed, %d failed" % [passed, failed])
	# 掐断的流要墙钟时间才被音频线程释放引用——直接 quit 会报
	# "resources still in use"污染门禁；先停声再等（与 ce_panding 收卷同一道手续）。
	# 0.6s：0.3s 偶发不够（音频线程异步释放竞态，2026-11-27 门禁实躁一次），放宽到 0.6
	# 2026-11-27 二次根治：等的过程中帧还在跑，自动咬/吞等会在 quan_ting 之后又放新声音
	# （退出时仍在播 → 同样报 still in use，实测 5 跑 3 红）。所以停声后整棵树暂停，
	# 不再有人能放新声音；计时器默认 process_always，暂停下照样到点退出。
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	var jie_guo := 1 if failed > 0 else 0
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(jie_guo), CONNECT_ONE_SHOT)
