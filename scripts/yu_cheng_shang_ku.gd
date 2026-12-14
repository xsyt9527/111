class_name YuChengShangKu
extends RefCounted
# 承伤库（批次 81，2026-12-14 从 yu.gd 分权）：受击结算管线——反毒/反伤/减伤被动链、
# 受伤统一入口、控制条入口（电麻/毒晕/击退/减速/缠握/电磁脉冲）、掉肉、死亡切页、濒死脉冲。
# 行为在组件、状态在鱼：控制条/无敌/濒死等运行时状态仍是 yu 的成员（移动/技能每帧读），
# 组件经反向引用 `yu` 读写它们——与 main.gd 分权同一套「状态板 + 管家」模式。

var yu: Node2D = null  # 反向引用玩家鱼（yu.gd 在 _init 注入；set_script 夹具由门面 _jie 幂等补注）


func shou_dao_yao_ji(shang_hai: float, lai_yuan = null, _bu := "shen") -> void:
	# 被咬一口 / 被大鱼撞到：先反毒（毒棘护体），再走同一条受伤流程
	# lai_yuan/_bu 有默认值：机器船等旧调用方仍可单参调用；_bu 预留给分部位反应
	if yu.wudi or yu._ni_liu_sheng_yu > 0.0:
		return  # 无敌：受伤后的短暂无敌 / 逆流闪避窗口都从这里挡下
	# 濒死逃逸爆发：最终伤害 ×0.5，放在所有减伤之前——致命判定/反伤都按减半后的数算
	shang_hai *= ZhangBen.bin_si_shang_hai_xi_shu()
	# G T1 被动：裂空步——每 5 秒一次，受击瞬间朝攻击者反方向瞬移 0.5 身位，并免掉这一口
	var lie := ZhangBen.zhao_bei_dong(&"lie_kong_bu")
	if lie != null and yu.nei_bu_leng_que_sheng(&"lie_kong_bu") <= 0.0:
		yu._dong_nei_bu_leng_que(&"lie_kong_bu", lie.nei_bu_leng_que)
		var chao := -Vector2.RIGHT.rotated(yu.dang_qian_jiao)
		if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan is Node2D:
			chao = yu.global_position - (lai_yuan as Node2D).global_position
		if chao.length_squared() < 0.001:
			chao = -Vector2.RIGHT.rotated(yu.dang_qian_jiao)
		yu.position += chao.normalized() * lie.dang_zhi(&"shu_zhi", 1) * yu._shen_wei()
		yu._xian_zhi_zai_di_tu_nei()
		yu._ni_liu_sheng_yu = maxf(yu._ni_liu_sheng_yu, 0.3)  # 瞬移后 0.3 秒无敌：挡掉同一帧的连续接触
		# 裂空步（被动）：原位紫隙撕开 + 侧移闪现流光（TASK-032）；批次 11：旧像素闪身回退退役
		if TeXiaoKu.bo_bei_dong(&"lie_kong_bu", yu) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_ni_liu", yu.get_parent(), yu.global_position, yu.ti_chang() * 0.9)
		return
	# G T1 被动：幽灵船骸——25% 概率虚化穿身免掉这一口；内部 CD 4 秒
	# 只认鱼咬：船炮/炸弹不是“被咬”，不能靠虚化白免
	var you := ZhangBen.zhao_bei_dong(&"you_ling_chuan_hai")
	if you != null and lai_yuan is YuNpc \
			and yu.nei_bu_leng_que_sheng(&"you_ling_chuan_hai") <= 0.0 \
			and randf() * 100.0 < ZhangBen.bei_dong_zhi(&"you_ling_chuan_hai"):
		yu._dong_nei_bu_leng_que(&"you_ling_chuan_hai", you.nei_bu_leng_que)
		# 幽灵船骸（被动）：船骸肋骨剪影穿身免伤（TASK-032）；批次 11：旧像素闪身回退退役
		if TeXiaoKu.bo_bei_dong(&"you_ling_chuan_hai", yu) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_ni_liu", yu.get_parent(), yu.global_position, yu.ti_chang() * 0.9)
		return
	# G T1 被动：破甲龙鳞——咬我的比我大，这一口再 -10%
	var po := ZhangBen.zhao_bei_dong(&"po_jia_long_lin")
	# 2026-11-28 修：层数为 0（存档恢复丢弃）不算装备，减伤和鳞光都不出
	if po != null and ZhangBen.dang_qian_bei_dong_ceng(&"po_jia_long_lin") > 0 and lai_yuan is YuNpc:
		var lai_ti = lai_yuan.get("tixing")
		if lai_ti != null and float(lai_ti) > yu.tixing:
			shang_hai *= 1.0 - clampf(po.dang_zhi(&"fu_shu_zhi", 1) / 100.0, 0.0, 0.9)
			# 破甲龙鳞（被动受击侧）：厚甲挡下这一口的鳞光（TASK-032）
			TeXiaoKu.bo_bei_dong(&"po_jia_long_lin", yu)
	# 锈鳞：咬我的人被锈蚀鳞片电到，电麻条上涨（25/32.5/40）
	var xiu := ZhangBen.bei_dong_zhi(&"xiu_lin")
	if xiu > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != yu and lai_yuan.has_method("jia_dian_ma"):
		lai_yuan.jia_dian_ma(xiu)
		var dian_wei: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else yu.global_position
		# 锈鳞（被动专属）：新库特效挂在攻击者身上（批次 11：旧像素电圈回退退役；
		# bei_dong 被 1.5s CD 拦时不再坠到旧库刷屏——连咬触发最多 1.5s 亮一次）
		if TeXiaoKu.bo_bei_dong(&"xiu_lin", yu, lai_yuan) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_dian_gan", yu.get_parent(), dian_wei,
					TeXiaoKu.ti_kuan(lai_yuan) * 0.8)
	# 凝胶弹肤（进化专属被动）：掉体型伤害 -20%，其中 20% 反弹给咬击者
	var ning := ZhangBen.bei_dong_zhi(&"ning_jiao_tan_fu")
	if ning > 0.0:
		shang_hai *= 1.0 - clampf(ning / 100.0, 0.0, 0.6)
		# 凝胶弹肤（被动）：被咬凹陷弹回拉丝（TASK-032）
		TeXiaoKu.bo_bei_dong(&"ning_jiao_tan_fu", yu)
		if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan != yu \
				and lai_yuan.has_method("shou_dao_yao_ji"):
			lai_yuan.shou_dao_yao_ji(shang_hai * ning / 100.0, yu)
	# 硬壳护体：先削伤害，再把咬我的人顶开（顶退不改变伤害结算）
	if yu._ying_ke_sheng_yu > 0.0:
		shang_hai *= 1.0 - clampf(yu._ying_ke_jian_shang, 0.0, 0.9)
		# 壳被咬中亮一圈（批次 11：旧像素壳回退退役；走统一内置 CD，连咬只 1.5s 亮一次）
		TeXiaoKu.bo_ming_yuan_su(&"jn_ying_ke", yu.get_parent(), yu.global_position, yu.ti_chang() * 0.9)
		if lai_yuan is YuNpc and is_instance_valid(lai_yuan) and not lai_yuan.si_le \
				and lai_yuan.has_method("tui_kai"):
			var cha: Vector2 = lai_yuan.global_position - yu.global_position
			if cha.length_squared() < 0.001:
				cha = Vector2.RIGHT.rotated(randf() * TAU)
			lai_yuan.tui_kai(cha.normalized(), 130.0)  # 咬硬壳被弹开：壳的“反作用力”
	# G T1 被动：蛇发喷毒——受击自动向攻击者喷毒晕 30%，内部 CD 2 秒
	var she := ZhangBen.zhao_bei_dong(&"she_fa_pen_du")
	if she != null and yu.nei_bu_leng_que_sheng(&"she_fa_pen_du") <= 0.0 \
			and lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan != yu \
			and lai_yuan.has_method("jia_du_yun"):
		yu._dong_nei_bu_leng_que(&"she_fa_pen_du", she.nei_bu_leng_que)
		lai_yuan.jia_du_yun(she.dang_zhi(&"shu_zhi", 1))
		# 帮吃（2026-11-28）：反咬一口——攻击者是普通鱼时直接撕一块肉（3 秒免门槛整吞）+ 直伤
		# 帮吃成长（2026-11-29）：反咬直伤按当前层读（0.5→0.75→1.0）
		if yu._bang_chi_si_rou(lai_yuan):
			lai_yuan.shou_zhi_jie_shang(maxf(0.0, she.dang_zhi(&"fan_yao_shang", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"she_fa_pen_du"), 1))))
		var du_wei: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else yu.global_position
		# 批次 11：旧像素毒雾回退退役；毒洼走统一内置 CD
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), du_wei,
				TeXiaoKu.ti_kuan(lai_yuan) * 0.9, {"chi_xu": 0.8})
	# 毒棘护体：被动层数从账本读，数值从能力表读；咬我的人叠毒晕条
	# 反毒放在扣血之前：即使这一口把我咬死，对方也得中毒（高风险食物的定位）
	var ceng := ZhangBen.dang_qian_bei_dong_ceng(&"du_ji_hu_ti")
	if ceng > 0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.has_method("jia_du_yun"):
		var neng: NengLi = yu._zhao_bei_dong(&"du_ji_hu_ti")
		if neng != null:
			lai_yuan.jia_du_yun(neng.ceng_shu_zhi(ceng))
			var du_wei2: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else yu.global_position
			# 毒棘护体（被动）：毒荆棘在攻击者身上炸开（TASK-032）；批次 11：旧像素毒雾回退退役
			if TeXiaoKu.bo_bei_dong(&"du_ji_hu_ti", yu, lai_yuan) == null:
				TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), du_wei2,
						TeXiaoKu.ti_kuan(lai_yuan) * 0.8, {"chi_xu": 0.8})
	# 硬鳞反击：这一口的部分伤害弹回攻击者（20/25/30%）
	# 反伤也走 shou_dao_yao_ji：NPC 那边会闪红记仇——“打了反而更凶”是设计的一部分
	var fan := ZhangBen.bei_dong_zhi(&"ying_lin_fan_ji")
	if fan > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != yu and lai_yuan.has_method("shou_dao_yao_ji"):
		lai_yuan.shou_dao_yao_ji(shang_hai * fan, yu)
		# 硬鳞反击（被动）：钢鳞弧排闪光 + 反击弧甩回（TASK-032）；批次 11：旧像素弹片回退退役
		if TeXiaoKu.bo_bei_dong(&"ying_lin_fan_ji", yu) == null:
			TeXiaoKu.bo_fan_kui(&"fan_shang", yu.get_parent(), yu.global_position, null,
					1.0, {"shi_zhe": yu})
	# G T1 被动：棘冠反甲——窗口期内反弹所受伤害 40%，反弹带毒晕 25%/次；
	# 帮吃（2026-11-28）：窗口内咬你的普通鱼被冠棘刺掉一块肉（3 秒免门槛整吞）
	if yu._ji_guan_sheng_yu > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != yu and lai_yuan.has_method("shou_dao_yao_ji"):
		lai_yuan.shou_dao_yao_ji(shang_hai * yu._ji_guan_fan_bei, yu)
		if lai_yuan.has_method("jia_du_yun"):
			lai_yuan.jia_du_yun(yu._ji_guan_du)
		# 帮吃成长（2026-11-29）：冠棘撕肉直扣按当前档读（0.5→0.75→1.0）
		var ji_guan_neng := ZhangBen.zhao_zhu_dong(&"ji_guan_fan_jia")
		var ji_kou: float = yu.BANG_CHI_SI_ROU_SHANG if ji_guan_neng == null \
				else ji_guan_neng.dang_zhi(&"si_rou_shang", maxi(ZhangBen.dang_qian_zhu_dong_dang(&"ji_guan_fan_jia"), 1))
		yu._bang_chi_si_rou(lai_yuan, ji_kou)
		# 批次 11：旧像素鳞闪回退退役；ji_guan 走统一内置 CD（连咬触发 1.5s 亮一次）
		TeXiaoKu.bo_ming_yuan_su(&"ji_guan", yu.get_parent(), yu.global_position,
				yu.ti_chang() * 1.2, {"chi_xu": 0.8})
	# G T1 被动：亡灵骨躯——这一口本来会致死时改成掉 3 级体型，每局 2 次
	# 只认鱼咬（船炮不是“致命区被咬”）；判定放在所有减伤之后，按最终伤害算，转换后至少留 1 级
	var wang := ZhangBen.zhao_bei_dong(&"wang_ling_gu_qu")
	if wang != null and lai_yuan is YuNpc \
			and shang_hai >= ZhangBen.dang_qian_ti_xing and yu.hai_neng_yong_mei_ju(wang):
		yu._ji_mei_ju_yong_ci(wang.bian_hao)
		shang_hai = clampf(wang.dang_zhi(&"shu_zhi", 1), 0.0, maxf(0.0, ZhangBen.dang_qian_ti_xing - 1.0))
		# 亡灵骨躯（被动）：骨白骨架重组成形 + 幽蓝魂环（TASK-032）；批次 11：旧像素鳞片回退退役
		if TeXiaoKu.bo_bei_dong(&"wang_ling_gu_qu", yu) == null:
			TeXiaoKu.bo_fan_kui(&"si_wang", yu.get_parent(), yu.global_position, null,
					1.0, {"shi_zhe": yu})
	# 2026-11-09 专属技模块：受击结算的两道钩子——
	# 1) shou_shang_bei：专属被动的受击减伤/增伤倍率（默认 ×1，旧数值完全不变）
	# 2) bei_yao：闪避类被动可整口吃掉（返回 true = 这一口免伤，模块自己播特效/扣次数）
	shang_hai *= Yu.ZHUAN_SHU.wen(yu, &"shou_shang_bei",
			{"lai_yuan": lai_yuan, "shang_hai": shang_hai, "bu": _bu})
	if Yu.ZHUAN_SHU.shi_jian(yu, &"bei_yao",
			{"lai_yuan": lai_yuan, "shang_hai": shang_hai, "bu": _bu}):
		return  # 批次 4 定时隐身：受伤不再破隐，隐身只到时间或咬大鱼为止
	# 批次 34 隐藏被动：空间裂隙——受击 20% 撕开空间瞬移 150px，并把这一击 ×1.5 反弹给攻击者
	var lie_xi := ZhangBen.zhao_bei_dong(&"kong_jian_lie_xi")
	if lie_xi != null and shang_hai > 0.0 and randf() * 100.0 < lie_xi.shu_zhi:
		var chao_lie: Vector2 = -yu._chao_xiang_fang()
		if lai_yuan is Node2D and is_instance_valid(lai_yuan):
			chao_lie = yu.global_position - (lai_yuan as Node2D).global_position
		if chao_lie.length_squared() < 1.0:
			chao_lie = -yu._chao_xiang_fang()
		yu.position += chao_lie.normalized() * 150.0
		yu._xian_zhi_zai_di_tu_nei()
		# 批次 35：瞬移触发改播专属图集（裂隙撕开扩大，播完即毁）；kuan/jiao 保持批次 34 口径
		TeXiaoKu.bo_ming(&"jn_kong_jian_lie_xi", yu.get_parent(), yu.global_position,
				150.0, {"jiao": chao_lie.angle()})
		if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan != yu \
				and lai_yuan.has_method("shou_dao_yao_ji"):
			lai_yuan.shou_dao_yao_ji(shang_hai * 1.5, yu)
	# 批次 34 隐藏被动：不死玄龟——致命伤免死 + 回满血，冷却 30 秒（HUD 小提示）
	# 判定放在所有减伤/反伤之后：按「本来会死的那一击」算，免死后这一口按 0 伤害落地
	var xuan_gui := ZhangBen.zhao_bei_dong(&"bu_si_xuan_gui")
	if xuan_gui != null and shang_hai >= ZhangBen.dang_qian_ti_xing \
			and yu.nei_bu_leng_que_sheng(&"bu_si_xuan_gui") <= 0.0:
		yu._dong_nei_bu_leng_que(&"bu_si_xuan_gui", maxf(30.0, xuan_gui.nei_bu_leng_que))
		shang_hai = 0.0
		ZhangBen.hui_ti_xing(ZhangBen.ti_xing_shang_xian())
		if TeXiaoKu.bo_bei_dong(&"bu_si_xuan_gui", yu) == null:
			# 批次 35：免死触发播专属图集（龟甲纹播一轮，播完即毁）
			TeXiaoKu.bo_ming(&"jn_bu_si_xuan_gui", yu.get_parent(), yu.global_position, yu.ti_chang() * 1.6)
		var chang_jing_gui := yu.get_tree().current_scene
		if chang_jing_gui != null and chang_jing_gui.has_method("_xian_shi_xiao_xi"):
			chang_jing_gui.call("_xian_shi_xiao_xi", "不死玄龟：致命伤挡下，回满血（30 秒冷却）")
	_shoushang(shang_hai, lai_yuan)


