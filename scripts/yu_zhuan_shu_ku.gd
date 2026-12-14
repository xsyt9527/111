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


# ---- 太岁绽爆 / 强酸喷吐 / 超压水刀（批次 84 第二刀，从 yu.gd 分权）----

func _shi_fang_tai_sui_ge_rou(neng: NengLi, dang: int) -> bool:
	# 岁星绽爆（批次 4 重做，原「太岁割肉」）：割 1 级体型化作肉灵掷出，落地引鱼来抢，
	# 1.5 秒后原地爆裂——圈内鱼吃 2×割肉量直伤 + 毒晕并被拉向嘴尖，炸出 2 块碎肉刚好回本
	var qie := maxf(0.1, neng.shu_zhi)
	var ke_qie: float = ZhangBen.dang_qian_ti_xing - 0.5  # 永远给自己留半级：割肉不能自杀
	if ke_qie < 0.5:
		return false
	qie = minf(qie, ke_qie)
	ZhangBen.shou_shang(qie)
	yu._tai_sui_qie = qie
	var tou_fang: Vector2 = yu._miao_zhun_fang(yu._chao_xiang_fang())
	if tou_fang == Vector2.ZERO:
		tou_fang = Vector2.RIGHT.rotated(yu.dang_qian_jiao)
	var tou_ju: float = 4.0 * yu._shen_wei()  # 目标掷距：4 身位
	var tou_su: Vector2 = tou_fang.normalized() * sqrt(2.0 * 36.0 * tou_ju)  # 36 = 投掷肉水阻（rou_kuai）
	var bao_ban: float = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	yu._tai_sui_deng = yu.TAI_SUI_HUI_SHOU_DENG * yu._fan_wei_pin_lv_bei(neng.bian_hao)  # 批次31：范围类升级——绽放等待每级 ×0.8（诱饵时长同步缩，肉不会等爆了还在亮）
	yu._tai_sui_rou = _sa_you_er_rou(qie, yu._tai_sui_deng, maxf(60.0, bao_ban), tou_su)
	yu._tai_sui_rou.bao_di_hui_ti_xing = qie  # 碎肉捡回来至少不亏（回本线）
	yu._tai_sui_rou_ji_shi = 0.0
	yu._tai_sui_sheng_yu = yu._tai_sui_deng
	# v2 岁星绽爆：粉白肉雾在割肉处爆开，尺寸随当前体长；批次 11：旧像素鳞闪回退退役
	# 表现加强批（只动视觉层）：起手肉雾 ×1.5，看着更有「割肉掷星」的分量
	TeXiaoKu.bo_ming(&"jn_tai_sui_ge_rou", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.65)  # 批次27：本体层（起手肉雾）换序列帧贴图；岁星绽爆 5 层错峰增强层保留不动
	return true


func _sa_you_er_rou(ti_xing_liang: float, you_er_shi_chang: float, xi_yin_ban_jing: float,
		tou_su := Vector2.ZERO) -> RouKuai:
	# 撒一块「大块诱饵肉」：发光引 NPC 抢食；zi_shi_chi_bei=2.0 让玩家吃回按 2 块算
	# tou_su 非零 = 脱手投掷（太岁割肉）：肉沿该方向飞出去，把仇恨从自己身边引开
	var rou: RouKuai = yu.ROU_KUAI_CHANGJING.instantiate()
	rou.ti_xing_liang = ti_xing_liang
	rou.fu_rou_you_er_sheng_yu = you_er_shi_chang
	rou.xi_yin_ban_jing = xi_yin_ban_jing
	rou.zi_shi_chi_bei = 2.0
	rou.chu_su = tou_su
	rou.scale = Vector2.ONE * 1.6  # 大块诱饵：比普通碎肉显眼一圈
	rou.position = yu.position + Vector2.RIGHT.rotated(yu.dang_qian_jiao) * 40.0
	rou.position.x = clampf(rou.position.x, 40.0 - yu.WAI_HAI_HUO_DONG_BAN_JING, yu.DI_TU_DA_XIAO.x - 40.0 + yu.WAI_HAI_HUO_DONG_BAN_JING)
	rou.position.y = clampf(rou.position.y, 40.0 - yu.WAI_HAI_HUO_DONG_BAN_JING, yu.DI_TU_DA_XIAO.y - 40.0 + yu.WAI_HAI_HUO_DONG_BAN_JING)
	if Engine.is_in_physics_frame():
		yu.get_parent().add_child.call_deferred(rou)
	else:
		yu.get_parent().add_child(rou)
	return rou


