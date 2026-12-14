extends Node2D
# 批次 68（2026-12-07）玩家实测反馈修复包测试（场景模式，数值断言锚定区间不锚死精确值）
#   A 击杀者记录：带来源死 → ZhangBen.si_yu_shui 定格凶手显示名（鱼种 ming_zi，boss 走鱼种 tres 名）；
#     「最后伤害来源」逐口覆盖（直扣清空 / 鱼咬接管）；无来源死回退空串；重开局（chong_zhi）清空；
#     结算页实战：JieSuan 场景 _ready 渲染「被【凶手】吞掉了」/「没记录到击杀者」双分支
#   B 边界放宽：WAI_HAI_HUO_DONG_BAN_JING = 20000——上游 15000（旧边界 3 倍）不被夹回；
#     下游越界 21000 夹回 20000 活动矩形（体高内边距）；探索相机 limit 解除源码钉死
#   C 视野体型口径：开局体型 1.0 → 1.0×；顶格体型 100 → 2.5×（用户口径 ×1.5）；
#     顶格以上 → 3.0 封顶；Lv.27 口径（体型 28）落中段区间
#   D 开局发育保护：kai_ju_shang_xian_ya_zhi 纯函数区间 + fresh 账本抽鱼 1000 次全 1 档、
#     60s 放开后 2 档回归（狮子鱼可进池）
#   E 源码钉死：zhang_ben 双参 shou_shang / si_yu_shui 定格链 / yu.gd 带来源传参 / jie_suan 文案分支 /
#     yu_npc 霸体 ×1.0 + 狂暴文案 / main.gd 体型口径常量 / yu_qun 开局保护接线
#   批次 70 补钉：A2b 击杀者记录链不中断（ji_lu_sha_shou 后 sha_shou_ming + ti_xing>0，
#     旧 427 行双参 get 会 SCRIPT ERROR 断链且不改退出码）+ E9 单参 get 源码钉死
# 运行：Godot --headless --path . res://tests/ce_pi_ci68_chang_jing.tscn --quit-after 1200
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const YU_CHANGJING := preload("res://scenes/Yu.tscn")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const JIE_SUAN_CHANGJING := preload("res://scenes/JieSuan.tscn")
const LAN_YU := preload("res://data/yuzhong/lan_yu.tres")
const CHENG_YU := preload("res://data/yuzhong/cheng_yu.tres")
const WU_ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const YU_QUN_JIAO_BEN := preload("res://scripts/yu_qun.gd")

var passed := 0
var failed := 0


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


func _jia_yu_qun() -> YuQun:
	# 夹具：YuQun 脚本 .new()（@onready 需要 Dingshi 子节点，先挂上再抽鱼）
	var qun: YuQun = YU_QUN_JIAO_BEN.new()
	var ds := Timer.new()
	ds.name = "Dingshi"
	qun.add_child(ds)
	return qun


