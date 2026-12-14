extends YuNpc
# 批次 37（2026-12-04）中档自然 boss：大王乌贼——架构照抄鲸鲨（YuNpc shi_boss 系），
# 难度介于鲸鲨之下、小鱼之上，补齐「打小鱼 → 打鲸鲨/船」的中档断层。
# 血量口径（本批新开口子）：血池 = 玩家体型上限 ×45（鲸鲨参照系下调），由 tixing 承载；
# 视觉体型 = 玩家上限 ×2.2（另存快照走缩放，血池不进缩放公式，否则会把鱼撑成天幕）。
# 伤害口径全部走批次 25 统一 boss 口径：玩家咬它 = 它当前体型 3%（通用）；它咬玩家 ≈25%/口
# （_boos_kou_shang 覆写，鲸鲨 90% 的档位差）；身体碰撞中档 9%/蹭（peng_zhuang_shang_bei 覆写）；
# 技能直伤对它减半（ZhangBen 现成逻辑自动生效）；败退线 = 出场血池 25%（_boos_bai_ti_xian 覆写）。
# 三招 AI（各自冷却错峰 + 距离门槛，循环 + 随机间隔）：
#   1 墨汁喷吐：朝玩家脚下喷墨雾——遮屏暗化 + 雾中减速 30%，游出即解除；
#   2 触手横扫：预警圈 0.7 秒后扇形抽打——中伤害（≈12%）+ 击退；
#   3 触手缠握：命中抓握 2.5 秒节拍掉血，玩家持续推杆/猛摆方向（「按键频率」简化实现）提前挣脱。
# 仇恨 = 持续追玩家（批次 25 口径继承）；吃 NPC 小鱼整吞（继承）；免死豁免（shi_boss 不可被整吞，
# 继承）；屏外 1.2 屏不消失（boss 豁免继承），但 20 秒不见自行游走脱战（下次判定再遇，无奖励）。

# ---------- 数值常量（批次 37 口径） ----------
const XUE_CHI_BEI := 45.0                 # 血池倍率：出场血池 = 玩家体型上限 ×45
const SHI_JUE_BEI := 2.2                  # 视觉体型倍率：体型 ≈ 玩家上限 ×2.2（只进缩放）
const WU_ZEI_YAO_SHANG_HAI_BEI := 4.17    # 咬玩家倍率：3%×嘴2.0×4.17 ≈ 25%/口
const WU_ZEI_PENG_ZHUANG_BEI := 1.5       # 碰撞伤倍率：3%×嘴2.0×1.5 = 9%/蹭（鲸鲨 18% 的中档）
const BAI_TI_BI := 0.25                   # 败退线：血池剩 25% 即败退（咬击次数 ≈ 鲸鲨的 8 成）
const SHENG_JI_BEI := 0.04                # 首领成长：每 30 秒血池 +4%（鲸鲨「+2 绝对值」的血池化换算）
const GAN_ZHI_DING := 850.0               # 感知半径定值：血池口径下 tixing×90 会爆表（鲸鲨 700 同量级）
const MO_ZHI_JIAN_GE := 12.0              # 墨汁喷吐冷却基线（秒，实际 ×0.85~1.25 抖动）
const MO_ZHI_JU_LI := 900.0               # 墨汁喷吐触发距离（像素）
const MO_WU_BAN_JING := 340.0             # 墨雾半径（像素）
const MO_WU_SHOU_CUN := 6.0               # 墨雾存续（秒）≥ 减速窗口 4 秒，玩家可游出解除
const MO_WU_JIAN_SU := 0.7                # 雾中速度倍率（30% 减速）
const HENG_SAO_JIAN_GE := 9.0             # 触手横扫冷却基线（秒）
const HENG_SAO_JU_LI := 620.0             # 横扫触发距离（像素）
const HENG_SAO_YU_JING := 0.7             # 横扫预警圈时长（秒）
const HENG_SAO_BAN_JIAO := 1.05           # 扇形半角（弧度，≈60°）
const HENG_SAO_CHANG_BEI := 2.4           # 扇形半径 = 视觉体长 ×2.4
const HENG_SAO_SHANG_BEI := 0.48          # 横扫伤害：25% 口径 ×0.48 ≈ 12%（中伤害）
const HENG_SAO_TUI_JU := 150.0            # 击退位移（像素，0.35 秒推完）
const CHAN_WO_JIAN_GE := 14.0             # 触手缠握冷却基线（秒）
const CHAN_WO_JU_LI := 240.0              # 缠握触发距离（贴身）
const CHAN_WO_SHI_CHANG := 2.5            # 抓握时长（秒）
const CHAN_WO_JIE_PAI := 0.5              # 缠握掉血节拍（秒）：2.5 秒最多 5 拍
const CHAN_WO_SHANG_BEI := 0.32           # 每拍伤害：25% 口径 ×0.32 = 8%/拍
const BAI_TUO_XU_YAO := 1.5               # 挣脱强度需求：持续推杆 ≈1.5 秒
const BAI_TUO_BAI_XIANG := 1.2            # 单帧转向角（弧度）超过算一次「猛摆」+0.25
const BU_JIAN_YOU_ZOU_MIAO := 20.0        # 离玩家 1.2 屏持续 20 秒 → 游走脱战
const BU_JIAN_PING_BEI := 1.2             # 不见判定：距离超过 1.2 屏宽

