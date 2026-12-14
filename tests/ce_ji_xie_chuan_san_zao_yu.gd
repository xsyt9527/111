extends Node2D
# 机械船独立遭遇（2026-11-29 三艘递进 + 批次 16 终局航母 + 批次 30 第五艘猎杀舰）验收：
# 体型门槛触发、五艘船档案（招式/血量/主题色/占位染色）、渔网强制失控、追踪导弹、
# 舰载机扫射走廊、声呐爆波、磁场护壁偏转新招、电磁脉冲（范围伤害+冷却压制）、
# 轨道打击（横贯走廊激光）、胜利结局画面顺延到第五艘（暂停→继续遨游→解锁）。
# 时序无关原则：轮询到位、不赌墙钟；数量类断言只断「有/无/区间」，不断「恰好 N」。

var shi_bai := 0
var tong_guo := 0
var jie_duan_ci := 0  # 信号计数用成员变量：lambda 捕获是值拷贝，改外层看不见
var sheng_ji_ci := 0
var guan_bi_ci := 0


func _shu_jie_duan(_xin) -> void:
	jie_duan_ci += 1


func _shu_sheng_ji(_xin) -> void:
	sheng_ji_ci += 1


func _shu_guan_bi() -> void:
	guan_bi_ci += 1


func _ready() -> void:
	print("========== 机械船五艘遭遇验收开始 ==========")
	await _zao_yu_liu_cheng()
	await _chuan_xing_dang_an()
	await _xin_zhao_shi_zhan()
	await _jie_ju_yan_chu_yan_shou()
	print("Results: %d passed, %d failed" % [tong_guo, shi_bai])
	print("========== 机械船五艘遭遇验收结束：失败 %d 项 ==========" % shi_bai)
	# 收卷（与其余场景测试同口径）：先停 BGM、停全部音效再退——战斗音效还在播就退出，Godot 会报
	# AudioStreamWAV「still in use」，门禁把 ERROR 判红（BGM / 音效起播与否随墙钟抖，flaky）。
	# 批次 3 加固：stop() 只是标记，AudioServer 混音线程要真实时间才释放 playback——
	# 进程帧太快撞不上混音节拍，改用墙钟等 0.3 秒 + 兜底再掐 + 再等 0.1 秒（实测 3 连跑不再泄漏）
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	await get_tree().create_timer(0.3).timeout
	YinXiang.quan_ting()  # 兜底：等待窗口里偶发起播的音效也掐掉
	await get_tree().create_timer(0.1).timeout
	get_tree().quit(1 if shi_bai > 0 else 0)


func _cuo(wen: String) -> void:
	shi_bai += 1
	push_error("FAIL: " + wen)
	print("FAIL: " + wen)


func _dui(msg: String, tiao_jian: bool) -> void:
	if tiao_jian:
		tong_guo += 1
		print("PASS: " + msg)
	else:
		_cuo(msg)


func _xiang_deng(a: float, b: float) -> bool:
	return absf(a - b) < 0.01


