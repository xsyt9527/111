extends Node2D
# 批次 66（2026-12-07）图鉴珍珠奖励扩展验收（候选C：收集→经济闭环）。
# A 奖励表齐全与档位递增：15 个鱼种全部有档位（批次 76 裁掉幽光晶蝶鱼 22→21、批次 78 再裁六条轻作用鱼 21→15）；
#   档位 = 鱼种 dengji 对账（1~2→4 / 3~4→6 / 5~6→8 / 7~8→10），boss 鲸鲨/大王乌贼 16、深渊利维坦 20；普通 < boss 严格递增。
# B 首收录发奖按档位：吃鱼收录入口（ji_yu_zhong_tun_shi）首收录 lan_yu +4；直收录口 zong_yu +8 /
#   鲸鲨 +16 / 深渊利维坦 +20；珍珠入账广播与收录横幅（鱼种显示名）正确。
# C 重复收录不重复发：同鱼种二次收录 0 入账、标记不重复、横幅不重播。
# D 旧档兼容：无新键旧档读回空表；已收录物种（yi_chi_yu_zhong）不回溯发奖；新收录照常发。
# E 清档后可重领：tiao_shi_qing_chu_jin_du 清掉收录奖励标记与已收录集合，重收录再发。
# F 珍珠计数联动：ZhenZhu 唯一收口入账（du_shu == CunDang 余额）、入账广播逐笔对账、
#   跨局读档后标记保留且不重发。
# G UI 状态文案：图鉴鱼卡「收录可领 +N 珍珠」逐档数额与张数正确；已收录/已发奖转「收录奖励已领」。
# H 源码接线钉死：收录奖励只挂吃鱼收录入口一处（boss 击杀口不发收录奖）/ Main 横幅 / 图鉴角标。

const LIN_SHI_DANG := "user://ce_tu_jian_jiang_li_lin_shi.json"
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")
const TU_JIAN_CHANG_JING := preload("res://scenes/TuJian.tscn")
# 批次 66：档位期望表（dengji → 珍珠数），与 CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU 的分档口径对账
const DENG_JI_DANG_WEI := {1: 4, 2: 4, 3: 6, 4: 6, 5: 8, 6: 8, 7: 10, 8: 10}
const BOSS_DANG_WEI := {&"fen_yu": 16, &"da_wang_wu_zei": 16, &"shen_yuan_li_wei_tan": 20}

var tong_guo := 0
var shi_bai: Array[String] = []
var _ru_zhang: Array[int] = []   # ZhenZhu.zhen_zhu_ru_zhang 入账广播记录（批次 40 任务板计数源）
var _heng_fu: Array = []         # CunDang.tu_jian_shou_lu_jiang_li 收录横幅记录


func _ready() -> void:
	_ce_a_biao_dui_zhang()
	_zhun_bei_gan_jing()
	ZhenZhu.zhen_zhu_ru_zhang.connect(func(shu: int) -> void: _ru_zhang.append(shu))
	CunDang.tu_jian_shou_lu_jiang_li.connect(func(ming: String, jiang: int) -> void:
		_heng_fu.append({"ming": ming, "jiang": jiang}))
	_ce_b_shou_shou_lu()
	_ce_c_chong_fu_shou_lu()
	_ce_d_jiu_dang_jian_rong()
	_ce_e_qing_dang_chong_ling()
	_ce_f_ji_shu_lian_dong()
	_ce_g_ui_wen_an()
	_ce_h_yuan_ma_jie_xian()
	if shi_bai.is_empty():
		print("Results: %d/%d 全部通过（批次 66 图鉴珍珠奖励扩展）" % [tong_guo, tong_guo])
	else:
		for ming in shi_bai:
			print("  ✗ " + ming)
		print("Results: %d/%d 通过" % [tong_guo, tong_guo + shi_bai.size()])
		print("fail")


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	if tiao_jian:
		tong_guo += 1
	else:
		shi_bai.append(shuo_ming)
		push_error("断言失败：" + shuo_ming)


