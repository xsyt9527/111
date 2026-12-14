extends Node2D
# 批次 75（2026-12-09）自己运行游戏做回归实测——历史修复点回归 + 未反馈区冒烟：
#   Z 真局实测：自动开一局 Main.tscn，模拟游动/吞鱼/施放/相机跟手/大体型镜头——链路走完即 PASS
#   A 击杀者记录三分支（批次 68 首修点：zhang_ben.ji_lu_sha_shou 双参 get 曾崩）
#   B 地图边界 ±15000 不夹回 / 21000 夹回（外海 20000 半径；相机 limit 解除在 Z5 钉）
#   C boss 保护移除：霸体全额承伤 + 易伤 ×1.5（BA_TI_JIAN_SHANG=1.0）
#   D 开局 60s 只刷 1 档（抽样+上限压值）+ 隐藏发育 buff 吞下锁 ×1.5 / 70s 归一
#   E 任务依赖实体在场 + 屏幕边缘追踪箭头（贴边/朝向/距离）
#   F 随机进化按钮金面板/3选1 共享每局 1 次计数（双向置灰 + 演出收口）
#   G 图鉴六页卡片不溢出（四列统一卡高 + 文字不出卡框 + 总宽不超可视宽）
#   H 放电类技能对机械船（失控条 + 电麻表现，账本不记 boss 伤）
#   I 练习场进出状态快照还原（等级/经验/体型/技能槽回填）
#   J 隐藏主动技增强（范围 ×1.5）+ 全屏色层五色 + 0.2s 慢动作双互斥
#   K 迁徙大军事件（4 波温和鱼 160~260 慢速横穿，35s 收口）
#   L 未反馈区冒烟：存档读写往返 / 商店购买与封顶 / 每日挑战种子 / 珍珠收支 / 时间宝箱开箱
# 运行：Godot --headless --path . res://tests/ce_pi_ci75_hui_gui.tscn --quit-after 12000
# 纪律：禁用裸 assert()；玩家临时档用 CunDang.lu_jing 隔离（批次 71A 口径），收卷还原真档

const YU_NPC_CHANG_JING := preload("res://scenes/YuNpc.tscn")
const TU_JIAN_CHANG_JING := preload("res://scenes/TuJian.tscn")
const JIN_HUA_CHUANG := preload("res://scenes/JinHuaDanChuang.tscn")
const NENG_LI_CHUANG := preload("res://scenes/NengLiDanChuang.tscn")
const LIAN_XI_CHANG_CHANG_JING := preload("res://scenes/LianXiChang.tscn")
const CHENG_YU := preload("res://data/yuzhong/cheng_yu.tres")
const LAN_YU := preload("res://data/yuzhong/lan_yu.tres")
const WU_ZEI := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const WU_ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const YU_QUN_JIAO_BEN := preload("res://scripts/yu_qun.gd")
const QIAN_XI_JIAO_BEN := preload("res://scripts/shi_jian_qian_xi.gd")
const SUI_JI_JIAO_BEN := preload("res://scripts/sui_ji_shi_jian.gd")
const YIN_CANG := preload("res://scripts/yin_cang_ji_ku.gd")
const YIN_CANG_SE_CENG_JIAO_BEN := preload("res://scripts/yin_cang_se_ceng.gd")
const SHANG_DIAN_JIAO_BEN := preload("res://scripts/shang_dian.gd")

var yu: Node2D = null  # RenWuBan._zhao_wan_jia 读 current_scene.yu（E 段追踪箭头用）
var passed := 0
var failed := 0
var _wan_jia_xu := 0


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确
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


func _zao_yu(tixing_zhi: float, wei: Vector2, yu_zhong_wen := "") -> YuNpc:
	var npc: YuNpc = load("res://scenes/YuNpc.tscn").instantiate()
	if yu_zhong_wen != "":
		npc.yu_zhong = load("res://data/yuzhong/" + yu_zhong_wen)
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
	var yu_wan: Yu = load("res://scenes/Yu.tscn").instantiate()
	_wan_jia_xu += 1
	yu_wan.position = Vector2(600.0 + 600.0 * float(_wan_jia_xu), 400.0)
	yu_wan.zi_dong_yao_ji = false
	yu_wan.wudi = true
	yu_wan._fu_chong_li_chang = true
	add_child(yu_wan)
	await get_tree().physics_frame
	yu_wan.scale = yu_wan._ti_xing_vector()
	return yu_wan


func _shou_ji_biao_qian(gen: Node, list: Array) -> void:
	for xiao in gen.get_children():
		if xiao is Label:
			list.append(xiao)
		_shou_ji_biao_qian(xiao, list)


