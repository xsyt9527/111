extends RefCounted
class_name MeiRiTiaoZhan
# 批次 46（2026-12-05）：每日挑战（Hungry Shark 式短局）——固定种子 + 每日词缀轮换。
# 形态：静态类（class_name，不进 Autoload）——种子/词缀是纯函数，挑战局状态是静态字段；
# 场景测试与 --script 测试都能直接调用（无 Autoload 依赖，读账本/存档走主循环防御查询）。
#
# 口径：
# · 种子 = 本地日期字符串（yyyy-MM-dd，本地时区）hash → 正整数：同日恒定、跨日必变；ri_qi_fu_gai 供测试注入日期。
# · 词缀 = 按种子确定性抽 2 条（同种子同两条、不重复）；词缀池 ≥10 条，效果全部真实接入数值路径
#   （钩子：yu_qun 密度 / yu_npc 鱼速 / zhang_ben 经验·血上限·回血·船门槛 / zhen_zhu 掉率 /
#    zhen_zhu_kuang 产量 / wu_zei_zao_yu 遭遇间隔 / yu 玩家移速·伤害）。
# · 短局 180 秒倒计时，走账本局内时钟（zou_ju_shi_jian）：活着才走表，进化时停/死亡/结算自动停；
#   归零按「时间耗尽」结局走统一结算流，结算页据标记换挑战样式并发珍珠。
# · 成绩 = 击杀×3 ＋ 吞噬×2 ＋ 本局珍珠；奖励阶梯 基础+5 / 良好+10 / 优秀+15，每日首通才发
#   （CunDang.last_ri_qi = 已领标记；当日重复挑战无奖励但可刷新最高分）。
# · 存档（CunDang）：mei_ri_zui_gao_fen 按日期字典 {"2026-12-05": 87}（口径：各日各记的当日最高分）。

const SHI_CHANG_MIAO := 180.0  # 短局时长（秒）
const CHOU_CI_ZHUI_SHU := 2    # 每日抽取词缀条数

# 成绩阶梯（分）：击杀×3 ＋ 吞噬×2 ＋ 本局珍珠
const JI_CHU_FEN := 40    # 基础
const LIANG_HAO_FEN := 90    # 良好
const YOU_XIU_FEN := 160    # 优秀
# 奖励阶梯（珍珠）：每日首通按档发一次
const JI_CHU_JIANG := 5
const LIANG_HAO_JIANG := 10
const YOU_XIU_JIANG := 15

# 词缀池（写死常量表）：id / 名称 / 描述（玩家可读）——实现钩子见各 bei_* 取值函数与各脚本接入点
const CI_ZHUI_CHI: Array[Dictionary] = [
	{"id": &"yu_qun_mi_du", "ming": "鱼群涌潮", "shuo": "鱼群密度 ×1.5，刷得更密"},
	{"id": &"quan_yu_ji_su", "ming": "湍流鱼汛", "shuo": "全体鱼游速 ×1.2，猎物更难追"},
	{"id": &"tan_lan_jin_hua", "ming": "贪婪进化", "shuo": "经验获取 ×1.5，升级更快"},
	{"id": &"zhen_zhu_ru_yu", "ming": "珍珠雨", "shuo": "珍珠掉率 ×2"},
	{"id": &"cui_ruo_zhi_qu", "ming": "脆弱之躯", "shuo": "血量上限 −30%，一口都不能挨"},
	{"id": &"chuan_ying_lai_xi", "ming": "机械提前", "shuo": "机械船全部提前 6 级降临（首艘开局即在场）"},
	{"id": &"zei_chao_pin_mi", "ming": "乌贼窥海", "shuo": "大王乌贼遭遇判定间隔减半，来得更勤"},
	{"id": &"ji_su_wei_liu", "ming": "疾速尾流", "shuo": "玩家移速 ×1.3"},
	{"id": &"kuang_mai_feng_shou", "ming": "矿脉丰收", "shuo": "珍珠矿产量 ×2"},
	{"id": &"ruan_jia_zhi_qu", "ming": "软甲之躯", "shuo": "玩家伤害 ×0.8（惩罚）"},
	{"id": &"man_shi_huan_man", "ming": "慢食缓养", "shuo": "进食回血 ×0.5（惩罚）"},
]

