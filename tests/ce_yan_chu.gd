extends Node2D
# 大招三拍演出（2026-11-30 爽感批次 2）：纯函数硬边像素特效库 vfx_yan_chu.gd + main.gd 定格接线
#   A 纯函数确定性：hash 无随机、同 phase 几何一致、蓄力粒子平均半径单调不增（往里收）
#   B 冲击波快出慢收：前 30% 时间走 70% 半径（斜率先陡后缓）
#   C 节点接线：qi_dong 入树后落位（bug①）、双层 z 分层低于/高于鱼、冲击窗 0.58~0.62 两帧 variant
#   D 余韵随 time_scale：坡道慢放期间余韵推进速度与 Engine.time_scale 同步（行为断言）
#   E 源码回归：vfx_impact 让位逻辑仍在、main 坡道墙钟仍在、镜头时间线常量未动、接线就位
# 运行：Godot --headless --path . res://tests/ce_yan_chu_chang_jing.tscn --quit-after 900
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

var passed := 0
var failed := 0


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED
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


func _pao() -> void:
	# ---- A：纯函数确定性 + 蓄力收拢 ----
	_dui(VfxYanChu.hash01(7, 3) == VfxYanChu.hash01(7, 3), "hash01 确定性：同参必同值（禁 randi/randf 的前提）")
	_dui(VfxYanChu.hash01(8, 3) != VfxYanChu.hash01(7, 3) and VfxYanChu.hash01(7, 4) != VfxYanChu.hash01(7, 3), "hash01 分散性：编号/种子不同则值不同")
	var jie: VfxYanChu.YanChuJieDian = VfxYanChu.YanChuJieDian.new()
	add_child(jie)
	var v1: float = jie.cai_yang_xu_li_ju_li(0.24)
	var v2: float = jie.cai_yang_xu_li_ju_li(0.24)
	_dui(v1 == v2, "同 phase 采样两次完全一致（纯函数零状态）")
	# 实测曲线（BigInt 复刻 GDScript 64 位哈希算出，phase 空间）：0.30→0.55 严格递减，0.60 起归零
	var v_a: float = jie.cai_yang_xu_li_ju_li(0.30)
	var v_b: float = jie.cai_yang_xu_li_ju_li(0.40)
	var v_c: float = jie.cai_yang_xu_li_ju_li(0.50)
	var v_d: float = jie.cai_yang_xu_li_ju_li(0.55)
	_dui(v_a > v_b and v_b > v_c and v_c > v_d, "蓄力拍：粒子平均半径随进度单调不增（往里收才是力道）")
	_dui(v_d > 0.0 and jie.cai_yang_xu_li_ju_li(0.60) <= 0.001 and jie.cai_yang_xu_li_ju_li(0.80) <= 0.001,
			"蓄力尾段：0.60（冲击拍起点）起全部粒子收进施法点（半径归零）")
	jie.queue_free()
	await get_tree().process_frame

	# ---- B：冲击波快出慢收 ----
	var r_ling: float = VfxYanChu.ji_suan_ban_jing(0.0, 110.0)
	var r_san: float = VfxYanChu.ji_suan_ban_jing(0.3, 110.0)
	var r_man: float = VfxYanChu.ji_suan_ban_jing(1.0, 110.0)
	_dui(absf(r_san - 0.7 * 110.0) < 0.01 and r_ling < 0.01, "冲击波半径：前 30% 时间走满 70% 半径")
	var kuai: float = (r_san - r_ling) / 0.3
	var man: float = (r_man - r_san) / 0.7
	_dui(kuai > man * 3.0, "快出慢收：前段斜率是后段的 3 倍以上")

	# ---- C：节点接线（bug① / z 分层 / 冲击窗）----
	var dian := Vector2(300, 200)
	var yan: VfxYanChu.YanChuJieDian = VfxYanChu.qi_dong(self, dian, VfxYanChu.se_ban_shui(), {}, 2.5)
	_dui(yan != null and is_instance_valid(yan) and yan.global_position == dian, "qi_dong：入树后落位到施法点（bug① 修复）")
	var hou := yan.get_node_or_null("HouJingCeng")
	var qian := yan.get_node_or_null("QianJingCeng")
	_dui(hou != null and hou.z_index < 0, "后景层 z < 0：蓄力/背景低于鱼（鱼本体 z=0）")
	_dui(qian != null and qian.z_index > 0, "前景层 z > 0：冲击帧/余韵高于鱼（技能特效已同层 z=0）")
	_dui(yan.process_mode == Node.PROCESS_MODE_ALWAYS, "演出节点 process_mode=ALWAYS：定格暂停期间照常演")
	yan.zi_dong_tui_jin = false  # 手动驱动：冲击窗两帧 variant
	yan.she_phase(0.59)
	_dui(yan.phase == 0.59, "she_phase 手动驱动：冲击帧 variant 0（phase 0.58~0.60）")
	yan.she_phase(0.61)
	_dui(yan.phase == 0.61, "she_phase 手动驱动：冲击帧 variant 1（phase 0.60~0.62）")
	var yuan_vfx := FileAccess.get_file_as_string("res://vfx/all_119/vfx_yan_chu.gd")
	_dui(yuan_vfx.contains("phase >= 0.58 and phase < 0.62"), "冲击拍画在 phase 0.58~0.62 定格结束窗（正好压解冻那一刻）")
	_dui(yuan_vfx.contains("var variant := 0 if phase < 0.60 else 1"), "冲击帧两帧 variant 0/1 交替（楔形颜色组互换）")
	_dui(yuan_vfx.contains("VfxYanChu.impact_frame"), "冲击拍主体：径向楔形 + 错位剪影（impact_frame）")
	yan.queue_free()
	await get_tree().process_frame

	# ---- D：余韵随 time_scale（行为断言）----
	var pal := VfxYanChu.se_ban_shui()
	Engine.time_scale = 1.0
	var j1: VfxYanChu.YanChuJieDian = VfxYanChu.qi_dong(self, Vector2.ZERO, pal, {}, 2.5)
	j1._yi_yong_qiang_zhong = 1.5  # 直接推进到解冻点（phase 0.60），只看余韵拍
	await get_tree().process_frame
	var qi_1: float = j1._yu_yun_jin_du
	for i in 10:
		await get_tree().process_frame
	var d1: float = j1._yu_yun_jin_du - qi_1
	j1.queue_free()
	Engine.time_scale = 0.5
	var j2: VfxYanChu.YanChuJieDian = VfxYanChu.qi_dong(self, Vector2.ZERO, pal, {}, 2.5)
	j2._yi_yong_qiang_zhong = 1.5
	await get_tree().process_frame
	var qi_2: float = j2._yu_yun_jin_du
	for i in 10:
		await get_tree().process_frame
	var d2: float = j2._yu_yun_jin_du - qi_2
	j2.queue_free()
	Engine.time_scale = 1.0  # 还原：别把半速漏给后续
	_dui(d1 > 0.0, "余韵拍在解冻后推进（time_scale=1 基线）")
	_dui(d2 > 0.0 and d2 < d1 * 0.75, "余韵推进速度与 Engine.time_scale 同步（半速时推进明显变慢）")
	await get_tree().process_frame

	# ---- E：源码回归断言 ----
	# 批次 80 分权：慢放坡道/时间线常量/三拍演出实现在演出管家 yan_chu_guan.gd（main 留门面与常量再导出）
	var yuan_main := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/yan_chu_guan.gd")
	var yuan_impact := FileAccess.get_file_as_string("res://vfx/all_119/vfx_impact.gd")
	_dui(yuan_impact.contains("_man_fang_zhong"), "vfx_impact：大招慢放期间只闪不顿的让位逻辑仍在（回归坑④）")
	_dui(yuan_main.contains("Time.get_ticks_msec()"), "main：慢放坡道仍是墙钟累计（回归坑②）——批次80 实现在 yan_chu_guan.gd")
	_dui(yuan_main.contains("_man_fang_yi_yong += float(xian_zai - _man_fang_shang_bi)"), "main：坡道墙钟累计式未被改动——批次80 实现在 yan_chu_guan.gd")
	_dui(yuan_main.contains("const ZHUAN_SHU_JING_TOU_HUA_DONG := 1.2") and yuan_main.contains("const ZHUAN_SHU_LUO_DING_TING_DUN := 0.3"),
			"main：定格/停顿时间线常量未动（ce_miao_zhun 钉死区）——批次80 实现在 yan_chu_guan.gd")
	_dui(yuan_main.contains("func _da_zhao_yan_chu_qi_dong"), "main：三拍演出入口函数就位——批次80 实现在 yan_chu_guan.gd")
	_dui(yuan_main.contains("_da_zhao_yan_chu_qi_dong(neng)  # 批次 2 三拍演出"), "main：进定格时起播蓄力拍（paused 之后、镜头补间之前）——批次80 实现在 yan_chu_guan.gd")
	var wei_gp := yuan_vfx.find("jie_dian.global_position = dian")
	var wei_add := yuan_vfx.find("shu.add_child(jie_dian)")
	_dui(wei_add >= 0 and wei_gp > wei_add, "vfx_yan_chu：先 add_child 再设 global_position（不在树里设不生效）")
	_dui(yuan_vfx.contains("Engine.time_scale"), "vfx_yan_chu：余韵粒子位移乘 time_scale 跟坡道")
	_dui(not yuan_vfx.contains("randi()") and not yuan_vfx.contains("randf()"), "vfx_yan_chu：零全局随机（纯函数确定性）")

	# ---- 收卷 ----
	print("Results: %d passed, %d failed" % [passed, failed])
