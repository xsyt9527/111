extends YuNpc
# 批次 47（2026-12-05）高阶巡猎 boss：深渊利维坦——架构照抄大王乌贼（YuNpc shi_boss 系 + 血池口径），
# Hungry Shark 式大型天敌：Lv.25 起在几个海区之间巡猎（玩家进入巡猎区且等级达标才正式开战）。
# 血量口径：出场血池 = 玩家体型上限 ×60 ×（1 + 0.02×(玩家等级−25)）×（1 + 0.05×(无尽层−8)）
#   （缩放公式钉死在 chu_sheng_xue，常量表即文档）；视觉体型 = 玩家上限 ×2.6（只进缩放）。
# 伤害口径（批次 25 统一 boss 口径）：玩家咬它 = 它当前体型 3%（通用）；它咬玩家 ≈30%/口
#   （3%×嘴2.0×5.0，比乌贼 25% 更狠的顶配档）；碰撞 12%/蹭（×2.0）；技能直伤对它减半（基类自动）；
#   败退线 = 出场血池 25%；受控制技能影响但 Boss 韧性减半——失控（电麻/毒晕满条）时长 ×0.5
#   （_chu_fa_yun_xuan 覆写口，石化/束缚走基类照常）。
# 三阶段战（按血量比例切换，只降不升；转阶段发信号给调度器播横幅）：
#   P1（>60%）：巡游追咬 + 冲撞——预警线 0.8 秒 → 直线冲锋 0.9 秒，路径命中玩家吃 ≈24% + 击退；
#   P2（≤60%）：转阶段召唤 3~5 条深渊小鱼护卫（灯笼鱼，正常 AI）一次（血量回升不重召）；
#        新增「尾扫」近身扇形 AOE：预警 0.6 秒 → 扇形 ≈20% + 击退，扇内 NPC 也挨打；
#   P3（≤30%）：狂暴——移速 ×1.25、技能冷却 ÷1.4（≈×0.7 更频繁）；新增「吞噬涡流」：
#        半径 500 内玩家被持续拉向本体；攻击命中附带短暂减速（0.75 倍速 2 秒）。
# 遭遇/脱战口径（与乌贼游走脱战同一家族）：
#   · 巡猎态（xun_lie_zhong）：不索敌不追咬，只在巡猎点间游弋；玩家进入巡猎半径 → 激活（横幅+开战）；
#   · 战斗中玩家逃出巡猎区（1.5 屏外持续 3 秒）→ boss 游走脱战（无奖励无冷却，下次判定再遇满血个体）；
#   · 玩家死亡 → boss 游走消退（下次判定再遇全新个体）；
#   · 20 秒不见（1.2 屏外）→ 游走脱战（继承乌贼口径，防巡猎个体永驻）。
# 击杀奖励三件套由调度器收口：珍珠 20 + 无伤加成 10（无伤口径：利维坦本体攻击从未命中玩家）、
#   经验 ≈4 级、成就「屠渊者」+18 珍珠（CHENG_JIU_ZHEN_ZHU 表，防重发在发放口）。