signal ji_bai_xin_hao                     # 被打到败退线：调度器发奖励三件套（批次 37）
signal you_zou_xin_hao                    # 自行游走脱战：调度器空手收口（无奖励无冷却）

var wan_jia: Yu = null                    # 玩家（调度器注入；三招判定用）
var shi_jue_ti_xing := 20.0               # 视觉体型快照（spawn 时 = 玩家上限 ×SHI_JUE_BEI）
var _mo_zhi_cd := 4.0                     # 墨汁冷却剩余（开局错峰）
var _heng_sao_cd := 7.0                   # 横扫冷却剩余
var _chan_wo_cd := 10.0                   # 缠握冷却剩余
var _chan_wo_sheng_yu := 0.0              # 缠握剩余（>0 = 正抓着玩家）
var _chan_wo_ji_shi := 0.0                # 缠握掉血节拍累计
var _chan_wo_texiao: Node2D = null        # 缠握特效（跟着玩家）
var _bai_tuo_li := 0.0                    # 玩家挣脱强度累计（0~BAI_TUO_XU_YAO）
var _shang_ci_fang := Vector2.ZERO        # 上一帧玩家推杆方向（猛摆判定）
var _heng_sao_fang := Vector2.RIGHT       # 横扫施放瞬间锁定的方向（预警到点照这个打）
var _mo_wu: Node2D = null                 # 当前墨雾
var _bu_jian_ji_shi := 0.0                # 离玩家超过 1.2 屏的累计（≥20 秒游走脱战）
var _you_zou_zhong := false               # 游走中（防重复触发）

# ---------- 出场数值 ----------
static func chu_sheng_xue(shang_xian: float) -> float:
	# 出场血池 = 玩家体型上限 ×45（调度器生成时调用；鲸鲨参照系下调的中档血量）
	return shang_xian * XUE_CHI_BEI


static func wu_zei_yao_shang_hai(shou_ti: float, zui_ba: float, gong_ti := -1.0) -> float:
	# 乌贼咬玩家一口：A2 的 3% × 嘴巴 ×4.17 ≈ 25%/口（与 boos_yao_shang_hai 同构，档位差在倍率）
	var you_xiao := shou_ti
	if gong_ti > 0.0:
		you_xiao = minf(shou_ti, gong_ti)
	return ZhanDou.yao_ji_shang_hai(0.0, you_xiao, zui_ba) * WU_ZEI_YAO_SHANG_HAI_BEI


