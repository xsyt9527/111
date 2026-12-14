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


# ---- 螺旋钻突 / 扇形查找 / 剧毒突刺 / 空间裂缝（批次 84 第三刀，从 yu.gd 分权）----

func _shi_fang_zuan_tu(neng: NengLi, dang: int) -> void:
	# 螺旋钻突：锁方向直线冲刺 0.5 秒（约 5 身位），穿透路径目标，最多串 4 条
	yu._zuan_tu_fang = yu._chao_xiang_fang()
	yu._zuan_tu_sheng_yu = maxf(0.1, yu._zhuan_shu_zhi(neng, &"chi_xu", dang))
	yu._zuan_tu_ming_zhong.clear()
	yu._zuan_tu_shu = 0
	yu._zuan_tu_shang_hai = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	yu._zuan_tu_ji_tui = yu.SHU_ZHI.ZUAN_TU_JI_TUI * yu._shen_wei()
	yu._zuan_tu_zui_duo = maxi(1, int(round(yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang))))
	var ju_li: float = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	yu._zuan_tu_su_du = ju_li / maxf(0.01, yu._zuan_tu_sheng_yu)  # 距离/持续：0.5 秒内走满 5 身位
	yu.dang_qian_jiao = yu._zuan_tu_fang.angle()
	if absf(yu._zuan_tu_fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = yu._zuan_tu_fang.x < 0.0
	# v2 螺旋钻突：钻头水花随冲刺朝向，尺寸随体长；批次 11：旧像素水花回退退役
	TeXiaoKu.bo_ming(&"jn_luo_xuan_zuan_tu", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.5,
			{"fan": yu._zuan_tu_fang.x < 0.0})


func _zuan_tu(delta: float) -> void:
	# 钻突分支：按「5 身位 / 0.5 秒」的定速直线位移；每个目标只结算一次，跳过嘴圈吞/自动咬
	yu.position += yu._zuan_tu_fang * yu._zuan_tu_su_du * delta
	yu._xian_zhi_zai_di_tu_nei()
	yu.bai_shi_jian += delta
	yu.get_node("AnimatedSprite2D").rotation = sin(yu.bai_shi_jian * 24.0) * 0.12
	yu._zuan_tu_sheng_yu = maxf(0.0, yu._zuan_tu_sheng_yu - delta)
	if yu._zuan_tu_sheng_yu <= 0.0:
		yu.get_node("AnimatedSprite2D").rotation = 0.0
		return
	if yu._zuan_tu_shu >= yu._zuan_tu_zui_duo:
		return
	var ban: float = 0.9 * yu._shen_wei()
	for mu in yu.di_ren_lie():
		var jian: int = mu.get_instance_id()
		if yu._zuan_tu_ming_zhong.has(jian):
			continue
		if yu.global_position.distance_to(mu.global_position) > ban:
			continue
		yu._zuan_tu_ming_zhong[jian] = true
		yu._zuan_tu_shu += 1
		var bei := 1.0
		if yu._zuan_tu_shu >= 3:
			bei = 1.0 - yu.SHU_ZHI.ZUAN_TU_DI_SAN_JIAN  # 第 3 条起每条 -20%
		_zhuan_shu_shang_npc(mu, yu._zuan_tu_shang_hai * bei)
		var cha: Vector2 = mu.global_position - yu.global_position
		if cha.length_squared() < 0.001:
			cha = yu._zuan_tu_fang
		if mu.has_method("tui_kai"):
			mu.call("tui_kai", cha.normalized(), yu._zuan_tu_ji_tui)  # 船：no-op
		# 命中火花（批次 11：旧像素水花回退退役；走统一内置 CD，0.5 秒窗内多目标命中只冒一次）
		TeXiaoKu.bo_ming(&"jn_luo_xuan_zuan_tu", yu.get_parent(), mu.global_position,
				TeXiaoKu.ti_kuan(mu) * 0.9)
		if yu._zuan_tu_shu >= yu._zuan_tu_zui_duo:
			return


func _zhao_zhui_jin_fan_wei(fang: Vector2, ju_li: float, ban_jiao: float) -> Node2D:
	# 前方扇形里最近的敌人：石化之瞳空放判定共用（机械船同样可被瞄准）
	var zui: Node2D = null
	var zui_ju := INF
	for mu in yu.di_ren_lie():
		var cha: Vector2 = mu.global_position - yu.global_position
		if cha.length() > ju_li:
			continue
		if absf(wrapf(cha.angle() - fang.angle(), -PI, PI)) > ban_jiao:
			continue
		var ju := cha.length_squared()
		if ju < zui_ju:
			zui_ju = ju
			zui = mu
	return zui


func _zhao_zhui_quan_fan_wei(fang: Vector2, ju_li: float, ban_jiao: float) -> Array:
	# 批次 8（2026-12-01）：前方扇形里「全部」敌人（按距离升序）——单体技改群体用；机械船同样可被瞄准
	var lie := []
	for mu in yu.di_ren_lie():
		var cha: Vector2 = mu.global_position - yu.global_position
		if cha.length() > ju_li:
			continue
		if absf(wrapf(cha.angle() - fang.angle(), -PI, PI)) > ban_jiao:
			continue
		lie.append([cha.length_squared(), mu])
	lie.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var jie := []
	for xiang in lie:
		jie.append(xiang[1])
	return jie


func _shi_fang_ju_du(neng: NengLi, dang: int) -> bool:
	# 剧毒突刺：锥形内「全部」目标，各吃一份双倍咬伤 + 注入 60% 毒晕条
	# 批次 3（2026-11-30）：空放也出手——以前没目标就 return false，按键半天没反应、连冷却都不进；
	# 现在朝朝向把毒牙刺出去（无伤害），照常翻朝向、进冷却、播起手音
	# 批次 8（2026-12-01）群体：原来只挑锥形里最近 1 个——现在锥形内所有敌人全部结算
	var fang: Vector2 = yu._chao_xiang_fang()
	var ju: float = yu.SHU_ZHI.JU_DU_TU_CI_JU_LI * yu._shen_wei()
	var lie := _zhao_zhui_quan_fan_wei(fang, ju, deg_to_rad(yu.SHU_ZHI.JU_DU_TU_CI_BAN_JIAO))
	yu.dang_qian_jiao = fang.angle()
	if absf(fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = fang.x < 0.0
	if lie.is_empty():
		# 空放：只演不伤。毒牙从嘴尖朝朝向刺出，宽按玩家体长（同有目标时的玩家兜底口径）
		# 批次 4 特效叠加：主毒牙 + 内芯亮束 + 嘴尖毒爆点，三层一次到位
		TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", yu.get_parent(), yu.zui_jian_dian(),
				yu.ti_chang() * 0.8, {"jiao": fang.angle()})
		TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", yu.get_parent(), yu.zui_jian_dian(),
				yu.ti_chang() * 0.45, {"jiao": fang.angle(), "tint": Color(1.0, 1.0, 0.4)})
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), yu.zui_jian_dian(), yu.ti_chang() * 0.5, {"chi_xu": 0.5})
		return true
	var shou_mu: Node2D = lie[0]  # 主毒牙锚点取最近目标（列表按距离升序）
	# 机械船 tixing=99 会爆表：走船的参照体型（玩家当前体型），再由 _zhuan_shu_shang_npc 换 HP
	for mu in lie:
		var shang: float = ZhanDou.yao_ji_shang_hai(yu.tixing, yu._ji_neng_dui_bi_ti(mu), yu.zui_ba) * yu.SHU_ZHI.JU_DU_TU_CI_BEI_LV
		_zhuan_shu_shang_npc(mu, shang, 0.0, yu._zhuan_shu_zhi(neng, &"shu_zhi", dang), true, neng.bian_hao)  # 批次31：传 bian_hao 走伤害类 ×1.1 乘算
	# v2 剧毒突刺：毒牙从玩家嘴尖朝目标刺出，尺寸吃玩家体长（目标更大时才跟目标）；批次 11：旧像素毒雾回退退役
	# 2026-11-28 按用户口径改：以前按目标体长缩放、挂在目标身上——目标小的时候整条特效才几十像素，
	# 压在玩家嘴边看不见；现在和其余射击类技能同一口径：起点 zui_jian_dian()、按 jiao 朝目标、层级盖在鱼上面
	TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", yu.get_parent(), yu.zui_jian_dian(),
			maxf(yu.ti_chang() * 0.8, TeXiaoKu.ti_kuan(shou_mu) * 1.2), {"jiao": fang.angle()})
	# 批次 4 特效叠加（大招加料）：每个目标处毒爆 + 毒沼残留——主毒牙之上再压；打击顿帧结算一次
	# （批次 11：同一大招的组成层，带 mian_cd 跳过统一 CD，不然 1.5s 内全被主毒牙拦掉）
	for mu in lie:
		TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", yu.get_parent(), mu.global_position,
				TeXiaoKu.ti_kuan(mu) * 0.9, {"jiao": fang.angle(), "tint": Color(0.7, 1.0, 0.4), &"mian_cd": true})
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), mu.global_position,
				maxf(yu.ti_chang() * 0.8, TeXiaoKu.ti_kuan(mu) * 1.2), {"chi_xu": 0.8, &"mian_cd": true})
	VfxImpact.da_ji(yu, 1, fang, &"ji_neng")
	return true