func _pao() -> void:
	print("pi_ci75：运行游戏回归实测——12 个历史修复点 + 5 个未反馈区冒烟")
	# 玩家临时档隔离（批次 71A 口径）：记真档路径，切临时档跑全程，收卷还原
	var zhen_lu_jing: String = CunDang.lu_jing
	CunDang.lu_jing = "user://ce_pi_ci75_linshi_cundang.json"
	if FileAccess.file_exists(CunDang.lu_jing):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CunDang.lu_jing))  # 清上次 run 残留：测试可重复
	CunDang.zai_ru()
	CunDang.sheng_li_ci_shu = 1  # 跳首局教学：教学时间轴会暂停整棵树，Z 段真局必须可跑

	await _ce_zhen_ju()
	await _ce_ji_sha_zhe()
	await _ce_bian_jie()
	await _ce_boss_jian_shang()
	await _ce_kai_ju_fa_yu()
	await _ce_ren_wu_jian_tou()
	await _ce_sui_ji_jin_hua()
	await _ce_tu_jian_lie_ye()
	await _ce_fang_dian_ji_chuan()
	await _ce_lian_xi_chang()
	await _ce_yin_cang_se_ceng()
	await _ce_qian_xi_da_jun()
	await _ce_wei_fan_kui_qu()

	# 收卷：还原真档路径重读盘（临时档用完即弃，真档不落笔）
	CunDang.lu_jing = zhen_lu_jing
	CunDang.zai_ru()
	ZhangBen.chong_zhi()
	var ban_shou := get_node("/root/RenWuBan")
	ban_shou.ren_wu_zu.clear()
	ban_shou.zai_chang.clear()
	ban_shou.zai_chang_jie_dian.clear()
	ban_shou.qi_yong = false
	ban_shou.shi_dong = false
	print("pi_ci75_hui_gui_wan_bi")


# ================= Z：真局实测（自动开一局） =================

func _ce_zhen_ju() -> void:
	print("Z：真局实测——自动开一局，游动/吞鱼/施放/相机")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60  # 真局口径：防吞鱼升级弹窗暂停（批次 71 I 组同口径）
	CunDang.qing_chu_zhong_tu()
	var zhu_chang: Node2D = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	# 预置"已进化"：≥6 级进局会弹进化三选一并暂停整树等选择（真局预期），测试需要局能自动跑
	ZhangBen.dang_qian_jin_hua = JinHuaKu.zhao(JinHuaKu.quan_bu()[0].bian_hao)
	add_child(zhu_chang)
	await get_tree().create_timer(1.2).timeout
	var zhu_yu: Yu = zhu_chang.get("yu")
	var zhu_jing: Camera2D = zhu_chang.get("camera")
	_dui(zhu_yu != null and is_instance_valid(zhu_yu), "Z1：真局玩家在场（Main.tscn 实跑）")
	if zhu_yu == null:
		zhu_chang.queue_free()
		await get_tree().process_frame
		return
	zhu_yu.zi_dong_yao_ji = false  # 测试口径：钉住吞鱼链路只吃我喂的那条
	zhu_yu._fu_chong_li_chang = true
	if zhu_jing != null:
		_dui(zhu_jing.zoom.x > 0.95, "Z1b：开局镜头不拉远（zoom %.3f）" % zhu_jing.zoom.x)
	# 模拟游动：注入键盘 D 键（Main._du_qu_fang_xiang 键盘优先，是真输入链路）
	var an_xia := InputEventKey.new()
	an_xia.physical_keycode = KEY_D
	an_xia.pressed = true
	Input.parse_input_event(an_xia)
	var qi_x: float = zhu_yu.global_position.x
	await get_tree().create_timer(1.0).timeout
	var an_fang := InputEventKey.new()
	an_fang.physical_keycode = KEY_D
	an_fang.pressed = false
	Input.parse_input_event(an_fang)
	var yi_dong: float = zhu_yu.global_position.x - qi_x
	_dui(yi_dong > 30.0, "Z2：键盘注入游动位移 >30px（实际 %.0f）" % yi_dong)
	# 吞鱼（开局隐藏发育 buff ×1.5 锁定）
	_dui(absf(zhu_yu._kai_ju_jia_cheng_bei() - 1.5) < 0.001,
			"Z3a：开局 60s 隐藏发育 buff ×1.5（吞下锁倍率）")
	var tun_yu: YuNpc = YU_NPC_CHANG_JING.instantiate()
	tun_yu.yu_zhong = CHENG_YU
	tun_yu.ai_kai_qi = false
	tun_yu.sudu = 0.0
	add_child(tun_yu)
	tun_yu.global_position = zhu_yu.global_position
	await get_tree().process_frame
	var jing_qian: float = float(ZhangBen.jing_yan)
	zhu_yu._chi_diao(tun_yu)
	_dui(zhu_yu._xiao_hua.size() >= 1, "Z3b：真局吞鱼入消化槽")
	await get_tree().create_timer(1.0).timeout  # 真帧先消化一段，再快进同一条结算函数
	zhu_yu._zou_xiao_hua(10.0)
	# 活局口径：真局在跑，玩家嘴圈可能已吞进新鱼，槽不必然空；钉死的是第一条的结算入账
	_dui(float(ZhangBen.jing_yan) > jing_qian,
			"Z3c：真局消化链路走完（第一条已结算，经验 %0.f → %.0f）" % [jing_qian, float(ZhangBen.jing_yan)])
	# 施放放电：冷却表写入 = 施放链路走完
	var fang_dian := NengLiKu.zhao(&"fang_dian_ma_bi")
	ZhangBen.xuan_neng_li(fang_dian)
	await get_tree().process_frame
	zhu_yu.shi_fang_zhu_dong(fang_dian)
	_dui(zhu_yu.zhu_dong_leng_que.has(fang_dian.bian_hao), "Z4：真局施放放电——冷却表已写入")
	# 相机跟手 + limit 解除（外海随便游）
	zhu_yu.global_position = Vector2(9000.0, -9000.0)
	await get_tree().create_timer(2.0).timeout
	if zhu_jing != null:
		_dui(absf(zhu_jing.limit_left - (-10000000.0)) < 1.0, "Z5a：外海四向相机 limit 已解除")
		var gen_shou: float = zhu_jing.global_position.distance_to(zhu_yu.global_position)
		_dui(gen_shou < 300.0, "Z5b：远端相机跟手（距离 %.0fpx）" % gen_shou)
		# 大体型镜头顶格拉远 2.5×
		var ti_qian: float = ZhangBen.dang_qian_ti_xing
		ZhangBen.dang_qian_ti_xing = 100.0
		await get_tree().create_timer(2.0).timeout
		_dui(absf(zhu_jing.zoom.x - 0.4) < 0.02, "Z6：体型 100 → 镜头顶格 2.5×（zoom %.3f）" % zhu_jing.zoom.x)
		ZhangBen.dang_qian_ti_xing = ti_qian
	zhu_chang.queue_free()
	await get_tree().process_frame
	get_tree().paused = false  # 真局任何暂停源残留都掐掉，后续段必须可跑
	ZhangBen.chong_zhi()