# ---------- 覆写口 ----------
func _ready() -> void:
	# 视觉体型快照必须在 super._ready 之前定好：super 末尾按 payload 落血池时会调 _ying_she_ti_xing
	shi_jue_ti_xing = maxf(ZhangBen.ti_xing_shang_xian(), 1.0) * SHI_JUE_BEI
	super._ready()
	gan_zhi = GAN_ZHI_DING  # 血池口径下 tixing×90 会爆表，感知半径按鲸鲨量级定值
	if wan_jia == null:
		wan_jia = _zhao_wan_jia()


func _ying_she_ti_xing() -> void:
	# 乌贼缩放走「视觉体型」：血池（tixing）不进缩放公式；掉血时视觉按血池比例收缩（下限 0.3），
	# 保住「被咬小」的读血反馈。败退线/伤害口径全按血池走，互不干扰。
	if shi_jue_ti_xing <= 0.0:
		super._ying_she_ti_xing()
		return
	var bili := clampf(tixing / maxf(tixing_chu_shi, 0.0001), 0.3, 1.0)
	scale = Vector2.ONE * ZhangBen.ti_xing_dao_chi_du(shi_jue_ti_xing * bili) * xing_xiang_bi


func _boos_kou_shang(shou_ti: float) -> float:
	# 乌贼咬玩家 ≈25%/口（批次 37 档位差；鲸鲨沿用基类 ×15 的 90% 口径）
	return wu_zei_yao_shang_hai(shou_ti, zui_ba, tixing)


func _boos_bai_ti_xian() -> float:
	# 血池口径败退线：出场血池 25%（基类的绝对值 2.0 是鲸鲨体型口径，对 45×上限的血池不适用）
	return maxf(tixing_chu_shi * BAI_TI_BI, ZhangBen.BOOS_BAI_TI_XING)


func peng_zhuang_shang_bei() -> float:
	# 乌贼碰撞伤中档：3%×嘴2.0×1.5 = 9%/蹭（鲸鲨 18% 的一半，批次 37 口径）
	return WU_ZEI_PENG_ZHUANG_BEI


func zou_boos_sheng_ji(delta: float) -> void:
	# 乌贼成长：每 30 秒血池 +4% 出场血池（「越拖越硬，逼玩家早点去挑战」的血池化换算）
	if not shi_boss:
		return
	_boos_sheng_ji_ji_shi += delta
	while _boos_sheng_ji_ji_shi >= BOOS_SHENG_JI_JIAN_GE:
		_boos_sheng_ji_ji_shi -= BOOS_SHENG_JI_JIAN_GE
		tixing += tixing_chu_shi * SHENG_JI_BEI
		_ying_she_ti_xing()


func shou_dao_yao_ji(shang_hai: float, lai_yuan = null, bu := "shen") -> void:
	# 批次 39：乌贼战遭遇相关掉落——被玩家咬中每口 5% 掉 1 颗珍珠（乘商店「珍珠嗅觉」加成）；
	# 已死/来源不是玩家不判；伤害流程照旧走基类
	if not si_le and lai_yuan is Yu:
		var zhen := get_node_or_null("/root/ZhenZhu")
		if zhen != null:
			zhen.wu_zei_yao_diao()
	super.shou_dao_yao_ji(shang_hai, lai_yuan, bu)


func _bei_ji_bai() -> void:
	# 乌贼败退：先松手（防缠握泄漏到玩家身上），再走首领败退通用收口，最后给调度器报死讯
	_jie_shu_chan_wo()
	super._bei_ji_bai()
	ji_bai_xin_hao.emit()


func _exit_tree() -> void:
	super._exit_tree()
	# 兜底还原：乌贼离树（败退淡出/游走/换场）时玩家身上的乌贼状态必须清干净
	if wan_jia != null and is_instance_valid(wan_jia):
		wan_jia.mo_wu_jian_su_bei = 1.0
		wan_jia.chan_wo_sheng_yu = 0.0


