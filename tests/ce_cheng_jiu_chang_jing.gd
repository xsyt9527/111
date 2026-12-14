extends Node2D
# 批次 44（2026-12-05）成就与图鉴长线闭环验收场景（门禁 [37/37]）。
# A 奖励表齐全：CHENG_JIU_ZHEN_ZHU 覆盖 XING_TAI_ZU 全部形态 + 四条新成就（数值>0、名字齐全）；
#   HAI_QU_YU_ZU 九区每区 ≥1、共 11 条（批次 76 裁掉幽光晶蝶鱼后 12→11），与图鉴 YU_KA 的「区域」标注、资源 qu_yu 三方一致。
# B 成就发放与防重发：首发珍珠入账 +N、二次触发 0 入账、0 值拒绝；跨局读档后不重发。
# C 新成就可达成：累计吞噬 500 / 单局连击 50 / 开矿 10（真实 kai_cai 路径）/ 九区通吃，
#   各自触发珍珠奖励且重复不重发。
# D 海区集齐判定：差 1 条不发；吃满发放（信号 + yi_ling_hai_qu）；跨局 ∪ 本局合并口径；
#   存档保持（读档后集合还原、重复检查不重发）。
# E 加成真实生效：集齐区矿产量 +1（钩子 5→6、随机分支每掷 +1：min 3→4）；物管布点写海区键；
#   专属鱼抽中权重 ×3（纯函数断言 + 固定种子 4000 抽统计占比至少翻倍）。
# F 源码接线钉死：yu/lian_ji/zhen_zhu_kuang/qu_yu_wu_guan/yu_qun/main 六处接入点 + 存档键。
# 存档走临时路径；随机种子锁死。

const CUN_JIAO_BEN := preload("res://scripts/cun_dang.gd")
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")
const KUANG_JIAO_BEN := preload("res://scripts/zhen_zhu_kuang.gd")
const GUAN_JIAO_BEN := preload("res://scripts/qu_yu_wu_guan.gd")
const YU_QUN_JIAO_BEN := preload("res://scripts/yu_qun.gd")
const ZHU_CHANG_JIAO_BEN := preload("res://scripts/main.gd")

const LIN_SHI_DANG := "user://ce_cheng_jiu_cun_dang.json"

# 四条新成就（id -> 珍珠数），与 cun_dang.gd CHENG_JIU_ZHEN_ZHU 对齐
const XIN_CHENG_JIU_ZU := {
	&"tun_chi_500": 20, &"lian_ji_50": 15, &"jiu_qu_da_wei": 18, &"kai_kuang_10": 12,
}

var cuo_wu_shu := 0
var ce_shu := 0
var cheng_jiu_xin_hao_shu := 0
var hai_qu_xin_hao_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		push_error("断言失败：%s" % shuo_ming)


