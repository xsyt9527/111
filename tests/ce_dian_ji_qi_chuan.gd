extends Node2D
# 批次 71A 热修①（玩家实测：释放主动技能卡住）验收：
# 根因：yu._shi_fang_fang_dian 对 di_ren_lie() 统一 mu.call("jia_dian_ma", liang, true) 双参
# （批次 42：玩家施加的控制吃「冰渊之握」时长加成）——di_ren_lie() 目标含机械船
# （"ji_qi_chuan" 组）时，船端旧签名 1 参 → SCRIPT ERROR 中断技能链路（技能放不出、表现卡住）。
# 修复：ji_qi_chuan.jia_dian_ma 签名补第二参（机械船忽略，不吃时长加成）。
# 断言：玩家 + 机械船同场，施放放电 → 船端满条失控触发（链路完整走到船端）+
# 施放函数 call 之后的表现在置位也走完；玩家账本电麻条不被误电（只打别人）。
# 行为口径：链路断言通过 = 双参 call 未被脚本报错中断（修复前船电麻/失控全不生效）。
# 运行：Godot --headless --path . res://tests/ce_dian_ji_qi_chuan_chang_jing.tscn --quit-after 12000
# 纪律：禁用裸 assert()；退出码是唯一门禁语言；测试打印不含「ERROR」字样。

var passed := 0
var failed := 0


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言不受走表影响
	# —— 玩家夹具（同 ce_chi_huo_da_zhao._xin_yu 口径）——
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 5
	ZhangBen.dang_qian_ti_xing = 5.0
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	yu.position = Vector2(600.0, 400.0)
	yu.zi_dong_yao_ji = false
	yu.wudi = true  # 只测技能链路：免疫接触伤
	add_child(yu)
	yu.set_process(false)  # 计时全部手动驱动
	# —— 机械船夹具：入树前注 chuan_xing，定住不跑 AI ——
	var chuan: JiQiChuan = load("res://scenes/JiQiChuan.tscn").instantiate()
	chuan.chuan_xing = 0
	chuan.process_mode = Node.PROCESS_MODE_DISABLED
	chuan.position = yu.position + Vector2(60.0, 0.0)  # 放电半径 90 内、嘴圈外
	add_child(chuan)
	for i in 4:
		await get_tree().process_frame
	await get_tree().physics_frame
	yu.scale = yu._ti_xing_vector()
	_dui(is_instance_valid(chuan) and not chuan.si_le, "夹具：机械船在场且未沉")
	_dui(chuan.dian_ma == 0.0, "夹具：放电前机械船电麻条为 0")
	_dui(ZhangBen.dian_ma == 0.0, "夹具：放电前玩家账本电麻条为 0")
	# —— 施放放电（直接走 _shi_fang_fang_dian：批次 42 双参链路）——
	var neng: NengLi = load("res://data/nengli/fang_dian_ma_bi.tres")
	ZhangBen.xuan_neng_li(neng)
	yu.zhu_dong_leng_que.clear()
	yu._shi_fang_fang_dian(neng, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	# 满条（shu_zhi=100）→ 船端 jia_dian_ma 内 _chu_fa_yun_xuan：电麻条清零 + 失控窗口打开。
	# 失控触发 = 双参 call 完整走到船端（修复前旧签名在这一 call 处脚本报错中断，船毫无反应）。
	_dui(chuan._yun_xuan_sheng_yu > 0.0,
			"放电链路走完：机械船满条失控触发（jia_dian_ma 双参签名兼容）")
	# _dian_ma_biao_xian 在 mu.call 之后才置位：它非零 = 施放函数后半段也没被中断
	_dui(yu._dian_ma_biao_xian > 0.0, "施放函数后半段走完：放电闪蓝表现已置位（call 后无中断）")
	_dui(ZhangBen.dian_ma == 0.0, "只打别人：玩家账本电麻条不被自己的放电误电")
	print("Results: %d passed, %d failed" % [passed, failed])
	# 收卷（与其余场景测试同口径）：先停声再等——掐断的流要墙钟时间才被音频线程释放
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)