# ---------- 数值常量（批次 47 口径） ----------
const XUE_CHI_BEI := 60.0                 # 血池倍率：出场血池 = 玩家上限 ×60（乌贼 45 的上位档）
const DENG_JIA := 0.02                    # 每高解锁等级 1 级血量 +2%（等级缩放）
const CENG_JIA := 0.05                    # 无尽每超 8 层 1 层血量 +5%（层数缩放）
const XIE_SUO_DENG_JI := 25               # 解锁等级（血量缩放与遭遇判定共用一个门槛）
const WU_JIN_CENG_MIN := 8                # 无尽层数门槛：≥8 层随机出现
const SHI_JUE_BEI := 2.6                  # 视觉体型倍率：体型 ≈ 玩家上限 ×2.6（只进缩放）
const LI_WEI_TAN_YAO_SHANG_HAI_BEI := 5.0 # 咬玩家倍率：3%×嘴2.0×5.0 = 30%/口
const LI_WEI_TAN_PENG_ZHUANG_BEI := 2.0   # 碰撞伤倍率：3%×嘴2.0×2.0 = 12%/蹭
const BAI_TI_BI := 0.25                   # 败退线：血池剩 25% 即败退（boss 战口径与乌贼一致）
const SHENG_JI_BEI := 0.05                # 首领成长：每 30 秒血池 +5%（乌贼 4% 的上位档）
const GAN_ZHI_DING := 1000.0              # 感知半径定值：血池口径下 tixing×90 会爆表
const KONG_ZHI_REN_XING := 0.5            # Boss 韧性：失控（电麻/毒晕满条）时长 ×0.5
const P2_XIAN := 0.6                      # P2 门槛：血量比 ≤60%
const P3_XIAN := 0.3                      # P3 门槛：血量比 ≤30%
const XUN_LIE_BAN_JING := 900.0           # 巡猎半径（像素）：玩家进入才正式激活开战
const XUN_LIE_SU_DU_BEI := 0.6            # 巡猎游弋速度 = 巡游速度 ×0.6（大块头压着水层慢慢巡）
const WAN_WANG_XIAO_TUI_MIAO := 1.0       # 玩家死亡消退等待（秒）：确认死亡演出后 boss 游走
const TUI_ZHAN_PING_BEI := 1.5            # 脱战判定：距玩家超过 1.5 屏宽
const TUI_ZHAN_MIAO := 3.0                # 脱战等待（秒）：逃出巡猎区 3 秒 → boss 游走
const BU_JIAN_YOU_ZOU_MIAO := 20.0        # 1.2 屏外持续 20 秒 → 游走脱战（乌贼口径继承）
const BU_JIAN_PING_BEI := 1.2             # 不见判定：距离超过 1.2 屏宽
const CHONG_JIAN_GE := 11.0               # 冲撞冷却基线（秒，实际 ×0.85~1.25 抖动）
const CHONG_JU_LI := 1400.0               # 冲撞预警线长度（像素）
const CHONG_YU_JING := 0.8                # 预警线时长（秒）
const CHONG_SHI_CHANG := 0.9              # 冲锋持续（秒）
const CHONG_SU_BEI := 3.0                 # 冲锋速度 = 巡游速度 ×3
const CHONG_SHANG_BEI := 0.8              # 冲撞伤害：30% 口径 ×0.8 = 24%/撞
const CHONG_TUI_JU := 240.0               # 冲撞击退（像素）
const CHONG_BAN_JING_BEI := 0.45          # 冲撞命中判定半径 = 视觉体长 ×0.45
const WEI_SAO_JIAN_GE := 9.0              # 尾扫冷却基线（秒，P2 解锁后生效）
const WEI_SAO_JU_LI := 700.0              # 尾扫触发距离（像素）
const WEI_SAO_YU_JING := 0.6              # 尾扫预警时长（秒）
const WEI_SAO_BAN_JIAO := 1.05            # 扇形半角（弧度，≈60°）
const WEI_SAO_CHANG_BEI := 2.0            # 扇形半径 = 视觉体长 ×2.0
const WEI_SAO_SHANG_BEI := 0.66           # 尾扫伤害：30% 口径 ×0.66 ≈ 20%
const WEI_SAO_TUI_JU := 180.0             # 尾扫击退（像素）
const HU_WEI_ZUI_SHAO := 3                # P2 召唤护卫下限
const HU_WEI_ZUI_DUO := 5                 # P2 召唤护卫上限
const HU_WEI_JU := 200.0                  # 护卫出生环半径（像素）
const KUANG_BAO_SU_BEI := 1.25            # P3 狂暴移速倍率
const KUANG_BAO_CD_BEI := 0.7             # P3 技能冷却倍率（冷却时长 ×0.7，实现按 ÷1.4 减速率）
const WO_LIU_BAN_JING := 500.0            # 吞噬涡流半径（像素）
const WO_LIU_LA_SU := 220.0               # 涡流拉拽速度（像素/秒）
const P3_JIAN_SU_BEI := 0.75              # P3 攻击附带减速倍率（25% 减速）
const P3_JIAN_SU_MIAO := 2.0              # 附带减速持续（秒）

signal ji_bai_xin_hao                      # 被打到败退线：调度器发奖励三件套（批次 47）
signal you_zou_xin_hao                     # 游走脱战/消退：调度器空手收口（无奖励无冷却）
signal zhuan_duan_xin_hao(duan: int)       # 转阶段播报（调度器播 P2/P3 横幅）
signal ji_huo_xin_hao                      # 巡猎态 → 玩家进入巡猎区正式开战（调度器播现身横幅）

enum JieDuan { P1, P2, P3 }

const HU_WEI_YU_ZHONG := preload("res://data/yuzhong/ye_deng_long_yu.tres")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")

