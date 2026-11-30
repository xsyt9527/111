extends Node2D
# 机械船三次独立遭遇（2026-11-29）验收：体型门槛触发、三艘船档案（招式/血量/主题色）、
# 渔网强制失控、追踪导弹、磁场护壁偏转新招、胜利结局画面（暂停→继续遨游→解锁）。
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
	print("========== 机械船三次遭遇验收开始 ==========")
	await _zao_yu_liu_cheng()
	await _chuan_xing_dang_an()
	await _xin_zhao_shi_zhan()
	await _jie_ju_yan_chu_yan_shou()
	print("Results: %d passed, %d failed" % [tong_guo, shi_bai])
	print("========== 机械船三次遭遇验收结束：失败 %d 项 ==========" % shi_bai)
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
	zb.deng_ji = 4
	_dui("Lv.4 不够第一艘门槛", not zb.chuan_zao_yu_ke_qi())
	zb.deng_ji = 5
	_dui("Lv.5 达第一艘门槛", zb.chuan_zao_yu_ke_qi())
	zb.kai_shi_ren_lei_zhan()
	_dui("Lv.5 开战：阶段切人类战且广播", zb.jie_duan == 1 and jie_duan_ci == 1)
	# 沉船一：+3 级（3 次升级信号）+ 回满血 + 回正常生态
	zb.dang_qian_ti_xing = zb.ti_xing_shang_xian()  # 垫满血再掉，避免误判死亡
	zb.shou_shang(3.0)  # 先掉血，验证奖励回满
	var ji_bie_qian: int = zb.deng_ji
	zb.chen_chuan(true)
	_dui("沉船一：+3 级（正常升级通道）", zb.deng_ji == ji_bie_qian + 3 and sheng_ji_ci == 3)
	_dui("沉船奖励回满当前体型", _xiang_deng(zb.dang_qian_ti_xing, zb.ti_xing_shang_xian()))
	_dui("沉船一后回正常生态", zb.jie_duan == 0 and jie_duan_ci == 2)
	_dui("Lv.8 不够第二艘门槛（奖励不误触发）", not zb.chuan_zao_yu_ke_qi())
	# 沉船二 → 沉船三（胜利，奖励延后）
	zb.deng_ji = 10
	zb.kai_shi_ren_lei_zhan()
	zb.chen_chuan(true)
	_dui("沉船二：计数 2", zb.yi_chen_chuan == 2)
	zb.deng_ji = 15
	zb.kai_shi_ren_lei_zhan()
	var san_ji_qian: int = zb.deng_ji
	zb.chen_chuan(false)
	_dui("沉船三：判胜利", zb.jie_ju == 1 and not zb.sheng_cun_zhong)
	_dui("第三艘奖励延后发放", zb.deng_ji == san_ji_qian and sheng_ji_ci == 6)
	# 继续游：世界解锁，时钟照走（本夹具先前已走 600 秒），不再有新船
	zb.ji_xu_you()
	zb.zou_ju_shi_jian(3.0)
	_dui("继续游：复活走表且门槛检测永久关门",
			zb.sheng_cun_zhong and _xiang_deng(zb.ju_nei_shi_jian, 603.0)
			and not zb.chuan_zao_yu_ke_qi())
	zb.chen_chuan_jiang_li()
	_dui("结局后补发 +3 级", zb.deng_ji == san_ji_qian + 3 and sheng_ji_ci == 9)
	zb.chong_zhi()
	_dui("重开：沉船数/阶段/结局全复位", zb.yi_chen_chuan == 0 and zb.jie_duan == 0 and zb.jie_ju == 0)
	zb.free()


# ---------- 用例组 2：三艘船档案 ----------

