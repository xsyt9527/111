extends SceneTree
# 帮吃 12 条技能可成长（2026-11-29）纯逻辑测试
# 运行方式：Godot --headless --path . --script tests/ce_bang_chi_cheng_zhang.gd
# --script 模式不加载 Autoload：账本 load().new() 建独立实例，JinHua 用最小 mock 对齐形态
# 纪律：全程禁用裸 assert()——失败只记账，收卷 quit() 用退出码说话
# 设计口径：装备后每吞 12 条整鱼 +1 档（3 档封顶）；与三选一点卡共享档位（先到先得）；
# 专属 10 条吞食是唯一通道，电感受器/饥饿耐受双通道并存

var passed := 0
var failed := 0
var cheng_zhang_ci := 0  # bang_chi_cheng_zhang 广播计数（成员方法计数：lambda 捕获是值拷贝，不涨）
var cheng_zhang_dang := 0  # 最近一次到档的档位
var zhuang_bei_ci := 0  # neng_li_zhuang_bei 广播计数


func _initialize() -> void:
	# ---- 用例 1：帮吃 12 清单完备（注册 / 专属与通用归属 / 全部 3 档封顶）----
	# 常量经 load() 的脚本资源读：--script 模式下编译期直接引用 autoload 名（ZhangBen）
	# 会把 zhang_ben.gd 拉进依赖编译链，此时 YinXiang 等后续 autoload 尚未注册而编译失败
	var zb_lei: GDScript = load("res://scripts/zhang_ben.gd")
	assert_eq(zb_lei.BANG_CHI_12.size(), 12, "帮吃清单应恰好 12 条")
	for bian_hao in zb_lei.BANG_CHI_12:
		var neng := NengLiKu.zhao(bian_hao)
		assert_eq(1 if neng != null else 0, 1, "帮吃技能必须注册: " + String(bian_hao))
		if neng != null:
			assert_eq(neng.zui_da_dang, 3, "帮吃技能全部 3 档封顶: " + String(bian_hao))
	var zhuan_shu_ci := 0
	for bian_hao in zb_lei.BANG_CHI_12:
		if NengLiKu.zhao(bian_hao).shi_zhuan_shu():
			zhuan_shu_ci += 1
	assert_eq(zhuan_shu_ci, 10, "帮吃 12 条 = 专属 10 条 + 通用 2 条（电感受器/饥饿耐受）")

	# ---- 用例 2：磁场护壁吞食升档全流程（装备初始化 → 11 条不升 → 12 条升 2 → 满 3 封顶）----
	var zb: Node = load("res://scripts/zhang_ben.gd").new()
	zb.dang_qian_jin_hua = _mock_jin_hua(&"ci_bao_shen_yuan_chong")  # 对齐形态：磁场护壁专属电鳗
	cheng_zhang_ci = 0
	zhuang_bei_ci = 0
	zb.bang_chi_cheng_zhang.connect(_shu_cheng_zhang)
	zb.neng_li_zhuang_bei.connect(func(_n, _c): zhuang_bei())
	var ci_chang: NengLi = NengLiKu.zhao(&"ci_chang_hu_bi")
	zb.xuan_neng_li(ci_chang)
	assert_eq(zb.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 1, "装备磁场护壁应从 1 档起")
	assert_eq(int(zb.bang_chi_tun.get(&"ci_chang_hu_bi", -1)), 0, "装备即初始化吞食计数 0")
	for i in 11:
		zb.ji_tun_chi()
	assert_eq(zb.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 1, "吞 11 条（差 1 条）不应升档")
	assert_eq(int(zb.bang_chi_tun.get(&"ci_chang_hu_bi", -1)), 11, "计数应停在 11")
	assert_eq(cheng_zhang_ci, 0, "未到档不应广播")
	zb.ji_tun_chi()
	assert_eq(zb.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 2, "吞满 12 条应自动升 2 档")
	assert_eq(int(zb.bang_chi_tun.get(&"ci_chang_hu_bi", -1)), 0, "升档后计数归零重攒")
	assert_eq(cheng_zhang_ci, 1, "到档应广播一次")
	assert_eq(cheng_zhang_dang, 2, "广播的到档档位应为 2")
	assert_eq(1 if zhuang_bei_ci >= 2 else 0, 1, "老信号 neng_li_zhuang_bei 装备+升档至少各发一次")
	for i in 12:
		zb.ji_tun_chi()
	assert_eq(zb.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 3, "再吞 12 条应升 3 档（满档）")
	assert_eq(cheng_zhang_ci, 2, "第二次到档累计广播两次")
	for i in 30:
		zb.ji_tun_chi()
	assert_eq(zb.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 3, "满档后继续吞不超 3 档")
	assert_eq(cheng_zhang_ci, 2, "满档后吞食不再到档广播")
	assert_eq(zb.ben_ju_tun_chi_shu, 54, "吞食主计数不受帮吃逻辑影响（11+1+12+30=54）")

	# ---- 用例 3：未装备不计数（纯逻辑实例无装备 → 吞 50 条什么都不涨）----
	var zb2: Node = load("res://scripts/zhang_ben.gd").new()
	for i in 50:
		zb2.ji_tun_chi()
	assert_eq(zb2.bang_chi_tun.size(), 0, "未装备帮吃技能不应初始化计数")
	assert_eq(zb2.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 0, "未装备不应有档位")
	zb2.free()

	# ---- 用例 4：被动升层（近身即麻：专属被动也走吞食通道）----
	var zb3: Node = load("res://scripts/zhang_ben.gd").new()
	zb3.dang_qian_jin_hua = _mock_jin_hua(&"jiu_wei_du_yu_yao")
	cheng_zhang_ci = 0
	zb3.bang_chi_cheng_zhang.connect(_shu_cheng_zhang)
	zb3.xuan_neng_li(NengLiKu.zhao(&"jin_shen_ji_ma"))
	assert_eq(zb3.dang_qian_bei_dong_ceng(&"jin_shen_ji_ma"), 1, "装备被动从 1 层起")
	for i in 12:
		zb3.ji_tun_chi()
	assert_eq(zb3.dang_qian_bei_dong_ceng(&"jin_shen_ji_ma"), 2, "被动吞满 12 条应自动叠 2 层")
	assert_eq(cheng_zhang_ci, 1, "被动到档同样广播")
	assert_eq(cheng_zhang_dang, 2, "被动到档档位应为 2")

	# ---- 用例 5：双通道共享（饥饿耐受：三选一点 2 次到 3 层，吞 12 条补到满）----
	var zb4: Node = load("res://scripts/zhang_ben.gd").new()
	var ji_e: NengLi = NengLiKu.zhao(&"ji_e_nai_shou")
	zb4.xuan_neng_li(ji_e)
	zb4.xuan_neng_li(ji_e)
	assert_eq(zb4.dang_qian_bei_dong_ceng(&"ji_e_nai_shou"), 2, "通用被动三选一点两次到 2 层")
	assert_eq(int(zb4.bang_chi_tun.get(&"ji_e_nai_shou", -1)), 0, "选卡也初始化计数（幂等不重置）")
	for i in 12:
		zb4.ji_tun_chi()
	assert_eq(zb4.dang_qian_bei_dong_ceng(&"ji_e_nai_shou"), 3, "吞 12 条补到 3 层（共享档位先到先得）")
	var ke_xuan := NengLiChou.ke_xuan_chi(NengLiKu.tong_yong_chi(), {}, {&"ji_e_nai_shou": 3})
	var han_ji_e := false
	for neng in ke_xuan:
		if neng.bian_hao == &"ji_e_nai_shou":
			han_ji_e = true
	assert_eq(1 if han_ji_e else 0, 0, "满层后三选一候选池应排除饥饿耐受")
	zb4.free()

	# ---- 用例 6：档位数值表（10 条新档键 1/2/3 档的准确值——yu.gd 读取点查的就是这些键）----
	assert_float(NengLiKu.zhao(&"ci_chang_hu_bi").dang_zhi(&"fu_shu_zhi", 1), 4.0, "磁场拉速 1 档=基础 4 身位/s")
	assert_float(NengLiKu.zhao(&"ci_chang_hu_bi").dang_zhi(&"fu_shu_zhi", 2), 5.0, "磁场拉速 2 档=5")
	assert_float(NengLiKu.zhao(&"ci_chang_hu_bi").dang_zhi(&"fu_shu_zhi", 3), 6.0, "磁场拉速 3 档=6")
	assert_float(NengLiKu.zhao(&"kong_que_huan_ying").dang_zhi(&"ying_shu", 1), 2.0, "孔雀幻影数 1 档=2")
	assert_float(NengLiKu.zhao(&"kong_que_huan_ying").dang_zhi(&"ying_shu", 3), 4.0, "孔雀幻影数 3 档=4")
	assert_float(NengLiKu.zhao(&"kong_que_huan_ying").dang_zhi(&"la_ban", 3), 4.5, "孔雀引鱼圈 3 档=4.5 身位")
	assert_float(NengLiKu.zhao(&"lei_bao_zhao_huan").dang_zhi(&"ban_jing", 2), 5.0, "雷暴圈 2 档=5 身位")
	assert_float(NengLiKu.zhao(&"lei_bao_zhao_huan").dang_zhi(&"ban_jing", 3), 6.0, "雷暴圈 3 档=6 身位")
	assert_float(NengLiKu.zhao(&"tai_sui_ge_rou").dang_zhi(&"ban_jing", 1), 3.0, "太岁爆圈 1 档=3.0 身位（批次 4 岁星绽爆口径）")
	assert_float(NengLiKu.zhao(&"tai_sui_ge_rou").dang_zhi(&"ban_jing", 3), 4.0, "太岁爆圈 3 档=4.0 身位")
	assert_float(NengLiKu.zhao(&"tai_sui_ge_rou").dang_zhi(&"shu_zhi", 3), 2.0, "太岁割肉级 3 档=2.0")
	assert_float(NengLiKu.zhao(&"ji_guan_fan_jia").dang_zhi(&"si_rou_shang", 3), 1.0, "棘冠撕肉直扣 3 档=1.0")
	assert_float(NengLiKu.zhao(&"deng_li_zi_qi_she").dang_zhi(&"shu_zhi", 2), 0.45, "等离子直扣 2 档=0.45")
	assert_float(NengLiKu.zhao(&"deng_li_zi_qi_she").dang_zhi(&"shu_zhi", 3), 0.6, "等离子直扣 3 档=0.6")
	assert_float(NengLiKu.zhao(&"lei_yan_suo_ding").dang_zhi(&"si_rou_shang", 2), 0.75, "雷眼撕肉直扣 2 档=0.75")
	assert_float(NengLiKu.zhao(&"jin_shen_ji_ma").dang_zhi(&"ban_jing", 2), 1.875, "近身麻圈 2 档=1.875 身位")
	assert_float(NengLiKu.zhao(&"jin_shen_ji_ma").dang_zhi(&"ban_jing", 3), 2.25, "近身麻圈 3 档=2.25 身位")
	assert_float(NengLiKu.zhao(&"she_fa_pen_du").dang_zhi(&"fan_yao_shang", 3), 1.0, "蛇发反咬直扣 3 档=1.0")
	assert_float(NengLiKu.zhao(&"xing_chuan_bo_san").dang_zhi(&"ban_jing", 2), 1.875, "星传云半径 2 档=1.875 身位")
	assert_float(NengLiKu.zhao(&"xing_chuan_bo_san").dang_zhi(&"ban_jing", 3), 2.25, "星传云半径 3 档=2.25 身位")
	assert_float(NengLiKu.zhao(&"dian_gan_shou_qi").dang_zhi(&"chi_qu_zeng", 2), 30.0, "电感受器 2 档沿用旧表=30%")

	# ---- 用例 7：chong_zhi 复位（重开一局：计数清空、档位归零）----
	zb.chong_zhi()
	assert_eq(zb.bang_chi_tun.size(), 0, "重开应清空帮吃计数")
	assert_eq(zb.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 0, "重开档位归零")
	zb.free()
	zb3.free()

	# ---- 用例 8：读档恢复（继续游戏：恢复的帮吃被动计数从 0 重攒）----
	var zb5: Node = load("res://scripts/zhang_ben.gd").new()
	var xing_tai := XingTai.new()
	var ok: bool = zb5.zai_ru_zhong_tu({"yi_xuan": ["dian_gan_shou_qi"],
			"bei_dong_ceng": {&"dian_gan_shou_qi": 2}}, xing_tai)
	assert_eq(1 if ok else 0, 1, "读档恢复应成功（最小存档字典）")
	assert_eq(zb5.dang_qian_bei_dong_ceng(&"dian_gan_shou_qi"), 2, "读档应恢复电感受器 2 层")
	assert_eq(int(zb5.bang_chi_tun.get(&"dian_gan_shou_qi", -1)), 0, "读档应初始化计数 0（重新攒）")
	for i in 11:
		zb5.ji_tun_chi()
	assert_eq(zb5.dang_qian_bei_dong_ceng(&"dian_gan_shou_qi"), 2, "读档后吞 11 条不升层")
	zb5.ji_tun_chi()
	assert_eq(zb5.dang_qian_bei_dong_ceng(&"dian_gan_shou_qi"), 3, "读档后吞满 12 条补到 3 层")
	zb5.free()

	# ---- 收卷：退出码是唯一门禁语言 ----
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _mock_jin_hua(bian_hao: StringName) -> JinHua:
	# 最小形态 mock：neng_li_ke_yong 只比对 bian_hao，其余字段不参与装备链路
	var jh := JinHua.new()
	jh.bian_hao = bian_hao
	return jh


func _shu_cheng_zhang(_neng: NengLi, dang: int) -> void:
	cheng_zhang_ci += 1
	cheng_zhang_dang = dang


func zhuang_bei() -> void:
	zhuang_bei_ci += 1


func assert_eq(shi_ji, qi_wang: int, biao_qian: String) -> void:
	if shi_ji == qi_wang:
		passed += 1
	else:
		failed += 1
		print("FAIL: %s（期望 %s，实际 %s）" % [biao_qian, str(qi_wang), str(shi_ji)])


func assert_float(shi_ji: float, qi_wang: float, biao_qian: String) -> void:
	if is_equal_approx(shi_ji, qi_wang):
		passed += 1
	else:
		failed += 1
		print("FAIL: %s（期望 %s，实际 %s）" % [biao_qian, str(qi_wang), str(shi_ji)])
