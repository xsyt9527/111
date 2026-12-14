extends Node2D
# 大眼金枪鱼（zong_yu）专属技自测：6 条数据 + 3 个形态槽位 + 3 主动运行时 + 3 被动 + 边界
# 契约：docs/专属技模块_开发契约.md 第 8 节；失败只打印 FAIL 行，不裸 assert、不打印 ERROR
# 运行：Godot --headless --path . res://tests/ce_zhuanshu_zong_yu_chang_jing.tscn --quit-after 600

const ZHUAN_SHU := preload("res://scripts/zhuan_shu_ku.gd")
const ZONG_YU := preload("res://scripts/zhuan_shu_ku/zong_yu.gd")  # 流星跃行为常量 / meta 键
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")

const ZHU_DONG_IDS := [&"liu_xing_yue", &"shen_ju_chong_feng", &"qian_yan_qi_she"]
const BEI_DONG_IDS := [&"shun_feng_yi", &"gu_zhi_zhong_jia", &"lei_yan_suo_ding"]
const FORM_IDS := {
	&"wen_yao_zhan_wei": [&"liu_xing_yue", &"shun_feng_yi"],
	&"hai_shen_xun_yang_ju": [&"shen_ju_chong_feng", &"gu_zhi_zhong_jia"],
	&"qian_yan_lei_po_yu": [&"qian_yan_qi_she", &"lei_yan_suo_ding"],
}

var passed := 0
var failed := 0
var yu: Yu
var _npc_lie: Array[YuNpc] = []


func _ready() -> void:
	# 场景模式：照契约第 8 节构造玩家；关掉账本局内时钟，避免 _process 背景干扰
	yu = load("res://scenes/Yu.tscn").instantiate()
	yu.zi_dong_yao_ji = false
	yu.position = Vector2(600, 600)
	add_child(yu)
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED
	_ce_shu_ju()
	_ce_xing_tai()
	await _ce_bian_jie()
	_ce_liu_xing_yue()
	_ce_shen_ju_chong_feng()
	_ce_qian_yan_qi_she()
	_ce_shun_feng_yi()
	_ce_gu_zhi_zhong_jia()
	await _ce_lei_yan_suo_ding()  # 雷眼咬击要等物理帧刷新重叠表（2026-11-28 帮吃断言）
	YinXiang.quan_ting()
	ZhangBen.chong_zhi()  # 收尾复位
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


# ---- 记账 ----

func _ce(biao_qian: String, tiao_jian: bool) -> void:
	# 记账员：失败只记账不爆炸——对比裸 assert() 的挂死陷阱
	if tiao_jian:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + biao_qian)


func _ce_xiang(biao_qian: String, shu: float, qi_wang: float) -> void:
	# 浮点断言：打印期望/实际，调参时一眼看出差多少
	if is_equal_approx(shu, qi_wang):
		passed += 1
	else:
		failed += 1
		print("FAIL: %s（期望 %s，实际 %s）" % [biao_qian, str(qi_wang), str(shu)])


# ---- 数据与槽位 ----

func _ce_shu_ju() -> void:
	for id in ZHU_DONG_IDS:
		_ce_neng_li(id, true)
	for id in BEI_DONG_IDS:
		_ce_neng_li(id, false)