func _wan_huo() -> bool:
	# 玩家存活口径：玩家类没有 si_le 字段（那是 NPC/船的），用死亡演出标志 _si_wang_zhong 判
	return wan_jia != null and is_instance_valid(wan_jia) and not wan_jia._si_wang_zhong


# ---------- 每帧：技能层（追击由基类跑，这里只管三招与收口） ----------
func _process(delta: float) -> void:
	super._process(delta)
	if si_le or not is_inside_tree() or ZhangBen.jin_hua_dong_jie:
		return
	if _chan_wo_sheng_yu > 0.0 and (zai_kong_zhi() or you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"shu_fu")):
		_jie_shu_chan_wo()  # 乌贼被控住：缠握立刻松手
	_geng_xin_ji_neng(delta)


func _ren_xing_qi_yong() -> bool:
	# 批次 64：韧性通道接入——磨血积攒 → 霸体减伤压迫 → 易伤爆发（基类实现）；
	# 无尽 boss 层复用本脚本自动生效；鲸鲨等其它首领不覆写、不接入
	return true


func _geng_xin_ji_neng(delta: float) -> void:
	# 三招循环 + 随机间隔；失控/石化/束缚中不出招；游走计时独立于战斗状态
	var cd_jia := _ren_xing_cd_jia()  # 批次 64：霸体压迫——出招节奏 ×1.35
	_mo_zhi_cd = maxf(_mo_zhi_cd - delta * cd_jia, 0.0)
	_heng_sao_cd = maxf(_heng_sao_cd - delta * cd_jia, 0.0)
	_chan_wo_cd = maxf(_chan_wo_cd - delta * cd_jia, 0.0)
	_geng_bu_jian_you_zou(delta)
	if _chan_wo_sheng_yu > 0.0:
		_geng_chan_wo(delta)
		return  # 抓着玩家时不接新招
	if not _wan_huo():
		return
	if zai_kong_zhi() or you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"shu_fu"):
		return
	var ju := global_position.distance_to(wan_jia.global_position)
	if _chan_wo_cd <= 0.0 and ju <= CHAN_WO_JU_LI:
		_fang_chan_wo()
	elif _heng_sao_cd <= 0.0 and ju <= HENG_SAO_JU_LI:
		_fang_heng_sao()
	elif _mo_zhi_cd <= 0.0 and ju <= MO_ZHI_JU_LI:
		_fang_mo_zhi()


# ---------- 招一：墨汁喷吐 ----------
func _fang_mo_zhi() -> void:
	if not _wan_huo():
		return
	_mo_zhi_cd = MO_ZHI_JIAN_GE * randf_range(0.85, 1.25)
	var wu := MoWuTeXiao.new()
	wu.ban_jing = MO_WU_BAN_JING
	wu.shou_cun = MO_WU_SHOU_CUN
	wu.sheng_yu = MO_WU_SHOU_CUN
	wu.jian_su_bei = MO_WU_JIAN_SU
	wu.wan_jia = wan_jia
	add_child(wu)
	# 落点：玩家脚下偏乌贼方向一点（喷在玩家与乌贼之间，进场就得穿过雾）
	wu.global_position = wan_jia.global_position.lerp(global_position, 0.25)
	# TeXiaoKu 现有键：毒池水花冒充墨汁落水（不做新贴图，美术后续批）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), wu.global_position, MO_WU_BAN_JING * 0.6, {"chi_xu": 0.6})
	_mo_wu = wu