func _zhen(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wu_jiao_ji(a: Array, b: Array) -> bool:
	# 两组招式无交集
	for zhao in a:
		if b.has(zhao):
			return false
	return true


# ---------- 用例组 1：遭遇流程（账本） ----------

func _zao_yu_liu_cheng() -> void:
	print("用例组 1：体型门槛触发 / 沉船奖励 / 胜利后继续游")
	var zb: Node = load("res://scripts/zhang_ben.gd").new()
	jie_duan_ci = 0
	sheng_ji_ci = 0
	zb.jie_duan_gai_bian.connect(_shu_jie_duan)
	zb.sheng_ji.connect(_shu_sheng_ji)
	# 时间不再驱动遭遇：超长时间也只是计时
	zb.zou_ju_shi_jian(600.0)
	_dui("600 秒不再判负、不再开战", zb.jie_duan == 0 and zb.jie_ju == 0)
	# 升级到门槛才开战
	zb.deng_ji = 5
	_dui("Lv.5 不够第一艘门槛", not zb.chuan_zao_yu_ke_qi())
	zb.deng_ji = 6
	_dui("Lv.6 达第一艘门槛", zb.chuan_zao_yu_ke_qi())
	zb.kai_shi_ren_lei_zhan()
	_dui("Lv.6 开战：阶段切人类战且广播", zb.jie_duan == 1 and jie_duan_ci == 1)
	# 沉船一：+3 级（3 次升级信号）+ 半血口径逐级叠加回满 + 回正常生态
	zb.dang_qian_ti_xing = zb.ti_xing_shang_xian()  # 垫满血再掉，避免误判死亡
	zb.shou_shang(3.0)  # 先掉血，验证奖励回血
	var ji_bie_qian: int = zb.deng_ji
	zb.chen_chuan(true)
	_dui("沉船一：+3 级（正常升级通道）", zb.deng_ji == ji_bie_qian + 3 and sheng_ji_ci == 3)
	_dui("沉船奖励回满当前体型（半血口径连升三级逐级叠加，最终封顶满血）",
			_xiang_deng(zb.dang_qian_ti_xing, zb.ti_xing_shang_xian()))
	_dui("沉船一后回正常生态", zb.jie_duan == 0 and jie_duan_ci == 2)
	_dui("Lv.9 不够第二艘门槛（奖励不误触发）", not zb.chuan_zao_yu_ke_qi())
	# 沉船二 → 沉船三（奖励照发）→ 沉船四·航母（批次 30：不再终局，照发奖励）
	# → 沉船五·猎杀舰（批次 30 终局，胜利，奖励延后）
	zb.deng_ji = 12
	zb.kai_shi_ren_lei_zhan()
	zb.chen_chuan(true)
	_dui("沉船二：计数 2", zb.yi_chen_chuan == 2)
	zb.deng_ji = 18
	zb.kai_shi_ren_lei_zhan()
	zb.chen_chuan(true)
	_dui("沉船三：计数 3 且奖励照发", zb.yi_chen_chuan == 3
			and zb.deng_ji == 18 + 3 and sheng_ji_ci == 9)
	_dui("Lv.21 不够第四艘门槛（奖励不误触发）", not zb.chuan_zao_yu_ke_qi())
	zb.deng_ji = 24
	zb.kai_shi_ren_lei_zhan()
	zb.chen_chuan(true)
	_dui("沉船四（航母）：计数 4 且奖励照发（批次 30：航母不再终局）", zb.yi_chen_chuan == 4
			and zb.deng_ji == 24 + 3 and sheng_ji_ci == 12)
	_dui("Lv.27 不够第五艘猎杀舰门槛（奖励不误触发）", not zb.chuan_zao_yu_ke_qi())
	zb.deng_ji = 30
	zb.kai_shi_ren_lei_zhan()
	var san_ji_qian: int = zb.deng_ji
	zb.chen_chuan(false)
	_dui("沉船五（猎杀舰）：判胜利", zb.jie_ju == 1 and not zb.sheng_cun_zhong)
	_dui("终局奖励延后发放", zb.deng_ji == san_ji_qian and sheng_ji_ci == 12)
	# 继续游：世界解锁，时钟照走（本夹具先前已走 600 秒），不再有新船
	zb.ji_xu_you()
	zb.zou_ju_shi_jian(3.0)
	_dui("继续游：复活走表且门槛检测永久关门",
			zb.sheng_cun_zhong and _xiang_deng(zb.ju_nei_shi_jian, 603.0)
			and not zb.chuan_zao_yu_ke_qi())
	zb.chen_chuan_jiang_li()
	_dui("结局后补发 +3 级", zb.deng_ji == san_ji_qian + 3 and sheng_ji_ci == 15)
	zb.chong_zhi()
	_dui("重开：沉船数/阶段/结局全复位", zb.yi_chen_chuan == 0 and zb.jie_duan == 0 and zb.jie_ju == 0)
	zb.free()


# ---------- 用例组 2：五艘船档案 ----------

func _chuan_xing_dang_an() -> void:
	print("用例组 2：船型档案（名称/血量/主题色/招式组合/门槛表）")
	_dui("五艘船档案齐备（批次 30）", JiQiChuan.CHUAN_XING_MING.size() == 5
			and JiQiChuan.CHUAN_XING_XUE.size() == 5
			and JiQiChuan.CHUAN_XING_YAN_SE.size() == 5
			and JiQiChuan.CHUAN_XING_ZHAO.size() == 5)
	_dui("血量基础档案递进 400/550/700/900/1000（批次30：第五艘 +1000）",
			_xiang_deng(JiQiChuan.CHUAN_XING_XUE[0], 400.0)
			and _xiang_deng(JiQiChuan.CHUAN_XING_XUE[1], 550.0)
			and _xiang_deng(JiQiChuan.CHUAN_XING_XUE[2], 700.0)
			and _xiang_deng(JiQiChuan.CHUAN_XING_XUE[3], 900.0)
			and _xiang_deng(JiQiChuan.CHUAN_XING_XUE[4], 1000.0))
	_dui("门槛表 [6,12,18,24,30]（批次 30：第五艘 Lv.30）",
			ZhangBen.CHUAN_DENG_JI_MEN_JIAN.size() == 5
			and ZhangBen.CHUAN_DENG_JI_MEN_JIAN[0] == 6
			and ZhangBen.CHUAN_DENG_JI_MEN_JIAN[1] == 12
			and ZhangBen.CHUAN_DENG_JI_MEN_JIAN[2] == 18
			and ZhangBen.CHUAN_DENG_JI_MEN_JIAN[3] == 24
			and ZhangBen.CHUAN_DENG_JI_MEN_JIAN[4] == 30)
	_dui("十招全库恰好被五艘船分完（批次 30：八招 + 电磁脉冲/轨道打击）",
			JiQiChuan.ZHAO_QUAN_BU.size() == 10 and JiQiChuan.ZHAO_QUAN_BU.has(JiQiChuan.ZHAO_DIAN_MAI)
			and JiQiChuan.ZHAO_QUAN_BU.has(JiQiChuan.ZHAO_GUI_DAO)
			and JiQiChuan.ZHAO_LENG_QUE.has(JiQiChuan.ZHAO_DIAN_MAI)
			and JiQiChuan.ZHAO_LENG_QUE.has(JiQiChuan.ZHAO_GUI_DAO)
			and JiQiChuan.SHANG_HAI_ZHAO.has(JiQiChuan.ZHAO_DIAN_MAI)
			and JiQiChuan.SHANG_HAI_ZHAO.has(JiQiChuan.ZHAO_GUI_DAO))
	_dui("五艘船招式两两互不重叠（各自独门招牌，批次 30 扩到 C(5,2)=10 组）",
			_wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[0], JiQiChuan.CHUAN_XING_ZHAO[1])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[0], JiQiChuan.CHUAN_XING_ZHAO[2])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[0], JiQiChuan.CHUAN_XING_ZHAO[3])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[0], JiQiChuan.CHUAN_XING_ZHAO[4])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[1], JiQiChuan.CHUAN_XING_ZHAO[2])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[1], JiQiChuan.CHUAN_XING_ZHAO[3])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[1], JiQiChuan.CHUAN_XING_ZHAO[4])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[2], JiQiChuan.CHUAN_XING_ZHAO[3])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[2], JiQiChuan.CHUAN_XING_ZHAO[4])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[3], JiQiChuan.CHUAN_XING_ZHAO[4]))
	_dui("chuan_xing_xue 越界夹取不炸",
			_xiang_deng(JiQiChuan.chuan_xing_xue(9), 1000.0)
			and _xiang_deng(JiQiChuan.chuan_xing_xue(-3), 400.0))
	# 批次18 新增：成长倍率口径——开局即 ×1.5；局内时钟拨到 61 秒 → 1.5+0.3×2=2.1
	# 世界时钟用完复位，别污染其他用例
	var shi_zhong_bei_fen: float = ZhangBen.ju_nei_shi_jian
	ZhangBen.ju_nei_shi_jian = 0.0
	_dui("成长倍率开局 = ×1.5", _xiang_deng(JiQiChuan.cheng_zhang_bei_lv(), 1.5))
	ZhangBen.ju_nei_shi_jian = 61.0
	_dui("成长倍率 61 秒 = ×2.1（1.5+0.3×2）", _xiang_deng(JiQiChuan.cheng_zhang_bei_lv(), 2.1))
	ZhangBen.ju_nei_shi_jian = shi_zhong_bei_fen
	# 场景实例：chuan_xing 在入树前注入 → 血量/名称/招式组合/主题色就位
	# 批次18：血量 = 档案 × cheng_zhang_bei_lv()——把世界时钟拨回 0（开局降临口径 ×1.5），用完复位
	shi_zhong_bei_fen = ZhangBen.ju_nei_shi_jian
	ZhangBen.ju_nei_shi_jian = 0.0
	for xing in 5:
		var chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
		chuan.chuan_xing = xing
		chuan.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(chuan)
		await get_tree().process_frame
		_dui("船型 %d：名称=%s" % [xing, JiQiChuan.CHUAN_XING_MING[xing]],
				chuan.chuan_ming() == JiQiChuan.CHUAN_XING_MING[xing])
		_dui("船型 %d：血量 = 档案 ×1.5（%d）" % [xing,
				int(JiQiChuan.CHUAN_XING_XUE[xing] * JiQiChuan.cheng_zhang_bei_lv())],
				_xiang_deng(chuan.xue, JiQiChuan.CHUAN_XING_XUE[xing] * JiQiChuan.cheng_zhang_bei_lv())
				and _xiang_deng(chuan.zui_da_xue,
						JiQiChuan.CHUAN_XING_XUE[xing] * JiQiChuan.cheng_zhang_bei_lv()))
		var zu := chuan._chao_zu()
		_dui("船型 %d：招式组合恰好两招" % xing, zu.size() == 2)
		var qi_zhong := true
		for zhao in zu:
			if not JiQiChuan.CHUAN_XING_ZHAO[xing].has(zhao):
				qi_zhong = false
		_dui("船型 %d：两招都出自档案" % xing, qi_zhong)
		_dui("船型 %d：主题色与其它船不同" % xing,
				JiQiChuan.CHUAN_XING_YAN_SE[xing] != JiQiChuan.CHUAN_XING_YAN_SE[(xing + 1) % 5])
		# 批次 29：本体按船型挂对应序列帧，图内自带涂装不再染色（保持 WHITE），待机动画名 dai_ji；
		# 批次 30：第五艘占位复用航母帧 → 深渊金染色区分（专属 tres 接入后自动豁免染色）
		if xing == 4 and JiQiChuan.CHUAN_TI_DONG_HUA[4] == JiQiChuan.CHUAN_TI_DONG_HUA[3]:
			_dui("船型 4：占位复用航母帧 + 深渊金染色（批次 30）",
					chuan._chuan_ti.sprite_frames == JiQiChuan.CHUAN_TI_DONG_HUA[4]
					and chuan._chuan_ti.modulate == JiQiChuan.CHUAN_XING_YAN_SE[4]
					and chuan._chuan_ti.animation == &"dai_ji")
		else:
			_dui("船型 %d：挂对应本体序列帧且不染色" % xing,
					chuan._chuan_ti.sprite_frames == JiQiChuan.CHUAN_TI_DONG_HUA[xing]
					and chuan._chuan_ti.modulate == Color.WHITE
					and chuan._chuan_ti.animation == &"dai_ji")
		chuan.queue_free()
	# 世界时钟复位，别污染其他用例
	ZhangBen.ju_nei_shi_jian = shi_zhong_bei_fen
	await get_tree().process_frame


