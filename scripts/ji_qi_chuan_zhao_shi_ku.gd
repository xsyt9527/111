class_name JiQiChuanZhaoShiKu
extends RefCounted
# 船招式库（批次 82 武器库第一刀，2026-12-14 从 ji_qi_chuan.gd 分权；批次 83 二/三刀续搬）：
# 深水炸弹 / 船锚横扫 / 探照灯扫描 / 鱼叉齐射 / 渔网 / 追踪导弹 /
# 舰载机编队俯冲 / 反潜声呐爆波 / 电磁脉冲 / 轨道打击——每族「施放 _kai_shi_X + 每帧 _geng_xin_X + 结算 _jie_suan_X」。
# 行为在组件、弹道/演出状态在船（_zha_dan_*/_mao_*/_tan_zhao_*/_yu_chas/_wang_*/_dao_dan_*/
# _ji_ji_*/_sheng_na_*/_dian_mai_*/_gui_dao_* 被 _draw 每帧读、测试直读，留船体），
# 组件经反向引用 `chuan` 读写；船的调度（_on_gong_ji_timeout/_ke_xuan_zhao/_hou_xuan）与
# 出招演出帮手（_mu_biao/_zhan_yong/_bo_qian_yao/_bo_zhao_te_xiao/_ran_te_jie/_shang_hai_bei/
# _jing_sha_huo）留船体。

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


# ---- 鱼叉齐射（批次 83 武器库第二刀，从 ji_qi_chuan.gd 分权）----

func _kai_shi_yu_cha() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(0.7)
	for i in range(chuan.YU_CHA_SHU):
		if chuan.si_le:
			return
		if i > 0:
			await chuan.get_tree().create_timer(chuan.YU_CHA_JIAN_GE).timeout
			if chuan.si_le:
				return
		_fa_yi_fa(mu)


func _fa_yi_fa(mu: Node2D) -> void:
	# 预判：朝目标当前位置 + 0.15 秒速度；三发按 -10°/0°/+10° 散开
	var mu_dian := mu.global_position
	if mu is Yu:
		var you: Yu = mu
		mu_dian += Vector2.RIGHT.rotated(you.dang_qian_jiao) * you.dang_qian_su_du * chuan.YU_CHA_ZHUAN_BEI
	var ji_xian := (mu_dian - chuan.global_position).angle()
	# v2 鱼叉齐射：每轮一支钢灰箭影从船体射出，朝向预判角；尺寸固定（弹道本体）
	# 特效衔接：主题色染箭影 + 弹口补一枚同色小火花
	var cha_fx: Node2D = chuan._ran_te_jie(&"chuan_yu_cha",
			chuan.global_position + Vector2.RIGHT.rotated(ji_xian) * 120.0, 220.0)
	if cha_fx != null:
		cha_fx.rotation = ji_xian
	chuan._ran_te_jie(&"fb_fan_shang", chuan.global_position + Vector2.RIGHT.rotated(ji_xian) * 130.0, 80.0)
	for pian in [-chuan.YU_CHA_PIAN_JIAO, 0.0, chuan.YU_CHA_PIAN_JIAO]:
		chuan._yu_chas.append({
			"pos": chuan.global_position,
			"fang": Vector2.RIGHT.rotated(ji_xian + deg_to_rad(pian)),
			"fei": 0.0,
		})
	chuan.queue_redraw()