# ================= A：击杀者记录 =================

func _ce_ji_sha_zhe() -> void:
	print("A：击杀者记录——被鱼咬死/无来源死/清零（批次 68 首修点）")
	var wan_a: Yu = await _xin_yu(2.0)
	wan_a._si_wang_zhong = true  # 测试逃生口：死亡只判账本，不切结算页
	var xiong_shou := _zao_yu(0.05, wan_a.global_position + Vector2(60.0, 0.0), "cheng_yu.tres")
	wan_a._shoushang(999.0, xiong_shou)  # 真实受击入口：内部先 ji_lu_sha_shou 再扣账本
	_dui(ZhangBen.si_yu_shui != "", "A1：被鱼咬死 → 凶手显示名入账（%s）" % ZhangBen.si_yu_shui)
	_dui(ZhangBen.ben_ju_sha_shou_ming != "" and ZhangBen.ben_ju_sha_shou_ti_xing > 0.0,
			"A2：ji_lu_sha_shou 链路走完（名字+体型双参已修不崩）")
	ZhangBen.chong_zhi()  # 复活口径：再来一次清账本
	wan_a._shoushang(999.0, null)
	_dui(ZhangBen.si_yu_shui == "", "A3：无来源死 → 凶手名回退空串")
	ZhangBen.chong_zhi()
	_dui(ZhangBen.si_yu_shui == "" and ZhangBen.ben_ju_sha_shou_ming == "", "A4：chong_zhi 清零不残留")


# ================= B：地图边界 =================

func _ce_bian_jie() -> void:
	print("B：地图边界——外海 20000px 半径（批次 68）")
	var wan_b: Yu = await _xin_yu(2.0)
	wan_b.global_position = Vector2(-15000.0, 15000.0)
	await get_tree().physics_frame
	_dui(wan_b.global_position.distance_to(Vector2(-15000.0, 15000.0)) < 1.0,
			"B1：±15000px 外海不夹回")
	wan_b.global_position = Vector2(21000.0, 0.0)
	wan_b._xian_zhi_zai_di_tu_nei()  # 夹回在位移层驱动（yu.gd:668-669），静止时显式走同一调用点
	_dui(wan_b.global_position.distance_to(Vector2(21000.0, 0.0)) < 1.0,
			"B2a：x=21000 外海纵深不夹回（活动区 = 九宫外扩 20000 矩形，批次 68 放宽）")
	wan_b.global_position = Vector2(24500.0, 0.0)
	wan_b._xian_zhi_zai_di_tu_nei()
	_dui(wan_b.global_position.x < 24110.0,
			"B2b：超出矩形硬边界（4128+20000=24128）夹回（x=%.0f）" % wan_b.global_position.x)


# ================= C：boss 保护移除 =================

func _ce_boss_jian_shang() -> void:
	print("C：boss 保护移除——霸体全额承伤 + 易伤 ×1.5（批次 71）")
	var wan_c: Yu = await _xin_yu(5.0)
	var zei: YuNpc = YU_NPC_CHANG_JING.instantiate()
	zei.set_script(WU_ZEI_JIAO_BEN)
	zei.yu_zhong = WU_ZEI
	zei.wan_jia = wan_c
	zei.ai_kai_qi = false
	zei.process_mode = Node.PROCESS_MODE_DISABLED
	# 载荷必须 add_child 前喂（_ready 末尾应用）：血池 = 体型上限×45，落伤不会被 0.5 下限钳
	zei.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(float(ZhangBen.ti_xing_shang_xian())), 0, 0)
	add_child(zei)
	_dui(absf(zei.BA_TI_JIAN_SHANG - 1.0) < 0.0001, "C1：BA_TI_JIAN_SHANG=1.0（霸体减伤 70% 常量已删）")
	zei.ren_xing_zhuang_tai = 1  # 霸体阶段
	var ti_0: float = zei.tixing
	zei.shou_dao_yao_ji(10.0, wan_c)
	_dui(absf(zei.tixing - (ti_0 - 10.0)) < 0.001, "C2：霸体阶段全额承伤（%.1f）" % (ti_0 - zei.tixing))
	zei.ren_xing_zhuang_tai = 2  # 易伤阶段
	var ti_1: float = zei.tixing
	zei.shou_dao_yao_ji(10.0, wan_c)
	_dui(absf(zei.tixing - (ti_1 - 15.0)) < 0.001, "C3：易伤阶段 ×1.5（%.1f）" % (ti_1 - zei.tixing))
	zei.queue_free()


