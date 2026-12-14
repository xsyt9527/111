class_name YuYaoJiKu
extends RefCounted
# 咬击管家（批次 85 第四刀，2026-12-14 从 yu.gd 分权）：
# 可咬门槛/咬不动提示/手动入口/咬击结算主链/手动命中特效/咬伤经验/开局隐藏倍率/
# 事件经验统一出口/咬击被动联动（毒腺·撕裂齿·雷眼·腐肉·近身即麻·船版折算）/
# 咬击目标选择/最近部位。
# 行为在组件、状态在鱼（冷却/狂暴/暴食/血腥/弱点锁定/咬伤经验累计/咬后免伤窗等窗口字段
# 与 yao_qu 咬击区全部留鱼体）；组件经反向引用 `yu` 读写。吃/整吞入口（_chi_diao/_tun_chi_maichong）
# 此刻仍留鱼体（批次 85 第五刀再搬），组件经 `yu.` 门面调；被动倍率经 yu._ruo_dian_bei 等门面走强化库。

var yu: Node2D = null  # 反向引用玩家鱼（yu.gd 在 _init 注入；门面 _jie 幂等补注）


func ke_yao_mu_biao(mu_biao: Node2D) -> bool:
	# 首领门槛：首艘机械船门槛等级（Lv.6）前普通咬击无效（专属直伤不在此列，
	# 避免低等级靠直伤磨死鲸鲨/机械船）；沿用三次遭遇的最低门槛
	if mu_biao == null:
		return false
	return not (mu_biao.get("shi_boss") == true and ZhangBen.deng_ji < ZhangBen.CHUAN_DENG_JI_MEN_JIAN[0])


func _boos_yao_bu_dong() -> void:
	# 咬不动首领：一次性提示，让玩家知道是等级门槛而不是操作问题
	if yu._boos_yao_bu_dong_ti_shi:
		return
	yu._boos_yao_bu_dong_ti_shi = true
	var chang_jing := yu.get_tree().current_scene
	if chang_jing != null and chang_jing.has_method("_xian_shi_xiao_xi"):
		chang_jing.call("_xian_shi_xiao_xi", "鲸鲨皮糙肉厚，Lv.5 才咬得动")


func yao_ji_shou_dong() -> bool:
	# 手动咬击入口：右下角攻击键按下时调用（仅在机械船战斗期间显示）
	# 2026-11-17：与自动咬完全分开——自己的 2 秒冷却、命中伤害 ×1.5
	# 手动冷却中/冲撞中/失控 → 直接拒绝；空挥由 _chang_shi_yao_ji 返回 false 且不进冷却
	# 返回 true 表示真的咬中（按钮侧只看返回值，不重复结算伤害）
	if yu._shou_dong_leng_que > 0.0 or yu._chong_zhuang_sheng_yu > 0.0 \
			or ZhangBen.zai_kong_zhi():
		return false
	return _chang_shi_yao_ji(true)


