extends Node2D
# 批次 37（2026-12-04）中档自然 boss 大王乌贼测试（场景模式，无 Main 依赖，调度器手动喂时间）
#   A 遭遇口径：Lv.15 解锁、2~3 分钟判定窗、25% 概率区间（2000 窗大数采样）
#   B 预警→生成时序：预警横幅 → 1.9 秒不生成 → 2.1 秒生成；屏外附近距离口径
#   C 互斥顺延：船战 / 鲸鲨追击 / 随机事件占用时判定不计时；事件侧也认乌贼战（双向）
#   D 乌贼本体：血池=上限×45、视觉体型=上限×2.2、感知定值、鱼种/图鉴登记齐全
#   E 三招：墨雾减速进入/游出解除；横扫预警→伤害+击退+扇外不中+NPC 也挨打；缠握节拍掉血+推杆挣脱+败退松手
#   F boss 口径：它咬 25%/口（鲸鲨 90% 回归）、碰撞 9%（鲸鲨 18% 回归）、败退线血池 25%、
#     玩家咬它 3% 通用、技能直伤减半、实战打到败退线即被击败
#   G 死亡奖励三件套：大经验≈3 级 + 免费三选一 + 首杀成就（只发一次）+ 5 分钟冷却防连刷
#   H 20 秒不见游走脱战：无奖励无冷却，回空闲重新判定
#   I 源码钉死：yu.gd 速度双钩、yu_npc 三覆写口、sui_ji 互斥、main 装配
# 运行：Godot --headless --path . res://tests/ce_wu_zei_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const TIAO_BEN := preload("res://scripts/wu_zei_zao_yu.gd")
const WU_ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const WU_ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const SUI_JI_JIAO_BEN := preload("res://scripts/sui_ji_shi_jian.gd")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const QI_YU := preload("res://data/yuzhong/qi_yu.tres")
const TU_JIAN_JIAO_BEN := preload("res://scripts/tu_jian.gd")


# 假主场景：调度器要读的互斥标志 + 横幅接住 + 免费三选一假弹窗
class JiaZhuChang extends Node2D:
	var ji_qi_chuan = null
	var _jing_sha = null
	var _da_wang_wu_zei = null
	var zui_hou_heng_fu := ""
	func _xian_shi_xiao_xi(wen: String) -> void:
		zui_hou_heng_fu = wen


class JiaDanChuang extends Node:
	var bei_diao_yong := false
	func mian_fei_san_xuan_yi() -> void:
		bei_diao_yong = true


var passed := 0
var failed := 0
var _wan: Yu = null
var _zhu: JiaZhuChang = null
var _dan: JiaDanChuang = null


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


func _xin_tiao_du() -> Node:
	# 新调度器：手动模式 + 定种子（可复现）+ 假主场景 + 假弹窗
	var t := TIAO_BEN.new()
	t.shou_dong_mo_shi = true
	t.rng.seed = 20261204
	t.wan_jia = _wan
	t.zhu_chang = _zhu
	add_child(t)
	return t


func _xin_wu_zei() -> Node2D:
	# 直造一只乌贼（不经过调度器）：关追咬只验三招本体，血池按 99 级上限 ×45
	var zei := YU_NPC_CHANGJING.instantiate()
	zei.set_script(WU_ZEI_JIAO_BEN)
	zei.yu_zhong = WU_ZEI_YU_ZHONG
	zei.wan_jia = _wan
	zei.ai_kai_qi = false  # 关 AI 追咬：三招只走手动施放，伤害断言不被咬击噪声污染
	zei.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(ZhangBen.ti_xing_shang_xian()), 15, 0)
	zei.global_position = Vector2(1200.0, 400.0)
	add_child(zei)
	return zei


func _suo_zhao(zei: Node2D) -> void:
	# 封死自动出招：三招全走手动
	zei._mo_zhi_cd = 999.0
	zei._heng_sao_cd = 999.0
	zei._chan_wo_cd = 999.0