# ================= D：开局 60s 只刷 1 档 + 隐藏发育 buff =================

func _ce_kai_ju_fa_yu() -> void:
	print("D：开局 60s 只刷 1 档 + 隐藏发育 buff（批次 68 开局手感）")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 1
	ZhangBen.ju_nei_shi_jian = 20.0
	var yq := Node2D.new()
	yq.set_script(YU_QUN_JIAO_BEN)
	var ds := Timer.new()
	ds.name = "Dingshi"  # yu_qun.gd @onready 取 $Dingshi：纯脚本 .new() 必须自备子节点
	ds.one_shot = true
	yq.add_child(ds)
	add_child(yq)
	await get_tree().process_frame
	var quan_yi_dang := true
	for i in 1000:
		var z = yq._chou_yu_zhong()
		if z != null and z.dengji > 1:
			quan_yi_dang = false
	_dui(quan_yi_dang, "D1：t=20s 抽样 1000 条全 1 档（开局只刷小孩鱼）")
	_dui(yq.kai_ju_shang_xian_ya_zhi(10, 1, 0.0) == 1, "D2a：t=0 上限压到 1 档")
	_dui(yq.kai_ju_shang_xian_ya_zhi(10, 5, 0.0) == 10, "D2b：Lv>2 玩家不压上限")
	_dui(yq.kai_ju_shang_xian_ya_zhi(10, 1, 60.0) == 10, "D2c：t=60s 线性放开回原分布")
	var ce_zhong: Array[YuZhong] = [LAN_YU, CHENG_YU]  # 钻光鱼 1 档 / 狮子鱼 2 档（pi_ci68 同源）
	yq.yu_zhong_zu = ce_zhong
	yq._dang = 2  # 过 40s 延迟池门槛的房间：2 档鱼才能在池里
	ZhangBen.ju_nei_shi_jian = 60.0
	var er_dang_shu := 0
	for i in 500:
		var z2 = yq._chou_yu_zhong(1)
		if z2 != null and z2.bian_hao == &"cheng_yu":
			er_dang_shu += 1
	_dui(er_dang_shu > 0, "D3：60s 放开期已过 → 2 档狮子鱼回归野外池（%d/500）" % er_dang_shu)
	yq.queue_free()
	# 吞下锁倍率：60s 内 ×1.5，70s 后归一
	var wan_d: Yu = await _xin_yu(2.0)
	ZhangBen.ju_nei_shi_jian = 20.0
	var fish_d := _zao_yu(0.05, wan_d.global_position + Vector2(40.0, 0.0), "lan_yu.tres")
	wan_d._chi_diao(fish_d)
	var suo_1_5: bool = wan_d._xiao_hua.size() >= 1 and absf(wan_d._xiao_hua[0].kai_ju_bei - 1.5) < 0.001
	_dui(suo_1_5, "D4a：60s 内吞 3 档——发育 buff 吞下锁 ×1.5")
	wan_d._zou_xiao_hua(5.0)
	_dui(wan_d._xiao_hua.is_empty(), "D4b：消化结算完成")
	ZhangBen.ju_nei_shi_jian = 70.0
	var fish_d2 := _zao_yu(0.05, wan_d.global_position + Vector2(40.0, 0.0), "lan_yu.tres")
	wan_d._chi_diao(fish_d2)
	var suo_1: bool = wan_d._xiao_hua.size() >= 1 and absf(wan_d._xiao_hua[0].kai_ju_bei - 1.0) < 0.001
	_dui(suo_1, "D4c：70s 后倍率归 1.0（buff 只罩发育期）")
	wan_d._zou_xiao_hua(5.0)


# ================= E：任务依赖实体在场 + 追踪箭头 =================