func _chang_shi_yao_ji(shou_dong := false) -> bool:
	# 咬击结算：自动（shou_dong=false）与手动（shou_dong=true）同一套目标/伤害/联动
	# 自动咬击：咬击区里挑最近的、咬得动的目标；咬头且体型够大 → 直接带走
	# 返回是否真的咬中（TASK-029 手动攻击键与 TASK-026 咬伤经验都靠它；旧调用可忽略返回值）
	var mu_biao: Node2D = _yao_ji_mu_biao()
	if mu_biao == null:
		return false  # 空挥不进冷却
	# A3：基础 0.5 秒一口；狂暴撕咬窗口翻倍攻速（0.25 秒）
	# A8：消化期间再咬，咬速 -30%（冷却 ×1/(1-0.3)）
	if shou_dong:
		yu._shou_dong_leng_que = yu.SHOU_DONG_YAO_JI_JIAN_GE  # 手动键独立 2 秒：自动咬的冷却不占这条
	else:
		var jian_ge: float = yu.YAO_JI_LENG_QUE
		if yu._kuang_bao_sheng_yu > 0.0:
			jian_ge = yu.SHU_ZHI.KUANG_BAO_JIAN_GE
		if yu._lian_tun_sheng_yu > 0.0:
			jian_ge *= yu.SHU_ZHI.LIAN_TUN_JIA_SU  # 连吞狂热：攻速再翻倍（可与狂暴撕咬叠加）
		if not yu._xiao_hua.is_empty():
			jian_ge *= 1.0 / (1.0 - yu.SHU_ZHI.XIAO_HUA_JIAN_SU)
		yu._yao_ji_leng_que = jian_ge  # 有目标才进冷却：空挥不计时
	YinXiang.fang(&"yao")  # 咬击音跟冷却同一时机：有声的一口才算真咬
	var bu := _zui_jin_bu_wei(mu_biao)
	var mu_ti_xing := float(mu_biao.get("tixing"))
	var shi_yu := mu_biao is YuNpc
	# 2026-11-10 难度修正：鲸鲨是 Lv.5 之后的高危猎物，Lv.5 前普通咬击咬不动
	if shi_yu and not ke_yao_mu_biao(mu_biao):
		_boos_yao_bu_dong()
		return false
	# 2026-11-09 专属技模块：吞食门槛可被放大（吞天门类专属被动；默认 ×1 完全不影响旧数值）
	if bu == "zhi_ming" and ZhanDou.zhi_ming_ke_sha(
			yu.tixing * yu.ZHUAN_SHU.wen(yu, &"tun_men_kan", {"mu": mu_biao}), mu_ti_xing):
		var yu_mu := mu_biao as YuNpc
		# 首领/鱼王不可整吞（鲸鲨要咬到残血、鱼王要打到败退），只有普通鱼才走吞食分支
		if yu_mu != null and yu_mu.get("shi_boss") != true and yu_mu.get("yu_wang") != true:
			pass  # 批次 4 定时隐身：整吞对象必然比自己小（吞得下），不再消耗潜伏/破隐
			if shou_dong:
				_bo_shou_dong_ming_zhong(yu_mu, bu)  # 整吞也在吞下前播一次手动命中特效
			yu._chi_diao(yu_mu)
			yu._tun_chi_maichong()
			if ZhangBen.bei_dong_zhi(&"da_wei_wang") > 0.0:
				TeXiaoKu.bo_bei_dong(&"da_wei_wang", yu)  # 大胃王：整吞后腹部消化热浪（被动补全批）
			return true  # 整吞不给普通咬伤经验：经验已按鱼种分值走消化槽
	# A2：普通咬击 = 对方当前体型 3%；机器船拿不到鱼体型，沿用旧公式（船战节奏不动）
	# A4：咬中鱼/首领的致命区 = ×3；机器船玻璃舱的 ×3 在 JiQiChuan 内部结算，不能叠两次
	var shang_hai := ZhanDou.yao_ji_shang_hai(yu.tixing, mu_ti_xing, yu.zui_ba) if shi_yu \
			else ZhanDou.jiu_yao_ji_shang_hai(yu.tixing, yu.zui_ba)
	if bu == "zhi_ming" and shi_yu:
		shang_hai = ZhanDou.zhi_ming_shang_hai(yu.tixing, mu_ti_xing, yu.zui_ba)
	if yu._qian_fu_zhun_bei and ZhangBen.zhuang_lei(&"qian_fu_tu_xi"):
		# 潜伏下一口（批次 4 定时隐身）：只有咬到「比自己大的鱼」才吃 ×2 并破隐；
		# 咬小鱼照常结算但倍率不消耗、不破隐（倍率留给下一个大的），持续到期自动现形
		if mu_ti_xing > yu.tixing:
			shang_hai *= ZhangBen.zhao_zhu_dong(&"qian_fu_tu_xi").shu_zhi
			yu._jie_chu_yin_shen()
	if yu._kuang_bao_sheng_yu > 0.0:
		shang_hai *= yu._kuang_bao_bei_lv  # 狂暴撕咬：窗口内每一口都按倍率结算
	if yu._bao_shi_sheng_yu > 0.0:
		shang_hai *= yu._bao_shi_bei_lv  # 暴食连锁：刚吞完鱼的下一口加倍
	shang_hai *= yu._ruo_dian_bei(mu_biao)  # 弱点洞察：只对锁定目标加伤
	var bei_ci_bei: float = yu._bei_ci_bei(mu_biao)  # 背刺直觉：咬到目标背后才加成
	shang_hai *= bei_ci_bei
	if bei_ci_bei > 1.0:
		TeXiaoKu.bo_bei_dong(&"bei_ci_zhi_jue", yu, mu_biao)  # 背刺命中：目标身上白色刺青+暴击星芒（被动补全批）
		# 批次 12（2026-12-02）用户实测「连咬一直闪」：连咬零特效——自动咬路径的 da_ji 打击感整删，只有手动攻击保留
	shang_hai *= yu._jue_jing_bei(mu_biao)  # 绝境反咬：目标比我大得越多，这一口越狠
	if shang_hai > 0.0 and ZhangBen.bei_dong_zhi(&"jue_jing_fan_yao") > 0.0 and mu_ti_xing > yu.tixing:
		TeXiaoKu.bo_bei_dong(&"jue_jing_fan_yao", yu)  # 绝境反咬（被动）：以小博大那一口的血红爆闪（TASK-032）
	if yu._xue_xing_sheng_yu > 0.0:
		shang_hai *= 1.0 + yu._xue_xing_yao_shang  # 血腥狂热满档：窗口内咬伤加成
	# G T1 被动：破甲龙鳞——对体型比我大的敌人咬伤 +30%（机械船 tixing=99 同样触发）
	var po_jia := ZhangBen.bei_dong_zhi(&"po_jia_long_lin")
	if po_jia > 0.0 and mu_ti_xing > yu.tixing:
		shang_hai *= 1.0 + po_jia / 100.0
		TeXiaoKu.bo_bei_dong(&"po_jia_long_lin", yu, mu_biao)  # 破甲龙鳞（被动）：咬穿厚甲的鳞光碎裂（TASK-032）
	# 2026-11-09 专属技模块：咬伤倍率（默认 ×1）；模块可读 mu/bu 做条件判定（如只对某鱼种生效）
	shang_hai *= yu.ZHUAN_SHU.wen(yu, &"yao_shang_bei", {"mu": mu_biao, "bu": bu})
	if shou_dong:
		# 手动命中 ×1.5：放在全部被动/专属倍率之后、真正掉肉之前；
		# 致命区整吞分支在上面已返回，不吃这个倍率，吞噬门槛也照旧
		shang_hai *= yu.SHOU_DONG_YAO_SHANG_BEI
	# B2 战绩：玩家对鱼/首领造成的掉肉总量（机器船不掉肉，不计）
	if shi_yu:
		ZhangBen.ji_zao_cheng_diao_rou(shang_hai)
	mu_biao.call("shou_dao_yao_ji", shang_hai, yu, bu)
	# 帮吃（2026-11-28）：弱点洞察锁定的目标，每咬中一口额外撕下一块肉——边咬边掉肉，咬完就地捡
	if yu._ruo_dian_sheng_yu > 0.0 and (mu_biao == yu._ruo_dian_mu_biao or yu._ruo_dian_mu_biao_lie.has(mu_biao)) \
			and yu._ke_ji_neng_tun(mu_biao):
		mu_biao.call("diao_rou", 1, 0.5)
		TeXiaoKu.bo_ming(&"si_lie_rou_kuai", yu.get_parent(), mu_biao.global_position,
				TeXiaoKu.ti_kuan(mu_biao) * 0.6)
	if shou_dong:
		_bo_shou_dong_ming_zhong(mu_biao, bu)  # 手动攻击命中才播像素命中特效
	# 2026-11-09 专属技模块：命中事件（吸血/上状态类被动在此结算）
	yu.ZHUAN_SHU.shi_jian(yu, &"yao_zhong", {"mu": mu_biao, "bu": bu, "shang_hai": shang_hai})
	_yao_ji_lian_dong(mu_biao, shang_hai)  # 咬击落定后的被动联动：毒腺上毒 / 撕裂齿掉肉
	# TASK-026 咬伤经验：必须放在全部联动之后，读目标最终体型——撕裂齿/腐肉诱饵额外掉的肉也算
	if shi_yu:
		_ji_suan_yao_shang_jing_yan(mu_biao as YuNpc, mu_ti_xing)
		# 咬中后 0.6 秒内，同一目标蹭到我的接触伤害 ×0.2：给“咬住再贴身”留缓冲，不双倍惩罚
		if mu_biao != null and is_instance_valid(mu_biao) and mu_biao.get("si_le") != true:
			yu._yao_ji_mian_shang_mu = mu_biao
			yu._yao_ji_mian_shang_ji_shi = yu.YAO_JI_MIAN_SHANG_SHI_JIAN
	return true


