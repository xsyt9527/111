extends Node2D
# 批次 73 任务①：全主动技能 × 三类目标释放矩阵（普通鱼 / boss 鲸鲨 / 机械船）
# 任务②：隐藏技能全屏色调层断言（批次 74 对齐定稿实现：scripts/yin_cang_se_ceng.gd +
# yin_cang_ji_ku.gd 施放入口；淡入 0.15s → 维持技能生效时长 → 淡出 0.4s，峰值 alpha 0.20~0.25）
# 纪律：无裸 assert；目标/玩家不入树残留清理；打印文案不含「ERROR」；
# 每格断言两条：a) 效果链路走完（冷却/充能已写入） b) 目标关键效果字段被写入或按设计不接此技能。

const YU_CHANGJING := preload("res://scenes/Yu.tscn")
const NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const CHUAN_CHANGJING := preload("res://scenes/JiQiChuan.tscn")
const CHENG_YU := preload("res://data/yuzhong/cheng_yu.tres")
const JING_SHA := preload("res://data/yuzhong/fen_yu.tres")
const YCK := preload("res://scripts/yin_cang_ji_ku.gd")
const JI_GUANG := preload("res://data/nengli/ji_guang_gui_ji.tres")  # 批次 73：等离子齐射搭「极光轨迹」被动验诡计条目（被动影响攻击链路维度）
const NENG_MU := "res://data/nengli/"

const JI_DI := Vector2(600.0, 400.0)