func _chuan_xing_dang_an() -> void:
	print("用例组 2：船型档案（名称/血量/主题色/招式组合）")
	_dui("三艘船档案齐备", JiQiChuan.CHUAN_XING_MING.size() == 3
			and JiQiChuan.CHUAN_XING_XUE.size() == 3
			and JiQiChuan.CHUAN_XING_YAN_SE.size() == 3
			and JiQiChuan.CHUAN_XING_ZHAO.size() == 3)
	_dui("血量递进 400/550/700", _xiang_deng(JiQiChuan.CHUAN_XING_XUE[0], 400.0)
			and _xiang_deng(JiQiChuan.CHUAN_XING_XUE[1], 550.0)
			and _xiang_deng(JiQiChuan.CHUAN_XING_XUE[2], 700.0))
	var quan := {}
	for zu in JiQiChuan.CHUAN_XING_ZHAO:
		for zhao in zu:
			quan[zhao] = true
	_dui("六招全库恰好被三艘船分完", quan.size() == JiQiChuan.ZHAO_QUAN_BU.size())
	_dui("三艘船招式互不重叠（各自独门招牌）",
			_wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[0], JiQiChuan.CHUAN_XING_ZHAO[1])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[1], JiQiChuan.CHUAN_XING_ZHAO[2])
			and _wu_jiao_ji(JiQiChuan.CHUAN_XING_ZHAO[0], JiQiChuan.CHUAN_XING_ZHAO[2]))
	_dui("chuan_xing_xue 越界夹取不炸",
			_xiang_deng(JiQiChuan.chuan_xing_xue(9), 700.0)
			and _xiang_deng(JiQiChuan.chuan_xing_xue(-3), 400.0))
	# 场景实例：chuan_xing 在入树前注入 → 血量/名称/招式组合/主题色就位
	for xing in 3:
		var chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
		chuan.chuan_xing = xing
		chuan.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(chuan)
		await get_tree().process_frame
		_dui("船型 %d：名称=%s" % [xing, JiQiChuan.CHUAN_XING_MING[xing]],
				chuan.chuan_ming() == JiQiChuan.CHUAN_XING_MING[xing])
		_dui("船型 %d：血量按档案（%d）" % [xing, int(JiQiChuan.CHUAN_XING_XUE[xing])],
				_xiang_deng(chuan.xue, JiQiChuan.CHUAN_XING_XUE[xing])
				and _xiang_deng(chuan.zui_da_xue, JiQiChuan.CHUAN_XING_XUE[xing]))
		var zu := chuan._chao_zu()
		_dui("船型 %d：招式组合恰好两招" % xing, zu.size() == 2)
		var qi_zhong := true
		for zhao in zu:
			if not JiQiChuan.CHUAN_XING_ZHAO[xing].has(zhao):
				qi_zhong = false
		_dui("船型 %d：两招都出自档案" % xing, qi_zhong)
		_dui("船型 %d：主题色与其它船不同" % xing,
				JiQiChuan.CHUAN_XING_YAN_SE[xing] != JiQiChuan.CHUAN_XING_YAN_SE[(xing + 1) % 3])
		_dui("船型 %d：船体染了主题色（可辨识）" % xing,
				chuan._chuan_ti.modulate != Color.WHITE)
		chuan.queue_free()
	await get_tree().process_frame


# ---------- 用例组 3：新招实战（渔网 / 导弹 / 磁场护壁偏转） ----------

func _xin_zhao_shi_zhan() -> void:
	print("用例组 3：渔网强制失控 / 追踪导弹 / 磁场护壁偏转")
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
	_dui("渔网伤害 0.6+9×0.04=0.96", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0 - 0.96))
	ZhangBen.yun_xuan_ji_shi = 0.0

	# —— 渔网：圈外玩家无事 ——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	wang_chuan._wang_dian = yu.global_position + Vector2(JiQiChuan.WANG_BAN_JING * 2.0, 0)
	wang_chuan._jie_suan_yu_wang()
	_dui("渔网罩圈外：无伤害无失控", _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0)
			and not ZhangBen.zai_kong_zhi())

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

	# —— 导弹：命中爆炸（AoE 伤害 1.0+9×0.04=1.36）——
	yu.wudi = false
	ZhangBen.dang_qian_ti_xing = 9.0
	dan_chuan._dao_dans.append({
		"pos": yu.global_position, "fang": Vector2.RIGHT, "sheng": 5.0})
	dan_chuan._geng_xin_dao_dans(0.016)
	_dui("导弹命中：AoE 爆炸并清空弹体", dan_chuan._dao_dans.is_empty()
			and _xiang_deng(ZhangBen.dang_qian_ti_xing, 9.0 - 1.36))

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