func _ce_ren_wu_jian_tou() -> void:
	print("E：任务依赖实体在场 + 屏幕边缘追踪箭头（批次 68/72）")
	var ban: CanvasLayer = get_node("/root/RenWuBan")
	ban.qi_yong = true
	ban.shi_dong = true
	var mo_ban := {}
	for mo in RenWuBan.MO_BAN_CHI:
		if String(mo.get("yi_lai", &"")) == "bao_xiang":
			mo_ban = mo
			break
	if mo_ban.is_empty():
		_dui(false, "E0：任务模板池含宝箱依赖模板（yi_lai=bao_xiang）")
		ban.qi_yong = false
		ban.shi_dong = false
		return
	var ren: RefCounted = RenWuBan.RenWu.new()
	ren.mo_ban = mo_ban
	ren.mu_biao = 1
	# 依赖实体未在场：不上板
	ban.ren_wu_zu = []
	ban.zai_chang.clear()
	ban.zai_chang_jie_dian.clear()
	var lou_0 := true
	for i in 200:
		var h: Dictionary = ban._chou_mo_ban({})  # 签名收排除表：不在场时宝箱依赖模板全排除
		if String(h.get("yi_lai", &"")) == "bao_xiang":
			lou_0 = false
	_dui(lou_0, "E1：依赖实体未在场 → 开宝箱任务不上板（200 抽全排除）")
	# 实体在场：放行 + 箭头
	var wan_jia := Node2D.new()
	add_child(wan_jia)
	yu = wan_jia  # _zhao_wan_jia 读 current_scene.yu
	var mu_biao := Node2D.new()
	add_child(mu_biao)
	mu_biao.global_position = Vector2(1200.0, -2400.0)
	ban.ren_wu_zu = [ren]
	ban.zai_chang_bian(&"bao_xiang", true, mu_biao)
	_dui(ban.zai_chang_jie_dian.get(&"bao_xiang") == mu_biao, "E2：放行携带实体引用 → zai_chang_jie_dian 登记")
	var chou_dao := false
	for i in 200:
		if String(ban._chou_mo_ban({}).get("yi_lai", &"")) == "bao_xiang":
			chou_dao = true
	_dui(chou_dao, "E2b：实体在场 → 开宝箱任务进候选池（200 抽可中）")
	ban.geng_xin(0.016)
	_dui(ban._zhi_jian.visible and ban._zhi_jian_ju.visible, "E3：目标在场 → 箭头+距离小字显示")
	var chao: Vector2 = mu_biao.global_position - wan_jia.global_position
	_dui(absf(ban._zhi_jian.rotation - chao.angle()) < 0.001, "E3b：箭头指向目标方向")
	var shi_kou := get_viewport().get_visible_rect().size
	var wei: Vector2 = ban._zhi_jian.position
	var tie_bian := wei.x <= RenWuBan.ZHI_JIAN_BIAN_JU + 1.0 \
			or wei.x >= shi_kou.x - RenWuBan.ZHI_JIAN_BIAN_JU - 1.0 \
			or wei.y <= RenWuBan.ZHI_JIAN_BIAN_JU + 1.0 \
			or wei.y >= shi_kou.y - RenWuBan.ZHI_JIAN_BIAN_JU - 1.0
	_dui(tie_bian, "E3c：箭头贴屏幕边缘（52px 边距带）")
	# 撤回：双表擦除 + 箭头隐藏
	ban.zai_chang_bian(&"bao_xiang", false)
	_dui(not ban.zai_chang.has(&"bao_xiang") and not ban.zai_chang_jie_dian.has(&"bao_xiang"),
			"E4：撤回 → zai_chang / zai_chang_jie_dian 双表擦除")
	ban.geng_xin(0.016)
	_dui(not ban._zhi_jian.visible and not ban._zhi_jian_ju.visible, "E4b：目标离场 → 箭头隐藏")
	# 还原
	ban.ren_wu_zu.clear()
	ban.zai_chang.clear()
	ban.zai_chang_jie_dian.clear()
	ban.qi_yong = false
	ban.shi_dong = false
	yu = null
	wan_jia.queue_free()
	mu_biao.queue_free()


# ================= F：随机进化按钮共享计数 =================

func _ce_sui_ji_jin_hua() -> void:
	print("F：随机进化按钮——金面板/3选1 共享每局 1 次计数（批次 69）")
	var yi_dian_bei_fen := CunDang.yi_dian_liang_jin_hua.duplicate(true)
	var chi := Node.new()
	chi.name = "TanChuangChi"
	add_child(chi)
	var jin: CanvasLayer = JIN_HUA_CHUANG.instantiate()
	var neng: CanvasLayer = NENG_LI_CHUANG.instantiate()
	chi.add_child(neng)  # 节点名 NengLiDanChuang：_on_sui_ji_dian 经 get_parent() 找它
	chi.add_child(jin)
	await get_tree().process_frame
	_dui(neng.sui_ji_sheng_yu() == 1, "F1：每局随机进化共享计数 = 1")
	jin._on_sui_ji_dian()  # 金面板内点随机进化：与升级 3 选 1 共享同一计数与结算
	await get_tree().process_frame
	_dui(neng.sui_ji_sheng_yu() == 0, "F2：金面板点随机进化 → 共享计数耗尽")
	jin._geng_xin_sui_ji_an_niu()  # 真局口径：面板每次打开刷新按钮态（打开即 _geng_xin 收口）
	_dui(jin.sui_ji_an_niu.disabled, "F3a：金面板随机按钮置灰")
	neng._geng_xin_sui_ji_an_niu()
	_dui(neng._sui_ji_an_niu.disabled, "F3b：3选1 面板随机按钮同步置灰（双向生效）")
	await get_tree().create_timer(5.8).timeout  # 随机三件套演出 5.4s 收口
	_dui(ZhangBen.dang_qian_jin_hua != null and not get_tree().paused,
			"F4：随机三件套入账（dang_qian_jin_hua 已记录）且演出收口不卡暂停")
	CunDang.yi_dian_liang_jin_hua = yi_dian_bei_fen  # 图鉴点亮不落档（口径同批次 69）
	jin.queue_free()
	neng.queue_free()
	chi.queue_free()
	ZhangBen.chong_zhi()
	await get_tree().process_frame


# ================= G：图鉴六页卡片不溢出 =================

