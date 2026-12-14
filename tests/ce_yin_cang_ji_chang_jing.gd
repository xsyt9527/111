extends Node2D
# 批次 34（2026-12-04）随机进化按钮 + 十个隐藏技：
#   A 注册与过滤：10 隐藏技注册齐全（jin_dui_sui_ji = true），通用池/三选一/成就兑换全部过滤
#   B 常规三选一零隐藏：200 次模拟抽取，隐藏技零出现
#   C 随机抽取规则：25% 命中隐藏池（±10% 容差）、已拥有重掷兜底、普通池排除已拥有、满槽最低优先
#   D 随机进化按钮实战：三件套结算（形态+主动+被动）、每局 1 次置灰、演出解冻收口
#   E 隐藏技效果冒烟：奇点坍缩 boss 全额 / 万鱼朝宗 / 时之洄游 / 深海压强 / 不死玄龟 / 吞噬轮回 / 空间裂隙 / 生态霸主 / 深渊凝视 / 陨星海啸
# 批次 35（2026-12-04）素材接入断言：
#   F 十个新图集键注册齐全且可解析、五主动映射专属图集、深渊凝视静态淡光环、
#     随机按钮图标非空、隐藏技横幅高亮框入库
# 运行：Godot --headless --path . res://tests/ce_yin_cang_ji_chang_jing.tscn --quit-after 3600
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const NENG_LI_CHOU := preload("res://scripts/neng_li_chou.gd")
const YIN_CANG := preload("res://scripts/yin_cang_ji_ku.gd")
const DAN_BEN := preload("res://scripts/neng_li_dan_chuang.gd")  # 随机按钮静态函数直接脚本调用（免实例化）

const YIN_CANG_ZHU_DONG_ID: Array[StringName] = [
	&"qi_dian_tan_suo", &"wan_yu_chao_zong", &"shi_zhi_hui_you",
	&"shen_hai_ya_qiang", &"yun_xing_hai_xiao",
]
const SHU_ZHI_BIAO := preload("res://scripts/shu_zhi.gd")  # A 核心数值表：吞鱼回血比读这里
const YIN_CANG_BEI_DONG_ID: Array[StringName] = [
	&"bu_si_xuan_gui", &"tun_shi_lun_hui", &"kong_jian_lie_xi",
	&"sheng_tai_ba_zhu", &"shen_yuan_ning_shi",
]

var passed := 0
var failed := 0
var _wan_jia_xu := 0  # 每场玩家横向错开：老玩家不销毁（防特效 gen_sui 悬空），也不能重叠抢吞新靶鱼


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确体型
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


func _zao_yu(tixing_zhi: float, wei: Vector2, yu_zhong_wen := "") -> YuNpc:
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	if yu_zhong_wen != "":
		npc.yu_zhong = load("res://data/yuzhong/" + yu_zhong_wen)
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	npc.position = wei
	add_child(npc)
	npc.tixing = tixing_zhi
	npc._ying_she_ti_xing()
	return npc


func _xin_yu(ti_xing: float = 5.0) -> Yu:
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60  # 高等级：连吞涨经验不弹升级三选一
	ZhangBen.dang_qian_ti_xing = ti_xing
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	_wan_jia_xu += 1
	yu.position = Vector2(600.0 + 600.0 * float(_wan_jia_xu), 400.0)  # 每场错开 600px：嘴圈够不着别场的鱼
	yu.zi_dong_yao_ji = false
	yu.wudi = true  # 靶鱼压在身上：免疫接触伤，只测技能结算
	yu._fu_chong_li_chang = true  # 关每帧兜底扫嘴圈：测试手动驱动，防贴身靶鱼被抢吞
	add_child(yu)
	await get_tree().physics_frame
	yu.scale = yu._ti_xing_vector()
	return yu