# ---------- 用例组 3：新招实战（渔网 / 导弹 / 磁场护壁偏转） ----------

func _xin_zhao_shi_zhan() -> void:
	print("用例组 3：渔网强制失控 / 追踪导弹 / 舰载机走廊 / 声呐爆波 / 磁场护壁偏转")
	# 夹具：真实玩家（吃伤害/失控/磁场都走真逻辑）
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(2064, 1152)
	yu.zi_dong_yao_ji = false
	add_child(yu)
	await get_tree().physics_frame
	yu.wudi = false  # 出生/受伤都可能带无敌：每个伤害用例前都显式关掉
	# 夹具：渔网机械船（chuan_xing 1）
	var wang_chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	wang_chuan.chuan_xing = 1
	wang_chuan.wan_jia = yu
	wang_chuan.process_mode = Node.PROCESS_MODE_DISABLED
	wang_chuan.position = yu.position + Vector2(0, -400)
	add_child(wang_chuan)
	await get_tree().process_frame
	wang_chuan._gong_ji_dingshi.stop()

	# —— 渔网：网住圈内玩家（伤害 + 强制失控 2 秒）——
	var ti_qian := ZhangBen.dang_qian_ti_xing
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	ZhangBen.yun_xuan_ji_shi = 0.0
	wang_chuan._wang_dian = yu.global_position
	wang_chuan._jie_suan_yu_wang()
	_dui("渔网网住圈内玩家：强制失控 2 秒", _xiang_deng(ZhangBen.yun_xuan_ji_shi, 2.0)
			and ZhangBen.zai_kong_zhi())
	_dui("渔网伤害 (0.6+9×0.04)×成长倍率", _xiang_deng(ZhangBen.dang_qian_ti_xing,
			9.0 - (0.6 + 9.0 * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI) * JiQiChuan.cheng_zhang_bei_lv()))
	ZhangBen.yun_xuan_ji_shi = 0.0

	# —— 渔网：圈外玩家无事 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	wang_chuan._wang_dian = yu.global_position + Vector2(JiQiChuan.WANG_BAN_JING * 2.0, 0)
	wang_chuan._jie_suan_yu_wang()
	_dui("渔网罩圈外：无伤害无失控", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0)
			and not ZhangBen.zai_kong_zhi())

	# —— 批次25（需求6）：渔网罩杀并入 NPC 组——圈内 NPC 按「对玩家同款公式」受击 ——
	var wang_npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	wang_npc.yu_zhong = load("res://data/yuzhong/lv_yu.tres")
	wang_npc.ai_kai_qi = false
	wang_npc.process_mode = Node.PROCESS_MODE_DISABLED  # 关掉 AI/出屏回收：夹具位置固定不漂
	wang_npc.position = yu.global_position + Vector2(60, 0)  # 网心旁：圈内
	add_child(wang_npc)
	await get_tree().process_frame
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	wang_chuan._wang_dian = yu.global_position
	var wang_npc_qian: float = wang_npc.tixing
	wang_chuan._jie_suan_yu_wang()
	_dui("批次25：渔网罩杀圈内 NPC——(0.6+NPC体型×0.04)×成长倍率",
			_xiang_deng(wang_npc.tixing, wang_npc_qian
					- (0.6 + wang_npc_qian * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv()))
	ZhangBen.yun_xuan_ji_shi = 0.0  # 罩心在玩家身上：清掉本用例的强制失控，别串到下一条用例
	wang_npc.queue_free()
	await get_tree().process_frame

	# —— 渔网：磁场护壁偏转（网心在圈内 → 失效）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu._ci_chang_sheng_yu = 10.0
	yu._ci_chang_ban_jing = 300.0
	wang_chuan._wang_dian = yu.global_position
	wang_chuan._jie_suan_yu_wang()
	_dui("磁场护壁偏转渔网：无伤害无失控", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0)
			and not ZhangBen.zai_kong_zhi())
	yu._ci_chang_sheng_yu = 0.0
	# —— 批次 26：出招增强层轻削——fb_* 程序叠加层经 _ran_te_jie 播出，
	# 返回的播放节点 modulate.a = 主题色基准（α=1）× 0.6；chuan_* 贴图本体走
	# CHUAN_KU 豁免分支、玩家技能/NPC 鱼特效不经本函数，均不受影响
	var jia_ceng: Node2D = wang_chuan._ran_te_jie(&"fb_shou_ji", yu.global_position, 160.0)
	_dui("批次26：出招后增强层播放节点 modulate.a ≈ 0.6×基准（CHUAN_JIA_CENG_JIAN_RUO）",
			jia_ceng != null
			and _xiang_deng(jia_ceng.modulate.a, JiQiChuan.CHUAN_JIA_CENG_JIAN_RUO))
	wang_chuan.queue_free()
	await get_tree().process_frame

	# 夹具：导弹战舰（chuan_xing 2）
	var dan_chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	dan_chuan.chuan_xing = 2
	dan_chuan.wan_jia = yu
	dan_chuan.process_mode = Node.PROCESS_MODE_DISABLED
	dan_chuan.position = yu.position + Vector2(0, -400)
	add_child(dan_chuan)
	await get_tree().process_frame
	dan_chuan._gong_ji_dingshi.stop()

	# —— 导弹：追踪（逐帧逼近玩家）——
	dan_chuan._dao_dans.append({
		"pos": yu.global_position + Vector2(0, -800), "fang": Vector2.DOWN, "sheng": 5.0})
	var ju_1: float = (dan_chuan._dao_dans[0]["pos"] as Vector2).distance_to(yu.global_position)
	for i in 3:
		dan_chuan._geng_xin_dao_dans(0.032)
	var ju_2: float = (dan_chuan._dao_dans[0]["pos"] as Vector2).distance_to(yu.global_position)
	_dui("导弹逐帧追踪逼近（3 帧后更近）", ju_2 < ju_1 - 30.0)
	dan_chuan._dao_dans.clear()

	# —— 导弹：命中爆炸（AoE 伤害 (1.0+9×0.04)×成长倍率）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	dan_chuan._dao_dans.append({
		"pos": yu.global_position, "fang": Vector2.RIGHT, "sheng": 5.0})
	dan_chuan._geng_xin_dao_dans(0.016)
	_dui("导弹命中：AoE 爆炸并清空弹体", dan_chuan._dao_dans.is_empty()
			and _xiang_deng(ZhangBen.dang_qian_ti_xing,
					9.0 - (1.0 + 9.0 * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv()))

	# —— 导弹：磁场护壁偏转（弹道入圈即失效，不伤玩家）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu._ci_chang_sheng_yu = 10.0
	yu._ci_chang_ban_jing = 300.0
	dan_chuan._dao_dans.append({
		"pos": yu.global_position, "fang": Vector2.RIGHT, "sheng": 5.0})
	dan_chuan._geng_xin_dao_dans(0.016)
	_dui("磁场护壁偏转导弹：弹体清空且无伤害", dan_chuan._dao_dans.is_empty()
			and _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))
	yu._ci_chang_sheng_yu = 0.0

	# —— 批次25（需求6）：深水炸弹命中判定并入 NPC 组——圈内 NPC 按同款公式受击 ——
	var zha_npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	zha_npc.yu_zhong = load("res://data/yuzhong/lv_yu.tres")
	zha_npc.ai_kai_qi = false
	zha_npc.process_mode = Node.PROCESS_MODE_DISABLED  # 关掉 AI/出屏回收：夹具位置固定不漂
	zha_npc.position = yu.global_position + Vector2(300, 0)  # 炸心落在 NPC：玩家距 300 > 240 不吃
	add_child(zha_npc)
	await get_tree().process_frame
	dan_chuan._zha_dan_dian = zha_npc.global_position
	var zha_npc_qian: float = zha_npc.tixing
	dan_chuan._jie_suan_zha_dan()
	_dui("批次25：深水炸弹炸到圈内 NPC——(1.0+NPC体型×0.04)×成长倍率",
			_xiang_deng(zha_npc.tixing, zha_npc_qian
					- (1.0 + zha_npc_qian * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv()))
	_dui("批次25：炸弹落 NPC 处——圈外玩家（距 300>240）无伤",
			_xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))
	zha_npc.queue_free()
	await get_tree().process_frame

	# —— 批次25（需求2）：目标选择 = 候选里体型最大者 ——
	var da_npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	da_npc.yu_zhong = load("res://data/yuzhong/lv_yu.tres")
	da_npc.ai_kai_qi = false
	da_npc.process_mode = Node.PROCESS_MODE_DISABLED  # 关掉 AI/出屏回收：夹具位置固定不漂
	da_npc.position = yu.global_position + Vector2(100, 0)  # 目标扫描半径（720）内
	add_child(da_npc)
	da_npc.tixing = 12.0  # 入树后再改体型：_ready 会按鱼种表重算，放前面会被盖掉
	await get_tree().process_frame
	_dui("批次25：范围内 NPC 体型最大 → 目标锁定 NPC", dan_chuan._mu_biao() == da_npc)
	da_npc.queue_free()
	await get_tree().process_frame

	# 夹具：终局航母（chuan_xing 3，批次 16）
	var hang_mu: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	hang_mu.chuan_xing = 3
	hang_mu.wan_jia = yu
	hang_mu.process_mode = Node.PROCESS_MODE_DISABLED
	hang_mu.position = yu.position + Vector2(0, -400)
	add_child(hang_mu)
	await get_tree().process_frame
	hang_mu._gong_ji_dingshi.stop()

	# —— 舰载机：走廊内玩家吃扫射（(0.9+9×0.04)×成长倍率）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	hang_mu._ji_ji_fang = Vector2.RIGHT
	hang_mu._ji_ji_qi_dian = yu.global_position - Vector2(JiQiChuan.JI_JI_CHANG * 0.5, 0)
	hang_mu._ji_ji_yi_jia_ci(0)
	_dui("舰载机走廊命中：伤害 (0.9+9×0.04)×成长倍率",
			_xiang_deng(ZhangBen.dang_qian_ti_xing,
					9.0 - (0.9 + 9.0 * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv()))

	# —— 舰载机：走廊外（垂距超半宽）无事 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	hang_mu._ji_ji_qi_dian = yu.global_position \
			+ Vector2(0, JiQiChuan.JI_JI_BAN_KUAN * 3.0) \
			- Vector2(JiQiChuan.JI_JI_CHANG * 0.5, 0)
	hang_mu._ji_ji_yi_jia_ci(0)
	_dui("舰载机走廊外：无伤害", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))

	# —— 舰载机：磁场护壁偏转 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	hang_mu._ji_ji_qi_dian = yu.global_position - Vector2(JiQiChuan.JI_JI_CHANG * 0.5, 0)
	yu._ci_chang_sheng_yu = 10.0
	yu._ci_chang_ban_jing = 300.0
	hang_mu._ji_ji_yi_jia_ci(0)
	_dui("磁场护壁偏转舰载机：无伤害", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))
	yu._ci_chang_sheng_yu = 0.0

	# —— 声呐爆波：波前扫过 → 减速残留 + 径向推开，无伤害 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu._wai_bu_jian_su_sheng_yu = 0.0
	yu._tui_kai_sheng_yu = 0.0
	hang_mu._sheng_na_jin_xing = true
	hang_mu._sheng_na_ming_zhong = false
	hang_mu._sheng_na_ban_jing = hang_mu.global_position.distance_to(yu.global_position) \
			- JiQiChuan.SHENG_NA_DAI * 0.5
	hang_mu._geng_xin_sheng_na(0.016)
	_dui("声呐波命中：减速残留 + 推离 + 无伤害",
			yu._wai_bu_jian_su_sheng_yu > 0.0 and yu._tui_kai_sheng_yu > 0.0
			and _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))
	_dui("声呐波单次判定：一轮只结算一次", hang_mu._sheng_na_ming_zhong)

	# —— 声呐爆波：磁场护壁免推免减速（仍记单次判定）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu._wai_bu_jian_su_sheng_yu = 0.0
	yu._tui_kai_sheng_yu = 0.0
	yu._ci_chang_sheng_yu = 10.0
	yu._ci_chang_ban_jing = 300.0
	hang_mu._sheng_na_ming_zhong = false
	hang_mu._sheng_na_ban_jing = hang_mu.global_position.distance_to(yu.global_position) \
			- JiQiChuan.SHENG_NA_DAI * 0.5
	hang_mu._geng_xin_sheng_na(0.016)
	_dui("磁场护壁免声呐波：无减速无推离", yu._wai_bu_jian_su_sheng_yu <= 0.0
			and yu._tui_kai_sheng_yu <= 0.0 and hang_mu._sheng_na_ming_zhong)
	yu._ci_chang_sheng_yu = 0.0
	hang_mu._sheng_na_jin_xing = false

	# —— 出招入口接调度器：新招走 match 分支不炸 ——
	ZhangBen.dang_qian_ti_xing = 9.0
	ZhangBen.yun_xuan_ji_shi = 0.0
	dan_chuan.si_le = false
	dan_chuan._zheng_zai_chu_zhao = false
	dan_chuan._leng_que.clear()
	dan_chuan._zui_jin.clear()
	dan_chuan._gang_shou_ji = false
	dan_chuan.xue = dan_chuan.zui_da_xue
	var chu := dan_chuan._ke_xuan_zhao()
	_dui("导弹战舰候选不出渔网（只出本船两招）",
			chu == JiQiChuan.ZHAO_ZHA_DAN or chu == JiQiChuan.ZHAO_DAO_DAN or chu == &"")
	dan_chuan.queue_free()

	# 航母候选同样只出本船两招（批次 16）
	hang_mu.si_le = false
	hang_mu._zheng_zai_chu_zhao = false
	hang_mu._leng_que.clear()
	hang_mu._zui_jin.clear()
	hang_mu._gang_shou_ji = false
	hang_mu.xue = hang_mu.zui_da_xue
	var chu_hang := hang_mu._ke_xuan_zhao()
	_dui("航母候选不出他船招（只出本船两招）",
			chu_hang == JiQiChuan.ZHAO_JI_ZAI_JI or chu_hang == JiQiChuan.ZHAO_SHENG_NA
			or chu_hang == &"")
	hang_mu.queue_free()

	# 夹具：第五艘终极船·猎杀舰（chuan_xing 4，批次 30）
	var lie_sha: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	lie_sha.chuan_xing = 4
	lie_sha.wan_jia = yu
	lie_sha.process_mode = Node.PROCESS_MODE_DISABLED
	lie_sha.position = yu.position + Vector2(0, -400)
	add_child(lie_sha)
	await get_tree().process_frame
	lie_sha._gong_ji_dingshi.stop()

	# —— 电磁脉冲：圈内玩家吃范围伤害 + 主动冷却压制 3 秒（出招冷却 ×2 最小口径）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu.dian_mai_chong_ji_sheng_yu = 0.0
	yu.zhu_dong_leng_que[&"ce_shi_neng_li"] = 2.0
	lie_sha._dian_mai_dian = yu.global_position
	lie_sha._jie_suan_dian_mai()
	_dui("电磁脉冲圈内命中：伤害 (0.8+9×0.04)×成长倍率 + 冷却压制 3 秒",
			_xiang_deng(ZhangBen.dang_qian_ti_xing,
					9.0 - (0.8 + 9.0 * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv())
			and _xiang_deng(yu.dian_mai_chong_ji_sheng_yu, JiQiChuan.DIAN_MAI_DONG_JIE))
	# 压制窗口：冷却半速倒数（1 帧 0.016 秒只走 0.008）
	yu._geng_xin_zhu_dong(0.016)
	_dui("压制窗口内冷却半速倒数（出招冷却 ×2 口径）",
			_xiang_deng(float(yu.zhu_dong_leng_que[&"ce_shi_neng_li"]),
					2.0 - 0.016 * Yu.DIAN_MAI_LENG_QUE_JIAN_SU))
	# 窗口过期：恢复全速倒数
	yu.dian_mai_chong_ji_sheng_yu = 0.0
	yu._geng_xin_zhu_dong(0.016)
	_dui("压制窗口过期：冷却恢复全速倒数",
			_xiang_deng(float(yu.zhu_dong_leng_que[&"ce_shi_neng_li"]),
					2.0 - 0.016 * Yu.DIAN_MAI_LENG_QUE_JIAN_SU - 0.016))

	# —— 电磁脉冲：圈外玩家无事 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu.dian_mai_chong_ji_sheng_yu = 0.0
	yu.zhu_dong_leng_que[&"ce_shi_neng_li"] = 2.0
	lie_sha._dian_mai_dian = yu.global_position + Vector2(JiQiChuan.DIAN_MAI_BAN_JING * 2.0, 0)
	lie_sha._jie_suan_dian_mai()
	_dui("电磁脉冲圈外：无伤害无压制", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0)
			and yu.dian_mai_chong_ji_sheng_yu <= 0.0)

	# —— 电磁脉冲：磁场护壁偏转（爆心在圈内 → 失效）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	yu.dian_mai_chong_ji_sheng_yu = 0.0
	yu._ci_chang_sheng_yu = 10.0
	yu._ci_chang_ban_jing = 300.0
	lie_sha._dian_mai_dian = yu.global_position
	lie_sha._jie_suan_dian_mai()
	_dui("磁场护壁偏转电磁脉冲：无伤害无压制", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0)
			and yu.dian_mai_chong_ji_sheng_yu <= 0.0)
	yu._ci_chang_sheng_yu = 0.0

	# —— 批次30：电磁脉冲并入 NPC 组——圈内 NPC 按「对玩家同款公式」受击 ——
	var mai_npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	mai_npc.yu_zhong = load("res://data/yuzhong/lv_yu.tres")
	mai_npc.ai_kai_qi = false
	mai_npc.process_mode = Node.PROCESS_MODE_DISABLED  # 关掉 AI/出屏回收：夹具位置固定不漂
	mai_npc.position = yu.global_position + Vector2(100, 0)  # 爆心旁：圈内
	add_child(mai_npc)
	await get_tree().process_frame
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	lie_sha._dian_mai_dian = yu.global_position
	var mai_npc_qian: float = mai_npc.tixing
	lie_sha._jie_suan_dian_mai()
	_dui("批次30：电磁脉冲罩杀圈内 NPC——(0.8+NPC体型×0.04)×成长倍率",
			_xiang_deng(mai_npc.tixing, mai_npc_qian
					- (0.8 + mai_npc_qian * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv()))
	mai_npc.queue_free()
	await get_tree().process_frame

	# —— 轨道打击：走廊内玩家吃光柱（(1.2+9×0.04)×成长倍率，两招里最痛）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	lie_sha._gui_dao_fang = Vector2.RIGHT
	lie_sha._gui_dao_qi_dian = yu.global_position - Vector2(JiQiChuan.GUI_DAO_CHANG * 0.5, 0)
	lie_sha._jie_suan_gui_dao()
	_dui("轨道打击走廊命中：伤害 (1.2+9×0.04)×成长倍率",
			_xiang_deng(ZhangBen.dang_qian_ti_xing,
					9.0 - (1.2 + 9.0 * JiQiChuan.WAN_JIA_TI_XING_SHANG_HAI_BI)
					* JiQiChuan.cheng_zhang_bei_lv()))

	# —— 轨道打击：走廊外（垂距超半宽）无事 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	lie_sha._gui_dao_qi_dian = yu.global_position \
			+ Vector2(0, JiQiChuan.GUI_DAO_BAN_KUAN * 3.0) \
			- Vector2(JiQiChuan.GUI_DAO_CHANG * 0.5, 0)
	lie_sha._jie_suan_gui_dao()
	_dui("轨道打击走廊外：无伤害", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))

	# —— 轨道打击：磁场护壁偏转 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	lie_sha._gui_dao_qi_dian = yu.global_position - Vector2(JiQiChuan.GUI_DAO_CHANG * 0.5, 0)
	yu._ci_chang_sheng_yu = 10.0
	yu._ci_chang_ban_jing = 300.0
	lie_sha._jie_suan_gui_dao()
	_dui("磁场护壁偏转轨道打击：无伤害", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0))
	yu._ci_chang_sheng_yu = 0.0

	# 第五艘候选同样只出本船两招（批次 30）
	lie_sha.si_le = false
	lie_sha._zheng_zai_chu_zhao = false
	lie_sha._leng_que.clear()
	lie_sha._zui_jin.clear()
	lie_sha._gang_shou_ji = false
	lie_sha.xue = lie_sha.zui_da_xue
	var chu_lie := lie_sha._ke_xuan_zhao()
	_dui("猎杀舰候选不出他船招（只出电磁脉冲/轨道打击）",
			chu_lie == JiQiChuan.ZHAO_DIAN_MAI or chu_lie == JiQiChuan.ZHAO_GUI_DAO
			or chu_lie == &"")
	lie_sha.queue_free()
	yu.queue_free()
	ZhangBen.dang_qian_ti_xing = ti_qian
	ZhangBen.yun_xuan_ji_shi = 0.0
	await get_tree().process_frame