var wan_jia: Yu = null                    # 玩家（调度器注入）
var rng := RandomNumberGenerator.new()    # 随机源（召唤数量/冷却抖动；测试可固定种子做确定性断言）
var shi_jue_ti_xing := 20.0               # 视觉体型快照（spawn 时 = 玩家上限 ×SHI_JUE_BEI）
var xun_lie_zhong := false                # 巡猎态：true = 不索敌只在巡猎点间游弋（调度器生成时置位）
var jie_duan: int = JieDuan.P1            # 当前阶段（只降血只升段）
var _ben_ti_ming_zhong := false           # 无伤判定：本体攻击（咬/撞/扫）命中过玩家即破完美
var _chong_cd := 6.0                      # 冲撞冷却剩余（开局错峰）
var _wei_sao_cd := 6.0                    # 尾扫冷却剩余
var _chong_yu_jing_sheng_yu := 0.0        # 冲撞预警剩余（>0 = 预警中）
var _chong_chong_ci_sheng_yu := 0.0       # 冲锋剩余（>0 = 冲锋中）
var _chong_fang := Vector2.RIGHT          # 冲锋锁定方向（预警到点照这个打）
var _chong_ming_zhong_guo := false        # 单次冲锋去重
var _chong_xian: Node2D = null            # 冲撞预警线特效
var _wei_sao_fang := Vector2.RIGHT        # 尾扫施放瞬间锁定的方向
var _yi_zhao_huan := false                # P2 召唤一次性标志（血量回升不重召）
var _hu_wei_zu: Array[Node] = []          # 当前护卫（游走/败退时清散）
var _kuang_bao_zhong := false             # P3 狂暴标志
var _yuan_sudu := 0.0                     # 狂暴前的原速（还原用）
var _jian_su_sheng_yu := 0.0              # P3 攻击附带减速剩余（>0 = 玩家被减速）
var _wan_wang_ji_shi := 0.0               # 玩家死亡确认累计（≥1 秒 → 消退）
var _tui_zhan_ji_shi := 0.0               # 玩家逃出巡猎区累计（≥3 秒 → 游走）
var _bu_jian_ji_shi := 0.0                # 1.2 屏外累计（≥20 秒游走，乌贼口径）
var _you_zou_zhong := false               # 游走中（防重复触发）
var _xun_lie_dian: Array[Vector2] = []    # 巡猎点（世界坐标）：调度器生成时注入 3 个
var _xun_lie_mu_biao := 0                 # 当前巡猎目标下标
var _wo_liu_texiao: Node2D = null         # 涡流特效（P3 常驻跟随）
var _xue_tiao: Node2D = null              # boss 头顶血条（HUD：批次 47）


# ---------- 出场数值（缩放公式钉死：血池 = 上限×60×等级档×层数档） ----------
static func chu_sheng_xue(shang_xian: float, deng: int, ceng: int) -> float:
	var deng_dang := 1.0 + DENG_JIA * float(maxi(deng - XIE_SUO_DENG_JI, 0))
	var ceng_dang := 1.0 + CENG_JIA * float(maxi(ceng - WU_JIN_CENG_MIN, 0))
	return shang_xian * XUE_CHI_BEI * deng_dang * ceng_dang


static func li_wei_tan_yao_shang_hai(shou_ti: float, zui_ba: float, gong_ti := -1.0) -> float:
	# 利维坦咬玩家一口：3% × 嘴巴 ×5.0 ≈ 30%/口（boos_yao_shang_hai 同构，顶配档倍率）
	var you_xiao := shou_ti
	if gong_ti > 0.0:
		you_xiao = minf(shou_ti, gong_ti)
	return ZhanDou.yao_ji_shang_hai(0.0, you_xiao, zui_ba) * LI_WEI_TAN_YAO_SHANG_HAI_BEI


# ---------- 覆写口 ----------
func _ready() -> void:
	# 视觉体型快照必须在 super._ready 之前定好：super 末尾按 payload 落血池时调 _ying_she_ti_xing
	shi_jue_ti_xing = maxf(ZhangBen.ti_xing_shang_xian(), 1.0) * SHI_JUE_BEI
	super._ready()
	gan_zhi = GAN_ZHI_DING
	if wan_jia == null:
		wan_jia = _zhao_wan_jia()
	if xun_lie_zhong:
		ai_kai_qi = false  # 巡猎态不索敌不追咬：玩家进入巡猎区才激活
		gan_zhi = 0.0
	_jian_boss_xue_tiao()


func _ying_she_ti_xing() -> void:
	# 利维坦缩放走「视觉体型」（血池不进缩放公式，否则撑成天幕）；掉血时视觉按血池比例收缩
	if shi_jue_ti_xing <= 0.0:
		super._ying_she_ti_xing()
		return
	var bili := clampf(tixing / maxf(tixing_chu_shi, 0.0001), 0.3, 1.0)
	scale = Vector2.ONE * ZhangBen.ti_xing_dao_chi_du(shi_jue_ti_xing * bili) * xing_xiang_bi


func _boos_kou_shang(shou_ti: float) -> float:
	# 利维坦咬玩家 ≈30%/口（批次 47 顶配档；乌贼 25%/口的上位）
	return li_wei_tan_yao_shang_hai(shou_ti, zui_ba, tixing)


func _boos_bai_ti_xian() -> float:
	# 血池口径败退线：出场血池 25%（与乌贼同一家族口径）
	return maxf(tixing_chu_shi * BAI_TI_BI, ZhangBen.BOOS_BAI_TI_XING)


