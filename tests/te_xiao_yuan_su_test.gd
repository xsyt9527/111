extends Node2D
## 批次 51（2026-12-06）：元素变体分流测试——te_xiao_yuan_su_test
## 批次 58（2026-12-06）：C1/C2 美术序列帧入库，变体键换 v2 真图键——断言改为
## 「变体贴图已入库可播」（TeXiaoKu.you），tint 全部归 null（原色不染）。
## 断言：映射表 6 攻击 + 3 被动变体完整且变体贴图可解析；bo_ming_yuan_su 按元素
## 分发到变体 key/tint，meta 语义键保留 + 变体键另存；统一内置 CD 不被绕过；
## 未知元素回退物理变体；查表未登记键原样 bo_ming 不误伤；被动 bo_bei_dong
## 内部查元素走 3 被动变体（CD 键仍是 bd_+bian_hao）；jiao/tint/gen_sui 参数透传；
## 技能施法接入点源码钉死（6 个文件调用 bo_ming_yuan_su）。

const TE_XIAO_KU := preload("res://scripts/te_xiao_ku.gd")

# 源码钉死：接入文件必须调用 bo_ming_yuan_su（yu.gd 主施放 / NPC / BOSS / 隐藏技 / 专属技）
const DING_SI_WEN_JIAN := [
	"res://scripts/yu.gd", "res://scripts/yu_npc.gd", "res://scripts/da_wang_wu_zei.gd",
	"res://scripts/yin_cang_ji_ku.gd", "res://scripts/zhuan_shu_ku/lan_yu.gd",
	"res://scripts/zhuan_shu_ku/ye_deng_long_yu.gd",
]

# 被动样例：bian_hao → 元素（bo_bei_dong 内部查 BEI_DONG_YUAN_SU）
const BEI_DONG_YANG_LI := {
	&"tan_shi_hui_fu": &"zeng_yi",
	&"ying_lin_fan_ji": &"fan_jia",
	&"du_xian": &"xi_xue",
}

var _tong: int = 0
var _gou: int = 0
var _bai: PackedStringArray = []
var _gua_dian: Node2D

func _ready() -> void:
	_gua_dian = Node2D.new()
	_gua_dian.name = "YuanSuGuaDian"
	add_child(_gua_dian)
	await get_tree().process_frame
	_ying_she_biao_wan_zheng()
	await _gong_ji_fen_fa()
	await _bei_dong_fen_fa()
	_can_shu_tou_chuan()
	await get_tree().process_frame
	_shu_chu()
	get_tree().quit()


func _dui(tiao_jian: bool, shuo_ming: String) -> void:
	_tong += 1
	if tiao_jian:
		_gou += 1
	else:
		_bai.append(shuo_ming)