func _ce_neng_li(id: StringName, zhu_dong: bool) -> void:
	var lu: String = "res://data/nengli/%s.tres" % String(id)
	var neng: NengLi = load(lu)
	_ce("数据：%s 可加载" % String(id), neng != null)
	if neng == null:
		return
	_ce("数据：%s 文件名=bian_hao" % String(id), neng.bian_hao == id)
	_ce("数据：%s 名称非空" % String(id), not neng.ming_zi.is_empty())
	_ce("数据：%s 描述非空且≤110字" % String(id),
			not neng.miao_shu.is_empty() and neng.miao_shu.length() <= 110)
	_ce("数据：%s 来源非空" % String(id), not neng.lai_yuan.is_empty())
	_ce("数据：%s 类型正确" % String(id),
			neng.lei_xing == (NengLi.LeiXing.ZHU_DONG if zhu_dong else NengLi.LeiXing.BEI_DONG))
	_ce("数据：%s 主动/被动口径" % String(id), neng.shi_zhu_dong() == zhu_dong)
	# 帮吃12条/阶梯质变范围技（2026-11-30 批次4）：这两类天生多档带 dang_biao，单档断言放行
	var duo_dang: bool = ZhangBen.BANG_CHI_12.has(id) or ZhangBen.ZHI_BIAN_FAN_WEI.has(id)
	_ce("数据：%s 单档" % String(id), neng.zui_da_dang == 1 or (duo_dang and neng.zui_da_dang >= 1))
	_ce("数据：%s 档位表留空" % String(id), neng.dang_biao.is_empty() if not duo_dang else true)
	_ce("数据：%s 主值>0" % String(id), neng.shu_zhi > 0.0)
	if zhu_dong:
		_ce("数据：%s 冷却>0" % String(id), neng.leng_que > 0.0)
	_ce("数据：%s 绑定形态" % String(id), neng.suoshu_xing_tai == _zhao_form(id))
	for jian in [&"leng_que", &"chi_xu", &"ban_jing", &"shu_zhi", &"npc_shu_zhi", \
			&"fu_shu_zhi", &"npc_jian_ge", &"ceng_jia", &"nei_bu_leng_que"]:
		_ce("数据：%s %s 非负" % [String(id), String(jian)], neng.dang_zhi(jian, 1) >= 0.0)
	_ce("数据：%s 每局次数非负" % String(id), neng.mei_ju_ci_shu >= 0)


func _zhao_form(id: StringName) -> StringName:
	# 这条技能按分派表应该绑哪个形态
	for form_id in FORM_IDS:
		if (FORM_IDS[form_id] as Array).has(id):
			return form_id
	return &""


func _zhuang_bei(neng: NengLi) -> void:
	# 批次 4：专属技在形态装配时已自动入槽，重复 xuan_neng_li 会把多档技（阶梯质变/帮吃）
	# 叠到 2 档——只在「真没装备」时才走装备入口，钉住 1 档/1 层口径
	if neng.shi_zhu_dong():
		if not ZhangBen.zhuang_lei(neng.bian_hao):
			ZhangBen.xuan_neng_li(neng)
	else:
		if ZhangBen.dang_qian_bei_dong_ceng(neng.bian_hao) == 0:
			ZhangBen.xuan_neng_li(neng)


func _ce_xing_tai() -> void:
	for form_id in FORM_IDS:
		var form: JinHua = JinHuaKu.zhao(form_id)
		_ce("形态：%s 可加载" % String(form_id), form != null)
		if form == null:
			continue
		_ce("形态：%s 属于大眼金枪鱼" % String(form_id), form.ji_yu_bian_hao == &"zong_yu")
		_ce("形态：%s 玩家可用" % String(form_id), form.wan_jia_ke_yong)
		var zhu_dong: NengLi = form.zhuan_shu_zhu_dong
		var bei_dong: NengLi = form.zhuan_shu_bei_dong
		_ce("形态：%s 主动槽非空且 id 对" % String(form_id),
				zhu_dong != null and zhu_dong.bian_hao == FORM_IDS[form_id][0])
		_ce("形态：%s 被动槽非空且 id 对" % String(form_id),
				bei_dong != null and bei_dong.bian_hao == FORM_IDS[form_id][1])
		# 直接 load 磁盘文件：验证槽位路径本身没有写错（不依赖 JinHuaKu 缓存）
		var cong_pan: JinHua = load("res://data/jinhua/%s.tres" % String(form_id))
		_ce("形态：%s 磁盘文件可加载" % String(form_id), cong_pan != null)
		if cong_pan != null:
			_ce("形态：%s 磁盘主动槽非空" % String(form_id), cong_pan.zhuan_shu_zhu_dong != null)
			_ce("形态：%s 磁盘被动槽非空" % String(form_id), cong_pan.zhuan_shu_bei_dong != null)


# ---- 夹具 ----

func _kai_form(form_id: StringName) -> JinHua:
	# 清场 → 大眼金枪鱼开局 → Lv.6 → 目标进化形态（走账本正式入口）
	_qing_chi()
	ZhangBen.chong_zhi()
	_ce("夹具：%s 开局形态装配" % String(form_id),
			ZhangBen.kai_ju_xing_tai(load("res://data/xingtai/zong_yu.tres")))
	ZhangBen.deng_ji = 6
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	var form: JinHua = JinHuaKu.zhao(form_id)
	_ce("夹具：%s 进化装配" % String(form_id), ZhangBen.jin_hua_wei(form))
	yu.scale = yu._ti_xing_vector()
	# 进化演出 1.7 秒无敌会干扰断言：测试专用，立刻收掉
	yu.wudi_dingshi.stop()
	yu.wudi = false
	yu._ni_liu_sheng_yu = 0.0
	yu.fang_xiang = Vector2.RIGHT
	yu.dang_qian_jiao = 0.0
	yu.position = Vector2(600, 600)
	return form