func _bo_shou_dong_ming_zhong(mu_biao: Node2D, bu: String) -> void:
	# 手动攻击命中特效（v2）：自动咬 / 空挥 / 咬不动都不播
	# 位置优先目标部位点（嘴 / 致命区 / 船体），没有 qu_dian 的目标退回身体中心；
	# 大小随施放者体长放大；致命区额外叠金色暴击爆点 + CRIT 数字
	var gen := yu.get_parent()
	var wei := mu_biao.global_position
	if mu_biao.has_method("qu_dian"):
		wei = mu_biao.call("qu_dian", bu)
	# 手动命中爆点（批次 11：旧像素火花回退退役，全走 v2 反馈库；ming_zhong 自带 1.5s 内置 CD）
	TeXiaoKu.bo_fan_kui(&"ming_zhong", gen, wei, mu_biao, 1.0, {"shi_zhe": yu})
	if bu == "zhi_ming" and mu_biao is YuNpc:
		TeXiaoKu.bo_fan_kui(&"zhi_ming", gen, wei, mu_biao, 1.0, {"shi_zhe": yu})  # 金色暴击爆点
		TeXiaoKu.bo_fan_kui(&"zhi_ming_shu", gen, wei, mu_biao)  # CRIT! 数字浮在致命区上方
		# 打击感中枢 1 档（2026-11-28）：致命区暴击那一下 2 帧顿帧 + 1 帧反色闪 + 朝目标的阻尼微震
		VfxImpact.da_ji(yu, 1, wei - yu.global_position, &"chi")