func _shi_fang_qiang_suan_pen_tu(neng: NengLi, dang: int) -> void:
	# 强酸喷吐：前方 45° 锥形酸雾——命中者挂 4 秒「酸蚀」：每秒掉肉、期间被咬掉肉 ×2
	var ban_jing: float = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	var ban_jiao: float = deg_to_rad(yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) * 0.5)
	var shi_chang: float = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	var mei_miao: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var fang: Vector2 = yu._chao_xiang_fang()
	var yuan_jiao := fang.angle()
	yu.dang_qian_jiao = yuan_jiao
	if absf(fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = fang.x < 0.0
	for mu in yu.di_ren_lie():
		var cha: Vector2 = mu.global_position - yu.global_position
		if cha.length() > ban_jing:
			continue
		if absf(wrapf(cha.angle() - yuan_jiao, -PI, PI)) > ban_jiao:
			continue
		if mu.has_method("jia_qiang_suan"):
			mu.call("jia_qiang_suan", shi_chang, mei_miao)  # 船：酸蚀折算 HP/s
		yu._kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
	# 强酸喷吐（批次 4）：酸柱真从嘴尖吐出来（用户反馈：以前是隔空吐的）——起点贴嘴尖
	# + 三层叠加（外锥酸雾 + 内芯亮流 + 嘴尖爆点）
	var zui: Vector2 = yu.zui_jian_dian()
	TeXiaoKu.bo_ming(&"jn_qiang_suan_pen_tu", yu.get_parent(), zui,
			ban_jing * 1.3, {"jiao": yuan_jiao})  # 批次27：本体层换序列帧贴图（图内自带酸绿，不叠染色）
	# 内芯亮流 = 同一次释放的组成部分（批次 11：带 mian_cd 跳过统一 CD，否则 1.5s 内第二层被拦）
	TeXiaoKu.bo_ming_yuan_su(&"qiang_suan", yu.get_parent(), zui,
			ban_jing * 0.55, {"jiao": yuan_jiao, "tint": Color(0.75, 1.0, 0.35), &"mian_cd": true})
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), zui, yu.ti_chang() * 0.6, {"chi_xu": 0.5})
	TeXiaoZengQiang.bo(&"zq_qiang_suan_pao", yu.get_parent(), zui, ban_jing * 0.55,
			{"jiao": yuan_jiao, "chi_xu": 0.8})  # 位图增强层：酸绿冒泡（程序特效打底）