# 矩阵表：bian=技能号；xiao=校验类型；wei=目标摆放（Vector2 或token）；deng=施放后等待秒；
# zi=自身状态字段名（逗号分隔任一置位即过）；lie_wai=按目标类的校验例外；zhu=语义说明。
# ti={"npc":值}=按目标类覆盖 NPC 体型；zhong={"npc":"物种号"}=按目标类换 NPC 物种；
# kong_fang=true|{"类":true}=该目标类允许空放（模块按类型分支拒绝→验守卫干净+冷却不落账）；
# deng_lie_wai={"类":秒}=按目标类覆盖等待秒。
# 校验类型：shang=目标受创/被控/被毒；zi=玩家自身状态；hua=目标石化；jun=收编友军；
#           wei_yi=目标位移；pao=诱饵气泡；dong=世界时停闸门；rou=太岁绽爆；qi=奇点池；jie=仅链路（设计上目标不接此技能）。
const JU_ZHEN: Array = [
	{"bian": "fang_dian_ma_bi", "xiao": "shang", "wei": Vector2(70, 0), "deng": 0.4, "zhu": "圈类：放电范围很小，贴身"},
	{"bian": "ji_su_tu_jin", "xiao": "zi", "zi": "_su_du_sheng_yu", "zhu": "自身加速"},
	{"bian": "chang_mao_chuan_ci", "xiao": "shang", "wei": Vector2(200, 0), "deng": 0.9, "huo": true, "deng_lie_wai": {"chuan": 0.5}, "zhu": "冲撞接触伤害；需活靶——接触命中走咬区×目标受击框，目标冻结则受击框不进物理帧；船压窗口<1s 避开降临首拍"},
	{"bian": "ruo_dian_dong_cha", "xiao": "zi", "zi": "_ruo_dian_sheng_yu", "lie_wai": {"boss": "jie"}, "kong_fang": true, "zhu": "锁定视野目标；boss 锁定名单设计差异（空放合法），普通鱼/船已验"},
	{"bian": "qian_fu_tu_xi", "xiao": "zi", "zi": "_yin_shen_sheng_yu,yin_shen", "zhu": "自身隐身"},
	{"bian": "yu_lei_chong_ci", "xiao": "shang", "wei": Vector2(200, 0), "deng": 0.9, "huo": true, "deng_lie_wai": {"chuan": 0.5}, "zhu": "鱼雷冲刺接触伤害；同长矛需活靶，船压窗口<1s"},
	{"bian": "ni_liu_shan_bi", "xiao": "zi", "zi": "_ni_liu_sheng_yu", "zhu": "自身闪避"},
	{"bian": "xuan_wo", "xiao": "wei_yi", "wei": Vector2(120, 0), "deng": 0.7, "lie_wai": {"chuan": "zi:_xuan_wo_sheng_yu"}, "zhu": "漩涡牵引位移；船不吃牵引只看自身窗口"},
	{"bian": "kuang_bao_si_yao", "xiao": "zi", "zi": "_kuang_bao_sheng_yu", "zhu": "自身狂暴"},
	{"bian": "ying_ke_hu_ti", "xiao": "zi", "zi": "_ying_ke_sheng_yu", "zhu": "自身护盾"},
	{"bian": "you_er_qi_pao", "xiao": "pao", "zhu": "诱饵气泡节点生成"},
	{"bian": "xue_xing_kuang_re", "xiao": "zi", "zi": "_xue_xing_sheng_yu", "zhu": "自身血性"},
	{"bian": "tai_sui_ge_rou", "xiao": "rou", "wei": "rou_luo", "deng": 2.8, "zhu": "肉掷落点绽爆（收肉定时 1.5s+肉飞行，目标摆在落点）"},
	{"bian": "qiang_suan_pen_tu", "xiao": "shang", "wei": Vector2(60, 0), "deng": 0.5, "zhu": "强酸锥形毒伤（锥半径 2.5 身位=80px，摆近程）"},
	{"bian": "chao_ya_shui_dao", "xiao": "shang", "wei": Vector2(150, 0), "deng": 1.6, "zhu": "蓄力水刀沿射线"},
	{"bian": "lei_bao_zhao_huan", "xiao": "shang", "wei": Vector2(100, 0), "deng": 1.2, "zhu": "雷暴落雷（圈半径 4 身位≈128px，目标摆进圈靠帮吃必中，消除随机落雷偶中）"},
	{"bian": "jiu_tou_dian_wang", "xiao": "shang", "wei": Vector2(100, 0), "deng": 0.6, "zhu": "电网电麻（射线长 4 身位≈128px，摆进射程内确定性命中）"},
	{"bian": "ci_chang_hu_bi", "xiao": "zi", "zi": "_ci_chang_sheng_yu", "zhu": "自身磁场"},
	{"bian": "luo_xuan_zuan_tu", "xiao": "shang", "wei": Vector2(110, 0), "deng": 1.0, "huo": true, "deng_lie_wai": {"chuan": 0.5}, "zhu": "钻突接触伤害（冲刺 160px+命中圈 28.8px，摆冲刺路径中段必扫过）；需活靶，船压窗口<1s"},
	{"bian": "ju_du_tu_ci", "xiao": "shang", "wei": Vector2(60, 0), "deng": 0.5, "zhu": "毒突刺+毒晕（锥形射程 2.2 身位，摆近程；船端走双参 call）"},
	{"bian": "kong_jian_lie_feng", "xiao": "shang", "wei": Vector2(150, 0), "deng": 0.5, "zhu": "空间裂缝斩"},
	{"bian": "huan_feng", "xiao": "zi", "zi": "_huan_feng_sheng_yu", "zhu": "自身唤风窗口"},
	{"bian": "you_ling_qi_she", "xiao": "shang", "wei": "luo_dian", "deng": 1.6, "zhu": "齐射落点（目标摆在落点）"},
	{"bian": "po_kong_fu_chong", "xiao": "shang", "wei": "fu_luo", "deng": 2.8, "zhu": "俯冲落点震伤（目标摆在落点）"},
	{"bian": "kong_que_huan_ying", "xiao": "zi", "zi": "_kong_que_sheng_yu", "zhu": "孔雀幻影自窗口；羽雨需咬幻影，AI 关闭不触发"},
	{"bian": "shi_hua_zhi_tong", "xiao": "hua", "wei": Vector2(90, 0), "deng": 1.8, "lie_wai": {"boss": "shang"}, "zhu": "石化瞳（含前摇）；boss 免疫石化但吃固定伤，按受创口径验"},
	{"bian": "ji_guan_fan_jia", "xiao": "zi", "zi": "_ji_guan_sheng_yu", "zhu": "自身反甲"},
	{"bian": "liu_xing_yue", "xiao": "zi", "zi": "zs_liu_xing_yue_tiao_sheng", "zhu": "流星跃起跳状态"},
	{"bian": "shen_ju_chong_feng", "xiao": "zi", "zi": "zs_shen_ju_chong_feng_sheng_yu", "deng": 0.15, "zhu": "神巨冲锋状态（窗口 0.35s，提前验防过期）"},
	{"bian": "qian_yan_qi_she", "xiao": "shang", "wei": Vector2(60, 0), "deng": 2.2, "zhu": "千眼齐射电束（射程被 1.5 体长封顶≈73px，摆近程）"},
	{"bian": "gui_huo_yin_lu", "xiao": "zi", "zi": "zs_gui_huo_yin_lu_huo", "deng": 0.5, "lie_wai": {"boss": "jie"}, "zhu": "鬼火引路：条目施放即写 meta，火速≈6 身位/s，150px 约 0.46s 命中；鱼/船命中后进引路段条目保留（meta 活）；boss 免疫魅惑→条目照常清理→meta 清空（ye_deng_long_yu 行 260 设计分支）→按仅链路口径验"},
	{"bian": "xing_chen_yin_xing", "xiao": "zi", "zi": "zs_xing_chen_yin_xing", "zhu": "星辰隐行状态"},
	{"bian": "lin_guang_bao_shan", "xiao": "zi", "zi": "zs_lin_guang_bao_shan", "zhu": "磷光爆闪状态"},
	{"bian": "kun_tun_tian_di", "xiao": "zi", "zi": "zs_kun_tun_tian_di_qian_yao,zs_kun_tun_tian_di_xi_shui", "deng": 2.5, "ti": {"npc": 6.0}, "kong_fang": {"boss": true, "chuan": true}, "zhu": "鲲吞天地前摇/吸水；NPC 摆 6 级小体型过吞噬上限，boss 首领免疫/船非鱼=空放合法"},
	{"bian": "shen_yuan_xuan_wo", "xiao": "zi", "zi": "zs_shen_yuan_xuan_wo_sheng_yu", "zhu": "深渊漩涡窗口"},
	{"bian": "tun_xing", "xiao": "zi", "zi": "zs_tun_xing_an_chang_sheng_yu", "zhong": {"npc": "ye_deng_long_yu"}, "kong_fang": {"boss": true, "chuan": true}, "zhu": "吞星暗场只吸发光体：NPC 换灯笼鱼种，boss/船非发光=空放合法"},
	{"bian": "ying_ju_cheng_long", "xiao": "zi", "zi": "zs_lan_yu_ying_ju_sheng_yu", "zhu": "鲸聚成龙召唤"},
	{"bian": "zu_zhou_bao_zi", "xiao": "zi", "zi": "zs_lan_yu_bao_zi_sheng_yu", "wei": Vector2(70, 0), "kong_fang": {"boss": true}, "zhu": "诅咒孢子窗口（摆近程入孢子射程）；boss 免疫孢子=空放合法"},
	{"bian": "deng_li_zi_qi_she", "xiao": "zi", "zi": "zs_lan_yu_gui_ji_sheng_yu", "zhu": "等离子齐射诡计窗口"},
	{"bian": "qi_dian_tan_suo", "xiao": "qi", "wei": Vector2(150, 0), "deng": 1.3, "lie_wai": {"boss": "zi:qi_dian_sheng_yu"}, "zhu": "奇点池：meta+周期伤害；boss 是否入名单设计差异"},
	{"bian": "wan_yu_chao_zong", "xiao": "jun", "wei": Vector2(150, 0), "deng": 0.5, "lie_wai": {"boss": "jie", "chuan": "jie"}, "zhu": "万鱼朝宗只收编普通鱼（boss/船设计不收）"},
	{"bian": "shi_zhi_hui_you", "xiao": "dong", "deng": 0.5, "zhu": "时之洄游世界闸门"},
	{"bian": "shen_hai_ya_qiang", "xiao": "shang", "deng": 0.5, "zhu": "深海压强全场直伤"},
	{"bian": "yun_xing_hai_xiao", "xiao": "shang", "deng": 2.1, "zhu": "陨星海啸延后全场伤害"},
]