func _ji_suan_yao_shang_jing_yan(mu_biao: YuNpc, mu_ti_xing: float) -> void:
	# 咬伤经验按「实际掉肉」结算：5 经验/点；零伤害不给，首领/鱼王不重复给
	# 读的是联动结算后的最终体型，所以撕裂齿/毒腺额外掉肉也能算进来
	if mu_biao == null or not is_instance_valid(mu_biao) or mu_biao.si_le:
		return
	if mu_biao.shi_boss or mu_biao.yu_wang:
		return  # 鲸鲨残血败退、鱼王败退各走专项奖励（TASK-017 / TASK-026）
	var sun_shi := maxf(0.0, mu_ti_xing - mu_biao.tixing)
	if sun_shi <= 0.0:
		return
	yu._yao_shang_jing_yan += sun_shi * yu.YAO_SHANG_JING_YAN_MEI_TI
	var zheng := int(floor(yu._yao_shang_jing_yan))
	if zheng > 0:
		yu._yao_shang_jing_yan -= float(zheng)
		ZhangBen.jia_jing_yan(shi_jian_jing_yan(zheng))


func _kai_ju_jia_cheng_bei() -> float:
	# 批次 72 需求6：局内时钟 0~60s 内 = ×1.5，之后 ×1.0（隐藏福利，无提示）
	return yu.KAI_JU_YIN_CANG_JIA_CHENG if ZhangBen.ju_nei_shi_jian < yu.KAI_JU_JIA_CHENG_MIAO else 1.0


func shi_jian_jing_yan(fen: int, kai_ju_bei := 0.0) -> int:
	# 批次 36：随机事件经验倍率统一出口（污染水域 ×2 等，结束还原 1.0）——
	# 消化/吃食/咬伤三条经验入口全走这里，单一口径便于测试与还原
	# 批次 72：开局隐藏发育倍率——kai_ju_bei > 0 = 消化槽传来的「吞下时刻锁存倍率」；
	# 缺省 0 = 实时查钟（咬伤等即时线天然正确），防止 59s 吞的鱼在 61s 结算时静默丢 buff
	var bei: float = yu.shi_jian_jing_yan_bei * (kai_ju_bei if kai_ju_bei > 0.0 else _kai_ju_jia_cheng_bei())
	return int(round(float(fen) * bei))


