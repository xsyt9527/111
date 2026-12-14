extends Node2D
# 批次 40（2026-12-05）动态任务板 + 连击系统测试场景（[34/34]）。
# A 连击机制：窗口内续连、超窗清零、档位表 5/10/20/35/50 逐一断言、死亡/结算清零、HUD 醒目但短暂。
# B 经验乘算：jia_jing_yan 唯一入口——基础 × 连击倍率 × 商店加成（组合断言，明确乘算顺序）。
# C 高连击珍珠小奖励：每达成一个新档位 +2（跨档计数、同档不重复发）。
# D 任务板：缩放纯函数、任务池 ≥6、生成不重复、各计数钩子推进、完成换新+珍珠入账+横幅信号、
#   一口气窗口（首吞开窗/窗内累计/超窗作废重数）、无伤破功、连击任务记最高达到值。
# E 集成：LianJi 吃口信号驱动任务板连击任务 + 档位珍珠链路对平。
# F HUD 显隐与源码接线钉死。
# 存档走临时路径（user://ce_ren_wu_lian_ji_cun_dang.json），测试自清尾巴；校验模式：
# 每「断言失败」计数进 cuo_wu_shu，结尾打印 OK=0/1，非 0 即红。

var cuo_wu_shu := 0
var ce_shu := 0


func _du(tiao_jian: bool, shuo_ming: String) -> void:
	ce_shu += 1
	if not tiao_jian:
		cuo_wu_shu += 1
		print("  ✗ 断言失败：", shuo_ming)


func _ready() -> void:
	# 存档走临时路径：临时档不存在 → 全默认，绝不污染真实进度
	CunDang.lu_jing = "user://ce_ren_wu_lian_ji_cun_dang.json"
	CunDang.zai_ru()
	await _du_ce_shi()
	var hao := cuo_wu_shu == 0
	print("CE_REN_WU_LIAN_JI OK=%d（共 %d 断言，失败 %d）" % [1 if hao else 0, ce_shu, cuo_wu_shu])
	print("Results: %d/%d 断言通过（动态任务板+连击系统）" % [ce_shu - cuo_wu_shu, ce_shu])
	get_tree().quit(0 if hao else 1)