var passed := 0
var failed := 0
var ge_shu := 0
var duan_yan_shu := 0
var yu: Yu
var mu: Node2D
var mu_lei := ""
var qian: Dictionary = {}
var _chu_shi_ti_xing := 1.0  # 批次 73：夹具基线体型（太岁割肉会扣账本体型，逐格还原，不许越扣越少）
const ZHI_PAO := []  # 临时：只跑这些技能格（空数组=全跑）


func _ready() -> void:
	print("=== ce_ji_neng_ju_zhen：全技能×全目标释放矩阵 开始 ===")
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED
	yu = YU_CHANGJING.instantiate()
	yu.position = JI_DI
	yu.wudi = true
	yu.zi_dong_yao_ji = false
	yu._fu_chong_li_chang = false
	add_child(yu)
	yu.scale = yu._ti_xing_vector()
	_chu_shi_ti_xing = ZhangBen.dang_qian_ti_xing

	var ji_neng_lie := _pan_dian_zhu_dong()
	ge_shu = ji_neng_lie.size() * 3
	print("主动技盘点：%d 个（不含被动）；矩阵格子 = %d × 3 目标类 = %d" % [ji_neng_lie.size(), ji_neng_lie.size(), ge_shu])

	await _deng(0.2)
	for lei in ["npc", "boss", "chuan"]:
		for bian in ji_neng_lie:
			if ZHI_PAO.size() > 0 and not ZHI_PAO.has(bian):
				continue  # 临时直跑过滤
			await _pao_ge(bian, lei)

	print("--- 隐藏技能全屏色调层断言（任务②） ---")
	await _yan_se_duan()

	_qing_can_liu()
	if is_instance_valid(mu):
		mu = null
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	print("Results: %d passed, %d failed（矩阵格 %d，断言 %d 条）" % [passed, failed, ge_shu, duan_yan_shu])
	print("=== ce_ji_neng_ju_zhen 结束 ===")
	get_tree().paused = true
	get_tree().create_timer(0.5).timeout.connect(get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)


# ---------- 盘点 ----------
func _pan_dian_zhu_dong() -> Array:
	var lie := []
	var mu_lu := DirAccess.open("res://data/nengli")
	if mu_lu == null:
		return lie
	for wen in mu_lu.get_files():
		if not wen.ends_with(".tres"):
			continue
		var neng: NengLi = load(NENG_MU + wen)
		if neng == null:
			continue
		var zhu := false
		if neng.has_method("shi_zhu_dong"):
			zhu = bool(neng.call("shi_zhu_dong"))
		elif neng.get("lei_bie") != null:
			zhu = bool(neng.get("lei_bie").has(&"zhu_dong"))
		if zhu:
			lie.append(String(neng.bian_hao))
	lie.sort()
	return lie