func peng_zhuang_shang_bei() -> float:
	# 利维坦碰撞伤：3%×嘴2.0×2.0 = 12%/蹭（乌贼 9% 与鲸鲨 18% 之间）
	return LI_WEI_TAN_PENG_ZHUANG_BEI


func zou_boos_sheng_ji(delta: float) -> void:
	# 利维坦成长：每 30 秒血池 +5% 出场血池（越拖越硬，逼玩家速战）
	if not shi_boss:
		return
	_boos_sheng_ji_ji_shi += delta
	while _boos_sheng_ji_ji_shi >= BOOS_SHENG_JI_JIAN_GE:
		_boos_sheng_ji_ji_shi -= BOOS_SHENG_JI_JIAN_GE
		tixing += tixing_chu_shi * SHENG_JI_BEI
		_ying_she_ti_xing()


func _chu_fa_yun_xuan(wan_jia_shi_jia := false) -> void:
	# Boss 韧性（批次 47）：玩家施加的失控（电麻/毒晕满条）时长 ×0.5（套装加成先算再减半）；
	# 石化/束缚不走失控条，照基类口径，不受此韧性影响（口径写明）
	super._chu_fa_yun_xuan(wan_jia_shi_jia)
	_yun_xuan_ji_shi *= KONG_ZHI_REN_XING


func _yao(mu) -> void:
	# 批次 47：P3 狂暴攻击附带短暂减速——咬击命中玩家时挂（冲撞/尾扫命中点各自另挂）
	super._yao(mu)
	if not si_le and jie_duan == JieDuan.P3 and _kuang_bao_zhong \
			and mu is Yu and mu == wan_jia and _wan_huo():
		_fu_jia_jian_su()


func _bei_ji_bai() -> void:
	# 利维坦败退：先清场（护卫/涡流/减速），再走首领败退通用收口，最后给调度器报死讯
	_qing_hu_wei()
	_shou_wo_liu()
	super._bei_ji_bai()
	ji_bai_xin_hao.emit()


func _exit_tree() -> void:
	super._exit_tree()
	_qing_hu_wei()
	_shou_wo_liu()
	# 兜底还原：利维坦离树时玩家身上的减速状态必须清干净
	if wan_jia != null and is_instance_valid(wan_jia):
		wan_jia.mo_wu_jian_su_bei = 1.0


func _wan_huo() -> bool:
	# 玩家存活口径：玩家类没有 si_le 字段（那是 NPC/船的），用死亡演出标志 _si_wang_zhong 判
	return wan_jia != null and is_instance_valid(wan_jia) and not wan_jia._si_wang_zhong


# ---------- 每帧：巡猎层 / 战斗层 ----------
func _process(delta: float) -> void:
	super._process(delta)
	if si_le or not is_inside_tree() or ZhangBen.jin_hua_dong_jie:
		return
	if xun_lie_zhong:
		_geng_xun_lie(delta)
		return
	if not _wan_huo():
		# 玩家死亡口径：确认 1 秒后 boss 游走消退（下次判定再遇全新满血个体）
		_wan_wang_ji_shi += delta
		if _wan_wang_ji_shi >= WAN_WANG_XIAO_TUI_MIAO:
			you_zou()
		return
	_wan_wang_ji_shi = 0.0
	_geng_xin_jian_su(delta)   # P3 攻击附带减速倒计时
	_geng_xin_jie_duan()       # 血量比例 → 阶段切换（只降不升）
	_geng_xin_wo_liu(delta)    # P3 涡流吸附
	_geng_xin_ji_neng(delta)   # 冲撞/尾扫循环（追咬由基类跑）
	_geng_xin_tui_zhan(delta)  # 玩家逃出巡猎区 3 秒 → 游走脱战
	_geng_bu_jian_you_zou(delta)


# ---------- 巡猎态：点间游弋 + 进入巡猎区激活 ----------
func _geng_xun_lie(delta: float) -> void:
	if not _wan_huo():
		_wan_wang_ji_shi += delta
		if _wan_wang_ji_shi >= WAN_WANG_XIAO_TUI_MIAO:
			you_zou()
		return
	_wan_wang_ji_shi = 0.0
	_xun_you(delta)
	if wan_jia != null and is_instance_valid(wan_jia) \
			and global_position.distance_to(wan_jia.global_position) <= XUN_LIE_BAN_JING:
		ji_huo()