func _shi_fang_chao_ya_shui_dao(neng: NengLi, dang: int) -> void:
	# 超压水刀（批次 4 拖动版）：拖动瞄准方向 → 蓄力 chi_xu 秒（蓄力中不能放别的主动），归零在 _geng_xin_zhu_dong 里放刃
	yu._shui_dao_fang = yu._miao_zhun_fang(yu._chao_xiang_fang())
	yu._shui_dao_neng = neng
	yu._shui_dao_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	yu.dang_qian_jiao = yu._shui_dao_fang.angle()
	if absf(yu._shui_dao_fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = yu._shui_dao_fang.x < 0.0


func _fang_shui_dao() -> void:
	# 放刃：直线矩形命中（长 6 身位、宽 1 身位），无视减伤直扣当前体型 12%（首领减半）
	var neng: NengLi = yu._shui_dao_neng
	yu._shui_dao_neng = null
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var ju_li: float = minf(yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei(),
			yu.ti_chang() * yu.WEI_YI_SHANG_BEI)  # 批次 5：直线射程上限体长×3（水刃判定与特效同长）
	var kuan: float = yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) * yu._shen_wei()
	var bai_fen: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	if yu.SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		bai_fen *= yu._shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算）
	var fang: Vector2 = yu._shui_dao_fang
	if fang.length_squared() < 0.001:
		fang = Vector2.RIGHT.rotated(yu.dang_qian_jiao)
	var ce_fang := Vector2(-fang.y, fang.x)
	var qi: Vector2 = yu.zui_jian_dian()  # 批次 6：水刃从嘴尖喷出（判定矩形与特效同起点，不再隔空）
	for mu in yu.di_ren_lie():
		var cha: Vector2 = mu.global_position - qi
		var qian := cha.dot(fang)
		if qian < 0.0 or qian > ju_li:
			continue
		if absf(cha.dot(ce_fang)) > kuan * 0.5:
			continue
		# 首领减半（boss 口径）：普通鱼直扣当前体型；机械船按 max(xue)×百分比×0.5
		yu.zhan_dou_bai_fen_shang(mu, bai_fen)
	# v2 超压水刀：水刃沿射线铺开，长度 = 技能射程；批次 11：旧像素水花回退退役
	# jiao（#18 超压水刀，批次 D，2026-11-27）：以前只用 fan 左右翻，朝上/斜着放时水刃还横躺着，
	# 和判定矩形错位；改成按 fang 旋转，铺满整条判定射线（中心 0.5、长 = 射程）
	TeXiaoKu.bo_ming(&"jn_chao_ya_shui_dao", yu.get_parent(), qi + fang * ju_li * 0.5,
			ju_li, {"jiao": fang.angle()})
	# 泄压机动：水刀放出后自动后座 1 身位，弹开途中 0.3 秒无敌（无独立冷却）
	var bei_dong := ZhangBen.zhao_bei_dong(&"xie_ya_ji_dong")
	# 2026-11-28 修：层数为 0（存档恢复丢弃）不算装备，后座和蒸汽都不出
	if bei_dong != null and ZhangBen.dang_qian_bei_dong_ceng(&"xie_ya_ji_dong") > 0:
		var hou_ju: float = bei_dong.dang_zhi(&"shu_zhi", 1) * yu._shen_wei()
		var wu_di: float = bei_dong.dang_zhi(&"fu_shu_zhi", 1)
		if hou_ju > 0.0 and wu_di > 0.0:
			yu.tui_kai(-fang, hou_ju, wu_di)
			yu._ni_liu_sheng_yu = maxf(yu._ni_liu_sheng_yu, wu_di)  # 弹开途中无敌
			# 泄压机动（被动）：水刀放完向后喷蒸汽（TASK-032）——蒸汽朝水刀的反方向（jiao 全向）
			TeXiaoKu.bo_bei_dong(&"xie_ya_ji_dong", yu, null, {"jiao": (-fang).angle()})


# ---- 电系帮手 / 专属技统一结算（批次 84 第二刀续搬）----

func _dian_xi_fan_bei() -> float:
	# 鸣雷鳞：全部电系效果范围 +30%（主值字段 shu_zhi）
	var neng := ZhangBen.zhao_bei_dong(&"ming_lei_lin")
	# 2026-11-28 修：历史里有、层数为 0（存档恢复丢弃了不属于当前形态的层数）不算装备，不生效
	if neng == null or ZhangBen.dang_qian_bei_dong_ceng(&"ming_lei_lin") <= 0:
		return 1.0
	var jia := neng.dang_zhi(&"shu_zhi", 1)
	return (1.0 + jia / 100.0) if jia > 0.0 else 1.0


func _dian_xi_ji_bei() -> float:
	# 鸣雷鳞：电麻积累 +25%——与范围加成是同一张被动的两半（附加字段 fu_shu_zhi）
	var neng := ZhangBen.zhao_bei_dong(&"ming_lei_lin")
	# 2026-11-28 修：同上，层数为 0 不算装备
	if neng == null or ZhangBen.dang_qian_bei_dong_ceng(&"ming_lei_lin") <= 0:
		return 1.0
	return 1.0 + neng.dang_zhi(&"fu_shu_zhi", 1) / 100.0


func _zhuan_shu_npc_ju(mu, ban_jing: float) -> bool:
	# 专属技共用：目标还活着且在半径内
	if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true:
		return false
	return yu.global_position.distance_to(mu.global_position) <= ban_jing


