class_name YanChuGuan
extends RefCounted
# 演出管家（批次 80，2026-12-14 从 main.gd 分权）：专属技时停演出、大招三拍、
# 慢放恢复、时停灰、技能/瞄准镜头补间——一切「演出期间拿走镜头和时间流」的行为归这里。
# RefCounted 组件：main 声明成员即实例化，_init 注入 zhu_chang；
# 节点操作一律走 zhu_chang（create_tween/add_child/get_tree/camera/yu），组件不自带节点。

var zhu_chang: Node2D = null  # 反向引用主场景（main.gd 在 _init 注入）

const JI_NENG_JING_TOU_BEI := 0.72  # 放主动技时的拉远倍率（zoom 越小看得越多，0.72 ≈ 视野 ×1.4）
const YAN_CHU_JING_TOU_BEI := 0.6   # （已弃用，2026-11-27）专属技旧固定拉远倍率；现按技能圆直径算，见 zhuan_shu_jing_tou_bei
const MIAO_ZHUN_JING_TOU_HUAN := 0.3  # 进/出瞄准时镜头滑动时长（秒）
const MIAO_ZHUN_BIAN_JU := 1.15  # 瞄准取景：射程圈外再留 15% 边距
const ZHUAN_SHU_SHI_TING_HUAN_CHONG := 0.8  # 脱手技松手后的专属技时停：镜头到位 → 解冻之间的缓冲（秒，批次 E2）
const ZHUAN_SHU_JING_TOU_HUA_DONG := 1.2  # 大招演出：定格后镜头滑到技能圆 2 倍视野的时长（秒，批次 F）
const ZHUAN_SHU_LUO_DING_TING_DUN := 0.3  # 大招演出：镜头落定后的停顿（秒，批次 F）
const ZHUAN_SHU_HUI_FU_HOU_TING_LIU := 0.5  # 大招演出：时间恢复正常后镜头在外面再停多久（秒，批次 F）
const ZHUAN_SHU_JING_TOU_HUI_HUA := 0.6  # 大招演出：镜头滑回基准的时长（秒，批次 F）
const MAN_FANG_ZUI_DI_LIU_SU := 0.02  # 慢放起点：不取绝对 0（留一丝流动，玩家能看出时间在爬回来）
const SHI_TING_HUI_QU_SE := 0.85  # 专属技时停灰去色强度（比进化略浅：技能马上要放，别压掉特效颜色）
const DA_ZHAO_SHI_YE_BEI := 1.2  # 批次 3（2026-11-30）：大招/专属技镜头取景倍数——技能圆直径 ×1.2（原 2 倍太远）

var _ji_neng_jing_tou_tui: Tween = null  # 技能镜头补间：连续放招先杀旧的，避免两条抢 zoom
var _yan_chu_jing_tou_tui: Tween = null  # 专属技演出镜头补间（与通用技分开管）
var _shi_ting_hui_tui: Tween = null  # 时停灰补间（专属技用；与镜头补间分开管）
var _man_fang_zhong := false  # 大招慢放恢复中（Engine.time_scale 不等于 1 的唯一时段）
var _man_fang_yi_yong := 0.0  # 慢放已走过的真实时间（秒）
var _man_fang_shang_bi := 0  # 慢放墙钟锚（Time.get_ticks_msec）；0 = 待起算/刚暂停，防顿帧中转帧爆冲
var _man_fang_shi_chang := 1.0  # 本发的慢放恢复时长（秒）
var _man_fang_hui_qi_dian := 0.0  # 慢放开始那一刻的时停灰去色强度（灰屏从这里按进度退净）
var _da_zhao_yan_chu_jie_dian: VfxYanChu.YanChuJieDian = null  # 大招三拍演出节点（批次 2：蓄力/冲击/余韵）
var _miao_zhun_qi: MiaoZhunZhiShiQi = null  # 落点指示器（懒建一个挂在 Main 下；不进瞄准就藏着）


func jing_tou_yan_chu_zhong() -> bool:
	# 演出镜头补间是否在跑（相机管家探索分支读它决定要不要抢 zoom）
	return _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid()