func _qing_chi() -> void:
	# 清掉上一用例的靶鱼、玩家计时/冷却与本模块 meta：用例互不串场
	for npc in _npc_lie:
		if is_instance_valid(npc):
			npc.free()
	_npc_lie.clear()
	if yu == null:
		return
	yu.zhu_dong_leng_que.clear()
	yu._nei_bu_leng_que.clear()
	yu._mei_ju_yong_ci.clear()
	yu.wudi_dingshi.stop()
	yu.wudi = false
	yu._ni_liu_sheng_yu = 0.0
	yu._tui_kai_sheng_yu = 0.0
	yu._su_du_sheng_yu = 0.0
	yu._chong_zhuang_sheng_yu = 0.0
	yu.dang_qian_su_du = 0.0
	yu.dang_qian_jiao = 0.0
	yu.fang_xiang = Vector2.ZERO
	yu.position = Vector2(600, 600)
	yu.set_meta(&"zs_liu_xing_yue_tiao_sheng", 0.0)
	yu.set_meta(&"zs_liu_xing_yue_yao_shang_sheng", 0.0)
	yu.set_meta(&"zs_shen_ju_chong_feng_sheng_yu", 0.0)
	yu.set_meta(&"zs_shen_ju_chong_feng_fang", Vector2.RIGHT)
	yu.set_meta(&"zs_shen_ju_chong_feng_su_du", 0.0)
	yu.set_meta(&"zs_shen_ju_chong_feng_ming_zhong", [])  # 批次 8 群体：已命中集合改记实例 id 数组
	yu.set_meta(&"zs_lei_yan_suo_ding_mu", 0)
	yu.set_meta(&"zs_lei_yan_suo_ding_leng_que", 0.0)


func _zao_yu(ti: int) -> YuNpc:
	# 造一条站着不动的靶鱼：先定住再进树；_ready 之后覆盖体型并同步视觉/判定圈
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.position = Vector2(2000, 2000)
	add_child(npc)
	npc.tixing = ti
	npc._ying_she_ti_xing()
	_npc_lie.append(npc)
	return npc


# ---- 边界 ----

func _ce_bian_jie() -> void:
	# 千眼空放会在 _ready 同步链里触特效 add_child（te_xiao_zeng_qiang.bo）：
	# 此时测试根仍在子节点 setup 窗口内（blocked>0）会刷 "add_child() failed" ERROR——
	# 门禁按输出含 ERROR 判红；先等一帧出窗口再测
	await get_tree().process_frame
	# 形态不匹配：基础形态（未进化）下专属主动不可用、放不出、不写冷却
	_qing_chi()
	ZhangBen.chong_zhi()
	_ce("边界：大眼金枪鱼开局形态装配", ZhangBen.kai_ju_xing_tai(load("res://data/xingtai/zong_yu.tres")))
	ZhangBen.deng_ji = 6
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	yu.scale = yu._ti_xing_vector()
	var neng: NengLi = load("res://data/nengli/liu_xing_yue.tres")
	_ce("边界：基础形态能力归属不可用", not ZhangBen.neng_li_ke_yong(neng))
	_ce("边界：基础形态主动放不出", not yu.shi_fang_zhu_dong(neng))
	_ce_xiang("边界：空放不扣冷却", yu.leng_que_sheng(&"liu_xing_yue"), 0.0)
	# 千眼空放（批次 4 拖动扇形）：无目标也必出手（空道电束也照射），扣冷却
	_kai_form(&"qian_yan_lei_po_yu")
	var qian: NengLi = load("res://data/nengli/qian_yan_qi_she.tres")
	_ce("边界：千眼无目标也出手（拖动瞄准）", yu.shi_fang_zhu_dong(qian))
	_ce_xiang("边界：千眼出手扣冷却", yu.leng_que_sheng(&"qian_yan_qi_she"), qian.leng_que)


