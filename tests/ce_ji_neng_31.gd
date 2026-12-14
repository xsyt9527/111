extends Node2D
# 批次 31（2026-12-04）技能系统三连改：
#   A 常量与五类清单：SHU_ZHI 批次31 常量齐、五类清单技能全部注册在库
#   B 固定伤害：控制类（放电麻痹）与范围类（九头电网）追加「体型上限×0.2」，boss 一样吃满、不折半不缩放
#   C 五类升级强化：控制充能存储（漩涡3档连放3发）/ 伤害乘算（裂缝×1.1）/ 位移冷却（逆流×0.85+下限）/ 辅助增益（狂暴×1.15）/ 范围节奏（岁星等待×0.8）
#   D 三选一唯一升级渠道：帮吃名单收敛纯专属、池升级项优先、卡面「<技能名> · 升级」+ 分类强化文案
#   E 升级信号顶满充能：neng_li_zhuang_bei 一响，控制类充能按新档立满
# 运行：Godot --headless --path . res://tests/ce_ji_neng_31_chang_jing.tscn --quit-after 1200
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const SHU_ZHI := preload("res://scripts/shu_zhi.gd")
const NENG_LI_CHOU := preload("res://scripts/neng_li_chou.gd")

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


func _zao_yu(tixing_zhi: float, wei: Vector2) -> YuNpc:
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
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


