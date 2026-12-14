extends Node2D
# 批次 39（2026-12-05）珍珠货币 + 局外商店测试场景（[33/33]）。
# A 商品表/纯换算：四件商品、价格递增、封顶、加成换算（纯静态）。
# B 珍珠存档读写：jia_shu/bi_diao 入账 → bao_cun → zai_ru 退出重进保持（余额+商店等级）。
# C 掉落触发：吃鱼概率掉（固定种子命中/不命中）、必掉入账、乌贼咬中掉、商店掉率加成倍率。
# D 商店购买：扣珍珠、等级递增、珍珠不足拒绝、封顶拒绝、买完立即写盘。
# E 开局加成实际生效：初始血量 ×(1+加成)、经验倍率乘算入 jia_jing_yan、重抽次数 = 基础+成就+商店、掉率倍率。
# F 源码接线钉死：各掉落/加成挂接点必须还在源文件里。
# G 商店页 UI：实例化打开 → 卡片/余额展示 → 购买反馈 → 关闭（queue_free）。
# 存档走临时路径（user://ce_shang_dian_cun_dang.json），测试自清尾巴；校验模式：
# 每「断言失败」计数进 cuo_wu_shu，结尾打印 CE_SHANG_DIAN OK=0/1，非 0 即红。

const ZHEN := preload("res://scripts/zhen_zhu.gd")
const SHANG_DIAN := preload("res://scripts/shang_dian.gd")
const DANC_HUANG := preload("res://scenes/NengLiDanChuang.tscn")
const SHANG_DIAN_HUANG := preload("res://scenes/ShangDian.tscn")

var cuo_wu_shu := 0
var ce_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		print("  ✗ 断言失败：", shuo_ming)