func _shi_fang_kong_jian(neng: NengLi, dang: int) -> void:
	# 空间裂缝：8 身位长、1 身位宽的真空刃，无视防御直扣 15% 当前体型（首领减半）
	var fang: Vector2 = yu._miao_zhun_fang(yu._chao_xiang_fang())
	var ju_li: float = minf(yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei(),
			yu.ti_chang() * yu.WEI_YI_SHANG_BEI)  # 批次 5：位移/射程上限体长×3（与 miao_zhun_she_cheng 同口径）
	var qi: Vector2 = yu._miao_zhun_qi_dian(fang, ju_li)  # 脱手落点（E1）：普通释放 = 鱼身；脱手释放 = 落点往回半个射程，刀身正压在落点上
	var kuan: float = yu.SHU_ZHI.KONG_JIAN_KUAN * yu._shen_wei()
	var bai_fen: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	if yu.SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		bai_fen *= yu._shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算）
	var ce := Vector2(-fang.y, fang.x)
	for mu in yu.di_ren_lie():
		var cha: Vector2 = mu.global_position - qi
		var qian := cha.dot(fang)
		if qian < 0.0 or qian > ju_li:
			continue
		if absf(cha.dot(ce)) > kuan * 0.5:
			continue
		# 普通鱼直扣体型；机械船按 max(xue)×百分比×0.5（都是无视防御通道）
		yu.zhan_dou_bai_fen_shang(mu, bai_fen)
		# 阶梯质变（2026-11-29 档3）：普通鱼被裂隙扯向你 3 身位，并撕下一块肉
		if mu is YuNpc:
			var si_la: float = yu._zhuan_shu_zhi(neng, &"si_lie_la", dang)
			if si_la > 0.0 and mu.get("si_le") != true:
				mu.global_position = mu.global_position.move_toward(yu.global_position, si_la * yu._shen_wei())
				_bang_chi_si_rou(mu)
	# v2 空间裂缝：紫黑裂隙沿射线撕开，长度 = 技能射程；批次 11：旧像素水花回退退役
	# jiao（2026-11-27，同 #18）：按 fang 旋转，不再只用 fan 左右翻
	TeXiaoKu.bo_ming(&"jn_kong_jian_lie_feng", yu.get_parent(), qi + fang * ju_li * 0.5,
			ju_li, {"jiao": fang.angle()})


# ---- 唤风族（含帮吃三帮手与对外契约，批次 84 第三刀续搬）----

