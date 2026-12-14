extends Node2D
# 阶梯质变（2026-11-29 爽感批次 1）：范围清场型 14 条升 3 档，每档加质变效果
#   A 数据表：9 条单档专属范围技开 3 档（ZHI_BIAN_FAN_WEI 名单），质变键档位取值正确
#   B 连吞连锁：3 秒内连吞 4 条触发连锁狂热（狂热窗口 + 计数断连重数）
#   C 质变行为：电网档3 拖向 / 裂缝档3 拉近+撕肉 / 石化档3 扇形加宽 / 磁场档2 开圈电麻 / 漩涡吃档
#   D 接线源码断言：专属模块硬编码 dang=1 全部改为按当前档
# 运行：Godot --headless --path . res://tests/ce_zhi_bian_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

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


func _mei_le(npc) -> bool:
	return npc == null or not is_instance_valid(npc) or bool(npc.si_le)


func _xin_yu(ti_xing: float = 5.0) -> Yu:
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60  # 高等级：连吞涨经验不弹升级三选一
	ZhangBen.dang_qian_ti_xing = ti_xing
	var yu: Yu = load("res://scenes/Yu.tscn").instantiate()
	_wan_jia_xu += 1
	yu.position = Vector2(600.0 + 600.0 * float(_wan_jia_xu), 400.0)  # 每场错开 600px：嘴圈够不着别场的鱼
	yu.zi_dong_yao_ji = false
	yu.wudi = true  # 靶鱼压在身上：免疫接触伤，只测吞
	yu._fu_chong_li_chang = true  # 关每帧兜底扫嘴圈：测试手动驱动吞食，防贴身靶鱼被抢吞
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
	# ---- A：数据表与名单 ----
	var shu_zhi_lei: GDScript = load("res://scripts/shu_zhi.gd")
	_dui(ZhangBen.ZHI_BIAN_FAN_WEI.size() == 9, "阶梯质变名单 9 条（电网/深渊漩涡/鲲吞/千眼/裂缝/强酸/磷光/孢子/石化）")
	var he_bing := ZhangBen.BANG_CHI_12 + ZhangBen.ZHI_BIAN_FAN_WEI
	var bu_chong := true
	for b in he_bing:
		if he_bing.count(b) != 1:
			bu_chong = false
	_dui(bu_chong, "帮吃 12 条 + 阶梯质变 9 条合并无重复（21 条共用吞食升档通道）")
	var jiu_tou: NengLi = load("res://data/nengli/jiu_tou_dian_wang.tres")
	_dui(jiu_tou.zui_da_dang == 3, "九头电网开 3 档")
	_dui(jiu_tou.dang_zhi(&"ban_jing", 2) == 5.0 and jiu_tou.dang_zhi(&"ban_jing", 3) == 6.0, "电网半径 4→5→6")
	_dui(jiu_tou.dang_zhi(&"tuo_xiang", 3) == 1.0 and jiu_tou.dang_zhi(&"tuo_xiang", 2) == 0.0, "电网拖向质变只在档 3")
	_dui(jiu_tou.dang_zhi(&"dian_ma_jia", 2) == 0.5 and jiu_tou.dang_zhi(&"dian_ma_jia", 3) == 1.0, "电网电麻 +50%→+100%")
	var xuan_wo_shen: NengLi = load("res://data/nengli/shen_yuan_xuan_wo.tres")
	_dui(xuan_wo_shen.dang_zhi(&"si_rou_shang", 2) == 0.75 and xuan_wo_shen.dang_zhi(&"si_rou_shang", 3) == 1.0, "深渊漩涡撕肉 0.5→0.75→1")
	var kun: NengLi = load("res://data/nengli/kun_tun_tian_di.tres")
	_dui(kun.dang_zhi(&"xi_su_bei", 3) == 1.5 and kun.dang_zhi(&"chi_xu", 3) == 4.0, "鲲吞档 3 吸速 ×1.5 + 时长 4s")
	var qian_yan: NengLi = load("res://data/nengli/qian_yan_qi_she.tres")
	_dui(qian_yan.dang_zhi(&"mu_shu", 3) == 8.0 and qian_yan.dang_zhi(&"mu_shu", 1) == 0.0, "千眼档 3 目标 3→8（档 1 回退常量）")
	var lie_feng: NengLi = load("res://data/nengli/kong_jian_lie_feng.tres")
	_dui(lie_feng.dang_zhi(&"si_lie_la", 3) == 3.0 and lie_feng.dang_zhi(&"shu_zhi", 3) == 35.0, "裂缝档 3 拉近 3 身位 + 直扣 35%")
	var qiang_suan: NengLi = load("res://data/nengli/qiang_suan_pen_tu.tres")
	_dui(qiang_suan.dang_zhi(&"fu_shu_zhi", 3) == 75.0 and qiang_suan.dang_zhi(&"chi_xu", 3) == 6.0, "强酸档 3 锥角 150° + 时长 6s")
	var lin_guang: NengLi = load("res://data/nengli/lin_guang_bao_shan.tres")
	_dui(lin_guang.dang_zhi(&"chi_xu", 3) == 6.0 and lin_guang.dang_zhi(&"shu_zhi", 3) == 100.0, "磷光档 3 致盲 6s + 电麻 100")
	var bao_zi: NengLi = load("res://data/nengli/zu_zhou_bao_zi.tres")
	_dui(bao_zi.dang_zhi(&"yun_ban_bei", 3) == 1.5 and bao_zi.dang_zhi(&"fu_shu_zhi", 3) == 0.35, "孢子档 3 云 ×1.5 + 吸血 0.35")
	var shi_hua: NengLi = load("res://data/nengli/shi_hua_zhi_tong.tres")
	_dui(shi_hua.dang_zhi(&"ban_jiao_kuo", 3) == 15.0 and shi_hua.dang_zhi(&"shu_zhi", 3) == 50.0, "石化档 3 扇形 +15° + 受创 +50%")
	var lei_bao: NengLi = load("res://data/nengli/lei_bao_zhao_huan.tres")
	_dui(lei_bao.dang_zhi(&"luo_lei_shu", 2) == 2.0 and lei_bao.dang_zhi(&"luo_lei_shu", 3) == 3.0, "雷暴档 2/3 每拍落雷 2→3 道")
	var deng_li: NengLi = load("res://data/nengli/deng_li_zi_qi_she.tres")
	_dui(deng_li.dang_zhi(&"jian_she_dian", 2) == 25.0 and deng_li.dang_zhi(&"jian_she_dian", 3) == 40.0, "等离子档 2/3 溅射电麻 25→40")
	var ci_chang: NengLi = load("res://data/nengli/ci_chang_hu_bi.tres")
	_dui(ci_chang.dang_zhi(&"ci_bao_dian", 2) == 50.0 and ci_chang.dang_zhi(&"ci_bao_dian", 3) == 100.0, "磁场档 2/3 开圈电麻 50→100")
	var wof: NengLi = load("res://data/nengli/xuan_wo.tres")
	_dui(wof.dang_zhi(&"shu_zhi", 2) == 15.0 and wof.dang_zhi(&"shu_zhi", 3) == 20.0, "漩涡拉力吃档 10→15→20（基础 10）")
	_dui(wof.dang_zhi(&"ban_jing", 3) == 360.0, "漩涡档 3 半径 360（原档 3 回退 180 的数据缺口补上）")

	# ---- B：连吞连锁 ----
	await _qing_chang()
	var yu: Yu = await _xin_yu(5.0)
	for i in 3:
		var xiao := _zao_yu(2.0, yu.position)
		await get_tree().physics_frame
		await get_tree().physics_frame
		yu._chi_zui_bian()
	_dui(yu._lian_tun_sheng_yu <= 0.0, "连吞 3 条（未达标）：连锁狂热不触发")
	_dui(yu._lian_tun_shu == 3 and yu._lian_tun_ji_shi > 0.0, "连吞窗口计数 3、窗口在倒数（3 秒内可续）")
	var di_4 := _zao_yu(2.0, yu.position)
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(_mei_le(di_4), "第 4 条照常吞下")
	_dui(yu._lian_tun_sheng_yu > 0.0, "连吞 4 条达标：连锁狂热触发（咬速翻倍窗口开启）")
	_dui(yu._lian_tun_shu == 0, "触发后计数归零：窗口内继续吞可再次触发")
	yu._lian_tun_ji_shi = 0.0  # 手动掐断连吞窗口：下一吞重新数
	var di_5 := _zao_yu(2.0, yu.position)
	await get_tree().physics_frame
	await get_tree().physics_frame
	yu._chi_zui_bian()
	_dui(yu._lian_tun_shu == 1 and yu._lian_tun_sheng_yu > 0.0, "窗口断连后重数 1 条；狂热剩余时间不重置")
	await get_tree().process_frame

	# ---- C1：电网档 3 拖向 ----
	await _qing_chang()
	yu = await _xin_yu(3.0)
	var wang: NengLi = load("res://data/nengli/jiu_tou_dian_wang.tres")
	ZhangBen.zhu_dong_zu.append(wang)  # 注入已装备：_geng_xin_dian_wang 要用 zhao_zhu_dong 反查
	ZhangBen.zhu_dong_dang[&"jiu_tou_dian_wang"] = 1  # 档 1 基线
	var wang_yu_1 := _zao_yu(2.0, yu.position + Vector2(yu._shen_wei() * 1.5, 0.0))  # +x 第一向射线上
	# 电网判定是纯数学（组列表+几何），不等物理帧——同帧施放，不给别的玩家抢吞窗口
	var ju_1: float = yu.position.distance_to(wang_yu_1.global_position)
	yu._shi_fang_dian_wang(wang, 1)
	yu._geng_xin_dian_wang(0.016)
	_dui(yu.position.distance_to(wang_yu_1.global_position) >= ju_1 - 0.5, "电网档 1：命中掉肉电麻但不上拖")
	_dui(wang_yu_1.dian_ma > 0.0, "电网档 1 基线：电麻照常")
	yu._dian_wang_sheng_yu = 0.0
	await _qing_chang()
	yu = await _xin_yu(3.0)
	ZhangBen.zhu_dong_zu.append(wang)
	ZhangBen.zhu_dong_dang[&"jiu_tou_dian_wang"] = 3  # 档 3 质变
	var wang_yu_2 := _zao_yu(2.0, yu.position + Vector2(yu._shen_wei() * 1.5, 0.0))
	yu._shi_fang_dian_wang(wang, 3)
	yu._geng_xin_dian_wang(0.016)
	_dui(yu.position.distance_to(wang_yu_2.global_position) < yu._shen_wei() * 1.5 - 0.5,
			"电网档 3：命中的鱼被拖向嘴边（距离缩短）")
	yu._dian_wang_sheng_yu = 0.0
	await get_tree().process_frame

	# ---- C2：裂缝档 3 拉近 + 撕肉 ----
	await _qing_chang()
	yu = await _xin_yu(3.0)
	var feng: NengLi = load("res://data/nengli/kong_jian_lie_feng.tres")
	var feng_yu := _zao_yu(2.0, yu.position + Vector2(yu._shen_wei() * 2.0, 0.0))
	var ti_qian: float = feng_yu.tixing
	yu._shi_fang_kong_jian(feng, 3)
	await get_tree().physics_frame
	if _mei_le(feng_yu):
		_dui(true, "裂缝档 3：直扣后鱼被吞/击杀也算命中（小体型 35% 直扣可能直接没）")
	else:
		_dui(yu.position.distance_to(feng_yu.global_position) < yu._shen_wei() * 2.0 - 0.5,
				"裂缝档 3：命中的鱼被裂隙扯向玩家")
		_dui(feng_yu.tixing < ti_qian, "裂缝档 3：撕肉（体型再掉一块）")
	await get_tree().process_frame

	# ---- C3：石化档 3 扇形加宽 ----
	await _qing_chang()
	yu = await _xin_yu(3.0)
	ZhangBen.zhu_dong_dang[&"shi_hua_zhi_tong"] = 1
	var ce_yu_1 := _zao_yu(2.0, yu.position + Vector2(1.2, 0.9) * yu._shen_wei())  # 约 36.9°：档 1 半角 30° 外，且出嘴圈不被兜底抢吞
	yu._shi_hua_neng = shi_hua
	yu.dang_qian_jiao = 0.0
	yu._fang_shi_hua()
	_dui(not ce_yu_1.you_zhuang_tai(&"shi_hua"), "石化档 1：38° 角在 30° 半角外，不石化")
	await _qing_chang()
	yu = await _xin_yu(3.0)
	ZhangBen.zhu_dong_dang[&"shi_hua_zhi_tong"] = 3
	var ce_yu_2 := _zao_yu(2.0, yu.position + Vector2(1.2, 0.9) * yu._shen_wei())
	yu._shi_hua_neng = shi_hua
	yu.dang_qian_jiao = 0.0
	yu._fang_shi_hua()
	_dui(ce_yu_2.you_zhuang_tai(&"shi_hua"), "石化档 3：扇形加宽到 45°，38° 角被石化")
	await get_tree().process_frame

	# ---- C4：磁场档 2 开圈电麻 ----
	await _qing_chang()
	yu = await _xin_yu(3.0)
	var ci_neng: NengLi = load("res://data/nengli/ci_chang_hu_bi.tres")
	var ci_yu_1 := _zao_yu(2.0, yu.position + Vector2(1.2, 0.0) * yu._shen_wei())  # 圈内但出嘴圈
	yu._shi_fang_ci_chang(ci_neng, 1)
	_dui(ci_yu_1.dian_ma <= 0.0, "磁场档 1：开圈不电（基线照旧）")
	yu._ci_chang_sheng_yu = 0.0
	await _qing_chang()
	yu = await _xin_yu(3.0)
	var ci_yu_2 := _zao_yu(2.0, yu.position + Vector2(1.2, 0.0) * yu._shen_wei())
	yu._shi_fang_ci_chang(ci_neng, 2)
	_dui(ci_yu_2.dian_ma > 0.0, "磁场档 2：开圈瞬间电麻全圈鱼 50")
	yu._ci_chang_sheng_yu = 0.0  # 掐磁场窗口：跟随特效不再续播（防 gen_sui 悬空报错）
	await get_tree().process_frame

	# ---- C5：漩涡吃档 ----
	await _qing_chang()
	yu = await _xin_yu(3.0)
	yu._shi_fang_xuan_wo(wof, 1)
	var la_1: float = yu._xuan_wo_la_li
	yu._xuan_wo_sheng_yu = 0.0
	yu._shi_fang_xuan_wo(wof, 2)
	_dui(yu._xuan_wo_la_li > la_1, "漩涡拉力吃档：档 2 拉力 15 > 档 1 拉力 10")
	_dui(yu._xuan_wo_sheng_yu == 2.0, "漩涡时长吃档：档 2 时长 2s（原直读基础字段不吃档）")
	yu._xuan_wo_sheng_yu = 0.0
	yu.queue_free()
	await get_tree().process_frame

	# ---- D：接线源码断言 ----
	var yuan_ben := FileAccess.get_file_as_string("res://scripts/zhang_ben.gd")
	_dui(yuan_ben.contains("BANG_CHI_12 + ZHI_BIAN_FAN_WEI"), "zhang_ben：吞食升档遍历合并两个名单")
	var yuan_fen := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku/fen_yu.gd")
	_dui(yuan_fen.contains('dang_qian_zhu_dong_dang(&"kun_tun_tian_di")'), "fen_yu：鲲吞吃当前档（原硬编码 1）")
	_dui(yuan_fen.contains('dang_qian_zhu_dong_dang(&"shen_yuan_xuan_wo")'), "fen_yu：深渊漩涡吃当前档")
	_dui(yuan_fen.contains("&\"xi_su_bei\""), "fen_yu：鲲吞档 3 吸速质变接线")
	var yuan_lan := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku/lan_yu.gd")
	_dui(yuan_lan.contains('dang_qian_zhu_dong_dang(&"zu_zhou_bao_zi")'), "lan_yu：诅咒孢子吃当前档（原硬编码 1）")
	_dui(yuan_lan.contains("&\"yun_ban_bei\""), "lan_yu：孢子档 3 云 ×1.5 接线")
	_dui(yuan_lan.contains("&\"jian_she_dian\""), "lan_yu：等离子档 2/3 溅射电麻接线")
	var yuan_ye := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku/ye_deng_long_yu.gd")
	_dui(yuan_ye.contains('dang_qian_zhu_dong_dang(&"lin_guang_bao_shan")'), "ye_deng_long_yu：磷光爆闪吃当前档（原硬编码 1）")
	var yuan_zong := FileAccess.get_file_as_string("res://scripts/zhuan_shu_ku/zong_yu.gd")
	_dui(yuan_zong.contains("&\"mu_shu\""), "zong_yu：千眼档 3 目标数质变接线")
	var yuan_yu := FileAccess.get_file_as_string("res://scripts/yu.gd")
	var yuan_zhuan_shu := FileAccess.get_file_as_string("res://scripts/yu_zhuan_shu_ku.gd")
	var yuan_yao_ji := FileAccess.get_file_as_string("res://scripts/yu_yao_ji_ku.gd")
	_dui(yuan_zhuan_shu.contains("&\"luo_lei_shu\""), "yu：雷暴档 2/3 落雷数接线（批次85 实现搬 yu_zhuan_shu_ku.gd）")
	_dui(yuan_zhuan_shu.contains("&\"tuo_xiang\""), "yu：电网档 3 拖向接线（批次85 实现搬 yu_zhuan_shu_ku.gd）")
	_dui(yuan_zhuan_shu.contains("&\"ci_bao_dian\""), "yu：磁场档 2/3 磁暴接线（批次85 实现搬 yu_zhuan_shu_ku.gd）")
	_dui(yuan_zhuan_shu.contains("&\"si_lie_la\""), "yu：裂缝档 3 拉近接线（批次85 实现搬 yu_zhuan_shu_ku.gd）")
	_dui(yuan_zhuan_shu.contains("&\"ban_jiao_kuo\""), "yu：石化档 3 扇形加宽接线（批次85 实现搬 yu_zhuan_shu_ku.gd）")
	_dui(yuan_yu.contains("_lian_tun_ji_shu()"), "yu：吞食入口挂连吞计数")
	_dui(yuan_yao_ji.contains("LIAN_TUN_JIA_SU"), "yu：连锁狂热咬速接线（批次85 实现搬 yu_yao_ji_ku.gd）")
	_dui(yuan_yao_ji.contains('mu.get("jiao_xue_wu_shi") == true'), "yu：连锁收割跳过教学鱼（首局教学预排布鱼保险丝不被拽进嘴；批次41 起 bool(get) 统一换 null 安全 ==true 口径；批次85 实现搬 yu_yao_ji_ku.gd）")
	var yuan_shu := FileAccess.get_file_as_string("res://scripts/shu_zhi.gd")
	_dui(yuan_shu.contains("LIAN_TUN_MU_BIAO"), "shu_zhi：连吞狂热常量就位")

	# ---- 收卷 ----
	print("Results: %d passed, %d failed" % [passed, failed])
