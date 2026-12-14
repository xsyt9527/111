extends Node2D
# 批次 42（2026-12-05）技能套装（流派）测试场景（[36/36]）。
# A 分类映射完整：JI_NENG_KU 全部主动技都有系归属、值只落在三系之一、三系件数守恒（不丢不重）。
# B 套装判定：0/1 件不激活、2 件小效果、3 件大小双效果、混系互不干扰、多套并存、未知技能不计件。
# C 数值真实生效（全部走实际结算路径，不是只读表）：
#   控制时长：ZhangBen.kong_zhi_shi_chang（玩家施加 2.0→2.6 秒；NPC 自身放电保持 2.0）
#   技能伤害：Yu._shang_hai_qiang_bei（撕裂狂潮 2 件 ×1.15、3 件 ×1.3225 乘算叠加）
#   辅助效果：Yu._fu_zhu_bei（深海共生 2 件 ×1.25）
#   回血 tick：ZhangBen._tao_zhuang_hui_xun_huan（辅助 3 件每 20 秒回上限 ×2%，不满 20 秒不回）
#   控制受伤：TaoZhuang.kong_zhi_shou_shang_bei（冰渊之握 3 件 ×1.25）
# D 换技能重算：xuan_neng_li 装备即重算、新激活/升档广播 tao_zhuang_ji_huo、chong_zhi 清空。
# E 3选1卡面角标：同系已持 2 件时该系卡片带「◎ 3件套！」；1 件/已满 3 件/跨系不带。
# F 源码接线钉死：main.gd 横幅、yu.gd 三处乘算、yu_npc.gd 失控时长与控制受伤、卡面角标拼接。
# 存档走临时路径（user://ce_tao_zhuang_cun_dang.json）；断言失败计数进 cuo_wu_shu，结尾 OK=0/1，非 0 即红。

var cuo_wu_shu := 0
var ce_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		print("  ✗ 断言失败：", shuo_ming)


func _du_jin(tao: float, qi_wang: float, shuo_ming: String) -> void:
	_du(absf(tao - qi_wang) < 0.0001, "%s（实际 %.4f 期望 %.4f）" % [shuo_ming, tao, qi_wang])


func _du_yuan(wen_jian: String, guan_jian: String, shuo_ming: String) -> void:
	var f := FileAccess.open("res://scripts/" + wen_jian, FileAccess.READ)
	_du(f != null and f.get_as_text().contains(guan_jian), shuo_ming)