# ---- 挑战局静态状态（同一时刻最多一场；普通局恒为默认值 = 天然隔离）----
static var ri_qi_fu_gai := ""              # 测试注入日期（"" = 用真实本地日期）
static var zhan_zhong := false             # 本场是否挑战局
static var zui_hou_shi_tiao_zhan := false  # 刚打完的一场是不是挑战（结算页「再来一次」按它重开挑战局；
                                           # 注意 fu_wei 不清它——普通开局路径都会经 chong_zhi → fu_wei 复位）
static var ri_qi := ""                     # 本场挑战日期（qi_dong 时定格，跨午夜不漂移）
static var zhong_zi := 0                   # 本场种子
static var ci_zhui: Array[StringName] = [] # 本场生效词缀（测试可直接改写注入）
static var sheng_yu_miao := 0.0            # 倒计时剩余
static var jie_shu_yi_guan := false        # 倒计时归零已触发结算（防重复）
static var ben_ju_zhen_zhu_qi := 0         # 开局珍珠余额快照（结算算本局珍珠）


# ---------- 种子与词缀（纯函数，可注入测试） ----------

static func ri_qi_wen_ben() -> String:
	# 本地日期字符串：ri_qi_fu_gai 非空时用注入值（测试跨日场景），否则取系统本地时区日期
	if ri_qi_fu_gai != "":
		return ri_qi_fu_gai
	var shi_jian := Time.get_datetime_dict_from_system(false)  # false = 本地时区
	return "%04d-%02d-%02d" % [int(shi_jian.year), int(shi_jian.month), int(shi_jian.day)]


static func jin_ri_zhong_zi(ri_qi_zhi := "") -> int:
	# 每日种子：日期字符串哈希 → 正整数。同日恒定、跨日必变（String.hash 跨启动稳定）
	var ri := ri_qi_zhi if ri_qi_zhi != "" else ri_qi_wen_ben()
	return hash(ri) & 0x7fffffff


static func chou_ci_zhui(zhong_zi_zhi: int) -> Array[StringName]:
	# 确定性抽取：同种子恒同两条、不重复（第二个索引在挖掉第一个的环形表上取）
	var rng := RandomNumberGenerator.new()
	rng.seed = zhong_zi_zhi
	var zong := CI_ZHUI_CHI.size()
	var yi := rng.randi_range(0, zong - 1)
	var er := rng.randi_range(0, zong - 2)
	if er >= yi:
		er += 1
	return [CI_ZHUI_CHI[yi]["id"], CI_ZHUI_CHI[er]["id"]]


static func zhao_ci_zhui(id: StringName) -> Dictionary:
	for tiao in CI_ZHUI_CHI:
		if tiao["id"] == id:
			return tiao
	return {}


static func you_ci_zhui(id: StringName) -> bool:
	# 唯一判定位：普通局（zhan_zhong=false）恒 false → 各倍率取值函数恒返回默认值（隔离）
	return zhan_zhong and ci_zhui.has(id)


# ---------- 词缀效果取值（普通局恒默认值，挑战局按词缀返回真实倍率） ----------

static func mi_du_bei() -> float:  # 鱼群涌潮：yu_qun 同屏上限 ×1.5、刷新间隔 ÷1.5
	return 1.5 if you_ci_zhui(&"yu_qun_mi_du") else 1.0


static func yu_su_bei() -> float:  # 湍流鱼汛：全体 NPC 鱼游速 ×1.2（生成时一次写入）
	return 1.2 if you_ci_zhui(&"quan_yu_ji_su") else 1.0


static func jing_yan_bei() -> float:  # 贪婪进化：账本经验 ×1.5
	return 1.5 if you_ci_zhui(&"tan_lan_jin_hua") else 1.0