func _geng_xin_yu_chas(delta: float) -> void:
	if chuan._yu_chas.is_empty():
		return
	# G：磁场护壁期间，落进磁场圈的鱼叉偏转失效（逐发判位置：圈外照飞，不是全局清空）
	var huo_zhe: Array[Dictionary] = []
	for cha in chuan._yu_chas:
		var pos: Vector2 = cha["pos"] + (cha["fang"] as Vector2) * chuan.YU_CHA_SU_DU * delta
		cha["pos"] = pos
		cha["fei"] = float(cha["fei"]) + chuan.YU_CHA_SU_DU * delta
		if float(cha["fei"]) > chuan.YU_CHA_SHE_CHENG:
			continue
		if chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) and chuan.wan_jia.zhuan_shu_pi_bi_dan_dao(pos):
			chuan._cha_ming_zhong = true
			continue
		if chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) \
				and pos.distance_to(chuan.wan_jia.global_position) <= chuan.YU_CHA_BAN_JING:
			var shang: float = (chuan.YU_CHA_SHANG_HAI + chuan.wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei() * chuan.wan_jia.zhuan_shu_chuan_shang_hai_bei()
			chuan.wan_jia.shou_dao_yao_ji(shang, chuan)
			chuan._cha_ming_zhong = true
			continue
		if chuan._jing_sha_huo() and pos.distance_to(chuan.jing_sha.global_position) <= chuan.YU_CHA_BAN_JING * 2.0:
			chuan.jing_sha.shou_dao_yao_ji(chuan.YU_CHA_SHANG_HAI, chuan)
			chuan._cha_ming_zhong = true
			continue
		# 批次25（需求6）：鱼叉命中判定加入 NPC 组（非首领）——体型项用该 NPC 当前 tixing，
		# 伤害走「对玩家同款公式」；命中同样标记「下一拍不出船锚」，叉身当靶消耗
		var zha_zhong_npc := false
		for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
			if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
				continue
			if pos.distance_to(npc.global_position) <= chuan.YU_CHA_BAN_JING:
				npc.shou_dao_yao_ji((chuan.YU_CHA_SHANG_HAI \
						+ npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) * chuan._shang_hai_bei(), chuan)
				chuan._cha_ming_zhong = true
				zha_zhong_npc = true
				break
		if zha_zhong_npc:
			continue
		huo_zhe.append(cha)
	chuan._yu_chas = huo_zhe
	chuan.queue_redraw()


# ---- 渔网（渔网机械船专属，批次 83 第二刀分权）----

func _kai_shi_yu_wang() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	var dian := mu.global_position
	if mu is Yu:
		# 预判落网：按目标当前速度外推 WANG_YU_CE 秒
		var you: Yu = mu
		dian += Vector2.RIGHT.rotated(you.dang_qian_jiao) * you.dang_qian_su_du * chuan.WANG_YU_CE
	chuan._wang_dian = dian
	chuan._wang_jin_xing = true
	chuan._wang_sheng_yu = chuan.WANG_YU_JING
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	# 批次 18 渔网贴图本体：落网→收网一次性（8 帧 @12fps ≈ 0.67s ≈ 预警 0.7s，动画收紧
	# 正好压在收网结算上），直径 = 网罩判定圈；_draw 的预警圈保留（判定可读层），
	# 收网结算的 fb_lian_suo 连锁脉冲保留为错峰增强层
	chuan._ran_te_jie(&"chuan_yu_wang", dian, chuan.WANG_BAN_JING * 2.0)
	chuan._zhan_yong(0.9)
	chuan.queue_redraw()


func _geng_xin_yu_wang(delta: float) -> void:
	if not chuan._wang_jin_xing:
		return
	chuan._wang_sheng_yu -= delta
	chuan.queue_redraw()
	if chuan._wang_sheng_yu <= 0.0:
		_jie_suan_yu_wang()


func _jie_suan_yu_wang() -> void:
	# 收网：圈内玩家被罩住 → 伤害 + 强制失控 WANG_KONG_ZHI 秒；圈外无事
	# 磁场护壁契约：网心落进磁场圈同样偏转失效（与深水炸弹同口径）
	chuan._wang_jin_xing = false
	chuan._wang_can_liu = 0.55
	chuan.queue_redraw()
	# 特效衔接：网心连锁脉冲（主判定圈 → 二级连锁纹）
	chuan._ran_te_jie(&"fb_lian_suo", chuan._wang_dian, chuan.WANG_BAN_JING * 1.6)
	if chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) \
			and chuan.wan_jia.global_position.distance_to(chuan._wang_dian) <= chuan.WANG_BAN_JING:
		if not chuan.wan_jia.zhuan_shu_pi_bi_dan_dao(chuan._wang_dian):
			var shang: float = (chuan.WANG_SHANG_HAI + chuan.wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei() * chuan.wan_jia.zhuan_shu_chuan_shang_hai_bei()
			chuan.wan_jia.shou_dao_yao_ji(shang, chuan)
			ZhangBen.qiang_zhi_kong_zhi(chuan.WANG_KONG_ZHI)
			# 命中反馈：玩家位置补一枚主题色受击特效（衔接第 3 层）
			chuan._ran_te_jie(&"fb_shou_ji", chuan.wan_jia.global_position, 160.0)
	# 批次25（需求6）：渔网罩杀并入 NPC 组——圈内 NPC（非首领）按玩家同款公式吃伤害；
	# 「罩杀捕获」最小实现：造成伤害即可（同化吞口由 NPC 自身受击链走，网不真吞）
	for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		if npc.global_position.distance_to(chuan._wang_dian) <= chuan.WANG_BAN_JING:
			npc.shou_dao_yao_ji((chuan.WANG_SHANG_HAI + npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei(), chuan)


# ---- 追踪导弹（导弹战舰专属，批次 83 第二刀分权）----

func _kai_shi_dao_dan() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(1.0)
	chuan._dao_dan_ci += 1
	var ci: int = chuan._dao_dan_ci
	for i in range(chuan.DAO_DAN_SHU):
		if chuan.si_le or ci != chuan._dao_dan_ci:
			return
		if i > 0:
			await chuan.get_tree().create_timer(chuan.DAO_DAN_JIAN_GE).timeout
			if chuan.si_le or ci != chuan._dao_dan_ci:
				return
		_fa_yi_mei_dao_dan()


func _fa_yi_mei_dao_dan() -> void:
	# 从船腹朝目标方向发射一枚（批次25：目标 = 体型最大者）；转向受限的追踪在 _geng_xin_dao_dans 里逐帧算
	var mu: Node2D = chuan._mu_biao()
	var qi_dian := chuan.global_position + Vector2(0, 60.0)
	var fang := Vector2.RIGHT
	if mu != null and is_instance_valid(mu):
		fang = (mu.global_position - qi_dian).normalized()
	var dan := {
		"pos": qi_dian,
		"fang": fang,
		"sheng": chuan.DAO_DAN_SHOU_MING,
	}
	# 批次 18 弹体贴图本体：推进循环（chi_xu=0 → 播放层不自动自毁），弹头朝右、
	# 旋转跟弹道角；贴图在 _geng_xin_dao_dans 里逐帧随弹道同步，
	# 命中/偏转/寿命到/沉没时经 _hui_shou_dan_tie 手动回收
	var dan_tie: Node2D = TeXiaoKu.bo_ming(&"chuan_dao_dan", chuan.get_parent(), qi_dian,
			chuan.DAO_DAN_TIE_KUAN, {&"mian_cd": true})
	if dan_tie != null:
		dan_tie.rotation = fang.angle()
		dan["tie"] = dan_tie
	chuan._dao_dans.append(dan)
	# 发射衔接：弹口一枚主题色小火花
	chuan._ran_te_jie(&"fb_fan_shang", qi_dian, 90.0)
	chuan.queue_redraw()


func _geng_xin_dao_dans(delta: float) -> void:
	if chuan._dao_dans.is_empty():
		return
	var huo_zhe: Array[Dictionary] = []
	for dan in chuan._dao_dans:
		var pos: Vector2 = dan["pos"]
		var fang: Vector2 = dan["fang"]
		dan["sheng"] = float(dan["sheng"]) - delta
		if float(dan["sheng"]) <= 0.0:
			_hui_shou_dan_tie(dan)
			continue
		# 追踪：朝目标有限转向（批次25：目标 = 体型最大者，通常仍是玩家；每秒 DAO_DAN_ZHUAN_XIANG 弧度，甩得开）
		var zhui: Node2D = chuan._mu_biao()
		if zhui != null and is_instance_valid(zhui):
			var xiang := (zhui.global_position - pos).angle()
			var cha := wrapf(xiang - fang.angle(), -PI, PI)
			fang = fang.rotated(clampf(cha, -chuan.DAO_DAN_ZHUAN_XIANG * delta,
					chuan.DAO_DAN_ZHUAN_XIANG * delta))
		pos += fang * chuan.DAO_DAN_SU_DU * delta
		dan["pos"] = pos
		dan["fang"] = fang
		# 批次 18：弹体贴图逐帧随弹道（位置+朝向），贴图本体替代原程序绘制弹体
		var tie_v: Variant = dan.get("tie")
		if tie_v is Node2D and is_instance_valid(tie_v):
			(tie_v as Node2D).global_position = pos
			(tie_v as Node2D).rotation = fang.angle()
		# G 磁场护壁：飞进磁场圈的导弹当场偏转失效（主题色小火花收尾）
		if chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) and chuan.wan_jia.zhuan_shu_pi_bi_dan_dao(pos):
			_hui_shou_dan_tie(dan)
			chuan._ran_te_jie(&"fb_fan_shang", pos, 70.0)
			continue
		# 命中玩家：爆炸 AoE 结算
		if chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) \
				and pos.distance_to(chuan.wan_jia.global_position) <= chuan.DAO_DAN_BAN_JING:
			_hui_shou_dan_tie(dan)
			_bao_zha_dao_dan(pos)
			continue
		# 鲸鲨兜底：撞到鲸鲨也炸（伤害照旧走 jing_sha 契约）
		if chuan._jing_sha_huo() and pos.distance_to(chuan.jing_sha.global_position) <= chuan.DAO_DAN_BAN_JING * 2.0:
			_hui_shou_dan_tie(dan)
			chuan.jing_sha.shou_dao_yao_ji(chuan.DAO_DAN_SHANG_HAI, chuan)
			_bao_zha_dao_dan(pos, false)
			continue
		# 批次25（需求6）：导弹命中判定加入 NPC 组（非首领）——弹点直接炸，
		# 体型项用该 NPC 当前 tixing，伤害走「对玩家同款公式」
		var zha_zhong_npc := false
		for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
			if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
				continue
			if pos.distance_to(npc.global_position) <= chuan.DAO_DAN_BAN_JING:
				_hui_shou_dan_tie(dan)
				npc.shou_dao_yao_ji((chuan.DAO_DAN_SHANG_HAI \
						+ npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) * chuan._shang_hai_bei(), chuan)
				_bao_zha_dao_dan(pos, false)
				zha_zhong_npc = true
				break
		if zha_zhong_npc:
			continue
		huo_zhe.append(dan)
	chuan._dao_dans = huo_zhe
	chuan.queue_redraw()


