extends Node2D
# 批次 64（2026-12-07）Boss 韧性通道测试（场景模式，无 Main 依赖；状态机节拍与模拟战手动喂）
#   A 启用与常量：乌贼/利维坦接入；鲸鲨/普通 NPC 不接入；阈值/时长/无减伤（批次 68）/加成/压迫倍率钉死
#   B 韧性积攒（乌贼）：按玩家伤害精确积攒、积满即霸体且清零、霸体期间冻结、
#     压迫倍率（移速/冷却）生效、韧性条已挂载
#   C 霸体→易伤→磨血循环（利维坦）：15s 倒计时自动破韧、霸体无减伤 ×1.0（批次 68 用户口径：不保护 boss）、
#     易伤加成 ×1.5、3s 后回磨血清零、第二轮再积满（循环可重复，信号序列 1→2→0→1）
#   D 通道只认「启用 boss × 玩家伤害」：普通 NPC 无韧性；鲸鲨不接入；
#     lai_yuan=null（调度结算/船招）不吃减伤不积韧
#   E 击杀路径：霸体态无减伤不豁免击杀（批次 68：打穿败退线照样死并发信号）；无伤判定不被韧性触碰；
#     逐口珍珠在霸体态照掉（400 口大样本）
#   F 模拟战斗时长：0.5s/口可控咬击（真实 ZhanDou 公式；走位折算 磨血 0.75 / 霸体 0.45 / 易伤 0.9，
#     以批次52 记录「无韧性 20~40s」标定）：批次 68 霸体无减伤后乌贼/利维坦 TTK 落 36~48s
#     （实测锚定 ~41.5/42.0s，旧减伤口径 60~90s 退役）、对照组（无韧性）<45s、
#     韧性 TTK 至少比对照多 8s（实测 ~+11s）、战中真实转过霸体与易伤
#   G 无尽 boss 层接线：wu_jin_chao 复用乌贼/利维坦同脚本（自动生效）；层系数血池下阈值同步缩放
#   H 源码钉死：通道挂基类 shou_dao_yao_ji 入口、_process 节拍接入、乌贼/利维坦压迫口、
#     追击/冲锋提速口、韧性条内嵌类、信号发射
# 运行：Godot --headless --path . res://tests/ce_ren_xing_tong_dao.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const WU_ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const WU_ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const LI_WEI_TAN_JIAO_BEN := preload("res://scripts/shen_yuan_li_wei_tan.gd")
const LI_WEI_TAN_YU_ZHONG := preload("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
const SHA_YU_YU_ZHONG := preload("res://data/yuzhong/fen_yu.tres")
const QI_YU := preload("res://data/yuzhong/qi_yu.tres")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")

var passed := 0
var failed := 0
var _wan: Yu = null


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确数值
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


func _xin_wu_zei(xue_bei := 1.0) -> Node2D:
	# 直造一只大王乌贼：血池 = 上限×45（99 级 → 4500），关 AI/关自然帧，数值断言确定性
	var zei := YU_NPC_CHANGJING.instantiate()
	zei.set_script(WU_ZEI_JIAO_BEN)
	zei.yu_zhong = WU_ZEI_YU_ZHONG
	zei.wan_jia = _wan
	zei.ai_kai_qi = false
	zei.process_mode = Node.PROCESS_MODE_DISABLED  # 节拍/伤害全手动喂：自然帧不掺数据
	zei.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(float(ZhangBen.ti_xing_shang_xian())) * xue_bei, 0, 0)
	zei.global_position = Vector2(1200.0, 400.0)
	add_child(zei)
	return zei


func _xin_li_wei_tan() -> Node2D:
	# 直造一只利维坦：血池 = 上限×60×等级档（99 级 → 14880）
	var zei := YU_NPC_CHANGJING.instantiate()
	zei.set_script(LI_WEI_TAN_JIAO_BEN)
	zei.yu_zhong = LI_WEI_TAN_YU_ZHONG
	zei.wan_jia = _wan
	zei.ai_kai_qi = false
	zei.process_mode = Node.PROCESS_MODE_DISABLED
	zei.rng.seed = 64002
	zei.zai_ru_ti_xing(LI_WEI_TAN_JIAO_BEN.chu_sheng_xue(
			float(ZhangBen.ti_xing_shang_xian()), ZhangBen.deng_ji, 0), 0, 0)
	zei.global_position = Vector2(1200.0, 800.0)
	add_child(zei)
	return zei