static func zhen_zhu_diao_bei() -> float:  # 珍珠雨：吃鱼/乌贼珍珠掉率 ×2
	return 2.0 if you_ci_zhui(&"zhen_zhu_ru_yu") else 1.0


static func xue_liang_bei() -> float:  # 脆弱之躯：血量上限 ×0.7
	return 0.7 if you_ci_zhui(&"cui_ruo_zhi_qu") else 1.0


static func chuan_ti_qian() -> bool:  # 机械提前：船门槛 −6（首艘 6→0 开局即在场）
	return you_ci_zhui(&"chuan_ying_lai_xi")


static func zei_jian_ge_bei() -> float:  # 乌贼窥海：遭遇判定间隔 ×0.5
	return 0.5 if you_ci_zhui(&"zei_chao_pin_mi") else 1.0


static func wan_jia_su_bei() -> float:  # 疾速尾流：玩家移速 ×1.3
	return 1.3 if you_ci_zhui(&"ji_su_wei_liu") else 1.0


static func kuang_chan_bei() -> float:  # 矿脉丰收：珍珠矿产量 ×2
	return 2.0 if you_ci_zhui(&"kuang_mai_feng_shou") else 1.0


static func shang_hai_bei() -> float:  # 软甲之躯：玩家伤害 ×0.8（惩罚）
	return 0.8 if you_ci_zhui(&"ruan_jia_zhi_qu") else 1.0


static func hui_xue_bei() -> float:  # 慢食缓养：进食回血 ×0.5（惩罚）
	return 0.5 if you_ci_zhui(&"man_shi_huan_man") else 1.0


# ---------- 挑战局生命周期 ----------

static func qi_dong() -> void:
	# 挑战局开局唯一入口：主菜单/结算页「再来一次」在 chong_zhi 之后再调用
	#（顺序不能反：kai_ju_xing_tai 的初始血量要吃到词缀倍率）
	ri_qi = ri_qi_wen_ben()
	zhong_zi = jin_ri_zhong_zi()
	ci_zhui = chou_ci_zhui(zhong_zi)
	zhan_zhong = true
	zui_hou_shi_tiao_zhan = true
	sheng_yu_miao = SHI_CHANG_MIAO
	jie_shu_yi_guan = false
	ben_ju_zhen_zhu_qi = _du_cun_dang_zhen_zhu()
	seed(zhong_zi)  # 全局随机源按今日种子落定：同一天刷鱼序列同源（「今日海况」）


static func fu_wei() -> void:
	# 普通局复位：挑战状态回默认（zhang_ben.chong_zhi 调用 → 任何新局开局自动隔离）；
	# zui_hou_shi_tiao_zhan 故意不清：结算页「再来一次」要靠它重开挑战局
	zhan_zhong = false
	ci_zhui = []
	sheng_yu_miao = 0.0
	jie_shu_yi_guan = false


static func geng_xin_dao_ji_shi(delta: float) -> void:
	# 倒计时唯一驱动口：账本局内时钟（zou_ju_shi_jian）调用——活着才走表，暂停/时停/结算自动停
	if not zhan_zhong or jie_shu_yi_guan:
		return
	sheng_yu_miao = maxf(0.0, sheng_yu_miao - delta)
	if sheng_yu_miao > 0.0:
		return
	jie_shu_yi_guan = true
	# 时间到 = 短局结束：按「时间耗尽」结局走统一结算流（CunDang.jie_suan_ben_ju 照常入账，
	# 结算页据 zui_hou_shi_tiao_zhan 换挑战标题并在 jie_suan_ru_kou 里算珍珠奖励）
	var zhang := _zhao_zhang_ben()
	if zhang != null:
		zhang.ding_jie_suan(zhang.JieJu.SHI_BAI)


# ---------- 成绩与奖励 ----------

static func cheng_ji_fen(ji_sha: int, tun_chi: int, zhen_zhu_shu_liang: int) -> int:
	return ji_sha * 3 + tun_chi * 2 + maxi(zhen_zhu_shu_liang, 0)


