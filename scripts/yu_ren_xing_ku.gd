class_name YuRenXingKu
extends RefCounted
# Boss 韧性通道管家（批次 86，2026-12-15 从 yu_npc.gd 分权）：
# 磨血积攒 → 霸体压迫 → 易伤爆发三段循环的节拍与切换（启用口/阈值/移速倍率/冷却倍率/
# 每帧节拍/三段进出）。
# 行为在组件、状态在鱼（ren_xing/ren_xing_zhuang_tai/_ba_ti_sheng_yu/_yi_shang_sheng_yu
# 被 shou_dao_yao_ji 磨血积攒、_process 钩点与测试直读，ren_xing_bian_hua 信号接 UI，
# 全部留鱼体）；组件经反向引用 `npc` 读写。启用口 _ren_xing_qi_yong 的门面留在鱼体——
# 大王乌贼/深渊利维坦脚本覆写的是鱼体方法，虚分派照常生效。
# 韧性条 _jian_ren_xing_tiao 留鱼体（RenXingTiao 是 yu_npc.gd 内嵌类，H3 源码钉 + 挂载属表现层）。

var npc: Node2D = null  # 反向引用首领 NPC（yu_npc.gd 在 _init 注入；门面 _jie 幂等补注）


func _ren_xing_qi_yong() -> bool:
	# 韧性通道启用口：只接大王乌贼/深渊利维坦（两个 boss 脚本覆写返回 true）；
	# 鲸鲨/机械船/普通 NPC/鱼王一律不启用——韧性条与三段节奏只属于两场 boss 战
	return false


func ren_xing_man_zhi() -> float:
	# 韧性阈值：出场血池 ×REN_XING_MAN_BI 的玩家伤害积满（百分比口径，boss 生成公式缩放自动生效）
	return float(maxf(npc.tixing_chu_shi, 1.0) * npc.REN_XING_MAN_BI)


func ren_xing_su_bei() -> float:
	# 霸体压迫：追击移速 ×BA_TI_SU_BEI（只读倍率，不写 sudu 本体，避免与狂暴/热泉存还原型倍率互踩）
	return float(npc.BA_TI_SU_BEI if npc.ren_xing_zhuang_tai == 1 else 1.0)


func _ren_xing_cd_jia() -> float:
	# 霸体压迫：技能冷却恢复 ×BA_TI_CD_BEI（乌贼三招/利维坦冲撞尾扫共用这一个加速口）
	return float(npc.BA_TI_CD_BEI if npc.ren_xing_zhuang_tai == 1 else 1.0)


func _geng_ren_xing(delta: float) -> void:
	# 韧性通道节拍：霸体/易伤倒计时（由 _process 的 shi_boss 分支驱动；未启用单位空转即回）
	# 启用口必须经反引回鱼体走虚分派：大王乌贼/深渊利维坦覆写的是 npc 的门面方法，
	# 组件内裸调会绕过覆写恒 false（批次 86 首跑 C6-C10/F1-F4 八红教训）
	if not npc._ren_xing_qi_yong() or npc.si_le:
		return
	if npc.ren_xing_zhuang_tai == 1:
		npc._ba_ti_sheng_yu = maxf(npc._ba_ti_sheng_yu - delta, 0.0)
		if npc._ba_ti_sheng_yu <= 0.0:
			_jin_ru_yi_shang()  # 霸体走完：自动破韧，开易伤爆发窗
	elif npc.ren_xing_zhuang_tai == 2:
		npc._yi_shang_sheng_yu = maxf(npc._yi_shang_sheng_yu - delta, 0.0)
		if npc._yi_shang_sheng_yu <= 0.0:
			_jin_ru_mo_xue()  # 易伤走完：回磨血，韧性从零再攒


func _jin_ru_ba_ti() -> void:
	# 韧性积满：进霸体——减伤 70% + 追击提速 + 出招加速（压迫期，硬磨是亏的，节奏交给易伤窗口）
	npc.ren_xing_zhuang_tai = 1
	npc._ba_ti_sheng_yu = npc.BA_TI_MIAO
	npc.ren_xing = 0.0
	npc.ren_xing_bian_hua.emit(1)


func _jin_ru_yi_shang() -> void:
	# 霸体结束：进易伤——受伤 +50%，玩家有明确的爆发输出期
	npc.ren_xing_zhuang_tai = 2
	npc._yi_shang_sheng_yu = npc.YI_SHANG_MIAO
	npc.ren_xing_bian_hua.emit(2)


func _jin_ru_mo_xue() -> void:
	# 易伤结束：回磨血态，韧性清零重新积攒（三段节奏循环直至击杀）
	npc.ren_xing_zhuang_tai = 0
	npc.ren_xing = 0.0
	npc.ren_xing_bian_hua.emit(0)