func _ying_she_biao_wan_zheng() -> void:
	# 6 攻击变体 + 3 被动变体：键集合、字段、占位资源可进新库
	_dui(TE_XIAO_KU.GONG_JI_BIAN_TI.size() == 6,
			"攻击变体应共 6 条（实际 %d）" % TE_XIAO_KU.GONG_JI_BIAN_TI.size())
	_dui(TE_XIAO_KU.BEI_DONG_BIAN_TI.size() == 3,
			"被动变体应共 3 条（实际 %d）" % TE_XIAO_KU.BEI_DONG_BIAN_TI.size())
	for yuan_su: StringName in [&"wu_li", &"dian", &"du", &"bing", &"huo", &"shui_hua"]:
		var pei: Dictionary = TE_XIAO_KU.GONG_JI_BIAN_TI.get(yuan_su, {})
		_dui(pei.has("key") and pei.has("ming_zi") and pei.has("tint"),
				"攻击变体 %s 字段齐全（key/ming_zi/tint）" % yuan_su)
		if pei.is_empty():
			continue
		_dui(TE_XIAO_KU.you(pei["key"]),
				"攻击变体 %s 变体贴图 %s 已入库可播" % [yuan_su, pei["key"]])
		_dui(pei["tint"] == null or pei["tint"] is Color, "攻击变体 %s tint 类型合法" % yuan_su)
	for yuan_su: StringName in [&"zeng_yi", &"fan_jia", &"xi_xue"]:
		var pei: Dictionary = TE_XIAO_KU.BEI_DONG_BIAN_TI.get(yuan_su, {})
		_dui(pei.has("key") and pei.has("ming_zi") and pei.has("tint"),
				"被动变体 %s 字段齐全（key/ming_zi/tint）" % yuan_su)
		if pei.is_empty():
			continue
		_dui(TE_XIAO_KU.you(pei["key"]),
				"被动变体 %s 变体贴图 %s 已入库可播" % [yuan_su, pei["key"]])
		_dui(pei["tint"] == null or pei["tint"] is Color, "被动变体 %s tint 类型合法" % yuan_su)
	_dui(TE_XIAO_KU.YUAN_SU_MO_REN == &"wu_li", "缺元素默认物理变体（YUAN_SU_MO_REN）")
	# 元素归类表值域：JI_NENG_YUAN_SU ⊆ 6 攻击元素、BEI_DONG_YUAN_SU ⊆ 3 被动元素
	var gong_ji_he: Array = TE_XIAO_KU.GONG_JI_BIAN_TI.keys()
	for jian: StringName in TE_XIAO_KU.JI_NENG_YUAN_SU:
		_dui(gong_ji_he.has(TE_XIAO_KU.JI_NENG_YUAN_SU[jian]),
				"技能键 %s 归类 %s 不在 6 攻击元素内" % [jian, TE_XIAO_KU.JI_NENG_YUAN_SU[jian]])
	var bei_dong_he: Array = TE_XIAO_KU.BEI_DONG_BIAN_TI.keys()
	for jian: StringName in TE_XIAO_KU.BEI_DONG_YUAN_SU:
		_dui(bei_dong_he.has(TE_XIAO_KU.BEI_DONG_YUAN_SU[jian]),
				"被动 %s 归类 %s 不在 3 被动元素内" % [jian, TE_XIAO_KU.BEI_DONG_YUAN_SU[jian]])
	# 源码钉死：接入点必须调用 bo_ming_yuan_su
	for lu: String in DING_SI_WEN_JIAN:
		var wen: FileAccess = FileAccess.open(lu, FileAccess.READ)
		_dui(wen != null and wen.get_as_text().contains("bo_ming_yuan_su"),
				"接入点源码钉死：%s 应调用 bo_ming_yuan_su" % lu)


func _gong_ji_fen_fa() -> void:
	var wei := Vector2(120, 80)
	# 6 元素显式分发：变体 key / tint / 语义键保留
	for yuan_su: StringName in TE_XIAO_KU.GONG_JI_BIAN_TI.keys():
		var pei: Dictionary = TE_XIAO_KU.GONG_JI_BIAN_TI[yuan_su]
		TE_XIAO_KU._quan_ju_cd.clear()  # 各元素独立播，不受同变体键 CD 干扰
		var fx: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, wei, 150.0,
				{&"mian_cd": true}, yuan_su)
		_dui(fx != null, "元素 %s 分发出节点（变体键 %s）" % [yuan_su, pei["key"]])
		if fx == null:
			continue
		_dui(fx.get_meta(&"texiao_bian_ti", &"") == pei["key"],
				"元素 %s 变体键 meta 应为 %s（实际 %s）" % [yuan_su, pei["key"], fx.get_meta(&"texiao_bian_ti", &"")])
		_dui(fx.get_meta(&"texiao_key", &"") == &"ce_yuan_su_jia_ce_shi",
				"元素 %s 语义键 texiao_key 保留调用方键" % yuan_su)
		if pei["tint"] == null:
			_dui(fx.modulate == Color(1.0, 1.0, 1.0), "元素 %s 无 tint 保持原色" % yuan_su)
		else:
			_dui(fx.modulate == pei["tint"],
					"元素 %s tint 应为 %s（实际 %s）" % [yuan_su, pei["tint"], fx.modulate])
		fx.queue_free()
	# 未知元素名 → 缺元素默认物理变体
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx2: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, wei, 150.0,
			{&"mian_cd": true}, &"bu_zhi_ming_de_yuan_su")
	var wu_li_key: StringName = TE_XIAO_KU.GONG_JI_BIAN_TI[TE_XIAO_KU.YUAN_SU_MO_REN]["key"]
	_dui(fx2 != null and fx2.get_meta(&"texiao_bian_ti", &"") == wu_li_key,
			"未知元素应回退物理变体 %s" % wu_li_key)
	if fx2 != null:
		fx2.queue_free()
	# 查表分发：jn_du_puddle（未显式传元素）→ 毒变体
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx3: Node2D = TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", _gua_dian, wei, 150.0, {&"mian_cd": true})
	_dui(fx3 != null and fx3.get_meta(&"texiao_bian_ti", &"") == TE_XIAO_KU.GONG_JI_BIAN_TI[&"du"]["key"],
			"查表 jn_du_puddle 应分发到毒变体 %s" % TE_XIAO_KU.GONG_JI_BIAN_TI[&"du"]["key"])
	if fx3 != null:
		fx3.queue_free()
	# 未登记键 → 原样 bo_ming（jn_kuang_bao 是改名表程序键，必播；不误伤专属视觉）
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx4: Node2D = TeXiaoKu.bo_ming_yuan_su(&"jn_kuang_bao", _gua_dian, wei, 150.0, {&"mian_cd": true})
	_dui(fx4 != null and fx4.get_meta(&"texiao_bian_ti", &"") == &""
			and fx4.get_meta(&"texiao_key", &"") == &"jn_kuang_bao", "未登记键原样播放（不误伤、不写变体 meta）")
	if fx4 != null:
		fx4.queue_free()
	# CD 不被绕过：同元素连播第二次被统一内置 CD 拦（CD 键 = 变体键）
	TE_XIAO_KU._quan_ju_cd.clear()
	TE_XIAO_KU._quan_ju_bei_lan = false
	var fx5: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, wei, 150.0, {}, &"dian")
	var fx6: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, wei, 150.0, {}, &"dian")
	_dui(fx5 != null and fx6 == null, "同元素连播第二次应被内置 CD 拦（返回 null，不绕过）")
	_dui(TE_XIAO_KU._quan_ju_bei_lan, "CD 拦截后 _quan_ju_bei_lan 哨兵置位")
	if fx5 != null:
		fx5.queue_free()
	await get_tree().process_frame