func _yao_ji_lian_dong(mu_biao: Node2D, shang_hai: float) -> void:
	# 咬击结算后的被动联动：普通鱼走掉肉/上毒；机械船另走 HP 折算分支（不掉肉块）
	if not mu_biao is YuNpc:
		_yao_ji_lian_dong_chuan(mu_biao, shang_hai)
		return
	var yu_npc := mu_biao as YuNpc
	if yu_npc == null or yu_npc.si_le:
		return
	# 毒腺：咬中带毒，目标叠毒晕条（20/25/45——满层质变写档位表覆写）
	var du_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"du_xian")
	if du_ceng > 0:
		var du_neng := ZhangBen.zhao_bei_dong(&"du_xian")
		if du_neng != null:
			yu_npc.jia_du_yun(ZhangBen.bei_dong_zhi(&"du_xian"))
			# 毒腺（被动专属，TASK-032）：毒绿泉在目标身上泛开（批次 11：旧像素毒雾回退退役）
			TeXiaoKu.bo_bei_dong(&"du_xian", yu, yu_npc)
	# 撕裂齿：咬中撕下肉块（块数 = 主值四舍五入：2/3/3——每块肉带 咬伤÷块数 的体型）
	var lie_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"si_lie_chi")
	if lie_ceng > 0:
		var lie_neng := ZhangBen.zhao_bei_dong(&"si_lie_chi")
		if lie_neng != null:
			var kuai := int(round(lie_neng.ceng_shu_zhi(lie_ceng)))
			yu_npc.diao_rou(kuai, shang_hai / maxf(float(kuai), 1.0))
			# 撕裂齿（被动专属）：目标身上齿痕撕扯特效（新库 si_lie_chi）
			TeXiaoKu.bo_bei_dong(&"si_lie_chi", yu, yu_npc)
	# 雷眼锁定（帮吃 2026-11-28）：被锁定的普通鱼每口多撕一块肉（3 秒免门槛整吞）——雷眼指哪口，哪口就掉肉
	# 帮吃成长（2026-11-29）：撕肉直扣按当前层读（0.5→0.75→1.0）
	if yu_npc.get_instance_id() == int(yu.get_meta(&"zs_lei_yan_suo_ding_mu", 0)):
		var lei_yan_neng := ZhangBen.zhao_bei_dong(&"lei_yan_suo_ding")
		var lei_kou: float = yu.BANG_CHI_SI_ROU_SHANG if lei_yan_neng == null \
				else lei_yan_neng.dang_zhi(&"si_rou_shang", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"lei_yan_suo_ding"), 1))
		yu._bang_chi_si_rou(yu_npc, lei_kou)
	# 腐肉诱饵：咬中的鱼额外掉一块“发光肉”，把周围的鱼引过去抢食
	# 与撕裂齿分开算：这一块是诱饵，不是伤害折算；时长/半径都从能力表读
	var fu_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"fu_rou_you_er")
	if fu_ceng > 0:
		var fu_neng := ZhangBen.zhao_bei_dong(&"fu_rou_you_er")
		if fu_neng != null:
			yu_npc.diao_rou(1, maxf(0.1, shang_hai * 0.5), fu_neng.ceng_shu_zhi(fu_ceng), fu_neng.ban_jing)
			TeXiaoKu.bo_bei_dong(&"fu_rou_you_er", yu, yu_npc)  # 腐肉诱饵：目标身上腐气托肉+引诱波纹（被动补全批）
	# G T1 被动：近身即麻——我主动咬中时额外叠毒晕（fu_shu_zhi=10，与每秒光环是同一张被动的两半）
	var jin := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if jin != null:
		yu_npc.jia_du_yun(jin.dang_zhi(&"fu_shu_zhi", 1))


