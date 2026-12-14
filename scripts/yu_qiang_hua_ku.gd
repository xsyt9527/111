class_name YuQiangHuaKu
extends RefCounted
# 五类升级强化 helper + 咬伤被动倍率（批次 85 第二刀，2026-12-14 从 yu.gd 分权）：
# 弱点洞察/背刺直觉/绝境反咬咬伤倍率、控制类固定伤害、强化级数与五类乘算
# （伤害/位移冷却/辅助/范围节奏/控制充能）。
# 行为在组件、状态在鱼（_ruo_dian_* 锁定组与 zhu_dong_chong_neng 充能表由鱼体调度读写，
# 留鱼体）；组件经反向引用 `yu` 读写。批次 42 套装乘算与批次 46 每日挑战乘算口径原样随迁。

var yu: Node2D = null  # 反向引用玩家鱼（yu.gd 在 _init 注入；门面 _jie 幂等补注）


func _ruo_dian_bei(mu: Node) -> float:
	# 弱点洞察加伤：只对锁定组生效（批次 8 群体——视野内锁到的每一条都吃加伤；冲撞扫到的漏网鱼不加）
	if yu._ruo_dian_sheng_yu <= 0.0 or (yu._ruo_dian_mu_biao == null and yu._ruo_dian_mu_biao_lie.is_empty()):
		return 1.0
	return float(yu._ruo_dian_bei_lv) if (mu == yu._ruo_dian_mu_biao or yu._ruo_dian_mu_biao_lie.has(mu)) else 1.0


func _bei_ci_bei(mu: Node) -> float:
	# 背刺直觉：从目标背后下口才加伤（目标朝右 → 我在它左侧算背后）
	# 判定只看水平朝向：鱼读贴图 flip_h，机械船走鸭子接口 mian_chao_fang()
	var jia := ZhangBen.bei_dong_zhi(&"bei_ci_zhi_jue")
	if jia <= 0.0 or mu == null or not is_instance_valid(mu):
		return 1.0
	var chao := 1.0
	if mu is YuNpc:
		var ti := mu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if ti == null:
			return 1.0
		chao = -1.0 if ti.flip_h else 1.0  # 目标面朝方向（水平单位向量）
	elif mu.has_method("mian_chao_fang"):
		chao = float(mu.call("mian_chao_fang"))
	else:
		return 1.0
	var cha: Vector2 = yu.global_position - mu.global_position
	if cha.length_squared() < 0.001:
		return 1.0
	# 我在目标身后的判定：从目标指向我的方向，与它面朝方向点积为负
	return 1.0 + jia if cha.normalized().dot(Vector2(chao, 0.0)) < -0.3 else 1.0


func _jue_jing_bei(mu: Node) -> float:
	# 绝境反咬：目标体型比我大才触发；加成随“大多少”线性涨，到 2 倍体型吃满
	# 例：满档 +60%，咬 1.5 倍体型的鱼 → +30%；咬 2 倍及以上 → +60%
	# 机械船 tixing=99，鸭子读属性即可触发，不要求它是 YuNpc
	var zui_da := ZhangBen.bei_dong_zhi(&"jue_jing_fan_yao")
	if zui_da <= 0.0 or mu == null or not is_instance_valid(mu):
		return 1.0
	var ti_bi = mu.get("tixing")
	if ti_bi == null:
		return 1.0
	var mu_ti := maxf(0.0, float(ti_bi))
	if mu_ti <= yu.tixing:
		return 1.0
	var cha_bi: float = clampf(mu_ti / maxf(yu.tixing, 0.01) - 1.0, 0.0, 1.0)
	return 1.0 + zui_da * cha_bi


func _kong_fan_gu_ding_shang(mu) -> void:
	# 控制/范围类固定伤害：体型上限 ×0.2（用户拍板：无视敌人大小，boss/大鱼一样吃满，不折半不缩放）
	# 普通鱼走 shou_zhi_jie_shang 直伤通道；机械船走既有 shou_dao_ji_neng 换算口径
	if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true:
		return
	var shang: float = ZhangBen.ti_xing_shang_xian() * yu.SHU_ZHI.KONG_FAN_GU_DING_SHANG_HAI_BEI
	if mu.has_method("shou_zhi_jie_shang"):
		mu.call("shou_zhi_jie_shang", shang)
	elif mu.has_method("shou_dao_ji_neng"):
		mu.call("shou_dao_ji_neng", shang, yu)


func _qiang_hua_ceng(bian_hao: StringName, bei_dong := false) -> int:
	# 强化级数：主动按当前档、被动按当前层（基础档/层 1 = 0 级强化）；封顶 4 级防数值溢出
	var dang := ZhangBen.dang_qian_bei_dong_ceng(bian_hao) if bei_dong else ZhangBen.dang_qian_zhu_dong_dang(bian_hao)
	return mini(maxi(dang, 1) - 1, int(yu.SHU_ZHI.SHENG_JI_QIANG_HUA_SHANG_XIAN))


func _shang_hai_qiang_bei(bian_hao: StringName) -> float:
	# 伤害类：每级 ×1.1（乘算）
	# 批次 42（撕裂狂潮接入点）：本函数是伤害类结算统一乘算点（SHANG_HAI_LEI 全部分支都过这）——
	# 伤害套装 2 件技能伤害 +15%、3 件再 ×1.15
	# 批次 46：每日挑战「软甲之躯」伤害 ×0.8（非挑战局恒 1.0，行为不变）
	return float(pow(yu.SHU_ZHI.SHENG_JI_SHANG_HAI_BEI, float(_qiang_hua_ceng(bian_hao))) \
			* ZhangBen.tao_zhuang_shang_hai_bei() * MeiRiTiaoZhan.shang_hai_bei())


func _wei_yi_cd_bei(bian_hao: StringName) -> float:
	# 位移类：每级冷却 ×0.85
	return float(pow(yu.SHU_ZHI.SHENG_JI_WEI_YI_CD_BEI, float(_qiang_hua_ceng(bian_hao))))


func _fu_zhu_bei(bian_hao: StringName) -> float:
	# 辅助类：每级增益数值 ×1.15（只乘数值项，不乘时长）
	# 批次 42（深海共生接入点）：本函数是辅助结算统一乘算点——辅助套装 2 件效果 +25%
	return float(pow(yu.SHU_ZHI.SHENG_JI_FU_ZHU_BEI, float(_qiang_hua_ceng(bian_hao))) \
			* ZhangBen.tao_zhuang_fu_zhu_bei())


func _fan_wei_pin_lv_bei(bian_hao: StringName, bei_dong := false) -> float:
	# 范围类：每级触发间隔 ×0.8
	return float(pow(yu.SHU_ZHI.FAN_WEI_PIN_LV_BEI, float(_qiang_hua_ceng(bian_hao, bei_dong))))


func _chong_neng_man(bian_hao: StringName) -> int:
	# 控制类充能上限 = 当前档：基础 1 发（旧行为），每升 1 档 +1 发（可连放 N+1 次才进冷却）
	return maxi(1, ZhangBen.dang_qian_zhu_dong_dang(bian_hao))


func chong_neng_sheng(bian_hao: StringName) -> int:
	# 剩余充能读数（技能按钮/测试用）：无记录按当前档懒初始化
	if not yu.zhu_dong_chong_neng.has(bian_hao):
		yu.zhu_dong_chong_neng[bian_hao] = _chong_neng_man(bian_hao)
	return int(yu.zhu_dong_chong_neng[bian_hao])