func _shi_fang_huan_feng(neng: NengLi, dang: int) -> void:
	# 唤风：5 秒洋流顺着施放朝向；同向玩家 +30%，逆向 NPC -25%
	yu._huan_feng_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._huan_feng_fang = yu._chao_xiang_fang()
	yu._huan_feng_bei = 1.0 + yu._zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0
	yu._huan_feng_ni_bei = 1.0 - yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) / 100.0
	yu._huan_feng_er_yan = false  # 二段风涡重新计时：首口卷到才放
	yu._huan_feng_er_ji = 0.0
	# v2 唤风：顺流风带绕在玩家周围，持续到窗口结束；批次 11：旧像素涡纹回退退役
	TeXiaoKu.bo_ming(&"jn_huan_feng", yu.get_parent(), yu.global_position,
			yu.ti_chang() * 2.6, {"chi_xu": yu._huan_feng_sheng_yu,
			"fan": yu._huan_feng_fang.x < 0.0})  # 批次27：本体层换序列帧贴图；二级风涡 blasts 走旧键程序特效保留


const HUAN_FENG_LA_JU_SHEN_WEI := 6.0  # 唤风帮吃：前方多少身位内的鱼/肉会被卷（行为常量）
const HUAN_FENG_LA_ZUI_XIAO_DIAN := 0.5  # 唤风帮吃：半角 60°（cos60° = 0.5）
const HUAN_FENG_LA_SHEN_WEI := 5.0  # 唤风帮吃：每秒卷多少身位


func _geng_xin_huan_feng_la(delta: float) -> void:
	# 帮吃（2026-11-28）：洋流前方 6 身位、半角 60° 的锥形里，吞得下的鱼和场上的肉块
	# 以 5 身位/秒卷向玩家——进嘴圈照常走 _chi_zui_bian（门槛不变，首领/鱼王不卷）
	var su: float = HUAN_FENG_LA_SHEN_WEI * yu._shen_wei() * maxf(0.0, delta)
	var ban: float = HUAN_FENG_LA_JU_SHEN_WEI * yu._shen_wei()
	var fang: Vector2 = yu._huan_feng_fang.normalized()
	# 落点 = 嘴尖（2026-11-28）：进化形态的嘴不在身体中心，卷到中心的鱼卡在身体里进不了嘴圈。
	# 锥形（够不够近、在不在前方）仍按身体中心量，只有「卷去哪」改成嘴尖；基础形态嘴 = 中心 = 旧行为
	var xin: Vector2 = yu.zui_jian_dian()
	var la_le := false
	for mu in yu.di_ren_lie():
		if not yu._ke_ji_neng_tun(mu) or not yu._tun_de_xia(mu):
			continue
		var cha: Vector2 = mu.global_position - yu.global_position
		if cha.length() <= 0.001 or cha.length() > ban or cha.normalized().dot(fang) < HUAN_FENG_LA_ZUI_XIAO_DIAN:
			continue
		if _la_xiang_zui(mu, xin, su):
			la_le = true
	for rou in yu.get_tree().get_nodes_in_group(&"rou_kuai"):
		var cha: Vector2 = rou.global_position - yu.global_position
		if cha.length() <= 0.001 or cha.length() > ban or cha.normalized().dot(fang) < HUAN_FENG_LA_ZUI_XIAO_DIAN:
			continue
		if _la_xiang_zui(rou, xin, su):
			la_le = true
	if la_le:
		_huan_feng_er_duan(xin, fang, delta)


func _huan_feng_er_duan(xin: Vector2, fang: Vector2, delta: float) -> void:
	# 唤风二段（批次 4）：洋流真卷到东西了才放——首次卷到补一口大风涡，
	# 之后每 0.5 秒在嘴尖续一小口，特效跟着「效果触发」走，不再只有一个挂身光圈
	if not yu._huan_feng_er_yan:
		yu._huan_feng_er_yan = true
		TeXiaoKu.bo_ming_yuan_su(&"huan_feng", yu.get_parent(), xin, yu.ti_chang() * 2.0, {"jiao": fang.angle()})
		TeXiaoZengQiang.bo(&"zq_feng_juan_er", yu.get_parent(), xin, yu.ti_chang() * 2.0,
				{"jiao": fang.angle(), "chi_xu": 0.6})  # 位图增强层：大风涡（程序特效打底）
		return
	yu._huan_feng_er_ji -= delta
	if yu._huan_feng_er_ji <= 0.0:
		yu._huan_feng_er_ji = 0.5
		TeXiaoKu.bo_ming_yuan_su(&"huan_feng", yu.get_parent(), xin, yu.ti_chang() * 1.0, {"jiao": fang.angle()})
		TeXiaoZengQiang.bo(&"zq_feng_juan_er", yu.get_parent(), xin, yu.ti_chang() * 1.0,
				{"jiao": fang.angle(), "chi_xu": 0.5})  # 位图增强层：续小风涡（程序特效打底）


func _la_xiang_zui(mu: Node2D, xin: Vector2, bu: float) -> bool:
	# 把鱼/肉朝嘴尖推最多 bu 像素；已在嘴尖上就不动（不越过、不来回抖）。返回是否真推动了
	var cha: Vector2 = xin - mu.global_position
	if cha.length() > 0.001:
		mu.global_position += cha.normalized() * minf(bu, cha.length())
		return true
	return false