func _xun_you(delta: float) -> void:
	# 巡猎游弋：巡猎点之间往返（大块头在几个海区之间慢慢压水层）
	if _xun_lie_dian.is_empty():
		return
	var mu_biao_dian: Vector2 = _xun_lie_dian[_xun_lie_mu_biao]
	global_position = global_position.move_toward(mu_biao_dian, sudu * XUN_LIE_SU_DU_BEI * delta)
	if global_position.distance_to(mu_biao_dian) <= 40.0:
		_xun_lie_mu_biao = (_xun_lie_mu_biao + 1) % _xun_lie_dian.size()


func ji_huo() -> void:
	# 正式开战：激活追咬 + 恢复感知 + 记无伤判定起点（横幅由调度器播）
	if not xun_lie_zhong or si_le:
		return
	xun_lie_zhong = false
	ai_kai_qi = true
	gan_zhi = GAN_ZHI_DING
	_ben_ti_ming_zhong = false
	_chong_cd = CHONG_JIAN_GE * rng.randf_range(0.85, 1.25)
	_wei_sao_cd = WEI_SAO_JIAN_GE * rng.randf_range(0.85, 1.25)
	ji_huo_xin_hao.emit()


# ---------- 阶段切换 ----------
func _geng_xin_jie_duan() -> void:
	var bili := tixing / maxf(tixing_chu_shi, 0.0001)
	var xin := JieDuan.P1
	if bili <= P3_XIAN:
		xin = JieDuan.P3
	elif bili <= P2_XIAN:
		xin = JieDuan.P2
	if xin > jie_duan:
		jie_duan = xin
		_duan_qie_huan()


func _duan_qie_huan() -> void:
	match jie_duan:
		JieDuan.P2:
			if not _yi_zhao_huan:
				_zhao_huan_hu_wei()  # 召唤一次性：血量回升不重召
		JieDuan.P3:
			_jin_ru_kuang_bao()
	zhuan_duan_xin_hao.emit(jie_duan)


func _jin_ru_kuang_bao() -> void:
	# P3 狂暴：移速 ×1.25 + 技能冷却 ÷1.4（≈×0.7）+ 涡流常驻
	if _kuang_bao_zhong:
		return
	_kuang_bao_zhong = true
	_yuan_sudu = sudu
	sudu *= KUANG_BAO_SU_BEI
	var wo := WoLiuTeXiao.new()
	wo.li_wei_tan = self
	wo.ban_jing = WO_LIU_BAN_JING
	_wo_liu_texiao = wo
	add_child(wo)


func _geng_xin_wo_liu(delta: float) -> void:
	# 吞噬涡流：P3 且未被控住时，半径内玩家被持续拉向本体（位移不含伤害，配近身咬才有威胁）
	if not _kuang_bao_zhong or not _wan_huo():
		return
	if zai_kong_zhi() or you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"shu_fu"):
		return
	var cha := wan_jia.global_position - global_position
	if cha.length() <= WO_LIU_BAN_JING and cha.length() > 1.0:
		wan_jia.global_position = wan_jia.global_position.move_toward(
				global_position, WO_LIU_LA_SU * delta)


# ---------- 技能层：冲撞 / 尾扫 ----------
func _ren_xing_qi_yong() -> bool:
	# 批次 64：韧性通道接入——磨血积攒 → 霸体减伤压迫 → 易伤爆发（基类实现）；
	# 无尽 boss 层复用本脚本自动生效；鲸鲨等其它首领不覆写、不接入
	return true


func _geng_xin_ji_neng(delta: float) -> void:
	# 技能循环 + 随机间隔；失控/石化/束缚中不出招；预警/冲锋期间不接新招
	var cd_jia := 1.0
	if _kuang_bao_zhong:
		cd_jia = 1.0 / KUANG_BAO_CD_BEI  # 冷却时长 ×0.7 = 减速率 ÷0.7
	cd_jia *= _ren_xing_cd_jia()  # 批次 64：霸体压迫——出招节奏 ×1.35（与狂暴档可叠）
	_chong_cd = maxf(_chong_cd - delta * cd_jia, 0.0)
	_wei_sao_cd = maxf(_wei_sao_cd - delta * cd_jia, 0.0)
	if _chong_yu_jing_sheng_yu > 0.0:
		_chong_yu_jing_sheng_yu -= delta
		if _chong_yu_jing_sheng_yu <= 0.0:
			_qi_chong()
		return
	if _chong_chong_ci_sheng_yu > 0.0:
		_geng_chong_ci(delta)
		return
	if not _wan_huo():
		return
	if zai_kong_zhi() or you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"shu_fu"):
		return
	var ju := global_position.distance_to(wan_jia.global_position)
	if _wei_sao_cd <= 0.0 and jie_duan >= JieDuan.P2 and ju <= WEI_SAO_JU_LI:
		_fang_wei_sao()
	elif _chong_cd <= 0.0 and ju <= CHONG_JU_LI:
		_fang_chong_zhuang()