func _xin_putong_yu(zhong, shi_boss := false) -> Node2D:
	var yu := YU_NPC_CHANGJING.instantiate()
	yu.yu_zhong = zhong
	yu.shi_boss = shi_boss
	yu.ai_kai_qi = false
	yu.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(yu)
	return yu


func _ji_man_ba_ti(zei: Node2D) -> void:
	# 一次大口喂满韧性（磨血态全额落血 → 积满 → 进霸体）
	zei.shou_dao_yao_ji(zei.ren_xing_man_zhi() + 10.0, _wan)


func _mo_ni_zhan(boss: Node2D, wan: Yu) -> Array:
	# 可控输入模拟战：0.5s/口（YAO_JI_LENG_QUE 口径）按 ZhanDou 真实公式咬 boss；
	# 走位折算系数按状态给（磨血 0.75 / 霸体 0.45 / 易伤 0.9）——这是「压迫期玩家被迫多躲」的标定，
	# 标定依据：批次52 实测无韧性 TTK 20~40s，本模拟无韧性基线 ≈34s 落在记录带内（见 F5）。
	# 返回 [TTK 秒, 是否转过霸体, 是否转过易伤]；boss 技能冷却在夹具里顶满（只算咬击模型）。
	var t := 0.0
	var jian_ba := false
	var jian_yi := false
	while not boss.si_le and t < 200.0:
		var shang := ZhanDou.yao_ji_shang_hai(float(wan.tixing), boss.tixing, float(wan.zui_ba))
		var zhe := 0.75
		if boss.ren_xing_zhuang_tai == 1:
			zhe = 0.45
			jian_ba = true
		elif boss.ren_xing_zhuang_tai == 2:
			zhe = 0.9
			jian_yi = true
		boss.shou_dao_yao_ji(shang * zhe, wan)
		if boss.si_le:
			t += 0.5
			break
		boss._process(0.5)
		t += 0.5
	return [t, jian_ba, jian_yi]