func _ready() -> void:
	# 存档走临时路径：临时档不存在 → 全默认，绝不污染真实进度
	CunDang.lu_jing = "user://ce_tao_zhuang_cun_dang.json"
	CunDang.zai_ru()
	await _du_ce_shi()
	var hao := cuo_wu_shu == 0
	print("CE_TAO_ZHUANG OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（技能套装流派）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _neng(bian_hao: StringName) -> NengLi:
	return load("res://data/nengli/%s.tres" % bian_hao)


func _du_ce_shi() -> void:
	ZhangBen.chong_zhi()
	print("=== A 分类映射完整 ===")
	var san_xi: Array = [TaoZhuang.KONG_ZHI_XI, TaoZhuang.SHANG_HAI_XI, TaoZhuang.FU_ZHU_XI]
	var he_ji := {TaoZhuang.KONG_ZHI_XI: 0, TaoZhuang.SHANG_HAI_XI: 0, TaoZhuang.FU_ZHU_XI: 0}
	for bian in TeXiaoKu.JI_NENG_KU:
		var xi: StringName = TaoZhuang.fen_xi(bian)
		_du(xi != &"", "分类映射完整：%s 有系归属" % bian)
		_du(san_xi.has(xi), "分类映射合法：%s 落在三系之一" % bian)
		if he_ji.has(xi):
			he_ji[xi] = int(he_ji[xi]) + 1
	_du(he_ji[TaoZhuang.KONG_ZHI_XI] + he_ji[TaoZhuang.SHANG_HAI_XI] + he_ji[TaoZhuang.FU_ZHU_XI]
			== TeXiaoKu.JI_NENG_KU.size(), "三系件数守恒（%d+%d+%d = %d 条全覆盖）" % [
		he_ji[TaoZhuang.KONG_ZHI_XI], he_ji[TaoZhuang.SHANG_HAI_XI], he_ji[TaoZhuang.FU_ZHU_XI],
		TeXiaoKu.JI_NENG_KU.size()])
	_du(TaoZhuang.TAO_ZHUANG_KU.size() == 3, "套装定义表：三系各一套")
	for xi in san_xi:
		_du(TaoZhuang.TAO_ZHUANG_KU[xi].has("ming_zi") and TaoZhuang.TAO_ZHUANG_KU[xi].has("xiao_2")
				and TaoZhuang.TAO_ZHUANG_KU[xi].has("xiao_3"),
				"套装定义完整：%s 有名字与 2/3 件两档效果" % xi)

	print("=== B 套装判定 0/1/2/3 件 ===")
	_du(TaoZhuang.ji_huo_tao_zhuang([]).is_empty(), "0 件：无激活")
	_du(TaoZhuang.ji_huo_tao_zhuang([&"fang_dian_ma_bi"]).is_empty(), "1 件控制：不激活")
	_du(TaoZhuang.ji_huo_tao_zhuang([&"bu_zai_de_ji_neng"]).is_empty(), "未知技能：不计件不激活")
	var liang := TaoZhuang.ji_huo_tao_zhuang([&"fang_dian_ma_bi", &"xuan_wo"])
	_du(TaoZhuang.dang_of(liang, TaoZhuang.KONG_ZHI_XI) == 2, "2 件控制：冰渊之握 2 件档")
	var san := TaoZhuang.ji_huo_tao_zhuang([&"fang_dian_ma_bi", &"xuan_wo", &"lei_bao_zhao_huan"])
	_du(TaoZhuang.dang_of(san, TaoZhuang.KONG_ZHI_XI) == 3, "3 件控制：冰渊之握 3 件档")
	var hun := TaoZhuang.ji_huo_tao_zhuang([&"fang_dian_ma_bi", &"xuan_wo",
			&"chang_mao_chuan_ci", &"yu_lei_chong_ci", &"ji_su_tu_jin"])
	_du(TaoZhuang.dang_of(hun, TaoZhuang.KONG_ZHI_XI) == 2 and TaoZhuang.dang_of(hun, TaoZhuang.SHANG_HAI_XI) == 2
			and TaoZhuang.dang_of(hun, TaoZhuang.FU_ZHU_XI) == 0,
			"混系：控制 2 件 + 伤害 2 件同时激活、辅助 1 件不激活")
	_du(String(liang[TaoZhuang.KONG_ZHI_XI]["ming_zi"]) == "冰渊之握"
			and String(TaoZhuang.TAO_ZHUANG_KU[TaoZhuang.SHANG_HAI_XI]["ming_zi"]) == "撕裂狂潮"
			and String(TaoZhuang.TAO_ZHUANG_KU[TaoZhuang.FU_ZHU_XI]["ming_zi"]) == "深海共生",
			"三套装名字：冰渊之握 / 撕裂狂潮 / 深海共生")

	print("=== C1 控制时长（冰渊之握 2 件 +30%）===")
	ZhangBen.chong_zhi()
	_du_jin(ZhangBen.kong_zhi_shi_chang(true), 2.0, "无套装：玩家施加失控 = 2.0 秒")
	_du_jin(ZhangBen.kong_zhi_shi_chang(false), 2.0, "无套装：NPC 自身失控 = 2.0 秒")
	ZhangBen.xuan_neng_li(_neng(&"fang_dian_ma_bi"))
	ZhangBen.xuan_neng_li(_neng(&"xuan_wo"))
	_du(TaoZhuang.dang_of(ZhangBen.tao_zhuang_zhuang_tai, TaoZhuang.KONG_ZHI_XI) == 2,
			"装备 2 件控制后账本实时重算：冰渊之握 2 件")
	_du_jin(ZhangBen.kong_zhi_shi_chang(true), 2.6, "2 件：玩家施加失控 = 2.6 秒（2.0 × 1.3）")
	_du_jin(ZhangBen.kong_zhi_shi_chang(false), 2.0, "2 件：NPC 自身失控保持 2.0 秒（不吃套装）")
	ZhangBen.xuan_neng_li(_neng(&"you_er_qi_pao"))  # 通用池第 3 件控制（雷暴召唤是进化专属，账本会拒绝装配）
	_du(TaoZhuang.dang_of(ZhangBen.tao_zhuang_zhuang_tai, TaoZhuang.KONG_ZHI_XI) == 3, "3 件控制：3 件档")
	_du_jin(ZhangBen.kong_zhi_shi_chang(true), 2.6, "3 件：时长加成保留（2.0 × 1.3，两档不重复乘）")
	_du_jin(TaoZhuang.kong_zhi_shou_shang_bei(ZhangBen.tao_zhuang_zhuang_tai), 1.25,
			"3 件：控制期间目标受伤 ×1.25")
	_du_jin(TaoZhuang.kong_zhi_shou_shang_bei(liang), 1.0, "2 件：控制受伤不加成（3 件专属）")

	print("=== C2 技能伤害（撕裂狂潮 ×1.15 / ×1.3225）===")
	var yu_shi := Yu.new()
	_du_jin(yu_shi._shang_hai_qiang_bei(&"chang_mao_chuan_ci"), 1.0, "无套装：伤害类倍率 = 1.0")
	ZhangBen.chong_zhi()
	ZhangBen.xuan_neng_li(_neng(&"chang_mao_chuan_ci"))
	ZhangBen.xuan_neng_li(_neng(&"yu_lei_chong_ci"))
	_du(TaoZhuang.dang_of(ZhangBen.tao_zhuang_zhuang_tai, TaoZhuang.SHANG_HAI_XI) == 2, "2 件伤害：撕裂狂潮 2 件")
	_du_jin(yu_shi._shang_hai_qiang_bei(&"chang_mao_chuan_ci"), 1.15, "2 件：伤害类结算 ×1.15")
	# 通用池伤害技只有 2 条——第 3 件借进化专属（潮牙凝胶泡形态的潮汐水刀）：先把账本形态校验放行
	ZhangBen.dang_qian_jin_hua = load("res://data/jinhua/chao_ya_ning_jiao_pao.tres")
	ZhangBen.xuan_neng_li(_neng(&"chao_ya_shui_dao"))
	_du(TaoZhuang.dang_of(ZhangBen.tao_zhuang_zhuang_tai, TaoZhuang.SHANG_HAI_XI) == 3, "3 件伤害：撕裂狂潮 3 件")
	_du_jin(yu_shi._shang_hai_qiang_bei(&"yu_lei_chong_ci"), 1.3225, "3 件：伤害 ×1.15 ×1.15 = 1.3225（乘算叠加）")

	print("=== C3 辅助效果（深海共生 2 件 +25%）===")
	ZhangBen.chong_zhi()
	_du_jin(yu_shi._fu_zhu_bei(&"ying_ke_hu_ti"), 1.0, "无套装：辅助结算倍率 = 1.0")
	ZhangBen.xuan_neng_li(_neng(&"ying_ke_hu_ti"))
	ZhangBen.xuan_neng_li(_neng(&"kuang_bao_si_yao"))
	_du(TaoZhuang.dang_of(ZhangBen.tao_zhuang_zhuang_tai, TaoZhuang.FU_ZHU_XI) == 2, "2 件辅助：深海共生 2 件")
	_du_jin(yu_shi._fu_zhu_bei(&"ying_ke_hu_ti"), 1.25, "2 件：辅助技效果 ×1.25")
	_du_jin(yu_shi._fu_zhu_bei(&"xue_xing_kuang_re"), 1.25, "2 件：辅助加成对该系全部技能生效")

	print("=== C4 回血 tick（深海共生 3 件：每 20 秒回 2% 上限）===")
	ZhangBen.xuan_neng_li(_neng(&"ni_liu_shan_bi"))
	_du(TaoZhuang.dang_of(ZhangBen.tao_zhuang_zhuang_tai, TaoZhuang.FU_ZHU_XI) == 3, "3 件辅助：深海共生 3 件")
	ZhangBen.dang_qian_ti_xing = maxf(0.5, ZhangBen.dang_qian_ti_xing - 1.0)  # 先掉血，留出回复空间
	var qian_xue := ZhangBen.dang_qian_ti_xing
	var shang_xian := ZhangBen.ti_xing_shang_xian()
	ZhangBen._tao_zhuang_hui_xue_ji = 0.0
	ZhangBen._tao_zhuang_hui_xun_huan(19.9)
	_du(is_equal_approx(ZhangBen.dang_qian_ti_xing, qian_xue), "tick 19.9 秒：未到 20 秒不回血")
	ZhangBen._tao_zhuang_hui_xun_huan(0.1)
	_du_jin(ZhangBen.dang_qian_ti_xing - qian_xue, shang_xian * 0.02,
			"tick 满 20 秒：回上限的 2%%（%.3f → +%.3f）" % [qian_xue, shang_xian * 0.02])
	yu_shi.free()  # 未进树的临时玩家：测完即拆，不占 orphan
	var chong_hou_xue := 0.0
	ZhangBen.chong_zhi()
	chong_hou_xue = ZhangBen.dang_qian_ti_xing  # 重开会重置血量，先记基准再验套装失效
	ZhangBen._tao_zhuang_hui_xun_huan(60.0)
	_du(is_equal_approx(ZhangBen.dang_qian_ti_xing, chong_hou_xue),
			"重开后 3 件失效：60 秒不再回血")

	print("=== D 换技能重算 + 激活横幅信号 ===")
	var shou_dao: Array = []
	ZhangBen.tao_zhuang_ji_huo.connect(func(xiang: Dictionary) -> void: shou_dao.append(xiang))
	_du(ZhangBen.tao_zhuang_zhuang_tai.is_empty(), "重开后：套装状态清空")
	ZhangBen.xuan_neng_li(_neng(&"fang_dian_ma_bi"))
	_du(shou_dao.is_empty(), "装第 1 件：不广播（未达 2 件）")
	ZhangBen.xuan_neng_li(_neng(&"xuan_wo"))
	_du(shou_dao.size() == 1 and String(shou_dao[0]["ming_zi"]) == "冰渊之握"
			and int(shou_dao[0]["dang"]) == 2, "装第 2 件：广播「套装激活：冰渊之握 2件」")
	ZhangBen.xuan_neng_li(_neng(&"you_er_qi_pao"))  # 通用池第 3 件控制
	_du(shou_dao.size() == 2 and int(shou_dao[1]["dang"]) == 3, "装第 3 件：广播升档「冰渊之握 3件」")
	ZhangBen.chong_zhi()
	_du(ZhangBen.tao_zhuang_zhuang_tai.is_empty(), "重开一局：套装状态随 chong_zhi 清空")

	print("=== E 3选1 卡面角标 ===")
	var kong_er: Array[StringName] = [&"fang_dian_ma_bi", &"xuan_wo"]
	_du(TaoZhuang.jiao_biao_wen(&"lei_bao_zhao_huan", kong_er) == TaoZhuang.JIAO_BIAO_WEN,
			"控制 2 件时刷出控制系卡：角标「%s」" % TaoZhuang.JIAO_BIAO_WEN)
	_du(TaoZhuang.jiao_biao_wen(&"chang_mao_chuan_ci", kong_er) == "", "跨系卡（伤害）：不标角标")
	_du(TaoZhuang.jiao_biao_wen(&"you_er_qi_pao", [&"fang_dian_ma_bi"]) == "", "同系只有 1 件：不标角标")
	var kong_san: Array[StringName] = [&"fang_dian_ma_bi", &"xuan_wo", &"lei_bao_zhao_huan"]
	_du(TaoZhuang.jiao_biao_wen(&"shi_hua_zhi_tong", kong_san) == "", "同系已满 3 件：不再提示")

	print("=== F 源码接线钉死 ===")
	_du_yuan("main.gd", "ZhangBen.tao_zhuang_ji_huo.connect", "main.gd：套装激活信号已连接横幅")
	_du_yuan("main.gd", "套装激活：", "main.gd：横幅文案「套装激活：…N件」")
	_du_yuan("yu_qiang_hua_ku.gd", "* ZhangBen.tao_zhuang_shang_hai_bei()", "yu_qiang_hua_ku.gd：伤害类结算乘算套装倍率（撕裂狂潮接入点，批次85 实现搬强化库）")
	_du_yuan("yu_qiang_hua_ku.gd", "* ZhangBen.tao_zhuang_fu_zhu_bei()", "yu_qiang_hua_ku.gd：辅助结算乘算套装倍率（深海共生接入点，批次85 实现搬强化库）")
	_du_yuan("yu_zhuan_shu_ku.gd", "* ZhangBen.tao_zhuang_kong_zhi_shi_chang_bei()", "yu_zhuan_shu_ku.gd：石化时长乘算套装倍率（冰渊之握接入点，批次84 实现搬专属技库）")
	_du_yuan("yu_npc.gd", "ZhangBen.kong_zhi_shi_chang(wan_jia_shi_jia)", "yu_npc.gd：失控时长走套装统一入口")
	_du_yuan("yu_npc.gd", "ZhangBen.tao_zhuang_kong_zhi_shou_shang_bei()", "yu_npc.gd：控制期间受伤乘算（冰渊之握 3 件接入点）")
	_du_yuan("neng_li_dan_chuang.gd", "TaoZhuang.jiao_biao_wen", "neng_li_dan_chuang.gd：卡面描述拼套装角标")
	_du_yuan("zhang_ben.gd", "chong_suan_tao_zhuang()", "zhang_ben.gd：装备技能后实时重算套装")
	_du_yuan("zhang_ben.gd", "_tao_zhuang_hui_xun_huan(delta)", "zhang_ben.gd：_process 挂回血 tick")
	# 批次59：套装图标（B4 128px）——三系图标入库 + 横幅配图链路（缺图回退纯文字横幅）
	for xi in TaoZhuang.TU_BIAO_LU:
		var tu_lu := String(TaoZhuang.TU_BIAO_LU[xi])
		_du(ResourceLoader.exists(tu_lu), "套装 %s 图标已入库：%s" % [xi, tu_lu])
		var tao_tu: Texture2D = load(tu_lu) as Texture2D if ResourceLoader.exists(tu_lu) else null
		_du(tao_tu != null and tao_tu.get_width() == 128, "套装 %s 图标可加载且 128px" % xi)
	_du(TaoZhuang.xi_of_ming("冰渊之握") == TaoZhuang.KONG_ZHI_XI
			and TaoZhuang.xi_of_ming("撕裂狂潮") == TaoZhuang.SHANG_HAI_XI
			and TaoZhuang.xi_of_ming("深海共生") == TaoZhuang.FU_ZHU_XI, "套装名反查系 id 三系全对")
	_du(TaoZhuang.xi_of_ming("不存在的套装") == &"", "未知套装名反查返回空（横幅不配图）")
	_du(TaoZhuang.tu_biao_lu(&"") == "", "空系图标路径返回空串")
	_du_yuan("main.gd", "_xian_shi_xiao_xi(wen_ben: String, tu: Texture2D", "main.gd：横幅支持可选配图（批次59）")
	# 批次 80 分权：套装横幅配图实现挪进 HUD 管家（main 留横幅门面）
	_du_yuan("zhu_chang_ku/hud_guan.gd", "TaoZhuang.xi_of_ming", "main.gd：套装激活横幅按名反查系配图标——批次80 实现在 hud_guan.gd")
