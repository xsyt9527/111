class_name JiQiChuanZhaoShiKu
extends RefCounted
# 船招式库（批次 82 武器库第一刀，2026-12-14 从 ji_qi_chuan.gd 分权）：
# 深水炸弹 / 船锚横扫 / 探照灯扫描三族——每族「施放 _kai_shi_X + 每帧 _geng_xin_X + 结算 _jie_suan_X」。
# 行为在组件、弹道状态在船（_zha_dan_*/_mao_*/_tan_zhao_* 被 _draw 每帧读，留船体），
# 组件经反向引用 `chuan` 读写；船的调度（_on_gong_ji_timeout/_ke_xuan_zhao/_hou_xuan）与
# 出招演出帮手（_mu_biao/_zhan_yong/_bo_qian_yao/_bo_zhao_te_xiao/_ran_te_jie/_shang_hai_bei）留船体。

var chuan: Node2D = null  # 反向引用机械船（ji_qi_chuan.gd 在 _init 注入；门面 _jie 幂等补注）


func kai_shi_shen_zha_dan() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	chuan._zha_dan_dian = mu.global_position
	chuan._zha_dan_jin_xing = true
	chuan._zha_dan_sheng_yu = chuan.ZHA_DAN_YU_JING
	chuan._zha_dan_bao_sheng_yu = 0.0
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(1.0)
	chuan.queue_redraw()


func _geng_xin_zha_dan(delta: float) -> void:
	if chuan._zha_dan_bao_sheng_yu > 0.0:
		chuan._zha_dan_bao_sheng_yu = maxf(0.0, chuan._zha_dan_bao_sheng_yu - delta)
		chuan.queue_redraw()
	if not chuan._zha_dan_jin_xing:
		return
	chuan._zha_dan_sheng_yu -= delta
	chuan.queue_redraw()
	if chuan._zha_dan_sheng_yu <= 0.0:
		_jie_suan_zha_dan()


func _jie_suan_zha_dan() -> void:
	# 爆炸：对范围内玩家与 NPC 结算；鲸鲨吃 0.8 倍，其余 1.0
	chuan._zha_dan_jin_xing = false
	chuan._zha_dan_bao_sheng_yu = 0.35
	chuan.queue_redraw()
	# v2 深水炸弹爆炸：直径 = 爆炸判定圈（240×2），位置锁落点、不随玩家体型
	# 特效衔接：主爆 → 二层主题色冲击环（fb_bao_lie），一层套一层
	chuan._ran_te_jie(&"chuan_zha_dan", chuan._zha_dan_dian, chuan.ZHA_DAN_BAN_JING * 2.0)
	chuan._ran_te_jie(&"fb_bao_lie", chuan._zha_dan_dian, chuan.ZHA_DAN_BAN_JING * 1.7)
	var wan_jia: Node2D = chuan.wan_jia
	if wan_jia != null and wan_jia.global_position.distance_to(chuan._zha_dan_dian) <= chuan.ZHA_DAN_BAN_JING:
		# G 玩家侧：磁场护壁 → 深水炸弹偏转失效；金属斥力 → 船伤 -30%
		if not wan_jia.zhuan_shu_pi_bi_dan_dao(chuan._zha_dan_dian):
			# 磁场只罩半径内：炸弹落点在圈外照样炸（不再全屏免弹道）
			var shang: float = (chuan.ZHA_DAN_SHANG_HAI \
					+ wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, chuan)
	for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
		if npc == chuan or not is_instance_valid(npc) or bool(npc.get("si_le")):
			continue
		if npc.global_position.distance_to(chuan._zha_dan_dian) > chuan.ZHA_DAN_BAN_JING:
			continue
		# 批次18：对鲸鲨的直伤维持原样（NPC 侧不吃成长倍率）；×1.5/时间成长只作用于对玩家的六处结算
		# 批次25（需求6）：非首领 NPC 改走「对玩家同款公式」——体型项用该 NPC 当前 tixing
		if bool(npc.get("shi_boss")):
			npc.shou_dao_yao_ji(chuan.ZHA_DAN_SHANG_HAI * chuan.ZHA_DAN_JING_SHA_BEI_LV, chuan)
		else:
			npc.shou_dao_yao_ji((chuan.ZHA_DAN_SHANG_HAI \
					+ npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) * chuan._shang_hai_bei(), chuan)


func kai_shi_chuan_mao() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	var cha: Vector2 = mu.global_position - chuan.global_position
	chuan._mao_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.DOWN
	chuan._mao_jin_xing = true
	chuan._mao_sheng_yu = chuan.MAO_SAO_SHI_CHANG
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(0.9)
	chuan.queue_redraw()


func _geng_xin_chuan_mao(delta: float) -> void:
	if not chuan._mao_jin_xing:
		return
	chuan._mao_sheng_yu -= delta
	if chuan._mao_sheng_yu <= 0.0:
		_jie_suan_chuan_mao()