func _yao_ji_lian_dong_chuan(mu_biao: Node2D, shang_hai: float) -> void:
	# 机械船版咬击联动：不掉肉块，把「撕裂齿/腐肉诱饵」折算成少量船体 HP；
	# 毒腺/近身即麻照常灌毒晕条（船满条后短失控，受内部抗性限制）。
	if mu_biao == null or not is_instance_valid(mu_biao) or mu_biao.get("si_le") == true:
		return
	var du_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"du_xian")
	if du_ceng > 0 and mu_biao.has_method("jia_du_yun"):
		mu_biao.call("jia_du_yun", ZhangBen.bei_dong_zhi(&"du_xian"), true)  # 批次 42：玩家施加
		# 毒腺对船：毒洼反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), mu_biao.global_position,
				TeXiaoKu.ti_kuan(mu_biao) * 0.8, {"chi_xu": 0.8})
	var lie_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"si_lie_chi")
	if lie_ceng > 0 and mu_biao.has_method("shou_dao_ji_neng_hp"):
		# 船不产生可拾取的肉块：按这一口实际 HP 的 50% 追加“撕裂”伤害
		mu_biao.call("shou_dao_ji_neng_hp", maxf(0.05, shang_hai * 0.5), yu)
	var fu_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"fu_rou_you_er")
	if fu_ceng > 0 and mu_biao.has_method("shou_dao_ji_neng_hp"):
		# 腐肉诱饵对船不生成诱饵肉，只折算这一口 HP 的 25%
		mu_biao.call("shou_dao_ji_neng_hp", maxf(0.05, shang_hai * 0.25), yu)
	var jin := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if jin != null and mu_biao.has_method("jia_du_yun"):
		mu_biao.call("jia_du_yun", jin.dang_zhi(&"fu_shu_zhi", 1), true)  # 批次 42：玩家施加


func _yao_ji_mu_biao() -> Node2D:
	# 咬击区里最近的可咬目标：鱼、鲸鲨、机器船——只要会 shou_dao_yao_ji / qu_dian
	# 不写死 as YuNpc：机器船不继承鱼，但玩家该能用同一套咬击打它（鸭子类型）
	var zui_jin: Node2D = null
	var zui_jin_ju := INF
	for qu in yu.yao_qu.get_overlapping_areas():
		var mu := qu.get_parent() as Node2D
		if mu == null or not is_instance_valid(mu):
			continue
		if not mu.has_method("shou_dao_yao_ji") or not mu.has_method("qu_dian"):
			continue  # 将来的水雷、道具不一定是可咬目标：只认契约，不认类型
		if mu.get("si_le") == true:
			continue
		if float(mu.get("you_jun_sheng_yu") or 0.0) > 0.0:
			continue  # 批次34：友军是玩家阵营，咬击不选它（自动咬/手动咬都走这里）
		var ju := yu.global_position.distance_squared_to(mu.global_position)
		if ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = mu
	return zui_jin


func _zui_jin_bu_wei(mu_biao: Node2D) -> String:
	# 锁最近的部位：鱼嘴 / 头部致命区 / 身体中心（船：玻璃舱 / 船体）
	var zui_jin := "shen"
	var zui_jin_ju := INF
	for bu in ["zui", "zhi_ming", "shen"]:
		var dian: Vector2 = mu_biao.call("qu_dian", bu)
		var ju := yu.global_position.distance_squared_to(dian)
		if ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = bu
	return zui_jin


# ---- 吃/经验（批次 85 第五刀，从 yu.gd 分权）：吃可食物 / 吃鱼结算 / 连吞狂热 ----

func _chi_rou() -> void:
	# 吃可食物：鱼肉与海草/珊瑚同一入口（策划案 8.1「任何鱼可进食」+ 第十章可食用植物）
	for qu in yu.rou_qu.get_overlapping_areas():
		var wu := qu as KeChiWu
		if wu != null and wu.ke_chi:
			# 食腐者：吃鱼肉块经验加成 50/100/150%；先记账再退场：bei_chi 之后节点可能已释放
			ZhangBen.jia_jing_yan(shi_jian_jing_yan(
					int(round(float(wu.jing_yan) * (1.0 + ZhangBen.bei_dong_zhi(&"shi_fu_zhe"))))))
			# 食腐者（被动补全批）：吃到肉的经验粒流卷入口中
			if ZhangBen.bei_dong_zhi(&"shi_fu_zhe") > 0.0 and wu.ti_xing_liang > 0.0:
				TeXiaoKu.bo_bei_dong(&"shi_fu_zhe", yu)
			# 体型恢复只认“肉”：鱼肉按自身携带的体型 ÷1.5 回血；植物 ti_xing_liang=0，只给经验
			if wu.ti_xing_liang > 0.0:
				# 太岁割肉（帮吃 2026-11-28）：诱饵肉自带「回本线」，至少长回割掉的量
				ZhangBen.hui_ti_xing(yu._xue_xing_hui(maxf(ZhangBen.chi_wu_hui_ti_xing(wu.chi_shi_ti_xing()), wu.bao_di_hui_ti_xing)))
				# 贪食回复（被动）：吃肉回体型时治疗花开（TASK-032）
				if ZhangBen.bei_dong_zhi(&"tan_shi_hui_fu") > 0.0:
					TeXiaoKu.bo_bei_dong(&"tan_shi_hui_fu", yu)
			# F12：鱼肉块用咀嚼音；海草/珊瑚（ti_xing_liang=0）沿用旧吞吃音
			YinXiang.fang(&"jiao_zhi" if wu.ti_xing_liang > 0.0 else &"chi")
			TeXiaoKu.bo_fan_kui(&"chi_rou", yu.get_parent(), wu.global_position, null)  # 吃肉小点：固定尺寸不缩放
			wu.bei_chi()