# ---------- 招二：触手横扫 ----------
func _fang_heng_sao() -> void:
	if not _wan_huo():
		return
	_heng_sao_cd = HENG_SAO_JIAN_GE * randf_range(0.85, 1.25)
	var fang := wan_jia.global_position - global_position
	_heng_sao_fang = fang.normalized() if fang.length() > 0.001 else Vector2.RIGHT
	var jing := HengSaoYuJing.new()
	jing.ban_jing = ti_chang() * HENG_SAO_CHANG_BEI
	jing.ban_jiao = HENG_SAO_BAN_JIAO
	jing.yu_jing = HENG_SAO_YU_JING
	jing.sheng_yu = HENG_SAO_YU_JING
	jing.mu_biao_jiao = _heng_sao_fang.angle()
	jing.wu_zei = self
	jing.hui_diao = _heng_sao_ming_zhong
	add_child(jing)


func _heng_sao_ming_zhong() -> void:
	# 预警圈到点：扇形抽打——玩家吃中伤害 + 击退；圈内 NPC 吃 A2 的 3%
	if si_le or not _wan_huo():
		return
	var ban_jing := ti_chang() * HENG_SAO_CHANG_BEI
	var cha := wan_jia.global_position - global_position
	var ju := cha.length()
	var jia := absf(_heng_sao_fang.angle_to(cha)) if ju > 0.001 else 0.0
	if ju <= ban_jing and jia <= HENG_SAO_BAN_JIAO:
		# 中伤害 ≈12% + 击退 0.35 秒推完（玩家 tui_kai 三参口径）
		var shang := wu_zei_yao_shang_hai(float(wan_jia.tixing), zui_ba, tixing) * HENG_SAO_SHANG_BEI
		wan_jia.shou_dao_yao_ji(shang, self)
		wan_jia.tui_kai(cha.normalized(), HENG_SAO_TUI_JU, 0.35)
	for mu in _zhou_wei_yu():
		if mu.si_le:
			continue
		var cha_mu: Vector2 = mu.global_position - global_position
		if cha_mu.length() > ban_jing or absf(_heng_sao_fang.angle_to(cha_mu)) > HENG_SAO_BAN_JIAO:
			continue
		mu.shou_dao_yao_ji(ZhanDou.yao_ji_shang_hai(tixing, float(mu.tixing), zui_ba), self)


# ---------- 招三：触手缠握 ----------
func _fang_chan_wo() -> void:
	if not _wan_huo():
		return
	_chan_wo_cd = CHAN_WO_JIAN_GE * randf_range(0.85, 1.25)
	_chan_wo_sheng_yu = CHAN_WO_SHI_CHANG
	_chan_wo_ji_shi = 0.0
	_bai_tuo_li = 0.0
	_shang_ci_fang = Vector2.ZERO
	wan_jia.bei_chan_wo(CHAN_WO_SHI_CHANG)  # 玩家侧：速度压制 + 计时自走
	var xiao := ChanWoTeXiao.new()
	xiao.wan_jia = wan_jia
	xiao.sheng_yu = CHAN_WO_SHI_CHANG
	xiao.kuan = wan_jia.ti_chang()
	_chan_wo_texiao = xiao
	add_child(xiao)


func _geng_chan_wo(delta: float) -> void:
	# 缠握进行中：节拍掉血 + 挣脱判定；玩家死亡/挣脱/计时到点都收口
	if not _wan_huo():
		_jie_shu_chan_wo()
		return
	_chan_wo_sheng_yu -= delta
	# 挣脱强度：持续推杆每秒 +1；帧间猛摆方向（>1.2 弧度）一次 +0.25——「按键频率」的简化实现
	var fang := wan_jia.fang_xiang
	if fang.length() > 0.5:
		_bai_tuo_li += delta
		if _shang_ci_fang.length() > 0.5 and absf(_shang_ci_fang.angle_to(fang)) > BAI_TUO_BAI_XIANG:
			_bai_tuo_li += 0.25
	_shang_ci_fang = fang
	# 掉血节拍：每 0.5 秒一拍 8%
	_chan_wo_ji_shi += delta
	while _chan_wo_ji_shi >= CHAN_WO_JIE_PAI:
		_chan_wo_ji_shi -= CHAN_WO_JIE_PAI
		if _chan_wo_sheng_yu > 0.0 and wan_jia.chan_wo_sheng_yu > 0.0:
			var shang := wu_zei_yao_shang_hai(float(wan_jia.tixing), zui_ba, tixing) * CHAN_WO_SHANG_BEI
			wan_jia.shou_dao_yao_ji(shang, self)
	if _bai_tuo_li >= BAI_TUO_XU_YAO:
		_jie_shu_chan_wo()  # 玩家挣脱成功
	elif _chan_wo_sheng_yu <= 0.0:
		_jie_shu_chan_wo()  # 抓满 2.5 秒自然松手