func _ce_tu_jian_lie_ye() -> void:
	print("G：图鉴六页卡片不溢出（批次 70 autowrap 修复回归）")
	var tu_jian: CanvasLayer = TU_JIAN_CHANG_JING.instantiate()
	add_child(tu_jian)
	await get_tree().create_timer(0.5).timeout
	var gun_dong: Control = tu_jian.get_node("GunDong")
	var ye_zu: Array = ["chuan", "yu", "jin_hua", "zhu_dong", "bei_dong", "yi_wu"]
	var ye_lie := {"chuan": 4, "yu": 4, "jin_hua": 3, "zhu_dong": 4, "bei_dong": 4, "yi_wu": 4}  # jin_hua 页本就 3 列（tu_jian.gd:313）
	var xu := 0
	for ye in ye_zu:
		xu += 1
		tu_jian._qie_huan(ye)
		await get_tree().process_frame
		await get_tree().process_frame
		var ge: GridContainer = tu_jian.wang_ge
		var kuan_hao: bool = ge.columns == int(ye_lie[ye]) and ge.size.x <= gun_dong.size.x + 8.0
		_dui(kuan_hao, "G%da：%s 页 %d 列且总宽不超可视宽（%.0f/%.0f）" % [xu, ye, int(ye_lie[ye]), ge.size.x, gun_dong.size.x])
		var ka_gao := -1.0
		var yi_chu := false
		for ka in ge.get_children():
			if not (ka is Control) or not ka.visible:
				continue
			if ka_gao < 0.0:
				ka_gao = ka.size.y
			var biao_qian: Array = []
			_shou_ji_biao_qian(ka, biao_qian)
			var kuang := Rect2(ka.global_position, ka.size)
			for biao in biao_qian:
				var ju: Rect2 = biao.get_global_rect()
				if ju.position.x < kuang.position.x - 8.0 or ju.end.x > kuang.end.x + 8.0 \
						or ju.position.y < kuang.position.y - 8.0 or ju.end.y > kuang.end.y + 8.0:
					yi_chu = true
		_dui(not yi_chu and ka_gao > 0.0,
				"G%db：%s 页文字不出卡框（8px 容差，首卡高 %.0f）" % [xu, ye, ka_gao])
	tu_jian.queue_free()
	await get_tree().process_frame


# ================= H：放电类技能对机械船 =================

func _ce_fang_dian_ji_chuan() -> void:
	print("H：放电类技能对机械船（双参签名兼容，批次 69/71）")
	var wan_h: Yu = await _xin_yu(2.0)
	var chuan: Node2D = (load("res://scenes/JiQiChuan.tscn") as PackedScene).instantiate()
	chuan.chuan_xing = 0
	chuan.process_mode = Node.PROCESS_MODE_DISABLED  # 入树前定死：船不跑 AI，放电链路手动喂
	chuan.position = wan_h.global_position + Vector2(60.0, 0.0)  # 放电半径 90 内、嘴圈外
	add_child(chuan)
	for i in 4:
		await get_tree().process_frame
	await get_tree().physics_frame
	var neng := NengLiKu.zhao(&"fang_dian_ma_bi")
	ZhangBen.xuan_neng_li(neng)
	wan_h.zhu_dong_leng_que.clear()
	wan_h._shi_fang_fang_dian(neng, 1)  # 批次 42 双参链路直走（ce_dian_ji_qi_chuan 同口径）
	await get_tree().process_frame
	await get_tree().process_frame
	var yun_sheng_yu_v = chuan.get("_yun_xuan_sheng_yu")
	_dui(yun_sheng_yu_v != null and float(yun_sheng_yu_v) > 0.0,
			"H1：放电命中机械船 → 失控条上膛（jia_dian_ma 双参签名兼容）")
	var biao_v = wan_h.get("_dian_ma_biao_xian")
	_dui(biao_v != null and float(biao_v) > 0.0, "H2：施放后半段走完——放电闪蓝表现已置位")
	_dui(ZhangBen.dian_ma == 0, "H3：机械船失控不计入账本 boss 伤")
	chuan.queue_free()


# ================= I：练习场进出快照还原 =================

func _ce_lian_xi_chang() -> void:
	print("I：练习场进出状态快照还原（批次 74）")
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 3
	ZhangBen.jing_yan = 7.0
	ZhangBen.dang_qian_ti_xing = 2.5
	ZhangBen.xuan_neng_li(NengLiKu.zhao(&"kuang_bao"))
	ZhangBen.zhu_dong_dang[&"kuang_bao"] = 1
	var chang: Node2D = LIAN_XI_CHANG_CHANG_JING.instantiate()
	add_child(chang)
	await get_tree().create_timer(1.0).timeout
	_dui(ZhangBen.deng_ji == 8, "I1：进练习场快照切换（固定 8 级，实际 %d）" % ZhangBen.deng_ji)
	_dui(absf(ZhangBen.dang_qian_ti_xing - ZhangBen.ti_xing_shang_xian()) < 0.01,
			"I2：练习场体型回满 8 级上限（%.1f）" % ZhangBen.dang_qian_ti_xing)
	remove_child(chang)  # remove_child 立即触发 _exit_tree 还原（批次 71 E 组口径）
	await get_tree().process_frame
	_dui(ZhangBen.deng_ji == 3 and absf(ZhangBen.jing_yan - 7.0) < 0.01,
			"I3：退场等级/经验回填（%d 级 / %.1f 经验）" % [ZhangBen.deng_ji, ZhangBen.jing_yan])
	_dui(absf(ZhangBen.dang_qian_ti_xing - 2.5) < 0.01, "I3b：退场体型回填 2.5")
	_dui(ZhangBen.zhu_dong_dang.has(&"kuang_bao") and ZhangBen.zhu_dong_dang.size() == 1,
			"I4：技能槽回填（仅狂暴 1 枚）")
	chang.queue_free()
	ZhangBen.chong_zhi()