func _zhun_bei_gan_jing() -> void:
	# 临时档起步（不碰真实存档）：读空档回默认，再显式清收录奖励/已收录/余额
	CunDang.lu_jing = LIN_SHI_DANG
	CunDang.zai_ru()
	CunDang.yi_ling_tu_jian_jiang.clear()
	CunDang.yi_chi_yu_zhong.clear()
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	_ru_zhang.clear()
	_heng_fu.clear()
	_du(CunDang.zhen_zhu_shu == 0 and CunDang.yi_ling_tu_jian_jiang.is_empty(), "A0 临时空档起步干净")


func _ce_a_biao_dui_zhang() -> void:
	# A：奖励表齐全 + 档位与鱼种 dengji 对账 + 普通到 boss 严格递增
	var biao := CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU
	_du(biao.size() == 15, "A1 奖励表覆盖 15 个鱼种（批次 76 裁 1 + 批次 78 裁 6 后 22→15）")
	var ti_jiao := [4, 6, 8, 10, 16, 20]
	for i in range(ti_jiao.size() - 1):
		_du(ti_jiao[i] < ti_jiao[i + 1], "A2 档位严格递增（%d < %d）" % [ti_jiao[i], ti_jiao[i + 1]])
	var yu_shu := 0
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		var id: StringName = ka["id"]
		var zhong := load(String(ka.get("path", ""))) as YuZhong  # 玩家形态（XingTai）加载后为 null，跳过
		if zhong == null:
			continue
		yu_shu += 1
		var jiang := int(biao.get(id, 0))
		var qi_wang := 0
		if zhong.shi_boss:
			qi_wang = int(BOSS_DANG_WEI.get(id, 0))  # boss：鲸鲨/大王乌贼 16、深渊利维坦 20
		else:
			qi_wang = int(DENG_JI_DANG_WEI.get(zhong.dengji, 0))  # 普通鱼：按 dengji 分档
		_du(jiang == qi_wang and jiang > 0, "A3 %s 档位=%d（期望 %d，dengji=%d boss=%s）" % [
				id, jiang, qi_wang, zhong.dengji, str(zhong.shi_boss)])
	_du(yu_shu == 15, "A4 图鉴鱼种 15 个全部对账（批次 76 裁 1 + 批次 78 裁 6 后 22→15）")


func _ce_b_shou_shou_lu() -> void:
	# B：首收录发奖按档位（吃鱼入口 + 直收录口 + 横幅 + 入账广播）
	var qian := CunDang.zhen_zhu_shu
	CunDang.ji_yu_zhong_tun_shi(&"lan_yu")  # 收录入口一：吃鱼（dengji 1 → +4）
	_du(CunDang.zhen_zhu_shu == qian + 4, "B1 首收录 lan_yu 发 +4 珍珠")
	_du(CunDang.yi_ling_tu_jian_jiang.has(&"lan_yu"), "B2 lan_yu 标记已领")
	_du(_ru_zhang.size() == 1 and _ru_zhang[0] == 4, "B3 入账广播 +4")
	var lan_yu_ming := (load("res://data/yuzhong/lan_yu.tres") as YuZhong).ming_zi
	_du(_heng_fu.size() == 1 and _heng_fu[0]["jiang"] == 4
			and _heng_fu[0]["ming"] == lan_yu_ming, "B4 收录横幅（鱼种显示名 + 数额）")
	CunDang.ji_tu_jian_shou_lu(&"zong_yu")  # 收录入口二：直收录口（dengji 5 → +8）
	_du(CunDang.zhen_zhu_shu == qian + 12, "B5 首收录 zong_yu 发 +8 珍珠")
	CunDang.ji_tu_jian_shou_lu(&"fen_yu")  # boss 鲸鲨 → +16
	_du(CunDang.zhen_zhu_shu == qian + 28, "B6 首收录 fen_yu 发 +16 珍珠")
	CunDang.ji_tu_jian_shou_lu(&"shen_yuan_li_wei_tan")  # 顶档深渊利维坦 → +20
	_du(CunDang.zhen_zhu_shu == qian + 48, "B7 首收录深渊利维坦发 +20 珍珠")
	_du(CunDang.yi_ling_tu_jian_jiang.size() == 4, "B8 四个鱼种各发一次")


