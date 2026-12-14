class_name YuZhuanShuKu
extends RefCounted
# 进化专属技库·可控技族（批次 84 第一刀，2026-12-14 从 yu.gd 分权）：
# 放电 / 极速突进 / 冲撞穿刺施放 / 弱点洞察 / 潜伏突袭 / 逆流闪避 / 漩涡 /
# 狂暴撕咬 / 硬壳护体 / 诱饵气泡 / 血腥狂热（施放）+ 血腥回体型钩子 _xue_xing_hui。
# 行为在组件、窗口/倍率状态在鱼（_fang_dian_tun_chuang/_su_du_*/_chong_zhuang_*/_ruo_dian_*/
# _ni_liu_*/_xuan_wo_*/_kuang_bao_*/_ying_ke_*/_xue_xing_* 被 _process/_draw/咬击链每帧读，
# 且 ce_chi_huo_da_zhao 直读 _fang_dian_tun_chuang，留鱼体）；组件经反向引用 `yu` 读写。
# 留鱼体：调度分派（shi_fang_zhu_dong）、嘴尖几何 zui_jian_dian、冲撞每帧 _chong_zhuang、
# 帮手（ji_neng_ban_jing/_dian_xi_*/_kong_fan_gu_ding_shang/di_ren_lie/_fu_zhu_*/_chao_xiang_fang/ti_chang）。

var yu: Node2D = null  # 反向引用玩家鱼（yu.gd 在 _init 注入；门面 _jie 幂等补注）


func _shi_fang_fang_dian(neng: NengLi, dang: int) -> void:
	# 放电麻痹：以玩家为圆心，半径内所有敌人叠电麻条；主值 100 = 一次满条 → 失控 2 秒
	# 只打别人，不电自己——玩家的电鳗能力是猎人技能
	# 鸣雷鳞：范围 +30%、电麻 +25%（两条都只在这张被动持有生效）
	var ban: float = yu.ji_neng_ban_jing(neng, dang, 0.5) * yu._dian_xi_fan_bei()
	var liang: float = neng.shu_zhi * yu._dian_xi_ji_bei()
	for mu in yu.di_ren_lie():
		if yu.global_position.distance_to(mu.global_position) > ban:
			continue
		if mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", liang, true)  # 批次 42：玩家施加的控制，时长吃「冰渊之握」加成
		yu._kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——体型上限×0.2，无视敌人大小
	# 帮吃（2026-11-28）：电晕的鱼浑身发软——和失控同一时长的窗口里，进嘴圈直接整吞（不看体型门槛）
	yu._fang_dian_tun_chuang = ZhangBen.YUN_XUAN_SHI_CHANG
	yu._dian_ma_biao_xian = 0.15  # 闪蓝 0.15 秒（表现层，_process 里读）
	# v2：电圈直径 = 实际判定直径（ban 已含体型缩放与鸣雷鳞加成）；批次 11：旧像素电圈回退退役
	TeXiaoKu.bo_ming(&"jn_fang_dian_ma_bi", yu.get_parent(), yu.global_position, ban * 2.0)  # 批次27：本体层换序列帧贴图
	# 鸣雷鳞（被动）：电系施放时鳞间电场亮一圈——范围/积累加成的可见凭证（TASK-032）
	if yu._dian_xi_fan_bei() > 1.0:
		TeXiaoKu.bo_bei_dong(&"ming_lei_lin", yu)


func _shi_fang_ji_su(neng: NengLi) -> void:
	# 极速突进：0.8 秒内目标速度 ×2；转向仍按体型，不锁方向
	yu._su_du_bei_lv = maxf(1.0, neng.shu_zhi)
	yu._su_du_sheng_yu = maxf(0.01, neng.chi_xu)
	if yu.fang_xiang != Vector2.ZERO:
		yu.dang_qian_su_du = maxf(yu.dang_qian_su_du, yu.yidong_sudu * yu._su_du_bei_lv)
	# 极速突进：青白冲刺条沿朝向甩出，长度跟当前体长（jiao 全向：#22 同族，不再只有左右镜像）
	var fang: Vector2 = yu.fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(yu.dang_qian_jiao)
	TeXiaoKu.bo_ming(&"jn_ji_su_tu_jin", yu.get_parent(),
			yu.global_position + fang.normalized() * yu.ti_chang() * 0.6,
			yu.ti_chang() * 1.5, {"jiao": fang.angle()})