func _jie_shu_chan_wo() -> void:
	# 松手：玩家速度压制立刻解除，特效回收
	_chan_wo_sheng_yu = 0.0
	if _chan_wo_texiao != null and is_instance_valid(_chan_wo_texiao):
		_chan_wo_texiao.queue_free()
	_chan_wo_texiao = null
	if wan_jia != null and is_instance_valid(wan_jia):
		wan_jia.chan_wo_sheng_yu = 0.0


# ---------- 20 秒不见 → 游走脱战 ----------
func _geng_bu_jian_you_zou(delta: float) -> void:
	# 屏外豁免口径（批次 23）：boss 出屏不消失；但离玩家 1.2 屏持续 20 秒 → 游走脱战（下次判定再遇）
	if _you_zou_zhong or si_le:
		return
	if not _wan_huo():
		return  # 没有参照物不计时（测试直接设 _bu_jian_ji_shi 或调 you_zou）
	var ping_kuan := 1152.0
	if is_inside_tree() and get_viewport() != null:
		ping_kuan = get_viewport().get_visible_rect().size.x
	if global_position.distance_to(wan_jia.global_position) <= ping_kuan * BU_JIAN_PING_BEI:
		_bu_jian_ji_shi = 0.0
		return
	_bu_jian_ji_shi += delta
	if _bu_jian_ji_shi >= BU_JIAN_YOU_ZOU_MIAO:
		you_zou()


func you_zou() -> void:
	# 游走脱战：往远离玩家的方向淡出离场；无奖励、无冷却（调度器回到空闲重新判定）
	if _you_zou_zhong or si_le:
		return
	_you_zou_zhong = true
	_jie_shu_chan_wo()
	if _mo_wu != null and is_instance_valid(_mo_wu):
		_mo_wu.queue_free()  # 雾随乌贼离场（_exit_tree 兜底还原玩家倍率）
	_mo_wu = null
	you_zou_xin_hao.emit()
	var li_kai := Vector2.RIGHT
	if wan_jia != null and is_instance_valid(wan_jia):
		var chao := global_position - wan_jia.global_position
		if chao.length() > 0.001:
			li_kai = chao.normalized()
	var li_kai_tween := create_tween()
	li_kai_tween.set_parallel(true)
	li_kai_tween.tween_property(self, "global_position", global_position + li_kai * 400.0, 1.2)
	li_kai_tween.tween_property(self, "modulate:a", 0.0, 1.2)
	li_kai_tween.chain().tween_callback(queue_free)


