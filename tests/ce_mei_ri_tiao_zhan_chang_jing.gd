extends Node2D
# 批次 46（2026-12-05）：每日挑战门禁测试（场景模式：真 Autoload + 静态类 MeiRiTiaoZhan）
# 覆盖：种子同日恒定/跨日变化、词缀确定性抽取、11 条词缀效果数值/行为断言、
# 倒计时归零触发结算、首通奖励/重复无奖励/最高分更新/落盘重读、挑战局与普通局隔离、
# 结算页挑战样式 UI、源码接线钉死。
# 注意：全程走临时存档路径（lu_jing / zhong_tu_lu_jing），不碰玩家真实进度。

const LIN_SHI_LU := "user://ce_mei_ri_tiao_zhan_cun_dang.json"
const LIN_SHI_ZHONG_TU := "user://ce_mei_ri_tiao_zhan_zhong_tu.json"

var _zong_shu := 0
var _hong_shu := 0


func _ready() -> void:
	print("=== 批次46 每日挑战 门禁测试（ce_mei_ri_tiao_zhan_chang_jing）===")
	CunDang.lu_jing = LIN_SHI_LU
	CunDang.zhong_tu_lu_jing = LIN_SHI_ZHONG_TU
	CunDang.zai_ru()  # 临时档不存在 → 全默认：真实存档零污染
	MeiRiTiaoZhan.fu_wei()
	await _du_ce_shi()
	_qing_wei_ba()
	print("Results: 总数=%d 失败=%d" % [_zong_shu, _hong_shu])
	if _hong_shu == 0:
		print("全绿：可以交付")
	else:
		print("有红项：需要修复")
	get_tree().quit(0 if _hong_shu == 0 else 1)


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	_zong_shu += 1
	if tiao_jian:
		print("  ✔ %s" % shuo_ming)
	else:
		_hong_shu += 1
		print("  ✘ %s" % shuo_ming)


func _qing_wei_ba() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LIN_SHI_LU))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LIN_SHI_ZHONG_TU))


# 测试注入：直接摆词缀（zhan_zhong 置真）；剩余时间给大数，防测试期间 _process 意外归零结算
func _zhuang_ci_zhui(id: StringName) -> void:
	MeiRiTiaoZhan.zhan_zhong = true
	MeiRiTiaoZhan.ci_zhui = [id]
	MeiRiTiaoZhan.sheng_yu_miao = 99999.0
	MeiRiTiaoZhan.jie_shu_yi_guan = false


func _yuan_wen_han(lu: String, jian: String) -> bool:
	var wen_jian := FileAccess.open(lu, FileAccess.READ)
	if wen_jian == null:
		return false
	var wen := wen_jian.get_as_text()
	wen_jian.close()
	return wen.contains(jian)