func _shoushang(shang_hai: float = 1.0, lai_yuan = null) -> void:
	# 受伤统一入口：闪红 + 无敌 + 扣当前体型（血量）；默认 1.0 是接触伤害（策划案 8.6.3）
	# 等级（体型上限）不动——被打只觉得鱼变小了，不会掉级、更不会因为掉级丢进度
	# 软鳞：减伤 8/16/36%（满层质变写档位表覆写）——先减再扣，掉肉也按实扣的量折算
	var lin := ZhangBen.bei_dong_zhi(&"ruan_lin")
	if lin > 0.0:
		shang_hai *= 1.0 - clampf(lin / 100.0, 0.0, 0.9)
		TeXiaoKu.bo_bei_dong(&"ruan_lin", yu)  # 软鳞卸力：身上柔粉胶质波纹（被动补全批）
	# B2「差一点」：这一口会致死时，先记下击杀者与反杀口数（玩家当前体型是死亡前的值）
	if lai_yuan != null and is_instance_valid(lai_yuan) \
			and ZhangBen.dang_qian_ti_xing > 0.0 and shang_hai >= ZhangBen.dang_qian_ti_xing:
		ZhangBen.ji_lu_sha_shou(lai_yuan, ZhangBen.dang_qian_ti_xing)
	yu.wudi = true
	yu.modulate = Color(1.0, 0.4, 0.4)  # 闪红示警
	TeXiaoKu.bo_fan_kui(&"shou_ji", yu.get_parent(), yu.global_position, yu)  # v2 受击红闪，随自身体型
	yu.wudi_dingshi.start()
	YinXiang.fang(&"shou_shang")  # 受伤音：闪红和声音同一帧，反馈才对得上
	ZhangBen.shou_shang(shang_hai, lai_yuan)  # 账本扣血 → ti_xing_bian_hua → 平滑缩小；归零时账本广播 si_wang（批次 68：带来源，死亡定格凶手）
	# 多头容错：掉肉后 3 秒窗口内把「电系」主动冷却清零（内部 CD 8 秒，一次掉肉只触发一次）
	if shang_hai > 0.0 and ZhangBen.dang_qian_ti_xing > 0.0:
		yu._duo_tou_rong_cuo_chu_fa()
	if ZhangBen.dang_qian_ti_xing > 0.0:
		# 掉肉按伤害折算：1 点伤害 = 2 块（策划案 8.6.3）；轻咬不掉，免得满地是肉
		var rou_shu := int(round(shang_hai * float(Yu.DIAO_ROU_SHU)))
		if rou_shu > 0:
			# 每块肉带 伤害÷块数 的体型：捡回来也要 ÷1.5 折算，不能靠掉肉回满
			diao_rou(rou_shu, shang_hai / float(rou_shu))