# ---------- 用例组 4：结局画面 ----------

func _jie_ju_yan_chu_yan_shou() -> void:
	print("用例组 4：胜利结局画面（暂停→继续遨游→解锁）")
	# 结局画面会暂停整棵树：测试根节点设 ALWAYS 保证验收流程不被冻住
	process_mode = Node.PROCESS_MODE_ALWAYS
	var jie_ju: JieJuYanChu = JieJuYanChu.new()
	guan_bi_ci = 0
	jie_ju.guan_bi.connect(_shu_guan_bi)
	add_child(jie_ju)
	await _zhen(3)
	_dui("结局画面：开场即暂停世界", get_tree().paused)
	_dui("制作人员表非空", JieJuYanChu.ZHI_ZUO_MING_DAN.size() >= 8)
	_dui("「继续遨游」按钮初始隐藏", not jie_ju._ji_xu_an_niu.visible)
	jie_ju._tiao_guo()  # 快进：滚完/点击后亮按钮
	_dui("快进后「继续遨游」可见", jie_ju._ji_xu_an_niu.visible)
	jie_ju._on_ji_xu()  # 模拟点击：解锁 + 自释放
	await _zhen(3)
	_dui("点击继续遨游：广播关闭且解除暂停", guan_bi_ci == 1 and not get_tree().paused)
	_dui("结局画面已释放（世界不残留）", not is_instance_valid(jie_ju))
	process_mode = Node.PROCESS_MODE_INHERIT