func _xi_yin_bang_chi(ban_jing: float, shen_wei_su: float, delta: float, yuan: Vector2 = Vector2.INF) -> void:
	# 帮吃通用（2026-11-28）：以 yuan（默认玩家中心）为圆心，ban_jing 内「吞得下的鱼」和场上的肉块
	# 一律以 shen_wei_su 身位/秒拖向嘴尖；首领/吞不下的鱼不受影响。太岁诱饵肉自己由回收段单独拖，这里跳过。
	if ban_jing <= 0.0:
		return
	var bu: float = shen_wei_su * yu._shen_wei() * maxf(0.0, delta)
	var xin: Vector2 = yu.zui_jian_dian()
	var zhong: Vector2 = yu.global_position if yuan == Vector2.INF else yuan
	for mu in yu.di_ren_lie():
		if yu._ke_ji_neng_tun(mu) and yu._tun_de_xia(mu) and zhong.distance_to(mu.global_position) <= ban_jing:
			_la_xiang_zui(mu, xin, bu)
	if yu.is_inside_tree():
		for rou in yu.get_tree().get_nodes_in_group(&"rou_kuai"):
			if rou is Node2D and rou != yu._tai_sui_rou and zhong.distance_to(rou.global_position) <= ban_jing:
				_la_xiang_zui(rou, xin, bu)


func _bang_chi_si_rou(mu: Node2D, zhi_kou := 0.5) -> bool:
	# 帮吃通用：从普通鱼（非首领）身上撕下一块肉；被撕软的鱼 3 秒内进嘴免门槛整吞
	# zhi_kou 是这一口的直扣量：默认 0.5（鱼体 BANG_CHI_SI_ROU_SHANG），雷眼锁定/棘冠反甲帮吃成长后按档位传更大的值（2026-11-29）
	if not yu._ke_ji_neng_tun(mu):
		return false
	# 撕肉这一口直扣（无视减伤/反甲，不走 shou_dao_yao_ji：不算玩家的「咬击」，不触发记仇连击）
	mu.shou_zhi_jie_shang(zhi_kou)
	if not is_instance_valid(mu) or mu.get("si_le"):
		return false
	mu.diao_rou(1, 0.5)
	yu.jia_ji_neng_tun_mian_jian(mu, yu.JI_NENG_TUN_MIAN_MIAO)
	if yu.get_parent() != null:
		TeXiaoKu.bo_ming(&"si_lie_rou_kuai", yu.get_parent(), mu.global_position, TeXiaoKu.ti_kuan(mu) * 0.6)
	return true


func zhuan_shu_feng_xi_shu(npc: Node2D, fang := Vector2.ZERO) -> float:
	# 唤风对外契约：NPC 游速倍率——顺着洋流 ×1.3，逆着 ×0.75，横向不判
	# 传真实移动方向（点积），不传就退回旧 fangxiang 标量，兼容测试/旧调用
	if yu._huan_feng_sheng_yu <= 0.0:
		return 1.0
	if fang == Vector2.ZERO:
		var npc_fang = npc.get("fangxiang")
		if npc_fang == null:
			return 1.0
		fang = Vector2(float(npc_fang), 0.0)
	if fang.length_squared() < 0.000001:
		return 1.0
	var dian := fang.normalized().dot(yu._huan_feng_fang.normalized())
	if dian >= 0.25:
		return float(yu._huan_feng_bei)
	if dian <= -0.25:
		return float(yu._huan_feng_ni_bei)
	return 1.0


# ---- 幽灵齐射 / 破空俯冲（批次 84 第三刀续搬）----