func _zhuan_shu_shang_npc(mu, liang: float, dian_ma := 0.0, du_yun := 0.0, tan_ou := true, bian_hao := &"") -> void:
	# 专属技统一结算入口：普通鱼走咬击通道（记仇/反毒/酸蚀×2 全部照常），再补电麻/毒晕
	# 伤害口径是「掉多少级体型」，不是百分比——和自动咬击同一把尺子
	# 批次 6（2026-11-30 用户反馈）：所有有伤害的技能统一加「体型上限×SHANG_HAI_TI_XING_JIA」的
	# 级数伤害——等级越高技能越痛（批次25：基数改为等级对应上限体型，不看当前体型）；纯控制技（liang<=0）不加。
	# 机械船优先走船自己的换算入口（等级→HP）；它的 shou_dao_yao_ji 是 HP 通道，不能混用。
	if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true:
		return
	if liang > 0.0:
		# 批次31：伤害类升级强化——调用方传了 bian_hao 且属伤害类时按升级级数 ×1.1（乘算）；旧调用不传 = 原样兼容
		if bian_hao != &"" and yu.SHU_ZHI.SHANG_HAI_LEI.has(bian_hao):
			liang *= yu._shang_hai_qiang_bei(bian_hao)
		# 批次25：技能伤害基数绑定体型上限（用户拍板：不看当前体型）——
		# 级数伤害按「等级对应上限体型」结算，被打残不再削弱技能输出
		liang += ZhangBen.ti_xing_shang_xian() * yu.SHANG_HAI_TI_XING_JIA
	if not mu is YuNpc and mu.has_method("shou_dao_ji_neng"):
		if liang > 0.0:
			mu.call("shou_dao_ji_neng", liang, yu)
		if dian_ma > 0.0 and mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", dian_ma, true)  # 批次 42：玩家施加的控制
		if du_yun > 0.0 and mu.has_method("jia_du_yun"):
			mu.call("jia_du_yun", du_yun, true)  # 批次 42：玩家施加的控制
		return
	if not mu.has_method("shou_dao_yao_ji"):
		return
	if liang > 0.0:
		mu.call("shou_dao_yao_ji", liang, yu, "shen")
		if tan_ou:  # 批次 9：技能打中的鱼当场撕出鱼肉；雷暴/漩涡/岁星这些自带掉肉表现的传 false 不重复弹
			_ji_neng_tan_rou(mu, liang)
		if mu is YuNpc:
			ZhangBen.ji_zao_cheng_diao_rou(liang)  # B2 战绩：专属技造成的掉肉也计入玩家输出
	if dian_ma > 0.0 and mu.has_method("jia_dian_ma"):
		mu.call("jia_dian_ma", dian_ma, true)  # 批次 42：玩家施加的控制
	if du_yun > 0.0 and mu.has_method("jia_du_yun"):
		mu.call("jia_du_yun", du_yun, true)  # 批次 42：玩家施加的控制


const TAN_ROU_CD_HAO := 400  # 批次 9：同一目标 400ms 内不重复弹肉（群体技多段连打防刷屏）


func _ji_neng_tan_rou(mu, liang: float) -> void:
	# 批次 9（2026-12-01 用户反馈「很多伤害技能表现不够炸裂」）：技能打中的鱼当场撕出鱼肉——
	# 命中点撕裂特效 + 从鱼身上弹出肉块（带体型量、定向飞离玩家、可被吃回）；单次伤害 ≥2 级体型弹 2 块。
	# 船没有肉不弹；死鱼不弹；同一条鱼 400ms 只弹一次，群体技多目标各弹各的但同一目标只弹一次。
	if mu == null or not is_instance_valid(mu) or not mu is YuNpc or mu.get("si_le") == true:
		return
	if mu.get("shi_boss") == true:
		return  # 首领不掉肉（既有口径），入口弹肉也不弹
	var xian_zai := Time.get_ticks_msec()
	var shang_ci := -TAN_ROU_CD_HAO
	if mu.has_meta(&"zs_tan_rou_cd"):  # get_meta 空默认在 key 缺失时会报错，先守卫
		shang_ci = int(mu.get_meta(&"zs_tan_rou_cd"))
	if xian_zai - shang_ci < TAN_ROU_CD_HAO:
		return
	mu.set_meta(&"zs_tan_rou_cd", xian_zai)
	if yu.get_parent() != null:
		TeXiaoKu.bo_ming(&"si_lie_rou_kuai", yu.get_parent(), mu.global_position, TeXiaoKu.ti_kuan(mu) * 0.6)
	var fei_fang: Vector2 = mu.global_position - yu.global_position
	if fei_fang == Vector2.ZERO:
		fei_fang = Vector2.RIGHT.rotated(yu.dang_qian_jiao)  # 贴脸命中：往自己面朝方向撕飞
	var shu := 2 if liang >= 2.0 else 1
	for i in range(shu):
		var rou: RouKuai = yu.ROU_KUAI_CHANGJING.instantiate()
		rou.ti_xing_liang = yu.MEI_KUAI_ROU_TI_XING
		rou.chu_su = fei_fang.normalized() * 150.0 + fei_fang.orthogonal().normalized() \
				* (60.0 if i == 0 else -60.0)  # 主块直飞 + 副块往侧向岔开，不叠在一起
		rou.position = mu.global_position
		# 伤害结算可能在物理帧（Area2D 回调链），直接 add_child 会报状态错误，与 diao_rou 同口径
		if Engine.is_in_physics_frame():
			yu.get_parent().add_child.call_deferred(rou)
		else:
			yu.get_parent().add_child(rou)