# ---------- 招一：冲撞（P1 起） ----------
func _fang_chong_zhuang() -> void:
	if not _wan_huo():
		return
	_chong_cd = CHONG_JIAN_GE * rng.randf_range(0.85, 1.25)
	var fang := wan_jia.global_position - global_position
	_chong_fang = fang.normalized() if fang.length() > 0.001 else Vector2.RIGHT
	_chong_ming_zhong_guo = false
	_chong_yu_jing_sheng_yu = CHONG_YU_JING
	var xian := ChongXianTeXiao.new()
	xian.li_wei_tan = self
	xian.chang = CHONG_JU_LI
	xian.sheng_yu = CHONG_YU_JING
	_chong_xian = xian
	add_child(xian)


func _qi_chong() -> void:
	# 预警到点：沿锁定方向直线冲锋 0.9 秒（预警线回收）
	if _chong_xian != null and is_instance_valid(_chong_xian):
		_chong_xian.queue_free()
	_chong_xian = null
	_chong_chong_ci_sheng_yu = CHONG_SHI_CHANG


func _geng_chong_ci(delta: float) -> void:
	# 冲锋推进：路径命中玩家一次（伤害+击退+减速）；冲完收口
	_chong_chong_ci_sheng_yu -= delta
	global_position += _chong_fang * sudu * CHONG_SU_BEI * ren_xing_su_bei() * delta  # 批次 64：霸体压迫——冲锋提速 ×1.3
	if not _chong_ming_zhong_guo and _wan_huo() \
			and global_position.distance_to(wan_jia.global_position) <= ti_chang() * CHONG_BAN_JING_BEI:
		_chong_ming_zhong_guo = true
		_ben_ti_ming_zhong = true
		var shang := li_wei_tan_yao_shang_hai(float(wan_jia.tixing), zui_ba, tixing) * CHONG_SHANG_BEI
		wan_jia.shou_dao_yao_ji(shang, self)
		wan_jia.tui_kai(_chong_fang, CHONG_TUI_JU, 0.4)
		_fu_jia_jian_su()
	if _chong_chong_ci_sheng_yu <= 0.0:
		_chong_chong_ci_sheng_yu = 0.0


# ---------- 招二：尾扫（P2 起） ----------
func _fang_wei_sao() -> void:
	if not _wan_huo():
		return
	_wei_sao_cd = WEI_SAO_JIAN_GE * rng.randf_range(0.85, 1.25)
	var fang := wan_jia.global_position - global_position
	_wei_sao_fang = fang.normalized() if fang.length() > 0.001 else Vector2.RIGHT
	var jing := WeiSaoYuJing.new()
	jing.ban_jing = ti_chang() * WEI_SAO_CHANG_BEI
	jing.ban_jiao = WEI_SAO_BAN_JIAO
	jing.yu_jing = WEI_SAO_YU_JING
	jing.sheng_yu = WEI_SAO_YU_JING
	jing.mu_biao_jiao = _wei_sao_fang.angle()
	jing.li_wei_tan = self
	jing.hui_diao = _wei_sao_ming_zhong
	add_child(jing)


func _wei_sao_ming_zhong() -> void:
	# 预警圈到点：近身扇形 AOE——玩家吃 ≈20% + 击退；圈内 NPC 吃 3% 通用
	if si_le or not _wan_huo():
		return
	var ban_jing := ti_chang() * WEI_SAO_CHANG_BEI
	var cha := wan_jia.global_position - global_position
	var ju := cha.length()
	var jia := absf(_wei_sao_fang.angle_to(cha)) if ju > 0.001 else 0.0
	if ju <= ban_jing and jia <= WEI_SAO_BAN_JIAO:
		_ben_ti_ming_zhong = true
		var shang := li_wei_tan_yao_shang_hai(float(wan_jia.tixing), zui_ba, tixing) * WEI_SAO_SHANG_BEI
		wan_jia.shou_dao_yao_ji(shang, self)
		wan_jia.tui_kai(cha.normalized(), WEI_SAO_TUI_JU, 0.35)
		_fu_jia_jian_su()
	for mu in _zhou_wei_yu():
		if mu.si_le:
			continue
		var cha_mu: Vector2 = mu.global_position - global_position
		if cha_mu.length() > ban_jing or absf(_wei_sao_fang.angle_to(cha_mu)) > WEI_SAO_BAN_JIAO:
			continue
		mu.shou_dao_yao_ji(ZhanDou.yao_ji_shang_hai(tixing, float(mu.tixing), zui_ba), self)