func _shi_fang_you_ling(neng: NengLi, dang: int) -> void:
	# 幽灵齐射（批次 4 拖动版）：拖动瞄准落点，落点散布圈（luo_ban 身位）内齐射 N 发
	# 幻影炮弹（葵花散布、间隔 0.4 秒依次炸开），每发 1.5 身位、掉肉 0.6 级
	yu._you_ling_dan.clear()
	var fang: Vector2 = yu._miao_zhun_fang(yu._chao_xiang_fang())
	var ban: float = minf(yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei(),
			yu.ti_chang() * yu.FAN_WEI_SHANG_BEI)  # 批次 5：弹着爆圈属范围圈，上限体长×1.5
	var shang: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	if yu.SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		shang *= yu._shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算，入弹表后各发同享）
	var luo_ban: float = minf(maxf(0.5, yu._zhuan_shu_zhi(neng, &"luo_ban", dang)) \
			* yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei(),
			yu.ti_chang() * yu.FAN_WEI_SHANG_BEI)  # 批次 5：散布圈上限体长×1.5（范围圈类）
	var luo_dian: Vector2 = yu._miao_zhun_luo_dian if yu._miao_zhun_luo_dian.x != INF \
			else yu.global_position + fang * minf(4.0 * yu._shen_wei(),
					yu.ti_chang() * yu.WEI_YI_SHANG_BEI)  # 无表现层直放：前方 4 身位，位移类上限体长×3
	yu.dang_qian_jiao = (luo_dian - yu.global_position).angle()
	if absf(fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = fang.x < 0.0
	# 起点走嘴尖（#5 幽灵齐射，批次 B2，2026-11-27）：长吻形态从鱼身中心出招是「隔空发射」。
	# 必须先翻身再取嘴尖：嘴位偏移随 flip_h 取反，掉头放时先取会取到翻身前那一侧的嘴
	var qi: Vector2 = yu.zui_jian_dian()
	var shu: int = yu.SHU_ZHI.YOU_LING_QI_SHE_SHU
	for i in shu:
		# 葵花散布（确定性）：散点均匀铺满落点圈，测试可复现、观感比随机撒更像「齐射覆盖」
		var pian := TAU * (float(i) + 0.5) / float(shu) + 0.7
		var ban_c := luo_ban * sqrt((float(i) + 0.5) / float(shu))
		var dian := luo_dian + Vector2.RIGHT.rotated(pian) * ban_c
		yu._you_ling_dan.append({
			"dian": dian,
			"jiao": (dian - qi).angle(),  # 每发各自的弹道角：落点特效按它旋转，不再恒朝右
			"sheng_yu": yu.SHU_ZHI.YOU_LING_QI_SHE_JIAN_GE * float(i + 1),
			"ban_jing": ban,
			"shang": shang,
		})


func _geng_xin_you_ling(delta: float) -> void:
	if yu._you_ling_dan.is_empty():
		return
	var sheng: Array[Dictionary] = []
	for dan in yu._you_ling_dan:
		dan["sheng_yu"] = float(dan["sheng_yu"]) - delta
		if float(dan["sheng_yu"]) <= 0.0:
			_bao_you_ling_dan(dan)
		else:
			sheng.append(dan)
	yu._you_ling_dan = sheng


func _bao_you_ling_dan(dan: Dictionary) -> void:
	var dian: Vector2 = dan["dian"]
	var ban := float(dan["ban_jing"])
	var shang := float(dan["shang"])
	var ji_tui: float = yu.SHU_ZHI.YOU_LING_QI_SHE_JI_TUI * yu._shen_wei()
	# v2 幽灵齐射：幽蓝炮弹在落点炸开，尺寸随玩家体长；批次 11：旧像素涡纹回退退役；
	# 落点爆带 mian_cd——一轮齐射多弹连爆是弹幕机制表现（拦了就只剩第一发冒爆点）
	# jiao = 该发弹道角（#5 全向，2026-11-27）：落点特效的朝向跟施放方向一致
	TeXiaoKu.bo_ming(&"jn_you_ling_qi_she", yu.get_parent(), dian, yu.ti_chang() * 1.2,
			{"jiao": float(dan.get("jiao", 0.0)), &"mian_cd": true})
	for mu in yu.di_ren_lie():
		if dian.distance_to(mu.global_position) > ban:
			continue
		_zhuan_shu_shang_npc(mu, shang)
		var cha: Vector2 = mu.global_position - dian
		if cha.length_squared() < 0.001:
			cha = Vector2.RIGHT.rotated(randf() * TAU)
		if mu.has_method("tui_kai"):
			mu.call("tui_kai", cha.normalized(), ji_tui)  # 船：no-op


func _shi_fang_fu_chong(neng: NengLi, dang: int) -> void:
	# 破空俯冲：跃出水面 2 秒（离场无敌 + 仍可移动，落点自然就是可控的）；滑翔翼再延 0.5 秒
	yu._fu_chong_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._fu_chong_li_chang = true  # 跃出水面：这期间只可调落点，不能咬/吃/放别的主动
	yu._fu_chong_ban_jing = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	yu._fu_chong_shang_hai = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	# 真位移（批次 C，#11，2026-11-27）：以前只播特效，鱼原地漂 2 秒，冲击波炸在脚下。
	# 现在沿释放方向匀速俯冲一段（滑翔翼延长的 0.5 秒照常多滑半段），摇杆仍可微调落点
	var fu_fang: Vector2 = yu._chao_xiang_fang()
	yu._fu_chong_fang = fu_fang
	yu._fu_chong_su_du = yu._fu_chong_ban_jing * yu.PO_KONG_CHONG_JU_BEI / maxf(0.05, yu._fu_chong_sheng_yu)
	var yi := ZhangBen.zhao_bei_dong(&"hua_xiang_yi")
	# 2026-11-28 修：层数为 0（存档恢复丢弃）不算装备，滑翔延长和气流环都不出
	if yi != null and ZhangBen.dang_qian_bei_dong_ceng(&"hua_xiang_yi") > 0:
		yu._fu_chong_sheng_yu += yi.dang_zhi(&"shu_zhi", 1)
		# 滑翔翼（被动）：延长的滑翔窗口里青绿气流环贴身（TASK-032）
		TeXiaoKu.bo_bei_dong(&"hua_xiang_yi", yu, null, {"gen_sui": yu})
	yu.dang_qian_jiao = fu_fang.angle()
	if absf(fu_fang.x) > 0.05:
		yu.get_node("AnimatedSprite2D").flip_h = fu_fang.x < 0.0
	yu.jin_ru_wudi(yu._fu_chong_sheng_yu)
	# v2 破空俯冲：跃出水面时幽紫冲击，尺寸随体长；jiao = 俯冲方向；批次 11：旧像素气泡回退退役
	TeXiaoKu.bo_ming(&"jn_po_kong_fu_chong", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.5,
			{"jiao": fu_fang.angle()})


func _luo_di_fu_chong() -> void:
	# 落点轰炸：2.5 身位内掉肉 1 级 + 硬直 0.5 秒（boss 免疫硬直，伤害照吃）
	yu._fu_chong_li_chang = false  # 落地回到正常态：嘴圈/咬/吃恢复
	var ban: float = yu._fu_chong_ban_jing
	var shang: float = yu._fu_chong_shang_hai
	# v2 破空俯冲落点：落地冲击波盖住判定圈；批次 11：旧像素涡纹回退退役（起手/落点间隔 >2s，不受 1.5s CD 影响）
	TeXiaoKu.bo_ming(&"jn_po_kong_fu_chong", yu.get_parent(), yu.global_position, ban * 2.0)
	for mu in yu.di_ren_lie():
		if yu.global_position.distance_to(mu.global_position) > ban:
			continue
		_zhuan_shu_shang_npc(mu, shang)
		if mu.has_method("ding_zhu"):
			mu.call("ding_zhu", yu.SHU_ZHI.PO_KONG_FU_CHONG_DING_ZHU)  # 船：限时硬控
	yu._fu_chong_ban_jing = 0.0
	yu._fu_chong_shang_hai = 0.0


# ---- 孔雀幻影 / 石化之瞳 / 棘冠反甲（批次 84 第四刀，从 yu.gd 分权）----

func _shi_fang_kong_que(neng: NengLi, dang: int) -> void:
	# 孔雀幻影：2 个独立游动幻影 5 秒；NPC 咬到幻影 → 毒晕 40% + 掉肉 0.2 级
	# 幻影是真节点（YouErQiPao + 玩家同款动画）：NPC 会把它当目标追、贴脸咬破
	_qing_kong_que_ying()
	# #4 孔雀幻影残光（2026-11-27）：连放时上一发的虹彩环还在播，叠成两层——先收旧的
	if yu._kong_que_fx != null and is_instance_valid(yu._kong_que_fx) and yu._kong_que_fx.has_method("stop_vfx"):
		yu._kong_que_fx.call("stop_vfx")
	elif is_instance_valid(yu._kong_que_fx) and yu._kong_que_fx is AnimatedSprite2D:
		# 批次27：本体层换成序列帧贴图节点（无 stop_vfx），连放时直接回收上一发（等效旧收场，防叠环）
		# 先 is_instance_valid 再 is：_kong_que_fx 可能持有已释放实例（Godot 4 对 freed 实例做 is 判断会报错中止函数）
		yu._kong_que_fx.queue_free()
	yu._kong_que_fx = null
	yu._kong_que_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._kong_que_xiang = 0.0
	yu._kong_que_ming_zhong.clear()
	var du: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var shang: float = yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	var ben: AnimatedSprite2D = yu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var kuang: SpriteFrames = ben.sprite_frames
	# 帮吃成长（2026-11-29）：幻影数按档读（2→3→4）；幻影引鱼圈也跟 la_ban 档位走（3→3.75→4.5 身位）
	for i in maxi(yu.SHU_ZHI.KONG_QUE_HUAN_YING_SHU, int(round(neng.dang_zhi(&"ying_shu", dang)))):
		var ying := YouErQiPao.new()
		ying.chi_xu = yu._kong_que_sheng_yu
		ying.ban_jing = maxf(1.0, neng.dang_zhi(&"la_ban", dang)) * yu._shen_wei()  # 吸引 NPC 的半径：身位内会来追幻影
		ying.bu_shang_fu = true
		ying.wei_zhuang_frames = kuang
		ying.huan_ying_zhu = yu
		ying.huan_ying_du = du
		ying.huan_ying_diao_rou = shang
		ying.scale = yu.scale
		ying.position = yu.global_position + Vector2.RIGHT.rotated(float(i) * PI) * 2.2 * yu._shen_wei()
		yu.get_parent().add_child(ying)
		yu._kong_que_ying.append(ying)
		# 批次 4（2026-11-30）：旧「幻影光环」（每条幻影挂一圈循环虹彩环）废弃，
		# 换成残影拖尾——游动时每 0.12 秒留一张渐隐快照（_geng_xin_kong_que 里统一撒）
	# v2 孔雀幻影：范围填充（2026-11-28）——开技环不再随体型拉大，改在身周撒多份原始大小的
	# 小虹彩闪（幻影四散的观感），体型越大份数越多，单份封顶 225px；批次 11：旧像素涡纹回退退役
	yu._kong_que_fx = TeXiaoKu.bo_ming(&"jn_kong_que_huan_ying", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.6,
			{"tian": &"san", "tian_kuan": yu.ti_chang() * 1.6})


func _geng_xin_kong_que(delta: float) -> void:
	if yu._kong_que_sheng_yu <= 0.0:
		return
	yu._kong_que_sheng_yu = maxf(0.0, yu._kong_que_sheng_yu - delta)
	yu._kong_que_xiang += delta
	# 批次 4 残影拖尾：每 0.12 秒给每条幻影留一张渐隐快照（旧的循环虹彩环已废弃）。
	# 放在装备查找之前——残影只依赖在场幻影，练习场跨形态直调也能留影
	yu._kong_que_tuo_ji += delta
	if yu._kong_que_tuo_ji >= 0.12:
		yu._kong_que_tuo_ji = 0.0
		for ying_tu in yu._kong_que_ying:
			if is_instance_valid(ying_tu):
				# 幻影本体是 YouErQiPao（不是序列帧），快照要传它内部的 _biao 动画节点
				TeXiaoKu.can_ying(yu.get_parent(), ying_tu, Color(1.0, 0.75, 0.95, 0.5), 0.35,
						ying_tu.get("_biao") as AnimatedSprite2D)
	var neng := ZhangBen.zhao_zhu_dong(&"kong_que_huan_ying")
	if neng == null:
		_qing_kong_que_ying()
		yu._kong_que_sheng_yu = 0.0
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var du: float = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var shang: float = yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	var ban: float = yu.SHU_ZHI.KONG_QUE_HUAN_YING_BAN_JING * yu._shen_wei()
	for i in yu._kong_que_ying.size():
		var ying: Node2D = yu._kong_que_ying[i]
		if not is_instance_valid(ying):
			continue
		var jiao: float = float(i) * PI + yu._kong_que_xiang * 0.7
		ying.global_position = yu.global_position + Vector2(cos(jiao), sin(jiao)) * 2.2 * yu._shen_wei()
	# 帮吃（2026-11-28）：幻影身边 la_ban 身位内的鱼和肉块被引住，以 la_su 身位/秒吸向嘴尖（数值在档位表里）
	var la_ban: float = maxf(0.0, neng.dang_zhi(&"la_ban", dang)) * yu._shen_wei()
	var la_su: float = maxf(0.0, neng.dang_zhi(&"la_su", dang))
	if la_ban > 0.0 and la_su > 0.0:
		for ying in yu._kong_que_ying:
			if is_instance_valid(ying):
				_xi_yin_bang_chi(la_ban, la_su, delta, ying.global_position)
	for mu in yu.di_ren_lie():
		for ying in yu._kong_que_ying:
			if is_instance_valid(ying) and ying.global_position.distance_to(mu.global_position) <= ban:
				_kong_que_ying_bei_yao(mu, du, shang)
				break
	if yu._kong_que_sheng_yu <= 0.0:
		_qing_kong_que_ying()


func _kong_que_ying_bei_yao(yu_npc: Node2D, du: float, shang: float) -> void:
	# 幻影被「攻击」的统一结算口：主动贴脸 / NPC 真咬幻影都走这里，同一目标只吃一次
	if yu_npc == null or not is_instance_valid(yu_npc) or yu_npc.get("si_le") == true:
		return
	var jian := yu_npc.get_instance_id()
	if yu._kong_que_ming_zhong.has(jian):
		return
	yu._kong_que_ming_zhong[jian] = true
	_zhuan_shu_shang_npc(yu_npc, shang, 0.0, du)
	# 毒爆反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD，多幻影连咬只冒一次）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), yu_npc.global_position,
			TeXiaoKu.ti_kuan(yu_npc) * 0.8, {"chi_xu": 0.8})