func _ce_c_chong_fu_shou_lu() -> void:
	# C：重复收录不重复发
	var qian := CunDang.zhen_zhu_shu
	var guang_shu := _heng_fu.size()
	CunDang.ji_yu_zhong_tun_shi(&"lan_yu")  # 同鱼种再吃
	CunDang.ji_tu_jian_shou_lu(&"zong_yu")
	_du(CunDang.zhen_zhu_shu == qian, "C1 重复收录 0 入账")
	_du(CunDang.yi_ling_tu_jian_jiang.count(&"lan_yu") == 1, "C2 已领标记不重复")
	_du(_heng_fu.size() == guang_shu, "C3 横幅不重播")
	_du(not CunDang.ji_tu_jian_shou_lu(&""), "C4 空鱼种 id 拒发")


func _ce_d_jiu_dang_jian_rong() -> void:
	# D：旧档兼容（无新键旧档读回空表；已收录物种不回溯发奖；新收录照常发）
	var jiu_dang := {
		"ban_ben": CunDang.BAN_BEN,
		"zhen_zhu_shu": 100,
		"yi_chi_yu_zhong": ["qi_yu", "jian_yu"],
		"dang_qian_xing_tai": "ao_tu_wo_niu_yu",
	}
	var wen := FileAccess.open(LIN_SHI_DANG, FileAccess.WRITE)
	wen.store_string(JSON.stringify(jiu_dang))
	wen.close()
	CunDang.zai_ru()
	_du(CunDang.yi_ling_tu_jian_jiang.is_empty(), "D1 旧档无新键读回空表（不误造数据）")
	_du(CunDang.zhen_zhu_shu == 100, "D2 旧档余额原样读回")
	var guang_shu := _ru_zhang.size()
	CunDang.ji_yu_zhong_tun_shi(&"qi_yu")  # 旧档已收录（yi_chi）→ 视为已领不回溯
	_du(CunDang.zhen_zhu_shu == 100, "D3 已收录物种吃鱼不回溯发奖")
	_du(_ru_zhang.size() == guang_shu, "D4 不回溯 = 0 入账广播")
	_du(not CunDang.ji_tu_jian_shou_lu(&"qi_yu"), "D5 直收录口同样不回溯")
	_du(not CunDang.ji_tu_jian_shou_lu(&"jian_yu"), "D6 另一已收录物种不回溯")
	_du(CunDang.ji_tu_jian_shou_lu(&"lv_yu"), "D7 旧档新收录照常发（+6）")
	_du(CunDang.zhen_zhu_shu == 106, "D8 新收录入账 +6")


func _ce_e_qing_dang_chong_ling() -> void:
	# E：清档/调试清进度后重收录可再领
	CunDang.tiao_shi_qing_chu_jin_du()
	_du(CunDang.yi_ling_tu_jian_jiang.is_empty(), "E1 清进度清掉收录奖励标记")
	_du(CunDang.yi_chi_yu_zhong.is_empty(), "E2 清进度清掉已收录集合")
	_du(CunDang.zhen_zhu_shu == 0, "E3 余额随进度清零")
	_du(CunDang.ji_tu_jian_shou_lu(&"qi_yu"), "E4 重收录可再领")
	_du(CunDang.zhen_zhu_shu == 8, "E5 再领按档位 +8")


func _ce_f_ji_shu_lian_dong() -> void:
	# F：珍珠计数联动 + 跨局读档不重发
	_du(ZhenZhu.du_shu() == CunDang.zhen_zhu_shu, "F1 珍珠计数与账本联动（唯一数据源）")
	_du(_ru_zhang.size() == 6, "F2 入账广播逐笔对账（B4+D1+E1=6）")
	CunDang.bao_cun()
	CunDang.zai_ru()  # 模拟跨局读档
	_du(CunDang.yi_ling_tu_jian_jiang.has(&"qi_yu"), "F3 读档后已领标记保留")
	_du(CunDang.zhen_zhu_shu == 8, "F4 读档余额不丢")
	var qian := CunDang.zhen_zhu_shu
	_du(not CunDang.ji_tu_jian_shou_lu(&"qi_yu"), "F5 读档后同鱼种不重发")
	_du(CunDang.zhen_zhu_shu == qian, "F6 不重发 0 入账")