# ---------- P2：召唤护卫（一次性） ----------
func _zhao_huan_hu_wei() -> void:
	# 3~5 条深渊小鱼护卫（灯笼鱼）：正常区域鱼 AI；父场景挂靠（boss 游走/败退时清散）
	_yi_zhao_huan = true
	if get_parent() == null:
		return
	var ge_shu := rng.randi_range(HU_WEI_ZUI_SHAO, HU_WEI_ZUI_DUO)
	for i in range(ge_shu):
		var hu := YU_NPC_CHANGJING.instantiate()
		hu.yu_zhong = HU_WEI_YU_ZHONG
		hu.chu_sheng_suo_ding = true  # 普通鱼出生锁 1 级：护卫是小而烦的护卫，不是第二血条
		var jiao := TAU * float(i) / float(maxi(ge_shu, 1))
		hu.global_position = global_position + Vector2.RIGHT.rotated(jiao) * HU_WEI_JU
		get_parent().add_child(hu)
		_hu_wei_zu.append(hu)


func _qing_hu_wei() -> void:
	for hu in _hu_wei_zu:
		if hu != null and is_instance_valid(hu):
			hu.queue_free()
	_hu_wei_zu.clear()


# ---------- P3 攻击附带减速 ----------
func _fu_jia_jian_su() -> void:
	if not _kuang_bao_zhong or wan_jia == null or not is_instance_valid(wan_jia):
		return
	wan_jia.mo_wu_jian_su_bei = P3_JIAN_SU_BEI
	_jian_su_sheng_yu = P3_JIAN_SU_MIAO


func _geng_xin_jian_su(delta: float) -> void:
	if _jian_su_sheng_yu <= 0.0:
		return
	_jian_su_sheng_yu = maxf(_jian_su_sheng_yu - delta, 0.0)
	if _jian_su_sheng_yu <= 0.0 and wan_jia != null and is_instance_valid(wan_jia) \
			and is_equal_approx(wan_jia.mo_wu_jian_su_bei, P3_JIAN_SU_BEI):
		wan_jia.mo_wu_jian_su_bei = 1.0


# ---------- 脱战 / 不见游走 / 消退 ----------
func _geng_xin_tui_zhan(delta: float) -> void:
	# 玩家逃出巡猎区（1.5 屏外）持续 3 秒 → 游走脱战（无奖励无冷却，下次判定再遇满血个体）
	if _you_zou_zhong or si_le:
		return
	if not _wan_huo():
		return
	var ping_kuan := 1152.0
	if is_inside_tree() and get_viewport() != null:
		ping_kuan = get_viewport().get_visible_rect().size.x
	if global_position.distance_to(wan_jia.global_position) <= ping_kuan * TUI_ZHAN_PING_BEI:
		_tui_zhan_ji_shi = 0.0
		return
	_tui_zhan_ji_shi += delta
	if _tui_zhan_ji_shi >= TUI_ZHAN_MIAO:
		you_zou()


func _geng_bu_jian_you_zou(delta: float) -> void:
	# 20 秒不见游走（乌贼口径继承）：战斗激活后玩家 1.2 屋外躲 20 秒也照样脱战
	if _you_zou_zhong or si_le:
		return
	if not _wan_huo():
		return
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
	# 游走脱战/消退：往远离玩家的方向淡出离场；无奖励、无冷却（调度器回空闲重新判定）
	if _you_zou_zhong or si_le:
		return
	_you_zou_zhong = true
	_qing_hu_wei()
	_shou_wo_liu()
	if _chong_xian != null and is_instance_valid(_chong_xian):
		_chong_xian.queue_free()
	_chong_xian = null
	if wan_jia != null and is_instance_valid(wan_jia):
		wan_jia.mo_wu_jian_su_bei = 1.0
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


func _shou_wo_liu() -> void:
	if _wo_liu_texiao != null and is_instance_valid(_wo_liu_texiao):
		_wo_liu_texiao.queue_free()
	_wo_liu_texiao = null


# ---------- boss 头顶血条 + 阶段标记（HUD：批次 47） ----------
func _jian_boss_xue_tiao() -> void:
	var tiao := BossXueTiao.new()
	tiao.mu_biao = self
	tiao.top_level = true
	tiao.z_index = 95
	_xue_tiao = tiao
	add_child(tiao)