func _qing_kong_que_ying() -> void:
	for ying in yu._kong_que_ying:
		if is_instance_valid(ying):
			ying.queue_free()
	yu._kong_que_ying.clear()


func _shi_fang_shi_hua(neng: NengLi, dang: int) -> bool:
	# 石化之瞳（批次 4 拖动版）：拖动瞄准方向 → 前摇 0.6 秒（原地不动）后，该方向 60° 扇形 4 身位内全部石化 2 秒
	var fang: Vector2 = yu._miao_zhun_fang(yu._chao_xiang_fang())
	var ju: float = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	# 阶梯质变（2026-11-29 档3）：扇形半角 30°→45°
	if _zhao_zhui_jin_fan_wei(fang, ju,
			deg_to_rad(yu.SHU_ZHI.SHI_HUA_BAN_JIAO + yu._zhuan_shu_zhi(neng, &"ban_jiao_kuo", dang))) == null:
		return false
	yu._shi_hua_neng = neng
	yu._shi_hua_qian_yao = yu.SHU_ZHI.SHI_HUA_QIAN_YAO
	yu.dang_qian_jiao = fang.angle()
	# jiao（#10a 石化之瞳，2026-11-27）：瞳光是「朝右画」的凝视光锥，不转就恒朝右，
	# 与按 dang_qian_jiao 判定的 60° 扇形对不上；前摇期间每帧再跟一次手（见 _geng_xin_zhuan_shu）
	yu._shi_hua_qian_fx = TeXiaoKu.bo_ming(&"jn_shi_hua_zhi_tong", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.4,
			{"jiao": yu.dang_qian_jiao})  # 批次27：本体层换序列帧贴图；目标石化裂纹反馈走旧键保留
	return true