func _bei_dong_fen_fa() -> void:
	# 3 被动变体：bo_bei_dong 内部查元素 → 变体键 + tint，语义键保留
	for bian_hao: StringName in BEI_DONG_YANG_LI:
		var yuan_su: StringName = BEI_DONG_YANG_LI[bian_hao]
		var pei: Dictionary = TE_XIAO_KU.BEI_DONG_BIAN_TI[yuan_su]
		var yuan_key: StringName = TE_XIAO_KU.BEI_DONG_KU[bian_hao]["key"]
		TE_XIAO_KU._quan_ju_cd.clear()
		var fx: Node2D = TeXiaoKu.bo_bei_dong(bian_hao, _gua_dian)
		_dui(fx != null, "被动 %s 走 %s 变体（%s）出节点" % [bian_hao, yuan_su, pei["ming_zi"]])
		if fx == null:
			continue
		_dui(fx.get_meta(&"texiao_bian_ti", &"") == pei["key"],
				"被动 %s 变体键应为 %s（实际 %s）" % [bian_hao, pei["key"], fx.get_meta(&"texiao_bian_ti", &"")])
		_dui(fx.get_meta(&"texiao_key", &"") == yuan_key,
				"被动 %s 语义键 %s 保留" % [bian_hao, yuan_key])
		# 批次58：变体 tint 归 null（原色不染）；批次60：被动变体贴身收敛——垫背层 z=-1、
		# 半透明 0.55、缩到 bo_ming 适配基线 ×0.85（防「整条鱼叠在玩家身上」；
		# 攻击变体不收敛，攻击段断言保持原色口径）
		_dui(fx.z_index == -1, "被动 %s 变体应垫背层 z=-1（实际 %d）" % [bian_hao, fx.z_index])
		_dui(fx.modulate.is_equal_approx(Color(1.0, 1.0, 1.0, 0.55)),
				"被动 %s 变体应半透明 0.55（实际 %s）" % [bian_hao, fx.modulate])
		# 基线：同键直连 bo_ming 按 bo_bei_dong 同口径的 kuan 播一次，收敛后缩放应是其 ×0.85
		var ji_kuan: float = TE_XIAO_KU.ti_kuan(_gua_dian) \
				* maxf(float(TE_XIAO_KU.BEI_DONG_KU[bian_hao]["bei"]), 0.1)
		TE_XIAO_KU._quan_ju_cd.clear()
		var ji_xian: Node2D = TE_XIAO_KU.bo_ming(pei["key"], _gua_dian,
				Vector2(80.0, 60.0), ji_kuan, {&"mian_cd": true})
		var bi := -1.0
		if ji_xian != null and ji_xian.scale.x > 0.0:
			bi = fx.scale.x / ji_xian.scale.x
		_dui(absf(bi - 0.85) < 0.01, "被动 %s 变体应缩到基线 ×0.85（实际 %s ÷ %s）"
				% [bian_hao, fx.scale, ji_xian.scale if ji_xian != null else Vector2.ZERO])
		if ji_xian != null:
			ji_xian.queue_free()
		fx.queue_free()
	# 未登记被动 → 原样专属特效（锁定框这类机制性标记不分流）
	TE_XIAO_KU._quan_ju_cd.clear()
	var suo_key: StringName = TE_XIAO_KU.BEI_DONG_KU[&"lie_shou_zhi_jue"]["key"]
	var fx7: Node2D = TeXiaoKu.bo_bei_dong(&"lie_shou_zhi_jue", _gua_dian)
	_dui(fx7 != null and fx7.get_meta(&"texiao_bian_ti", &"") == &""
			and fx7.get_meta(&"texiao_key", &"") == suo_key,
			"未登记被动 lie_shou_zhi_jue 走原专属特效 %s（不写变体 meta）" % suo_key)
	if fx7 != null:
		fx7.queue_free()
	# 被动 CD：CD 键仍是 bd_+bian_hao，变体不绕过
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx8: Node2D = TeXiaoKu.bo_bei_dong(&"tan_shi_hui_fu", _gua_dian)
	var fx9: Node2D = TeXiaoKu.bo_bei_dong(&"tan_shi_hui_fu", _gua_dian)
	_dui(fx8 != null and fx9 == null, "被动 CD 键 bd_+bian_hao 不被变体绕过（第二次 null）")
	if fx8 != null:
		fx8.queue_free()
	await get_tree().process_frame