func _jie_shu() -> void:
	if cuo_wu_shu == 0:
		print("CE_CHENG_JIU OK=1（共 %d 断言，失败 0）" % ce_shu)
	else:
		print("CE_CHENG_JIU OK=0（共 %d 断言，失败 %d）" % [ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（成就珍珠奖励+图鉴集齐海区）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(1 if cuo_wu_shu > 0 else 0)


func _ready() -> void:
	CunDang.lu_jing = LIN_SHI_DANG
	CunDang.zai_ru()
	# 开局清干净成就相关状态（防其他测试的档残留干扰本场景）
	CunDang.yi_ling_cheng_jiu.clear()
	CunDang.yi_ling_hai_qu.clear()
	CunDang.lei_ji_tun_chi_shu = 0
	CunDang.lei_ji_kai_kuang_shu = 0
	CunDang.yi_chi_yu_zhong.clear()
	CunDang.zhen_zhu_shu = 0
	ZhangBen.chong_zhi()
	CunDang.cheng_jiu_da_cheng.connect(func(_ming, _jiang): cheng_jiu_xin_hao_shu += 1)
	CunDang.hai_qu_ji_qi_da_cheng.connect(func(_pian, _jia): hai_qu_xin_hao_shu += 1)
	_ce_biao_qi_quan()
	_ce_fang_fa_yu_chong_fa()
	_ce_xin_cheng_jiu_ke_da_cheng()
	_ce_hai_qu_ji_qi_pan_ding()
	_ce_jia_cheng_sheng_xiao()
	_ce_yuan_ma_jie_xian()
	_jie_shu()


# —— A 奖励表齐全 ——

func _ce_biao_qi_quan() -> void:
	var cun := CUN_JIAO_BEN.new()
	for xt in cun.XING_TAI_ZU:
		_du(CunDang.CHENG_JIU_ZHEN_ZHU.has(xt.bian_hao) and int(CunDang.CHENG_JIU_ZHEN_ZHU[xt.bian_hao]) > 0,
				"形态成就 %s 在珍珠奖励表中有条目且数值>0" % xt.bian_hao)
	for id in XIN_CHENG_JIU_ZU:
		_du(int(CunDang.CHENG_JIU_ZHEN_ZHU.get(id, 0)) == int(XIN_CHENG_JIU_ZU[id]),
				"新成就 %s 珍珠奖励与表一致" % id)
		_du(CunDang.CHENG_JIU_MING.has(id) and String(CunDang.CHENG_JIU_MING[id]).length() > 0,
				"新成就 %s 有显示名" % id)
	# 批次59：成就徽标（B7 96px）——7 形态徽标 + 6 长线徽标共 13 张入库（凹凸蜗牛鱼/鲸鲨沿用现有立绘）
	var hui_qi_ji: Array = [&"lan_yu", &"cheng_yu", &"lv_yu", &"zong_yu", &"qi_yu", &"jian_yu", &"ye_deng_long_yu"]
	var hui_chang_ji: Array = [&"tun_chi_500", &"lian_ji_50", &"jiu_qu_da_wei", &"kai_kuang_10", &"tu_yuan_zhe", &"lie_sha_jing_ying"]
	for hui_id in hui_qi_ji + hui_chang_ji:
		var hui_lu := "res://assets/tubiao/cheng_jiu/%s.png" % hui_id
		_du(ResourceLoader.exists(hui_lu), "成就徽标 %s 已入库" % hui_id)
		var hui_tu: Texture2D = load(hui_lu) as Texture2D if ResourceLoader.exists(hui_lu) else null
		_du(hui_tu != null and hui_tu.get_width() == 128, "成就徽标 %s 可加载且 128px" % hui_id)
	_du(not ResourceLoader.exists("res://assets/tubiao/cheng_jiu/ao_tu_wo_niu_yu.png")
			and not ResourceLoader.exists("res://assets/tubiao/cheng_jiu/fen_yu.png"),
			"凹凸蜗牛鱼/鲸鲨首领不出新标（沿用现有立绘）")
	_du(FileAccess.get_file_as_string("res://scripts/cheng_jiu.gd").contains("cheng_jiu/%s.png"),
			"成就页接徽标位（形态卡覆盖 + 长线卡加徽标，缺图回退）")
	# HAI_QU_YU_ZU：有鱼区覆盖、总量 5（批次 78 裁减后）、三方一致（表 vs 图鉴标注 vs 资源 qu_yu）
	var zong := 0
	for pian in range(9):
		var ming_dan: Array = CunDang.HAI_QU_YU_ZU.get(pian, [])
		if CunDang.HAI_QU_YU_ZU.has(pian):
			_du(ming_dan.size() >= 1, "海区 %d 在专属鱼表中至少 1 条" % pian)
		else:
			_du([0, 2, 3, 5, 6].has(pian), "海区 %d 为批次 78 无鱼区（出表口径一致）" % pian)
		zong += ming_dan.size()
	_du(zong == 5, "专属鱼表共 5 条（批次 78 裁减后，实际 %d）" % zong)
	for pian in CunDang.HAI_QU_YU_ZU:
		for id in CunDang.HAI_QU_YU_ZU[pian]:
			var tu_zhao_dao := false
			for ka in TU_JIAN_JIAO_BEN.YU_KA:
				if ka.id == id:
					tu_zhao_dao = true
					_du(int(ka.qu) == int(pian), "图鉴卡 %s 区域标注=海区 %d" % [id, pian])
			_du(tu_zhao_dao, "图鉴 YU_KA 注册过区域鱼 %s" % id)
			var zi_yuan := load("res://data/yuzhong/%s.tres" % id)
			_du(zi_yuan != null and int(zi_yuan.qu_yu) == int(pian), "资源 %s qu_yu=海区 %d" % [id, pian])
	cun.free()


# —— B 成就发放与防重发 ——

func _ce_fang_fa_yu_chong_fa() -> void:
	CunDang.zhen_zhu_shu = 0
	_du(CunDang.ling_cheng_jiu_jiang(&"kai_kuang_10", int(CunDang.CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"])),
			"成就首发返回 true")
	_du(CunDang.zhen_zhu_shu == int(CunDang.CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"]),
			"首发珍珠入账 +12（余额 %d）" % CunDang.zhen_zhu_shu)
	_du(cheng_jiu_xin_hao_shu == 1, "首发广播成就达成信号 1 次")
	# 二次触发：0 入账
	_du(not CunDang.ling_cheng_jiu_jiang(&"kai_kuang_10", int(CunDang.CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"])),
			"同一成就二次触发返回 false")
	_du(CunDang.zhen_zhu_shu == int(CunDang.CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"]),
			"二次触发 0 入账（余额不变）")
	_du(cheng_jiu_xin_hao_shu == 1, "二次触发不广播")
	# 0 值奖励拒绝
	_du(not CunDang.ling_cheng_jiu_jiang(&"jiu_qu_da_wei", 0), "0 值奖励拒绝发放")
	# 跨局：写档 → 读档 → 不重发
	CunDang.bao_cun()
	CunDang.zai_ru()
	_du(CunDang.yi_ling_cheng_jiu.has(&"kai_kuang_10"), "跨局读档：已领成就集合还原")
	_du(not CunDang.ling_cheng_jiu_jiang(&"kai_kuang_10", int(CunDang.CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"])),
			"跨局读档后同一成就不重发")
	_du(CunDang.zhen_zhu_shu == int(CunDang.CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"]),
			"跨局读档后 0 入账")


# —— C 新成就可达成 ——

func _ce_xin_cheng_jiu_ke_da_cheng() -> void:
	# C1 累计吞噬 500（真实路径 ji_yu_zhong_tun_shi，喂非区域鱼不触发海区集齐）
	CunDang.lei_ji_tun_chi_shu = 0
	# 批次 66：先把 lan_yu 的首次收录奖励领掉（入账发生在 qian 之前），本组只对账吞噬成就珍珠
	CunDang.ji_tu_jian_shou_lu(&"lan_yu")
	var qian := CunDang.zhen_zhu_shu
	var xin_hao_qian := cheng_jiu_xin_hao_shu
	for _i in CunDang.TUN_CHI_MU_BIAO:
		CunDang.ji_yu_zhong_tun_shi(&"lan_yu")
	_du(CunDang.yi_ling_cheng_jiu.has(&"tun_chi_500"), "吃满 500 条鱼成就已发")
	_du(CunDang.zhen_zhu_shu == qian + int(XIN_CHENG_JIU_ZU[&"tun_chi_500"]),
			"吞噬成就珍珠 +20（余额 %d）" % CunDang.zhen_zhu_shu)
	_du(cheng_jiu_xin_hao_shu == xin_hao_qian + 1, "吞噬成就只广播一次")
	# C2 单局连击 50
	qian = CunDang.zhen_zhu_shu
	_du(not CunDang.jian_cha_lian_ji_cheng_jiu(CunDang.LIAN_JI_MU_BIAO - 1),
			"连击 %d 不达成" % (CunDang.LIAN_JI_MU_BIAO - 1))
	_du(CunDang.jian_cha_lian_ji_cheng_jiu(CunDang.LIAN_JI_MU_BIAO), "单局连击 50 达成")
	_du(CunDang.zhen_zhu_shu == qian + int(XIN_CHENG_JIU_ZU[&"lian_ji_50"]), "连击成就珍珠 +15")
	_du(not CunDang.jian_cha_lian_ji_cheng_jiu(CunDang.LIAN_JI_MU_BIAO + 5), "连击成就不重发")
	# C3 开采 10 个珍珠矿（真实 kai_cai 路径；先把 B 组样例发的成就撤回重测「可达成」）
	CunDang.yi_ling_cheng_jiu.erase(&"kai_kuang_10")
	CunDang.lei_ji_kai_kuang_shu = 0
	var kuang: Node2D = KUANG_JIAO_BEN.new()
	kuang.qiang_zhi_diao_luo = 0.0  # 掉 0 颗：净入账只剩成就奖励，断言干净
	add_child(kuang)
	qian = CunDang.zhen_zhu_shu
	for _i in CunDang.KAI_KUANG_MU_BIAO:
		kuang.kai_cai()
	_du(CunDang.lei_ji_kai_kuang_shu == CunDang.KAI_KUANG_MU_BIAO,
			"开矿计数累计到 %d" % CunDang.lei_ji_kai_kuang_shu)
	_du(CunDang.yi_ling_cheng_jiu.has(&"kai_kuang_10"), "开采 10 个珍珠矿成就已发")
	_du(CunDang.zhen_zhu_shu == qian + int(XIN_CHENG_JIU_ZU[&"kai_kuang_10"]), "开矿成就珍珠 +12")
	kuang.queue_free()
	# C4 九区通吃（真实路径喂剩余 3 条区域鱼；区 4 两条在 D 组先喂，见 _ce_hai_qu_ji_qi_pan_ding）


# —— D 海区集齐判定 ——

func _ce_hai_qu_ji_qi_pan_ding() -> void:
	CunDang.yi_ling_hai_qu.clear()
	ZhangBen.ben_ju_tun_chi_yu_zhong.clear()
	# 差 1 条不发：区 4 两条专属（批次 78 裁减后唯一双条区），只喂第 1 条（本局档口径）
	ZhangBen.ben_ju_tun_chi_yu_zhong.append(&"re_quan_pen_kou_yu")
	var xin: Array[int] = CunDang.jian_cha_hai_qu_ji_qi()
	_du(xin.is_empty(), "海区 4 差 1 条不发放（返回空）")
	_du(not CunDang.yi_ling_hai_qu.has(4), "海区 4 未进已领集合")
	# 吃满发放：第 2 条喂跨局档（跨局 ∪ 本局合并口径）
	CunDang.yi_chi_yu_zhong.append(&"he_xin_xun_you_yu")
	var xin_hao_qian := hai_qu_xin_hao_shu
	xin = CunDang.jian_cha_hai_qu_ji_qi()
	_du(xin.size() == 1 and int(xin[0]) == 4, "海区 4 吃满发放（新集齐列表=[4]）")
	_du(CunDang.yi_ling_hai_qu.has(4), "海区 4 进已领集合")
	_du(hai_qu_xin_hao_shu == xin_hao_qian + 1, "海区集齐广播信号 1 次")
	# 重复检查不重发
	xin = CunDang.jian_cha_hai_qu_ji_qi()
	_du(xin.is_empty(), "重复检查海区 4 不重发")
	# 剩余 3 条区域鱼喂满 → 全海区发放 + 九区通吃成就
	# （真实链路：yu.gd _chi_diao 先 ZhangBen.ji_tun_chi 记本局档，再调 ji_yu_zhong_tun_shi——
	#   测试按同顺序模拟：先记本局档再通知）
	var cheng_jiu_qian := cheng_jiu_xin_hao_shu
	for pian in CunDang.HAI_QU_YU_ZU:
		for id in CunDang.HAI_QU_YU_ZU[pian]:
			if id != &"re_quan_pen_kou_yu" and id != &"he_xin_xun_you_yu":
				ZhangBen.ben_ju_tun_chi_yu_zhong.append(id)
				CunDang.ji_yu_zhong_tun_shi(id)
	_du(CunDang.yi_ling_hai_qu.size() == 4, "全部有鱼海区集齐发放（已领 %d 区）" % CunDang.yi_ling_hai_qu.size())
	_du(hai_qu_xin_hao_shu == xin_hao_qian + 4, "海区集齐信号累计 4 次（%d）" % hai_qu_xin_hao_shu)
	_du(CunDang.yi_ling_cheng_jiu.has(&"jiu_qu_da_wei"), "九区通吃成就已发")
	_du(cheng_jiu_xin_hao_shu == cheng_jiu_qian + 1, "九区通吃只广播一次")
	# 跨局存档保持：写档 → 读档 → 集合还原 + 重复不重发
	CunDang.bao_cun()
	CunDang.zai_ru()
	_du(CunDang.yi_ling_hai_qu.size() == 4, "跨局读档：已领海区集合保持 4 区")
	_du(CunDang.jian_cha_hai_qu_ji_qi().is_empty(), "跨局读档后重复检查不重发")
	_du(not CunDang.ling_cheng_jiu_jiang(&"jiu_qu_da_wei", int(XIN_CHENG_JIU_ZU[&"jiu_qu_da_wei"])),
			"跨局读档后九区通吃不重发")


# —— E 加成真实生效 ——

func _ce_jia_cheng_sheng_xiao() -> void:
	# E1 矿产量 +1（钩子直取：未集齐 5 → 集齐 6）
	CunDang.yi_ling_hai_qu.clear()
	var kuang: Node2D = KUANG_JIAO_BEN.new()
	kuang.hai_qu_pian = 6
	kuang.qiang_zhi_diao_luo = 5.0
	add_child(kuang)
	_du(kuang.diao_luo_shu() == 5, "未集齐海区矿产量维持钩子值 5")
	CunDang.yi_ling_hai_qu.append(6)
	_du(kuang.diao_luo_shu() == 6, "集齐海区矿产量 +1（钩子 5→6）")
	# E2 随机分支：同种子下集齐后每掷 = 原掷 +1（min 3→4，全落 4~9）
	kuang.qiang_zhi_diao_luo = -1.0
	CunDang.yi_ling_hai_qu.clear()
	seed(20261245)
	var qian_zu: Array[int] = []
	for _i in 200:
		qian_zu.append(kuang.diao_luo_shu())
	CunDang.yi_ling_hai_qu.append(6)
	seed(20261245)
	var hou_zu: Array[int] = []
	for _i in 200:
		hou_zu.append(kuang.diao_luo_shu())
	var qian_zui_xiao: int = int(qian_zu.min())
	var hou_zui_xiao: int = int(hou_zu.min())
	_du(qian_zui_xiao >= int(KUANG_JIAO_BEN.DI_XIAN) and qian_zu.max() <= int(KUANG_JIAO_BEN.SHANG_XIAN),
			"未集齐矿产量在 %d~%d" % [KUANG_JIAO_BEN.DI_XIAN, KUANG_JIAO_BEN.SHANG_XIAN])
	_du(hou_zui_xiao == qian_zui_xiao + 1, "集齐后随机掉落每掷 +1（min %d→%d）" % [qian_zui_xiao, hou_zui_xiao])
	_du(hou_zu.max() == qian_zu.max() + 1, "集齐后掉落上限同步 +1（max %d→%d）" % [qian_zu.max(), hou_zu.max()])
	for shu in hou_zu:
		if shu < int(KUANG_JIAO_BEN.DI_XIAN) + 1:
			_du(false, "集齐后掉落 %d 低于加成下限" % shu)
			break
	kuang.queue_free()
	# E3 物管布点写海区键
	CunDang.yi_ling_hai_qu.clear()
	var guan: Node2D = GUAN_JIAO_BEN.new()
	add_child(guan)
	seed(20261246)
	guan.bu_shu()
	_du(guan.kuang_men.size() >= 1, "物管铺出矿点（%d 个）" % guan.kuang_men.size())
	for kuang_dian in guan.kuang_men:
		var pian: int = guan._hai_qu_pian(kuang_dian.position)
		_du(int(kuang_dian.hai_qu_pian) == pian and pian >= 0 and pian <= 8,
				"矿点 hai_qu_pian=%d 与落点海区一致" % kuang_dian.hai_qu_pian)
	guan.queue_free()
	# E4 专属鱼抽中权重纯函数断言
	seed(20261247)
	var qun: Node2D = _jia_yu_qun()
	var wei_zhong: Resource = load("res://data/yuzhong/wei_guang_qun_yu.tres")
	var lan_zhong: Resource = load("res://data/yuzhong/lan_yu.tres")
	CunDang.yi_ling_hai_qu.clear()
	_du(is_equal_approx(qun._qu_yu_shua_yu_bei(wei_zhong, 1), 1.0), "未集齐：专属鱼权重倍率 1.0")
	CunDang.yi_ling_hai_qu.append(1)
	_du(is_equal_approx(qun._qu_yu_shua_yu_bei(wei_zhong, 1), float(CunDang.HAI_QU_SHUA_YU_BEI)),
			"集齐海区 1：本区专属权重 ×%.1f" % CunDang.HAI_QU_SHUA_YU_BEI)
	_du(is_equal_approx(qun._qu_yu_shua_yu_bei(wei_zhong, 2), 1.0), "非本区专属不提权")
	_du(is_equal_approx(qun._qu_yu_shua_yu_bei(lan_zhong, 1), 1.0), "全域鱼不提权")
	_du(is_equal_approx(qun._qu_yu_shua_yu_bei(wei_zhong, -1), 1.0), "未知海区不提权")
	# E5 刷鱼概率真实提升：固定种子 4000 抽统计，集齐后专属占比至少翻倍
	# 批次 68：开局发育保护只压 Lv.≤2 的前 60 秒——此处先把账本拨到保护窗外（Lv.3 / 600s），
	# 保持 E5 原口径（狮子鱼 2 档照常进池），统计完复位
	var yuan_deng := ZhangBen.deng_ji
	var yuan_ju_nei := ZhangBen.ju_nei_shi_jian
	ZhangBen.deng_ji = 3
	ZhangBen.ju_nei_shi_jian = 600.0
	CunDang.yi_ling_hai_qu.clear()
	seed(20261248)
	var qian_zhuan_shu := 0
	for _i in 4000:
		var z: Resource = qun._chou_yu_zhong(1)
		if z != null and z.qu_yu == 1:
			qian_zhuan_shu += 1
	CunDang.yi_ling_hai_qu.append(1)
	seed(20261248)
	var hou_zhuan_shu := 0
	for _i in 4000:
		var z: Resource = qun._chou_yu_zhong(1)
		if z != null and z.qu_yu == 1:
			hou_zhuan_shu += 1
	ZhangBen.deng_ji = yuan_deng
	ZhangBen.ju_nei_shi_jian = yuan_ju_nei
	_du(hou_zhuan_shu > qian_zhuan_shu, "集齐后专属鱼抽中数提升（%d→%d）" % [qian_zhuan_shu, hou_zhuan_shu])
	# 权重 ×3 的理论占比 = 3p/(2p+1)（p = 基础专属占比）；固定种子抽样应贴合理论值
	var p := float(qian_zhuan_shu) / 4000.0
	var li_lun := 4000.0 * (3.0 * p / (2.0 * p + 1.0))
	_du(absf(float(hou_zhuan_shu) - li_lun) <= li_lun * 0.05,
			"集齐后占比贴合 ×3 权重理论值（实测 %d vs 理论 %.0f）" % [hou_zhuan_shu, li_lun])
	qun.queue_free()


func _jia_yu_qun() -> Node2D:
	# 夹具：YuQun（脚本 .new() 必须先挂 Dingshi 子节点，@onready 才能解析）+ 全鱼池
	var qun: Node2D = YU_QUN_JIAO_BEN.new()
	var ds := Timer.new()
	ds.name = "Dingshi"
	qun.add_child(ds)
	var zhong: Array[YuZhong] = []
	for ming in ["lan_yu", "cheng_yu", "jian_yu", "wei_guang_qun_yu", "shan_hu_du_wei_yu"]:
		var z := load("res://data/yuzhong/%s.tres" % ming) as YuZhong
		if z != null:
			zhong.append(z)
	qun.yu_zhong_zu = zhong
	add_child(qun)
	return qun


# —— F 源码接线钉死 ——

func _ce_yuan_ma_jie_xian() -> void:
	var yaodian := {
		"res://scripts/yu_yao_ji_ku.gd": ["ji_yu_zhong_tun_shi"],  # 批次85 分权：吃鱼图鉴钩子在 _chi_diao（yu 留门面）
		"res://scripts/lian_ji.gd": ["jian_cha_lian_ji_cheng_jiu"],
		"res://scripts/zhen_zhu_kuang.gd": ["ji_lei_ji_kai_kuang", "HAI_QU_KUANG_JIA"],
		"res://scripts/qu_yu_wu_guan.gd": ["hai_qu_pian = pian"],
		"res://scripts/yu_qun.gd": ["_qu_yu_shua_yu_bei(z, mu_pian)"],
		"res://scripts/main.gd": ["cheng_jiu_da_cheng.connect", "hai_qu_ji_qi_da_cheng.connect",
				"tu_jian_shou_lu_jiang_li.connect"],
		# 批次 80 分权：横幅文案实现在 HUD 管家（接线留 main）
		"res://scripts/zhu_chang_ku/hud_guan.gd": ["成就达成：%s +%d珍珠", "图鉴集齐：%s海区 矿产量+%d"],
		"res://scripts/cun_dang.gd": ["\"yi_ling_cheng_jiu\"", "\"yi_ling_hai_qu\"",
				"\"lei_ji_tun_chi_shu\"", "\"lei_ji_kai_kuang_shu\""],
	}
	for lu in yaodian:
		var wen := FileAccess.open(lu, FileAccess.READ)
		_du(wen != null, "源码可读：%s" % lu)
		if wen == null:
			continue
		var wen_ben := wen.get_as_text()
		for yao in yaodian[lu]:
			_du(wen_ben.contains(yao), "源码接线：%s 含「%s」" % [lu.get_file(), yao])
	# 存档 JSON 键真实落盘（E 组清了集合，写档后文本里必须能找到键名）
	CunDang.bao_cun()
	var dang := FileAccess.open(CunDang.lu_jing, FileAccess.READ)
	_du(dang != null and dang.get_as_text().contains("\"yi_ling_hai_qu\""), "存档落盘含 yi_ling_hai_qu 键")