func _chi_diao(yu_npc: YuNpc) -> void:
	# 吃掉一条鱼：回体型立即生效；经验先进消化槽，3 秒后才入账（策划案 8.4）
	# 吞下去 ≠ 拿到手——消化中死亡，这一口就白吞了
	# 能力也走同一条消化槽：消化完成才记进“本局食谱”，冲撞/放电击杀不算
	# TASK-026：首领与鱼王不可整吞（双保险：调用方也过滤，这里兜底）
	if yu_npc == null or not is_instance_valid(yu_npc) or yu_npc.si_le \
			or yu_npc.shi_boss or yu_npc.yu_wang:
		return
	var dui_fang_ti_xing := yu_npc.tixing
	var fen := 0
	var neng: NengLi = null
	if yu_npc.yu_zhong != null:
		fen = int(yu_npc.yu_zhong.fenzhi)
		neng = yu_npc.yu_zhong.neng_li
	# 隐藏营养值（提案 3.3）：吃鱼经验 = 基础经验 × 对方营养值——挑着吃的核心动机
	# 只乘经验，不碰体型（两条收益线分开，防双乘算失控）；营养值下限 0.6 已由 roll 保证
	fen = int(yu.YING_YANG.jing_yan_cheng_shu(fen, yu_npc.ying_yang_zhi))
	# 埋点②：高营养鱼优先猎杀率（提案 6 节）——用半隐藏信号命中的鱼作分子
	ZhangBen.ji_mai_dian_tun(yu_npc.man_yang_pin or yu_npc._gao_ying_yang)
	yu_npc.bei_chi(false, yu)  # 经验由消化槽结算；毒鱼会把毒传给吞它的人
	yu._bao_shi_chu_fa()  # 暴食连锁：吞下鱼就刷新加成窗口（经验走消化槽，加成先到手）
	# A7：吞一条回复自身上限 4% 的体型（再走 ÷1.5 恢复系数与贪食加成）
	# 2026-11-03 缺口 28 的「吃 NPC 鱼 +20%」仍保留：只加在吞鱼这一条上
	ZhangBen.hui_ti_xing(yu._xue_xing_hui(ZhangBen.chi_yu_hui_ti_xing(dui_fang_ti_xing) * yu.CHI_YU_TI_XING_BEI))
	# B1/B2 战绩：吞噬数/击杀数/本局吞过的鱼种（首次吞噬新鱼种按鱼种 id 去重）
	var yu_zhong_bian: StringName = &""
	var yu_zhong_ming := ""
	if yu_npc.yu_zhong != null:
		yu_zhong_bian = yu_npc.yu_zhong.bian_hao
		yu_zhong_ming = str(yu_npc.yu_zhong.ming_zi)
	ZhangBen.ji_tun_chi(yu_zhong_bian, yu_zhong_ming)
	# 批次 39：吃鱼小概率掉珍珠——普通鱼 2%，精英（高营养/满营养）+4%，大鱼（体型 ≥ 玩家上限）+6%，
	# 再乘商店「珍珠嗅觉」加成。珍珠系统不在树（--script 纯逻辑测试）时静默跳过
	var zhen := yu.get_node_or_null("/root/ZhenZhu")
	if zhen != null:
		zhen.chi_yu_diao_luo(bool(yu_npc.man_yang_pin or yu_npc._gao_ying_yang),
				dui_fang_ti_xing >= ZhangBen.ti_xing_shang_xian())
	_lian_tun_ji_shu()  # 连吞狂热：每吞一条计数，短窗口连吞达标触发连锁狂热
	# 批次 40：连击计数（连续进食）+ 任务板「吃鱼」事件——未启用/不在树时静默跳过
	var lian_guan := yu.get_node_or_null("/root/LianJi")
	if lian_guan != null:
		lian_guan.ji_yi_kou()
	var ren_wu_guan := yu.get_node_or_null("/root/RenWuBan")
	if ren_wu_guan != null:
		ren_wu_guan.ji_chi_yu()
	# 批次 44：跨局成就/图鉴集齐实时检查（吞噬计数 + 海区集齐/九区通吃；不在树时静默跳过）
	var cun := yu.get_node_or_null("/root/CunDang")
	if cun != null:
		cun.ji_yu_zhong_tun_shi(yu_zhong_bian)
	# 批次 34 隐藏被动：吞噬轮回——击杀（整吞）回 15% 血 + 永久叠伤 +2%（无上限）
	# 叠伤计数挂玩家 meta（wen 的 yao_shang_bei 倍率读这里）；新 Yu 实例天然归零
	if ZhangBen.dang_qian_bei_dong_ceng(&"tun_shi_lun_hui") > 0:
		yu.set_meta(&"tun_shi_die", float(yu.get_meta(&"tun_shi_die", 0.0)) + 0.02)
		ZhangBen.hui_ti_xing(ZhangBen.ti_xing_shang_xian() * 0.15)
		if TeXiaoKu.bo_bei_dong(&"tun_shi_lun_hui", yu) == null:
			# 批次 35：击杀触发短播专属图集（轮回涡纹，播完即毁）
			TeXiaoKu.bo_ming(&"jn_tun_shi_lun_hui", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.1)
	if fen > 0 or neng != null:
		# 批次 72：入槽即锁开局隐藏倍率（按吞下时刻判，结算时经锁存参数走，不双乘）
		yu._xiao_hua.append({"fen": fen, "sheng_yu": yu.XIAO_HUA_SHI_CHANG, "neng": neng,
				"kai_ju_bei": _kai_ju_jia_cheng_bei()})
	YinXiang.fang(&"tun_xia")  # F2 吞噬成功音：反馈要跟嘴合上，等消化到账再响就晚了