# ---- 雷暴 / 九头电网 / 磁场护壁 / 岁星绽爆每帧+结算（批次 84 第二刀续搬）----

func _shi_fang_lei_bao(neng: NengLi, dang: int) -> void:
	# 雷暴召唤：以玩家为圆心 4 身位，持续 5 秒，每 0.8 秒随机落一道雷
	yu._lei_bao_neng = neng
	yu._lei_bao_ban_jing = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei() * yu._dian_xi_fan_bei()
	yu._lei_bao_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._lei_bao_ji_shi = 0.0  # 施放瞬间先落第一道：按下就有反馈
	# v2 雷暴召唤：范围填充（2026-11-28）——不再把雷云拉成一张盖全场的大图，改在雷暴圈内
	# 撒多份原始大小的小雷云（循环到窗口结束），范围越大份数越多，单份封顶 225px；批次 11：旧像素涡纹回退退役
	TeXiaoKu.bo_ming(&"jn_lei_bao_zhao_huan", yu.get_parent(), yu.global_position,
			yu._lei_bao_ban_jing * 2.0, {"chi_xu": yu._lei_bao_sheng_yu, "xun_huan": true,
				"tian": &"san", "tian_kuan": yu._lei_bao_ban_jing * 2.0})  # 雷云循环到召唤结束（2026-11-27）


func _geng_xin_lei_bao(delta: float) -> void:
	if yu._lei_bao_sheng_yu <= 0.0:
		return
	yu._lei_bao_sheng_yu = maxf(0.0, yu._lei_bao_sheng_yu - delta)
	yu._lei_bao_ji_shi -= delta
	# 阶梯质变（2026-11-29 档2 起）：每拍落雷 2→3 道
	var lei_shu := 1
	if yu._lei_bao_neng != null:
		lei_shu = maxi(1, int(yu._lei_bao_neng.dang_zhi(&"luo_lei_shu",
				maxi(ZhangBen.dang_qian_zhu_dong_dang(&"lei_bao_zhao_huan"), 1))))
	while yu._lei_bao_ji_shi <= 0.0 and yu._lei_bao_sheng_yu > 0.0:
		yu._lei_bao_ji_shi += yu.SHU_ZHI.LEI_BAO_LUO_LEI_JIAN_GE
		for i in lei_shu:
			_luo_lei()
	if yu._lei_bao_sheng_yu <= 0.0:
		yu._lei_bao_neng = null