func _shi_fang_chong_zhuang(neng: NengLi) -> void:
	# 蛮力冲撞 / 长矛穿刺：锁死施放瞬间的方向，直线冲刺；每目标只撞一次，不整吞
	var fang: Vector2 = yu.fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(yu.dang_qian_jiao)  # 没按摇杆：沿当前朝向冲
	yu._chong_zhuang_fang = fang.normalized()
	yu._chong_zhuang_su_du = maxf(1.0, neng.fu_shu_zhi)
	yu._chong_zhuang_shang_hai = maxf(0.0, neng.shu_zhi)
	if yu.SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		yu._chong_zhuang_shang_hai *= yu._shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算）
	yu._chong_zhuang_sheng_yu = maxf(0.01, neng.chi_xu)
	yu._chong_zhuang_ming_zhong.clear()
	yu.dang_qian_jiao = yu._chong_zhuang_fang.angle()
	if absf(yu._chong_zhuang_fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = yu._chong_zhuang_fang.x < 0.0
	# 起点走嘴尖 + jiao 全向（#19 长矛突刺 / #22 鱼雷冲刺，2026-11-27）：
	# 位移本体本来就沿冲刺方向，只有特效还钉在水平——现在特效跟位移同向。
	var qi: Vector2 = yu.zui_jian_dian()
	var jiao: float = yu._chong_zhuang_fang.angle()
	if neng.bian_hao == &"yu_lei_chong_ci":
		# 鱼雷冲刺起手：喷焰鱼雷沿冲刺方向轰出（宽度随体长拉长）；长矛穿刺 / 蛮力冲撞不播这套特效
		# 批次 11：旧像素鱼雷回退退役
		TeXiaoKu.bo_ming(&"jn_yu_lei_chong_ci", yu.get_parent(), qi,
				yu.ti_chang() * 1.8, {"jiao": jiao})
	elif neng.bian_hao == &"chang_mao_chuan_ci":
		# 长矛穿刺：钢白矛影沿冲刺方向甩出，长度随体长
		TeXiaoKu.bo_ming(&"jn_chang_mao_chuan_ci", yu.get_parent(), qi,
				yu.ti_chang() * 1.8, {"jiao": jiao})


func _shi_fang_ruo_dian(neng: NengLi, dang: int) -> bool:
	# 弱点洞察：锁定视野半径内「全部」敌人（含首领/机械船），逐个亮出等级；持续期对整组加伤
	# 批次 8 群体（2026-12-01）：原来只锁体型最大 1 个——现在视野内全部锁定
	# 返回 false = 视野里没有敌人：调用方不扣冷却（空放不罚）
	var ban: float = yu.ji_neng_ban_jing(neng, dang, 0.5)
	var lie := []
	var zui_da: Node2D = null
	var zui_da_ti := -1.0
	for lie_mu in yu.di_ren_lie():
		if yu.global_position.distance_to(lie_mu.global_position) > ban:
			continue
		lie.append(lie_mu)
		var ti = lie_mu.get("tixing")
		var mu_ti := float(ti) if ti != null else 0.0
		if mu_ti > zui_da_ti:
			zui_da_ti = mu_ti
			zui_da = lie_mu
	if lie.is_empty():
		return false
	yu._ruo_dian_mu_biao_lie = lie
	yu._ruo_dian_mu_biao = zui_da  # 主目标仍取体型最大（口径不变：显示/老断言都认它）
	yu._ruo_dian_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	yu._ruo_dian_bei_lv = maxf(1.0, neng.dang_zhi(&"shu_zhi", dang) * yu._fu_zhu_bei(neng.bian_hao))  # 批次31：辅助类升级——增益数值每级 ×1.15
	for mu in lie:
		if mu.has_method("xian_shi_deng_ji"):
			mu.call("xian_shi_deng_ji", yu._ruo_dian_sheng_yu)  # 头顶亮 Lv.N：看穿目标的分量
		# v2 弱点洞察：青绿扫描框套在锁定目标头顶，尺寸随目标体型
		TeXiaoKu.bo_ming(&"jn_ruo_dian_dong_cha", yu.get_parent(),
				mu.global_position + Vector2(0.0, -TeXiaoKu.ti_gao(mu) * 0.9),
				TeXiaoKu.ti_kuan(mu) * 0.9, {"gen_sui": mu, "xun_huan": true, "chi_xu": yu._ruo_dian_sheng_yu})  # 标记循环到洞察窗口结束（2026-11-27）
	return true


func _shi_fang_qian_fu(neng: NengLi) -> void:
	# 潜伏突袭：2 秒隐身 + 下一口 ×2；破隐时机 = 咬中 / 受伤 / 到期
	yu.yin_shen = true
	yu._yin_shen_sheng_yu = maxf(0.01, neng.chi_xu)
	yu._qian_fu_zhun_bei = true
	yu.get_node("AnimatedSprite2D").modulate.a = 0.45
	# v2 潜伏突袭：暗青解构粒子在玩家身上收束，尺寸随体长
	TeXiaoKu.bo_ming(&"jn_qian_fu_tu_xi", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.2)  # 批次27：本体层换序列帧贴图


func _shi_fang_ni_liu(neng: NengLi, dang: int) -> void:
	# 逆流闪避：短无敌窗（档 2 起加长）；档 3（shu_zhi 覆写 ≥ 1）把身边的鱼推开一段
	yu._ni_liu_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 无敌窗开启瞬间的闪身特效；v2 青白相位残影；批次 11：旧像素残影回退退役
	TeXiaoKu.bo_ming(&"jn_ni_liu_shan_bi", yu.get_parent(), yu.global_position,
			yu.ti_chang() * 1.2, {"fan": yu.fang_xiang.x < 0.0})  # 批次27：本体层换序列帧贴图
	if neng.dang_zhi(&"shu_zhi", dang) >= 1.0:
		var ban: float = yu._fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
		for mu in yu.di_ren_lie():
			var cha: Vector2 = mu.global_position - yu.global_position
			if cha.length() > ban:
				continue
			if cha.length_squared() < 0.001:
				cha = Vector2.RIGHT.rotated(randf() * TAU)  # 完全重叠：随机方向弹开
			if mu.has_method("tui_kai"):
				mu.call("tui_kai", cha.normalized(), 130.0)  # 船：no-op，不推 boss


func _shi_fang_xuan_wo(neng: NengLi, dang: int) -> void:
	# 漩涡：以自身为涡心，持续把半径内的 NPC 往里卷（吸卷节奏见 _zeng_yi_shi_chang）
	yu._xuan_wo_ban_jing = yu._fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
	# 阶梯质变（2026-11-29）：拉力/时长改吃档（原直读基础字段，升档无感）
	yu._xuan_wo_la_li = maxf(0.1, neng.dang_zhi(&"shu_zhi", dang))
	yu._xuan_wo_ji_shi = 0.0  # 第一拍立刻拉
	yu._xuan_wo_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 批次31：控制类固定伤害——开涡瞬间全圈结算一次（体型上限×0.2，无视敌人大小）
	for mu in yu.di_ren_lie():
		if yu.global_position.distance_to(mu.global_position) <= yu._xuan_wo_ban_jing:
			yu._kong_fan_gu_ding_shang(mu)
	# 专属涡纹：以玩家为涡心；v2 直径 = 判定直径，涡纹循环到技能结束；批次 11：旧像素涡纹回退退役
	TeXiaoKu.bo_ming_yuan_su(&"jn_xuan_wo", yu.get_parent(), yu.global_position,
			yu._xuan_wo_ban_jing * 2.0, {"chi_xu": yu._xuan_wo_sheng_yu})


func _shi_fang_kuang_bao(neng: NengLi, dang: int) -> void:
	# 狂暴撕咬：窗口期内自动咬击全部按倍率结算（档 2 起窗口加长）
	yu._kuang_bao_bei_lv = maxf(1.0, neng.shu_zhi * yu._fu_zhu_bei(neng.bian_hao))  # 批次31：辅助类升级——增益数值每级 ×1.15
	yu._kuang_bao_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# v2：猩红怒气罩身 + 前方爪影，尺寸随体长；批次 11：旧像素狂特效回退退役
	var fang: Vector2 = yu._chao_xiang_fang()
	TeXiaoKu.bo_ming(&"jn_kuang_bao_si_yao", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.3,
			{"gen_sui": yu, "xun_huan": true, "chi_xu": yu._kuang_bao_sheng_yu})  # 怒气罩身循环到窗口结束（2026-11-27）
	TeXiaoKu.bo_ming_yuan_su(&"jn_kuang_bao_zhua", yu.get_parent(),
			yu.global_position + fang * yu.ti_chang() * 0.8,
			yu.ti_chang() * 0.9, {"fan": fang.x < 0.0})


func _shi_fang_ying_ke(neng: NengLi, dang: int) -> void:
	# 硬壳护体：缩进壳里，窗口内受到的伤害按比例削减；咬我的人被撞退
	# 数值口径：shu_zhi 是减伤比例（0.6 = 减 60%），不是倍率
	yu._ying_ke_jian_shang = clampf(neng.dang_zhi(&"shu_zhi", dang) * yu._fu_zhu_bei(neng.bian_hao), 0.0, 0.9)  # 批次31：辅助类升级——减伤比例每级 ×1.15（仍封顶 0.9）
	yu._ying_ke_ban_jing = yu._fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
	yu._ying_ke_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	var bi: float = clampf(yu._ying_ke_ban_jing / 90.0, 0.9, 2.0)
	# v2 硬壳护体：灰白护盾成形，直径 = 实际判定圈，持续到技能窗口结束；
	# 新库这条是循环特效，必须传 chi_xu，否则护盾会永久挂在身上；批次 11：旧像素壳回退退役
	TeXiaoKu.bo_ming(&"jn_ying_ke_hu_ti", yu.get_parent(), yu.global_position,
			yu._ying_ke_ban_jing * 2.0,
			{"gen_sui": yu, "chi_xu": yu._ying_ke_sheng_yu})  # 批次27：本体层换序列帧贴图


func _shi_fang_you_er(neng: NengLi, dang: int) -> void:
	# 诱饵气泡：朝面前吐一颗会漂的泡；NPC 会优先去咬它，替玩家拉走仇恨
	var fang: Vector2 = yu.fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(yu.dang_qian_jiao)
	var qi := YouErQiPao.new()
	qi.chi_xu = maxf(0.1, neng.dang_zhi(&"chi_xu", dang))
	qi.ban_jing = yu._fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
	qi.zha_yun = neng.dang_zhi(&"zha_yun", dang) > 0.0  # 满档：咬破会被炸晕
	qi.position = yu.global_position + fang.normalized() * 110.0
	# 吐泡起手：v2 金色气泡先亮一下再漂走，尺寸随玩家体长；批次 11：旧像素泡回退退役
	TeXiaoKu.bo_ming(&"jn_you_er_qi_pao", yu.get_parent(), qi.position,
			maxf(70.0, yu.ti_chang() * 0.9), {"chi_xu": qi.chi_xu})
	if Engine.is_in_physics_frame():
		yu.get_parent().add_child.call_deferred(qi)
	else:
		yu.get_parent().add_child(qi)


func _shi_fang_xue_xing(neng: NengLi, dang: int) -> void:
	# 血腥狂热：窗口内吃鱼回体型加倍；满档额外给咬伤加成
	yu._xue_xing_hui_bei = maxf(0.0, neng.dang_zhi(&"shu_zhi", dang) * yu._fu_zhu_bei(neng.bian_hao))  # 批次31：辅助类升级——增益数值每级 ×1.15（时长不乘）
	yu._xue_xing_yao_shang = maxf(0.0, neng.dang_zhi(&"yao_shang", dang) * yu._fu_zhu_bei(neng.bian_hao))
	yu._xue_xing_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 血雾卷起：狂热开始；v2 红雾开花随体长；批次 11：旧像素血雾回退退役
	TeXiaoKu.bo_ming(&"jn_xue_xing_kuang_re", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.3,
			{"gen_sui": yu, "xun_huan": true, "chi_xu": yu._xue_xing_sheng_yu})  # 血雾循环到窗口结束（2026-11-27）


func _xue_xing_hui(liang: float) -> float:
	# 血腥狂热的回体型加成：只放大“进食回复”，不碰升级回满
	if yu._xue_xing_sheng_yu <= 0.0:
		return liang
	return liang * (1.0 + float(yu._xue_xing_hui_bei))