func diao_rou(shu: int, mei_kuai_ti_xing: float) -> void:
	# 掉鱼肉：往四周随机方向弹出去，避免和受伤者叠在一起被秒吃（默认块重在 yu 门面给默认值）
	for i in range(shu):
		var rou: RouKuai = yu.ROU_KUAI_CHANGJING.instantiate()
		rou.ti_xing_liang = mei_kuai_ti_xing  # 每块肉携带的体型量：吃回来时 ÷1.5
		var jiao := randf_range(0.0, TAU)
		rou.position = yu.position + Vector2(cos(jiao), sin(jiao)) * randf_range(46.0, 58.0)
		rou.position.x = clampf(rou.position.x, 40.0 - yu.WAI_HAI_HUO_DONG_BAN_JING, yu.DI_TU_DA_XIAO.x - 40.0 + yu.WAI_HAI_HUO_DONG_BAN_JING)
		rou.position.y = clampf(rou.position.y, 40.0 - yu.WAI_HAI_HUO_DONG_BAN_JING, yu.DI_TU_DA_XIAO.y - 40.0 + yu.WAI_HAI_HUO_DONG_BAN_JING)
		# 受伤信号来自物理查询刷新期间，此时直接 add_child(Area2D) 会报
		# "Can't change this state while flushing queries"——物理帧里必须延迟到空闲帧
		if Engine.is_in_physics_frame():
			yu.get_parent().add_child.call_deferred(rou)
		else:
			yu.get_parent().add_child(rou)  # 挂到场景层，不跟玩家一起移动/缩放