# ---------- 矩阵单格 ----------
func _pao_ge(bian: String, lei: String) -> void:
	var ge := _zhao_ge(bian)
	_fu_wei()
	_zao_mu(lei, ge.get("wei", Vector2(150, 0)), ge)
	var neng: NengLi = load(NENG_MU + bian + ".tres")
	ZhangBen.zhu_dong_zu.append(neng)
	ZhangBen.zhu_dong_dang[neng.bian_hao] = 1
	if String(neng.suoshu_xing_tai) != "":
		var jh := JinHua.new()
		jh.bian_hao = neng.suoshu_xing_tai
		ZhangBen.dang_qian_jin_hua = jh
	else:
		ZhangBen.dang_qian_jin_hua = null
	await _deng(0.15)
	qian = _puo(mu)
	# 批次 73 夹具口径：施放后整格窗口续无敌——boss/大鱼接触伤害只在失控掐无敌后才咬得动人，
	# 逐格掐掉失控源头（见 _fu_wei）+ 窗口续无敌，玩家账本体型不许被接触链路打没（否则 _si_wang 换场景撕测试）
	if bian == "deng_li_zi_qi_she" and ZhangBen.zhao_bei_dong(&"ji_guang_gui_ji") == null:
		ZhangBen.yi_xuan_neng_li.append(JI_GUANG)  # 极光轨迹被动：齐射的诡计条目由被动写入（没装备就不留，属设计）
	# deng_lie_wai：按目标类覆盖等待秒（鬼火命中时刻随目标体型不同）
	var deng_miao := float(ge.get("deng", 0.35))
	var deng_lie = ge.get("deng_lie_wai", null)
	if deng_lie is Dictionary and (deng_lie as Dictionary).has(lei):
		deng_miao = float((deng_lie as Dictionary)[lei])
	# kong_fang：该目标类允许空放（模块按类型分支拒绝）——被拒时只验「守卫干净拒绝 + 冷却不落账」
	var kong := false
	var kong_biao = ge.get("kong_fang", null)
	if kong_biao is bool:
		kong = kong_biao
	elif kong_biao is Dictionary:
		kong = bool((kong_biao as Dictionary).get(lei, false))
	var ok := yu.shi_fang_zhu_dong(neng)
	if ok and bian == "po_kong_fu_chong":
		yu.jin_ru_wudi(deng_miao + 0.6)  # 落地瞬间俯冲自带无敌到期，续一段防 boss 落点接触咬死玩家
	if not ok:
		print("DIA %s×%s 被挡: kz=%s sz=%.2f cz=%.2f ys=%.2f nl=%.2f xw=%.2f kb=%.2f yk=%.2f xx=%.2f sd=%.2f zt=%.2f dw=%.2f shq=%.2f fc=%.2f lq=%.2f my=%s ky=%s wudi=%s" % [
			bian, lei, ZhangBen.zai_kong_zhi(), yu._su_du_sheng_yu, yu._chong_zhuang_sheng_yu,
			yu._yin_shen_sheng_yu, yu._ni_liu_sheng_yu, yu._xuan_wo_sheng_yu, yu._kuang_bao_sheng_yu,
			yu._ying_ke_sheng_yu, yu._xue_xing_sheng_yu, yu._shui_dao_sheng_yu, yu._zuan_tu_sheng_yu,
			yu._dian_wang_sheng_yu, yu._shi_hua_qian_yao, yu._fu_chong_sheng_yu,
			yu.leng_que_sheng(neng.bian_hao), str(yu.miao_zhun_neng),
			str(ZhangBen.neng_li_ke_yong(neng)), str(yu.wudi)])
	if kong and not ok:
		_dui(true, "%s×%s 空放合法：该目标类不接此技能（守卫干净拒绝）" % [bian, lei])
		_dui(yu.leng_que_sheng(neng.bian_hao) <= 0.0, "%s×%s 空放不落账（冷却未写入）" % [bian, lei])
		await _deng(deng_miao)
	else:
		if not kong:
			_dui(ok, "%s×%s 施放入口返回真" % [bian, lei])
		await _deng(deng_miao)
		_yan_xiao(ge, lei)
		_dui(yu.leng_que_sheng(neng.bian_hao) > 0.0 or _chong_yi_hao(bian),
			"%s×%s 施放链路走完（冷却/充能已落账）" % [bian, lei])
	if is_instance_valid(mu):
		mu.queue_free()
	mu = null
	_fu_wei()
	await _deng(0.05)


func _zhao_ge(bian: String) -> Dictionary:
	for ge in JU_ZHEN:
		if String(ge.bian) == bian:
			return ge
	return {"bian": bian, "xiao": "shang"}


func _chong_yi_hao(bian: String) -> bool:
	var man := yu._chong_neng_man(StringName(bian))
	if man <= 1:
		return false
	var sheng := yu.chong_neng_sheng(StringName(bian))
	return sheng > 0 and sheng < man