# ---- 主动 1：流星跃 ----

func _ce_liu_xing_yue() -> void:
	_kai_form(&"wen_yao_zhan_wei")
	var neng: NengLi = load("res://data/nengli/liu_xing_yue.tres")
	ZhangBen.xuan_neng_li(neng)
	var sw := yu._shen_wei()
	_qing_chi()  # 落点在 1100px 外：别让上一用例的靶鱼挡住这一只的击退
	var npc := _zao_yu(5)
	npc.position = yu.position + Vector2(sw, 0.0)
	npc._ying_she_ti_xing()
	var ti0 := npc.tixing
	yu.fang_xiang = Vector2.RIGHT
	var liu_qi := yu.position  # 2026-11-27 真位移：记起跳点，量实际跃进距离
	_ce("流星跃：释放成功", yu.shi_fang_zhu_dong(neng))
	yu.fang_xiang = Vector2.ZERO
	_ce_xiang("流星跃：冷却=20×0.85", yu.leng_que_sheng(&"liu_xing_yue"), 17.0)
	_ce_xiang("流星跃：滑翔 1.5 秒", float(yu.get_meta(&"zs_liu_xing_yue_tiao_sheng", 0.0)), neng.chi_xu)
	_ce("流星跃：滑翔期霸体", yu.wudi)
	_ce("流星跃：滑翔期逆流无敌覆盖", yu._ni_liu_sheng_yu >= neng.chi_xu - 0.0001)
	_ce("流星跃：冷却中不可再放", not yu.shi_fang_zhu_dong(neng))
	# 真位移回归（批次 C）：滑翔中点鱼已沿方向跃出、显示层悬空；先走 0.75 秒再量
	yu._geng_xin_zhuan_shu(0.75)
	_ce_xiang("流星跃：半程已跃出半段", liu_qi.distance_to(yu.position),
			yu.fan_wei_xiu_zheng(ZONG_YU._ban_jing_shen_wei(neng, ZONG_YU._dang_zhu_dong(neng), yu),
					ZONG_YU.LIU_XING_TIAO_JU_BEI) * 0.5)
	_ce("流星跃：滑翔中显示层悬空", float(yu.get_meta(ZONG_YU.M_LIU_TAI, 0.0)) > 1.0
			and yu.get_node("AnimatedSprite2D").position.y < -1.0)
	# 走到还剩最后一小帧：按「线速度 × 剩余时间」预推落点，把靶鱼放在落点旁 1 身位，补这一帧落地
	# （落地那一帧鱼还在往前冲，按当前位置放靶会差出最后一小段）
	yu._geng_xin_zhuan_shu(neng.chi_xu - 0.75 - 0.05)
	var sheng := float(yu.get_meta(ZONG_YU.M_LIU_TIAO, 0.0))  # 剩下的这一小段：先读，再放靶
	var liu_su := float(yu.get_meta(ZONG_YU.M_LIU_SU, 0.0))
	npc.position = yu.position + Vector2(liu_su * sheng + sw, 0.0)
	yu._geng_xin_zhuan_shu(0.06)
	_ce_xiang("流星跃：总跃进距离 = 落点半径 × 1.5", liu_qi.distance_to(yu.position),
			yu.fan_wei_xiu_zheng(ZONG_YU._ban_jing_shen_wei(neng, ZONG_YU._dang_zhu_dong(neng), yu),
					ZONG_YU.LIU_XING_TIAO_JU_BEI))
	_ce_xiang("流星跃：跃进方向 = 释放方向", (yu.position - liu_qi).angle(), 0.0)
	_ce("流星跃：落地后显示层归位", not yu.has_meta(ZONG_YU.M_LIU_TAI)
			and absf(yu.get_node("AnimatedSprite2D").position.y) < 0.001)
	_ce_xiang("流星跃：冲击波掉肉 1 级", ti0 - npc.tixing, neng.shu_zhi)
	_ce_xiang("流星跃：击退 2 身位（1→3）", yu.global_position.distance_to(npc.global_position),
			sw * (1.0 + neng.npc_shu_zhi))
	_ce("流星跃：落地解除霸体", not yu.wudi)
	_ce_xiang("流星跃：落地咬伤窗 1 秒", float(yu.get_meta(&"zs_liu_xing_yue_yao_shang_sheng", 0.0)), 1.0)
	_ce_xiang("流星跃：落地咬伤 +25%", ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": npc, "bu": "shen"}),
			1.0 + neng.fu_shu_zhi / 100.0)
	yu._geng_xin_zhuan_shu(1.0)
	_ce_xiang("流星跃：1 秒后咬伤回落", ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": npc, "bu": "shen"}), 1.0)


# ---- 主动 2：神驹冲锋 ----

func _ce_shen_ju_chong_feng() -> void:
	_kai_form(&"hai_shen_xun_yang_ju")
	var neng: NengLi = load("res://data/nengli/shen_ju_chong_feng.tres")
	ZhangBen.xuan_neng_li(neng)
	var sw := yu._shen_wei()
	var npc := _zao_yu(5)
	npc.position = yu.position + Vector2(sw * 2.0, 0.0)
	npc._ying_she_ti_xing()
	var ti0 := npc.tixing
	var qi := yu.position
	yu.fang_xiang = Vector2.RIGHT
	_ce("神驹：释放成功", yu.shi_fang_zhu_dong(neng))
	_ce_xiang("神驹：冷却 18", yu.leng_que_sheng(&"shen_ju_chong_feng"), neng.leng_que)
	_ce("神驹：冲刺霸体", yu.wudi)
	_ce_xiang("神驹：冲刺窗口 0.35", float(yu.get_meta(&"zs_shen_ju_chong_feng_sheng_yu", 0.0)), neng.chi_xu)
	yu._geng_xin_zhuan_shu(0.4)
	_ce_xiang("神驹：首目标 1.5 级伤害", ti0 - npc.tixing, neng.shu_zhi)
	_ce("神驹：首目标束缚", npc.you_zhuang_tai(&"shu_fu"))
	_ce_xiang("神驹：束缚 1 秒", npc.zhuang_tai_sheng_yu(&"shu_fu"), neng.fu_shu_zhi)
	_ce_xiang("神驹：冲刺 3 身位（统一范围乘数口径）", qi.distance_to(yu.position),
			maxf(sw * neng.ban_jing * SHU_ZHI.JI_NENG_FAN_WEI_BEI, yu.ti_chang() * 1.5))
	_ce("神驹：撞停后霸体解除", not yu.wudi)
	_ce_xiang("神驹：冲刺结束清零", float(yu.get_meta(&"zs_shen_ju_chong_feng_sheng_yu", 0.0)), 0.0)
	# 首领子用例：吃伤害但不吃束缚
	_qing_chi()
	yu.scale = yu._ti_xing_vector()
	yu.position = Vector2(600, 600)
	yu.fang_xiang = Vector2.RIGHT
	var boss := _zao_yu(5)
	boss.shi_boss = true
	boss.position = yu.position + Vector2(yu._shen_wei() * 1.5, 0.0)
	boss._ying_she_ti_xing()
	var bti := boss.tixing
	_ce("神驹：BOSS 场景释放", yu.shi_fang_zhu_dong(neng))
	yu._geng_xin_zhuan_shu(0.4)
	_ce_xiang("神驹：BOSS 吃 1.5 级伤害", bti - boss.tixing, neng.shu_zhi)
	_ce("神驹：BOSS 免疫束缚", not boss.you_zhuang_tai(&"shu_fu"))


# ---- 主动 3：千眼齐射 ----

func _ce_qian_yan_qi_she() -> void:
	_kai_form(&"qian_yan_lei_po_yu")
	var neng: NengLi = load("res://data/nengli/qian_yan_qi_she.tres")
	_zhuang_bei(neng)
	var sw := yu._shen_wei()
	# 批次 4 拖动扇形：3 道电束均匀铺满 ±35° 扇形（束轴 -23.33°/0°/+23.33°），
	# 每道各自命中「离束轴最近且在 12° 容差内」的目标——靶鱼按束轴摆放
	var j0 := deg_to_rad(-35.0 + 70.0 * 0.5 / 3.0)
	var j2 := deg_to_rad(-35.0 + 70.0 * 2.5 / 3.0)
	# 批次 5/6 范围钳制：千眼有效半径 = ban_jing(身位) × 范围乘数 × 身位，再过 1.5 体长封顶
	# （≈2.55 身位）——旧摆位 3.5/4.0 身位被钳成圈外，第三目标恒漏打；本场景不在门禁清单，漏同步至此
	var she := yu.fan_wei_xiu_zheng(
			neng.dang_zhi(&"ban_jing", 1) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * sw, 0.5)
	var npc1 := _zao_yu(6)
	npc1.position = yu.position + Vector2(sw * 1.5, 0.0)  # 轴上
	var npc2 := _zao_yu(6)
	npc2.position = yu.position + Vector2(she * 0.72, 0.0).rotated(j0)
	var npc3 := _zao_yu(6)
	npc3.position = yu.position + Vector2(she * 0.9, 0.0).rotated(j2)
	var npc4 := _zao_yu(6)
	npc4.position = yu.position + Vector2(she * 1.3, 0.0).rotated(deg_to_rad(50.0))  # 扇形外
	for npc in [npc1, npc2, npc3, npc4]:
		npc._ying_she_ti_xing()
	var ti1 := npc1.tixing
	var ti2 := npc2.tixing
	var ti3 := npc3.tixing
	var ti4 := npc4.tixing
	_ce("千眼：释放成功", yu.shi_fang_zhu_dong(neng))
	_ce_xiang("千眼：冷却 22", yu.leng_que_sheng(&"qian_yan_qi_she"), neng.leng_que)
	_ce_xiang("千眼：最近目标掉肉 0.3", ti1 - npc1.tixing, neng.shu_zhi)
	_ce_xiang("千眼：第二目标掉肉 0.3", ti2 - npc2.tixing, neng.shu_zhi)
	_ce_xiang("千眼：第三目标掉肉 0.3", ti3 - npc3.tixing, neng.shu_zhi)
	_ce_xiang("千眼：第四目标不受伤", npc4.tixing, ti4)
	_ce_xiang("千眼：目标一电麻 40", npc1.dian_ma, neng.fu_shu_zhi)
	_ce_xiang("千眼：目标二电麻 40", npc2.dian_ma, neng.fu_shu_zhi)
	_ce_xiang("千眼：目标三电麻 40", npc3.dian_ma, neng.fu_shu_zhi)
	_ce_xiang("千眼：第四目标不电麻", npc4.dian_ma, 0.0)
	# 首领按普通 NPC 处理：掉肉 + 电麻
	_qing_chi()
	# 旧靶鱼挪出射程：别当 Boss 用例里的候选（清场可能已回收，先验有效性）
	for npc in [npc1, npc2, npc3, npc4]:
		if is_instance_valid(npc):
			npc.position += Vector2(0.0, -8000.0)
	yu.scale = yu._ti_xing_vector()
	yu.position = Vector2(600, 600)
	var boss := _zao_yu(7)
	boss.shi_boss = true
	boss.position = yu.position + Vector2(yu._shen_wei(), 0.0)
	boss._ying_she_ti_xing()
	var bt := boss.tixing
	_ce("千眼：BOSS 场景释放", yu.shi_fang_zhu_dong(neng))
	# 契约：无视防御的直伤对首领减半——0.3 × 0.5 = 0.15
	_ce_xiang("千眼：BOSS 掉肉 0.15（首领减半）", bt - boss.tixing, neng.shu_zhi * 0.5)
	_ce_xiang("千眼：BOSS 电麻 40", boss.dian_ma, neng.fu_shu_zhi)


# ---- 被动 1：顺风翼 ----

func _ce_shun_feng_yi() -> void:
	_kai_form(&"wen_yao_zhan_wei")
	var neng: NengLi = load("res://data/nengli/shun_feng_yi.tres")
	ZhangBen.xuan_neng_li(neng)
	_ce("顺风翼：被动叠 1 层", ZhangBen.dang_qian_bei_dong_ceng(&"shun_feng_yi") == 1)
	_ce_xiang("顺风翼：游速 ×1.2", ZHUAN_SHU.wen(yu, &"su_du_bei", {}), neng.shu_zhi)
	var ji := maxf(SHU_ZHI.SU_DU_ZUI_DI_BI,
			1.0 - SHU_ZHI.MEI_JI_JIAN_SU * float(maxi(ZhangBen.deng_ji, 0)))
	_ce_xiang("顺风翼：速度倍率入口叠加", yu._ti_xing_su_du_bi(), ji * neng.shu_zhi)
	var zd: NengLi = load("res://data/nengli/liu_xing_yue.tres")
	_ce_xiang("顺风翼：主动冷却 ×0.85", ZHUAN_SHU.wen(yu, &"leng_que_bei", {"neng": zd}),
			1.0 - neng.fu_shu_zhi / 100.0)


# ---- 被动 2：骨质重甲 ----

func _ce_gu_zhi_zhong_jia() -> void:
	_kai_form(&"hai_shen_xun_yang_ju")
	var neng: NengLi = load("res://data/nengli/gu_zhi_zhong_jia.tres")
	ZhangBen.xuan_neng_li(neng)
	_ce("骨质重甲：被动叠 1 层", ZhangBen.dang_qian_bei_dong_ceng(&"gu_zhi_zhong_jia") == 1)
	_ce_xiang("骨质重甲：受伤 ×0.75",
			ZHUAN_SHU.wen(yu, &"shou_shang_bei", {"lai_yuan": null, "shang_hai": 10.0, "bu": "shen"}),
			neng.shu_zhi)
	var npc := _zao_yu(5)
	npc.position = yu.position + Vector2(yu._shen_wei() * 1.5, 0.0)
	npc._ying_she_ti_xing()
	var ti0 := npc.tixing
	# 真实受击入口：10 伤害 → 减伤后 7.5 → 反弹 0.75 给咬击者
	yu.shou_dao_yao_ji(10.0, npc, "shen")
	_ce_xiang("骨质重甲：反弹 10% 给咬击者", ti0 - npc.tixing,
			10.0 * neng.shu_zhi * (neng.fu_shu_zhi / 100.0))
	# 来源是自己：不反弹（避免自己打自己死循环）
	_qing_chi()
	yu.scale = yu._ti_xing_vector()
	yu.position = Vector2(600, 600)
	ZhangBen.hui_ti_xing(ZhangBen.ti_xing_shang_xian())
	var npc2 := _zao_yu(5)
	npc2.position = yu.position + Vector2(yu._shen_wei() * 1.5, 0.0)
	npc2._ying_she_ti_xing()
	var ti2 := npc2.tixing
	yu.shou_dao_yao_ji(10.0, yu, "shen")
	_ce_xiang("骨质重甲：来源为自己不反弹", npc2.tixing, ti2)


# ---- 被动 3：雷眼锁定 ----

func _ce_lei_yan_suo_ding() -> void:
	_kai_form(&"qian_yan_lei_po_yu")
	var neng: NengLi = load("res://data/nengli/lei_yan_suo_ding.tres")
	_zhuang_bei(neng)
	_ce("雷眼：被动叠 1 层", ZhangBen.dang_qian_bei_dong_ceng(&"lei_yan_suo_ding") == 1)
	var sw := yu._shen_wei()
	# 帮吃（2026-11-28）：雷眼不再锁最远——锁「离玩家最近的吞得下的鱼」，咬它每口多撕一块肉
	var jin := _zao_yu(5)
	jin.position = yu.position + Vector2(sw * 2.0, 0.0)
	jin._ying_she_ti_xing()
	var yuan := _zao_yu(5)
	yuan.position = yu.position + Vector2(sw * 6.0, 0.0)
	yuan._ying_she_ti_xing()
	yu._geng_xin_zhuan_shu(0.1)
	_ce("雷眼：锁定最近的吞得下的鱼",
			int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)) == int(jin.get_instance_id()))
	_ce_xiang("雷眼：锁定目标 +25%",
			ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": jin, "bu": "shen"}),
			1.0 + neng.shu_zhi / 100.0)
	_ce_xiang("雷眼：未锁目标不加成",
			ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": yuan, "bu": "shen"}), 1.0)
	# 目标互换位置：1 秒静默期内仍锁旧目标
	jin.position = yu.position + Vector2(sw * 10.0, 0.0)
	yuan.position = yu.position + Vector2(sw * 1.0, 0.0)
	yu._geng_xin_zhuan_shu(0.1)
	_ce("雷眼：1 秒内不重锁",
			int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)) == int(jin.get_instance_id()))
	_ce_xiang("雷眼：静默期仍按旧锁生效",
			ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": jin, "bu": "shen"}),
			1.0 + neng.shu_zhi / 100.0)
	# 静默期结束：改锁新的最近目标（yuan 现在 1 身位）
	yu._geng_xin_zhuan_shu(1.0)
	_ce("雷眼：1 秒后改锁新的最近目标",
			int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)) == int(yuan.get_instance_id()))
	_ce_xiang("雷眼：新锁 +25%",
			ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": yuan, "bu": "shen"}),
			1.0 + neng.shu_zhi / 100.0)
	_ce_xiang("雷眼：旧目标回落",
			ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": jin, "bu": "shen"}), 1.0)
	# 吞不下的大鱼贴脸也不抢锁：有吞得下的鱼时雷眼永远指小鱼
	var da := _zao_yu(500)
	da.position = yu.position + Vector2(sw * 0.3, 0.0)
	da._ying_she_ti_xing()
	yu._geng_xin_zhuan_shu(1.0)
	_ce("雷眼：吞不下的大鱼贴脸也不抢锁",
			int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)) == int(yuan.get_instance_id()))
	_ce_xiang("雷眼：大鱼不加成",
			ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": da, "bu": "shen"}), 1.0)
	# 咬锁定目标：每口多撕一块肉 + 登记 3 秒免门槛整吞。
	# 先把玩家体型压到 5 级：谁都吞不下 → jin/yuan 不再是「可吞目标」，贴脸的 9 级 kou 成了退回锁（最近任意目标）；
	# 吞不下也就不会被真实物理帧里的一口带走，咬出来是普通咬 + 撕肉
	var ti0: float = ZhangBen.dang_qian_ti_xing
	ZhangBen.dang_qian_ti_xing = 5.0
	for si in [yuan, jin, da]:
		si.position = yu.position + Vector2(sw * 12.0, 0.0) + Vector2(0.0, sw * float(_npc_lie.find(si)))
		si._ying_she_ti_xing()
	var kou := _zao_yu(9)
	kou.position = yu.position + Vector2(85.0, 0.0)  # 咬击圈内，咬的是尾部
	kou._ying_she_ti_xing()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	yu._geng_xin_zhuan_shu(1.0)  # 静默期过完
	yu._geng_xin_zhuan_shu(0.1)
	_ce("雷眼：没有可吞目标时锁最近的任意目标（贴脸的 9 级鱼）",
			int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)) == int(kou.get_instance_id()))
	var rou0 := get_tree().get_nodes_in_group("rou_kuai").size()
	var kou0: float = kou.tixing
	yu._yao_ji_leng_que = 0.0
	_ce("雷眼：咬中锁定目标", yu._chang_shi_yao_ji())
	_ce("雷眼：咬锁定目标多撕一块肉", get_tree().get_nodes_in_group("rou_kuai").size() == rou0 + 1)
	# 掉肉 = 咬伤（≥ 3%，绝境/背刺等被动倍率只会更高）+ 0.5 撕肉，这里只锁下限
	_ce("雷眼：这一口至少掉 3% 咬伤 + 0.5 撕肉",
			(kou0 - kou.tixing) >= kou0 * 0.03 + 0.5 - 0.001)
	_ce("雷眼：被咬软的鱼登记免门槛整吞",
			yu._ji_neng_tun_mian_jian.has(kou.get_instance_id()))
	ZhangBen.dang_qian_ti_xing = ti0
	kou.position = yu.position + Vector2(sw * 12.0, sw * 3.0)
	kou._ying_she_ti_xing()
	# 一条吞得下的都没有：退回最近的任意目标
	# （yuan/jin 可能已在前面 await 真实帧时被出屏回收：TypedArray erase freed 实例会刷
	# "Attempted to erase an invalid object" ERROR，门禁按含 ERROR 判红——重建数组绕开）
	var sheng_lie: Array[YuNpc] = []
	for e in _npc_lie:
		if e != yuan and e != jin and e != kou:
			sheng_lie.append(e)
	_npc_lie.clear()
	for e in sheng_lie:
		_npc_lie.append(e)
	for si in [yuan, jin, kou]:
		if is_instance_valid(si):
			si.free()  # 同步移除：下一帧重锁时它们不能还在场上
	if not is_instance_valid(da):
		da = _zao_yu(500)  # 巨鱼夹具可能已在前面 await 真实帧时被出屏回收：重建再摆
	da.position = yu.position + Vector2(sw * 0.3, 0.0)
	da._ying_she_ti_xing()
	yu._geng_xin_zhuan_shu(1.0)
	_ce("雷眼：没有吞得下的鱼时退回最近目标",
			int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)) == int(da.get_instance_id()))