func _luo_lei() -> void:
	# 单道落雷：雷暴范围内随机点，1 身位判定圈；电麻 35%、掉肉 0.3 级
	var neng: NengLi = yu._lei_bao_neng
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var shang: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var dian: float = yu.SHU_ZHI.LEI_BAO_DIAN_MA * yu._dian_xi_ji_bei()
	# 帮吃（2026-11-28）：雷暴圈里离玩家最近的敌人必中——雷劈在它头上，1 身位判定圈照旧（旁边溅射到的也算）
	# 圈内没敌人才砸随机空地；被劈中的普通鱼额外撕一块肉（3 秒免门槛整吞），吞得下的再拖向嘴尖 2 身位
	var wei: Vector2 = yu.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0.0, yu._lei_bao_ban_jing)
	var mu_biao: Node2D = null
	var zui_jin := INF
	for mu in yu.di_ren_lie():
		var ju := yu.global_position.distance_to(mu.global_position)
		if ju <= yu._lei_bao_ban_jing and ju < zui_jin:
			zui_jin = ju
			mu_biao = mu
	if mu_biao != null:
		wei = mu_biao.global_position
	var ban: float = yu.SHU_ZHI.LEI_BAO_LUO_LEI_BAN_JING * maxf(1.0, yu.scale.x) * yu._dian_xi_fan_bei()
	# v2 落雷：单道闪电砸在随机落点，宽度 = 落雷判定直径；批次 11：旧像素电圈回退退役；
	# 落雷带 mian_cd——同拍 1~3 道雷是档位质变机制（特效被 CD 拦 = 少劈雷），落雷拍频 0.8s 本身低频
	TeXiaoKu.bo_ming_yuan_su(&"lei_bao_lei", yu.get_parent(), wei, ban * 2.0, {&"mian_cd": true})
	for mu in yu.di_ren_lie():
		if wei.distance_to(mu.global_position) <= ban:
			_zhuan_shu_shang_npc(mu, shang, dian, 0.0, false)  # 雷暴自带扯肉表现，入口不重复弹
			yu._kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——体型上限×0.2，无视敌人大小
	if mu_biao != null and yu._bang_chi_si_rou(mu_biao) and yu._tun_de_xia(mu_biao):
		yu._la_xiang_zui(mu_biao, yu.zui_jian_dian(), yu.LEI_BAO_LA_SHEN_WEI * yu._shen_wei())


func _shi_fang_dian_wang(neng: NengLi, dang: int) -> void:
	# 九头电网：以施放点为圆心 8 向射线，2 秒内穿越者掉肉 0.5 级 + 电麻 50%
	yu._dian_wang_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._dian_wang_qi_dian = yu.global_position
	yu._dian_wang_ban_jing = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei() * yu._dian_xi_fan_bei()
	yu._dian_wang_ming_zhong.clear()
	# v2 九头电网：八向电弧阵覆盖整个电网半径，持续到窗口结束；批次 11：旧像素电脉冲回退退役
	TeXiaoKu.bo_ming(&"jn_jiu_tou_dian_wang", yu.get_parent(), yu.global_position,
			yu._dian_wang_ban_jing * 2.0, {"chi_xu": yu._dian_wang_sheng_yu})


func _geng_xin_dian_wang(delta: float) -> void:
	if yu._dian_wang_sheng_yu <= 0.0:
		return
	if ZhangBen.zai_kong_zhi():
		yu._dian_wang_sheng_yu = 0.0  # 被硬直（电麻/毒晕满条）即中断：设计写死的弱点
		return
	yu._dian_wang_sheng_yu = maxf(0.0, yu._dian_wang_sheng_yu - delta)
	var neng: NengLi = ZhangBen.zhao_zhu_dong(&"jiu_tou_dian_wang")
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var shang: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	# 阶梯质变（2026-11-29 档2 起）：电网电麻 +50%→+100%
	var dian: float = yu.SHU_ZHI.JIU_TOU_DIAN_WANG_DIAN_MA * yu._dian_xi_ji_bei() \
			* (1.0 + yu._zhuan_shu_zhi(neng, &"dian_ma_jia", dang))
	# 阶梯质变（2026-11-29 档3）：命中的鱼被电网拖向嘴边
	var tuo_xiang: float = yu._zhuan_shu_zhi(neng, &"tuo_xiang", dang)
	var kuan: float = yu.SHU_ZHI.JIU_TOU_DIAN_WANG_KUAN * maxf(1.0, yu.scale.x)
	# 8 向射线：点到线段的距离判定 = 前向投影 + 侧向偏移；同一个敌人整场电网只结算一次
	var di_ren: Array[Node2D] = yu.di_ren_lie()
	for i in 8:
		var fang := Vector2.RIGHT.rotated(TAU * float(i) / 8.0)
		var ce := Vector2(-fang.y, fang.x)
		for mu in di_ren:
			var jian := mu.get_instance_id()
			if yu._dian_wang_ming_zhong.has(jian):
				continue
			var cha: Vector2 = mu.global_position - yu._dian_wang_qi_dian
			var qian := cha.dot(fang)
			if qian < 0.0 or qian > yu._dian_wang_ban_jing:
				continue
			if absf(cha.dot(ce)) > kuan:
				continue
			yu._dian_wang_ming_zhong[jian] = true
			_zhuan_shu_shang_npc(mu, shang, dian)
			yu._kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
			# 阶梯质变（2026-11-29 档3）：吞得下的鱼被电网拖向嘴边
			if tuo_xiang > 0.0 and yu._tun_de_xia(mu):
				yu._la_xiang_zui(mu, yu.zui_jian_dian(), 2.0 * yu._shen_wei())