static func jiang_li_deng_ji(fen: int) -> int:
	if fen >= YOU_XIU_FEN:
		return YOU_XIU_JIANG
	if fen >= LIANG_HAO_FEN:
		return LIANG_HAO_JIANG
	if fen >= JI_CHU_FEN:
		return JI_CHU_JIANG
	return 0


static func jie_suan_ru_kou(zhang_ben: Node = null) -> Dictionary:
	# 结算页唯一消费口：挑战局在此算成绩/记最高分/发首通珍珠，并把挑战状态清掉；普通局返回空表零影响
	if not zhan_zhong:
		return {}
	var zhang := zhang_ben if zhang_ben != null else _zhao_zhang_ben()
	var ji_sha := 0
	var tun_chi := 0
	if zhang != null:
		ji_sha = int(zhang.get("ben_ju_ji_sha_shu"))
		tun_chi = int(zhang.get("ben_ju_tun_chi_shu"))
	var zhen_zhu_ben_ju := _du_cun_dang_zhen_zhu() - ben_ju_zhen_zhu_qi
	var fen := cheng_ji_fen(ji_sha, tun_chi, zhen_zhu_ben_ju)
	var ci_zhui_zi_liao: Array = []
	for id in ci_zhui:
		ci_zhui_zi_liao.append(zhao_ci_zhui(id))
	var xin_xi := {
		"ri_qi": ri_qi,
		"zhong_zi": zhong_zi,
		"ci_zhui": ci_zhui_zi_liao,
		"ji_sha": ji_sha,
		"tun_chi": tun_chi,
		"zhen_zhu_ben_ju": zhen_zhu_ben_ju,
		"fen": fen,
		"zui_gao_fen": fen,
		"xin_zui_gao": false,
		"jiang": 0,
		"shou_tong": false,
	}
	var cun := _zhao_cun_dang()
	if cun != null:
		var zui_gao_biao: Dictionary = cun.get("mei_ri_zui_gao_fen")
		var jiu_fen := int(zui_gao_biao.get(ri_qi, 0))
		if fen > jiu_fen:
			zui_gao_biao[ri_qi] = fen
			xin_xi["xin_zui_gao"] = true
		xin_xi["zui_gao_fen"] = maxi(jiu_fen, fen)
		# 首通判定：当日还没领过（last_ri_qi != 今日）且成绩达到阶梯 → 发奖并打已领标记；
		# 未达基础分不标记（今天仍可再战拿首通）；当日重复挑战一律不发（但最高分照刷）
		var jiang := jiang_li_deng_ji(fen)
		var shou_tong := jiang > 0 and String(cun.get("last_ri_qi")) != ri_qi
		xin_xi["shou_tong"] = shou_tong
		xin_xi["jiang"] = jiang if shou_tong else 0
		if shou_tong:
			cun.set("last_ri_qi", ri_qi)
			var zhen := _zhao_zhen_zhu()
			if zhen != null:
				zhen.call("jia_shu", jiang)  # 珍珠走唯一收口入账（含写盘与广播）
		cun.call("bao_cun")
	fu_wei()  # 挑战状态消费即清：结算页之后的任何入口都是普通局
	return xin_xi


# ---------- 防御查询（静态类没有节点上下文，走主循环；--script 模式无 Autoload 返回 null） ----------

static func _zhu_xun_huan() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func _zhao_zhang_ben() -> Node:
	var tree := _zhu_xun_huan()
	if tree == null:
		return null
	return tree.root.get_node_or_null("ZhangBen")


static func _zhao_cun_dang() -> Node:
	var tree := _zhu_xun_huan()
	if tree == null:
		return null
	return tree.root.get_node_or_null("CunDang")


static func _zhao_zhen_zhu() -> Node:
	var tree := _zhu_xun_huan()
	if tree == null:
		return null
	return tree.root.get_node_or_null("ZhenZhu")


static func _du_cun_dang_zhen_zhu() -> int:
	var cun := _zhao_cun_dang()
	if cun == null:
		return 0
	return int(cun.get("zhen_zhu_shu"))