func jia_dian_ma(liang: float) -> void:
	# 被电鳗电到：只记进账本（玩家不自己存控制条，HUD 与失控判定都读账本）
	ZhangBen.jia_dian_ma(liang)
	# 被电反馈（批次 11：旧像素电圈回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_fang_dian", yu.get_parent(), yu.global_position,
			yu.ti_chang() * 0.8)


func jia_du_yun(liang: float) -> void:
	# 被蓑鲉毒到（被它咬）：同样记进账本
	ZhangBen.jia_du_yun(liang)
	# 被毒反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), yu.global_position,
			yu.ti_chang() * 0.8, {"chi_xu": 0.6})


func chi_du_yu(liang: float) -> void:
	# 吃毒鱼（吞下带毒鱼种）：走递减入口——8 秒内连吃收益 ×0.7/0.4/0.3；被咬仍走 jia_du_yun
	ZhangBen.jia_du_yun_chi_du_yu(liang)
	# 吃毒鱼反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", yu.get_parent(), yu.global_position,
			yu.ti_chang() * 0.8, {"chi_xu": 0.6})


func tui_kai(fang_xiang: Vector2, ju_li: float, shi_chang: float) -> void:
	# 外部击退唯一入口（机器船船锚）：位移独立于游动速度，方向固定、持续时间内匀速推走
	# 玩家被推时仍能操作——击退不抢控制权，只在 _process 末尾叠一段位移
	if ju_li <= 0.0 or shi_chang <= 0.0:
		return
	yu._tui_kai_fang = fang_xiang.normalized() if fang_xiang.length_squared() > 0.001 else Vector2.UP
	yu._tui_kai_su_du = ju_li / shi_chang
	yu._tui_kai_sheng_yu = shi_chang