class BossXueTiao extends Node2D:
	# 利维坦头顶血条（程序绘制）：底槽 + 血池比例填充 + 阶段字；top_level 脱离体型缩放
	const KUAN := 220.0
	const GAO := 16.0

	var mu_biao: Node2D = null

	func _process(_delta: float) -> void:
		if mu_biao == null or not is_instance_valid(mu_biao):
			return
		global_position = mu_biao.global_position + Vector2(0, -(100.0 * mu_biao.scale.y * 0.62 + 40.0))
		queue_redraw()

	func _draw() -> void:
		var bili := clampf(float(mu_biao.tixing) / maxf(float(mu_biao.tixing_chu_shi), 0.0001), 0.0, 1.0)
		var se := Color(0.85, 0.2, 0.15, 0.9)
		if bili <= 0.3:
			se = Color(1.0, 0.45, 0.1, 0.95)  # P3 狂暴橙红
		elif bili <= 0.6:
			se = Color(0.9, 0.55, 0.15, 0.9)  # P2 琥珀
		draw_rect(Rect2(-KUAN * 0.5, 0.0, KUAN, GAO), Color(0.02, 0.05, 0.1, 0.75))
		draw_rect(Rect2(-KUAN * 0.5, 0.0, KUAN * bili, GAO), se)
		draw_rect(Rect2(-KUAN * 0.5, 0.0, KUAN, GAO), Color(0.4, 0.7, 0.9, 0.6), false, 2.0)
		var duan_wen := "P1"
		if bili <= 0.3:
			duan_wen = "P3 狂暴"
		elif bili <= 0.6:
			duan_wen = "P2"
		var zi_ti := ThemeDB.fallback_font
		if zi_ti != null:
			draw_string(zi_ti, Vector2(-KUAN * 0.5, GAO + 20.0), duan_wen,
					HORIZONTAL_ALIGNMENT_LEFT, KUAN, 18, Color(1.0, 0.85, 0.6, 0.95))


# ---------- 特效内部类：全部程序绘制（批次 47 不做新贴图，美术后续批） ----------
class ChongXianTeXiao extends Node2D:
	# 冲撞预警线：从本体到锁定方向的渐亮直线 + 端点箭头，0.8 秒后回收（跟随本体移动）
	var li_wei_tan: Node2D = null
	var chang := 1400.0
	var sheng_yu := 0.8

	func _ready() -> void:
		z_index = 70

	func _process(delta: float) -> void:
		sheng_yu -= delta
		if li_wei_tan != null and is_instance_valid(li_wei_tan):
			global_position = li_wei_tan.global_position
			rotation = li_wei_tan.get("_chong_fang").angle()
		if sheng_yu <= 0.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := 1.0 - clampf(sheng_yu / 0.8, 0.0, 1.0)
		var se := Color(1.0, 0.3, 0.15, 0.3 + 0.45 * t)
		for i in range(8):
			var qi := chang * (0.12 + 0.11 * float(i))
			draw_line(Vector2(qi, -8.0), Vector2(qi + 56.0, 0.0), se, 6.0)
			draw_line(Vector2(qi, 8.0), Vector2(qi + 56.0, 0.0), se, 6.0)


class WeiSaoYuJing extends Node2D:
	# 尾扫预警圈：扇形渐亮 0.6 秒，到点回调利维坦侧结算，自身即回收（乌贼横扫同构）
	var ban_jing := 600.0
	var ban_jiao := 1.05
	var yu_jing := 0.6
	var sheng_yu := 0.6
	var mu_biao_jiao := 0.0
	var li_wei_tan: Node2D = null
	var hui_diao: Callable = Callable()

	func _ready() -> void:
		z_index = 70

	func _process(delta: float) -> void:
		sheng_yu -= delta
		if li_wei_tan != null and is_instance_valid(li_wei_tan):
			global_position = li_wei_tan.global_position
		if sheng_yu <= 0.0:
			queue_free()
			if hui_diao.is_valid():
				hui_diao.call()
			return
		queue_redraw()

	func _draw() -> void:
		var t := 1.0 - clampf(sheng_yu / maxf(yu_jing, 0.001), 0.0, 1.0)
		var se := Color(0.85, 0.5, 0.1, 0.28 + 0.3 * t)
		var dian: PackedVector2Array = [Vector2.ZERO]
		for i in range(25):
			var jiao := -ban_jiao + 2.0 * ban_jiao * float(i) / 24.0
			dian.append(Vector2.RIGHT.rotated(jiao) * ban_jing)
		draw_colored_polygon(dian, se)


class WoLiuTeXiao extends Node2D:
	# 吞噬涡流特效：三圈螺旋向内旋转的暗流（P3 常驻跟随本体；boss 离场即回收）
	var li_wei_tan: Node2D = null
	var ban_jing := 500.0

	func _ready() -> void:
		z_index = 60

	func _process(delta: float) -> void:
		if li_wei_tan == null or not is_instance_valid(li_wei_tan) or bool(li_wei_tan.get("si_le")):
			queue_free()
			return
		global_position = li_wei_tan.global_position
		rotation -= delta * 2.4
		queue_redraw()

	func _draw() -> void:
		for i in range(3):
			var bi := ban_jing * (0.5 + 0.22 * float(i))
			var se := Color(0.25, 0.1, 0.45, 0.4 - 0.08 * float(i))
			draw_arc(Vector2.ZERO, bi, 0.0, TAU * 0.82, 36, se, 7.0 - 1.6 * float(i))