func _qing_chang() -> void:
	for n in get_tree().get_nodes_in_group("yu_npc"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("rou_kuai"):
		n.queue_free()
	await get_tree().process_frame


func _zhuang_zhu_dong(neng: NengLi) -> void:
	# 直接入账主动：等同账本装配（测试省掉弹窗流程）
	ZhangBen.zhu_dong_zu.append(neng)
	ZhangBen.zhu_dong_dang[neng.bian_hao] = 1


func _pao() -> void:
	# ================= A：注册与过滤 =================
	var quan_qi := true
	var shi_zhu_dong := true
	for bian in YIN_CANG_ZHU_DONG_ID + YIN_CANG_BEI_DONG_ID:
		var neng := NengLiKu.zhao(bian)
		if neng == null or not neng.jin_dui_sui_ji:
			quan_qi = false
			print("    隐藏技注册缺失或字段缺失: %s" % bian)
	for bian in YIN_CANG_ZHU_DONG_ID:
		var neng := NengLiKu.zhao(bian)
		if neng == null or not neng.shi_zhu_dong():
			shi_zhu_dong = false
	_dui(quan_qi and shi_zhu_dong, "A1：十个隐藏技注册齐全且 jin_dui_sui_ji = true（5 主动 + 5 被动）")
	_dui(NengLiKu.yin_cang_chi().size() == 10, "A2：隐藏池清单恰好 10 条")
	var tong_liu := false
	for neng in NengLiKu.tong_yong_chi():
		if neng.jin_dui_sui_ji:
			tong_liu = true
	_dui(not tong_liu, "A3：通用池（成就兑换口径）零隐藏技")
	var san_xuan_liu := false
	for neng in NENG_LI_CHOU.ke_xuan_chi(NengLiKu.quan_bu(), {}, {}):
		if neng.jin_dui_sui_ji:
			san_xuan_liu = true
	_dui(not san_xuan_liu, "A4：三选一候选过滤（喂全表也滤掉隐藏技）")

	# ================= B：常规三选一 200 次模拟零隐藏 =================
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var lou_yin_cang := 0
	for i in 200:
		var pai := NENG_LI_CHOU.chou_san_zhang(
			NENG_LI_CHOU.ke_xuan_chi(NengLiKu.quan_bu(), {}, {}), &"", false, rng, {}, {})
		for neng in pai:
			if neng.jin_dui_sui_ji:
				lou_yin_cang += 1
	_dui(lou_yin_cang == 0, "B1：常规三选一 200 次模拟抽取零隐藏（漏 %d 张）" % lou_yin_cang)

	# ================= C：随机抽取规则 =================
	# C1/C2 隐藏命中率约 25%（±10% 容差）：主动/被动各自独立判定
	var ming_zhong := 0
	for i in 400:
		var tiao: NengLi = DAN_BEN.sui_ji_chou_ji(true, {}, {}, rng)
		if tiao != null and tiao.jin_dui_sui_ji:
			ming_zhong += 1
	_dui(ming_zhong >= 40 and ming_zhong <= 140,
			"C1：随机主动隐藏命中率约 25%%（实测 %d/400）" % ming_zhong)
	ming_zhong = 0
	for i in 400:
		var tiao: NengLi = DAN_BEN.sui_ji_chou_ji(false, {}, {}, rng)
		if tiao != null and tiao.jin_dui_sui_ji:
			ming_zhong += 1
	_dui(ming_zhong >= 40 and ming_zhong <= 140,
			"C2：随机被动隐藏命中率约 25%%（实测 %d/400）" % ming_zhong)
	# C3 普通池排除已拥有：全部通用主动已在账 → 只可能抽到隐藏
	var tong_yong_zhu_dong: Dictionary = {}
	for neng in NengLiKu.ZHU_DONG:
		if not neng.shi_zhuan_shu() and not neng.jin_dui_sui_ji:
			tong_yong_zhu_dong[neng.bian_hao] = 1
	var zhi_yin_cang := true
	for i in 200:
		var tiao: NengLi = DAN_BEN.sui_ji_chou_ji(true, tong_yong_zhu_dong, {}, rng)
		if tiao == null or not tiao.jin_dui_sui_ji:
			zhi_yin_cang = false
	_dui(zhi_yin_cang, "C3：普通池排除已拥有（通用主动全拥有 → 只出隐藏）")
	# C4 隐藏技可重复获得重掷：5 隐藏全拥有 → 重掷 3 次后兜底普通池
	var yin_cang_zhu_dong_zhang: Dictionary = {}
	for bian in YIN_CANG_ZHU_DONG_ID:
		yin_cang_zhu_dong_zhang[bian] = 1
	var dao_du_pu_tong := true
	for i in 60:
		var tiao: NengLi = DAN_BEN.sui_ji_chou_ji(true, yin_cang_zhu_dong_zhang, {}, rng)
		if tiao == null or tiao.jin_dui_sui_ji or int(yin_cang_zhu_dong_zhang.get(tiao.bian_hao, 0)) > 0:
			dao_du_pu_tong = false
	_dui(dao_du_pu_tong, "C4：5 隐藏全拥有 → 兜底普通池未拥有")
	# C5/C6 满槽最低优先：满档的先让位 / 被动叠层最少的先让位
	var jia_a := NengLiKu.zhao(&"xuan_wo")
	var jia_b := NengLiKu.zhao(&"fu_rou_you_er")
	var jia_c := NengLiKu.zhao(&"du_ji_hu_ti")
	var zui_di: NengLi = DAN_BEN.zui_di_you_xian_zhu_dong([jia_a, jia_b, jia_c],
			{&"xuan_wo": jia_a.zui_da_dang, &"fu_rou_you_er": 1, &"du_ji_hu_ti": 2})
	_dui(zui_di == jia_a, "C5：满 8 让位——已满档的最早入组者最低优先")
	var ceng_biao := {&"ruan_lin": 3, &"ling_min_wei_qi": 1, &"shen_shang_xian": 2}
	_dui(DAN_BEN.zui_di_you_xian_bei_dong(ceng_biao) == &"ling_min_wei_qi",
			"C6：被动让位——叠层最少者最低优先")
	# C7/C8 账本卸载：满槽让位后槽位真让出来
	var rang_wei: NengLi = NengLiKu.ZHU_DONG[2]  # 上面 8 连装覆盖 ZHU_DONG[0..7]：挑其中一件已装备主动让位
	ZhangBen.chong_zhi()
	for i in 8:
		_zhuang_zhu_dong(NengLiKu.ZHU_DONG[i % 12])
	var man_qian := ZhangBen.zhu_dong_zu.size()
	ZhangBen.xie_zai_zhu_dong(rang_wei)
	_dui(man_qian == 8 and ZhangBen.zhu_dong_zu.size() == 7
			and not ZhangBen.zhu_dong_dang.has(rang_wei.bian_hao), "C7：账本卸载主动（槽位让出且档位清账）")
	ZhangBen.xie_zai_bei_dong(&"ruan_lin")
	_dui(not ZhangBen.bei_dong_ceng.has(&"ruan_lin"), "C8：账本卸载被动（按 id 清账）")

	# ================= D：随机进化按钮实战（三件套 + 每局 1 次） =================
	var yuan_dian_liang = CunDang.yi_dian_liang_jin_hua.duplicate(true)  # 图鉴备份：测试点亮不落档
	var dan = load("res://scenes/NengLiDanChuang.tscn").instantiate()
	add_child(dan)
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60
	dan._kai_shi()
	_dui(dan.visible and dan.dang_qian_san_zhang.size() == 3, "D1：弹窗打开且 3 张卡就位")
	_dui(dan._ben_ju_jin_hua_sheng_yu == 1 and not dan._sui_ji_an_niu.disabled,
			"D2：随机进化按钮初始可用（剩 1 次）")
	dan._on_sui_ji_jin_hua_dian()
	_dui(dan._ben_ju_jin_hua_sheng_yu == 0 and dan._sui_ji_an_niu.disabled
			and String(dan._sui_ji_an_niu.text).contains("剩 0"),
			"D3：点击后每局 1 次用完置灰（剩 0 文案）")
	_dui(not dan.visible and dan.dang_qian_san_zhang.is_empty(), "D4：本轮 3 选 1 直接结算关窗")
	_dui(ZhangBen.dang_qian_jin_hua != null
			and CunDang.yi_dian_liang_jin_hua.has(ZhangBen.dang_qian_jin_hua.bian_hao),
			"D5：随机三件套①——未拥有形态随机进化 + 图鉴点亮（%s）"
				% (String(ZhangBen.dang_qian_jin_hua.bian_hao) if ZhangBen.dang_qian_jin_hua != null else "无"))
	_dui(ZhangBen.zhu_dong_dang.size() >= 1, "D6：随机三件套②——随机获得主动技（含形态专属）")
	_dui(ZhangBen.bei_dong_ceng.size() >= 1, "D7：随机三件套③——随机获得被动")
	_dui(ZhangBen.jin_hua_yan_chu_zhong, "D8：进化特效/时钟冻结走既有进化结算（演出中）")
	# D11（批次 35）：随机进化按钮图标——sui_ji_an_niu 96×96 素材挂 Button.icon
	_dui(dan._sui_ji_an_niu.icon != null, "D11：随机进化按钮图标纹理非空（批次35 sui_ji_an_niu）")
	var san_qian_jin_hua: JinHua = ZhangBen.dang_qian_jin_hua
	dan._ben_ju_jin_hua_sheng_yu = 0  # 伪造耗尽：验证「用完置灰」真挡点击
	dan.visible = true
	dan._on_sui_ji_jin_hua_dian()
	dan.visible = false
	_dui(ZhangBen.dang_qian_jin_hua == san_qian_jin_hua and dan._ben_ju_jin_hua_sheng_yu == 0,
			"D9：次数耗尽后点击无效（独立计数，不重置）")
	dan.queue_free()
	await get_tree().create_timer(5.4).timeout  # 等既有进化演出收口（5 秒）
	_dui(not ZhangBen.jin_hua_yan_chu_zhong, "D10：演出到点解冻（jie_shu_jin_hua_yan_chu 收口）")
	CunDang.yi_dian_liang_jin_hua = yuan_dian_liang  # 图鉴还原

	# ================= E：隐藏技效果冒烟 =================
	var shang_jia := Yu.SHANG_HAI_TI_XING_JIA  # 批次6：所有伤害技统一追加「体型上限×0.5」级数伤害
	# E1 奇点坍缩：全屏黑洞 3 秒（5 跳）+ 结束爆吸 ×2；boss 全额（不折半）
	await _qing_chang()
	var yu1: Yu = await _xin_yu(5.0)
	var shang_xian := ZhangBen.ti_xing_shang_xian()
	var qi_dian: NengLi = NengLiKu.zhao(&"qi_dian_tan_suo")
	_zhuang_zhu_dong(qi_dian)
	var pu_yu := _zao_yu(1500.0, yu1.global_position + Vector2(120.0, 0.0))
	var boss_yu := _zao_yu(1500.0, yu1.global_position + Vector2(-120.0, 0.0))
	boss_yu.shi_boss = true
	var pu_0 := pu_yu.tixing
	var b_0 := boss_yu.tixing
	yu1.shi_fang_zhu_dong(qi_dian)
	await get_tree().create_timer(3.4).timeout  # 3 秒全程（5 跳 + 结束爆吸一记 ×2）
	var qi_yi_tiao := shang_xian * (qi_dian.shu_zhi + shang_jia)  # 每跳 = 主值 + 固定加伤
	var qi_bao := shang_xian * (qi_dian.shu_zhi * qi_dian.fu_shu_zhi + shang_jia)  # 爆吸：主值 ×2 + 固定加伤
	var qi_wang := 5.0 * qi_yi_tiao + qi_bao
	_dui(absf(pu_0 - pu_yu.tixing - qi_wang) < shang_xian * 0.05
			and absf(b_0 - boss_yu.tixing - qi_wang) < shang_xian * 0.05,
			"E1：奇点坍缩 5 跳+爆吸 ×2 伤害准确，boss 全额（%.1f → %.1f / %.1f → %.1f）"
				% [pu_0, pu_yu.tixing, b_0, boss_yu.tixing])

	# E2 万鱼朝宗：普通鱼变友军、boss 不收编
	await _qing_chang()
	var yu2: Yu = await _xin_yu(5.0)
	var chao_zong: NengLi = NengLiKu.zhao(&"wan_yu_chao_zong")
	_zhuang_zhu_dong(chao_zong)
	var yu_a := _zao_yu(60.0, yu2.global_position + Vector2(80.0, 0.0))
	var boss_b := _zao_yu(1500.0, yu2.global_position + Vector2(-80.0, 0.0))
	boss_b.shi_boss = true
	yu2.shi_fang_zhu_dong(chao_zong)
	_dui(float(yu_a.you_jun_sheng_yu) > 7.0 and float(boss_b.you_jun_sheng_yu) <= 0.0,
			"E2：万鱼朝宗——普通鱼变友军 8 秒，boss 不收编")

	# E3 时之洄游：全场时停 3 秒后自动解冻
	await _qing_chang()
	var yu3: Yu = await _xin_yu(5.0)
	var hui_you: NengLi = NengLiKu.zhao(&"shi_zhi_hui_you")
	_zhuang_zhu_dong(hui_you)
	yu3.shi_fang_zhu_dong(hui_you)
	_dui(ZhangBen.jin_hua_dong_jie, "E3a：时之洄游——复用时停闸门全场冻结")
	# 批次 72：时停 3 → 4 秒（需求稿 A 数值上调），解冻等待改按 tres chi_xu 动态口径
	await get_tree().create_timer(hui_you.chi_xu + 0.3).timeout
	_dui(not ZhangBen.jin_hua_dong_jie, "E3b：%.0f 秒后自动解冻（批次 72 时停 4s 动态口径）" % hui_you.chi_xu)

	# E4 深海压强：全屏碾压，boss 无减免
	await _qing_chang()
	var yu4: Yu = await _xin_yu(5.0)
	shang_xian = ZhangBen.ti_xing_shang_xian()
	var ya_qiang: NengLi = NengLiKu.zhao(&"shen_hai_ya_qiang")
	_zhuang_zhu_dong(ya_qiang)
	var ya_pu := _zao_yu(1500.0, yu4.global_position + Vector2(150.0, 0.0))
	var ya_boss := _zao_yu(1500.0, yu4.global_position + Vector2(-150.0, 0.0))
	ya_boss.shi_boss = true
	var ya_pu_0 := ya_pu.tixing
	var ya_boss_0 := ya_boss.tixing
	yu4.shi_fang_zhu_dong(ya_qiang)
	var ya_wang := shang_xian * (ya_qiang.shu_zhi + shang_jia)
	_dui(absf(ya_pu_0 - ya_pu.tixing - ya_wang) < 0.05
			and absf(ya_boss_0 - ya_boss.tixing - ya_wang) < 0.05,
			"E4：深海压强——全屏碾压 = 体型上限×0.5，boss 无减免")

	# E5 不死玄龟：致命伤免死 + 回满血；冷却期内会死（30 秒 CD 生效）
	await _qing_chang()
	var yu5: Yu = await _xin_yu(5.0)
	yu5.wudi = false
	ZhangBen.yi_xuan_neng_li.append(NengLiKu.zhao(&"bu_si_xuan_gui"))  # 按 zhao_bei_dong 口径装备（同真实获得路径）
	ZhangBen.bei_dong_ceng[&"bu_si_xuan_gui"] = 1
	var xuan_gui := ZhangBen.dang_qian_ti_xing + 10.0
	yu5.shou_dao_yao_ji(xuan_gui, null)
	_dui(ZhangBen.dang_qian_ti_xing >= ZhangBen.ti_xing_shang_xian() - 0.01
			and ZhangBen.sheng_cun_zhong,
			"E5a：不死玄龟——致命伤免死且回满血")
	_dui(yu5.nei_bu_leng_que_sheng(&"bu_si_xuan_gui") > 0.0, "E5b：免死后 30 秒内部冷却已上膛")
	yu5.wudi = false  # _shoushang 会开无敌帧：手动关掉再打第二下
	# 批次 77：真档已购「浴血重生」（复活拦下致死口复活 30%）——E5c 断言纯免死冷却口径，
	# 按「本局已用」临时屏蔽复活；只动本局标记，不碰真档文件
	ZhangBen.fu_huo_yi_yong = true
	for wan in get_tree().get_nodes_in_group("player"):
		wan._si_wang_zhong = true  # 测试逃生口：E5c 故意打死玩家，全场玩家都拦下切结算页，死亡只判账本
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()  # 免死后已回满：致命伤按当前体型重算
	yu5.shou_dao_yao_ji(ZhangBen.dang_qian_ti_xing + 10.0, null)
	ZhangBen.fu_huo_yi_yong = false
	_dui(not ZhangBen.sheng_cun_zhong, "E5c：冷却期内致命伤照死（免死不白嫖连发）")

	# E6 吞噬轮回：吞鱼回血 15% + 永久叠伤 +2%
	await _qing_chang()
	var yu6: Yu = await _xin_yu(5.0)
	ZhangBen.bei_dong_ceng[&"tun_shi_lun_hui"] = 1
	var shi_wu := _zao_yu(0.02, yu6.global_position, "cheng_yu.tres")  # 带鱼种：整吞要读食谱；体型近 0 让常规吞鱼回血可忽略
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian() * 0.5  # 半血：回血看得见
	var xue_qian := ZhangBen.dang_qian_ti_xing
	yu6._chi_diao(shi_wu)
	var die := float(yu6.get_meta(&"tun_shi_die", 0.0))
	var chang_gui: float = ZhangBen.ti_xing_shang_xian() * SHU_ZHI_BIAO.TUN_YU_HUI_TI_XING_BI \
			* Yu.CHI_YU_TI_XING_BEI / ZhangBen.HUI_TI_CHU_SHU  # 常规吞鱼回血（上限口径，与猎物体型无关）
	_dui(absf(die - 0.02) < 0.0001
			and absf(ZhangBen.dang_qian_ti_xing
				- (xue_qian + ZhangBen.ti_xing_shang_xian() * 0.15 + chang_gui)) < 0.05,
			"E6a：吞噬轮回——吞鱼回血 15%% + 永久叠伤计数 +0.02（%.2f）" % die)
	var wen_bei := YIN_CANG.wen(yu6, NengLiKu.zhao(&"tun_shi_lun_hui"), &"yao_shang_bei", {})
	_dui(absf(wen_bei - 1.02) < 0.0001, "E6b：咬击倍率随叠伤涨到 ×1.02（无上限记账）")

	# E7 空间裂隙：受击 20% 瞬移 150px 并反伤 ×1.5（100 连击必中）
	await _qing_chang()
	var yu7: Yu = await _xin_yu(5.0)
	yu7.position = Vector2(1200.0, 700.0)  # 地图内（4128×2304）：瞬移限位不会干扰判定
	yu7.wudi = false
	ZhangBen.yi_xuan_neng_li.append(NengLiKu.zhao(&"kong_jian_lie_xi"))  # 按 zhao_bei_dong 口径装备（同真实获得路径）
	ZhangBen.bei_dong_ceng[&"kong_jian_lie_xi"] = 1
	var da_shou := _zao_yu(1500.0, yu7.global_position + Vector2(200.0, 0.0))
	var shou_0 := da_shou.tixing
	var wei_0 := yu7.global_position
	var shan_duo := false
	var fan_shang := false
	var shang_xian_7 := ZhangBen.ti_xing_shang_xian()
	for i in 100:
		yu7.wudi = false  # _shoushang 每次开无敌帧：循环里手动关
		ZhangBen.dang_qian_ti_xing = shang_xian_7  # 每次回满：不被打死
		yu7.position = wei_0
		yu7.shou_dao_yao_ji(5.0, da_shou)
		if yu7.global_position.distance_to(wei_0) > 100.0:
			shan_duo = true
		if da_shou.tixing < shou_0 - 0.1:
			fan_shang = true
		if shan_duo and fan_shang:
			break
	_dui(shan_duo and fan_shang, "E7：空间裂隙——受击瞬移逃离 + 反伤 ×1.5（100 连击必中）")

	# E8 生态霸主：常驻 3 条友军
	await _qing_chang()
	var yu8: Yu = await _xin_yu(5.0)
	yu8.position = Vector2(1200.0, 700.0)  # 落回图内：友军随玩家出生，图外会被离屏回收
	for c in get_children():
		if c != yu8 and "zi_dong_yao_ji" in c:
			c.process_mode = Node.PROCESS_MODE_DISABLED  # 旧玩家全停帧：账本全局共享，防它们也派发生态霸主
	ZhangBen.yi_xuan_neng_li.append(NengLiKu.zhao(&"sheng_tai_ba_zhu"))  # 按 zhao_bei_dong 口径装备（geng_xin 派发要查这张表）
	ZhangBen.bei_dong_ceng[&"sheng_tai_ba_zhu"] = 1
	await get_tree().create_timer(0.6).timeout  # 留观察窗：友军不该被回收、也不该被玩家误咬误吞
	var you_jun_shu := 0
	for n in get_tree().get_nodes_in_group("yu_npc"):
		if is_instance_valid(n) and not bool(n.get("si_le")) \
				and float(n.get("you_jun_sheng_yu") or 0.0) > 0.0:
			you_jun_shu += 1
	var zong_shu := get_tree().get_nodes_in_group("yu_npc").size()
	var zhi := []
	for n in get_tree().get_nodes_in_group("yu_npc"):
		zhi.append([n.get("si_le"), float(n.get("you_jun_sheng_yu") or 0.0)])
	var yi_kai := bool(yu8.get_meta(&"sheng_tai_yi_kai", false))
	var ming_shu := (yu8.get_meta(&"sheng_tai_you_jun", []) as Array).size()
	_dui(you_jun_shu == 3, "E8：生态霸主——首次装备立即召 3 条常驻友军（实测 %d / 总数 %d / 已开 %s / 名册 %d / 状态 %s）"
			% [you_jun_shu, zong_shu, str(yi_kai), ming_shu, str(zhi)])

	# E9 深渊凝视：视野内敌人减速 30% + 受玩家伤害 +50%
	await _qing_chang()
	var yu9: Yu = await _xin_yu(5.0)
	yu9.position = Vector2(1200.0, 700.0)  # 落回图内：靶鱼要待在视野里挨标记
	ZhangBen.yi_xuan_neng_li.append(NengLiKu.zhao(&"shen_yuan_ning_shi"))  # 按 zhao_bei_dong 口径装备（geng_xin 派发要查这张表）
	ZhangBen.bei_dong_ceng[&"shen_yuan_ning_shi"] = 1
	var ning_wu := _zao_yu(1500.0, yu9.global_position + Vector2(100.0, 0.0))
	await get_tree().create_timer(0.3).timeout  # 被动节拍给视野内敌人打标记
	_dui(ning_wu.has_meta(&"shen_yuan_jian_su")
			and absf(ning_wu._shen_yuan_jian_su_bei() - 0.7) < 0.001,
			"E9a：深渊凝视——视野内敌人挂减速标记（速度 ×0.7）")
	var ning_0 := ning_wu.tixing
	ning_wu.shou_dao_yao_ji(10.0, yu9)
	_dui(absf(ning_0 - ning_wu.tixing - 15.0) < 0.05,
			"E9b：深渊凝视——受玩家伤害 +50%%（10 → 15）")
	var wu_lai_0 := ning_wu.tixing
	ning_wu.shou_dao_yao_ji(10.0, null)
	_dui(absf(wu_lai_0 - ning_wu.tixing - 10.0) < 0.05,
			"E9c：非玩家来源不吃增伤（仍 ×1.0）")

	# E10 陨星海啸：海啸波横贯全屏（全体受伤），boss 一样吃满
	await _qing_chang()
	var yu10: Yu = await _xin_yu(5.0)
	yu10.position = Vector2(700.0, 500.0)  # 落回镜头回收范围（x ≤ 1520）：流星/海啸目标都在玩家周边
	shang_xian = ZhangBen.ti_xing_shang_xian()
	var hai_xiao_neng: NengLi = NengLiKu.zhao(&"yun_xing_hai_xiao")
	_zhuang_zhu_dong(hai_xiao_neng)
	var hai_a := _zao_yu(1500.0, yu10.global_position + Vector2(600.0, 0.0))
	var hai_boss := _zao_yu(1500.0, yu10.global_position + Vector2(-600.0, 0.0))
	hai_boss.shi_boss = true
	var hai_a_0 := hai_a.tixing
	var hai_boss_0 := hai_boss.tixing
	yu10.shi_fang_zhu_dong(hai_xiao_neng)
	await get_tree().create_timer(2.0).timeout  # 流星错峰 + 1.4 秒后的海啸波
	var bo_wang := shang_xian * (hai_xiao_neng.fu_shu_zhi + shang_jia)
	_dui(hai_a.tixing < hai_a_0 - bo_wang * 0.5 and hai_boss.tixing < hai_boss_0 - bo_wang * 0.5,
			"E10：陨星海啸——流星+海啸全屏结算（含随机流星，boss 吃满）")

	# ================= F：批次 35 素材接入断言 =================
	# F1 十个新图集键注册齐全且可解析（帧数逐键核对）
	var tu_ji_zhen := {  # 批次 35 新图集键 → 源素材帧数
		&"jn_qi_dian_tan_suo": 10, &"jn_wan_yu_chao_zong": 8, &"jn_shi_zhi_hui_you": 6,
		&"jn_shen_hai_ya_qiang": 8, &"jn_yun_xing_hai_xiao": 12, &"jn_bu_si_xuan_gui": 4,
		&"jn_tun_shi_lun_hui": 4, &"jn_kong_jian_lie_xi": 6, &"jn_sheng_tai_ba_zhu": 4,
		&"jn_shen_yuan_ning_shi": 4,
	}
	# F2 五个隐藏主动播放点播专属图集（JI_NENG_KU 映射锁死）
	_dui(TeXiaoKu.JI_NENG_KU.get(&"qi_dian_tan_suo", &"") == &"jn_qi_dian_tan_suo"
			and TeXiaoKu.JI_NENG_KU.get(&"wan_yu_chao_zong", &"") == &"jn_wan_yu_chao_zong"
			and TeXiaoKu.JI_NENG_KU.get(&"shi_zhi_hui_you", &"") == &"jn_shi_zhi_hui_you"
			and TeXiaoKu.JI_NENG_KU.get(&"shen_hai_ya_qiang", &"") == &"jn_shen_hai_ya_qiang"
			and TeXiaoKu.JI_NENG_KU.get(&"yun_xing_hai_xiao", &"") == &"jn_yun_xing_hai_xiao",
			"F2：五个隐藏主动 JI_NENG_KU 全部映射专属图集键")
	var tu_ji_ok := true
	for tu_jian in tu_ji_zhen:
		var zi := TeXiaoKu.zi_yuan(tu_jian)
		if zi.is_empty() or not FileAccess.file_exists(String(zi.get("lu", ""))):
			tu_ji_ok = false
			print("    图集键缺失: %s" % tu_jian)
			continue
		var wen := FileAccess.open(String(zi["lu"]), FileAccess.READ)
		var jie = JSON.parse_string(wen.get_as_text()) if wen != null else null
		if wen != null:
			wen.close()
		var zhen_shu: int = (jie.get("frames", []) as Array).size() if jie is Dictionary else 0
		if zhen_shu != int(tu_ji_zhen[tu_jian]) or XiangSuTeXiao.qu_lu(String(zi["lu"])).is_empty():
			tu_ji_ok = false
			print("    图集帧数/解析异常: %s（%d 帧）" % [tu_jian, zhen_shu])
	_dui(tu_ji_ok, "F1：十个新图集键注册齐全、帧数正确且加载器可解析")

	# F3 深渊凝视常驻为静态淡光环（Sprite2D 首帧贴图，非循环 AnimatedSprite2D）
	await _qing_chang()
	var yu11: Yu = await _xin_yu(5.0)
	yu11.position = Vector2(1200.0, 700.0)
	ZhangBen.yi_xuan_neng_li.append(NengLiKu.zhao(&"shen_yuan_ning_shi"))
	ZhangBen.bei_dong_ceng[&"shen_yuan_ning_shi"] = 1
	await get_tree().create_timer(0.3).timeout
	var huan_jie: Variant = yu11.get_meta(&"dan_guang_huan_shen_yuan_ning_shi", null)
	var huan_jing_tai := false
	if huan_jie is Sprite2D and is_instance_valid(huan_jie) \
			and (huan_jie as Sprite2D).texture == TeXiaoKu.SHEN_YUAN_GUANG_HUAN_TU \
			and absf((huan_jie as Sprite2D).modulate.a - 0.35) < 0.15:
		huan_jing_tai = true
	_dui(huan_jing_tai, "F3：深渊凝视常驻为静态淡光环（首帧贴图 0.35 透明度贴身，非循环播放）")
	_dui(not TeXiaoKu.JI_NENG_KU.values().has(&"jn_shen_yuan_ning_shi")
			and not TeXiaoKu.XIN_KU_YU_LAN.has(&"jn_shen_yuan_ning_shi"),
			"F4：深渊凝视专属键不进主动映射（循环图集只做首帧静态光环素材）")
	_dui(DAN_BEN.SUI_JI_GAO_LIANG_TU != null, "F5：隐藏技横幅高亮框贴图已入库（sui_ji_gao_liang）")

	# ================= G：批次 57 图鉴隐藏技卡专属图标 =================
	# tu_jian.gd YIN_CANG_KA_TU：10 张 128px 深蓝底图标按 bian_hao 对号；加载失败回退现状空白
	var tu_ji_ben := preload("res://scripts/tu_jian.gd")
	var ka_tu_quan := true
	for bian2 in YIN_CANG_ZHU_DONG_ID + YIN_CANG_BEI_DONG_ID:
		var tu: Texture2D = tu_ji_ben._yin_cang_tu(bian2)
		if tu == null:
			ka_tu_quan = false
			print("    隐藏技卡图标缺失/不可加载: %s" % bian2)
	_dui(ka_tu_quan, "G1：十个隐藏技卡专属图标全部可加载（YIN_CANG_KA_TU 按卡 id 对号）")
	_dui(tu_ji_ben.YIN_CANG_KA_TU.size() == 10, "G2：YIN_CANG_KA_TU 恰好 10 条（5 主动 + 5 被动）")
	_dui(tu_ji_ben._yin_cang_tu(&"bu_cun_zai_de_ji") == null, "G3：未知 id 回退 null（图鉴卡保持现状空白，不炸）")
	var wen_ben := FileAccess.get_file_as_string("res://scripts/tu_jian.gd")
	_dui(wen_ben.contains("_yin_cang_tu(neng.bian_hao)"),
			"G4：_tian_neng_li 卡图标空位接隐藏技专属图标（neng.tu_biao 优先，空位补表）")

	print("批次34 隐藏技与随机进化：全部断言跑完（含批次35 素材接入 F 组 + 批次57 图标 G 组）")