func _du_ce_shi() -> void:
	# ---------- A：种子与词缀确定性 ----------
	print("-- A 种子与词缀确定性 --")
	MeiRiTiaoZhan.ri_qi_fu_gai = "2026-12-05"
	_du(MeiRiTiaoZhan.ri_qi_wen_ben() == "2026-12-05", "日期注入生效（测试可模拟跨日）")
	var zi_a := MeiRiTiaoZhan.jin_ri_zhong_zi()
	_du(zi_a == MeiRiTiaoZhan.jin_ri_zhong_zi(), "同日种子恒定（2026-12-05 两次一致）")
	_du(zi_a > 0, "种子为正整数（%d）" % zi_a)
	_du(zi_a != MeiRiTiaoZhan.jin_ri_zhong_zi("2026-12-06"), "跨日种子必变")
	_du(zi_a != MeiRiTiaoZhan.jin_ri_zhong_zi("2027-12-05"), "跨年种子必变")
	_du(MeiRiTiaoZhan.jin_ri_zhong_zi("2026-12-06") == MeiRiTiaoZhan.jin_ri_zhong_zi("2026-12-06"),
			"另一日期自身也恒定")
	MeiRiTiaoZhan.ri_qi_fu_gai = ""
	_du(MeiRiTiaoZhan.ri_qi_wen_ben().length() == 10, "默认日期为 yyyy-MM-dd 格式")
	# 词缀池
	var zong_shu_liang := MeiRiTiaoZhan.CI_ZHUI_CHI.size()
	_du(zong_shu_liang >= 10, "词缀池 ≥10 条（现 %d 条）" % zong_shu_liang)
	var id_ji := {}
	for tiao in MeiRiTiaoZhan.CI_ZHUI_CHI:
		id_ji[tiao["id"]] = true
		_du(str(tiao["ming"]) != "" and str(tiao["shuo"]) != "",
				"词缀 %s 名称/描述齐全" % tiao["id"])
	_du(id_ji.size() == zong_shu_liang, "词缀 id 互不重复")
	# 批次59：词缀图标（B5 96px）——11 条词缀全量配图入库，缺失才回退纯文字行
	for tiao in MeiRiTiaoZhan.CI_ZHUI_CHI:
		var ci_lu := "res://assets/tubiao/ci_zhui/%s.png" % tiao["id"]
		_du(ResourceLoader.exists(ci_lu), "词缀 %s 图标已入库" % tiao["id"])
		var ci_tu: Texture2D = load(ci_lu) as Texture2D if ResourceLoader.exists(ci_lu) else null
		_du(ci_tu != null and ci_tu.get_width() == 128, "词缀 %s 图标可加载且 128px（%d）"
				% [tiao["id"], 0 if ci_tu == null else ci_tu.get_width()])
	_du(FileAccess.get_file_as_string("res://scripts/zhu_jie_mian.gd").contains("tubiao/ci_zhui/"),
			"每日挑战面板接词缀图标（缺图回退纯文字行）")
	# 确定性抽取
	var chou_a := MeiRiTiaoZhan.chou_ci_zhui(zi_a)
	_du(chou_a == MeiRiTiaoZhan.chou_ci_zhui(zi_a), "同种子恒抽同两条")
	_du(chou_a.size() == 2, "每次抽 2 条")
	_du(chou_a[0] != chou_a[1], "两条词缀不重复")
	_du(id_ji.has(chou_a[0]) and id_ji.has(chou_a[1]), "抽出的词缀都在池内")
	# 覆盖性：多种子能抽出不同组合
	var zu_he_ji := {}
	for i in 40:
		var dui := MeiRiTiaoZhan.chou_ci_zhui(zi_a + i * 7)
		zu_he_ji[str(dui[0]) + "|" + str(dui[1])] = true
	_du(zu_he_ji.size() >= 2, "不同种子抽出不同组合（覆盖 %d 种）" % zu_he_ji.size())

	# ---------- B：11 条词缀逐条数值/行为断言 ----------
	print("-- B 词缀效果逐条断言 --")
	MeiRiTiaoZhan.fu_wei()
	# B1 普通局隔离基线（全部取值函数回默认）
	_du(MeiRiTiaoZhan.mi_du_bei() == 1.0 and MeiRiTiaoZhan.yu_su_bei() == 1.0
			and MeiRiTiaoZhan.jing_yan_bei() == 1.0 and MeiRiTiaoZhan.zhen_zhu_diao_bei() == 1.0
			and MeiRiTiaoZhan.xue_liang_bei() == 1.0 and MeiRiTiaoZhan.wan_jia_su_bei() == 1.0
			and MeiRiTiaoZhan.kuang_chan_bei() == 1.0 and MeiRiTiaoZhan.shang_hai_bei() == 1.0
			and MeiRiTiaoZhan.hui_xue_bei() == 1.0 and MeiRiTiaoZhan.zei_jian_ge_bei() == 1.0,
			"普通局：全部词缀倍率恒默认 1.0")
	_du(not MeiRiTiaoZhan.chuan_ti_qian(), "普通局：船门槛不提前")
	_du(MeiRiTiaoZhan.sheng_yu_miao == 0.0, "普通局：无倒计时")
	_du(MeiRiTiaoZhan.jie_suan_ru_kou().is_empty(), "普通局：结算口返回空表（零影响）")
	# B2 鱼群涌潮：密度 ×1.5
	var qun := YuQun.new()
	qun.zuida_shuliang = 50
	qun.ya_li_xiu_zheng = 0
	_du(qun.dang_qian_shang_xian() == 50, "普通局同屏上限 50")
	_zhuang_ci_zhui(&"yu_qun_mi_du")
	_du(qun.dang_qian_shang_xian() == 75, "鱼群涌潮：同屏上限 ×1.5 → 75")
	MeiRiTiaoZhan.fu_wei()
	qun.free()
	# B3 湍流鱼汛：全体鱼游速 ×1.2（生成时一次写入）
	var yu1 := preload("res://scenes/YuNpc.tscn").instantiate()
	yu1.sudu = 100.0
	add_child(yu1)
	_du(is_equal_approx(yu1.sudu, 100.0), "普通局生成鱼速不变（100）")
	yu1.queue_free()
	_zhuang_ci_zhui(&"quan_yu_ji_su")
	var yu2 := preload("res://scenes/YuNpc.tscn").instantiate()
	yu2.sudu = 100.0
	add_child(yu2)
	_du(is_equal_approx(yu2.sudu, 120.0), "湍流鱼汛：生成鱼速 ×1.2 → 120")
	MeiRiTiaoZhan.fu_wei()
	yu2.queue_free()
	# B4 贪婪进化：经验 ×1.5（fen=2 避免触发升级）
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 0
	ZhangBen.zhen_zhu_jing_yan_bei = 1.0
	ZhangBen.jia_jing_yan(2)
	_du(ZhangBen.jing_yan == 2, "普通局经验 2 → 2")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 0
	_zhuang_ci_zhui(&"tan_lan_jin_hua")
	ZhangBen.jia_jing_yan(2)
	_du(ZhangBen.jing_yan == 3, "贪婪进化：经验 ×1.5 → 3")
	MeiRiTiaoZhan.fu_wei()
	# B5 脆弱之躯：血量上限 −30%
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 0
	_du(is_equal_approx(ZhangBen.ti_xing_shang_xian(), 1.0), "普通局 Lv.0 血上限 1.0")
	_zhuang_ci_zhui(&"cui_ruo_zhi_qu")
	_du(is_equal_approx(ZhangBen.ti_xing_shang_xian(), 0.7), "脆弱之躯：Lv.0 血上限 −30% → 0.7")
	ZhangBen.deng_ji = 8
	_du(is_equal_approx(ZhangBen.ti_xing_shang_xian(), 9.0 * 0.7),
			"脆弱之躯：Lv.8 血上限 9 → 6.3")
	MeiRiTiaoZhan.fu_wei()
	ZhangBen.deng_ji = 0
	# B6 慢食缓养：进食回血 ×0.5
	var hui_ji := ZhangBen.chi_yu_hui_ti_xing(5.0)
	_zhuang_ci_zhui(&"man_shi_huan_man")
	var hui_man := ZhangBen.chi_yu_hui_ti_xing(5.0)
	_du(is_equal_approx(hui_man, hui_ji * 0.5), "慢食缓养：吞鱼回血 ×0.5")
	MeiRiTiaoZhan.fu_wei()
	# B7 珍珠雨：掉率 ×2（行为级：同一种子下 2% 不掉、4% 掉）
	var zhen := get_node("/root/ZhenZhu")
	var zhao_dao := false
	for zhong in range(1, 500):
		MeiRiTiaoZhan.fu_wei()
		zhen.rng.seed = zhong
		CunDang.zhen_zhu_shu = 100
		var jiu: int = zhen.chi_yu_diao_luo(false, false)  # 基础 2%
		zhen.rng.seed = zhong
		_zhuang_ci_zhui(&"zhen_zhu_ru_yu")
		var xin: int = zhen.chi_yu_diao_luo(false, false)  # ×2 → 4%
		if jiu == 100 and xin == 101:
			zhao_dao = true
			break
	MeiRiTiaoZhan.fu_wei()
	_du(zhao_dao, "珍珠雨 ×2：找到同种子下 2%不掉、4%掉的种子（行为级）")
	_zhuang_ci_zhui(&"zhen_zhu_ru_yu")
	_du(is_equal_approx(zhen.diao_luo_jia_bei(), 2.0), "掉率倍率接口 = 2.0")
	MeiRiTiaoZhan.fu_wei()
	_du(is_equal_approx(zhen.diao_luo_jia_bei(), 1.0), "还原后掉率倍率回 1.0")
	# B8 矿脉丰收：矿产量 ×2
	var kuang_jiao: Node2D = load("res://scripts/zhen_zhu_kuang.gd").new()
	add_child(kuang_jiao)  # 入树避免 get_node_or_null 绝对路径 ERROR
	kuang_jiao.hai_qu_pian = -1
	kuang_jiao.qiang_zhi_diao_luo = 5.0
	_du(kuang_jiao.diao_luo_shu() == 5, "普通局矿产量 = 钩子值 5")
	_zhuang_ci_zhui(&"kuang_mai_feng_shou")
	_du(kuang_jiao.diao_luo_shu() == 10, "矿脉丰收：矿产量 ×2 → 10")
	MeiRiTiaoZhan.fu_wei()
	_du(kuang_jiao.diao_luo_shu() == 5, "还原后矿产量回 5")
	kuang_jiao.queue_free()
	# B9 机械提前：船门槛 −6
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 0
	ZhangBen.yi_chen_chuan = 0
	_du(not ZhangBen.chuan_zao_yu_ke_qi(), "普通局 Lv.0 不起船（门槛 6）")
	ZhangBen.deng_ji = 6
	_du(ZhangBen.chuan_zao_yu_ke_qi(), "普通局 Lv.6 起第一艘船")
	ZhangBen.deng_ji = 0
	_zhuang_ci_zhui(&"chuan_ying_lai_xi")
	_du(ZhangBen.chuan_zao_yu_ke_qi(), "机械提前：Lv.0 开局即在（门槛 6−6=0）")
	ZhangBen.deng_ji = 9
	ZhangBen.yi_chen_chuan = 1
	_du(ZhangBen.chuan_zao_yu_ke_qi(), "机械提前：第二艘门槛 12−6=6，Lv.9 达标")
	MeiRiTiaoZhan.fu_wei()
	_du(not ZhangBen.chuan_zao_yu_ke_qi(), "还原后门槛回 12：Lv.9 不达标")
	ZhangBen.yi_chen_chuan = 0
	# B10 乌贼窥海：遭遇判定间隔减半
	var zei_jiao: Node = load("res://scripts/wu_zei_zao_yu.gd").new()
	zei_jiao.rng.seed = 42
	var ji_ge: float = zei_jiao.sui_ji_jian_ge()
	zei_jiao.rng.seed = 42
	_zhuang_ci_zhui(&"zei_chao_pin_mi")
	var ji_ge_sheng: float = zei_jiao.sui_ji_jian_ge()
	_du(is_equal_approx(ji_ge_sheng, ji_ge * 0.5), "乌贼窥海：判定间隔减半（%0.1f → %0.1f 分）" % [ji_ge * 60.0, ji_ge_sheng * 60.0])
	MeiRiTiaoZhan.fu_wei()
	zei_jiao.free()
	# B11 疾速尾流：玩家移速倍率 1.3（_physics_process 接线由源码钉死断言兜底）
	_zhuang_ci_zhui(&"ji_su_wei_liu")
	_du(is_equal_approx(MeiRiTiaoZhan.wan_jia_su_bei(), 1.3), "疾速尾流：移速倍率 1.3")
	MeiRiTiaoZhan.fu_wei()
	# B12 软甲之躯：伤害 ×0.8
	var yu_jia: Node = load("res://scripts/yu.gd").new()
	var shang_ji: float = yu_jia._shang_hai_qiang_bei(&"ce_ce")
	_du(is_equal_approx(shang_ji, 1.0), "普通局伤害倍率 1.0")
	_zhuang_ci_zhui(&"ruan_jia_zhi_qu")
	_du(is_equal_approx(yu_jia._shang_hai_qiang_bei(&"ce_ce"), 0.8),
			"软甲之躯：伤害 ×0.8")
	MeiRiTiaoZhan.fu_wei()
	yu_jia.free()

	# ---------- F：种子进全局随机源（今日海况可复现） ----------
	print("-- F 种子进全局随机源 --")
	MeiRiTiaoZhan.ri_qi_fu_gai = "2026-12-05"
	MeiRiTiaoZhan.qi_dong()
	var su_a := randi_range(0, 1000000)
	MeiRiTiaoZhan.fu_wei()
	MeiRiTiaoZhan.qi_dong()
	var su_b := randi_range(0, 1000000)
	_du(su_a == su_b, "同日两次开局全局随机序列一致（今日海况复现）")
	MeiRiTiaoZhan.ri_qi_fu_gai = "2026-12-06"
	MeiRiTiaoZhan.qi_dong()
	var su_c := randi_range(0, 1000000)
	MeiRiTiaoZhan.fu_wei()
	MeiRiTiaoZhan.ri_qi_fu_gai = ""
	_du(su_c != su_a, "跨日开局全局随机序列不同")

	# ---------- C：挑战开启 / chong_zhi 自动复位（普通局隔离） ----------
	print("-- C 挑战开启与普通局隔离 --")
	CunDang.zhen_zhu_shu = 100
	CunDang.bao_cun()
	ZhangBen.chong_zhi()
	MeiRiTiaoZhan.qi_dong()
	_du(MeiRiTiaoZhan.zhan_zhong, "挑战开启")
	_du(MeiRiTiaoZhan.ci_zhui.size() == 2, "开局生效词缀 2 条")
	_du(MeiRiTiaoZhan.ci_zhui == MeiRiTiaoZhan.chou_ci_zhui(MeiRiTiaoZhan.zhong_zi),
			"生效词缀 = 今日种子确定性抽取")
	_du(MeiRiTiaoZhan.sheng_yu_miao == 180.0, "倒计时 180 秒")
	_du(MeiRiTiaoZhan.ri_qi == MeiRiTiaoZhan.ri_qi_wen_ben(), "挑战日期 = 本地日期")
	_du(MeiRiTiaoZhan.ben_ju_zhen_zhu_qi == 100, "开局珍珠余额快照 = 100")
	ZhangBen.chong_zhi()
	_du(not MeiRiTiaoZhan.zhan_zhong, "chong_zhi 自动复位：普通开局无词缀无倒计时（隔离）")
	_du(MeiRiTiaoZhan.ci_zhui.is_empty() and MeiRiTiaoZhan.sheng_yu_miao == 0.0,
			"复位后词缀清空、倒计时归零")

	# ---------- D：倒计时随局内时钟走 + 归零触发结算 ----------
	print("-- D 倒计时与结算触发 --")
	CunDang.zhen_zhu_shu = 100
	CunDang.bao_cun()
	ZhangBen.chong_zhi()
	MeiRiTiaoZhan.qi_dong()  # 快照珍珠 100
	_du(ZhangBen.kai_ju_xing_tai(CunDang.dang_qian_xing_tai()), "挑战局装配形态成功")
	_du(ZhangBen.sheng_cun_zhong, "开局存活（局内时钟可走）")
	MeiRiTiaoZhan.sheng_yu_miao = 10.0
	ZhangBen.zou_ju_shi_jian(0.4)
	_du(is_equal_approx(MeiRiTiaoZhan.sheng_yu_miao, 9.6), "倒计时随局内时钟递减（10 → 9.6）")
	_du(ZhangBen.jie_ju == ZhangBen.JieJu.WEI_DING, "未归零不结算")
	MeiRiTiaoZhan.sheng_yu_miao = 0.5
	# 结算前的本局战绩：击杀 10 吞噬 5（珍珠在结算前补成 快照+10）
	ZhangBen.ben_ju_ji_sha_shu = 10
	ZhangBen.ben_ju_tun_chi_shu = 5
	CunDang.zhen_zhu_shu = MeiRiTiaoZhan.ben_ju_zhen_zhu_qi + 10
	CunDang.last_ri_qi = ""
	ZhangBen.zou_ju_shi_jian(1.0)
	_du(ZhangBen.jie_ju == ZhangBen.JieJu.SHI_BAI, "倒计时归零 → 按「时间耗尽」结局结算")
	_du(MeiRiTiaoZhan.jie_shu_yi_guan, "归零结算只触发一次（防重复标记）")
	_du(not ZhangBen.sheng_cun_zhong, "结算后局内时钟停表")
	_du(MeiRiTiaoZhan.sheng_yu_miao == 0.0, "倒计时归零")
	ZhangBen.zou_ju_shi_jian(5.0)
	_du(ZhangBen.jie_ju == ZhangBen.JieJu.SHI_BAI, "再次走表不会二次改写结局")

	# ---------- E：首通奖励 / 重复无奖励 / 最高分 / 落盘重读 / 阶梯 ----------
	print("-- E 奖励阶梯与首通口径 --")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(0) == 0, "阶梯：0 分无奖励")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(39) == 0, "阶梯：39 分无奖励")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(40) == 5, "阶梯：40 分基础 +5")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(89) == 5, "阶梯：89 分基础 +5")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(90) == 10, "阶梯：90 分良好 +10")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(159) == 10, "阶梯：159 分良好 +10")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(160) == 15, "阶梯：160 分优秀 +15")
	_du(MeiRiTiaoZhan.jiang_li_deng_ji(999) == 15, "阶梯：999 分优秀 +15")
	var jin_ri := MeiRiTiaoZhan.ri_qi
	var qian := CunDang.zhen_zhu_shu
	var xin_xi := MeiRiTiaoZhan.jie_suan_ru_kou()
	_du(int(xin_xi["fen"]) == 50, "成绩 = 击杀10×3 ＋ 吞噬5×2 ＋ 本局珍珠10 = 50")
	_du(int(xin_xi["jiang"]) == 5 and bool(xin_xi["shou_tong"]),
			"每日首通：基础档发 +5")
	_du(CunDang.last_ri_qi == jin_ri, "领奖后 last_ri_qi = 今日（已领标记）")
	_du(CunDang.zhen_zhu_shu == qian + 5, "珍珠入账 +5（%d → %d）" % [qian, qian + 5])
	_du(int(CunDang.mei_ri_zui_gao_fen.get(jin_ri, 0)) == 50, "最高分按日期记录 50")
	_du(not MeiRiTiaoZhan.zhan_zhong, "结算消费后挑战状态清空")
	_du(not xin_xi.is_empty() and xin_xi["ci_zhui"].size() == 2, "结算信息带词缀两条（可显示）")
	# 落盘重读
	CunDang.zhen_zhu_shu = 0
	CunDang.mei_ri_zui_gao_fen.clear()
	CunDang.last_ri_qi = ""
	CunDang.zai_ru()
	_du(int(CunDang.mei_ri_zui_gao_fen.get(jin_ri, 0)) == 50, "最高分落盘重读保持")
	_du(CunDang.last_ri_qi == jin_ri, "领奖日期落盘重读保持")
	# 重复挑战：同日再战发高分 → 只刷最高分不发奖
	CunDang.zhen_zhu_shu = 110
	CunDang.bao_cun()
	ZhangBen.chong_zhi()
	MeiRiTiaoZhan.qi_dong()  # 快照 110
	ZhangBen.kai_ju_xing_tai(CunDang.dang_qian_xing_tai())
	ZhangBen.ben_ju_ji_sha_shu = 30
	ZhangBen.ben_ju_tun_chi_shu = 0
	CunDang.zhen_zhu_shu = MeiRiTiaoZhan.ben_ju_zhen_zhu_qi  # 本局珍珠 0
	var xin_xi_2 := MeiRiTiaoZhan.jie_suan_ru_kou()
	_du(int(xin_xi_2["fen"]) == 90, "重复挑战成绩 = 击杀30×3 = 90（良好档）")
	_du(int(xin_xi_2["jiang"]) == 0 and not bool(xin_xi_2["shou_tong"]),
			"当日重复挑战无奖励")
	_du(CunDang.zhen_zhu_shu == 110, "重复挑战珍珠余额不动（110）")
	_du(int(CunDang.mei_ri_zui_gao_fen.get(jin_ri, 0)) == 90, "最高分刷新 50 → 90")
	# 低分首战：不给奖也不标记（今天仍可再战拿首通）
	CunDang.last_ri_qi = ""
	CunDang.zhen_zhu_shu = 110
	CunDang.bao_cun()
	ZhangBen.chong_zhi()
	MeiRiTiaoZhan.qi_dong()
	ZhangBen.kai_ju_xing_tai(CunDang.dang_qian_xing_tai())
	ZhangBen.ben_ju_ji_sha_shu = 5
	ZhangBen.ben_ju_tun_chi_shu = 0
	CunDang.zhen_zhu_shu = MeiRiTiaoZhan.ben_ju_zhen_zhu_qi
	var xin_xi_3 := MeiRiTiaoZhan.jie_suan_ru_kou()
	_du(int(xin_xi_3["jiang"]) == 0, "未达基础分（15 < 40）无奖励")
	_du(CunDang.last_ri_qi == "", "低分不标记 last_ri_qi（今天仍可再战拿首通）")
	_du(int(CunDang.mei_ri_zui_gao_fen.get(jin_ri, 0)) == 90, "低分不刷掉历史最高 90")

	# ---------- G：结算页挑战样式 UI ----------
	print("-- G 结算页挑战模式对接 --")
	CunDang.last_ri_qi = ""
	CunDang.zhen_zhu_shu = 110
	CunDang.bao_cun()
	ZhangBen.chong_zhi()
	MeiRiTiaoZhan.qi_dong()
	ZhangBen.kai_ju_xing_tai(CunDang.dang_qian_xing_tai())
	ZhangBen.ben_ju_ji_sha_shu = 20
	ZhangBen.ben_ju_tun_chi_shu = 10
	CunDang.zhen_zhu_shu = MeiRiTiaoZhan.ben_ju_zhen_zhu_qi + 20  # 成绩 = 60+20+20 = 100（良好）
	var qian_ui := CunDang.zhen_zhu_shu
	var jie_suan_chang: Node = load("res://scenes/JieSuan.tscn").instantiate()
	add_child(jie_suan_chang)
	_du(str(jie_suan_chang.get_node("BiaoTi").text) == "每日挑战结算",
			"结算页标题换挑战样式")
	_du(str(jie_suan_chang.get_node("JinDuGou").text).contains("④ 每日挑战"),
			"结算页含「④ 每日挑战」成绩区块")
	_du(str(jie_suan_chang.get_node("JinDuGou").text).contains("+10（每日首通）"),
			"结算页显示珍珠奖励 +10（每日首通）")
	_du(CunDang.zhen_zhu_shu == qian_ui + 10, "结算页消费口实际发奖 +10")
	_du(not MeiRiTiaoZhan.zhan_zhong, "结算页消费后挑战状态清空")
	_du(MeiRiTiaoZhan.zui_hou_shi_tiao_zhan, "结算页保留挑战标记（「再来一次」可重开挑战局）")
	jie_suan_chang.queue_free()

	# ---------- H：源码接线钉死 ----------
	print("-- H 源码接线钉死 --")
	_du(_yuan_wen_han("res://scripts/zhang_ben.gd", "MeiRiTiaoZhan.xue_liang_bei()"),
			"zhang_ben：血量上限接词缀倍率")
	_du(_yuan_wen_han("res://scripts/zhang_ben.gd", "MeiRiTiaoZhan.jing_yan_bei()"),
			"zhang_ben：经验接词缀倍率")
	_du(_yuan_wen_han("res://scripts/zhang_ben.gd", "MeiRiTiaoZhan.hui_xue_bei()"),
			"zhang_ben：进食回血接词缀倍率")
	_du(_yuan_wen_han("res://scripts/zhang_ben.gd", "MeiRiTiaoZhan.chuan_ti_qian()"),
			"zhang_ben：船门槛接「机械提前」")
	_du(_yuan_wen_han("res://scripts/zhang_ben.gd", "MeiRiTiaoZhan.geng_xin_dao_ji_shi(delta)"),
			"zhang_ben：倒计时走局内时钟 zou_ju_shi_jian")
	_du(_yuan_wen_han("res://scripts/zhang_ben.gd", "MeiRiTiaoZhan.fu_wei()"),
			"zhang_ben：chong_zhi 自动复位挑战（普通局隔离）")
	_du(_yuan_wen_han("res://scripts/yu.gd", "MeiRiTiaoZhan.wan_jia_su_bei()"),
			"yu：玩家移速接「疾速尾流」")
	_du(_yuan_wen_han("res://scripts/yu_qiang_hua_ku.gd", "MeiRiTiaoZhan.shang_hai_bei()"),
			"yu：伤害接「软甲之躯」（批次85 实现搬 yu_qiang_hua_ku.gd）")
	_du(_yuan_wen_han("res://scripts/yu_npc.gd", "MeiRiTiaoZhan.yu_su_bei()"),
			"yu_npc：鱼速接「湍流鱼汛」")
	_du(_yuan_wen_han("res://scripts/yu_qun.gd", "MeiRiTiaoZhan.mi_du_bei()"),
			"yu_qun：密度接「鱼群涌潮」")
	_du(_yuan_wen_han("res://scripts/zhen_zhu.gd", "MeiRiTiaoZhan.zhen_zhu_diao_bei()"),
			"zhen_zhu：珍珠掉率接「珍珠雨」")
	_du(_yuan_wen_han("res://scripts/zhen_zhu_kuang.gd", "MeiRiTiaoZhan.kuang_chan_bei()"),
			"zhen_zhu_kuang：矿产量接「矿脉丰收」")
	_du(_yuan_wen_han("res://scripts/wu_zei_zao_yu.gd", "MeiRiTiaoZhan.zei_jian_ge_bei()"),
			"wu_zei_zao_yu：遭遇间隔接「乌贼窥海」")
	_du(_yuan_wen_han("res://scripts/main.gd", "MeiRiTiaoZhan.zhan_zhong"),
			"main：HUD 倒计时 + 开局词缀横幅/船提前接入")
	_du(_yuan_wen_han("res://scripts/main.gd", "_on_sheng_ji_zao_yu(0)"),
			"main：开局补一次船遭遇检测（Lv.6 船开局在场）")
	_du(_yuan_wen_han("res://scripts/jie_suan.gd", "MeiRiTiaoZhan.jie_suan_ru_kou()"),
			"jie_suan：结算页消费口接入")
	_du(_yuan_wen_han("res://scripts/zhu_jie_mian.gd", "MeiRiTiaoZhan.qi_dong()"),
			"zhu_jie_mian：主菜单挑战局入口接入")
	_du(_yuan_wen_han("res://scripts/cun_dang.gd", "mei_ri_zui_gao_fen"),
			"cun_dang：每日最高分入存档")
	_du(_yuan_wen_han("res://scripts/cun_dang.gd", "last_ri_qi"),
			"cun_dang：领奖日期入存档")
	MeiRiTiaoZhan.fu_wei()