func _shi_fang_ci_chang(neng: NengLi, dang: int) -> void:
	# 磁场护壁：6 秒内偏转机器船弹道招（深水炸弹/鱼叉），并画一圈磁场；
	# 帮吃（2026-11-28）：圈里吞得下的鱼和肉块同时被吸向嘴尖（_geng_xin_ci_chang_la）
	yu._ci_chang_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._ci_chang_ban_jing = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei() * yu._dian_xi_fan_bei()
	# v2 磁场护壁：范围填充（2026-11-28）——不再把电力场拉成一张大图，改在判定圈周上
	# 铺一圈原始大小的小电场（跟着玩家走），范围越大份数越多，单份封顶 225px；批次 11：旧像素电圈回退退役
	TeXiaoKu.bo_ming(&"jn_ci_chang_hu_bi", yu.get_parent(), yu.global_position,
			yu._ci_chang_ban_jing * 2.0,
			{"chi_xu": yu._ci_chang_sheng_yu, "gen_sui": yu,
				"tian": &"quan", "tian_kuan": yu._ci_chang_ban_jing * 2.0})
	# 阶梯质变（2026-11-29 档2 起）：开圈瞬间电麻全圈鱼（50→100）
	var bao_dian: float = yu._zhuan_shu_zhi(neng, &"ci_bao_dian", dang)
	if bao_dian > 0.0:
		for mu in yu.di_ren_lie():
			if yu.global_position.distance_to(mu.global_position) <= yu._ci_chang_ban_jing \
					and mu.has_method("jia_dian_ma"):
				mu.call("jia_dian_ma", bao_dian * yu._dian_xi_ji_bei(), true)  # 批次 42：玩家施加的控制
	# 批次31：范围类固定伤害——开圈瞬间全圈结算一次（体型上限×0.2，无视敌人大小；与档2电麻质变相互独立）
	for mu in yu.di_ren_lie():
		if yu.global_position.distance_to(mu.global_position) <= yu._ci_chang_ban_jing:
			yu._kong_fan_gu_ding_shang(mu)


func _geng_xin_ci_chang_la(delta: float) -> void:
	# 帮吃（2026-11-28）：磁场开着的时候，圈里吞得下的鱼和场上的肉块以 fu_shu_zhi 身位/秒吸向嘴尖
	#（偏转船弹那半句照旧）；没配专属能力的测试/旧存档按 4 身位/秒
	var neng: NengLi = ZhangBen.zhao_zhu_dong(&"ci_chang_hu_bi")
	var su: float = yu.CI_CHANG_LA_SHEN_WEI
	if neng != null:
		# 帮吃成长（2026-11-29）：拉速按当前档读（吞食自动升档后 4→5→6 身位/秒）
		su = maxf(0.0, neng.dang_zhi(&"fu_shu_zhi", maxi(ZhangBen.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 1)))
	yu._xi_yin_bang_chi(yu._ci_chang_ban_jing, su, delta)