func _du_ce_shi() -> void:
	# 手动喂时间：连击窗口与任务窗口全部确定性驱动（不依赖墙钟帧节奏）
	LianJi.shi_dong = true
	RenWuBan.shi_dong = true
	ZhangBen.chong_zhi()
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()

	print("=== A 连击机制 ===")
	LianJi.kai_qi()
	_du(LianJi.qi_yong and LianJi.visible, "连击启用后 HUD 层露出")
	_du(LianJi.dang_qian_lian == 0 and is_equal_approx(LianJi.dang_qian_bei_lv(), 1.0),
			"开局连击 0，倍率 ×1.0")
	for _i in 4:
		LianJi.ji_yi_kou()
	_du(LianJi.dang_qian_lian == 4, "4 口连击 = 4")
	_du(is_equal_approx(LianJi.dang_qian_bei_lv(), 1.0), "连击 4 未达 5：倍率仍 ×1.0")
	LianJi.ji_yi_kou()
	_du(LianJi.dang_qian_lian == 5 and is_equal_approx(LianJi.dang_qian_bei_lv(), 1.1),
			"连击 5 达档：倍率 ×1.1")
	_du(LianJi._biao_qian.visible, "连击 >0：HUD 标签露出（醒目）")
	LianJi.geng_xin(2.0)
	LianJi.ji_yi_kou()
	_du(LianJi.dang_qian_lian == 6, "窗口内（2 秒）继续吃：连击续上（6）")
	LianJi.geng_xin(4.5)
	_du(LianJi.dang_qian_lian == 0 and is_equal_approx(LianJi.dang_qian_bei_lv(), 1.0),
			"超窗 4.5 秒：连击清零、倍率回 ×1.0")
	_du(not LianJi._biao_qian.visible, "连击清零：HUD 标签隐去（短暂）")
	LianJi.ji_yi_kou()
	_du(LianJi.dang_qian_lian == 1, "清零后重新起连（1）")
	# 档位表逐一断言（写死常量：5→1.1，10→1.2，20→1.3，35→1.5，50→2.0）
	_du(is_equal_approx(LianJi.bei_lv_for(4), 1.0), "档位表：连击 4 → ×1.0")
	_du(is_equal_approx(LianJi.bei_lv_for(5), 1.1), "档位表：连击 5 → ×1.1")
	_du(is_equal_approx(LianJi.bei_lv_for(9), 1.1), "档位表：连击 9 → ×1.1")
	_du(is_equal_approx(LianJi.bei_lv_for(10), 1.2), "档位表：连击 10 → ×1.2")
	_du(is_equal_approx(LianJi.bei_lv_for(19), 1.2), "档位表：连击 19 → ×1.2")
	_du(is_equal_approx(LianJi.bei_lv_for(20), 1.3), "档位表：连击 20 → ×1.3")
	_du(is_equal_approx(LianJi.bei_lv_for(34), 1.3), "档位表：连击 34 → ×1.3")
	_du(is_equal_approx(LianJi.bei_lv_for(35), 1.5), "档位表：连击 35 → ×1.5")
	_du(is_equal_approx(LianJi.bei_lv_for(49), 1.5), "档位表：连击 49 → ×1.5")
	_du(is_equal_approx(LianJi.bei_lv_for(50), 2.0), "档位表：连击 50 → ×2.0")
	_du(is_equal_approx(LianJi.bei_lv_for(100), 2.0), "档位表：连击 100+ → ×2.0（封顶）")
	# 死亡/结算清零（真实路径：账本广播）
	for _i in 12:
		LianJi.ji_yi_kou()
	_du(LianJi.dang_qian_lian == 13, "旧连 1 + 新吃 12 = 13 口待清")
	ZhangBen.si_wang.emit()
	_du(LianJi.dang_qian_lian == 0, "死亡（si_wang 广播）连击清零")
	for _i in 8:
		LianJi.ji_yi_kou()
	ZhangBen.ju_jie_shu.emit(ZhangBen.JieJu.SHENG_LI)
	_du(LianJi.dang_qian_lian == 0, "结算（ju_jie_shu 广播）连击清零")

	print("=== B 经验乘算（含商店加成组合） ===")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 30  # 阈值充足（ceil(10×1.2^30)=2374），断言期间不升级
	ZhangBen.jing_yan = 0
	ZhangBen.zhen_zhu_jing_yan_bei = 1.0
	LianJi.chong_zhi()
	for _i in 5:
		LianJi.ji_yi_kou()
	ZhangBen.jing_yan = 0
	ZhangBen.jia_jing_yan(10)
	_du(ZhangBen.jing_yan == 11, "连击 5（×1.1）：round(10×1.1×1.0) = 11")
	ZhangBen.zhen_zhu_jing_yan_bei = 1.2  # 模拟商店「贪婪消化」Lv2 的列装快照
	ZhangBen.jing_yan = 0
	ZhangBen.jia_jing_yan(10)
	_du(ZhangBen.jing_yan == 13, "乘算组合：round(10 × 连击1.1 × 商店1.2) = 13")
	for _i in 5:
		LianJi.ji_yi_kou()
	_du(is_equal_approx(LianJi.dang_qian_bei_lv(), 1.2), "连击 10 达 ×1.2 档")
	ZhangBen.jing_yan = 0
	ZhangBen.jia_jing_yan(10)
	_du(ZhangBen.jing_yan == 14, "round(10 × 连击1.2 × 商店1.2) = 14")
	LianJi.chong_zhi()
	ZhangBen.zhen_zhu_jing_yan_bei = 1.0
	ZhangBen.jing_yan = 0
	ZhangBen.jia_jing_yan(10)
	_du(ZhangBen.jing_yan == 10, "连击清零：倍率回 ×1.0，10 基础入账 10（旧口径逐位一致）")
	_du(ZhangBen.deng_ji == 30, "断言期间未升级（阈值充足）")

	print("=== C 高连击珍珠小奖励 ===")
	ZhangBen.chong_zhi()
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	# 批次 44：连击 50 会让 CunDang 发成就珍珠（与本组档位奖励正交）——预标记已领隔离叠加，
	# 本组口径保持纯档位奖励（每档 +2）
	CunDang.yi_ling_cheng_jiu.append(&"lian_ji_50")
	LianJi.kai_qi()
	for _i in 20:
		LianJi.ji_yi_kou()
	_du(CunDang.zhen_zhu_shu == 6, "连击 20 跨 5/10/20 三档：+2×3 = 6 珍珠")
	for _i in 40:
		LianJi.ji_yi_kou()
	_du(CunDang.zhen_zhu_shu == 10, "连击 60 再跨 35/50 两档：累计 10 珍珠")
	for _i in 10:
		LianJi.ji_yi_kou()
	_du(CunDang.zhen_zhu_shu == 10, "同档内继续吃不再发（70 连击仍 10）")

	print("=== D 动态任务板 ===")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 0
	ZhangBen.wu_jin_ceng = 0
	# 缩放纯函数（目标 = 基础 + 每级×等级 + 每层×无尽层，至少 1）
	_du(RenWuBan.suo_fang_mu_biao(5, 0.25, 1.0, 0, 0) == 5, "缩放：Lv0/层0 → 5")
	_du(RenWuBan.suo_fang_mu_biao(5, 0.25, 1.0, 10, 0) == 7, "缩放：Lv10 → 5+floor(0.25×10)=7")
	_du(RenWuBan.suo_fang_mu_biao(5, 0.25, 1.0, 30, 3) == 15, "缩放：Lv30+3 层 → 5+7+3=15")
	_du(RenWuBan.suo_fang_mu_biao(1, 0.0, 0.0, 99, 9) == 1, "缩放：零增速模板恒 1（至少 1）")
	_du(RenWuBan.MO_BAN_CHI.size() >= 6, "任务池 ≥6 种模板（当前 %d）" % RenWuBan.MO_BAN_CHI.size())
	# 生成 3 条：互不重复、目标按生成时刻 Lv12 缩放、HUD 露出
	ZhangBen.deng_ji = 12
	RenWuBan.kai_qi()
	_du(RenWuBan.qi_yong and RenWuBan.visible, "任务板启用后 HUD 露出")
	_du(RenWuBan.ren_wu_zu.size() == 3, "开局挂 3 条任务")
	var mo_ji := {}
	for ren in RenWuBan.ren_wu_zu:
		mo_ji[ren.mo_ban.id] = true
		_du(ren.mu_biao == RenWuBan.suo_fang_mu_biao(int(ren.mo_ban.ji_chu), float(ren.mo_ban.mei_ji),
				float(ren.mo_ban.mei_ceng), 12, 0), "任务目标按生成时刻等级缩放")
		_du(ren.jin_du == 0, "新任务进度从 0 起")
	_du(mo_ji.size() == 3, "同局 3 条模板互不重复（避免与当前重复）")
	_du(RenWuBan._zhi_rong_qi.get_child_count() == 3, "HUD 渲染 3 行任务")
	# 固定等级下各模板目标数抽查
	_du(RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"kai_bao_xiang")).mu_biao == 4,
			"开箱 Lv12：2+floor(0.2×12)=4")
	_du(RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"wu_shang_sha_zei")).mu_biao == 2,
			"无伤乌贼 Lv12：1+floor(0.1×12)=2")
	_du(RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"chi_yu_yi_kou_qi")).mu_biao == 8,
			"一口气 Lv12：5+floor(0.25×12)=8")
	# 各计数钩子推进任务（吃鱼/开箱/乌贼/鲸鲨/沉船/珍珠/连击），完成即换新
	var wan_cheng_ji: Array = []
	RenWuBan.ren_wu_wan_cheng.connect(func(ming: String, jiang: int) -> void:
		wan_cheng_ji.append([ming, jiang]))
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	for ren in RenWuBan.ren_wu_zu.duplicate():
		var shu: int = ren.mu_biao
		match ren.mo_ban.shi_jian:
			&"chi_yu":
				for _i in shu:
					RenWuBan.ji_chi_yu()
			&"sha_zei":
				for _i in shu:
					RenWuBan.ji_sha_zei()
			&"kai_xiang":
				for _i in shu:
					RenWuBan.ji_kai_xiang()
			&"jing_sha":
				RenWuBan.ji_sha_jing_sha()
			&"sha_li_wei_tan":
				RenWuBan.ji_sha_li_wei_tan()  # 批次 47：击杀深渊利维坦钩子接入矩阵
			&"chen_chuan":
				RenWuBan.ji_chen_chuan()
			&"lian_ji":
				RenWuBan._on_lian_ji_bian_hua(shu, 1.0)
			&"zhen_zhu":
				RenWuBan._on_zhen_zhu_ru_zhang(shu)
	_du(RenWuBan.ren_wu_zu.size() == 3, "完成立即换新：仍挂 3 条")
	var xin_ji := {}
	for ren in RenWuBan.ren_wu_zu:
		xin_ji[ren.mo_ban.id] = true
	_du(xin_ji.size() == 3, "换新后仍互不重复")
	_du(wan_cheng_ji.size() >= 3, "原 3 条任务全部完成（完成信号 %d 次）" % wan_cheng_ji.size())
	var jiang_lei := 0
	for ji in wan_cheng_ji:
		jiang_lei += int(ji[1])
	_du(CunDang.zhen_zhu_shu == jiang_lei, "珍珠入账与完成奖励逐笔对平（%d 颗）" % jiang_lei)
	# 手工挂载单一开箱任务：完成 → 信号 + 珍珠 + 换新（避开刚完成的模板）
	RenWuBan.ren_wu_zu.clear()
	wan_cheng_ji.clear()
	var bao: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"kai_bao_xiang"))
	RenWuBan.ren_wu_zu.append(bao)
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	for _i in bao.mu_biao:
		RenWuBan.ji_kai_xiang()
	_du(wan_cheng_ji.size() == 1 and int(wan_cheng_ji[0][1]) == 3, "开箱任务完成：横幅信号带奖励数 3")
	_du(CunDang.zhen_zhu_shu == 3, "完成奖励珍珠入账（bi_diao 3）")
	_du(RenWuBan.ren_wu_zu.size() == 1, "完成即换新（仍挂 1 条）")
	_du(RenWuBan.ren_wu_zu[0].mo_ban.id != &"kai_bao_xiang", "新任务避开刚完成的模板")
	# 一口气窗口任务：首吞开窗、窗内累计、超窗作废重数
	RenWuBan.ren_wu_zu.clear()
	wan_cheng_ji.clear()
	var chi: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"chi_yu_yi_kou_qi"))
	RenWuBan.ren_wu_zu.append(chi)
	_du(chi.chuang_kou >= 9.0 and chi.chuang_kou <= 15.0, "窗口秒数在 12±3 内随机（%.1f）" % chi.chuang_kou)
	for _i in chi.mu_biao - 1:
		RenWuBan.ji_chi_yu()
	_du(chi.jin_du == chi.mu_biao - 1, "窗内进度累计中（%d/%d）" % [chi.jin_du, chi.mu_biao])
	RenWuBan.geng_xin(chi.chuang_kou + 0.5)
	_du(chi.jin_du == 0, "超窗：进度作废重数")
	RenWuBan.ji_chi_yu()
	_du(chi.jin_du == 1, "重开窗后重新累计（1）")
	# 无伤击杀任务：受伤广播（真路径 ZhangBen.shou_shang）清零进度
	RenWuBan.ren_wu_zu.clear()
	wan_cheng_ji.clear()
	ZhangBen.deng_ji = 30
	var zei: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"wu_shang_sha_zei"))
	RenWuBan.ren_wu_zu.append(zei)
	for _i in zei.mu_biao - 1:
		RenWuBan.ji_sha_zei()
	_du(zei.jin_du == zei.mu_biao - 1, "无伤任务进度累计中（%d/%d）" % [zei.jin_du, zei.mu_biao])
	ZhangBen.dang_qian_ti_xing = 10.0
	ZhangBen.shou_shang(1.0)
	_du(is_equal_approx(ZhangBen.dang_qian_ti_xing, 9.0), "受伤真实扣血（10→9，广播真发）")
	_du(zei.jin_du == 0, "受伤即破功：无伤任务进度清零")
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	# 连击任务：连击广播推进（记最高达到值，达成不回退），完成换新 + 奖励
	RenWuBan.ren_wu_zu.clear()
	wan_cheng_ji.clear()
	ZhangBen.deng_ji = 0
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	var lian_ren: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"lian_ji_da_dao"))
	RenWuBan.ren_wu_zu.append(lian_ren)
	# 批次 73：占位高目标连击任务——把 lian_ji 压进换新排除集（_chou_mo_ban 避开场上其余
	# 活跃模板），候选池剔除刚完成模板，重抽必避 lian_ji；rng 抖动归零，「完成即换新」成确定性断言
	var zhan_lian: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"lian_ji_da_dao"))
	zhan_lian.mu_biao = 99
	RenWuBan.ren_wu_zu.append(zhan_lian)
	RenWuBan._on_lian_ji_bian_hua(3, 1.0)
	_du(lian_ren.jin_du == 3, "连击 3：任务进度记 3")
	RenWuBan._on_lian_ji_bian_hua(2, 1.1)
	_du(lian_ren.jin_du == 3, "连击回落不回退进度（仍 3）")
	RenWuBan._on_lian_ji_bian_hua(5, 1.2)
	_du(wan_cheng_ji.size() == 1 and CunDang.zhen_zhu_shu == 4, "连击 5 达标：完成发奖 4 珍珠")
	_du(RenWuBan.ren_wu_zu[0].mo_ban.id != &"lian_ji_da_dao", "连击任务完成即换新")

	print("=== E 集成：连击吃口 → 任务板事件链 ===")
	RenWuBan.ren_wu_zu.clear()
	wan_cheng_ji.clear()
	ZhangBen.deng_ji = 0
	CunDang.zhen_zhu_shu = 0
	CunDang.bao_cun()
	LianJi.kai_qi()
	var lian_ren2: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"lian_ji_da_dao"))
	RenWuBan.ren_wu_zu.append(lian_ren2)
	# 批次 73：同 D 组占位任务——首完成的重抽必避 lian_ji（否则第 6 口会二次完成，
	# 信号数/珍珠对平全乱）；占位目标 99 永不完成，不影响完成数与奖励对平断言
	var zhan_lian2: RenWuBan.RenWu = RenWuBan._jian_ren_wu(RenWuBan.zhao_mo_ban(&"lian_ji_da_dao"))
	zhan_lian2.mu_biao = 99
	RenWuBan.ren_wu_zu.append(zhan_lian2)
	for _i in 6:
		LianJi.ji_yi_kou()
	_du(wan_cheng_ji.size() == 1 and int(wan_cheng_ji[0][1]) == 4,
			"连击 6 口：连击任务在 5 达成即完成（信号 + 奖励 4）")
	_du(CunDang.zhen_zhu_shu == 6, "档位珍珠 +2 与任务奖励 +4 对平 = 6（链路一致）")
	_du(RenWuBan.ren_wu_zu[0].mo_ban.id != &"lian_ji_da_dao", "信号事件驱动：任务板完成即换新")
	LianJi.geng_xin(4.5)
	_du(LianJi.dang_qian_lian == 0, "超窗连击清零（集成）")
	# 换新模板随机（rng.randomize）：抽中「收集珍珠」时，任务奖励 +4 的入账广播会推进它
	# （_jian_cha_wan_cheng 先换新后发奖的设计内行为，目标 8 不触发递归）；其余模板进度应保持 0
	if RenWuBan.ren_wu_zu[0].mo_ban.shi_jian == &"zhen_zhu":
		_du(RenWuBan.ren_wu_zu[0].jin_du == 4, "换新抽中收珍珠任务：任务奖励 +4 正确推进（设计内）")
	else:
		_du(RenWuBan.ren_wu_zu[0].jin_du == 0, "清零广播不回退新任务进度（从 0 重计）")

	print("=== F HUD 显隐与源码接线钉死 ===")
	_du(RenWuBan.visible, "任务板 HUD 真局露出")
	_du(not LianJi._biao_qian.visible, "连击 0 时标签隐去")
	RenWuBan.she_ke_jian(false)
	_du(not RenWuBan.visible, "演出切换：任务板随 HUD 藏")
	RenWuBan.she_ke_jian(true)
	_du(RenWuBan.visible, "演出结束：任务板回显")
	var wen_yu := FileAccess.get_file_as_string("res://scripts/yu_yao_ji_ku.gd")
	_du(wen_yu.contains("lian_guan.ji_yi_kou()") and wen_yu.contains("ren_wu_guan.ji_chi_yu()"),
			"yu._chi_diao：连击计数 + 任务板吃鱼钩子（事件驱动）——批次85 实现搬 yu_yao_ji_ku.gd")
	var wen_bao := FileAccess.get_file_as_string("res://scripts/shi_jian_bao_xiang.gd")
	_du(wen_bao.contains("ji_kai_xiang()"), "宝箱开箱 → 任务板钩子")
	var wen_zei := FileAccess.get_file_as_string("res://scripts/wu_zei_zao_yu.gd")
	_du(wen_zei.contains("ji_sha_zei()"), "大王乌贼击杀 → 任务板钩子")
	var wen_main := FileAccess.get_file_as_string("res://scripts/main.gd")
	# 批次 80 分权：鲸鲨/沉船任务板钩子挪进编排层 zao_yu_bian_pai.gd（main 留门面）
	var wen_bian := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/zao_yu_bian_pai.gd")
	_du(wen_bian.contains("ji_sha_jing_sha()") and wen_bian.contains("ji_chen_chuan()")
			and wen_main.contains("_on_ren_wu_wan_cheng") and wen_main.contains("res://scenes/Main.tscn"),
			"main：鲸鲨/沉船钩子（批次80 在 zao_yu_bian_pai.gd）+ 真局启用口径 + 完成横幅")
	var wen_zhen := FileAccess.get_file_as_string("res://scripts/zhen_zhu.gd")
	_du(wen_zhen.contains("zhen_zhu_ru_zhang.emit"), "ZhenZhu.jia_shu 入账广播（任务板珍珠事件源）")
	var wen_zhang := FileAccess.get_file_as_string("res://scripts/zhang_ben.gd")
	_du(wen_zhang.contains("shou_dao_shang_hai.emit") and wen_zhang.contains("_du_lian_ji_bei_lv()"),
			"zhang_ben：受伤广播 + jia_jing_yan 连击倍率乘算")
	var wen_gong := FileAccess.get_file_as_string("res://project.godot")
	_du(wen_gong.contains("LianJi=\"*res://scripts/lian_ji.gd\"")
			and wen_gong.contains("RenWuBan=\"*res://scripts/ren_wu_ban.gd\""),
			"project.godot：连击/任务板 autoload 已注册（排在 ZhenZhu 之后）")
	# 收尾：切场景口径（guan_bi 藏 HUD，数据由系统复位）
	RenWuBan.guan_bi()
	LianJi.guan_bi()
	_du(not RenWuBan.visible and not LianJi.visible, "切场景收卷：两块 HUD 都藏起")
	ZhangBen.chong_zhi()

	# 尾巴清理：临时档删掉，测试不留脏存档
	if FileAccess.file_exists(CunDang.lu_jing):
		DirAccess.remove_absolute(CunDang.lu_jing)
	# 收卷等待：HUD 标签/任务行有 queue_free 待删对象，留墙钟释放避免退出泄漏误报
	await get_tree().create_timer(0.4).timeout
	await get_tree().process_frame