# ================= J：隐藏技增强 + 全屏色层 + 慢动作 =================

func _ce_yin_cang_se_ceng() -> void:
	print("J：隐藏主动技增强 + 全屏五色色层 + 0.2s 慢动作（批次 72/74）")
	_dui(absf(YIN_CANG.YIN_CANG_FAN_WEI_BEI - 1.5) < 0.001, "J1：隐藏技范围增强 ×1.5 常量在位")
	var wan_j: Yu = await _xin_yu(5.0)
	var ya_qiang := NengLiKu.zhao(&"shen_hai_ya_qiang")
	ZhangBen.zhu_dong_zu.append(ya_qiang)
	ZhangBen.zhu_dong_dang[ya_qiang.bian_hao] = 1
	wan_j.shi_fang_zhu_dong(ya_qiang)
	await get_tree().create_timer(0.35).timeout
	var ceng: CanvasLayer = get_tree().root.get_node_or_null("YinCangSeCeng")
	if ceng == null:
		for c in get_tree().root.get_children():
			if c.get_script() == YIN_CANG_SE_CENG_JIAO_BEN:
				ceng = c
				break
	_dui(ceng != null, "J2：施放隐藏技 → 全屏色层懒建")
	var kuai: ColorRect = null
	if ceng != null:
		kuai = ceng.get_node_or_null("QuanPingSe")
		_dui(ceng.layer >= 100, "J2b：色层压最顶（layer=%d）" % ceng.layer)
		_dui(kuai != null and kuai.mouse_filter == Control.MOUSE_FILTER_IGNORE,
				"J2c：色层不挡点按（mouse_filter=忽略）")
		if kuai != null:
			_dui(absf(kuai.color.a - 0.20) < 0.02, "J2d：深海压强峰值 alpha 0.20（实际 %.3f）" % kuai.color.a)
			_dui(absf(kuai.color.r - 0.52) < 0.02 and absf(kuai.color.g - 0.68) < 0.02,
					"J2e：色相=深海压强深蓝白")
	await get_tree().create_timer(1.3).timeout
	if kuai != null:
		_dui(kuai.color.a == 0.0, "J2f：淡出收口 alpha 归零不残留")
	# 0.2s 慢动作 + 时停闸门双互斥
	YIN_CANG._man_dong_qi_dong(wan_j)
	_dui(absf(Engine.time_scale - 0.3) < 0.001, "J3a：大招落 0.2s 慢动作（流速 0.3）")
	await get_tree().create_timer(0.45).timeout
	_dui(absf(Engine.time_scale - 1.0) < 0.001, "J3b：墙钟 0.2s 自动恢复 1.0")
	ZhangBen.jin_hua_dong_jie = true
	YIN_CANG._man_dong_qi_dong(wan_j)
	_dui(absf(Engine.time_scale - 1.0) < 0.001, "J3c：时停闸门让位不叠慢动作")
	ZhangBen.jin_hua_dong_jie = false


# ================= K：迁徙大军事件 =================

func _ce_qian_xi_da_jun() -> void:
	print("K：迁徙大军事件——4 波温和鱼 160~260 慢速横穿（批次 74）")
	ZhangBen.chong_zhi()
	var wan_k: Yu = await _xin_yu(3.0)
	var da_jun := QIAN_XI_JIAO_BEN.new()
	da_jun.wan_jia = wan_k
	da_jun.cong_zuo = true
	da_jun.rng.seed = 20261209
	add_child(da_jun)
	await get_tree().process_frame
	da_jun.jie_suan_yi_zhen(0.0001)  # _bo_ji_shi=0 起手：手动放第一波（不依赖自动帧时机）
	var bo_yu: Array = da_jun.get_children().filter(func(n): return n is YuNpc)
	_dui(bo_yu.size() >= 4 and bo_yu.size() <= 5, "K1：第一波 4~5 条（实际 %d）" % bo_yu.size())
	var gui_ge := bo_yu.size() > 0
	for y in bo_yu:
		if y.sudu < 160.0 - 0.001 or y.sudu > 260.0 + 0.001 \
				or y.ai_kai_qi or y.gong_ji_yu_wang or y.fangxiang != 1.0:
			gui_ge = false
	_dui(gui_ge, "K2：温和慢速横穿口径（160~260 / 关AI / 不咬人 / 向右）")
	da_jun.jie_suan_yi_zhen(10.0)
	da_jun.jie_suan_yi_zhen(10.0)
	da_jun.jie_suan_yi_zhen(10.0)  # t≈30：35s 过境窗口内第 2/3/4 波齐
	bo_yu = da_jun.get_children().filter(func(n): return n is YuNpc)
	_dui(bo_yu.size() >= 16 and bo_yu.size() <= 20, "K3：四波共 16~20 条（实际 %d）" % bo_yu.size())
	da_jun.jie_suan_yi_zhen(10.0)  # t≈40 > 35：过境收口
	_dui(da_jun.is_queued_for_deletion(), "K4：过境结束随控制器收口离场（鱼一起带走）")


# ================= L：未反馈区冒烟（存档/商店/每日挑战/珍珠/时间宝箱） =================