func _geng_xin_tai_sui(delta: float) -> void:
	# 岁星绽爆（批次 4 重做）：肉灵落地先让鱼追 TAI_SUI_HUI_SHOU_DENG 秒（发光引鱼照常），
	# 然后原地爆裂——不再是肉自己飞回嘴里的「割肉钓鱼」
	if yu._tai_sui_sheng_yu <= 0.0:
		return
	yu._tai_sui_sheng_yu = maxf(0.0, yu._tai_sui_sheng_yu - delta)
	if not is_instance_valid(yu._tai_sui_rou) or yu._tai_sui_rou.is_queued_for_deletion():
		yu._tai_sui_rou = null
		yu._tai_sui_sheng_yu = 0.0
		return
	yu._tai_sui_rou_ji_shi += delta
	if yu._tai_sui_rou_ji_shi < yu._tai_sui_deng:  # 批次31：等待秒数吃范围类升级（每级 ×0.8）
		return
	_tai_sui_bao()


func _tai_sui_bao() -> void:
	# 岁星绽爆结算：圈内鱼吃 2×割肉量直伤 + 毒晕并被拉向嘴尖；炸出 2 块可食碎肉刚好回本
	var neng: NengLi = ZhangBen.zhao_zhu_dong(&"tai_sui_ge_rou")
	var dian: Vector2 = yu._tai_sui_rou.global_position if is_instance_valid(yu._tai_sui_rou) else yu.global_position
	yu._tai_sui_rou = null
	yu._tai_sui_sheng_yu = 0.0
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"tai_sui_ge_rou"), 1)
	var ban: float = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	var du_yun: float = yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)  # 毒晕秒数（表值 0.8/1.0/1.2）
	var shang: float = yu._tai_sui_qie * 2.0  # 爆裂直伤 = 2 × 割肉量（1 级割 → 2 级炸伤）
	for mu in yu.di_ren_lie():
		if dian.distance_to(mu.global_position) > ban:
			continue
		_zhuan_shu_shang_npc(mu, shang, 0.0, du_yun, false)  # 绽爆自带炸碎肉，入口不重复弹
		yu._kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
		yu._la_xiang_zui(mu, yu.zui_jian_dian(), yu.TAI_SUI_LA_SHEN_WEI * yu._shen_wei())
	# 炸出 2 块可食碎肉（各割肉量一半、无诱饵光环）：玩家捡回来刚好回本
	for i in 2:
		var rou: RouKuai = _sa_you_er_rou(yu._tai_sui_qie * 0.5, 0.0, 0.0)
		rou.position = dian + Vector2(28.0 * (1.0 if i == 0 else -1.0), -14.0 if i == 0 else 14.0)
	# 特效叠加（批次 4）：外圈粉白肉雾 + 内芯亮层 + 打击顿帧；批次 11：旧像素鳞闪回退退役
	# 表现加强批（只动视觉层）：外圈/内芯/金橙绽爆同步 ×1.5，叠 fb_bao_lie 火花二层变体 +
	# 0.2 秒后二次肉雾错峰（免 CD 兜住同键叠层），绽爆更大更持久
	TeXiaoKu.bo_ming(&"tai_sui_poof", yu.get_parent(), dian, ban * 3.0)
	# 内芯亮层 = 同一次绽爆的组成部分（批次 11：带 mian_cd 跳过统一 CD）
	TeXiaoKu.bo_ming(&"tai_sui_poof", yu.get_parent(), dian, ban * 1.65,
			{"tint": Color(1.0, 0.55, 0.8), &"mian_cd": true})
	TeXiaoKu.bo_ming(&"fb_bao_lie", yu.get_parent(), dian, ban * 2.6,
			{&"mian_cd": true})  # 二层变体：爆裂火花扫过绽爆圈
	TeXiaoZengQiang.bo(&"zq_tai_sui_bao", yu.get_parent(), dian, ban * 3.0)  # 位图增强层：金橙绽爆主体（同步 ×1.5）
	# 三层错峰：0.2 秒后原地补一发二次肉雾，绽爆余韵更长（鱼没了 tween 随树自灭）
	var er_bao := yu.create_tween()
	er_bao.tween_interval(0.2)
	er_bao.tween_callback(func() -> void:
		if is_instance_valid(yu) and yu.is_inside_tree():
			TeXiaoKu.bo_ming(&"tai_sui_poof", yu.get_parent(), dian, ban * 1.5,
					{"tint": Color(1.0, 0.55, 0.8), &"mian_cd": true}))
	VfxImpact.da_ji(yu, 1, (dian - yu.global_position).normalized(), &"ji_neng")