func _hui_shou_dan_tie(dan: Dictionary) -> void:
	# 批次 18：回收弹体贴图——chuan_dao_dan 是推进循环（chi_xu=0 播放层不自动自毁），
	# 弹体消失（命中/偏转/寿命到/船沉）时贴图必须跟着收，否则泄漏常驻
	var tie_v: Variant = dan.get("tie")
	if tie_v is Node2D and is_instance_valid(tie_v):
		(tie_v as Node2D).queue_free()


func _bao_zha_dao_dan(pos: Vector2, ji_wan_jia := true) -> void:
	# 导弹爆炸：弹点 AoE；特效衔接 = 弹体爆炸 → 二层冲击环
	chuan._ran_te_jie(&"chuan_zha_dan", pos, chuan.DAO_DAN_BAO_BAN_JING * 2.0)
	chuan._ran_te_jie(&"fb_bao_lie", pos, chuan.DAO_DAN_BAO_BAN_JING * 1.6)
	if ji_wan_jia and chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) \
			and pos.distance_to(chuan.wan_jia.global_position) <= chuan.DAO_DAN_BAO_BAN_JING:
		if not chuan.wan_jia.zhuan_shu_pi_bi_dan_dao(pos):
			var shang: float = (chuan.DAO_DAN_SHANG_HAI + chuan.wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei() * chuan.wan_jia.zhuan_shu_chuan_shang_hai_bei()
			chuan.wan_jia.shou_dao_yao_ji(shang, chuan)


# ---- 舰载机编队俯冲（航母专属，批次 83 武器库第三刀分权）----

func _kai_shi_ji_zai_ji() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	# 走廊：穿过目标当前位置，方向取「目标 − 船」——机群从船侧翼斜插过来
	var cha: Vector2 = mu.global_position - chuan.global_position
	chuan._ji_ji_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.RIGHT
	chuan._ji_ji_qi_dian = mu.global_position - chuan._ji_ji_fang * chuan.JI_JI_CHANG * 0.5
	chuan._ji_ji_jin_xing = true
	chuan._ji_ji_sheng_yu = chuan.JI_JI_YU_JING
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(1.9)
	chuan._ji_ji_ci += 1
	var ci: int = chuan._ji_ji_ci
	chuan.queue_redraw()
	await chuan.get_tree().create_timer(chuan.JI_JI_YU_JING).timeout
	if chuan.si_le or ci != chuan._ji_ji_ci:
		return
	for i in range(chuan.JI_JI_SHU):
		if chuan.si_le or ci != chuan._ji_ji_ci:
			return
		if i > 0:
			await chuan.get_tree().create_timer(chuan.JI_JI_JIAN_GE).timeout
			if chuan.si_le or ci != chuan._ji_ji_ci:
				return
		_ji_ji_yi_jia_ci(i)
	chuan._ji_ji_jin_xing = false
	chuan.queue_redraw()


func _ji_ji_yi_jia_ci(ci: int) -> void:
	# 一架次：机影沿走廊掠过（v2 舰载机节点摆在走廊中段、转角对准俯冲方向），
	# 编队横向错位让三机有纵深；机过即结算走廊内玩家一次（三架次最多三口）
	var pian: float = (float(ci) - float(chuan.JI_JI_SHU - 1) * 0.5) * 46.0
	var zhong_dian: Vector2 = chuan._ji_ji_qi_dian + chuan._ji_ji_fang * chuan.JI_JI_CHANG * 0.5 \
			+ chuan._ji_ji_fang.orthogonal() * pian
	var ji_fx: Node2D = chuan._ran_te_jie(&"chuan_ji_zai_ji", zhong_dian, 320.0)
	if ji_fx != null:
		# 批次 18 贴图素材沿 -45° 对角穿越（机影从左下入、右上出），
		# 节点旋转 = 走廊角 + 45° 才能让机影航迹对准俯冲方向
		ji_fx.rotation = chuan._ji_ji_fang.angle() + PI * 0.25
	chuan._ran_te_jie(&"fb_fan_shang", zhong_dian - chuan._ji_ji_fang * 160.0, 90.0)
	var wan_jia: Node2D = chuan.wan_jia
	if wan_jia != null and is_instance_valid(wan_jia):
		var dian := wan_jia.global_position
		if _dian_zai_zou_lang(dian) and not wan_jia.zhuan_shu_pi_bi_dan_dao(dian):
			var shang: float = (chuan.JI_JI_SHANG_HAI + wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, chuan)
			chuan._ran_te_jie(&"fb_shou_ji", dian, 160.0)
	# 批次25（需求6）：舰载机走廊命中判定加入 NPC 组（非首领）——走廊内 NPC 同样受击，
	# 伤害走「对玩家同款公式」，体型项用该 NPC 当前 tixing
	for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		if _dian_zai_zou_lang(npc.global_position):
			npc.shou_dao_yao_ji((chuan.JI_JI_SHANG_HAI + npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei(), chuan)


func _dian_zai_zou_lang(dian: Vector2) -> bool:
	# 走廊判定：沿线投影落在走廊内 + 垂距不超过半宽
	var cha: Vector2 = dian - chuan._ji_ji_qi_dian
	var t: float = cha.dot(chuan._ji_ji_fang)
	if t < 0.0 or t > chuan.JI_JI_CHANG:
		return false
	return absf(cha.cross(chuan._ji_ji_fang)) <= chuan.JI_JI_BAN_KUAN


func _geng_xin_ji_zai_ji(delta: float) -> void:
	# 只喂预警倒计时（走廊渐亮）；架次起飞与伤害都在协程里走
	if chuan._ji_ji_jin_xing and chuan._ji_ji_sheng_yu > 0.0:
		chuan._ji_ji_sheng_yu = maxf(0.0, chuan._ji_ji_sheng_yu - delta)
		chuan.queue_redraw()


# ---- 反潜声呐爆波（航母专属·控制，批次 83 第三刀分权）----

func _kai_shi_sheng_na() -> void:
	chuan._zheng_zai_chu_zhao = true
	chuan._sheng_na_jin_xing = true
	chuan._sheng_na_ban_jing = chuan.SHENG_NA_QI_BAN
	chuan._sheng_na_ming_zhong = false
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(1.2)
	# v2 声呐起手：船心三圈声呐脉冲；外扩波环本体由 _draw 画（判定与视觉同源）
	chuan._ran_te_jie(&"chuan_sheng_na", chuan.global_position, 260.0)
	chuan.queue_redraw()


func _geng_xin_sheng_na(delta: float) -> void:
	if not chuan._sheng_na_jin_xing:
		return
	chuan._sheng_na_ban_jing += chuan.SHENG_NA_SU_DU * delta
	chuan.queue_redraw()
	# 波前扫过玩家：减速残留 + 沿径向推开（无伤害控制招，受击保护专用）
	# 磁场护壁契约：圈内免推免减速（与深水炸弹/渔网同口径）
	if not chuan._sheng_na_ming_zhong and chuan.wan_jia != null and is_instance_valid(chuan.wan_jia):
		var cha: Vector2 = chuan.wan_jia.global_position - chuan.global_position
		if absf(cha.length() - chuan._sheng_na_ban_jing) <= chuan.SHENG_NA_DAI:
			chuan._sheng_na_ming_zhong = true
			if not chuan.wan_jia.zhuan_shu_pi_bi_dan_dao(chuan.wan_jia.global_position):
				chuan.wan_jia.jia_wai_bu_jian_su(chuan.SHENG_NA_JIAN_SU_BEI, chuan.SHENG_NA_CAN_LIU)
				chuan.wan_jia.tui_kai(cha, chuan.SHENG_NA_TUI, 0.3)
				chuan._ran_te_jie(&"fb_shou_ji", chuan.wan_jia.global_position, 160.0)
	if chuan._sheng_na_ban_jing >= chuan.SHENG_NA_ZUI_DA:
		chuan._sheng_na_jin_xing = false
		chuan.queue_redraw()


# ---- 电磁脉冲（第五艘·猎杀舰专属·伤害+冷却压制，批次 83 第三刀分权）----

func _kai_shi_dian_mai() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	chuan._dian_mai_jin_xing = true
	chuan._dian_mai_dian = mu.global_position  # 预警圈锁定目标当前位置（渔网同款：玩家有时间游出去）
	chuan._dian_mai_sheng_yu = chuan.DIAN_MAI_YU_JING
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(chuan.DIAN_MAI_YU_JING + 0.4)
	chuan._dian_mai_ci += 1
	var ci: int = chuan._dian_mai_ci
	chuan.queue_redraw()
	await chuan.get_tree().create_timer(chuan.DIAN_MAI_YU_JING).timeout
	if chuan.si_le or ci != chuan._dian_mai_ci:
		return
	_jie_suan_dian_mai()
	chuan._dian_mai_jin_xing = false
	chuan.queue_redraw()


func _jie_suan_dian_mai() -> void:
	# 闪爆：圈内玩家吃范围伤害 + 主动技能冷却 ×2 冻结窗口（最小口径：半速倒数 3 秒）；
	# NPC 同口径吃伤害（NPC 没有冷却表可冻，批次 25 同款只结算）
	chuan._dian_mai_bao_sheng_yu = 0.35
	# 批次 32：电磁脉冲主体层换 v2 贴图（环状 EMP 波一次性播完，直径 = 判定圈）；
	# CHUAN_KU 豁免分支不染色不削弱（图内自带深渊金）；fb_* 命中增强层 ×0.6 照旧，
	# _draw 的预警圈/闪爆金环余辉保留（判定可读层不动）
	chuan._ran_te_jie(&"chuan_dian_mai_chong_ji", chuan._dian_mai_dian, chuan.DIAN_MAI_BAN_JING * 2.0)
	chuan._ran_te_jie(&"fb_bao_lie", chuan._dian_mai_dian, chuan.DIAN_MAI_BAN_JING * 0.9)
	if chuan.wan_jia != null and is_instance_valid(chuan.wan_jia) \
			and chuan._dian_mai_dian.distance_to(chuan.wan_jia.global_position) <= chuan.DIAN_MAI_BAN_JING \
			and not chuan.wan_jia.zhuan_shu_pi_bi_dan_dao(chuan._dian_mai_dian):
		var shang: float = (chuan.DIAN_MAI_SHANG_HAI + chuan.wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
				* chuan._shang_hai_bei() * chuan.wan_jia.zhuan_shu_chuan_shang_hai_bei()
		chuan.wan_jia.shou_dao_yao_ji(shang, chuan)
		chuan.wan_jia.jia_dian_mai_chong_ji(chuan.DIAN_MAI_DONG_JIE)
		chuan._ran_te_jie(&"fb_shou_ji", chuan.wan_jia.global_position, 160.0)
	for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
		if npc == chuan or not is_instance_valid(npc) or bool(npc.get("si_le")):
			continue
		if npc.global_position.distance_to(chuan._dian_mai_dian) > chuan.DIAN_MAI_BAN_JING:
			continue
		if bool(npc.get("shi_boss")):
			npc.shou_dao_yao_ji(chuan.DIAN_MAI_SHANG_HAI, chuan)
		else:
			npc.shou_dao_yao_ji((chuan.DIAN_MAI_SHANG_HAI \
					+ npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) * chuan._shang_hai_bei(), chuan)


func _geng_xin_dian_mai(delta: float) -> void:
	# 预警圈渐亮 + 闪爆余辉（判定与视觉同源）
	if chuan._dian_mai_jin_xing and chuan._dian_mai_sheng_yu > 0.0:
		chuan._dian_mai_sheng_yu = maxf(0.0, chuan._dian_mai_sheng_yu - delta)
		chuan.queue_redraw()
	if chuan._dian_mai_bao_sheng_yu > 0.0:
		chuan._dian_mai_bao_sheng_yu = maxf(0.0, chuan._dian_mai_bao_sheng_yu - delta)
		chuan.queue_redraw()


# ---- 轨道打击（第五艘·猎杀舰专属·横贯走廊激光扫射，批次 83 第三刀分权）----

func _kai_shi_gui_dao() -> void:
	var mu: Node2D = chuan._mu_biao()
	if mu == null:
		return
	chuan._zheng_zai_chu_zhao = true
	# 走廊：穿过目标当前位置，方向取「目标 − 船」（舰载机同源口径，激光从船侧轨道炮扫出）
	var cha: Vector2 = mu.global_position - chuan.global_position
	chuan._gui_dao_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.RIGHT
	chuan._gui_dao_qi_dian = mu.global_position - chuan._gui_dao_fang * chuan.GUI_DAO_CHANG * 0.5
	chuan._gui_dao_jin_xing = true
	chuan._gui_dao_sheng_yu = chuan.GUI_DAO_YU_JING
	chuan._gui_dao_sao_sheng_yu = 0.0
	chuan._bo_qian_yao()
	chuan._bo_zhao_te_xiao()
	chuan._zhan_yong(chuan.GUI_DAO_YU_JING + chuan.GUI_DAO_SAO_SHI_CHANG + 0.4)
	chuan._gui_dao_ci += 1
	var ci: int = chuan._gui_dao_ci
	chuan.queue_redraw()
	await chuan.get_tree().create_timer(chuan.GUI_DAO_YU_JING).timeout
	if chuan.si_le or ci != chuan._gui_dao_ci:
		return
	_jie_suan_gui_dao()  # 两段式：预警红线 0.8 秒 → 光柱起扫瞬间结算（船锚同口径）
	chuan._gui_dao_sao_sheng_yu = chuan.GUI_DAO_SAO_SHI_CHANG
	await chuan.get_tree().create_timer(chuan.GUI_DAO_SAO_SHI_CHANG).timeout
	if chuan.si_le or ci != chuan._gui_dao_ci:
		return
	chuan._gui_dao_jin_xing = false
	chuan._gui_dao_sao_sheng_yu = 0.0
	chuan.queue_redraw()


func _jie_suan_gui_dao() -> void:
	# 光柱扫过：走廊内玩家/NPC 各结算一次（伤害在起扫瞬间定死，扫过 0.6 秒纯演出）
	chuan._ran_te_jie(&"dian_gan_ming_zhong", chuan.global_position, 200.0)  # 轨道炮起爆电光（×0.6 增强层）
	# 批次 32：光柱主体层换 v2 贴图（10 帧 @15fps ≈0.67s ≈ 扫过窗口，一次性自然收尾）——
	# 播在走廊中点、按走廊方向旋转对齐（图内光柱水平朝右画，引擎侧 jiao 全向旋转），
	# 可见宽 = 走廊全长（贴图豁免船色染色，图内自带深渊金）；_draw 预警红线/金柱渐隐保留
	var zhong_dian: Vector2 = chuan._gui_dao_qi_dian + chuan._gui_dao_fang * chuan.GUI_DAO_CHANG * 0.5
	chuan._ran_te_jie(&"chuan_gui_dao_da_ji", zhong_dian, chuan.GUI_DAO_CHANG,
			{"jiao": chuan._gui_dao_fang.angle()})
	var wan_jia: Node2D = chuan.wan_jia
	if wan_jia != null and is_instance_valid(wan_jia):
		var dian := wan_jia.global_position
		if _dian_zai_gui_dao(dian) and not wan_jia.zhuan_shu_pi_bi_dan_dao(dian):
			var shang: float = (chuan.GUI_DAO_SHANG_HAI + wan_jia.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* chuan._shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, chuan)
			chuan._ran_te_jie(&"fb_shou_ji", dian, 160.0)
	for npc in chuan.get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		if _dian_zai_gui_dao(npc.global_position):
			npc.shou_dao_yao_ji((chuan.GUI_DAO_SHANG_HAI \
					+ npc.tixing * chuan.WAN_JIA_TI_XING_SHANG_HAI_BI) * chuan._shang_hai_bei(), chuan)


func _dian_zai_gui_dao(dian: Vector2) -> bool:
	# 走廊判定：沿线投影落在走廊内 + 垂距不超过半宽（_dian_zai_zou_lang 同款）
	var cha: Vector2 = dian - chuan._gui_dao_qi_dian
	var t: float = cha.dot(chuan._gui_dao_fang)
	if t < 0.0 or t > chuan.GUI_DAO_CHANG:
		return false
	return absf(cha.cross(chuan._gui_dao_fang)) <= chuan.GUI_DAO_BAN_KUAN


func _geng_xin_gui_dao(delta: float) -> void:
	# 只喂两段演出时钟：预警红线渐亮 / 光柱扫过渐隐
	if chuan._gui_dao_jin_xing and chuan._gui_dao_sheng_yu > 0.0:
		chuan._gui_dao_sheng_yu = maxf(0.0, chuan._gui_dao_sheng_yu - delta)
	if chuan._gui_dao_sao_sheng_yu > 0.0:
		chuan._gui_dao_sao_sheng_yu = maxf(0.0, chuan._gui_dao_sao_sheng_yu - delta)
	if chuan._gui_dao_jin_xing:
		chuan.queue_redraw()