func zou_man_fang(delta: float) -> void:
	# 大招慢放恢复中（批次 F）：按墙钟推进进度（main._process 每帧编排进来）。
	# 2026-11-29 连吞连锁实锤：打击感顿帧把 Engine.time_scale 压到 0.02 的中转帧上，
	# delta/time_scale 会爆冲（实测 10ms 冲 0.14 进度），坡道被提前冲完 → 镜头跟随提前接管。
	# 改用 ticks_msec 真实时间累计：顿帧/时序抖动一律免疫。
	if not _man_fang_zhong:
		return
	if zhu_chang.get_tree().paused:
		_man_fang_shang_bi = 0  # 暂停菜单/弹窗期间不累计；回来自首帧重新起算
	else:
		var xian_zai := Time.get_ticks_msec()
		if _man_fang_shang_bi > 0:
			_man_fang_yi_yong += float(xian_zai - _man_fang_shang_bi) / 1000.0
		_man_fang_shang_bi = xian_zai
		var t := minf(_man_fang_yi_yong / _man_fang_shi_chang, 1.0)
		_she_man_fang_jin_du(1.0 - (1.0 - t) * (1.0 - t))  # 二次缓出：先快后慢
		if t >= 1.0:
			_man_fang_jie_dong()


func _yu_ji_neng_la_yuan(neng: NengLi) -> void:
	# 技能释放镜头。专属技：时停演出（全场冻结→拉远→解冻让特效演）；通用技：轻量拉远。
	# 船战不介入：船战有专属取景（_ying_yong_ren_lei_qu_zhuang），别抢它的 zoom。
	# 批次 9（2026-12-01）：虚影已在 yu.gd 放招瞬间登场（替身镇场挂在玩家身上），而它的退场
	# 全靠本函数往下走的慢放链——这里 early return 会把退场链一起掐掉，虚影就永久挂在背后
	# （实测：打机械船放大招虚影不散）。散掉再走船战取景。
	if is_instance_valid(zhu_chang.ji_qi_chuan):
		zhu_chang.yu.san_xu_ying_zhen_chang()
		return
	if neng.suoshu_xing_tai != &"":
		_zhuan_shu_shi_ting(neng)
		return
	var ji := Vector2.ONE / XiangJiGuan.shi_jiao_bei()  # 基准 zoom：探索镜头的恒定值
	if _ji_neng_jing_tou_tui != null and _ji_neng_jing_tou_tui.is_valid():
		_ji_neng_jing_tou_tui.kill()
	_ji_neng_jing_tou_tui = zhu_chang.create_tween()
	_ji_neng_jing_tou_tui.tween_property(zhu_chang.camera, "zoom", ji * JI_NENG_JING_TOU_BEI, 0.18) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ji_neng_jing_tou_tui.tween_interval(0.9)
	_ji_neng_jing_tou_tui.tween_property(zhu_chang.camera, "zoom", ji, 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func zhuan_shu_jing_tou_bei(neng: NengLi, shi_kou: Vector2 = Vector2.ZERO) -> float:
	# 专属技镜头倍率（纯函数，批次 3 2026-11-30 按用户口径改）：画面短边装下「技能圆直径 × DA_ZHAO_SHI_YE_BEI」，
	# 即 短边 ÷ zoom ≥ 直径 × 1.2 → zoom = 短边 ÷ (直径 × 1.2)；只拉远不拉近（算出来不比基准小就不动）。
	# zoom 越小看得越多；技能圆直径走 yu.ji_neng_ban_jing 唯一入口（身位/体长下限都已算好）
	var chuang := shi_kou
	if chuang.x <= 0.0 or chuang.y <= 0.0:
		chuang = zhu_chang.camera.get_viewport().get_visible_rect().size
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var shi_yong_yu: Yu = zhu_chang.yu  # 组件经 zhu_chang 拿玩家；显式类型让 ji_neng_ban_jing 返回值可推断
	var zhi_jing := shi_yong_yu.ji_neng_ban_jing(neng, dang) * 2.0
	return minf(1.0 / XiangJiGuan.shi_jiao_bei(), minf(chuang.x, chuang.y) / maxf(zhi_jing * DA_ZHAO_SHI_YE_BEI, 1.0))


func miao_zhun_jing_tou_bei(neng: NengLi, shi_kou: Vector2 = Vector2.ZERO) -> float:
	# 瞄准镜头倍率（纯函数）：画面短边要装下整个射程圈（半径 = 射程 + 指示器圈半径），再留边距；
	# 只拉远不拉近。zoom 越小看得越多
	var chuang := shi_kou
	if chuang.x <= 0.0 or chuang.y <= 0.0:
		chuang = zhu_chang.camera.get_viewport().get_visible_rect().size
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var yu: Yu = zhu_chang.yu
	var zhi_jing := (yu.miao_zhun_she_cheng(neng, dang) + yu.miao_zhun_ban_jing(neng, dang)) * 2.0
	return minf(1.0 / XiangJiGuan.shi_jiao_bei(), minf(chuang.x, chuang.y) / maxf(zhi_jing * MIAO_ZHUN_BIAN_JU, 1.0))


func _kai_shi_ting_hui() -> void:
	# 时停灰进场（Gemini T1，2026-11-27）：涟漪从玩家屏幕位置铺开，玩家周围一圈保留原色；树是暂停的，补间走 PROCESS
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju == null:
		return
	var yu: Yu = zhu_chang.yu
	var cai := ju.material as ShaderMaterial
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	cai.set_shader_parameter(&"ripple_center", TeXiaoKu.shi_ting_hui_ju_biao(zhu_chang, yu.global_position))
	cai.set_shader_parameter(&"keep_px", maxf(90.0, TeXiaoKu.ti_kuan(yu) * 1.2 * TeXiaoKu.shi_ting_hui_bian_huan_bei(zhu_chang)))
	cai.set_shader_parameter(&"ripple_strength", 0.03)
	cai.set_shader_parameter(&"ripple_radius", 0.0)
	# 灰屏已经亮着（E1 脱手瞄准松手 → 紧接着进专属技时停）：去色强度不回零，从当前值补到目标——
	# 不然这里清零再升，两段时停之间会白闪一下
	if not (ju.visible and float(cai.get_shader_parameter(&"desat_amount")) > 0.01):
		cai.set_shader_parameter(&"desat_amount", 0.0)
	ju.visible = true
	_shi_ting_hui_tui = zhu_chang.create_tween()
	_shi_ting_hui_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_shi_ting_hui_tui.tween_property(cai, "shader_parameter/ripple_radius", 1.5, 0.6)
	_shi_ting_hui_tui.parallel().tween_property(cai, "shader_parameter/desat_amount", SHI_TING_HUI_QU_SE, 0.2) \
			.set_trans(Tween.TRANS_SINE)


func _tui_shi_ting_hui() -> void:
	# 时停灰退场：解冻的同时 0.3 秒退净去色，整张藏掉（涟漪扭曲当场归零）
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju == null:
		return
	var cai := ju.material as ShaderMaterial
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	cai.set_shader_parameter(&"ripple_strength", 0.0)
	_shi_ting_hui_tui = zhu_chang.create_tween()
	_shi_ting_hui_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_shi_ting_hui_tui.tween_property(cai, "shader_parameter/desat_amount", 0.0, 0.3) \
			.set_trans(Tween.TRANS_QUAD)
	_shi_ting_hui_tui.tween_callback(ju.hide)


func _zhuan_shu_shi_ting(neng: NengLi) -> void:
	if not neng.ke_xuan_wei:
		_zhuan_shu_da_zhao_yan_chu(neng)
		return
	# 专属技时停演出（2026-11-27 加时停灰；批次 E2 加缓冲；批次 F 起只给脱手技用）：出手的瞬间全场时间冻结 + 全屏去色成冷灰 → 0.35 秒镜头拉远
	# （倍率按技能圆直径算，画面装得下直径 ×2）→ 镜头到位后再静止 0.8 秒 → 解冻：灰屏退去、技能真正“放”出来
	# → 镜头在外面停 1.2 秒 → 滑回基准。非脱手专属技走 _zhuan_shu_da_zhao_yan_chu 的大招时间线
	zhu_chang.get_tree().paused = true
	_kai_shi_ting_hui()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = zhu_chang.create_tween()
	_yan_chu_jing_tou_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # 暂停中照跑
	_yan_chu_jing_tou_tui.tween_property(zhu_chang.camera, "zoom",
			Vector2.ONE * zhuan_shu_jing_tou_bei(neng), 0.35) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_yan_chu_jing_tou_tui.tween_interval(ZHUAN_SHU_SHI_TING_HUAN_CHONG)  # E2：镜头到位后画面静止 0.8 秒再恢复时间流
	_yan_chu_jing_tou_tui.tween_callback(_zhuan_shu_jie_dong.bind(neng))


func _zhuan_shu_da_zhao_yan_chu(neng: NengLi) -> void:
	# 专属技大招演出（批次 F，2026-11-27 按用户定的时间线；脱手技不走这里）：
	# 出手瞬间全场冻结 + 时停灰 → 1.2 秒镜头滑到装下技能圆 2 倍 → 落定停顿 0.3 秒 → 解冻并慢放恢复
	# 暂停期间玩家、鱼群、特效全停 = 玩家锁住；解冻后玩家和世界一起从慢到快恢复
	man_fang_jie_su()  # 上一发还在慢放恢复中就又放了大招：先把时间流速结清，再进新的定格
	zhu_chang.get_tree().paused = true
	_kai_shi_ting_hui()
	_da_zhao_yan_chu_qi_dong(neng)  # 批次 2 三拍演出：蓄力拍从进定格起播（节点 process_mode=ALWAYS，暂停期间照演）
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = zhu_chang.create_tween()
	_yan_chu_jing_tou_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_yan_chu_jing_tou_tui.tween_property(zhu_chang.camera, "zoom",
			Vector2.ONE * zhuan_shu_jing_tou_bei(neng), ZHUAN_SHU_JING_TOU_HUA_DONG) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_yan_chu_jing_tou_tui.tween_interval(ZHUAN_SHU_LUO_DING_TING_DUN)
	_yan_chu_jing_tou_tui.tween_callback(_zhuan_shu_man_fang.bind(neng))


func _zhuan_shu_man_fang(neng: NengLi) -> void:
	# 镜头落定、停顿结束：解冻，时间流速从最低点开始爬回正常（技能特效就在这一刻放出来）
	zhu_chang.get_tree().paused = false
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju != null:
		var cai := ju.material as ShaderMaterial
		cai.set_shader_parameter(&"ripple_strength", 0.0)
		_man_fang_hui_qi_dian = float(cai.get_shader_parameter(&"desat_amount"))
	else:
		_man_fang_hui_qi_dian = 0.0
	_man_fang_shi_chang = maxf(neng.yan_chu_shi_chang, 0.05)  # 资源没填/填错也不至于一帧跳完
	_man_fang_yi_yong = 0.0
	_man_fang_shang_bi = 0  # 墙钟锚待起算：解冻首帧开始记
	_man_fang_zhong = true
	_she_man_fang_jin_du(0.0)
	_da_zhao_da_ji(neng)


func _da_zhao_yan_chu_qi_dong(neng: NengLi) -> void:
	# 批次 2 三拍演出：施法点 = 玩家位置。总时长按「定格 1.5s ÷ 0.6（蓄力段占比）」反推，
	# 冲击拍（phase 0.58~0.62）正好压在解冻那一刻；余韵拍节点自己乘 time_scale 跟坡道。
	# 镜头时间线一行不动（ce_miao_zhun 钉死区），vfx_impact 的让位逻辑也不碰。
	var yu: Yu = zhu_chang.yu
	if _da_zhao_yan_chu_jie_dian != null and is_instance_valid(_da_zhao_yan_chu_jie_dian):
		_da_zhao_yan_chu_jie_dian.queue_free()  # 上一发余韵没演完又放大招：旧的当场散
	_da_zhao_yan_chu_jie_dian = null
	if neng == null or not is_instance_valid(yu):
		return
	var pei: Dictionary = VfxYanChu.DA_ZHAO_YAN_CHU_BIAO.get(neng.bian_hao, {})
	var shi_chang := (ZHUAN_SHU_JING_TOU_HUA_DONG + ZHUAN_SHU_LUO_DING_TING_DUN) / 0.6
	_da_zhao_yan_chu_jie_dian = VfxYanChu.qi_dong(zhu_chang, yu.global_position,
			pei.get("se_ban", VfxYanChu.se_ban_shui()), pei.get("yang_shi", {}), shi_chang)


func _da_zhao_da_ji(neng: NengLi) -> void:
	# 大招解冻这一刻交给打击感中枢（2026-11-28）：1 帧反色闪 + 沿朝向的阻尼微震 + 4 帧顿帧兜底
	# （慢放起点本就是 0.02，这里的顿帧与它同值，不会把慢放顶掉）
	var yu: Yu = zhu_chang.yu
	if neng == null or not is_instance_valid(yu):
		return
	VfxImpact.da_ji(zhu_chang, 2, Vector2.RIGHT.rotated(yu.dang_qian_jiao), &"ji_neng")  # 批次 3：闪白按「技能」归类


func _she_man_fang_jin_du(jin_du: float) -> void:
	# 慢放进度 0→1：时间流速和时停灰按同一个进度走（灰屏跟着时间同步退）
	Engine.time_scale = lerpf(MAN_FANG_ZUI_DI_LIU_SU, 1.0, jin_du)
	var yu: Yu = zhu_chang.yu
	if is_instance_valid(yu):
		yu.xu_ying_an_jin_du_tui(jin_du)  # 替身镇场：大招替身跟时停灰用同一个进度退场（2026-11-28）
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju == null:
		return
	var cai := ju.material as ShaderMaterial
	cai.set_shader_parameter(&"desat_amount", _man_fang_hui_qi_dian * (1.0 - jin_du))
	ju.visible = jin_du < 1.0


func _man_fang_jie_dong() -> void:
	# 慢放爬完：时间完全正常、灰屏退净 → 镜头在外面再停 0.5 秒 → 0.6 秒滑回基准
	man_fang_jie_su()
	var ji := Vector2.ONE / XiangJiGuan.shi_jiao_bei()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = zhu_chang.create_tween()
	_yan_chu_jing_tou_tui.tween_interval(ZHUAN_SHU_HUI_FU_HOU_TING_LIU)
	_yan_chu_jing_tou_tui.tween_property(zhu_chang.camera, "zoom", ji, ZHUAN_SHU_JING_TOU_HUI_HUA) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func man_fang_jie_su() -> void:
	# 当场结清慢放：时间流速归 1、灰屏归零（新大招 / 进瞄准 / 离开场景时调，绝不能把慢放漏给后面的画面）
	if not _man_fang_zhong:
		return
	_man_fang_zhong = false
	_man_fang_shang_bi = 0
	Engine.time_scale = 1.0
	var yu: Yu = zhu_chang.yu
	if is_instance_valid(yu):
		yu.san_xu_ying_zhen_chang()  # 替身镇场：慢放被打断，替身当场散，不漏给后面的画面（2026-11-28）
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju != null:
		ju.material.set_shader_parameter(&"desat_amount", 0.0)
		ju.hide()


func _zhuan_shu_jie_dong(neng: NengLi = null) -> void:
	# 镜头就位：恢复时间流，技能特效继续演；镜头在外面停 1.2 秒后 0.45 秒滑回基准
	zhu_chang.get_tree().paused = false
	_tui_shi_ting_hui()
	var ji := Vector2.ONE / XiangJiGuan.shi_jiao_bei()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = zhu_chang.create_tween()
	_da_zhao_da_ji(neng)  # 脱手大招解冻：同样交给打击感中枢（2026-11-28）
	_yan_chu_jing_tou_tui.tween_interval(1.2)
	_yan_chu_jing_tou_tui.tween_property(zhu_chang.camera, "zoom", ji, 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _on_yu_miao_zhun_gai_bian(neng: NengLi, kai: bool) -> void:
	# 瞄准开始：世界真时停（不封顶，停到玩家松手或取消为止）+ 时停灰 + 镜头拉到看得见整个射程圈 + 指示器。
	# 瞄准结束（松手释放或再按取消）：藏指示器、解冻、灰屏退场、镜头滑回。
	# 松手释放那一下紧接着还会进专属技时停——它在同一次调用里重新接管暂停/灰屏/镜头，中间不出帧，不会闪
	if kai:
		man_fang_jie_su()  # 大招慢放恢复到一半又进瞄准：先把时间流速结清，瞄准时停才接得上
		zhu_chang.get_tree().paused = true
		_kai_shi_ting_hui()
		_jing_tou_hua_dong(Vector2.ONE / XiangJiGuan.shi_jiao_bei() * miao_zhun_jing_tou_bei(neng), MIAO_ZHUN_JING_TOU_HUAN)
		if _miao_zhun_qi == null:
			_miao_zhun_qi = MiaoZhunZhiShiQi.new()
			zhu_chang.add_child(_miao_zhun_qi)
		_miao_zhun_qi.kai(zhu_chang, zhu_chang.yu, neng)
	else:
		if _miao_zhun_qi != null:
			_miao_zhun_qi.guan()
		zhu_chang.get_tree().paused = false
		_tui_shi_ting_hui()
		_jing_tou_hua_dong(Vector2.ONE / XiangJiGuan.shi_jiao_bei(), MIAO_ZHUN_JING_TOU_HUAN)
	# 技能面板暂停中必须醒着，按钮文案才刷新、「再按技能键取消」才点得动（测试夹具里可能没有这个节点）
	var ji_neng_mian_ban := zhu_chang.get_node_or_null(^"NengLiUI")
	if ji_neng_mian_ban != null and ji_neng_mian_ban.has_method(&"she_miao_zhong_mian_ban"):
		ji_neng_mian_ban.she_miao_zhong_mian_ban(kai)


func _jing_tou_hua_dong(mu_biao: Vector2, shi_chang: float) -> void:
	# 把镜头滑到指定倍率（树暂停时也要走）；接管同一个「演出镜头」补间
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = zhu_chang.create_tween()
	_yan_chu_jing_tou_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_yan_chu_jing_tou_tui.tween_property(zhu_chang.camera, "zoom", mu_biao, shi_chang) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