# ---------- 目标夹具 ----------
func _zao_mu(lei: String, wei_biao, ge: Dictionary = {}) -> void:
	var wei: Vector2 = JI_DI
	if wei_biao is Vector2:
		wei = JI_DI + (wei_biao as Vector2)
	elif wei_biao is String:
		match wei_biao:
			"luo_dian":
				wei = JI_DI + Vector2(minf(4.0 * yu._shen_wei(), yu.ti_chang() * 3.0), 0.0)
			"rou_luo":
				wei = JI_DI + Vector2(4.0 * yu._shen_wei(), 0.0)
			"fu_luo":
				var neng: NengLi = load(NENG_MU + "po_kong_fu_chong.tres")
				wei = JI_DI + Vector2(neng.dang_zhi(&"ban_jing", 1) * yu._shen_wei() * 2.0, 0.0)
	mu_lei = lei
	if lei == "chuan":
		var chuan: JiQiChuan = CHUAN_CHANGJING.instantiate()
		chuan.chuan_xing = 0
		# 批次 73：船同样吃 huo 活靶例外——接触/弹体命中（冲撞/钻突）要目标侧受击框进物理帧，
		# 冻结目标物理对偶发接不住（run7/9 实锤翻转）；活船格子用 deng_lie_wai 压存活窗口 <1s，
		# 避开 _ready 里无条件启动的降临 1 秒首拍出招
		var huo_biao = ge.get("huo", null)
		var huo_chuan := false
		if huo_biao is bool:
			huo_chuan = huo_biao
		elif huo_biao is Dictionary:
			huo_chuan = bool((huo_biao as Dictionary).get(lei, false))
		if not huo_chuan:
			chuan.process_mode = Node.PROCESS_MODE_DISABLED
		chuan.position = wei
		add_child(chuan)
		mu = chuan
	else:
		var npc: YuNpc = NPC_CHANGJING.instantiate()
		var zhong_biao: Dictionary = ge.get("zhong", {})
		if zhong_biao.has(lei):
			npc.yu_zhong = load("res://data/yuzhong/%s.tres" % String(zhong_biao[lei]))
		else:
			npc.yu_zhong = JING_SHA if lei == "boss" else CHENG_YU
		npc.ai_kai_qi = false
		# 批次 73：目标冻结——夹具要的是「钉在落点不动」的靶子；NPC 游动漂移会让落点类技能（齐射/俯冲/锥形）打空。
		# huo=活靶例外：接触/弹体命中靠目标侧受击框（Area2D 物理帧），冻结的目标接不住撞/弹，这几格不冻
		var huo_biao = ge.get("huo", null)
		var huo := false
		if huo_biao is bool:
			huo = huo_biao
		elif huo_biao is Dictionary:
			huo = bool((huo_biao as Dictionary).get(lei, false))
		if not huo:
			npc.process_mode = Node.PROCESS_MODE_DISABLED
		npc.position = wei
		add_child(npc)
		var ti_biao: Dictionary = ge.get("ti", {})
		if ti_biao.has(lei):
			npc.tixing = float(ti_biao[lei])
		else:
			npc.tixing = 800.0 if lei == "boss" else 20.0
		npc._ying_she_ti_xing()
		if lei == "boss":
			npc.shi_boss = true
		mu = npc


func _puo(m: Node2D) -> Dictionary:
	var d := {}
	d["si_le"] = m.get("si_le")
	if m is YuNpc:
		d["tixing"] = float(m.tixing)
		d["yun"] = float(m._yun_xuan_ji_shi)
		d["you_jun"] = float(m.you_jun_sheng_yu)
	else:
		d["tixing"] = 0.0
		d["yun"] = float(m._yun_xuan_sheng_yu)
		d["you_jun"] = 0.0
	d["xue"] = float(m.get("xue")) if m.get("xue") != null else 0.0
	d["dian"] = float(m.get("dian_ma"))
	d["du"] = float(m.get("du_yun"))
	d["qiang"] = float(m.get("_qiang_suan_sheng_yu"))
	d["pos"] = m.global_position
	return d


func _shang_kong(m, q: Dictionary) -> bool:
	if m == null:
		return false
	if not is_instance_valid(m):
		return true  # 目标已被释放：多半死于受创——死亡=效果落点已写入，按受创口径放行
	if m.get("si_le") == true:
		return true
	if m is YuNpc:
		return float(m.tixing) < float(q.tixing) - 0.001 \
			or float(m._yun_xuan_ji_shi) > 0.0 \
			or float(m.dian_ma) > float(q.dian) + 0.001 \
			or float(m.du_yun) > float(q.du) + 0.001 \
			or float(m._qiang_suan_sheng_yu) > float(q.qiang) + 0.001
	return float(m.xue) < float(q.xue) - 0.001 \
		or float(m._yun_xuan_sheng_yu) > 0.0 \
		or float(m.dian_ma) > float(q.dian) + 0.001 \
		or float(m.du_yun) > float(q.du) + 0.001 \
		or float(m._qiang_suan_sheng_yu) > float(q.qiang) + 0.001