func jia_wai_bu_jian_su(bei_lv: float, shi_chang: float) -> void:
	# 外部减速唯一入口（机器船探照灯）：取更狠的倍率、更长的剩余时间，不叠加相乘
	if bei_lv <= 0.0 or shi_chang <= 0.0:
		return
	if yu._wai_bu_jian_su_sheng_yu > 0.0:
		yu._wai_bu_jian_su_bei = minf(yu._wai_bu_jian_su_bei, bei_lv)
	else:
		yu._wai_bu_jian_su_bei = bei_lv
	yu._wai_bu_jian_su_sheng_yu = maxf(yu._wai_bu_jian_su_sheng_yu, shi_chang)


func bei_chan_wo(miao: float) -> void:
	# 批次 37：被大王乌贼触手缠握——速度压制窗口（计时自走；掉血与挣脱判定在乌贼侧）
	yu.chan_wo_sheng_yu = maxf(yu.chan_wo_sheng_yu, miao)


func jia_dian_mai_chong_ji(miao: float) -> void:
	# 电磁脉冲冷却压制唯一入口（第五艘·猎杀舰，批次 30）：窗口内主动技能冷却半速倒数
	#（= 出招冷却时间 ×2）；取更长剩余时间，不叠加相乘
	if miao <= 0.0:
		return
	yu.dian_mai_chong_ji_sheng_yu = maxf(yu.dian_mai_chong_ji_sheng_yu, miao)