# ---------- 内部特效类：全部程序绘制（批次 37 不做新贴图，美术后续批） ----------
class MoWuTeXiao extends Node2D:
	# 墨雾：遮屏暗化大圈 + 墨云本体；玩家在雾里减速、游出即还原（可游出解除的唯一判定口）
	var ban_jing := 340.0
	var shou_cun := 6.0
	var sheng_yu := 6.0
	var jian_su_bei := 0.7
	var wan_jia: Yu = null

	func _ready() -> void:
		z_index = 80  # 压在鱼身上层：遮屏暗化读得出来

	func _process(delta: float) -> void:
		sheng_yu -= delta
		if sheng_yu <= 0.0:
			queue_free()
			return
		var zai_wu_li := false
		if wan_jia != null and is_instance_valid(wan_jia) and not wan_jia._si_wang_zhong:
			zai_wu_li = global_position.distance_to(wan_jia.global_position) <= ban_jing
			wan_jia.mo_wu_jian_su_bei = jian_su_bei if zai_wu_li else 1.0
		queue_redraw()

	func _draw() -> void:
		var chu_xian := clampf(minf(shou_cun - sheng_yu, sheng_yu) / 1.0, 0.0, 1.0)  # 进出 1 秒淡入淡出
		# 遮屏暗化：大圈罩住雾区（雾半径 ×2.6），玩家进雾即感觉「屏幕变暗」
		draw_circle(Vector2.ZERO, ban_jing * 2.6, Color(0.01, 0.02, 0.06, 0.45 * chu_xian))
		for i in range(6):
			var wei := Vector2.RIGHT.rotated(TAU * float(i) / 6.0) * ban_jing * 0.55
			draw_circle(wei, ban_jing * (0.55 + 0.08 * float(i % 3)), Color(0.02, 0.03, 0.07, 0.55 * chu_xian))
		draw_circle(Vector2.ZERO, ban_jing * 0.8, Color(0.015, 0.02, 0.05, 0.7 * chu_xian))

	func _exit_tree() -> void:
		# 兜底还原：雾散/节点回收时玩家减速倍率必须回 1.0
		if wan_jia != null and is_instance_valid(wan_jia):
			wan_jia.mo_wu_jian_su_bei = 1.0


class HengSaoYuJing extends Node2D:
	# 横扫预警圈：扇形渐亮 0.7 秒，到点回调乌贼侧结算（伤害+击退），自身即回收
	var ban_jing := 600.0
	var ban_jiao := 1.05
	var yu_jing := 0.7
	var sheng_yu := 0.7
	var mu_biao_jiao := 0.0
	var wu_zei: Node2D = null
	var hui_diao: Callable = Callable()

	func _ready() -> void:
		z_index = 70

	func _process(delta: float) -> void:
		sheng_yu -= delta
		if wu_zei != null and is_instance_valid(wu_zei):
			global_position = wu_zei.global_position  # 预警跟着乌贼本体走
		if sheng_yu <= 0.0:
			queue_free()
			if hui_diao.is_valid():
				hui_diao.call()
			return
		queue_redraw()

	func _draw() -> void:
		var t := 1.0 - clampf(sheng_yu / maxf(yu_jing, 0.001), 0.0, 1.0)  # 0→1 渐亮
		var se := Color(1.0, 0.35, 0.15, 0.28 + 0.3 * t)
		var dian: PackedVector2Array = [Vector2.ZERO]
		for i in range(25):
			var jiao := -ban_jiao + 2.0 * ban_jiao * float(i) / 24.0
			dian.append(Vector2.RIGHT.rotated(jiao) * ban_jing)
		draw_colored_polygon(dian, se)


class ChanWoTeXiao extends Node2D:
	# 缠握特效：三圈触手螺旋跟着玩家转，抓握结束即回收
	var wan_jia: Yu = null
	var sheng_yu := 2.5
	var kuan := 60.0

	func _ready() -> void:
		z_index = 85

	func _process(delta: float) -> void:
		sheng_yu -= delta
		if wan_jia == null or not is_instance_valid(wan_jia) or wan_jia._si_wang_zhong:
			queue_free()
			return
		global_position = wan_jia.global_position  # 跟着玩家
		rotation += delta * 6.0
		queue_redraw()

	func _draw() -> void:
		for i in range(3):
			var se := Color(0.85, 0.45, 0.9, 0.75)
			draw_arc(Vector2.ZERO, kuan * (0.5 + 0.2 * float(i)), 0.0, TAU * 0.75, 24, se, maxf(7.0 - 1.5 * float(i), 2.0))