func _fang_shi_hua() -> void:
	var neng: NengLi = yu._shi_hua_neng
	yu._shi_hua_neng = null
	# 前摇瞳光收掉：释放生效特效已经在播，再叠一层前摇光就是「现在的+之前的」糊一块
	if yu._shi_hua_qian_fx != null:
		if is_instance_valid(yu._shi_hua_qian_fx) and yu._shi_hua_qian_fx.has_method("stop_vfx"):
			yu._shi_hua_qian_fx.call("stop_vfx")
		yu._shi_hua_qian_fx = null
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var fang := Vector2.RIGHT.rotated(yu.dang_qian_jiao)
	var ju: float = yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu._shen_wei()
	var shi: float = yu._zhuan_shu_zhi(neng, &"chi_xu", dang) \
			* ZhangBen.tao_zhuang_kong_zhi_shi_chang_bei()  # 批次 42（冰渊之握接入点）：石化也是玩家施加的控制，时长吃套装加成
	var yuan_jiao := fang.angle()
	# 阶梯质变（2026-11-29 档3）：扇形半角 30°→45°（与施放判定同一口径）
	var ban_jiao: float = yu.SHU_ZHI.SHI_HUA_BAN_JIAO + yu._zhuan_shu_zhi(neng, &"ban_jiao_kuo", dang)
	TeXiaoZengQiang.bo(&"zq_shi_hua_bo", yu.get_parent(), yu.global_position, ju * 1.2,
			{"jiao": yuan_jiao})  # 位图增强层：石化扇面波纹从玩家身上展开（程序特效打底）
	for mu in yu.di_ren_lie():
		var cha: Vector2 = mu.global_position - yu.global_position
		if cha.length() > ju:
			continue
		if absf(wrapf(cha.angle() - yuan_jiao, -PI, PI)) > deg_to_rad(ban_jiao):
			continue
		yu._kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——boss 免疫石化也照吃
		var shang_le: bool = mu.has_method("jia_zhuang_tai") and bool(mu.call("jia_zhuang_tai", &"shi_hua", shi))
		if not shang_le and mu.get("shi_boss") == true:
			# #10b（批次 D，2026-11-27）：首领免疫石化，但原来一点反应都没有，像技能空放。
			# 给「它扛住了」的反馈：头顶闪 0.4 秒灰白光环 + 闪白，不播完整石化
			TeXiaoKu.gua_zhuang_tai(&"shi_hua", mu, 1.0, {"chi_xu": 0.4})
			if mu.has_method("di_kang_fan_kui"):
				mu.call("di_kang_fan_kui")
				# 反馈音：音效表里没有专门的「格挡/抵抗」音，先借咬击的闷响顶一下（要有专属音需补素材）
				YinXiang.fang(&"yao")
		if shang_le:
			# 船：状态限时（1.2 秒上限 + 抗性），受击倍率只对玩家来源生效
			mu.set("shi_hua_shou_shang_bei", 1.0 + yu._zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0)
			# v2 石化生效：目标身上灰白石化裂纹，尺寸随目标体长；批次 11：旧像素电光回退退役；
			# 生效特效带 mian_cd——0.6s 前摇后立刻生效，同 key 会被前摇特效的 CD 拦掉（石化核心反馈不能丢）
			TeXiaoKu.bo_ming_yuan_su(&"shi_hua_tong", yu.get_parent(), mu.global_position,
					TeXiaoKu.ti_kuan(mu) * 1.2, {&"mian_cd": true})