func _pao() -> void:
	# ---- A：常量与五类清单 ----
	_dui(SHU_ZHI.KONG_FAN_GU_DING_SHANG_HAI_BEI == 0.2, "批次31：固定伤害倍率 = 体型上限 ×0.2")
	_dui(SHU_ZHI.SHENG_JI_QIANG_HUA_SHANG_XIAN == 4, "批次31：升级强化封顶 4 级")
	_dui(SHU_ZHI.SHENG_JI_SHANG_HAI_BEI == 1.1, "批次31：伤害类每级 ×1.1")
	_dui(SHU_ZHI.SHENG_JI_WEI_YI_CD_BEI == 0.85 and SHU_ZHI.WEI_YI_CD_XIA_XIAN_BEI == 0.4,
			"批次31：位移类 CD ×0.85、下限基础 ×0.4")
	_dui(SHU_ZHI.SHENG_JI_FU_ZHU_BEI == 1.15 and SHU_ZHI.FAN_WEI_PIN_LV_BEI == 0.8,
			"批次31：辅助增益 ×1.15、范围节奏 ×0.8")
	var qing_dan_zu := {
		&"KONG_ZHI_LEI": SHU_ZHI.KONG_ZHI_LEI, &"FAN_WEI_LEI": SHU_ZHI.FAN_WEI_LEI,
		&"SHANG_HAI_LEI": SHU_ZHI.SHANG_HAI_LEI, &"WEI_YI_LEI": SHU_ZHI.WEI_YI_LEI,
		&"FU_ZHU_LEI": SHU_ZHI.FU_ZHU_LEI,
	}
	var _shu_zai := true
	for ming in qing_dan_zu:
		for bian_hao in qing_dan_zu[ming]:
			if load("res://data/nengli/%s.tres" % bian_hao) == null:
				_shu_zai = false
				print("    缺注册: %s / %s" % [ming, bian_hao])
	_dui(_shu_zai, "批次31：五类清单技能全部注册在库")

	# ---- B1 控制类固定伤害：放电麻痹——普通鱼直伤通道、boss 吃满 ----
	await _qing_chang()
	var yu: Yu = await _xin_yu(5.0)
	var dian: NengLi = load("res://data/nengli/fang_dian_ma_bi.tres")
	var gu_ding := ZhangBen.ti_xing_shang_xian() * SHU_ZHI.KONG_FAN_GU_DING_SHANG_HAI_BEI
	var di_yu := _zao_yu(20.0, yu.global_position)
	var ti0 := di_yu.tixing
	yu.shi_fang_zhu_dong(dian)
	_dui(di_yu.zai_kong_zhi(), "放电麻痹：电麻照旧（主值 100 一发满条进失控）")
	_dui(absf(ti0 - di_yu.tixing - gu_ding) < 0.05,
			"放电麻痹：普通鱼追加固定伤害 = 体型上限×0.2（%.2f → %.2f）" % [ti0, di_yu.tixing])
	var boss_yu := _zao_yu(30.0, yu.global_position + Vector2(50.0, 0.0))
	boss_yu.shi_boss = true
	var b0 := boss_yu.tixing
	yu.zhu_dong_leng_que.clear()
	yu.shi_fang_zhu_dong(dian)
	_dui(absf(b0 - boss_yu.tixing - gu_ding) < 0.05,
			"放电麻痹：boss 一样吃满固定伤害（不折半不缩放）")

	# ---- B2 范围类固定伤害：九头电网命中结算追加体型上限×0.2 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var wang: NengLi = load("res://data/nengli/jiu_tou_dian_wang.tres")
	ZhangBen.zhu_dong_zu.append(wang)
	ZhangBen.zhu_dong_dang[&"jiu_tou_dian_wang"] = 1
	var wang_yu := _zao_yu(100.0, yu.position + Vector2(yu._shen_wei() * 1.5, 0.0))
	var w0 := wang_yu.tixing
	yu._shi_fang_dian_wang(wang, 1)
	yu._geng_xin_dian_wang(0.016)
	_dui(absf(w0 - wang_yu.tixing - (0.5 + ZhangBen.ti_xing_shang_xian()
			* (0.5 + SHU_ZHI.KONG_FAN_GU_DING_SHANG_HAI_BEI))) < 0.05,
			"九头电网：0.5 级数伤 + 体型加伤 0.5 + 批次31 固定伤害（%.2f → %.2f）" % [w0, wang_yu.tixing])
	yu._dian_wang_sheng_yu = 0.0

	# ---- C1 控制类充能存储：漩涡 3 档连放 3 发才进冷却 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var wof: NengLi = load("res://data/nengli/xuan_wo.tres")
	ZhangBen.zhu_dong_dang[&"xuan_wo"] = 3
	var lian_fang := true
	for i in 2:
		if not yu.shi_fang_zhu_dong(wof):
			lian_fang = false
		yu._xuan_wo_sheng_yu = 0.0  # 掐漩涡窗口：下一发立即可放
	_dui(lian_fang, "控制类 3 档：前 2 发连放成功（充能消耗）")
	_dui(yu.leng_que_sheng(&"xuan_wo") <= 0.0, "连放期间不进冷却")
	_dui(yu.chong_neng_sheng(&"xuan_wo") == 1, "充能 3 → 1")
	if not yu.shi_fang_zhu_dong(wof):
		lian_fang = false
	yu._xuan_wo_sheng_yu = 0.0
	_dui(lian_fang, "第 3 发也成功（可连放 N+1 次）")
	_dui(yu.leng_que_sheng(&"xuan_wo") > 0.0, "最后一发进入冷却")
	_dui(yu.chong_neng_sheng(&"xuan_wo") == 0, "进冷却时充能清零")
	yu._geng_xin_zhu_dong(999.0)
	_dui(yu.leng_que_sheng(&"xuan_wo") <= 0.0, "冷却归零")
	_dui(yu.chong_neng_sheng(&"xuan_wo") == 3, "冷却归零按当前档回满 3 发")

	# ---- C2 伤害类乘算：裂缝（3 档专属伤害技）档 2 基础伤 ×1.1 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	ZhangBen.zhu_dong_dang[&"kong_jian_lie_feng"] = 2
	var a := _zao_yu(100.0, yu.global_position + Vector2(400.0, 0.0))
	var a0 := a.tixing
	yu._zhuan_shu_shang_npc(a, 10.0, 0.0, 0.0, true, &"kong_jian_lie_feng")
	var diao2 := a0 - a.tixing
	ZhangBen.zhu_dong_dang[&"kong_jian_lie_feng"] = 1
	var b := _zao_yu(100.0, yu.global_position + Vector2(800.0, 0.0))
	var b1 := b.tixing
	yu._zhuan_shu_shang_npc(b, 10.0, 0.0, 0.0, true, &"kong_jian_lie_feng")
	var diao1 := b1 - b.tixing
	_dui(absf((diao2 - diao1) - 1.0) < 0.02,
			"伤害类升级：档 2 基础伤 ×1.1（同级伤害差 = 10×0.1，%.2f vs %.2f）" % [diao2, diao1])

	# ---- C3 位移类冷却：逆流闪避档 2 CD = 档位值 ×0.85，档 4 不低于基础 ×0.4 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var ni: NengLi = load("res://data/nengli/ni_liu_shan_bi.tres")
	ZhangBen.zhu_dong_dang[&"ni_liu_shan_bi"] = 2
	yu.shi_fang_zhu_dong(ni)
	var cd2 := yu.leng_que_sheng(&"ni_liu_shan_bi")
	_dui(cd2 > 0.0 and absf(cd2 - ni.dang_zhi(&"leng_que", 2) * SHU_ZHI.SHENG_JI_WEI_YI_CD_BEI) < 0.01,
			"位移类升级：逆流档 2 冷却 = 档位值 ×0.85（%.2f）" % cd2)
	ZhangBen.zhu_dong_dang[&"ni_liu_shan_bi"] = 4
	yu.zhu_dong_leng_que.clear()
	yu._ni_liu_sheng_yu = 0.0
	yu.shi_fang_zhu_dong(ni)
	var cd4 := yu.leng_que_sheng(&"ni_liu_shan_bi")
	_dui(cd4 >= ni.dang_zhi(&"leng_que", 1) * SHU_ZHI.WEI_YI_CD_XIA_XIAN_BEI - 0.001,
			"位移类：档 4 冷却不低于基础 ×0.4（%.2f）" % cd4)

	# ---- C4 辅助类增益：狂暴四咬档 3 = 基础 ×1.15²，时长不乘 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var kuang: NengLi = load("res://data/nengli/kuang_bao_si_yao.tres")
	ZhangBen.zhu_dong_dang[&"kuang_bao_si_yao"] = 3
	yu._shi_fang_kuang_bao(kuang, 3)
	var qi_wang := kuang.shu_zhi * pow(SHU_ZHI.SHENG_JI_FU_ZHU_BEI, 2.0)
	_dui(absf(yu._kuang_bao_bei_lv - qi_wang) < 0.01,
			"辅助类升级：狂暴档 3 增益 = 基础 ×1.15²（%.2f）" % yu._kuang_bao_bei_lv)
	_dui(absf(yu._kuang_bao_sheng_yu - kuang.dang_zhi(&"chi_xu", 3)) < 0.01, "辅助类：时长不乘增益倍率")

	# ---- C5 范围类节奏：岁星绽爆等待 ×0.8/级 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	ZhangBen.dang_qian_ti_xing = 5.0
	yu.scale = yu._ti_xing_vector()
	yu.dang_qian_jiao = 0.0  # 朝右掷
	var ts: NengLi = load("res://data/nengli/tai_sui_ge_rou.tres")
	ZhangBen.zhu_dong_dang[&"tai_sui_ge_rou"] = 2
	var fang_chu: bool = yu._shi_fang_tai_sui_ge_rou(ts, 2)
	_dui(fang_chu, "太岁割肉：档 2 可割")
	_dui(absf(yu._tai_sui_deng - 1.5 * SHU_ZHI.FAN_WEI_PIN_LV_BEI) < 0.01,
			"范围类升级：绽爆等待档 2 = 1.5×0.8 = 1.2s（%.2f）" % yu._tai_sui_deng)
	yu._tai_sui_sheng_yu = 0.0
	if yu._tai_sui_rou != null and is_instance_valid(yu._tai_sui_rou):
		yu._tai_sui_rou.queue_free()

	# ---- D1 唯一升级渠道：帮吃名单收敛纯专属 ----
	var zb_lei: GDScript = load("res://scripts/zhang_ben.gd")
	_dui(not zb_lei.BANG_CHI_12.has(&"dian_gan_shou_qi"), "批次31：电感受器（通用技）撤出吞食名单")
	var quan_zhuan := true
	for bb in zb_lei.BANG_CHI_12:
		var zn := load("res://data/nengli/%s.tres" % bb) as NengLi
		if zn == null or not zn.shi_zhuan_shu():
			quan_zhuan = false
	_dui(quan_zhuan, "吞食名单只剩专属技——通用技唯一升档渠道 = 三选一")

	# ---- D2 池升级项优先：已拥有未满档技能先占卡 ----
	var chi: Array[NengLi] = []
	for bb in [&"xuan_wo", &"you_er_qi_pao", &"ni_liu_shan_bi", &"kuang_bao_si_yao", &"ruo_dian_dong_cha"]:
		chi.append(load("res://data/nengli/%s.tres" % bb) as NengLi)
	var sheng_dang := {&"xuan_wo": 1, &"you_er_qi_pao": 1}
	var pai: Array = NENG_LI_CHOU.chou_san_zhang(chi, &"", false, RandomNumberGenerator.new(), sheng_dang, {})
	var bao_kuo := 0
	for neng in pai:
		if neng.bian_hao == &"xuan_wo" or neng.bian_hao == &"you_er_qi_pao":
			bao_kuo += 1
	_dui(pai.size() == 3 and bao_kuo == 2, "三选一：已拥有未满档的 2 条优先占卡（第 3 张才是新技能）")
	var pai_old: Array = NENG_LI_CHOU.chou_san_zhang(chi, &"", false, RandomNumberGenerator.new())
	_dui(pai_old.size() == 3, "旧口径（不传账本）仍抽 3 张，行为兼容")

	# ---- D3 卡面：升级卡「<技能名> · 升级」+ 分类强化文案 ----
	var dan: Node = load("res://scripts/neng_li_dan_chuang.gd").new()
	var xw: NengLi = load("res://data/nengli/xuan_wo.tres")
	_dui(dan._ka_mian_ming_cheng(xw) == xw.ming_zi, "未拥有的技能卡面保持原名")
	ZhangBen.zhu_dong_dang[&"xuan_wo"] = 1
	_dui(dan._ka_mian_ming_cheng(xw) == "%s · 升级" % xw.ming_zi, "已拥有未满档 → 卡面「<技能名> · 升级」")
	var wen: String = dan._miao_shu_wen_an(xw)
	_dui(wen.contains("升级强化") and wen.contains("控制充能"), "升级卡说明带分类强化文案（漩涡 → 控制充能 +1）")
	var pai2: Array = NENG_LI_CHOU.chou_san_zhang(chi, &"", false, RandomNumberGenerator.new(),
			ZhangBen.zhu_dong_dang, {})
	var sheng_ka := false
	for neng in pai2:
		if neng.bian_hao == &"xuan_wo":
			sheng_ka = true
	_dui(sheng_ka, "池优先吃真实账本：ZhangBen.zhu_dong_dang 里的未满档技能优先入选")
	ZhangBen.zhu_dong_dang.erase(&"xuan_wo")
	dan.free()

	# ---- E 升级信号顶满充能 ----
	await _qing_chang()
	yu = await _xin_yu(5.0)
	var dian2: NengLi = load("res://data/nengli/fang_dian_ma_bi.tres")
	yu.shi_fang_zhu_dong(dian2)
	_dui(yu.chong_neng_sheng(&"fang_dian_ma_bi") == 0, "基础档 1 发即进冷却、充能清零")
	ZhangBen.zhu_dong_dang[&"fang_dian_ma_bi"] = 2
	ZhangBen.neng_li_zhuang_bei.emit(load("res://data/nengli/fang_dian_ma_bi.tres"), 2)
	_dui(yu.chong_neng_sheng(&"fang_dian_ma_bi") == 2, "升级换装瞬间按新档顶满充能（1 → 2 发）")