func _ready() -> void:
	# 存档走临时路径 + 立即重读：临时档不存在 → 全默认，绝不污染真实进度
	CunDang.lu_jing = "user://ce_shang_dian_cun_dang.json"
	CunDang.zai_ru()
	await _du_ce_shi()
	var hao := cuo_wu_shu == 0
	print("CE_SHANG_DIAN OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（珍珠经济+局外商店）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	print("=== A 商品表/纯换算 ===")
	_du(SHANG_DIAN.SHANG_PIN.size() == 19, "商店共 19 件商品（批次 45 扩品 + 批次 55 扩品：4 旧 + 4 新品 + 4 皮肤 + 7 新品二）")
	var id_biao := []
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		id_biao.append(shang_pin.id)
	_du(SHANG_DIAN.zhao_shang_pin(&"xue_liang").ming == "深海体质", "商品定义可按 id 查到")
	_du(SHANG_DIAN.zhao_shang_pin(&"bu_cun_zai").is_empty(), "认不出的 id 返回空表")
	# 批次 57：商品图标——19 件全部带 icon 路径字段且能加载成 Texture2D；未知 id 回退 null
	var tu_quan_yi := true
	for shang_pin2 in SHANG_DIAN.SHANG_PIN:
		var tu_lu := str(shang_pin2.get("icon", ""))
		if tu_lu == "" or not ResourceLoader.exists(tu_lu) or not (load(tu_lu) is Texture2D):
			tu_quan_yi = false
			print("  ✗ 商品 %s 图标缺失/不可加载：%s" % [shang_pin2.id, tu_lu])
	_du(tu_quan_yi, "批次57：19 件商品 icon 字段齐全且全部可加载（128px 深蓝底图标）")
	_du(SHANG_DIAN._jia_zai_tu_biao(&"xue_liang") is Texture2D, "批次57：_jia_zai_tu_biao 正常 id 返回贴图")
	_du(SHANG_DIAN._jia_zai_tu_biao(&"bu_cun_zai") == null, "批次57：_jia_zai_tu_biao 未知 id 返回 null（回退纯文字）")
	# 价格递增：等级越高越贵
	CunDang.shang_dian_deng_ji.clear()
	_du(SHANG_DIAN.jia_ge(&"xue_liang") == 20, "血量 Lv0→1 价格 20")
	CunDang.shang_dian_deng_ji[&"xue_liang"] = 1
	_du(SHANG_DIAN.jia_ge(&"xue_liang") == 35, "血量 Lv1→2 价格 35（递增）")
	CunDang.shang_dian_deng_ji[&"xue_liang"] = 3
	_du(SHANG_DIAN.jia_ge(&"xue_liang") == 65, "血量 Lv3→4 价格 65（每级 +15）")
	# 封顶：级数与加成值都有上限
	_du(SHANG_DIAN.zui_da_deng_ji(&"xue_liang") == 5, "血量封顶 5 级")
	_du(SHANG_DIAN.zui_da_deng_ji(&"chong_chou") == 2, "重抽封顶 2 级")
	_du(SHANG_DIAN.jia_cheng_zhi(&"xue_liang", 9) == 0.50, "血量加成 9 级仍按封顶算 = 0.5")
	_du(SHANG_DIAN.jia_cheng_zhi(&"chong_chou", 9) == 2.0, "重抽加成 9 级仍按封顶算 = 2 次")
	_du(SHANG_DIAN.jia_cheng_zhi(&"bu_cun_zai", 3) == 0.0, "未知商品加成 = 0")
	# 基础（0 级）全为 0：默认路径与旧版一致
	CunDang.shang_dian_deng_ji.clear()
	_du(SHANG_DIAN.xue_liang_jia_cheng() == 0.0 and SHANG_DIAN.jing_yan_jia_cheng() == 0.0,
			"0 级时血量/经验加成全为 0")
	_du(SHANG_DIAN.chong_chou_jia_cheng() == 0, "0 级时重抽加成为 0")
	_du(SHANG_DIAN.diao_luo_jia_cheng() == 0.0, "0 级时掉率加成为 0")

	print("=== B 珍珠存档读写 ===")
	# 入账（概率掉与必掉都收口到 jia_shu）：余额累计
	CunDang.zhen_zhu_shu = 0
	CunDang.shang_dian_deng_ji.clear()
	var zhen: Node = get_node("/root/ZhenZhu")
	zhen.jia_shu(3)
	_du(zhen.du_shu() == 3, "jia_shu(3) → 余额 3")
	zhen.bi_diao(15)
	_du(zhen.du_shu() == 18, "bi_diao(15) → 余额 18")
	zhen.jia_shu(-5)
	_du(zhen.du_shu() == 18, "负数入账被拒绝（余额不变）")
	CunDang.bao_cun()
	# 退出重进模拟：先改乱内存再重读档，应恢复成盘上数值
	CunDang.zhen_zhu_shu = 777
	CunDang.shang_dian_deng_ji[&"jing_yan"] = 9
	CunDang.zai_ru()
	_du(CunDang.zhen_zhu_shu == 18, "重读档恢复珍珠余额 18（退出重进保持）")
	_du(CunDang.shang_dian_deng_ji.is_empty(), "未买商品时商店等级表为空")
	# 商店等级读写往返
	CunDang.zhen_zhu_shu = 100
	CunDang.shang_dian_deng_ji[&"xue_liang"] = 2
	CunDang.shang_dian_deng_ji[&"diao_luo"] = 5
	CunDang.bao_cun()
	CunDang.zhen_zhu_shu = 1
	CunDang.shang_dian_deng_ji.clear()
	CunDang.zai_ru()
	_du(CunDang.zhen_zhu_shu == 100, "重读档恢复珍珠 100")
	_du(int(CunDang.shang_dian_deng_ji.get(&"xue_liang", 0)) == 2, "重读档恢复血量等级 2")
	_du(int(CunDang.shang_dian_deng_ji.get(&"diao_luo", 0)) == 5, "重读档恢复掉率等级 5")
	# 坏档不炸：脏键/脏值丢弃，缺省回 0/空
	var wen: FileAccess = FileAccess.open(CunDang.lu_jing, FileAccess.WRITE)
	wen.store_string(JSON.stringify({"ban_ben": CunDang.BAN_BEN,
			"zhen_zhu_shu": -40, "shang_dian_deng_ji": {"xue_liang": 99, "hua_jian": "x"}}))
	wen.close()
	CunDang.zai_ru()
	_du(CunDang.zhen_zhu_shu == 0, "负数余额读档回 0（防手改负值刷加成）")
	_du(int(CunDang.shang_dian_deng_ji.get(&"xue_liang", 0)) == 9, "商店等级越界钳到 9 上限")
	_du(not CunDang.shang_dian_deng_ji.has(&"hua_jian"), "未知商品键被丢弃")
	CunDang.zhen_zhu_shu = 0
	CunDang.shang_dian_deng_ji.clear()
	CunDang.bao_cun()

	print("=== C 掉落触发 ===")
	# 吃鱼掉率纯公式：基础 2% / 精英 +4% / 大鱼 +6%，乘商店加成，封顶 50%
	_du(is_equal_approx(ZHEN.chi_yu_gai_lv(false, false), 0.02), "普通鱼掉率 2%")
	_du(is_equal_approx(ZHEN.chi_yu_gai_lv(true, false), 0.06), "精英鱼掉率 6%")
	_du(is_equal_approx(ZHEN.chi_yu_gai_lv(false, true), 0.08), "大鱼掉率 8%")
	_du(is_equal_approx(ZHEN.chi_yu_gai_lv(true, true), 0.12), "精英+大鱼掉率 12%")
	_du(is_equal_approx(ZHEN.chi_yu_gai_lv(true, true, 2.0), 0.24), "满商店加成 ×2 → 24%")
	_du(is_equal_approx(ZHEN.chi_yu_gai_lv(true, true, 10.0), 0.50), "极端倍率封顶 50%")
	# 固定种子：概率掉真会触发（低概率跑 400 次 ≥ 1 次命中；固定种子下结果确定）
	zhen.rng.seed = 20261205
	CunDang.zhen_zhu_shu = 0
	var huo_de := 0
	for i in 400:
		var qian := CunDang.zhen_zhu_shu
		zhen.chi_yu_diao_luo(true, true)
		if CunDang.zhen_zhu_shu > qian:
			huo_de += 1
	_du(huo_de > 0 and huo_de < 400, "固定种子吃鱼概率掉有命中也有落空（命中 %d/400）" % huo_de)
	# 0% 掉率档：普通鱼低概率（2%）60 次小样本命中远低于大鱼档（固定种子确定）
	zhen.rng.seed = 20261205
	var pu_tong_huo := 0
	for i in 60:
		var qian2 := CunDang.zhen_zhu_shu
		zhen.chi_yu_diao_luo(false, false)
		if CunDang.zhen_zhu_shu > qian2:
			pu_tong_huo += 1
	_du(pu_tong_huo <= 8, "普通鱼低概率掉落量级合理（60 次 %d 命中，远低于大鱼档）" % pu_tong_huo)
	# 必掉线：boss/事件奖励固定入账
	CunDang.zhen_zhu_shu = 0
	zhen.bi_diao(ZHEN.JING_SHA_DI_DIAO)
	zhen.bi_diao(ZHEN.WU_ZEI_DI_DIAO)
	zhen.bi_diao(ZHEN.BAO_XIANG_DI_DIAO)
	zhen.bi_diao(ZHEN.LIE_SHA_DI_DIAO)
	_du(zhen.du_shu() == ZHEN.JING_SHA_DI_DIAO + ZHEN.WU_ZEI_DI_DIAO
			+ ZHEN.BAO_XIANG_DI_DIAO + ZHEN.LIE_SHA_DI_DIAO,
			"鲸鲨15+乌贼12+宝箱3+猎杀5 = 35 颗")
	# 乌贼咬中掉（遭遇相关掉落）：高加成下固定种子必然命中
	CunDang.zhen_zhu_shu = 0
	CunDang.shang_dian_deng_ji[&"diao_luo"] = 5  # 掉率 ×2 → 咬中掉率 10%
	zhen.rng.seed = 7
	var yao_huo := 0
	for i in 200:
		var qian3 := CunDang.zhen_zhu_shu
		zhen.wu_zei_yao_diao()
		if CunDang.zhen_zhu_shu > qian3:
			yao_huo += 1
	_du(yao_huo > 0, "乌贼咬中掉落触发（%d/200 命中）" % yao_huo)
	CunDang.shang_dian_deng_ji.clear()

	print("=== D 商店购买 ===")
	# 正常购买：扣珍珠、等级 +1、立即写盘
	CunDang.zhen_zhu_shu = 100
	CunDang.shang_dian_deng_ji.clear()
	CunDang.bao_cun()
	_du(SHANG_DIAN.gou_mai(&"xue_liang"), "购买血量 Lv1 成功")
	_du(CunDang.zhen_zhu_shu == 80, "扣款 20 → 余额 80")
	_du(SHANG_DIAN.dang_qian_deng_ji(&"xue_liang") == 1, "血量等级升到 1")
	_du(SHANG_DIAN.gou_mai(&"xue_liang"), "购买血量 Lv2 成功")
	_du(CunDang.zhen_zhu_shu == 45, "递增价 35 → 余额 45")
	# 退出重进保持：改乱内存重读档，等级与余额都在
	CunDang.zhen_zhu_shu = 9
	CunDang.shang_dian_deng_ji.clear()
	CunDang.zai_ru()
	_du(CunDang.zhen_zhu_shu == 45 and SHANG_DIAN.dang_qian_deng_ji(&"xue_liang") == 2,
			"重读档后余额 45、血量等级 2（买完写盘不丢）")
	# 珍珠不足：拒绝购买、不动账
	CunDang.zhen_zhu_shu = 10
	CunDang.bao_cun()
	_du(not SHANG_DIAN.gou_mai(&"xue_liang"), "珍珠不足被拒绝")
	_du(CunDang.zhen_zhu_shu == 10 and SHANG_DIAN.dang_qian_deng_ji(&"xue_liang") == 2,
			"拒绝后余额与等级都不动")
	# 封顶：满级后拒绝
	CunDang.zhen_zhu_shu = 9999
	CunDang.shang_dian_deng_ji[&"chong_chou"] = 2
	_du(not SHANG_DIAN.gou_mai(&"chong_chou"), "重抽 2 级已封顶，拒绝购买")
	_du(CunDang.zhen_zhu_shu == 9999, "封顶拒绝不扣款")
	_du(not SHANG_DIAN.gou_mai(&"bu_cun_zai"), "未知商品拒绝购买")
	CunDang.shang_dian_deng_ji.clear()
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()

	print("=== E 开局加成实际生效 ===")
	var zhang: Node = get_node("/root/ZhangBen")
	# 血量：0 级 → 开局满上限；2 级 → 上限 × 1.2
	zhang.chong_zhi()
	zhang.kai_ju_xing_tai(zhang.MO_REN_XING_TAI)
	var shang_xian: float = zhang.ti_xing_shang_xian()
	_du(is_equal_approx(zhang.dang_qian_ti_xing, shang_xian),
			"0 级开局血量 = 上限（默认路径不变）")
	CunDang.shang_dian_deng_ji[&"xue_liang"] = 2
	zhang.chong_zhi()
	zhang.kai_ju_xing_tai(zhang.MO_REN_XING_TAI)
	shang_xian = zhang.ti_xing_shang_xian()
	_du(is_equal_approx(zhang.dang_qian_ti_xing, shang_xian * 1.2),
			"血量 Lv2 开局血量 = 上限 × 1.2（实际生效）")
	# 经验：1 级 → 倍率 1.1；jia_jing_yan 唯一入口乘算
	CunDang.shang_dian_deng_ji[&"xue_liang"] = 0
	CunDang.shang_dian_deng_ji[&"jing_yan"] = 1
	zhang.chong_zhi()
	zhang.kai_ju_xing_tai(zhang.MO_REN_XING_TAI)
	zhang.jing_yan = 0
	zhang.jia_jing_yan(5)
	_du(zhang.jing_yan == 6, "经验 Lv1：5 分 × 1.1 = 6（四舍五入，实际生效）")
	# 默认倍率路径：不买商店时行为与旧版一致
	CunDang.shang_dian_deng_ji.clear()
	zhang.chong_zhi()
	zhang.jing_yan = 0
	zhang.jia_jing_yan(7)
	_du(zhang.jing_yan == 7, "未买商店：7 分入账 7（旧口径不变）")
	# 重抽次数：基础 1 + 成就 0（清进度） + 商店 2 = 3；账本快照倍率同步复位
	var dan := DANC_HUANG.instantiate()
	add_child(dan)
	CunDang.shang_dian_deng_ji[&"chong_chou"] = 2
	var dan2 := DANC_HUANG.instantiate()
	add_child(dan2)
	_du(dan2._ben_ju_sheng_yu == 3, "重抽 Lv2：本局重抽次数 = 1 + 0 + 2 = 3（实际生效）")
	_du(dan._ben_ju_sheng_yu == 1, "0 级商店：本局重抽次数保持基础 1")
	# 掉率倍率：掉率 Lv5 → ×2.0
	CunDang.shang_dian_deng_ji.clear()
	CunDang.shang_dian_deng_ji[&"diao_luo"] = 5
	_du(is_equal_approx(ZHEN.diao_luo_jia_bei(), 2.0), "掉率 Lv5 → 商店加成倍率 ×2")
	CunDang.shang_dian_deng_ji.clear()
	dan.free()  # 同步 free：避免收卷时序竞态把待删节点留到退出泄漏
	dan2.free()
	zhang.chong_zhi()

	print("=== F 源码接线钉死 ===")
	var wen_xiao := {
		"res://scripts/yu_yao_ji_ku.gd": ["chi_yu_diao_luo", "ZhenZhu"],  # 批次85 分权：吃鱼珍珠掉落接线在 yu_yao_ji_ku（yu 留门面）
		"res://scripts/shi_jian_bao_xiang.gd": ["BAO_XIANG_DI_DIAO", "bi_diao"],
		"res://scripts/sui_ji_shi_jian.gd": ["LIE_SHA_DI_DIAO", "bi_diao"],
		"res://scripts/zhu_chang_ku/zao_yu_bian_pai.gd": ["JING_SHA_DI_DIAO", "bi_diao"],  # 批次80 分权：鲸鲨掉落接线在编排层（main 留门面）
		"res://scripts/wu_zei_zao_yu.gd": ["WU_ZEI_DI_DIAO", "bi_diao"],
		"res://scripts/da_wang_wu_zei.gd": ["wu_zei_yao_diao", "shou_dao_yao_ji"],
		"res://scripts/zhang_ben.gd": ["zhen_zhu_jing_yan_bei", "xue_liang", "SHANG_DIAN.jia_cheng_zhi"],
		"res://scripts/neng_li_dan_chuang.gd": ["chong_chou_jia_cheng", "SHANG_DIAN"],
		"res://scripts/cun_dang.gd": ["zhen_zhu_shu", "shang_dian_deng_ji"],
		"res://scripts/jie_suan.gd": ["ShangDian.tscn", "_on_shang_dian_pressed"],
		"res://scripts/zhu_jie_mian.gd": ["ZhenZhuShangDian", "ShangDian.tscn"],
		"res://scripts/shang_dian.gd": ["JieSuan.tscn", "ZhuJieMian.tscn", "gou_mai"],
	}
	for lu_jing in wen_xiao:
		var quan_wen := FileAccess.get_file_as_string(lu_jing)
		for guan_jian_ci in wen_xiao[lu_jing]:
			_du(quan_wen.contains(guan_jian_ci), "%s 含 %s（接线不丢）" % [lu_jing.get_file(), guan_jian_ci])
	# 存档文件不含局内刷新字段（批次 30 的口径：刷新次数不进存档；商店字段命名避开）
	CunDang.zhen_zhu_shu = 12
	CunDang.shang_dian_deng_ji[&"chong_chou"] = 1
	CunDang.bao_cun()
	var cun_wen := FileAccess.get_file_as_string(CunDang.lu_jing)
	_du(not cun_wen.contains("shua_xin") and not cun_wen.contains("sheng_yu"),
			"存档 JSON 不含 shua_xin/sheng_yu 字样（批次 30 口径不破）")
	_du(cun_wen.contains("zhen_zhu_shu") and cun_wen.contains("shang_dian_deng_ji"),
			"存档 JSON 含珍珠与商店等级字段")
	CunDang.zhen_zhu_shu = 0
	CunDang.shang_dian_deng_ji.clear()
	CunDang.bao_cun()

	print("=== G 商店页 UI 打开/购买反馈/关闭 ===")
	var ye_mian := SHANG_DIAN_HUANG.instantiate()
	add_child(ye_mian)
	await get_tree().process_frame
	_du(ye_mian.wang_ge.get_child_count() == 19, "商店页打开：19 张商品卡（含 4 张皮肤卡）")
	_du(ye_mian.zhen_zhu_shu_biao.text.contains("珍珠：0"), "余额标签展示 0")
	CunDang.zhen_zhu_shu = 60
	CunDang.bao_cun()
	ye_mian._shua_xin()
	_du(ye_mian.zhen_zhu_shu_biao.text.contains("珍珠：60"), "余额标签随入账刷新")
	ye_mian._on_gou_mai_dian(&"diao_luo")
	_du(ye_mian.ti_shi.text.contains("购买成功"), "购买反馈：界内提示购买成功")
	_du(ye_mian.zhen_zhu_shu_biao.text.contains("珍珠：50"), "买后余额标签刷新（60-10=50）")
	_du(SHANG_DIAN.dang_qian_deng_ji(&"diao_luo") == 1, "页内购买真实升 1 级")
	CunDang.zhen_zhu_shu = 0
	ye_mian._on_gou_mai_dian(&"diao_luo")
	_du(ye_mian.ti_shi.text.contains("珍珠不足"), "钱不够时界内提示珍珠不足")
	CunDang.zhen_zhu_shu = 0
	CunDang.shang_dian_deng_ji.clear()
	CunDang.bao_cun()
	ye_mian.free()  # 同步 free：收卷不留待删节点
	await get_tree().process_frame
	_du(not is_instance_valid(ye_mian), "商店页关闭（free 生效）")

	# 尾巴清理：临时档删掉，测试不留脏存档
	if FileAccess.file_exists(CunDang.lu_jing):
		DirAccess.remove_absolute(CunDang.lu_jing)
	# 收卷等待：最后一声按钮音要留墙钟时间释放（工程经验：音频线程收摊竞态会刷
	# 「ObjectDB instances leaked / resources still in use」退出误报，0.3~0.5 秒即净）
	await get_tree().create_timer(0.5).timeout