func _pao() -> void:
	# —— 场地：玩家（高等级）——
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 99  # 上限 100 → 乌贼血池 4500（×45）/ 利维坦血池 14880（×60×2.48 等级档）
	ZhangBen.dang_qian_ti_xing = 100.0
	_wan = load("res://scenes/Yu.tscn").instantiate()
	_wan.position = Vector2(200.0, 400.0)  # 距乌贼 1000px：>900 不触发三招、<1382 不触发游走
	_wan.zi_dong_yao_ji = false
	_wan.wudi = true  # boss 咬玩家免疫：模拟战只算玩家咬 boss 单向
	_wan._fu_chong_li_chang = true
	add_child(_wan)
	await get_tree().physics_frame
	_wan.scale = _wan._ti_xing_vector()

	# ================= A：启用与常量 =================
	var w_a := _xin_wu_zei()
	var l_a := _xin_li_wei_tan()
	_dui(is_equal_approx(YuNpc.REN_XING_MAN_BI, 0.10), "A1：韧性阈值 = 出场血池 ×10%")
	_dui(is_equal_approx(YuNpc.BA_TI_MIAO, 15.0), "A2：霸体持续 15 秒")
	_dui(is_equal_approx(YuNpc.BA_TI_JIAN_SHANG, 1.0),
			"A3：霸体无减伤（批次 68 用户口径「不要保护 boss」：受伤 ×1.0）")
	_dui(is_equal_approx(YuNpc.YI_SHANG_MIAO, 3.0), "A4：易伤窗口 3 秒")
	_dui(is_equal_approx(YuNpc.YI_SHANG_JIA_CHENG, 1.5), "A5：易伤加成 +50%（受伤 ×1.5）")
	_dui(is_equal_approx(YuNpc.BA_TI_SU_BEI, 1.3), "A6：霸体压迫移速 ×1.3")
	_dui(is_equal_approx(YuNpc.BA_TI_CD_BEI, 1.35), "A7：霸体压迫出招节奏 ×1.35")
	_dui(w_a._ren_xing_qi_yong(), "A8：大王乌贼接入韧性通道")
	_dui(l_a._ren_xing_qi_yong(), "A9：深渊利维坦接入韧性通道")
	var qi_yu := _xin_putong_yu(QI_YU)
	_dui(not qi_yu._ren_xing_qi_yong(), "A10：普通 NPC 不接入（无韧性）")
	var sha_yu := _xin_putong_yu(SHA_YU_YU_ZHONG, true)
	_dui(not sha_yu._ren_xing_qi_yong(), "A11：鲸鲨（非双 boss）不接入")
	_dui(is_equal_approx(w_a.ren_xing_man_zhi(), w_a.tixing_chu_shi * 0.10),
			"A12：阈值随出场血池缩放（4500 → 450）")

	# ================= B：韧性积攒（乌贼） =================
	var w_b := _xin_wu_zei()
	_dui(w_b.ren_xing == 0.0 and w_b.ren_xing_zhuang_tai == 0, "B1：出场韧性为 0、磨血态")
	w_b.shou_dao_yao_ji(200.0, _wan)
	_dui(is_equal_approx(w_b.ren_xing, 200.0) and w_b.ren_xing_zhuang_tai == 0,
			"B2：磨血态按玩家伤害精确积攒（200 → 200）")
	w_b.shou_dao_yao_ji(300.0, _wan)  # 500 ≥ 450：积满
	_dui(w_b.ren_xing_zhuang_tai == 1, "B3：韧性积满即进霸体（500 ≥ 450）")
	_dui(w_b.ren_xing == 0.0, "B4：进霸体时韧性清零")
	_dui(is_equal_approx(w_b.tixing, 4500.0 - 500.0), "B5：积攒咬击全额落血（磨血态无减伤）")
	var qian: float = w_b.tixing
	w_b.shou_dao_yao_ji(100.0, _wan)
	_dui(absf(qian - w_b.tixing - 100.0) < 0.01, "B6：霸体不减伤（批次 68：100 伤害实落 100）")
	_dui(w_b.ren_xing == 0.0, "B7：霸体期间韧性冻结不积攒")
	_dui(is_equal_approx(w_b.ren_xing_su_bei(), 1.3) and is_equal_approx(w_b._ren_xing_cd_jia(), 1.35),
			"B8：霸体压迫倍率就位（移速 ×1.3 / 出招 ×1.35）")
	# B9 出招加速行为对照：同 13.5s 冷却喂 10s——磨血剩 3.5、霸体基本清零（fresh 实例保磨血态）
	var w_b9 := _xin_wu_zei()
	w_b9._mo_zhi_cd = 13.5
	w_b9._heng_sao_cd = 999.0
	w_b9._chan_wo_cd = 999.0
	w_b9._geng_xin_ji_neng(10.0)
	_dui(absf(w_b9._mo_zhi_cd - 3.5) < 0.01, "B9：磨血态冷却正常恢复（13.5-10=3.5）")
	_ji_man_ba_ti(w_b)  # w_b 已在霸体（B3 积满）：本口全额落血（批次 68 无减伤），状态不动
	w_b._mo_zhi_cd = 13.5
	w_b._geng_xin_ji_neng(10.0)
	_dui(w_b._mo_zhi_cd < 0.01, "B10：霸体出招节奏 ×1.35（13.5 冷却 10s 基本清零）")
	_dui(w_b._ren_xing_tiao != null and is_instance_valid(w_b._ren_xing_tiao)
			and w_b._ren_xing_tiao.mu_biao == w_b, "B11：韧性条已挂载并绑定 boss")

	# ================= C：霸体→易伤→磨血循环（利维坦） =================
	var l_c := _xin_li_wei_tan()
	var ri_zhi: Array[int] = []
	l_c.ren_xing_bian_hua.connect(func(z: int) -> void: ri_zhi.append(z))
	var man: float = l_c.ren_xing_man_zhi()  # 14880 × 0.10 = 1488
	_dui(is_equal_approx(man, 1488.0), "C1：利维坦阈值 = 1488（14880×10%）")
	_dui(is_equal_approx(l_c.ren_xing_su_bei(), 1.0) and is_equal_approx(l_c._ren_xing_cd_jia(), 1.0),
			"C2：磨血态无压迫倍率")
	l_c.shou_dao_yao_ji(man * 0.5, _wan)
	_dui(l_c.ren_xing_zhuang_tai == 0 and is_equal_approx(l_c.ren_xing, man * 0.5),
			"C3：磨血积攒一半（744/1488）")
	_ji_man_ba_ti(l_c)
	_dui(l_c.ren_xing_zhuang_tai == 1, "C4：积满进霸体")
	l_c._geng_ren_xing(14.0)
	_dui(l_c.ren_xing_zhuang_tai == 1, "C5：霸体 14s 未满仍霸体")
	l_c._geng_ren_xing(1.0)
	_dui(l_c.ren_xing_zhuang_tai == 2 and is_equal_approx(l_c._yi_shang_sheng_yu, 3.0),
			"C6：霸体 15s 到点自动破韧进易伤")
	qian = l_c.tixing
	l_c.shou_dao_yao_ji(100.0, _wan)
	_dui(absf(qian - l_c.tixing - 150.0) < 0.01, "C7：易伤加成生效（100 伤害实落 150）")
	l_c._geng_ren_xing(3.0)
	_dui(l_c.ren_xing_zhuang_tai == 0 and l_c.ren_xing == 0.0, "C8：易伤 3s 走完回磨血、韧性清零")
	_ji_man_ba_ti(l_c)
	_dui(l_c.ren_xing_zhuang_tai == 1, "C9：第二轮积满再进霸体（循环可重复）")
	_dui(ri_zhi.size() == 4 and ri_zhi[0] == 1 and ri_zhi[1] == 2 and ri_zhi[2] == 0 and ri_zhi[3] == 1,
			"C10：状态切换信号序列 1→2→0→1")
	_dui(l_c._ben_ti_ming_zhong == false, "C11：整轮韧性循环不触碰无伤判定（boss 未咬中玩家）")

	# ================= D：通道只认「启用 boss × 玩家伤害」 =================
	qi_yu.tixing = 200.0
	qi_yu.tixing_chu_shi = 200.0
	qi_yu.shou_dao_yao_ji(100.0, _wan)
	_dui(is_equal_approx(qi_yu.tixing, 100.0) and qi_yu.ren_xing == 0.0 and qi_yu.ren_xing_zhuang_tai == 0,
			"D1：普通 NPC 无韧性：伤害全额、状态不变")
	sha_yu.zai_ru_ti_xing(4500.0, 0, 0)  # 载荷须在 add_child 前喂：这里已入树，直接落血池口径
	sha_yu.tixing = 4500.0
	sha_yu.tixing_chu_shi = 4500.0
	sha_yu.shou_dao_yao_ji(300.0, _wan)
	_dui(sha_yu.ren_xing == 0.0 and sha_yu.ren_xing_zhuang_tai == 0
			and is_equal_approx(sha_yu.tixing, 4500.0 - 300.0),
			"D2：鲸鲨（启用外 boss）不积韧不减伤")
	var w_d := _xin_wu_zei()
	w_d.shou_dao_yao_ji(300.0, null)  # 调度结算口径：lai_yuan=null
	_dui(w_d.ren_xing == 0.0 and is_equal_approx(w_d.tixing, 4500.0 - 300.0),
			"D3：lai_yuan=null（调度/船招）不吃韧性不积韧")
	_ji_man_ba_ti(w_d)  # 进霸体
	var qian_d: float = w_d.tixing
	w_d.shou_dao_yao_ji(100.0, null)
	_dui(is_equal_approx(w_d.tixing, qian_d - 100.0),
			"D4：null 来源全额落血（批次 68 霸体通道不碰伤害倍率，玩家源同样全额）")

	# ================= E：击杀路径与无伤判定 =================
	var w_e := _xin_wu_zei()
	var ji_dao := [0]  # GDScript lambda 按值捕获局部量：计数用数组引用，闭包内自增才可见
	w_e.ji_bai_xin_hao.connect(func() -> void: ji_dao[0] += 1)
	var bai_xian: float = w_e._boos_bai_ti_xian()  # 4500×0.25 = 1125
	w_e.tixing = bai_xian + 5.0
	w_e.shou_dao_yao_ji(20.0, _wan)
	_dui(w_e.si_le and ji_dao[0] == 1, "E1：败退判定照旧——玩家一口打穿败退线即击杀发信号")
	var w_e2 := _xin_wu_zei()
	var ji_dao2 := [0]
	w_e2.ji_bai_xin_hao.connect(func() -> void: ji_dao2[0] += 1)
	_ji_man_ba_ti(w_e2)  # 霸体态（批次 68：无减伤）
	w_e2.tixing = w_e2._boos_bai_ti_xian() + 10.0
	w_e2.shou_dao_yao_ji(6.0, _wan)  # 全额实落 6
	_dui(not w_e2.si_le and ji_dao2[0] == 0, "E2：霸体态 +10 余量吃 6 点仍存活（败退判定按实落血算）")
	w_e2.shou_dao_yao_ji(20.0, _wan)  # 全额实落 20 → 越线
	_dui(w_e2.si_le and ji_dao2[0] == 1, "E3：霸体态照常按落血击杀（无豁免也无阻挠）")
	var zhen := get_node_or_null("/root/ZhenZhu")
	var zhen_qian := int(CunDang.zhen_zhu_shu)
	var w_e4 := _xin_wu_zei()
	_ji_man_ba_ti(w_e4)
	for i in 400:
		w_e4.shou_dao_yao_ji(1.0, _wan)  # 霸体态 400 口：批次 68 无减伤，改喂 1.0/口（400 总伤 < 败退线余量，保不误杀）
	_dui(w_e4.ren_xing_zhuang_tai == 1 and not w_e4.si_le, "E4：400 口霸体态期间状态稳定不误击杀")
	_dui(zhen != null and int(CunDang.zhen_zhu_shu) > zhen_qian,
			"E5：逐口珍珠在霸体态照掉（5%/口 × 400 口大样本，全空概率 ≈2e-9）")

	# ================= F：模拟战斗时长（批次 68 霸体无减伤后实测 41~42s，容差 36~48；旧减伤口径 60~90s 已退役） =================
	var w_f := _xin_wu_zei()
	for cd in ["_mo_zhi_cd", "_heng_sao_cd", "_chan_wo_cd"]:
		w_f.set(cd, 999.0)  # 技能顶满冷却：模拟战只算咬击模型
	var jie_f := _mo_ni_zhan(w_f, _wan)
	var ttk_f := float(jie_f[0])
	print("  [模拟] 乌贼 TTK = %.1fs（霸体 %s / 易伤 %s）" % [ttk_f, str(jie_f[1]), str(jie_f[2])])
	_dui(ttk_f >= 36.0 and ttk_f <= 48.0,
			"F1：乌贼模拟 TTK %.1fs 落 36~48s（批次 68 实测锚定：霸体无减伤后从 60~90s 缩到 ~41.5s，注释说明用户口径「不要保护 boss」）" % ttk_f)
	_dui(bool(jie_f[1]) and bool(jie_f[2]), "F2：乌贼战中真实转过霸体与易伤（三段节奏真实发生）")
	var l_f := _xin_li_wei_tan()
	for cd in ["_chong_cd", "_wei_sao_cd"]:
		l_f.set(cd, 999.0)
	var jie_l := _mo_ni_zhan(l_f, _wan)
	var ttk_l := float(jie_l[0])
	print("  [模拟] 利维坦 TTK = %.1fs（霸体 %s / 易伤 %s）" % [ttk_l, str(jie_l[1]), str(jie_l[2])])
	_dui(ttk_l >= 36.0 and ttk_l <= 48.0,
			"F3：利维坦模拟 TTK %.1fs 落 36~48s（批次 68 实测锚定：霸体无减伤后从 60~90s 缩到 ~42.0s）" % ttk_l)
	_dui(bool(jie_l[1]) and bool(jie_l[2]), "F4：利维坦战中真实转过霸体与易伤")
	var dui_zhao := _xin_putong_yu(SHA_YU_YU_ZHONG, true)
	dui_zhao.zai_ru_ti_xing(4500.0, 0, 0)  # 载荷须在 add_child 前喂：这里已入树，直接落血池口径
	dui_zhao.tixing = 4500.0
	dui_zhao.tixing_chu_shi = 4500.0
	var t_d := 0.0
	while dui_zhao.tixing > dui_zhao.tixing_chu_shi * 0.25 and t_d < 150.0:
		var shang_d := ZhanDou.yao_ji_shang_hai(float(_wan.tixing), dui_zhao.tixing, float(_wan.zui_ba))
		dui_zhao.shou_dao_yao_ji(shang_d * 0.75, _wan)
		if dui_zhao.tixing <= dui_zhao.tixing_chu_shi * 0.25:
			t_d += 0.5
			break
		dui_zhao._process(0.5)
		t_d += 0.5
	print("  [模拟] 无韧性对照（25%% 败退线口径）= %.1fs（批次52 记录带 20~40s 标定）" % t_d)
	_dui(t_d > 0.0 and t_d < 45.0, "F5：无韧性对照 %.1fs < 45s（对齐批次52 记录 20~40s）" % t_d)
	_dui(ttk_f >= t_d + 8.0 and ttk_l >= t_d + 8.0,
			"F6：韧性通道仍在拖慢击杀（批次 68 霸体无减伤后拖长幅度收窄：≥对照 +8s，实测 ~+11s；对照 %.1fs）" % t_d)

	# ================= G：无尽 boss 层接线 =================
	var yuan := FileAccess.get_file_as_string("res://scripts/wu_jin_chao.gd")
	_dui(yuan.contains("ZEI_JIAO_BEN := preload(\"res://scripts/da_wang_wu_zei.gd\")"),
			"G1：无尽 boss 层乌贼复用同脚本（韧性自动生效）")
	_dui(yuan.contains("LI_JIAO_BEN := preload(\"res://scripts/shen_yuan_li_wei_tan.gd\")"),
			"G2：无尽 boss 层利维坦复用同脚本（韧性自动生效）")
	var w_g := _xin_wu_zei(2.0)  # 层系数 ×2 血池
	_dui(is_equal_approx(w_g.ren_xing_man_zhi(), 900.0),
			"G3：层系数血池（×2 → 9000）下阈值同步缩放 900")

	# ================= H：源码钉死 =================
	var ji_yuan := FileAccess.get_file_as_string("res://scripts/yu_npc.gd")
	_dui(ji_yuan.contains("if shi_boss and _ren_xing_qi_yong() and lai_yuan != null"),
			"H1：韧性通道挂在基类 shou_dao_yao_ji 伤害结算入口")
	_dui(ji_yuan.contains("_geng_ren_xing(delta)"), "H2：_process 的 shi_boss 分支接入通道节拍")
	_dui(ji_yuan.contains("class RenXingTiao"), "H3：韧性条内嵌类就位（HUD 一致口径程序绘制）")
	_dui(ji_yuan.contains("ren_xing_su_bei() * delta"), "H4：霸体追击提速口接在追击位移上")
	var yuan_rx := FileAccess.get_file_as_string("res://scripts/yu_ren_xing_ku.gd")
	_dui(yuan_rx.contains("ren_xing_bian_hua.emit"), "H5：状态切换信号发射（批次86 实现搬 yu_ren_xing_ku.gd，信号本体留 yu_npc）")
	_dui(FileAccess.get_file_as_string("res://scripts/da_wang_wu_zei.gd")
			.contains("var cd_jia := _ren_xing_cd_jia()"), "H6：乌贼三招共用霸体出招加速口")
	_dui(FileAccess.get_file_as_string("res://scripts/shen_yuan_li_wei_tan.gd")
			.contains("cd_jia *= _ren_xing_cd_jia()"), "H7：利维坦冷却与霸体压迫相乘（可叠狂暴档）")
	_dui(FileAccess.get_file_as_string("res://scripts/shen_yuan_li_wei_tan.gd")
			.contains("CHONG_SU_BEI * ren_xing_su_bei()"), "H8：利维坦冲锋提速口就位")