func _can_shu_tou_chuan() -> void:
	# jiao 旋转透传变体节点
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, Vector2(60, 40), 120.0,
			{"jiao": 1.23, &"mian_cd": true}, &"dian")
	_dui(fx != null and absf(fx.rotation - 1.23) < 0.01, "jiao 旋转透传变体节点")
	if fx != null:
		fx.queue_free()
	# 调用方显式 tint 优先于变体 tint
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx2: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, Vector2(60, 40), 120.0,
			{"tint": Color(1.0, 0.2, 0.2), &"mian_cd": true}, &"dian")
	_dui(fx2 != null and fx2.modulate == Color(1.0, 0.2, 0.2), "调用方显式 tint 优先于变体 tint")
	if fx2 != null:
		fx2.queue_free()
	# gen_sui 跟随透传：变体节点挂进跟随容器（不再直接挂生成点下）
	TE_XIAO_KU._quan_ju_cd.clear()
	var fx3: Node2D = TeXiaoKu.bo_ming_yuan_su(&"ce_yuan_su_jia_ce_shi", _gua_dian, Vector2(60, 40), 120.0,
			{"gen_sui": _gua_dian, &"mian_cd": true}, &"wu_li")
	# 批次58：变体键改走旧 v2 贴图路径——gen_sui 透传生效口径 = 挂跟随脚本且 mu_biao 指向目标
	# （新库路径则重挂 GEN_SUI_XIN 跟随容器；两条路径的跟随机制都在生效，二选一断言）
	_dui(fx3 != null and (fx3.get_parent() != _gua_dian
			or (fx3.get_script() != null and fx3.get("mu_biao") == _gua_dian)),
			"gen_sui 透传：跟随机制生效（重挂容器或挂跟随脚本）")
	if fx3 != null:
		fx3.queue_free()


func _shu_chu() -> void:
	print("")
	print("════ 批次 51：元素变体分流测试（te_xiao_yuan_su_test）════")
	print("Results: %d/%d 通过" % [_gou, _tong])
	if _bai.is_empty():
		print("全绿：6 攻击变体 + 3 被动变体分流落地成功（映射表/分发/CD/回退/透传全过）")
	else:
		for bai in _bai:
			print("  ✗ " + bai)