func _ce_g_ui_wen_an() -> void:
	# G：图鉴鱼卡收录奖励角标——可领/已领状态 + 档位数额
	CunDang.yi_ling_tu_jian_jiang.clear()
	CunDang.yi_chi_yu_zhong.clear()
	var tu_jian := TU_JIAN_CHANG_JING.instantiate()
	add_child(tu_jian)
	tu_jian._qie_huan(&"yu")
	var biao_qian := _sou_biao_qian(tu_jian)
	var zhang_shu := {4: 2, 6: 6, 8: 2, 10: 2, 16: 2, 20: 1}  # 各档位张数（15 鱼种分布，批次 76 裁 1 + 批次 78 裁 6）
	_du(_shu_wen(biao_qian, "收录可领 +") == 15, "G1 未收录时 15 张卡全部显示可领（批次 78 裁减后 22→15）")
	for jiang in zhang_shu:
		_du(_shu_wen(biao_qian, "收录可领 +%d 珍珠" % jiang) == int(zhang_shu[jiang]),
				"G2 可领 + %d 珍珠 × %d 张" % [jiang, zhang_shu[jiang]])
	_du(_shu_wen(biao_qian, "收录奖励已领") == 0, "G3 未收录时无已领文案")
	# 已发奖 lan_yu（+4）与旧档已收录 zong_yu（+8）→ 转「已领」，其余仍可领
	CunDang.yi_ling_tu_jian_jiang.append(&"lan_yu")
	CunDang.yi_chi_yu_zhong.append(&"zong_yu")
	tu_jian._qie_huan(&"yu")
	biao_qian = _sou_biao_qian(tu_jian)
	_du(_shu_wen(biao_qian, "收录奖励已领 +4 珍珠") == 1, "G4 已发奖卡转已领（lan_yu +4）")
	_du(_shu_wen(biao_qian, "收录奖励已领 +8 珍珠") == 1, "G5 旧档已收录卡转已领（zong_yu +8）")
	_du(_shu_wen(biao_qian, "收录可领 +") == 13, "G6 其余 13 张仍显示可领（批次 78 裁减后 20→14→13）")
	tu_jian.queue_free()


func _ce_h_yuan_ma_jie_xian() -> void:
	# H：源码接线钉死——收录奖励只挂吃鱼收录入口一处（boss 击杀口不发收录奖，零冲突）+ 横幅 + UI 角标
	_du(_yuan_wen_han("res://scripts/cun_dang.gd", "ji_tu_jian_shou_lu(yu_zhong_id)"),
			"H1 吃鱼收录入口挂钩（ji_yu_zhong_tun_shi）")
	_du(_yuan_wen_han("res://scripts/main.gd", "CunDang.tu_jian_shou_lu_jiang_li.connect"),
			"H2 Main 横幅接线")
	_du(not _yuan_wen_han("res://scripts/main.gd", "ji_tu_jian_shou_lu(FEN_YU"),
			"H3 鲸鲨击杀口不发收录奖（收录只走吃鱼口一处）")
	_du(not _yuan_wen_han("res://scripts/wu_zei_zao_yu.gd", "ji_tu_jian_shou_lu"),
			"H4 大王乌贼击杀口不发收录奖")
	_du(not _yuan_wen_han("res://scripts/sheng_dan_diao_du.gd", "ji_tu_jian_shou_lu"),
			"H5 深渊利维坦击杀口不发收录奖")
	_du(not _yuan_wen_han("res://scripts/wu_jin_chao.gd", "ji_tu_jian_shou_lu"),
			"H6 无尽 boss 层不发收录奖")
	_du(_yuan_wen_han("res://scripts/tu_jian.gd", "收录可领"),
			"H7 图鉴 UI 收录奖励角标接线")


func _sou_biao_qian(gen: Node) -> Array[String]:
	# 递归收走全部 Label 文本（对齐 jing_ying_chao_test 的 UI 巡检口径）
	var chu: Array[String] = []
	var dui: Array[Node] = [gen]
	while not dui.is_empty():
		var jie: Node = dui.pop_back()
		if jie is Label:
			chu.append((jie as Label).text)
		for xiao in jie.get_children():
			dui.append(xiao)
	return chu


func _shu_wen(biao_qian: Array[String], zi: String) -> int:
	var shu := 0
	for wen in biao_qian:
		if wen.contains(zi):
			shu += 1
	return shu


func _yuan_wen_han(lu_jing: String, zi: String) -> bool:
	return FileAccess.get_file_as_string(lu_jing).contains(zi)