func _lian_tun_ji_shu() -> void:
	# 连吞狂热（2026-11-29 阶梯质变·爽感批次 1）：连吞窗口内计数，达标触发连锁狂热
	if yu._lian_tun_ji_shi > 0.0:
		yu._lian_tun_shu += 1
	else:
		yu._lian_tun_shu = 1  # 窗口已断：从这一条重新数
	yu._lian_tun_ji_shi = yu.SHU_ZHI.LIAN_TUN_CHUANG_KOU
	if yu._lian_tun_shu >= yu.SHU_ZHI.LIAN_TUN_MU_BIAO:
		_lian_tun_bao_fa()
		yu._lian_tun_shu = 0  # 触发后重新数：窗口内继续吞可再次触发


func _lian_tun_bao_fa() -> void:
	# 连锁狂热：咬速翻倍 3 秒 + 身边吞得下的鱼全被吸向嘴边 + 金字 COMBO + 1 帧闪白
	# 批次 8（2026-12-01）：吞食爆发特效退役（用户反馈太卡），COMBO 字样与吸附保留
	yu._lian_tun_sheng_yu = yu.SHU_ZHI.LIAN_TUN_KUANG_RE_SHI_CHANG
	TeXiaoKu.lian_suo()
	# 批次 79（2026-12-09）：质变节点吃闪白一并退役（用户反馈卡顿），COMBO 字样与吸附保留
	var xi: float = yu.SHU_ZHI.LIAN_TUN_XI_SHEN * yu._shen_wei()
	for mu in yu.di_ren_lie():
		if not (mu is YuNpc) or mu.get("si_le") == true:
			continue
		if mu.get("jiao_xue_wu_shi") == true:
			continue  # 教学鱼（稻草人/教学预排布）是保险丝，连锁收割不许把它拽进嘴
		if yu.global_position.distance_to(mu.global_position) > xi:
			continue
		if yu._tun_de_xia(mu):
			yu._la_xiang_zui(mu, yu.zui_jian_dian(), xi)