func _ce_wei_fan_kui_qu() -> void:
	print("L：未反馈区冒烟——存档往返/商店/每日挑战/珍珠收支/时间宝箱")
	# L1 存档读写往返
	var zheng_ju_jin_hua: StringName = JinHuaKu.quan_bu()[0].bian_hao  # 真实进化 id（存档会过滤未知 id）
	CunDang.zhen_zhu_shu = 123
	CunDang.sheng_li_ci_shu = 2
	CunDang.yi_dian_liang_jin_hua.append(zheng_ju_jin_hua)
	CunDang.bao_cun()
	CunDang.zhen_zhu_shu = 0
	CunDang.sheng_li_ci_shu = 0
	CunDang.yi_dian_liang_jin_hua.clear()
	CunDang.zai_ru()
	_dui(CunDang.zhen_zhu_shu == 123 and CunDang.sheng_li_ci_shu == 2,
			"L1a：存档写读往返（珍珠/胜场）")
	_dui(CunDang.yi_dian_liang_jin_hua.has(zheng_ju_jin_hua),
			"L1b：图鉴点亮表随档往返")
	# L2 商店购买与封顶（先清残留等级：临时档内存可能带 Z 段真局/教学的写入）
	CunDang.shang_dian_deng_ji.clear()
	var jia: int = SHANG_DIAN_JIAO_BEN.jia_ge(&"xue_liang")
	var mai: bool = SHANG_DIAN_JIAO_BEN.gou_mai(&"xue_liang")
	_dui(mai and SHANG_DIAN_JIAO_BEN.dang_qian_deng_ji(&"xue_liang") == 1
			and CunDang.zhen_zhu_shu == 123 - jia,
			"L2a：商店购买——扣珍珠 %d 升 1 级" % jia)
	CunDang.shang_dian_deng_ji[&"xue_liang"] = 5
	_dui(SHANG_DIAN_JIAO_BEN.shi_fou_man_ji(&"xue_liang") and not SHANG_DIAN_JIAO_BEN.gou_mai(&"xue_liang"),
			"L2b：封顶 5 级后拒绝再买")
	CunDang.shang_dian_deng_ji.erase(&"xue_liang")
	# L3 每日挑战种子
	var zhong_a: int = MeiRiTiaoZhan.jin_ri_zhong_zi("2026-12-09")
	var zhong_a2: int = MeiRiTiaoZhan.jin_ri_zhong_zi("2026-12-09")
	var zhong_b: int = MeiRiTiaoZhan.jin_ri_zhong_zi("2026-12-10")
	_dui(zhong_a == zhong_a2 and zhong_a != zhong_b, "L3a：每日挑战种子——同日稳定、跨日变化")
	var zhui_a := MeiRiTiaoZhan.chou_ci_zhui(zhong_a)
	var zhui_a2 := MeiRiTiaoZhan.chou_ci_zhui(zhong_a)
	_dui(zhui_a == zhui_a2 and zhui_a.size() == MeiRiTiaoZhan.CHOU_CI_ZHUI_SHU,
			"L3b：词缀抽取确定性（同种子同 2 条）")
	# L4 珍珠收支
	var zz := get_node("/root/ZhenZhu")
	var qian: int = zz.du_shu()
	var ru_zhang_hao := [0]
	var shou_tiao := Callable(func(shu: int) -> void: ru_zhang_hao[0] += shu)
	zz.zhen_zhu_ru_zhang.connect(shou_tiao)
	zz.jia_shu(5)
	_dui(zz.du_shu() == qian + 5 and ru_zhang_hao[0] == 5, "L4a：珍珠入账 +5 并广播")
	zz.bi_diao(3)  # 必掉入口 = boss/事件固定奖励，直通 jia_shu（珍珠无局内支出：扣费只在商店 L2a）
	_dui(zz.du_shu() == qian + 8 and ru_zhang_hao[0] == 8,
			"L4b：必掉 bi_diao 净 +3 且广播")
	zz.zhen_zhu_ru_zhang.disconnect(shou_tiao)
	# L5 时间宝箱（沉船宝箱开箱链路）
	var wan_l: Yu = await _xin_yu(5.0)
	var sui := SUI_JI_JIAO_BEN.new()
	sui.wan_jia = wan_l
	sui.zhu_chang = self
	add_child(sui)
	await get_tree().process_frame
	sui._shua_bao_xiang()
	await get_tree().process_frame
	var xiang: Node2D = sui._bao_xiang
	_dui(xiang != null and is_instance_valid(xiang) and not xiang.yi_kai, "L5a：时间宝箱刷出")
	var ban_l: CanvasLayer = get_node("/root/RenWuBan")
	_dui(bool(ban_l.zai_chang.get(&"bao_xiang", false)), "L5b：宝箱在场 → 任务板放行开宝箱")
	var zhen_qian: int = zz.du_shu()
	xiang.qiang_zhi_dang = 0  # 固定经验档：不开 3 选 1 弹窗
	xiang.shou_dao_yao_ji(5.0, wan_l)
	xiang.shou_dao_yao_ji(5.0, wan_l)
	xiang.shou_dao_yao_ji(5.0, wan_l)
	_dui(xiang.yi_kai and not bool(ban_l.zai_chang.get(&"bao_xiang", false)),
			"L5c：咬 3 口开箱 → 撤回在场登记")
	_dui(zz.du_shu() == zhen_qian + 3, "L5d：开箱必掉 3 珍珠入账")
	sui.queue_free()
	await get_tree().process_frame