func _jie_suan_chuan_mao() -> void:
	# 扇形判定：内径内/外径外都不吃；命中后击退，并给下一拍炸弹上规则
	chuan._mao_jin_xing = false
	chuan.queue_redraw()
	# v2 船锚横扫：铁灰锚影落在扇形中段，宽度按外径（判定最远处）；朝向随挥扫方向
	var mao_wei: Vector2 = chuan.global_position + chuan._mao_fang * (chuan.MAO_NEI_BAN_JING + chuan.MAO_WAI_BAN_JING) * 0.5
	var mao_fx: Node2D = chuan._ran_te_jie(&"chuan_chuan_mao", mao_wei, chuan.MAO_WAI_BAN_JING * 2.0)
	if mao_fx != null:
		mao_fx.rotation = chuan._mao_fang.angle()
	var wan_jia: Node2D = chuan.wan_jia
	if wan_jia == null or chuan.si_le:
		return
	var cha: Vector2 = wan_jia.global_position - chuan.global_position
	var ju_li := cha.length()
	if ju_li < chuan.MAO_NEI_BAN_JING or ju_li > chuan.MAO_WAI_BAN_JING:
		return
	if absf(rad_to_deg(wrapf(cha.angle() - chuan._mao_fang.angle(), -PI, PI))) > chuan.MAO_JIAO_DU * 0.5:
		return
	var shang: float = (chuan.MAO_SHANG_HAI + wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
			* chuan._shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
	wan_jia.shou_dao_yao_ji(shang, chuan)
	# 命中衔接：玩家位置补一枚主题色受击特效
	chuan._ran_te_jie(&"fb_shou_ji", wan_jia.global_position, 160.0)
	wan_jia.tui_kai(cha, chuan.MAO_TUI_KAI, chuan.MAO_TUI_KAI_SHI_CHANG)
	chuan._mao_ming_zhong = true
	# 批次25（需求6）：船锚横扫命中判定加入 NPC 组——扇形内的 NPC（非首领）同样受击，
	# 伤害走「对玩家同款公式」，体型项用该 NPC 当前 tixing（鲸鲨不在此口径内，走既有通道）
	for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		var cha_n: Vector2 = npc.global_position - chuan.global_position
		var ju_li_n := cha_n.length()
		if ju_li_n < chuan.MAO_NEI_BAN_JING or ju_li_n > chuan.MAO_WAI_BAN_JING:
			continue
		if absf(rad_to_deg(wrapf(cha_n.angle() - chuan._mao_fang.angle(), -PI, PI))) > chuan.MAO_JIAO_DU * 0.5:
			continue
		npc.shou_dao_yao_ji((chuan.MAO_SHANG_HAI + npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
				* chuan._shang_hai_bei(), chuan)


func kai_shi_tan_zhao() -> void:
	# 无伤害，只减速：指向玩家此刻的位置，扫 0.6 秒 + 0.4 秒残留
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	var cha: Vector2 = mu.global_position - chuan.global_position
	chuan._tan_zhao_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.DOWN
	chuan._tan_zhao_jin_xing = true
	chuan._tan_zhao_sheng_yu = chuan.TAN_ZHAO_SHI_CHANG
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(0.9)
	chuan.queue_redraw()
	# 批次 18 探照灯贴图：锥尖朝左、pivot 左中、横向直排 → 旋转 = 扫描角本身（不再 +90°）；
	# 光锥是循环贴图，按扫描时长（含残留）定时淡出；30% 轻染保留图内钢青高光
	var tan_fx := TeXiaoKu.bo_ming(&"chuan_tan_zhao", chuan.get_parent(), chuan.global_position,
			chuan.TAN_ZHAO_CHANG * 0.8, {"chi_xu": chuan.TAN_ZHAO_SHI_CHANG + chuan.TAN_ZHAO_CAN_LIU,
			&"mian_cd": true})
	if tan_fx != null:
		tan_fx.rotation = chuan._tan_zhao_fang.angle()
		tan_fx.modulate = Color.WHITE.lerp(chuan.ti_se(), 0.3)


func _geng_xin_tan_zhao(delta: float) -> void:
	if not chuan._tan_zhao_jin_xing:
		return
	chuan._tan_zhao_sheng_yu = maxf(0.0, chuan._tan_zhao_sheng_yu - delta)
	var wan_jia: Node2D = chuan.wan_jia
	if wan_jia != null and _zai_tan_zhao_nei(wan_jia.global_position):
		wan_jia.jia_wai_bu_jian_su(chuan.TAN_ZHAO_JIAN_SU_BEI, chuan.TAN_ZHAO_CAN_LIU)
	chuan.queue_redraw()
	if chuan._tan_zhao_sheng_yu <= 0.0:
		chuan._tan_zhao_jin_xing = false
		chuan.queue_redraw()


func _zai_tan_zhao_nei(dian: Vector2) -> bool:
	var cha := dian - chuan.global_position
	if cha.length() > chuan.TAN_ZHAO_CHANG:
		return false
	return absf(rad_to_deg(wrapf(cha.angle() - chuan._tan_zhao_fang.angle(), -PI, PI))) <= chuan.TAN_ZHAO_BAN_JIAO