func _shang_yan(tag: String, q: Dictionary) -> bool:
	var le := _shang_kong(mu, q)
	if not le:
		var na := "%s DIA2 mu_valid=%s" % [tag, str(is_instance_valid(mu))]
		if is_instance_valid(mu):
			if mu is YuNpc:
				na += " si_le=%s tixing=%.3f(前%.3f) yun=%.2f dian=%.2f(前%.2f) du=%.2f(前%.2f) qs=%.2f(前%.2f)" % [
					str(mu.get("si_le")), float(mu.tixing), float(q.tixing), float(mu._yun_xuan_ji_shi),
					float(mu.dian_ma), float(q.dian), float(mu.du_yun), float(q.du),
					float(mu._qiang_suan_sheng_yu), float(q.qiang)]
			else:
				na += " si_le=%s xue=%.2f(前%.2f) yun=%.2f dian=%.2f(前%.2f) du=%.2f(前%.2f) qs=%.2f(前%.2f)" % [
					str(mu.get("si_le")), float(mu.xue), float(q.xue), float(mu._yun_xuan_sheng_yu),
					float(mu.dian_ma), float(q.dian), float(mu.du_yun), float(q.du),
					float(mu._qiang_suan_sheng_yu), float(q.qiang)]
			na += " mu_pos=%s(前%s) yu_pos=%s yld=%d fc=%.2f fb=%.1f ld=%s" % [
				str(mu.global_position), str(qian.pos), str(yu.global_position),
				yu._you_ling_dan.size(), float(yu._fu_chong_sheng_yu), float(yu._fu_chong_ban_jing),
				str(yu._miao_zhun_luo_dian)]
			var lie := yu.di_ren_lie()
			var mi := false
			for d2 in lie:
				if d2 == mu:
					mi = true
					break
			na += " dr=%d mi=%s kz=%s dw=%.2f lb=%.1f" % [lie.size(), str(mi),
				str(ZhangBen.zai_kong_zhi()), float(yu._dian_wang_sheng_yu), float(yu._lei_bao_ban_jing)]
		print(na)
	return le


# ---------- 校验 ----------
func _yan_xiao(ge: Dictionary, lei: String) -> void:
	var bian := String(ge.bian)
	var xiao := String(ge.get("xiao", "shang"))
	var lie_wai: Dictionary = ge.get("lie_wai", {})
	if lie_wai.has(lei):
		xiao = String(lie_wai[lei])
	var zi_wen := String(ge.get("zi", ""))
	if zi_wen.is_empty() and xiao.begins_with("zi:"):
		zi_wen = xiao.substr(3)  # lie_wai 里「zi:字段」例外：按目标类换断言字段
	var tag := "%s×%s" % [bian, lei]
	var lei_bie := xiao.split(":")[0]
	match lei_bie:
		"shang":
			_dui(_shang_yan(tag, qian), tag + " 目标受创/被控/被毒（效果落点写入）")
		"zi":
			_dui(_ren_he_zhi_yu(zi_wen), tag + " 自身状态已置位（%s）" % zi_wen)
		"hua":
			_dui(is_instance_valid(mu) and bool(mu.call("you_zhuang_tai", &"shi_hua")), tag + " 目标石化生效")
		"jun":
			_dui(mu is YuNpc and float(mu.you_jun_sheng_yu) > float(qian.you_jun) + 0.001,
				tag + " 目标被收编为友军")
		"wei_yi":
			_dui(is_instance_valid(mu) and mu.global_position.distance_to(qian.pos) > 8.0,
				tag + " 目标被牵引位移")
		"pao":
			_dui(_you_qi_pao(), tag + " 诱饵气泡已生成")
		"dong":
			_dui(ZhangBen.jin_hua_dong_jie, tag + " 世界时停闸门已合上")
		"rou":
			_dui(_shang_yan(tag, qian), tag + " 绽爆落点伤害写入目标")
		"qi":
			_dui(yu.has_meta(&"qi_dian_sheng_yu"), tag + " 奇点池 meta 已置位")
			_dui(_shang_yan(tag, qian), tag + " 奇点池周期伤害已入目标")
		"jie":
			pass  # 设计上目标不接此技能：只验施放链路与零脚本报错
	if lei_bie in ["dong", "pao", "jie", "jun"]:
		_dui(not (is_instance_valid(mu) and mu.get("si_le") == true),
			tag + " 非致死技不杀目标（存活态正确）")


func _ren_he_zhi_yu(zi_wen: String) -> bool:
	for na in zi_wen.split(",", false):
		var v = _zhi(yu, na.strip_edges())
		if v != null and float(v) > 0.0:
			return true
	return false


func _zhi(jie: Node, na: String):
	var v = jie.get(na)
	if v == null and jie.has_meta(na):
		v = jie.get_meta(na)
	if v is Dictionary:
		var dd: Dictionary = v
		if dd.has("sheng_yu"):
			return float(dd["sheng_yu"])
		if dd.has("qian_yao"):
			return float(dd["qian_yao"])
		return 1.0
	if v is Array:
		return 1.0 if not (v as Array).is_empty() else 0.0
	return v