func _si_wang() -> void:
	# 体型跌破死亡线：切结算页。change_scene_to_file 整场景销毁重建——
	# Main 全树（玩家 buff/bei_xi 标记/鱼群/弹窗）就地释放，账本（Autoload）常驻带走数据
	# v2 转场挂根节点：场景切走后像素溶解还能盖在结算页上走完，不会随 Main 一起被拆掉
	if yu._si_wang_zhong:
		return  # 已经死过：不重复播演出/切场景
	yu._si_wang_zhong = true
	# 被吃掉：进化形态先播 bei_chi（收缩旋转消失），让"被吞"这一口看得见
	var rig := yu.get_node_or_null("YuRig")
	if rig != null and rig.zai_bo():
		rig.bo_bei_chi()
		await yu.get_tree().create_timer(0.55).timeout
	# 批次 38 无尽死亡 = 真正结局：不切结算页（沉没演出照播），
	# 无尽终局画面（统计 + 最高层数）由 WuJinChao 盖层，结算页由终局画面的「查看结算」再切
	if ZhangBen.wu_jin_zhong:
		return
	TeXiaoKu.zhuan_chang()
	yu.get_tree().change_scene_to_file("res://scenes/JieSuan.tscn")


func _jiechu_wudi() -> void:
	yu.wudi = false
	yu.modulate = Color.WHITE  # 恢复原色