func _pao() -> void:
	# —— 场地：玩家（高等级免升级弹窗）+ 假主场景 + 假弹窗 ——
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 99  # ≥15 解锁；上限 100 → 血池 4500 / 视觉体型 220
	ZhangBen.dang_qian_ti_xing = 100.0
	_wan = load("res://scenes/Yu.tscn").instantiate()
	_wan.position = Vector2(400.0, 400.0)
	_wan.zi_dong_yao_ji = false
	_wan.wudi = true  # 接触伤免疫；三招伤害组里再单独关掉做精确断言
	_wan._fu_chong_li_chang = true
	add_child(_wan)
	await get_tree().physics_frame
	_wan.scale = _wan._ti_xing_vector()
	# 批次 77：真档已购「开局护盾」2 级（开局无敌 6 秒，jin_ru_wudi 把 WudiDingshi 的
	# wait_time 一并改成 6.0）——E2b 受击再武装时无敌帧会从默认 1.0 秒变 6 秒，
	# 把 E3b 的 2 秒后节拍整拍挡掉。测试要默认受伤无敌帧口径，这里拨回 1.0 秒（不动真档）
	_wan.wudi_dingshi.wait_time = 1.0
	_zhu = JiaZhuChang.new()
	_zhu.name = "JiaZhuChang"
	add_child(_zhu)
	_dan = JiaDanChuang.new()
	_dan.name = "NengLiDanChuang"
	_zhu.add_child(_dan)

	# ================= A：遭遇口径 =================
	_dui(TIAO_BEN.JIE_SUO_DENG_JI == 15, "A1：解锁等级常量 = 15")
	_dui(TIAO_BEN.PAN_DING_MIN == 120.0 and TIAO_BEN.PAN_DING_MAX == 180.0,
			"A2：判定窗 = 2~3 分钟（120~180 秒）")
	_dui(TIAO_BEN.CHU_FA_GAI_LV == 0.25, "A3：单窗触发概率 = 25%")
	_dui(absf(TIAO_BEN.YU_JING_MIAO - 2.0) < 0.0001, "A4：生成前预警 = 2 秒")
	var t_a := _xin_tiao_du()
	# 等级不够：整窗作废，不进预警
	ZhangBen.deng_ji = 14
	t_a.shou_dong_zhao_huan = true
	t_a._ji_shi_miao = 9999.0
	t_a.tui_jin(0.01)
	_dui(t_a.zhuang_tai == t_a.ZhuangTai.KONG_XIAN, "A5：Lv.14 判定必命中也不进预警（未解锁）")
	ZhangBen.deng_ji = 99
	t_a._ji_shi_miao = 9999.0
	t_a.tui_jin(0.01)
	_dui(t_a.zhuang_tai == t_a.ZhuangTai.YU_JING, "A6：Lv.15 起判定可进预警（解锁生效）")
	t_a.zhuang_tai = t_a.ZhuangTai.KONG_XIAN
	t_a._yu_jing_sheng_yu = 0.0
	# 概率区间：2000 窗大数采样（定种子可复现），命中率落 22%~28%
	var t_p := _xin_tiao_du()
	t_p.shou_dong_zhao_huan = false
	var ming_zhong := 0
	for i in 2000:
		t_p._ji_shi_miao = 9999.0
		t_p.tui_jin(0.01)
		if t_p.zhuang_tai == t_p.ZhuangTai.YU_JING:
			ming_zhong += 1
			t_p.zhuang_tai = t_p.ZhuangTai.KONG_XIAN
			t_p._yu_jing_sheng_yu = 0.0
	var gai_lv := float(ming_zhong) / 2000.0
	_dui(gai_lv > 0.22 and gai_lv < 0.28,
			"A7：2000 窗采样命中率 %.1f%% 落在 22%%~28%% 区间" % (gai_lv * 100.0))

	# ================= B：预警→生成时序 =================
	var t_b := _xin_tiao_du()
	t_b.shou_dong_zhao_huan = true
	t_b._ji_shi_miao = 9999.0
	t_b.tui_jin(0.01)
	_dui(t_b.zhuang_tai == t_b.ZhuangTai.YU_JING and _zhu.zui_hou_heng_fu.contains("水声异动"),
			"B1：判定命中先出预警横幅「水声异动，Something 大……」")
	t_b.tui_jin(1.9)
	_dui(t_b.wu_zei == null and t_b.zhuang_tai == t_b.ZhuangTai.YU_JING,
			"B2：预警 1.9 秒还没到点不生成")
	t_b.tui_jin(0.2)
	_dui(t_b.zhuang_tai == t_b.ZhuangTai.JIN_XING and t_b.wu_zei != null \
			and is_instance_valid(t_b.wu_zei) and not bool(t_b.wu_zei.get("si_le")),
			"B3：预警满 2 秒生成乌贼并进战斗态 + 横幅「大王乌贼现身！」")
	_dui(_zhu.zui_hou_heng_fu.contains("大王乌贼现身"), "B4：生成横幅文案正确")
	if t_b.wu_zei != null:
		var ju_li: float = t_b.wu_zei.global_position.distance_to(_wan.global_position)
		var ping_kuan: float = get_viewport().get_visible_rect().size.x
		_dui(ju_li > ping_kuan * 0.5 and ju_li <= ping_kuan * 1.0,
				"B5：生成点在屏外附近（> 半屏且 ≤ 1 屏，实测 %.0f px / 屏宽 %.0f）" % [ju_li, ping_kuan])
		# 留到 D 组验数值；清场：手动收口防它追咬搅局
		t_b.wu_zei.ai_kai_qi = false
		t_b.wu_zei.queue_free()
		t_b.wu_zei = null
		t_b.zhuang_tai = t_b.ZhuangTai.KONG_XIAN
		_zhu._da_wang_wu_zei = null
	_dui(_zhu._da_wang_wu_zei == null, "B6：乌贼清场后互斥标志同步清掉")

	# ================= C：互斥顺延 =================
	var t_c := _xin_tiao_du()
	t_c.shou_dong_zhao_huan = true
	# C1 船战占用
	var jia_chuan := Node.new()  # 无 si_le 字段 = 存活口径
	_zhu.ji_qi_chuan = jia_chuan
	t_c._ji_shi_miao = 9999.0
	t_c.tui_jin(0.01)
	_dui(t_c.zhuang_tai == t_c.ZhuangTai.KONG_XIAN, "C1：船战进行中判定整段顺延（不进预警）")
	jia_chuan.free()  # 假船不进树：手动 free 防退出泄漏
	_zhu.ji_qi_chuan = null
	t_c.tui_jin(0.01)
	_dui(t_c.zhuang_tai == t_c.ZhuangTai.YU_JING, "C1b：船战一结束立即放行进预警")
	# C2 预警期间被鲸鲨插队：生成顺延
	var jia_sha := YU_NPC_CHANGJING.instantiate()
	jia_sha.zhuang_tai = YuNpc.ZhuangTai.ZHUI_ZHU  # 鲸鲨追击 = boss 战进行中
	_zhu._jing_sha = jia_sha
	t_c.tui_jin(3.0)
	_dui(t_c.zhuang_tai == t_c.ZhuangTai.YU_JING and t_c.wu_zei == null,
			"C2：预警期间鲸鲨战插队 → 保留预警态顺延不生成")
	_zhu._jing_sha = null
	jia_sha.free()
	t_c.tui_jin(2.1)
	_dui(t_c.zhuang_tai == t_c.ZhuangTai.JIN_XING and t_c.wu_zei != null,
			"C2b：占用一结束预警到点立即生成")
	# C3 随机事件占用
	var jia_sui_ji := SUI_JI_JIAO_BEN.new()
	jia_sui_ji.zhuang_tai = 1  # SuiJiShiJian.ZhuangTai.JIN_XING
	t_c.sui_ji_guan = jia_sui_ji
	t_c.wu_zei.queue_free()
	t_c.wu_zei = null
	t_c.zhuang_tai = t_c.ZhuangTai.KONG_XIAN
	_zhu._da_wang_wu_zei = null
	t_c._ji_shi_miao = 9999.0
	t_c.tui_jin(0.01)
	_dui(t_c.zhuang_tai == t_c.ZhuangTai.KONG_XIAN, "C3：随机事件进行中判定整段顺延")
	t_c.sui_ji_guan = null
	# C4 双向：乌贼战进行中，随机事件调度器也要让路
	jia_sui_ji.zhu_chang = _zhu
	jia_sui_ji.zhuang_tai = 0  # KONG_XIAN：非战斗基线
	var jia_zei := Node.new()  # 任意存活节点 = 乌贼战进行中
	_zhu._da_wang_wu_zei = jia_zei
	_dui(jia_sui_ji.zai_zhan_dou_zhong() == true, "C4：乌贼战进行中随机事件调度器认账（互斥双向）")
	jia_zei.free()  # 假对象不进树：手动 free 防退出泄漏
	_zhu._da_wang_wu_zei = null
	_dui(jia_sui_ji.zai_zhan_dou_zhong() == false, "C4b：乌贼战结束事件调度器放行")
	jia_sui_ji.free()

	# ================= D：乌贼本体数值 =================
	var zei_d := _xin_wu_zei()
	await get_tree().physics_frame
	var shang_xian := ZhangBen.ti_xing_shang_xian()
	_dui(is_equal_approx(float(zei_d.tixing), shang_xian * 45.0),
			"D1：出场血池 = 玩家上限 ×45（实测 %.0f / %.0f）" % [zei_d.tixing, shang_xian * 45.0])
	_dui(is_equal_approx(zei_d.shi_jue_ti_xing, shang_xian * 2.2),
			"D2：视觉体型 = 玩家上限 ×2.2（实测 %.0f）" % zei_d.shi_jue_ti_xing)
	_dui(is_equal_approx(zei_d.scale.x, ZhangBen.ti_xing_dao_chi_du(zei_d.shi_jue_ti_xing) * zei_d.xing_xiang_bi),
			"D3：缩放走视觉体型（血池不进缩放公式，否则撑成天幕）")
	_dui(is_equal_approx(zei_d.gan_zhi, 850.0), "D4：感知半径定值 850（血池口径下 tixing×90 会爆表）")
	_dui(zei_d.shi_boss == true and zei_d.yu_zhong.bian_hao == &"da_wang_wu_zei",
			"D5：鱼种挂对（shi_boss + 大王乌贼编号）")
	var tu_ka_ok := false
	for ka in TU_JIAN_JIAO_BEN.YU_KA:
		if ka["id"] == &"da_wang_wu_zei":
			tu_ka_ok = load(ka["path"]) != null
	_dui(tu_ka_ok, "D6：图鉴新条目登记且鱼种资源可加载")
	_dui(WU_ZEI_YU_ZHONG.ming_zi == "大王乌贼" and bool(WU_ZEI_YU_ZHONG.shi_boss),
			"D7：鱼种名与首领标记正确（图鉴显示口径）")

	# ================= E：三招 =================
	# E1 墨汁喷吐：雾中减速 30%、游出解除
	_suo_zhao(zei_d)
	zei_d._fang_mo_zhi()
	_dui(zei_d._mo_wu != null and is_instance_valid(zei_d._mo_wu), "E1a：墨雾实体生成")
	if zei_d._mo_wu != null:
		zei_d._mo_wu.global_position = _wan.global_position
		await get_tree().process_frame
		await get_tree().process_frame
		_dui(is_equal_approx(_wan.mo_wu_jian_su_bei, WU_ZEI_JIAO_BEN.MO_WU_JIAN_SU) \
				and WU_ZEI_JIAO_BEN.MO_WU_JIAN_SU == 0.7,
				"E1b：玩家在雾里速度倍率 = 0.7（30% 减速）")
		_wan.global_position += Vector2(5000.0, 0.0)  # 游出墨雾
		await get_tree().process_frame
		await get_tree().process_frame
		_dui(is_equal_approx(_wan.mo_wu_jian_su_bei, 1.0),
				"E1c：游出墨雾减速解除（倍率还原 1.0）")
	_wan.global_position = Vector2(400.0, 400.0)

	# E2 触手横扫：预警 0.7 秒 → 扇形伤害 + 击退；扇外不中；NPC 同样挨打
	_wan.wudi = false  # 三招伤害组：关无敌做精确断言
	var heng_sao_ju: float = zei_d.ti_chang() * WU_ZEI_JIAO_BEN.HENG_SAO_CHANG_BEI
	_wan.global_position = zei_d.global_position + Vector2(heng_sao_ju * 0.5, 0.0)
	var xue_qian: float = _wan.tixing
	var xiao_yu := YU_NPC_CHANGJING.instantiate()
	xiao_yu.yu_zhong = QI_YU
	xiao_yu.ai_kai_qi = false
	xiao_yu.zai_ru_ti_xing(5000.0, 10, 0)  # 给足血池：等待期内不被接触伤打死（E2c 要活口验 3% 口径）
	xiao_yu.global_position = zei_d.global_position + Vector2(heng_sao_ju * 0.4, 0.0)
	add_child(xiao_yu)
	await get_tree().physics_frame
	var xiao_xue_qian: float = xiao_yu.tixing
	zei_d._heng_sao_cd = 0.0
	zei_d._fang_heng_sao()
	var you_jing: Node = null
	for c in zei_d.get_children():
		if "sheng_yu" in c and "ban_jiao" in c:
			you_jing = c
	_dui(you_jing != null and float(you_jing.get("sheng_yu")) > 0.6,
			"E2a：横扫先出预警圈（0.7 秒渐亮）")
	await get_tree().create_timer(0.75).timeout
	var diao: float = xue_qian - _wan.tixing
	var qi_wang: float = WU_ZEI_JIAO_BEN.wu_zei_yao_shang_hai(xue_qian, 2.0, float(zei_d.tixing)) \
			* WU_ZEI_JIAO_BEN.HENG_SAO_SHANG_BEI
	_dui(diao > qi_wang * 0.6 and diao < qi_wang * 1.4 and _wan._tui_kai_sheng_yu > 0.0,
			"E2b：扇内玩家吃中伤害（≈12%%，实测 %.1f）+ 被击退" % diao)
	_dui(float(xiao_yu.tixing) < xiao_xue_qian, "E2c：扇内 NPC 也按 3% 口径挨打（整吞小鱼链路不受影响）")
	_dui(you_jing == null or not is_instance_valid(you_jing), "E2d：预警圈到点即回收")
	# E2e 扇外不中：先施放锁定扇向，再把玩家挪到侧面（预警到点打的是施放瞬间锁定的方向）
	zei_d._heng_sao_cd = 0.0
	zei_d._fang_heng_sao()
	_wan.global_position = zei_d.global_position \
			+ Vector2(heng_sao_ju * 0.5, 0.0).rotated(PI * 0.5)  # 施放后再挪到扇形侧面（±60° 之外）
	xue_qian = _wan.tixing
	await get_tree().create_timer(0.75).timeout
	_dui(is_equal_approx(_wan.tixing, xue_qian) and _wan._tui_kai_sheng_yu <= 0.0,
			"E2e：扇外玩家不掉血不被击退")

	# E3 触手缠握：抓握 2.5 秒节拍掉血 + 推杆/猛摆挣脱 + 败退松手
	_wan.global_position = Vector2(600.0, 400.0)
	zei_d._chan_wo_cd = 0.0
	zei_d._fang_chan_wo()
	_dui(_wan.chan_wo_sheng_yu > 2.3 and zei_d._chan_wo_sheng_yu > 0.0,
			"E3a：缠握命中，玩家进抓握窗口（2.5 秒）")
	xue_qian = _wan.tixing
	await get_tree().create_timer(0.6).timeout
	_dui(_wan.tixing <= xue_qian - 4.0,
			"E3b：缠握节拍掉血（0.5 秒一拍 ≈8%，0.6 秒内已吃至少一拍）")
	# 挣脱：方向猛摆（按键频率的简化实现）——帧间左右互切，每切一次 +0.25
	var zheng_tuo_qian: float = zei_d._bai_tuo_li
	for i in 16:
		_wan.fang_xiang = Vector2.RIGHT if i % 2 == 0 else Vector2.LEFT
		await get_tree().process_frame
		if _wan.chan_wo_sheng_yu <= 0.0:
			break
	_dui(zei_d._bai_tuo_li > zheng_tuo_qian and _wan.chan_wo_sheng_yu <= 0.0 \
			and zei_d._chan_wo_sheng_yu <= 0.0,
			"E3c：玩家猛摆方向提前挣脱（双侧窗口同时关闭，抓不满 2.5 秒）")
	# 败退松手：抓握中乌贼被打败 → 玩家窗口立刻清零（不泄漏）
	zei_d._fang_chan_wo()
	var hai_gua_zhe: bool = _wan.chan_wo_sheng_yu > 0.0
	zei_d._bei_ji_bai()
	_dui(hai_gua_zhe and _wan.chan_wo_sheng_yu <= 0.0 and bool(zei_d.get("si_le")),
			"E3d：乌贼败退立刻松手（缠握不泄漏到玩家身上）")
	_wan.wudi = true  # 恢复无敌：后续组不再吃伤害
	xiao_yu.queue_free()

	# ================= F：boss 口径 =================
	var zei_f := _xin_wu_zei()
	await get_tree().physics_frame
	var kou: float = zei_f._boos_kou_shang(100.0)
	_dui(absf(kou - 25.02) < 0.2, "F1：乌贼咬玩家 ≈25%%/口（100 上限实测 %.2f）" % kou)
	_dui(absf(YuNpc.boos_yao_shang_hai(100.0, 2.0) - 90.0) < 0.001,
			"F2：鲸鲨 90%%/口 口径回归不受影响")
	_dui(is_equal_approx(zei_f.peng_zhuang_shang_bei(), 1.5),
			"F3：乌贼碰撞伤中档倍率 1.5（3%×嘴2.0×1.5 = 9%/蹭）")
	var pu_tong := YU_NPC_CHANGJING.instantiate()
	pu_tong.yu_zhong = QI_YU
	_dui(is_equal_approx(pu_tong.peng_zhuang_shang_bei(), 3.0),
			"F4：普通/鲸鲨碰撞口径回归（×3 = 18%/蹭）")
	_dui(is_equal_approx(zei_f._boos_bai_ti_xian(), shang_xian * 45.0 * 0.25),
			"F5：乌贼败退线 = 出场血池 25%%（实测 %.0f）" % zei_f._boos_bai_ti_xian())
	_dui(is_equal_approx(pu_tong._boos_bai_ti_xian(), ZhangBen.BOOS_BAI_TI_XING),
			"F6：基类败退线回归（绝对体型 2.0 口径）")
	pu_tong.free()  # 只借字段不进树：手动 free 防退出泄漏
	_dui(is_equal_approx(ZhanDou.yao_ji_shang_hai(100.0, float(zei_f.tixing), 2.0),
			float(zei_f.tixing) * 0.06),
			"F7：玩家咬它 = 它当前体型 3%（通用 boss 口径，不覆写）")
	var jia_zhi: float = ZhangBen.ti_xing_shang_xian() * _wan.SHANG_HAI_TI_XING_JIA
	var zhi_qian: float = zei_f.tixing
	_wan.zhan_dou_bai_fen_shang(zei_f, 10.0)
	var zhi_diao: float = zhi_qian - zei_f.tixing
	_dui(is_equal_approx(zhi_diao, float(zhi_qian) * 0.10 * 0.5 + jia_zhi * 0.5),
			"F8：技能直伤对乌贼减半（批次 25 口径自动生效）")
	zei_f.shou_dao_yao_ji(99999.0)
	_dui(bool(zei_f.get("si_le")), "F9：打到血池 25% 以下即判败退（被打服，不是被吞）")

	# ================= G：死亡奖励三件套 + 冷却 =================
	var cun := get_node_or_null("/root/CunDang")
	var cun_cheng_jiu: int = cun.cheng_jiu_zhi
	var cun_lei_ji: int = cun.lei_ji_cheng_jiu_zhi
	var cun_yi_sha: bool = cun.yi_sha_wu_zei
	var cun_lu_jing: String = cun.lu_jing
	cun.lu_jing = "user://ce_wu_zei_linshi_cundang.json"  # 测试写档改走临时文件
	cun.yi_sha_wu_zei = false  # 批次 77：真档可能已录首杀（入账口 ji_wu_zei_shou_sha 即写盘），本段钉「首次击杀」路径，段内压 false、下方按捕获值还原
	var t_g := _xin_tiao_du()
	t_g.shou_dong_zhao_huan = true
	t_g._ji_shi_miao = 9999.0
	t_g.tui_jin(0.01)
	t_g.tui_jin(2.1)
	ZhangBen.jing_yan = 0  # 清本级余量：大经验按「连升 1 级 + 本级 2 倍满额」精确对账（账本一次只升一级）
	var deng_qian := ZhangBen.deng_ji
	var yuzhi_qian := ZhangBen.dangqian_yuzhi()
	t_g.wu_zei.shou_dao_yao_ji(99999.0)  # 同步击杀：信号即发即收，不吃额外帧
	await get_tree().process_frame
	_dui(ZhangBen.deng_ji == deng_qian + 1 and ZhangBen.jing_yan == 2 * yuzhi_qian,
			"G1：败退发大经验 ≈3 级（3 倍阈值经验：连升 1 级 + 本级 2 倍满额）")
	_dui(_dan.bei_diao_yong, "G2：掉落一次免费 3 选 1（批次 36 免费口被调）")
	_dui(cun.yi_sha_wu_zei == true and cun.cheng_jiu_zhi == cun_cheng_jiu + 15 \
			and cun.lei_ji_cheng_jiu_zhi == cun_lei_ji + 15,
			"G3：首次击杀成就 +15（余额/累计同步 + 跨局记档）")
	_dui(_zhu.zui_hou_heng_fu.contains("击退") and _zhu.zui_hou_heng_fu.contains("首杀"),
			"G4：击退横幅带首杀标记")
	_dui(is_equal_approx(t_g._leng_que_sheng_yu, 300.0), "G5：死后 5 分钟冷却（防连刷）")
	_dui(bool(cun.ji_wu_zei_shou_sha()) == false, "G6：重复击杀不再发首杀成就")
	# 冷却内不判定
	t_g.shou_dong_zhao_huan = true
	t_g._ji_shi_miao = 9999.0
	t_g.tui_jin(120.0)
	_dui(t_g.zhuang_tai == t_g.ZhuangTai.KONG_XIAN and t_g.wu_zei == null,
			"G7：冷却期内不判定不生成")
	t_g.tui_jin(180.1)  # 冷却走完
	t_g._ji_shi_miao = 9999.0
	t_g.tui_jin(0.01)
	_dui(t_g.zhuang_tai == t_g.ZhuangTai.YU_JING, "G8：冷却结束恢复判定（可再遇）")
	t_g.zhuang_tai = t_g.ZhuangTai.KONG_XIAN
	t_g._yu_jing_sheng_yu = 0.0
	# 恢复玩家真实存档口径
	cun.yi_sha_wu_zei = cun_yi_sha
	cun.cheng_jiu_zhi = cun_cheng_jiu
	cun.lei_ji_cheng_jiu_zhi = cun_lei_ji
	cun.lu_jing = cun_lu_jing

	# ================= H：20 秒不见游走脱战 =================
	var t_h := _xin_tiao_du()
	t_h.shou_dong_zhao_huan = true
	t_h._ji_shi_miao = 9999.0
	t_h.tui_jin(0.01)
	t_h.tui_jin(2.1)
	_dui(TIAO_BEN == TIAO_BEN and WU_ZEI_JIAO_BEN.BU_JIAN_YOU_ZOU_MIAO == 20.0 \
			and WU_ZEI_JIAO_BEN.BU_JIAN_PING_BEI == 1.2,
			"H1：不消失豁免口径——boss 屏外不回收，但 1.2 屏 20 秒游走")
	var zei_h: Node2D = t_h.wu_zei
	zei_h.ai_kai_qi = false  # 关追咬：游走判定不被追击位移干扰
	zei_h._bu_jian_ji_shi = 19.5  # 快到点：0.5 秒内跨过 20 秒线
	zei_h.global_position = _wan.global_position \
			+ Vector2(get_viewport().get_visible_rect().size.x * 1.3, 0.0)  # 1.3 屏外
	await get_tree().create_timer(0.8).timeout
	_dui(t_h.zhuang_tai == t_h.ZhuangTai.KONG_XIAN, "H2：20 秒不见 → 乌贼游走脱战（调度器回空闲）")
	_dui(t_h._leng_que_sheng_yu <= 0.0, "H3：游走脱战无冷却（下次判定再遇，无奖励）")
	_dui(_zhu.zui_hou_heng_fu.contains("游向了深海"), "H4：游走横幅文案正确")
	_dui(_zhu._da_wang_wu_zei == null, "H5：游走后互斥标志清掉")
	if zei_h != null and is_instance_valid(zei_h):
		zei_h.queue_free()

	# ================= I：源码钉死 =================
	var src_yu := FileAccess.get_file_as_string("res://scripts/yu.gd")
	var src_npc := FileAccess.get_file_as_string("res://scripts/yu_npc.gd")
	var src_sui := FileAccess.get_file_as_string("res://scripts/sui_ji_shi_jian.gd")
	var src_main := FileAccess.get_file_as_string("res://scripts/main.gd")
	_dui(src_yu.contains("mu_biao_su_du *= mo_wu_jian_su_bei") \
			and src_yu.contains("mu_biao_su_du *= CHAN_WO_JIAN_SU_BEI"),
			"I1：yu.gd 速度管线挂上墨雾减速与缠握压制双钩")
	_dui(src_yu.contains("yu_npc.peng_zhuang_shang_bei()"),
			"I2：yu.gd 碰撞伤倍率走实例出口（乌贼覆写中档）")
	_dui(src_npc.contains("shang_hai = _boos_kou_shang(shou_ti)") \
			and src_npc.contains("func _boos_kou_shang") \
			and src_npc.contains("func _boos_bai_ti_xian") \
			and src_npc.contains("func peng_zhuang_shang_bei"),
			"I3：yu_npc.gd 三个覆写口在位（咬伤/败退线/碰撞）")
	_dui(src_npc.contains("tixing <= _boos_bai_ti_xian()") \
			and not src_npc.contains("tixing <= ZhangBen.BOOS_BAI_TI_XING"),
			"I4：两处败退判定全部改走覆写口")
	_dui(src_sui.contains("_da_wang_wu_zei"), "I5：随机事件调度器互斥认乌贼战")
	_dui(src_main.contains("wu_zei_zao_yu.gd") and src_main.contains("_da_wang_wu_zei"),
			"I6：main.gd 装配乌贼调度器并持互斥标志")
	_dui(src_npc.contains("boos_yao_shang_hai(shou_ti, zui_ba, tixing)"),
			"I7：基类 _boos_kou_shang 默认值仍是鲸鲨 ×15 口径")

	# ---------- J 批次 57：大王乌贼专属立绘（不再借旗鱼图） ----------
	var li_hui: Texture2D = WU_ZEI_YU_ZHONG.tie_tu
	_dui(li_hui != null and li_hui.resource_path.contains("da_wang_wu_zei.png"),
			"J1：图鉴卡 tie_tu 指向专属立绘（assets/sucai/shenhai_yu/da_wang_wu_zei.png）")
	var dong_wen: String = str(WU_ZEI_YU_ZHONG.dong_hua.resource_path)
	# 批次 71：大王乌贼升玩家自产 8 帧序列帧（批次 57 专属立绘 1zhen → 8zhen），不借旗鱼口径不变
	_dui(dong_wen.contains("da_wang_wu_zei_8zhen") and not dong_wen.contains("qi_yu"),
			"J2：战场游动画换成专属立绘帧（不再借 qi_yu_6zhen）")
	var gong_wen: String = str(WU_ZEI_YU_ZHONG.gong_ji_dong_hua.resource_path)
	_dui(gong_wen.contains("da_wang_wu_zei_8zhen") and not gong_wen.contains("qi_yu"),
			"J3：攻击动画同步换专属立绘帧（不再借 qi_yu_gong_4zhen）")
	_dui(WU_ZEI_YU_ZHONG.dong_hua.get_frame_count(&"you") >= 4
			and WU_ZEI_YU_ZHONG.gong_ji_dong_hua.has_animation(&"gong"),
			"J4：立绘帧动画满足体型归一契约（you ≥4 帧 / gong 动画在位）")
	_dui(ResourceLoader.exists("res://assets/sucai/shenhai_yu/da_wang_wu_zei.png"),
			"J5：1024px 专属立绘 png 已导入")
