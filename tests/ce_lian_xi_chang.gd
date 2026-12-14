extends Node2D
# 冒烟测试：技能练习场（2026-11-27 批次）
# 1) 练习场无稻草人（2026-11-29 批次：稻草人整体删除，场上无 NPC 鱼且不再重生）
# 2) 通用技装备：主动入槽、被动叠层
# 3) 专属技：点它自动换鱼种+进化形态，且已装的通用技保留
# 4) 练习场冻结：局内时钟/经验归零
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
		await get_tree().process_frame  # 等 Main/面板就绪

	# ---- 用例 1：练习场无稻草人（2026-11-29 用户需求：稻草人整体删除）----
	var yuan_lxc := FileAccess.get_file_as_string("res://scripts/lian_xi_chang.gd")
	_dui(not yuan_lxc.contains("DAO_CAO") and not yuan_lxc.contains("_bai_dao_cao")
			and not yuan_lxc.contains("稻草人"), "练习场：稻草人生成/维护逻辑已整体删除")
	var zhao_dao_cao := func() -> bool:  # 场上有没有带「稻草人」名牌的 NPC（批次 22 起无自带饵料鱼干扰）
		for n in get_tree().get_nodes_in_group(&"yu_npc"):
			if not is_instance_valid(n):
				continue
			for zi in n.get_children():
				if zi is Label and zi.text == "稻草人":
					return true
		return false
	_dui(not zhao_dao_cao.call(), "练习场开局：场上无稻草人鱼")
	for i in 45:
		await get_tree().process_frame  # 等过原稻草人回满周期，确认不会冒出来
	_dui(not zhao_dao_cao.call(), "练习场：持续无稻草人（不重生不摆桩）")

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

	# ---- 用例 8：批次 71A 快照还原（玩家实测：练习场状态不继承到正常对局） ----
	# 先拆掉用例 1 的练习场实例（触发退场统一还原），回到干净账本再造「正常局」基线
	remove_child(chang)
	chang.free()
	await get_tree().process_frame
	# 进度档换临时路径：练习场进出会 bao_cun（调试解锁 / 开局扣票 / 还原回填），本用例的
	# 基线数字绝不能写进真档——user:// 进度档跨测试共享，基线清零写盘会让后续门禁步骤
	# 读档缩池判红（19:33 事故复盘）；临时档用后即弃，真档口径不受本测试影响
	var yuan_lu := CunDang.lu_jing
	CunDang.lu_jing = "user://ce_lian_xi_chang_linshi_cundang.json"
	CunDang.zai_ru()  # 临时档默认值起步
	var sheng_ji_xing_tai: XingTai = ZhangBen.MO_REN_XING_TAI
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(sheng_ji_xing_tai)  # 对齐 XingTaiXuanZe 开局口径
	ZhangBen.deng_ji = 3
	ZhangBen.jing_yan = 7
	ZhangBen.dang_qian_ti_xing = 2.5
	ZhangBen.zhu_dong_dang[&"kuang_bao_si_yao"] = 1  # 模拟正常局装过的主动档
	ZhangBen.chi_yu_ji_lu[&"lv_yu"] = 4
	CunDang.sheng_li_ci_shu = 0  # 进度档基线清零：练习场调试解锁一抬高就能看出污染退场回填
	CunDang.lei_ji_cheng_jiu_zhi = 0
	CunDang.yi_kan_guang_gao.clear()
	CunDang.shang_dian_deng_ji[&"dai_ji"] = 5  # 囤 5 张开局携带票：练习场开局不该烧票
	var men_form: JinHua = null
	for form2 in JinHuaKu.quan_bu():
		if form2.zhuan_shu_zhu_dong != null:
			men_form = form2
			break
	var men_yuan: bool = men_form.wan_jia_ke_yong if men_form != null else false
	# 进练习场（新实例：_ready 全量快照 + 全量改动）
	var chang2: Node2D = load("res://scenes/LianXiChang.tscn").instantiate()
	add_child(chang2)
	for i in 20:
		await get_tree().process_frame
	# 前诀：练习场内改动生效（账本侧确定发生）
	_dui(ZhangBen.deng_ji == 8, "练习场内：等级被拉到 8（改动生效）")
	chang2._dian_ji_neng(chang2._zhao_neng(&"kuang_bao_si_yao"))
	chang2._dian_ji_neng(chang2._zhao_neng(&"kuang_bao_si_yao"))
	chang2._dian_ji_neng(chang2._zhao_neng(&"du_xian"))
	chang2._dian_ji_neng(chang2._zhao_neng(&"po_kong_fu_chong"))  # 专属 → 自动进化
	chang2._yu.zhu_dong_leng_que[&"kuang_bao_si_yao"] = 5.0
	_dui(ZhangBen.dang_qian_jin_hua != null, "练习场内：专属已进化（账本被改）")
	_dui(int(ZhangBen.zhu_dong_dang.get(&"kuang_bao_si_yao", 0)) == 2, "练习场内：狂暴撕咬 2 档（账本被改）")
	_dui(chang2._yu.wudi, "练习场内：玩家无敌开启")
	_dui(not chang2._yu.zhu_dong_leng_que.is_empty(), "练习场内：玩家冷却表被写入")
	_dui(int(CunDang.shang_dian_deng_ji.get(&"dai_ji", 0)) < 5,
			"练习场内：开局装配烧掉携带票（进度档写盘污染生效，退场须回填）")
	# 退场：remove_child 触发 _exit_tree 全量还原（同步完成，本帧内直接断）
	remove_child(chang2)
	_dui(ZhangBen.deng_ji == 3, "退场还原：等级回进练习场前值")
	_dui(ZhangBen.jing_yan == 7, "退场还原：经验回进练习场前值")
	_dui(absf(ZhangBen.dang_qian_ti_xing - 2.5) < 0.001, "退场还原：体型回进练习场前值")
	_dui(ZhangBen.dang_qian_jin_hua == null, "退场还原：进化形态卸下（正常局未进化口径）")
	_dui(int(ZhangBen.zhu_dong_dang.get(&"kuang_bao_si_yao", 0)) == 1, "退场还原：主动档回正常局的 1 档")
	_dui(ZhangBen.dang_qian_bei_dong_ceng(&"du_xian") == 0, "退场还原：被动层数清回基线")
	_dui(int(ZhangBen.chi_yu_ji_lu.get(&"lv_yu", 0)) == 4, "退场还原：食谱回正常局计数")
	_dui(ZhangBen.zhu_dong_zu.is_empty(), "退场还原：主动组回基线（练习场装配不残留）")
	_dui(CunDang.sheng_li_ci_shu == 0, "退场还原：胜场回基线（调试解锁不漏进正常对局）")
	_dui(CunDang.lei_ji_cheng_jiu_zhi == 0, "退场还原：累计成就值回基线")
	_dui(CunDang.yi_kan_guang_gao.is_empty(), "退场还原：广告位解锁记录回基线")
	_dui(int(CunDang.shang_dian_deng_ji.get(&"dai_ji", 0)) == 5, "退场还原：携带票不被练习场开局烧掉")
	if men_form != null:
		_dui(men_form.wan_jia_ke_yong == men_yuan, "退场还原：专属可用门回原值（统一快照口径）")
	_dui(chang2._yu != null and is_instance_valid(chang2._yu) and not chang2._yu.wudi,
			"退场还原：玩家无敌标记回进练习场前值")
	_dui(chang2._yu.zhu_dong_leng_que.is_empty(), "退场还原：玩家冷却表回基线（空表）")
	_dui(chang2._yu.scale.is_equal_approx(chang2._yu_kuai_zhao[&"scale"]),
			"退场还原：玩家体型缩放回快照值")
	_dui(absf(chang2._yu.yidong_sudu - float(chang2._yu_kuai_zhao[&"yidong_sudu"])) < 0.01,
			"退场还原：玩家速度回快照值（形态应用乘算不残留）")
	chang2.free()
	# 「练习场 → 开新局」链路：对齐 XingTaiXuanZe 口径（chong_zhi + kai_ju_xing_tai），普通局初始一致
	ZhangBen.chong_zhi()
	ZhangBen.kai_ju_xing_tai(sheng_ji_xing_tai)
	_dui(ZhangBen.deng_ji == sheng_ji_xing_tai.kai_ju_deng_ji, "开新局链路：等级 = 形态开局口径")
	_dui(ZhangBen.dang_qian_jin_hua == null, "开新局链路：无进化残留")
	_dui(not ZhangBen.zhuang_lei(&"kuang_bao_si_yao"), "开新局链路：练习场装的主动不残留")
	_dui(ZhangBen.ju_nei_shi_jian == 0.0 and ZhangBen.sheng_cun_zhong, "开新局链路：局内时钟归零复走")
	CunDang.lu_jing = yuan_lu  # 临时档到此为止：真档不受本测试任何写盘影响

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