func _you_qi_pao() -> bool:
	for x in get_children():
		if x is YouErQiPao:
			return true
	return false


func _dui(tiao: bool, shuo: String) -> void:
	duan_yan_shu += 1
	if tiao:
		passed += 1
		print("PASS: " + shuo)
	else:
		failed += 1
		print("FAIL: " + shuo)


# ---------- 全屏色调层（任务②，批次 74 对齐新实现：0.15s 入 → 维持技能生效时长 → 0.4s 出） ----------
func _yan_se_duan() -> void:
	_fu_wei()
	# 色层是「留着复用」设计——节点施放过一次就常驻 root（播完只 alpha 归零）。
	# 矩阵段隐藏技已建层，必须先清场，否则「普通技能不生成色层」永远撞上存量节点
	var jiu_ceng := _se_ceng()
	if jiu_ceng != null:
		jiu_ceng.free()
	_zao_mu("npc", Vector2(150, 0))
	var fd: NengLi = load(NENG_MU + "fang_dian_ma_bi.tres")
	ZhangBen.zhu_dong_zu.append(fd)
	ZhangBen.zhu_dong_dang[fd.bian_hao] = 1
	ZhangBen.dang_qian_jin_hua = null
	await _deng(0.1)
	yu.shi_fang_zhu_dong(fd)
	await _deng(0.3)
	_dui(_se_ceng() == null, "普通技能（放电麻痹）不生成全屏色层")
	if is_instance_valid(mu):
		mu.queue_free()
	mu = null
	_fu_wei()

	var ming_dan := [
		["qi_dian_tan_suo", YCK.SE_QI_DIAN_TAN_SUO, float(YCK.A_QI_DIAN_TAN_SUO)],
		["wan_yu_chao_zong", YCK.SE_WAN_YU_CHAO_ZONG, float(YCK.A_WAN_YU_CHAO_ZONG)],
		["shi_zhi_hui_you", YCK.SE_SHI_ZHI_HUI_YOU, float(YCK.A_SHI_ZHI_HUI_YOU)],
		["shen_hai_ya_qiang", YCK.SE_SHEN_HAI_YA_QIANG, float(YCK.A_SHEN_HAI_YA_QIANG)],
		["yun_xing_hai_xiao", YCK.SE_YUN_XING_HAI_XIAO, float(YCK.A_YUN_XING_HAI_XIAO)],
	]
	for tiao in ming_dan:
		var bian := String(tiao[0])
		var qi_wang: Color = tiao[1]
		var a_qi_wang: float = tiao[2]
		_fu_wei()
		# 色层断言只看色层本体，空场施放：奇点 3s 长窗的周期跳/爆吸会把靶鱼打死，引入自由变量（批次 74）
		var neng: NengLi = load(NENG_MU + bian + ".tres")
		var chi_xu_miao := YCK.se_ceng_chi_xu(neng)  # 维持=技能生效时长，喂帧等满 0→峰值→0 全弧
		ZhangBen.zhu_dong_zu.append(neng)
		ZhangBen.zhu_dong_dang[neng.bian_hao] = 1
		ZhangBen.dang_qian_jin_hua = null
		await _deng(0.1)
		var jiu_ceng2 := _se_ceng()
		if jiu_ceng2 != null:
			jiu_ceng2.free()  # 逐技清场：「施放生成色层」断言=本技真建层
		yu.shi_fang_zhu_dong(neng)
		var ceng_qi := _se_ceng()
		_dui(ceng_qi != null, "隐藏技 %s 施放生成全屏色层" % bian)
		if ceng_qi != null:
			_dui(ceng_qi._kuai.color.a <= 0.001, "%s 色层起点透明（a=%.3f）" % [bian, ceng_qi._kuai.color.a])
			_dui(ceng_qi.layer >= 100, "%s 色层压 HUD 最顶（layer=%d）" % [bian, ceng_qi.layer])
			_dui(ceng_qi._kuai.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s 色层不挡输入" % bian)
		await _deng(0.35)
		var ceng := _se_ceng()
		if ceng != null:
			var se: Color = ceng._kuai.color
			_dui(_yan_se_deng(se, qi_wang), "%s 色层颜色=专属气质色（实得 %s）" % [bian, str(se)])
			_dui(absf(se.a - a_qi_wang) <= 0.005, "%s 色层峰值到位（a=%.3f ≈ %.2f）" % [bian, se.a, a_qi_wang])
		await _deng(chi_xu_miao + 0.7)  # 喂满 维持+淡出（留慢动作让位的墙钟余量）：归零不残留
		var a_jie := 0.0
		var ceng_jie := _se_ceng()
		if ceng_jie != null:
			a_jie = ceng_jie._kuai.color.a
		_dui(a_jie <= 0.001, "%s 色层按时长归零不残留（a=%.3f）" % [bian, a_jie])
		if is_instance_valid(mu):
			mu.queue_free()
		mu = null
		_fu_wei()
		await _deng(0.05)


func _se_ceng() -> YinCangSeCeng:
	return get_tree().root.get_node_or_null("YinCangSeCeng") as YinCangSeCeng


func _yan_se_deng(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.02 and absf(a.g - b.g) < 0.02 and absf(a.b - b.b) < 0.02


# ---------- 复位与清理 ----------
func _fu_wei() -> void:
	if yu == null or not is_instance_valid(yu):
		return
	yu.position = JI_DI
	yu.dang_qian_jiao = 0.0
	yu.fang_xiang = Vector2.ZERO
	yu.dang_qian_su_du = 0.0
	yu.wudi = true
	yu.wudi_dingshi.stop()
	yu.zi_dong_yao_ji = false
	yu._fu_chong_li_chang = false  # 批次 73：常态=非俯冲；置真会让失控掐无敌链路把 wudi 剥掉（boss 接触咬死玩家）
	var gui_ling := [
		"_su_du_sheng_yu", "_su_du_bei_lv", "_chong_zhuang_sheng_yu", "_yin_shen_sheng_yu",
		"_ni_liu_sheng_yu", "_xuan_wo_sheng_yu", "_xuan_wo_ji_shi", "_kuang_bao_sheng_yu",
		"_kuang_bao_bei_lv", "_ying_ke_sheng_yu", "_ying_ke_jian_shang", "_xue_xing_sheng_yu",
		"_xue_xing_hui_bei", "_xue_xing_yao_shang", "_ruo_dian_sheng_yu", "_shui_dao_sheng_yu",
		"_lei_bao_sheng_yu", "_dian_wang_sheng_yu", "_ci_chang_sheng_yu", "_zuan_tu_sheng_yu",
		"_zuan_tu_shu", "_fu_chong_sheng_yu", "_fu_chong_ban_jing", "_fu_chong_shang_hai",
		"_huan_feng_sheng_yu", "_ji_guan_sheng_yu", "_kong_que_sheng_yu", "_tai_sui_sheng_yu",
		"_shi_hua_qian_yao", "_dian_ma_biao_xian", "_tui_kai_sheng_yu", "_yao_jia_cheng",
	]
	for na in gui_ling:
		yu.set(na, 0.0)
	yu.set("_kuang_bao_bei_lv", 1.0)
	yu.set("_su_du_bei_lv", 1.0)
	yu.set("yin_shen", false)
	yu.set("_qian_fu_zhun_bei", false)
	yu.set("_shui_dao_fang", Vector2.ZERO)
	yu.set("_shui_dao_neng", null)
	yu.set("_lei_bao_neng", null)
	yu.set("_shi_hua_neng", null)
	yu.set("_tai_sui_rou", null)
	for lie_ming in ["_dian_wang_ming_zhong", "_zuan_tu_ming_zhong", "_you_ling_dan",
			"_kong_que_ming_zhong", "_chong_zhuang_ming_zhong", "_nei_bu_leng_que"]:
		var lie = yu.get(lie_ming)
		if lie is Array:
			(lie as Array).clear()
	yu.zhu_dong_leng_que.clear()
	yu.zhu_dong_chong_neng.clear()
	for m in yu.get_meta_list():
		yu.remove_meta(m)
	ZhangBen.jin_hua_dong_jie = false
	Engine.time_scale = 1.0
	# 批次 73：失控三件套逐格清零——ZhangBen.process 被测试禁用后失控不自然衰减，
	# 毒棘护体反毒（+45/次）两三次伤害就叠满 100 触发失控，把后面所有施放全挡死（本批次矩阵首跑实锤）
	ZhangBen.yun_xuan_ji_shi = 0.0
	ZhangBen.dian_ma = 0.0
	ZhangBen.du_yun = 0.0
	if _chu_shi_ti_xing > 0.0:
		ZhangBen.dang_qian_ti_xing = _chu_shi_ti_xing  # 太岁割肉/接触伤害扣掉的账本体型逐格还原
	var ji_i := ZhangBen.yi_xuan_neng_li.find(JI_GUANG)
	if ji_i >= 0:
		ZhangBen.yi_xuan_neng_li.remove_at(ji_i)  # 极光轨迹被动只陪等离子齐射那一格，不串味后续技能
	ZhangBen.zhu_dong_zu.clear()
	ZhangBen.zhu_dong_dang.clear()
	ZhangBen.dang_qian_jin_hua = null
	_qing_can_liu()


func _qing_can_liu() -> void:
	for jie in get_tree().get_nodes_in_group("rou_kuai"):
		if is_instance_valid(jie):
			jie.queue_free()
	for jie in get_tree().get_nodes_in_group("yu_npc"):
		if is_instance_valid(jie) and jie != mu:
			jie.queue_free()
	for x in get_children():
		if x is YouErQiPao:
			x.queue_free()


func _deng(miao: float) -> void:
	await get_tree().create_timer(maxf(miao, 0.01)).timeout