func _shi_fang_ji_guan(neng: NengLi, dang: int) -> void:
	# 棘冠反甲：4 秒内反弹所受伤害 40%，反弹附毒晕 25%/次
	yu._ji_guan_sheng_yu = yu._zhuan_shu_zhi(neng, &"chi_xu", dang)
	yu._ji_guan_fan_bei = yu._zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0
	yu._ji_guan_du = yu._zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	# v2 棘冠反甲：荆棘环展开，直径随体长；批次 11：旧像素鳞闪回退退役
	# 批次 4（2026-11-30）：gen_sui 跟身——荆棘环跟着玩家游，不再钉死在施放位置
	TeXiaoKu.bo_ming(&"jn_ji_guan_fan_jia", yu.get_parent(), yu.global_position,
			yu.ti_chang() * 1.4, {"chi_xu": yu._ji_guan_sheng_yu, "gen_sui": yu})  # 批次27：本体层换序列帧贴图；受击触发反馈走旧键保留


# ---- 共生系（近身即麻/共生海葵/多头容错，批次 84 第四刀续搬）----

func _jin_shen_ji_ma_ji(delta: float) -> void:
	# 近身即麻：每 1 秒给 1.5 身位内所有 NPC +15% 毒晕；
	# 帮吃（2026-11-28）：同一拍里，圈内的普通鱼被麻软撕下一块肉（3 秒免门槛整吞），吞得下的再被拖向嘴尖
	var neng := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if neng == null:
		return
	yu._jin_shen_ji_shi += delta
	if yu._jin_shen_ji_shi < yu.SHU_ZHI.JIN_SHEN_JI_MA_MIAO:
		return
	yu._jin_shen_ji_shi -= yu.SHU_ZHI.JIN_SHEN_JI_MA_MIAO
	# 帮吃成长（2026-11-29）：麻圈半径按当前层读（1.5→1.875→2.25 身位）
	var ban: float = neng.dang_zhi(&"ban_jing", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"jin_shen_ji_ma"), 1)) * yu._shen_wei()
	var du := ZhangBen.bei_dong_zhi(&"jin_shen_ji_ma")
	for mu in yu.di_ren_lie():
		if yu.global_position.distance_to(mu.global_position) <= ban:
			if mu.has_method("jia_du_yun"):
				mu.call("jia_du_yun", du, true)  # 船：毒晕条满后短失控，受抗性约束；批次 42：玩家施加
			yu._kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——体型上限×0.2，无视敌人大小
	for mu in yu.di_ren_lie():
		if yu.global_position.distance_to(mu.global_position) <= ban and _bang_chi_si_rou(mu) and yu._tun_de_xia(mu):
			_la_xiang_zui(mu, yu.zui_jian_dian(), yu.JIN_SHEN_LA_SHEN_WEI * yu._shen_wei())


func _gong_sheng_hai_kui_ji(delta: float) -> void:
	# 共生海葵：每 4 秒对 3 身位内最近的敌人放毒雾：毒晕 20% + 每秒掉肉 0.1 级×3 秒
	var neng := ZhangBen.zhao_bei_dong(&"gong_sheng_hai_kui")
	if neng == null:
		return
	var jian_ge: float = neng.nei_bu_leng_que if neng.nei_bu_leng_que > 0.0 else yu.SHU_ZHI.GONG_SHENG_HAI_KUI_JIAN_GE
	jian_ge *= yu._fan_wei_pin_lv_bei(&"gong_sheng_hai_kui", true)  # 批次31：范围类升级——触发间隔每级 ×0.8（被动按层数）
	yu._gong_sheng_ji_shi += delta
	if yu._gong_sheng_ji_shi < jian_ge:
		return
	yu._gong_sheng_ji_shi -= jian_ge
	var ban: float = neng.dang_zhi(&"ban_jing", 1) * yu._shen_wei()
	var mu: Node2D = null
	var zui_ju := INF
	for lie_mu in yu.di_ren_lie():
		var ju := yu.global_position.distance_squared_to(lie_mu.global_position)
		if ju <= ban * ban and ju < zui_ju:
			zui_ju = ju
			mu = lie_mu
	if mu == null:
		return
	if mu.has_method("jia_du_yun"):
		mu.call("jia_du_yun", neng.dang_zhi(&"shu_zhi", 1), true)  # 批次 42：玩家施加的控制
	var shi: float = neng.dang_zhi(&"chi_xu", 1)
	if shi <= 0.0:
		shi = yu.SHU_ZHI.GONG_SHENG_HAI_KUI_SHI_CHANG
	if mu.has_method("jia_qiang_suan"):
		mu.call("jia_qiang_suan", shi, neng.dang_zhi(&"fu_shu_zhi", 1), false)  # 毒雾的酸蚀不带「被咬 ×2」
	yu._kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
	# 共生毒雾毒洼反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), mu.global_position,
			TeXiaoKu.ti_kuan(mu) * 0.9, {"chi_xu": 1.0})


func _duo_tou_rong_cuo_chu_fa() -> void:
	# 多头容错：掉肉后 3 秒内「电系」主动冷却清零；内部 CD 8 秒。分类读能力表的 lei_bie 标签
	var neng := ZhangBen.zhao_bei_dong(&"duo_tou_rong_cuo")
	if neng == null or yu.nei_bu_leng_que_sheng(&"duo_tou_rong_cuo") > 0.0:
		return
	yu._duo_tou_chuang_kou = 3.0  # 窗口先开：这 3 秒内新放的电系技能也会被清零
	var you := false
	for bian_hao in yu.zhu_dong_leng_que.keys():
		if float(yu.zhu_dong_leng_que[bian_hao]) <= 0.0:
			continue
		var zd := ZhangBen.zhao_zhu_dong(bian_hao)
		if zd != null and zd.lei_bie.has(&"dian_xi"):
			yu.zhu_dong_leng_que[bian_hao] = 0.0
			you = true
	yu._dong_nei_bu_leng_que(&"duo_tou_rong_cuo", neng.nei_bu_leng_que)
	if you:
		# 多头容错（被动）：断头幽灵电弧重连 + 群头复明（TASK-032）
		if TeXiaoKu.bo_bei_dong(&"duo_tou_rong_cuo", yu) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_dian_gan", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.1)