func _pao() -> void:
	# ================= A：击杀者记录（死亡定格最后伤害来源） =================
	ZhangBen.chong_zhi()
	var kuang: YuNpc = YU_NPC_CHANGJING.instantiate()  # 不入树：只要 yu_zhong 引用有效
	kuang.yu_zhong = LAN_YU
	var zb: Node = load("res://scripts/zhang_ben.gd").new()
	zb.shou_shang(999.0, kuang)  # 带来源致死（初始体型 1.0，一口毙命）
	_dui(zb.si_yu_shui == "钻光鱼", "A1：带来源死 → si_yu_shui 定格凶手鱼种名（钻光鱼）")

	var zb2: Node = load("res://scripts/zhang_ben.gd").new()
	var boss: YuNpc = YU_NPC_CHANGJING.instantiate()
	boss.yu_zhong = WU_ZEI_YU_ZHONG  # boss 鱼种 tres 自带显示名
	zb2.shou_shang(999.0, boss)
	_dui(zb2.si_yu_shui == "大王乌贼", "A2：boss 致死 → 凶手名走 boss 鱼种 tres 的 ming_zi（大王乌贼）")

	# 批次 70 回归钉：boss 咬玩家的完整记录链——427 行旧代码 sha_shou.get("man_yang_pin", false)
	# 双参 get 触发 SCRIPT ERROR 并从那中断，ben_ju_sha_shou_ti_xing / 反杀口永远停在 0
	# （SCRIPT ERROR 不改退出码，A 组原断言逮不住）；修后必须全链路走完 → 体型 > 0
	zb2.ji_lu_sha_shou(boss, 2.0)
	_dui(zb2.ben_ju_sha_shou_ming == "大王乌贼" and zb2.ben_ju_sha_shou_ti_xing > 0.0,
			"A2b：ji_lu_sha_shou 不中断——击杀者名定格 + 击杀者体型>0（批次 70 防双参 get 回归）")

	var zb3: Node = load("res://scripts/zhang_ben.gd").new()
	zb3.shou_shang(0.5, kuang)  # 鱼咬（非致命，记来源）
	zb3.shou_shang(999.0)       # 污染/鱼潮等无来源直扣致死：凶手让位深海
	_dui(zb3.si_yu_shui == "", "A3：最后伤害来源逐口覆盖——无来源直扣致死 → 空串回退")

	var zb4: Node = load("res://scripts/zhang_ben.gd").new()
	zb4.shou_shang(0.5)         # 先无来源直扣
	zb4.shou_shang(999.0, kuang)  # 鱼咬接管并致死
	_dui(zb4.si_yu_shui == "钻光鱼", "A4：鱼咬接管最后来源 → 凶手照记（钻光鱼）")

	var zb5: Node = load("res://scripts/zhang_ben.gd").new()
	var wu_ming: YuNpc = YU_NPC_CHANGJING.instantiate()  # 无名鱼种：兜底「深海」
	zb5.shou_shang(999.0, wu_ming)
	_dui(zb5.si_yu_shui == "深海", "A5：来源拿不到显示名 → 兜底「深海」（不空手）")

	zb.chong_zhi()
	_dui(zb.si_yu_shui == "" and zb._zhi_ming_lai_yuan == null,
			"A6：重开局（chong_zhi）清空凶手与来源引用（重生/再来一次不残留）")

	# 结算页实战：有凶手 → 「被【凶手】吞掉了」；无凶手 → 「没记录到击杀者」
	var yuan_jie_ju: int = ZhangBen.jie_ju
	ZhangBen.chong_zhi()
	ZhangBen.jie_ju = ZhangBen.JieJu.SI_WANG
	ZhangBen.si_yu_shui = "钻光鱼"
	var js1: Node = JIE_SUAN_CHANGJING.instantiate()
	add_child(js1)
	await get_tree().process_frame
	_dui(str(js1.get_node("ChaYiDian").text).contains("被【钻光鱼】吞掉了——下一局再咬回来"),
			"A7：结算页有凶手 → 「② 差一点 / 被【钻光鱼】吞掉了——下一局再咬回来」")
	js1.queue_free()
	await get_tree().process_frame
	ZhangBen.chong_zhi()
	ZhangBen.jie_ju = ZhangBen.JieJu.SI_WANG  # 无凶手（si_yu_shui 空串）
	var js2: Node = JIE_SUAN_CHANGJING.instantiate()
	add_child(js2)
	await get_tree().process_frame
	_dui(str(js2.get_node("ChaYiDian").text).contains("没记录到击杀者——下一局再咬回来"),
			"A8：无来源死（毒/污染等）→ 保留「没记录到击杀者」回退文案")
	js2.queue_free()
	await get_tree().process_frame
	ZhangBen.jie_ju = yuan_jie_ju
	ZhangBen.chong_zhi()
	# 夹具清理：三个不入树的 YuNpc 与五个裸账本 Node 若不释放，退出时 RID/资源泄漏打 ERROR 行会被门禁判红
	kuang.free()
	boss.free()
	wu_ming.free()
	zb.free()
	zb2.free()
	zb3.free()
	zb4.free()
	zb5.free()

	# ================= B：边界放宽（5000 → 20000） =================
	_dui(is_equal_approx(Yu.WAI_HAI_HUO_DONG_BAN_JING, 20000.0),
			"B1：外海活动半径常量 = 20000px（批次 68 从 5000 放宽 4 倍）")
	ZhangBen.chong_zhi()
	var wan: Yu = YU_CHANGJING.instantiate()
	wan.wudi = true
	add_child(wan)
	await get_tree().physics_frame
	wan.scale = wan._ti_xing_vector()
	wan.position = Vector2(2064.0, 1152.0 - 15000.0)  # 上游 15000：旧边界（5000）的 3 倍，撞墙点
	wan._xian_zhi_zai_di_tu_nei()
	_dui(wan.position.y < 1152.0 - 14000.0,
			"B2：上游 15000px 不被夹回（旧边界 5000 会撞墙，批次 68 畅通）")
	wan.position = Vector2(2064.0, -21000.0)  # 真越界：低于活动矩形下界（-20000+体高内边距）
	wan._xian_zhi_zai_di_tu_nei()
	_dui(absf(wan.position.y - (maxf(30.0, wan.ti_gao() * 0.5) - Yu.WAI_HAI_HUO_DONG_BAN_JING)) < 0.5,
			"B3：真越界（-21000）才按体高一半（下限 30px）夹回活动矩形")
	wan.position = Vector2(2064.0, 1152.0 + 21000.0)
	wan._xian_zhi_zai_di_tu_nei()
	_dui(wan.position.y < 2304.0 + 20000.0,
			"B4：下游越界 21000 → 夹到 2304+20000 内边距（不出活动矩形）")
	# 批次 80 分权：相机 limit 解除实现在 xiang_ji_guan.gd
	var yuan_xj := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/xiang_ji_guan.gd")
	_dui(yuan_xj.contains("camera.limit_left = -10000000"),
			"B5：探索相机四向 limit 解除（玩家游多远镜头跟多远，不锁九宫）——批次80 实现在 xiang_ji_guan.gd")
	wan.free()
	await get_tree().process_frame

	# ================= C：视野体型口径（1.0 → 顶格 2.5× → 封顶 3.0） =================
	var zhu: Node2D = load("res://scripts/main.gd").new()
	ZhangBen.chong_zhi()  # 体型 1.0
	_dui(is_equal_approx(zhu._shi_jiao_bei(), 1.0), "C1：开局体型 1.0 → 视野 1.0×（不拉远）")
	ZhangBen.dang_qian_ti_xing = 28.0  # 玩家实测 Lv.27 口径
	var bei_28: float = zhu._shi_jiao_bei()
	_dui(bei_28 > 1.3 and bei_28 < 1.6,
			"C2：体型 28（Lv.27 实测口径）视野 ≈%.2f× 落中段区间（1.3~1.6）" % bei_28)
	ZhangBen.dang_qian_ti_xing = 100.0
	_dui(is_equal_approx(zhu._shi_jiao_bei(), 2.5),
			"C3：顶格体型 100 → 视野 2.5×（用户口径「体型倍率 ×1.5」）")
	ZhangBen.dang_qian_ti_xing = 150.0
	_dui(is_equal_approx(zhu._shi_jiao_bei(), 3.0), "C4：顶格以上（150）→ 封顶 3.0×")
	ZhangBen.chong_zhi()
	zhu.free()

	# ================= D：开局发育保护（前 60 秒只刷 1 档小孩鱼） =================
	seed(20261268)
	var qun: YuQun = _jia_yu_qun()
	# D1 纯函数区间（开局统一 Lv.1 → 玩家 2 档体型 2.0，整吞门槛 ÷1.1 → 可整吞最大档 = 1）
	_dui(qun.kai_ju_shang_xian_ya_zhi(5, 0, 0.0) == 1, "D1：开局 t=0 → 上限压到 1（开局可整吞的最大档）")
	_dui(qun.kai_ju_shang_xian_ya_zhi(5, 2, 30.0) == 3, "D2：开局 t=30 → 随时间线性放开（5 档原上限走到 3）")
	_dui(qun.kai_ju_shang_xian_ya_zhi(5, 2, 60.0) == 5, "D3：开局 t=60 → 完全放开回原分布")
	_dui(qun.kai_ju_shang_xian_ya_zhi(5, 3, 0.0) == 5, "D4：Lv.3+ 不受开局保护（原样返回）")
	_dui(qun.kai_ju_shang_xian_ya_zhi(2, 0, 45.0) == 1, "D5：原上限 2 档时 45s 整数档仍压在 1（60s 整点放开）")
	# D2 抽样行为：fresh 账本（Lv.0 / 0 秒）1000 抽全 1 档
	var ce_zhong: Array[YuZhong] = [LAN_YU, CHENG_YU]  # 钻光鱼 1 档 / 狮子鱼 2 档
	qun.yu_zhong_zu = ce_zhong
	qun._dang = 0
	ZhangBen.chong_zhi()  # deng_ji 0 / ju_nei_shi_jian 0
	var cheng_shu := 0
	var chou_kong := 0
	for i in 1000:
		var z: YuZhong = qun._chou_yu_zhong(1)
		if z == null:
			chou_kong += 1
		elif z.bian_hao == &"cheng_yu":
			cheng_shu += 1
	_dui(chou_kong == 0 and cheng_shu == 0,
			"D5：fresh 账本 1000 抽不落空且无 2 档狮子鱼（开局 60 秒内全 1 档小孩鱼）")
	# D3 60s 放开后：狮子鱼（2 档）回归（_dang=2 过 40 秒延迟池门槛 + 开局保护放开期已过）
	qun._dang = 2
	ZhangBen.ju_nei_shi_jian = 60.0
	var cheng_shu_2 := 0
	for i in 1000:
		var z: YuZhong = qun._chou_yu_zhong(1)
		if z != null and z.bian_hao == &"cheng_yu":
			cheng_shu_2 += 1
	_dui(cheng_shu_2 > 0, "D6：开局 60 秒放开期已过 → 2 档狮子鱼回归野外池（%d/1000）" % cheng_shu_2)
	ZhangBen.chong_zhi()
	qun.free()

	# ================= E：源码钉死 =================
	var yuan_zb := FileAccess.get_file_as_string("res://scripts/zhang_ben.gd")
	_dui(yuan_zb.contains("func shou_shang(liang: float = MEI_CI_SHANG_HAI, lai_yuan = null)"),
			"E1：账本受伤入口带来源参数（批次 68 第二参）")
	_dui(yuan_zb.contains("si_yu_shui = _xiong_shou_xian_shi_ming(_zhi_ming_lai_yuan)")
			and yuan_zb.contains("func _xiong_shou_xian_shi_ming"),
			"E2：死亡瞬间定格凶手显示名（鱼种 ming_zi → 兜底「深海」）")
	var yuan_yu := FileAccess.get_file_as_string("res://scripts/yu.gd")
	# 批次 81 分权：受伤唯一入口在承伤库 yu_cheng_shang_ku.gd（来源传参原样保留）
	var yuan_cs := FileAccess.get_file_as_string("res://scripts/yu_cheng_shang_ku.gd")
	_dui(yuan_cs.contains("ZhangBen.shou_shang(shang_hai, lai_yuan)"),
			"E3：玩家受伤唯一入口把来源传给账本（咬伤/碰撞路径全通）——批次81 实现在 yu_cheng_shang_ku.gd")
	var yuan_js := FileAccess.get_file_as_string("res://scripts/jie_suan.gd")
	_dui(yuan_js.contains("被【%s】吞掉了——下一局再咬回来")
			and yuan_js.contains("没记录到击杀者——下一局再咬回来"),
			"E4：结算页双分支就位（有凶手点名 / 无来源回退）")
	var yuan_npc := FileAccess.get_file_as_string("res://scripts/yu_npc.gd")
	_dui(yuan_npc.contains("const BA_TI_JIAN_SHANG := 1.0")
			and yuan_npc.contains("霸体 · 狂暴"),
			"E5：霸体无减伤 ×1.0（批次 68 用户口径「不要保护 boss」）+ HUD 文案改「霸体 · 狂暴」")
	_dui(yuan_xj.contains("const SHI_JIAO_TI_XING_XI_SHU := 1.5")
			and yuan_xj.contains("const SHI_JIAO_FENG_DING := 3.0")
			and not yuan_xj.contains("SHI_JIAO_MEI_JI"),
			"E6：视野体型口径常量就位（×1.5 / 封顶 3.0，旧等级口径零残留）——批次80 实现在 xiang_ji_guan.gd")
	var yuan_qun := FileAccess.get_file_as_string("res://scripts/yu_qun.gd")
	_dui(yuan_qun.contains("const KAI_JU_WAN_JIA_TI_XING := 2.0")
			and yuan_qun.contains("kai_ju_shang_xian_ya_zhi(shang_xian, ZhangBen.deng_ji, ZhangBen.ju_nei_shi_jian)"),
			"E7：开局发育保护接线（上限锚定「开局可整吞的最大档」= floor(2.0/1.1) = 1 档，60 秒线性放开）")
	_dui(yuan_yu.contains("const WAI_HAI_HUO_DONG_BAN_JING := 20000.0"),
			"E8：外海活动半径 20000px 钉死（批次 68 放宽）")
	_dui(yuan_zb.contains('bool(sha_shou.get("man_yang_pin"))')
			and not yuan_zb.contains('sha_shou.get("man_yang_pin", false)'),
			"E9：击杀者满营养埋点单参 get + bool 兜底（双参 get 会脚本报错中断记录链，批次 70 封死）")