func _try_chu_fa_bin_si(dang_qian: float) -> void:
	# 濒死逃逸爆发（缺口 11）：每局 1 次，触发后 5 秒速度/受伤/NPC 感知三效果同时生效
	if not ZhangBen.chu_fa_bin_si(dang_qian):
		return
	# 死亡爆发特效就近取用（小尺寸挂在身上，避免误读成"已经死了"）
	TeXiaoKu.bo_ming(&"fb_si_wang", yu.get_parent(), yu.global_position, yu.ti_chang() * 0.6)
	_bin_si_bian_yuan_mai_chong()


func _bin_si_bian_yuan_mai_chong() -> void:
	# 屏幕边缘暗红脉冲：4 条 ColorRect 挂在独立 CanvasLayer（layer=50，盖住世界、不挡 HUD 输入）
	# 20 个 0.25 秒半周期 = 5 秒，与账本窗口同步；层随玩家节点一起释放，不留残影
	# 先杀上一轮 tween：濒死后死亡会连播两次脉冲——旧 tween 的 rong/ceng 已随层释放，
	# 不 kill 的话它会快进到收尾回调，捕获的 ceng 已释放 → "Lambda capture was freed"
	if yu._bin_si_tui != null and yu._bin_si_tui.is_valid():
		yu._bin_si_tui.kill()
	if yu._bin_si_ceng != null and is_instance_valid(yu._bin_si_ceng):
		yu._bin_si_ceng.queue_free()
	var ceng := CanvasLayer.new()
	ceng.name = "BinSiBianYuan"
	ceng.layer = 50
	yu.add_child(ceng)
	yu._bin_si_ceng = ceng
	# 四条边放进同一个容器：只 tween 容器的 modulate:a，一次调用四条一起亮/暗
	var rong := Node2D.new()
	rong.modulate = Color.WHITE
	rong.modulate.a = 0.0
	ceng.add_child(rong)
	var hou := Yu.SHU_ZHI.BIN_SI_BIAN_YUAN_HOU_DU
	var yu_le: Array = [
		[Control.PRESET_TOP_WIDE, Vector2(0.0, 0.0), Vector2(0.0, hou)],
		[Control.PRESET_BOTTOM_WIDE, Vector2(0.0, -hou), Vector2(0.0, 0.0)],
		[Control.PRESET_LEFT_WIDE, Vector2(0.0, 0.0), Vector2(hou, 0.0)],
		[Control.PRESET_RIGHT_WIDE, Vector2(-hou, 0.0), Vector2(0.0, 0.0)],
	]
	for pei in yu_le:
		var t := ColorRect.new()
		t.color = Color(0.55, 0.02, 0.04, 1.0)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rong.add_child(t)
		t.set_anchors_and_offsets_preset(pei[0])
		t.offset_left = pei[1].x
		t.offset_top = pei[1].y
		t.offset_right = pei[2].x
		t.offset_bottom = pei[2].y
	yu._bin_si_tui = yu.create_tween()
	for i in range(10):  # (0.25 亮 + 0.25 暗) × 10 = 5 秒，与账本窗口同步
		yu._bin_si_tui.tween_property(rong, "modulate:a", 0.5, 0.25)
		yu._bin_si_tui.tween_property(rong, "modulate:a", 0.0, 0.25)
	# 捕获走 WeakRef：层被提前释放时回调也不会抓着已释放对象报 capture freed
	var ruan: WeakRef = weakref(ceng)
	yu._bin_si_tui.tween_callback(func() -> void:
		var ceng_yin = ruan.get_ref()
		if ceng_yin != null and is_instance_valid(ceng_yin):
			ceng_yin.queue_free()
		yu._bin_si_ceng = null)


func _tun_chi_maichong() -> void:
	# 吞吃瞬间脉冲：链式两段——先快速弹大 8%，再回弹到真实体型（每次都以 tixing 收尾，不漂移）
	var rig := yu.get_node_or_null("YuRig")
	if rig != null:
		rig.bo_chi()  # 进化形态：吞下一口播一次 ken_shi 咬合
	var tween := yu.create_tween()
	tween.tween_property(yu, "scale", yu._ti_xing_vector() * 1.08, 0.08)
	tween.tween_property(yu, "scale", yu._ti_xing_vector(), 0.12)
