extends Node2D
class_name JiQiChuan
# 人类机器船（2026-11-29 三次独立遭遇，批次 16 加终局航母）：体型等级门槛降临
# （鱼叉船/渔网机械船/导弹战舰/航空母舰/猎杀舰——批次 30 加终极船猎杀舰），玩家咬弱点把它打沉；
# 每艘船一套招式 + 专属主题色特效（颜色/粒子/特效衔接）
# 它和鱼群不是一家：不继承 YuNpc，只实现玩家咬击要用的最小契约
# （tixing / si_le / qu_dian / shou_dao_yao_ji），让 Yu 的自动咬击原样锁定它
#
# 2026-11-03 扩展：整船视觉/判定 ×3，攻击范围 ×2。
# 2026-11-12 TASK-022：整船视觉/受击判定在 ×3 基础上再 ×0.8（倍率 3.0→2.4），攻击范围保持不变。
# 2026-11-29 三次遭遇：chuan_xing 决定招式组合/血量/主题色——
#   0 鱼叉船（探照灯+鱼叉齐射）、1 渔网机械船（船锚+渔网）、2 导弹战舰（深水炸弹+导弹）、
#   3 航母（舰载机编队+声呐爆波，批次 16 终局）
# 出招规则见 _ke_xuan_zhao() 的硬约束。

signal bei_ji_bai  # 船被打沉：Main 据此发沉船奖励/开下一艘/判结局

# 初始血量基础入口（11-23 A13）：固定 400 档案基础值，与玩家体型彻底脱钩。
# 批次18：这只是基础兜底口径（测试/工具用）——实际降临血量 = chuan_xing_xue() × cheng_zhang_bei_lv()，
# 由 _ready() 按降临时刻的世界时间定死；玩家对船的伤害仍随体型增长（另一半激励），两者互不干扰。
static func chu_shi_xue() -> float:
	return SHU_ZHI.CHUAN_XUE_GU_DING

const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # A 核心数值表
const ZUI_DA_XUE := SHU_ZHI.CHUAN_XUE_GU_DING  # 固定 400（11-23 A13 拍板）：编辑器/测试兜底，Main 也读同一个入口
const RUO_DIAN_BEI_LV := 3.0      # 弱点（玻璃舱）伤害倍率
const GEN_SUI_SU_DU := 110.0      # 横向跟随玩家的速度（px/秒）：慢到玩家能绕到侧面
const XUAN_FU_GAO_DU := 480.0     # 悬停在玩家上方多高（TASK-022 船体 ×0.8 后由 600 同步降到 480）
const GONG_JI_JIAN_GE := 1.0      # 两次攻击的间隔（秒）：高频压迫，靠规则限制连段
const CHUAN_TI_BEI_LV := 2.4      # 整船视觉倍率（TASK-022 用户反馈船太大：3.0 ×0.8 = 2.4）
const GONG_JI_FAN_WEI_BEI_LV := 2.0  # 所有攻击范围倍率（用户 2026-11-03：范围 ×2）

# —— 批次18 船整体加强（2026-12-02 用户拍板）——
const QIANG_HUA_BEI := 1.5  # 2026-12-02 批次18：船整体加强——伤害/血量 ×1.5 基底（用户拍板）
const CHENG_ZHANG_ZHOU_QI := 30.0  # 局内每 30 秒
const CHENG_ZHANG_MEI_ZHOU := 0.3  # 每 30 秒伤害/血量系数再 +0.3（用户拍板：按时间成长）
const CHANG_TAI_CE_PIAN := 300.0  # 常态跟随身位侧偏（批次 20 起唯一身位口径）
# —— 批次 22：游走纯时间驱动（用户拍板）——
# 用户实测反馈批次 20 像「我靠近他就后退」：旧换边全由出招/拉开窗口结束触发，
# 玩家一贴近船就朝远处目标走位，观感像逃跑。改为船按自己的节奏换位：
# —— 批次 77（玩家实测「机械船不要躲着玩家：打它它就跑/绕开」）——
# 出招后的拉开窗口（旧 LA_KAI_SHI_CHANG=6 秒走到旧 YOU_ZOU_JU_LI=620）整体删除：
# 玩家咬船→船出招→朝 620 外走 6 秒，观感就是「打它它就跑」。船是 boss 级单位，
# 站桩级镇定：出招后保持原巡航身位（±300 侧偏 + 480 悬浮）继续接敌。
const HUAN_WEI_ZHOU_QI_MIN := 4.0  # 常态换位周期下限（秒）：时间到自动换边，与玩家距离无关
const HUAN_WEI_ZHOU_QI_MAX := 6.0  # 常态换位周期上限（秒）

# —— 技能/被动兼容（2026-11-13 玩家反馈：主动技能与被动必须能作用于机械船）——
const JI_NENG_MEI_JI_HP := 8.0  # 鱼技能「掉 1 级体型」换算成船体 HP 的比例（约 8 HP/级，可调）
const KONG_ZHI_DAN_CI_SHANG_XIAN := 1.2  # 单次硬控最长秒数（用户要求 0.6~1.5 秒）
const KONG_ZHI_KANG_XING_SHI_CHANG := 3.0  # 吃到一次硬控后的内部抗性窗口（秒）
const KONG_ZHI_KANG_XING_XI_SHU := 0.35  # 抗性窗口内后续硬控时长折扣：防无限锁
const YUN_XUAN_SHI_CHANG := 1.2  # 电麻/毒晕满条后的失控时长（秒）
const ZHUANG_TAI_MING: Array[StringName] = [&"shi_hua", &"feng_kuang", &"kong_ju", \
		&"mei_huo", &"zhi_mang", &"shu_fu"]  # 与 YuNpc 同名的六状态白名单

# —— 深水炸弹 ——
const ZHA_DAN_BAN_JING := 240.0   # 120 × 2
const ZHA_DAN_YU_JING := 0.5      # 预警 0.5 秒
const ZHA_DAN_SHANG_HAI := 1.0
const ZHA_DAN_JING_SHA_BEI_LV := 0.8  # 对鲸鲨伤害 ×0.8（NPC 侧直伤不乘成长倍率，口径见 _jie_suan_zha_dan）
const ZHA_DAN_LENG_QUE := 5.0
# —— 船锚横扫 ——
const MAO_NEI_BAN_JING := 100.0   # 内径 50 × 2：贴脸反而打不到，留出反打位
const MAO_WAI_BAN_JING := 480.0   # 外径 240 × 2
const MAO_JIAO_DU := 150.0        # 扇形总角度（度）
const MAO_SHANG_HAI := 0.7
const MAO_SAO_SHI_CHANG := 0.35   # 伤害结算时刻 = 开始扫的时间
const MAO_TUI_KAI := 440.0        # 击退距离：220 × 2
const MAO_TUI_KAI_SHI_CHANG := 0.25
const MAO_LENG_QUE := 6.0
# —— 探照灯扫描（控制/减速，无伤害） ——
const TAN_ZHAO_CHANG := 1120.0    # 560 × 2
const TAN_ZHAO_BAN_JIAO := 18.0   # 半角 18°
const TAN_ZHAO_JIAN_SU_BEI := 0.55
const TAN_ZHAO_CAN_LIU := 0.4     # 离开光束后减速残留
const TAN_ZHAO_SHI_CHANG := 0.6   # 有效照射时长
const TAN_ZHAO_LENG_QUE := 5.0
# —— 鱼叉齐射 ——
const YU_CHA_SHU := 3
const YU_CHA_JIAN_GE := 0.1
const YU_CHA_SU_DU := 1000.0
const YU_CHA_SHE_CHENG := 1300.0  # 650 × 2
const YU_CHA_BAN_JING := 28.0     # 14 × 2
const YU_CHA_SHANG_HAI := 0.6
const YU_CHA_ZHUAN_BEI := 0.15    # 预判玩家 0.15 秒后的位置
const YU_CHA_PIAN_JIAO := 10.0    # 三发 ±10°
const YU_CHA_LENG_QUE := 4.0
const WAN_JIA_TI_XING_SHANG_HAI_BI := 0.04  # TASK-019 船招伤害附加：玩家当前体型 ×4%/招
# 批次25：目标选择扫描半径——候选 = 玩家 + 该范围内 NPC（含鲸鲨），取体型最大者
const MU_BIAO_SAO_MIAO_BAN_JING := 720.0
# 批次26：贴图本体当主角，程序增强层透明度与规模 ×0.6 轻削（用户拍板）
const CHUAN_JIA_CENG_JIAN_RUO := 0.6

# —— 渔网（渔网机械船专属）——
const WANG_BAN_JING := 220.0     # 网罩判定半径
const WANG_YU_JING := 0.7       # 预警圈时长（玩家有时间冲出去）
const WANG_YU_CE := 0.35         # 落网点预判提前量（秒）
const WANG_SHANG_HAI := 0.6
const WANG_KONG_ZHI := 2.0       # 网住后的强制失控秒数（ZhangBen.qiang_zhi_kong_zhi）
const WANG_LENG_QUE := 7.0
# —— 追踪导弹（导弹战舰专属）——
const DAO_DAN_SHU := 3            # 一次齐射枚数
const DAO_DAN_JIAN_GE := 0.3      # 逐枚发射间隔
const DAO_DAN_SU_DU := 460.0
const DAO_DAN_ZHUAN_XIANG := 2.6  # 每秒转向弧度：能追，但甩得开
const DAO_DAN_SHOU_MING := 5.0    # 飞行寿命（秒）
const DAO_DAN_BAN_JING := 26.0    # 弹体命中半径
const DAO_DAN_TIE_KUAN := 110.0   # 批次 18：弹体贴图显示宽（弹头+尾泡，命中圈 52px 直径）
const DAO_DAN_BAO_BAN_JING := 120.0  # 爆炸AoE半径
const DAO_DAN_SHANG_HAI := 1.0
const DAO_DAN_LENG_QUE := 6.0
# —— 舰载机编队俯冲（航母专属，批次 16）——
const JI_JI_SHU := 3            # 架次：三机编队依次进入
const JI_JI_JIAN_GE := 0.35     # 架次间隔
const JI_JI_YU_JING := 0.8      # 走廊预警时长：有时间横游出走廊
const JI_JI_BAN_KUAN := 70.0    # 扫射走廊半宽
const JI_JI_CHANG := 1100.0     # 走廊长度
const JI_JI_SHANG_HAI := 0.9
const JI_JI_LENG_QUE := 8.0
# —— 反潜声呐爆波（航母专属·控制，批次 16）——
const SHENG_NA_QI_BAN := 150.0  # 起波半径：贴船体起波
const SHENG_NA_SU_DU := 700.0   # 波前外扩速度
const SHENG_NA_ZUI_DA := 900.0  # 最大扩散半径
const SHENG_NA_DAI := 70.0      # 波带半宽：波前扫过才判
const SHENG_NA_JIAN_SU_BEI := 0.45  # 减速倍率
const SHENG_NA_CAN_LIU := 2.5   # 减速残留秒
const SHENG_NA_TUI := 500.0     # 径向推离
const SHENG_NA_LENG_QUE := 7.0

# —— 第五艘终极船·猎杀舰两招（批次 30）：数值口径与其余八招同款 ——
const DIAN_MAI_BAN_JING := 480.0   # 电磁脉冲半径 240 × 2：全场最超大范围压制（玩家常能游出，但贴脸必吃）
const DIAN_MAI_YU_JING := 0.8      # 预警圈时长：够玩家游出圈
const DIAN_MAI_SHANG_HAI := 0.8    # 范围伤害基础值（结算同款口径）
const DIAN_MAI_LENG_QUE := 9.0
const DIAN_MAI_DONG_JIE := 3.0     # 命中后玩家主动技能冷却 ×2 的持续秒数（批次 30 拍板的最小口径）
const DIAN_MAI_JIAN_SU := 0.5      # 冻结窗口内玩家冷却倒数倍率：半速倒数 = 冷却时间 ×2
const GUI_DAO_YU_JING := 0.8       # 轨道打击预警红线时长 0.8 秒（拍板口径）
const GUI_DAO_BAN_KUAN := 90.0     # 光柱走廊半宽（比舰载机 70 更宽：终极船压迫感）
const GUI_DAO_CHANG := 1200.0      # 走廊长度：横贯走廊（舰载机 1100 同量级）
const GUI_DAO_SHANG_HAI := 1.2     # 光柱伤害基础值：两招里最痛的一击
const GUI_DAO_SAO_SHI_CHANG := 0.6 # 光柱扫过演出时长（船锚同口径：伤害结算时刻 = 开始扫的时间）
const GUI_DAO_LENG_QUE := 10.0

# —— 五艘船档案（2026-11-29 三次遭遇 + 批次 16 终局航母 + 批次 30 第五艘猎杀舰）——
const CHUAN_XING_MING: Array[String] = ["鱼叉船", "渔网机械船", "导弹战舰", "航空母舰", "猎杀舰"]
const CHUAN_XING_XUE: Array[float] = [400.0, 550.0, 700.0, 900.0, 1000.0]  # 基础档案（批次30：第五艘 +1000；实际血量 = 档案 × cheng_zhang_bei_lv()，按降临时刻世界时间定死）
const CHUAN_XING_YAN_SE: Array[Color] = [
	Color(0.55, 0.90, 1.00),  # 鱼叉船：钢青
	Color(1.00, 0.72, 0.35),  # 渔网机械船：琥珀
	Color(1.00, 0.45, 0.40),  # 导弹战舰：猩红
	Color(0.72, 0.55, 1.00),  # 航母：电磁紫（终局 Boss 异色）
	Color(1.00, 0.824, 0.29),  # 猎杀舰：深渊金 #FFD24A（批次 30：四色之外的终极异色，金光警示「最后的猎手」）
]
# 批次 29：四船本体序列帧（dai_ji 待机 4 帧循环 6fps + chen_mo 沉没 5 帧一次性 5fps），
# 单帧 384×312 与现役 4zhen 同规格，图内自带主题涂装；按 chuan_xing 挂对应一份。
# 批次 32：第五艘挂上专属 tres（图内自带深渊金涂装，不染色），批次 30 占位随之退役
const CHUAN_TI_DONG_HUA: Array[SpriteFrames] = [
	preload("res://data/donghua/ji_qi_chuan_yu_cha.tres"),
	preload("res://data/donghua/ji_qi_chuan_yu_wang.tres"),
	preload("res://data/donghua/ji_qi_chuan_dao_dan.tres"),
	preload("res://data/donghua/ji_qi_chuan_hang_mu.tres"),
	preload("res://data/donghua/ji_qi_chuan_lie_sha_jian.tres"),  # 猎杀舰（批次 32）：专属序列帧，图内自带深渊金涂装
]

const ZHAO_ZHA_DAN := &"zha_dan"
const ZHAO_CHUAN_MAO := &"chuan_mao"
const ZHAO_TAN_ZHAO := &"tan_zhao"
const ZHAO_YU_CHA := &"yu_cha"
const ZHAO_YU_WANG := &"yu_wang"
const ZHAO_DAO_DAN := &"dao_dan"
const ZHAO_JI_ZAI_JI := &"ji_zai_ji"
const ZHAO_SHENG_NA := &"sheng_na"
const ZHAO_DIAN_MAI := &"dian_mai_chong_ji"   # 第五艘：电磁脉冲（伤害+玩家冷却压制）
const ZHAO_GUI_DAO := &"gui_dao_da_ji"        # 第五艘：轨道打击（横贯走廊激光扫射）
const ZHAO_QUAN_BU: Array[StringName] = [
	ZHAO_TAN_ZHAO, ZHAO_CHUAN_MAO, ZHAO_ZHA_DAN, ZHAO_YU_CHA, ZHAO_YU_WANG, ZHAO_DAO_DAN,
	ZHAO_JI_ZAI_JI, ZHAO_SHENG_NA, ZHAO_DIAN_MAI, ZHAO_GUI_DAO,
]
# 每艘船的招式组合（五艘递进：招式不重叠，主题色区分）
const CHUAN_XING_ZHAO: Array = [
	[ZHAO_TAN_ZHAO, ZHAO_YU_CHA],
	[ZHAO_CHUAN_MAO, ZHAO_YU_WANG],
	[ZHAO_ZHA_DAN, ZHAO_DAO_DAN],
	[ZHAO_JI_ZAI_JI, ZHAO_SHENG_NA],  # 航母：扫射走廊压场 + 声呐波逼位
	[ZHAO_DIAN_MAI, ZHAO_GUI_DAO],    # 猎杀舰（批次 30 终极船）：EMP 全场压制 + 轨道激光斩杀
]
const SHANG_HAI_ZHAO: Array[StringName] = [
	ZHAO_ZHA_DAN, ZHAO_CHUAN_MAO, ZHAO_YU_CHA, ZHAO_YU_WANG, ZHAO_DAO_DAN, ZHAO_JI_ZAI_JI,
	ZHAO_DIAN_MAI, ZHAO_GUI_DAO,
]
const KONG_ZHI_ZHAO: Array[StringName] = [ZHAO_TAN_ZHAO, ZHAO_YU_WANG, ZHAO_SHENG_NA]
const ZHAO_LENG_QUE := {
	ZHAO_ZHA_DAN: ZHA_DAN_LENG_QUE,
	ZHAO_CHUAN_MAO: MAO_LENG_QUE,
	ZHAO_TAN_ZHAO: TAN_ZHAO_LENG_QUE,
	ZHAO_YU_CHA: YU_CHA_LENG_QUE,
	ZHAO_YU_WANG: WANG_LENG_QUE,
	ZHAO_DAO_DAN: DAO_DAN_LENG_QUE,
	ZHAO_JI_ZAI_JI: JI_JI_LENG_QUE,
	ZHAO_SHENG_NA: SHENG_NA_LENG_QUE,
	ZHAO_DIAN_MAI: DIAN_MAI_LENG_QUE,
	ZHAO_GUI_DAO: GUI_DAO_LENG_QUE,
}

var zui_da_xue := ZUI_DA_XUE  # 上限也做成变量：Main 的血条直接读，不必知道常量
var xue := ZUI_DA_XUE
var chuan_xing := 0  # 船型 0 鱼叉船 / 1 渔网机械船 / 2 导弹战舰 / 3 航母：Main 生成时注入，默认鱼叉船
var tixing := 99.0  # 鸭子类型契约：体型 99 → 玩家永远吞不掉，只能一口口咬
var si_le := false  # 鸭子类型契约：死亡后玩家不再锁定
var wan_jia: Yu = null  # 玩家引用：由 Main 生成时注入（不靠组名，测试也好塞假人）
var jing_sha: YuNpc = null  # 鲸鲨引用：开局 8~10 秒优先打它；Main 注入

var _chuan_ti: AnimatedSprite2D
var _shan_guang_tween: Tween  # 受击闪白补间：连续受击先杀旧的，避免多个 Tween 同时抢根节点 modulate
var _gong_ji_dingshi: Timer
var _gong_ji_lun := 0  # 攻击轮次：只用于测试与日志，出招由权重选择
var _zheng_zai_chu_zhao := false  # 防重叠：上一招还在前摇/结算时，本轮定时器直接跳过

var _leng_que: Dictionary = {}  # 招式冷却：StringName -> 剩余秒
var _zui_jin: Array[StringName] = []  # 最近 4 拍出的招：硬规则用
var _mao_ming_zhong := false  # 船锚命中：下一拍炸弹权重 0
var _cha_ming_zhong := false  # 鱼叉命中：下一拍船锚权重 0
var _gang_shou_ji := false  # 连续受击：下一拍强制控制招
var _shou_ji_ji_shi := 0.0  # 受击连击窗口剩余
var _shou_ji_lian_xu := 0  # 窗口内受击次数
# 批次25：旧「开局 9 秒优先鲸鲨」窗口已删——目标选择改按体型最大（_mu_biao）
var _you_zou_fang := 1.0  # 游走方向（±1）：批次 22 起只由换位时钟翻转（纯时间驱动，与玩家距离无关）
var _huan_wei_sheng_yu := 0.0  # 常态换位剩余秒（批次 22）：时间到自动换边并重摇周期

# —— 技能/被动兼容状态（2026-11-13）——
# 船可以吃控/状态，但用独立时钟与抗性，绝不照搬 YuNpc 的无限锁语义
var shi_boss := true  # 终局首领：模块据此对百分比/直伤减半；船体仍不可被整吞
var shi_hua_shou_shang_bei := 1.0  # 石化期间受击倍率：_fang_shi_hua 成功后由玩家技能覆写
var dian_ma := 0.0  # 电麻条 0~100：满条触发短失控
var du_yun := 0.0  # 毒晕条 0~100：满条触发短失控
var _yun_xuan_sheng_yu := 0.0  # 电麻/毒晕失控剩余秒
var _ding_zhu_sheng_yu := 0.0  # 定身剩余秒（只拉长反应，不追命）
var _kong_zhi_kang_xing_sheng_yu := 0.0  # 内部抗性剩余秒：窗口内后续硬控按折扣缩时
var _zhuang_tai_sheng_yu: Dictionary = {}  # 六状态：StringName -> 剩余秒
var _mei_huo_dian := Vector2.ZERO  # 魅惑记录点（与 YuNpc 同名，模块可能读取）
var _qiang_suan_sheng_yu := 0.0  # 酸蚀总剩余秒（只对船体掉少量 HP）
var _qiang_suan_mei_miao := 0.0  # 酸蚀每秒掉几级体型
var _qiang_suan_ji_shi := 0.0  # 酸蚀结算累计秒
var _qiang_suan_bei_yao := false  # 酸蚀期间被咬是否 ×2（与 YuNpc 语义一致）
var _gao_liang_sheng_yu := 0.0  # 被声呐/共生海葵等标记的剩余秒
var _deng_ji_sheng_yu := 0.0  # 头顶等级牌剩余秒
var _deng_ji_biao: Label = null  # 头顶等级牌（弱点洞察/声呐选最大体型时给玩家反馈）

# 深水炸弹
var _zha_dan_dian := Vector2.ZERO
var _zha_dan_jin_xing := false
var _zha_dan_sheng_yu := 0.0
var _zha_dan_bao_sheng_yu := 0.0  # 爆炸余辉绘制时间
# 船锚
var _mao_fang := Vector2.DOWN
var _mao_jin_xing := false
var _mao_sheng_yu := 0.0
# 探照灯
var _tan_zhao_fang := Vector2.DOWN
var _tan_zhao_jin_xing := false
var _tan_zhao_sheng_yu := 0.0
# 鱼叉
var _yu_chas: Array[Dictionary] = []
# 渔网
var _wang_dian := Vector2.ZERO
var _wang_jin_xing := false
var _wang_sheng_yu := 0.0
var _wang_can_liu := 0.0  # 收网后网衣残留绘制时间
# 导弹
var _dao_dans: Array[Dictionary] = []
var _dao_dan_ci := 0  # 本轮已发射枚数（协程失效用）
# 舰载机（航母）
var _ji_ji_fang := Vector2.RIGHT
var _ji_ji_qi_dian := Vector2.ZERO
var _ji_ji_jin_xing := false
var _ji_ji_sheng_yu := 0.0  # 走廊预警剩余（供走廊渐亮绘制）
var _ji_ji_ci := 0  # 本轮已起飞架次基座（协程失效用）
# 声呐爆波（航母）
var _sheng_na_jin_xing := false
var _sheng_na_ban_jing := 0.0
var _sheng_na_ming_zhong := false
# 电磁脉冲 / 轨道打击（第五艘·猎杀舰专属，批次 30）
var _dian_mai_dian := Vector2.ZERO
var _dian_mai_jin_xing := false
var _dian_mai_sheng_yu := 0.0    # 预警圈剩余秒（渐亮绘制）
var _dian_mai_bao_sheng_yu := 0.0  # 闪爆余辉绘制秒
var _dian_mai_ci := 0            # 协程失效计数（沉没/新招覆盖时作废旧等待）
var _gui_dao_fang := Vector2.RIGHT
var _gui_dao_qi_dian := Vector2.ZERO
var _gui_dao_jin_xing := false
var _gui_dao_sheng_yu := 0.0     # 预警红线剩余秒
var _gui_dao_sao_sheng_yu := 0.0 # 光柱扫过剩余秒（纯演出）
var _gui_dao_ci := 0             # 协程失效计数


static func chuan_xing_xue(xing: int) -> float:
	# 每艘船的基础血量档案（2026-11-29 三次遭遇 + 批次 16 航母）：与玩家体型脱钩，递进压迫
	# 批次18：这里只给基础值，实际开局血量在 _ready() 按档案 × cheng_zhang_bei_lv() 定死
	return CHUAN_XING_XUE[clampi(xing, 0, CHUAN_XING_XUE.size() - 1)]


static func cheng_zhang_bei_lv() -> float:
	# 批次18 成长倍率口径：开局即 ×QIANG_HUA_BEI（1.5），之后局内每满 CHENG_ZHANG_ZHOU_QI（30 秒）
	# 再 +CHENG_ZHANG_MEI_ZHOU（0.3）——按 ZhangBen.ju_nei_shi_jian 实时计算。
	# 血量在降临时刻取一次值定死（_ready）；伤害结算则实时读（_shang_hai_bei）。
	return QIANG_HUA_BEI + CHENG_ZHANG_MEI_ZHOU * floor(ZhangBen.ju_nei_shi_jian / CHENG_ZHANG_ZHOU_QI)


const WU_JIN_CENG_CHENG_ZHANG := 0.25  # 批次 38：无尽每层敌人成长 +25%（血量/伤害 ×(1+0.25×层号)）
var wu_jin_ceng := 0  # 批次 38：无尽层号（Main 生成无尽船时注入；>0 = 无尽船改走层倍率，0 = 普通船走世界时间）


static func wu_jin_cheng_zhang_bei_lv(ceng: int) -> float:
	# 批次 38 无尽成长公式：血量/伤害 ×(1+0.25×层号)，层号 1 起。
	# 取代世界时间成长——层号是无尽期唯一的难度轴（第一层就是 ×1.25 起步）
	return 1.0 + WU_JIN_CENG_CHENG_ZHANG * float(maxi(ceng, 0))


func _cheng_zhang_bei() -> float:
	# 本船生效的成长倍率：无尽船按层号算（WuJinChao 注入 wu_jin_ceng），普通船按世界时间算（批次 18 口径）
	if wu_jin_ceng > 0:
		return wu_jin_cheng_zhang_bei_lv(wu_jin_ceng)
	return cheng_zhang_bei_lv()


func _shang_hai_bei() -> float:
	# 批次18：对玩家的伤害结算倍率 = 实时成长倍率（伤害随局内时间成长，血量已在降临时刻定死）
	# 批次 38：无尽船改按层号（与血量同一把尺子：×(1+0.25×层号)）
	return _cheng_zhang_bei()


func chuan_ming() -> String:
	return CHUAN_XING_MING[clampi(chuan_xing, 0, CHUAN_XING_MING.size() - 1)]


func ti_se() -> Color:
	# 船型主题色：预警圈/特效染色/船体光环统一读它，四艘船一眼可辨
	return CHUAN_XING_YAN_SE[clampi(chuan_xing, 0, CHUAN_XING_YAN_SE.size() - 1)]


func _chao_zu() -> Array[StringName]:
	# 本艘船的招式组合：候选池只从自己的两招里挑
	var zu: Array[StringName] = []
	for id in CHUAN_XING_ZHAO[clampi(chuan_xing, 0, CHUAN_XING_ZHAO.size() - 1)]:
		zu.append(id)
	return zu


func _ready() -> void:
	_chuan_ti = $ChuanTi
	# 批次 29：按船型挂本体序列帧（单帧 384×312 与判定原样兼容），待机循环播放
	_chuan_ti.sprite_frames = CHUAN_TI_DONG_HUA[clampi(chuan_xing, 0, CHUAN_TI_DONG_HUA.size() - 1)]
	_chuan_ti.play(&"dai_ji")
	# 批次 32：第五艘挂上专属序列帧（图内自带深渊金涂装），批次 30 的航母帧 + 染色占位分支随之摘除
	# ——血量 = 船型档案 × 成长倍率（普通船按世界时间：开局即 ×1.5，之后每 30 秒再涨 0.3；
	# 批次 38 无尽船按层号 ×(1+0.25×层号)，_cheng_zhang_bei 二选一）——
	zui_da_xue = chuan_xing_xue(chuan_xing) * _cheng_zhang_bei()
	xue = zui_da_xue
	# 批次 29：本体序列帧图内已带主题涂装，不再染船体（批次 18 招式贴图同款先例，避免二次染色发闷）；
	# 预警圈/光环/招式特效仍用 ti_se()；受击白闪走根节点 modulate，不受此处豁免影响
	_gong_ji_dingshi = $GongJiDingshi
	_gong_ji_dingshi.timeout.connect(_on_gong_ji_timeout)
	_gong_ji_dingshi.start(GONG_JI_JIAN_GE)  # 降临后 1 秒首次出招
	_huan_wei_sheng_yu = randf_range(HUAN_WEI_ZHOU_QI_MIN, HUAN_WEI_ZHOU_QI_MAX)  # 批次 22：换位时钟开局摇一次
	_ying_yong_fang_da()
	# 批次25：旧「鲸鲨窗口只给带炸弹/鱼叉的船」开窗逻辑删除——目标选择改按体型最大（_mu_biao）
	# 技能/被动兼容：单独成组，绝不加入 "yu_npc"（避免 NPC 吞噬/刷怪/同类逻辑把船当鱼）
	add_to_group(&"ji_qi_chuan")


func _ying_yong_fang_da() -> void:
	# 船体贴图 + 两个受击圆统一按 CHUAN_TI_BEI_LV 缩放（TASK-022 为 ×2.4，视觉与判定一致）；
	# 攻击范围常量不在这里改（GONG_JI_FAN_WEI_BEI_LV 等保持原值）。
	_chuan_ti.scale = Vector2.ONE * CHUAN_TI_BEI_LV
	var ruo_dian: CollisionShape2D = $SheDingQu/CollisionShape2D
	var chuan_ti_qu: CollisionShape2D = $ChuanTiQu/CollisionShape2D
	ruo_dian.position = Vector2(0, -20.0 * CHUAN_TI_BEI_LV)
	chuan_ti_qu.position = Vector2(0, 60.0 * CHUAN_TI_BEI_LV)
	if ruo_dian.shape is CircleShape2D:
		ruo_dian.shape.radius = 60.0 * CHUAN_TI_BEI_LV  # 弱点玻璃舱：基准 60 × 整船倍率
	if chuan_ti_qu.shape is CircleShape2D:
		chuan_ti_qu.shape.radius = 150.0 * CHUAN_TI_BEI_LV  # 船体：基准 150 × 整船倍率


func chuan_ti_ban_jing() -> float:
	# 船体碰撞圆半径（世界像素）：基准 150 × 整船视觉倍率
	# （批次 77 起决战相机 zoom 不再读船体尺寸——只由玩家体型决定；本函数留给碰撞/技能计算）
	return 150.0 * CHUAN_TI_BEI_LV


func _process(delta: float) -> void:
	# 批次34 隐藏技（时之洄游）：全场时停——船/冷却/爆炸/弹道一并冻结；进化时停同口径
	if ZhangBen.jin_hua_dong_jie:
		return
	# 先走所有时钟：即使玩家暂时无效，冷却/爆炸/弹道也该收尾
	_geng_xin_leng_que(delta)
	_geng_xin_zha_dan(delta)
	_geng_xin_chuan_mao(delta)
	_geng_xin_tan_zhao(delta)
	_geng_xin_yu_chas(delta)
	_geng_xin_yu_wang(delta)
	_geng_xin_dao_dans(delta)
	_geng_xin_ji_zai_ji(delta)
	_geng_xin_sheng_na(delta)
	_geng_xin_dian_mai(delta)   # 批次 30：第五艘两招时钟
	_geng_xin_gui_dao(delta)
	_geng_xin_zhuang_tai(delta)  # 技能状态/酸蚀 DoT：死亡后也收尾，但不重复扣血
	if _wang_can_liu > 0.0:
		_wang_can_liu = maxf(0.0, _wang_can_liu - delta)
		queue_redraw()
	if si_le or wan_jia == null or not is_instance_valid(wan_jia):
		return
	if _shou_ji_ji_shi > 0.0:
		_shou_ji_ji_shi = maxf(0.0, _shou_ji_ji_shi - delta)
		if _shou_ji_ji_shi <= 0.0:
			_shou_ji_lian_xu = 0
	# 硬控期间不跟随：玩家能靠定身/失控拉开距离；减速（探照灯）仍由玩家侧处理
	if zai_kong_zhi():
		return
	# 批次 22：游走纯时间驱动（用户拍板：删掉「我靠近船就后退」的观感）——
	# 常态：目标 x = 玩家 x ± 常态侧偏身位（CHANG_TAI_CE_PIAN），高度吊住不变（480）；
	# 换边只由换位时钟触发（每 4~6 秒时间到自动换边，与玩家距离无关），没有任何
	# 「玩家进入某半径 → 后退/拉开」的位移分支。
	# 批次 77（玩家实测「机械船不要躲着玩家」）：出招后的拉开窗口已删——旧口径
	# （LA_KAI_SHI_CHANG=6 秒走到 YOU_ZOU_JU_LI=620）在每次出招后朝 620 外走位，
	# 玩家视角就是「打它它就跑」。现在出招前后移动口径完全一致：只按巡航身位
	# 走位 + 换位时钟换边，玩家怎么贴近、咬多少口，船都不主动拉大距离。
	# 保持在玩家可及范围：300 侧偏 + 480 悬浮远小于探照灯 1120 / 鱼叉射程 1300，
	# 巡航期间照样能出招压制。
	_huan_wei_sheng_yu -= delta
	if _huan_wei_sheng_yu <= 0.0:
		_you_zou_fang = -_you_zou_fang
		_huan_wei_sheng_yu = randf_range(HUAN_WEI_ZHOU_QI_MIN, HUAN_WEI_ZHOU_QI_MAX)
	position.x = move_toward(position.x,
			wan_jia.position.x + _you_zou_fang * CHANG_TAI_CE_PIAN, GEN_SUI_SU_DU * delta)
	position.y = clampf(wan_jia.position.y - XUAN_FU_GAO_DU, 90.0, 2150.0)


func _geng_xin_leng_que(delta: float) -> void:
	for id in _leng_que.keys():
		_leng_que[id] = maxf(0.0, float(_leng_que[id]) - delta)


func qu_dian(bu: String) -> Vector2:
	# 鸭子类型契约：部位坐标——玻璃舱在上方（弱点），船体在下方（普通伤害）
	match bu:
		"zhi_ming":
			return global_position + Vector2(0, -20.0 * CHUAN_TI_BEI_LV)
		_:
			return global_position + Vector2(0, 70.0 * CHUAN_TI_BEI_LV)


# —— 技能/被动兼容 API（2026-11-13）——
# 设计口径：
# 1) 鱼技能的「掉几级体型」不能直接当船 HP：统一走 shou_dao_ji_neng，按 JI_NENG_MEI_JI_HP 换算。
# 2) 百分比直伤（水刀/裂缝等）走 shou_dao_ji_neng_bai_fen，按 max(xue) 计算并保留首领减半。
# 3) 技能对船只走普通船体伤害：不叠玻璃舱 ×3，也不重复套护甲（护甲留在玩家主动咬击通道）。
# 4) 控制类方法都做单次上限 + 内部抗性，避免多个技能把船无限锁死。

func mian_chao_fang() -> float:
	# 鸭子契约：水平朝向（贴图默认朝右，-1=朝左）；背刺直觉按它判背后
	var mu := _mu_biao()
	if mu != null and is_instance_valid(mu) and mu.global_position.x < global_position.x:
		return -1.0
	return 1.0


func ji_neng_dui_bi_ti_xing() -> float:
	# 鸭子契约：需要「对方体型」的鱼技能公式（剧毒突刺/冲撞）以玩家体型为参照。
	# 船真实 tixing=99 只用于「吞不下」，不能拿来算 3% 咬伤，否则单次伤害会爆表。
	if wan_jia != null and is_instance_valid(wan_jia):
		return maxf(1.0, wan_jia.tixing)
	return 9.0


func shou_dao_ji_neng(liang: float, lai_yuan = null) -> void:
	# 主动/被动技能的统一等级伤害入口：liang=「掉几级体型」，1 级 ≈ JI_NENG_MEI_JI_HP HP
	if si_le or liang <= 0.0:
		return
	_kou_xue_ji_neng(liang * JI_NENG_MEI_JI_HP, lai_yuan)


func shou_dao_ji_neng_bai_fen(bai_fen: float, lai_yuan = null) -> void:
	# 百分比直伤入口：按当前最大血量换算；船是首领，固定减半，绝不使用 tixing*百分比
	if si_le or bai_fen <= 0.0:
		return
	_kou_xue_ji_neng(maxf(zui_da_xue, 1.0) * bai_fen / 100.0 * 0.5, lai_yuan)


func shou_dao_ji_neng_hp(shang_hai: float, lai_yuan = null) -> void:
	# 已换算成船体 HP 的入口：咬击联动（撕裂齿/腐肉诱饵）按实际 HP 再折算少量伤害
	if si_le or shang_hai <= 0.0:
		return
	_kou_xue_ji_neng(shang_hai, lai_yuan)


func _kou_xue_ji_neng(shang_hai: float, _lai_yuan) -> void:
	# 技能伤害不触发「1.5 秒 3 次」连击保护：否则多个 DoT 会逼船一直出控制招
	if si_le or shang_hai <= 0.0:
		return
	xue = maxf(0.0, xue - shang_hai)
	_shan_guang()
	if xue <= 0.0:
		_chen_mo()


func shou_zhi_jie_shang(liang: float, lai_yuan = null) -> void:
	# 兼容 YuNpc 的「无视防御直伤」：调用方给的是「级」，这里换 HP；不经过护甲/反甲/记仇
	if si_le or liang <= 0.0:
		return
	_kou_xue_ji_neng(liang * JI_NENG_MEI_JI_HP, lai_yuan)


func jia_dian_ma(liang: float, _wan_jia_shi_jia := false) -> void:
	# 兼容 YuNpc：电麻条 0~100；满条进入短失控（不是永久麻痹）
	# 第二参与 YuNpc.jia_dian_ma 签名对齐（批次42 玩家施加控制走双参 call）；机械船不吃「冰渊之握」时长加成，忽略
	if si_le or not is_inside_tree() or liang <= 0.0 or _yun_xuan_sheng_yu > 0.0:
		return
	dian_ma = minf(100.0, dian_ma + liang)
	if dian_ma >= 100.0:
		# 满条被控制：头顶电麻状态图标（替代旧光环爆闪）；不显形也不影响判定
		_bo_kong_zhi_tu_biao(&"dian_ma")
		_chu_fa_yun_xuan()


func jia_du_yun(liang: float, _wan_jia_shi_jia := false) -> void:
	# 兼容 YuNpc：毒晕条 0~100；满条进入短失控
	# 第二参与 YuNpc.jia_du_yun 签名对齐（批次73 矩阵盘点：批次42 玩家施加控制走双参 call
	# ——毒系技能/被动打机械船时旧 1 参签名脚本报错中断链路）；机械船不吃时长加成，忽略
	if si_le or not is_inside_tree() or liang <= 0.0 or _yun_xuan_sheng_yu > 0.0:
		return
	du_yun = minf(100.0, du_yun + liang)
	if du_yun >= 100.0:
		# 满条被控制：头顶毒晕状态图标
		_bo_kong_zhi_tu_biao(&"du_yun")
		_chu_fa_yun_xuan()


func _chu_fa_yun_xuan() -> void:
	# 电麻/毒晕统一失控：清零两条、单次限时、并写入内部抗性
	var shi := _suan_kong_zhi_shi_chang(YUN_XUAN_SHI_CHANG)
	_yun_xuan_sheng_yu = maxf(_yun_xuan_sheng_yu, shi)
	dian_ma = 0.0
	du_yun = 0.0
	_kong_zhi_kang_xing_sheng_yu = KONG_ZHI_KANG_XING_SHI_CHANG


func _suan_kong_zhi_shi_chang(shi_chang: float) -> float:
	# 硬控单次上限 + 抗性窗口折扣：防止电麻流/定身流无限锁船
	var shi := minf(shi_chang, KONG_ZHI_DAN_CI_SHANG_XIAN)
	if _kong_zhi_kang_xing_sheng_yu > 0.0:
		shi *= KONG_ZHI_KANG_XING_XI_SHU
	return maxf(0.0, shi)


func _bo_kong_zhi_tu_biao(ming: StringName) -> void:
	# 被控制（电麻/毒晕）状态图标：船头顶一枚，寿命=失控时长；替代旧的光环爆闪
	var zi := ZhuangTaiTuBiao.new()
	zi.texture = load("res://assets/sucai/zhuang_tai/%s.png" % String(ming))
	zi.mu_biao = self
	zi.gao_pian = chuan_ti_ban_jing() * 0.62 + 40.0
	zi.sheng_yu = YUN_XUAN_SHI_CHANG
	get_parent().add_child(zi)


func ding_zhu(shi_chang: float) -> void:
	# 兼容 YuNpc 的定身：只拉长出招反应，不阻止玩家拉开距离；同样受单次上限/抗性约束
	if si_le or not is_inside_tree() or shi_chang <= 0.0:
		return
	var shi := _suan_kong_zhi_shi_chang(shi_chang)
	if shi <= 0.0:
		return
	_ding_zhu_sheng_yu = maxf(_ding_zhu_sheng_yu, shi)
	_kong_zhi_kang_xing_sheng_yu = KONG_ZHI_KANG_XING_SHI_CHANG


func jia_zhuang_tai(ming: StringName, shi_chang: float, mu_dian := Vector2.ZERO) -> bool:
	# 兼容 YuNpc 的六状态白名单；船不免疫状态，但每个状态都限时，并共享硬控抗性
	if si_le or not is_inside_tree() or shi_chang <= 0.0 or not ZHUANG_TAI_MING.has(ming):
		return false
	var shi := _suan_kong_zhi_shi_chang(shi_chang)
	if shi <= 0.0:
		return false
	_zhuang_tai_sheng_yu[ming] = maxf(float(_zhuang_tai_sheng_yu.get(ming, 0.0)), shi)
	# v2 状态光环：和 YuNpc 同一套六色头顶标记（石化/魅惑/恐惧/疯狂等）；船无 ti_chang 按默认尺度
	TeXiaoKu.gua_zhuang_tai(ming, self, 1.2, {"chi_xu": shi})
	if ming == &"mei_huo":
		_mei_huo_dian = mu_dian  # 鬼火引路要记录魅惑点（与 YuNpc 契约一致）
	_kong_zhi_kang_xing_sheng_yu = KONG_ZHI_KANG_XING_SHI_CHANG
	return true


func you_zhuang_tai(ming: StringName) -> bool:
	return float(_zhuang_tai_sheng_yu.get(ming, 0.0)) > 0.0


func zhuang_tai_sheng_yu(ming: StringName) -> float:
	if ming == &"ding_zhu":
		return _ding_zhu_sheng_yu
	return float(_zhuang_tai_sheng_yu.get(ming, 0.0))


func zai_kong_zhi() -> bool:
	# 硬控口径：失控/定身/石化/疯狂/恐惧/麻痹视觉；魅惑/致盲只停攻击，不拦跟随
	return _yun_xuan_sheng_yu > 0.0 or _ding_zhu_sheng_yu > 0.0 \
		or you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"feng_kuang") \
		or you_zhuang_tai(&"kong_ju") or you_zhuang_tai(&"shu_fu")


func jia_qiang_suan(shi_chang: float, mei_miao: float, bei_yao := true) -> bool:
	# 兼容 YuNpc：酸蚀不掉「级」，按每秒折算船体 HP；总时长仍受调用方控制
	if si_le or not is_inside_tree() or shi_chang <= 0.0 or mei_miao <= 0.0:
		return false
	_qiang_suan_sheng_yu = maxf(_qiang_suan_sheng_yu, shi_chang)
	_qiang_suan_mei_miao = maxf(_qiang_suan_mei_miao, mei_miao)
	_qiang_suan_bei_yao = bool(_qiang_suan_bei_yao) or bei_yao
	return true


func diao_rou(shu: int, mei_kuai_ti_xing := 0.3, _fu_rou_sheng_yu := 0.0, _xi_yin_ban_jing := 0.0) -> void:
	# 兼容 YuNpc 掉肉：船不掉肉块，把「块数 × 每块等级」折算成少量 HP，保证被动有实际输出
	if si_le or shu <= 0 or mei_kuai_ti_xing <= 0.0:
		return
	shou_dao_ji_neng(float(shu) * mei_kuai_ti_xing, null)


func tui_kai(fang: Vector2, ju_li: float) -> void:
	# 兼容 YuNpc 击退：机械船太大，只吃「极轻位移」（每次最多 3px，约等于漩涡 10px/秒），
	# 不会被单次技能推飞/推出战场；方向由调用方给，零向量忽略。
	if si_le or ju_li <= 0.0 or fang.length_squared() < 0.0001:
		return
	position += fang.normalized() * minf(ju_li * 0.1, 3.0)


func bei_chi(_ji_yu_jiang_li := true, _chi_zhe = null) -> void:
	# 兼容 YuNpc 吞噬：船体不可整吞；留空实现让模块鸭子调用不报错
	pass


func shi_fang_gao_liang(shi_chang: float) -> void:
	# 兼容 YuNpc 标记：本体画一圈黄环，告诉玩家技能已选中船
	if si_le or shi_chang <= 0.0:
		return
	_gao_liang_sheng_yu = maxf(_gao_liang_sheng_yu, shi_chang)
	queue_redraw()


func xian_shi_deng_ji(shi_chang: float) -> void:
	# 兼容 YuNpc：头顶显示 Lv.99，配合弱点洞察/声呐的「选最大体型」反馈
	if si_le or shi_chang <= 0.0:
		return
	_deng_ji_sheng_yu = maxf(_deng_ji_sheng_yu, shi_chang)
	if _deng_ji_biao == null or not is_instance_valid(_deng_ji_biao):
		_deng_ji_biao = Label.new()
		_deng_ji_biao.position = Vector2(-26.0, -180.0)
		_deng_ji_biao.z_index = 5
		add_child(_deng_ji_biao)
	_deng_ji_biao.text = "Lv.%d" % int(round(tixing))
	_deng_ji_biao.visible = true


func _geng_xin_zhuang_tai(delta: float) -> void:
	# 所有技能状态与 DoT 的独立时钟：抗性先减，再减各控制/标记
	_kong_zhi_kang_xing_sheng_yu = maxf(0.0, _kong_zhi_kang_xing_sheng_yu - delta)
	_yun_xuan_sheng_yu = maxf(0.0, _yun_xuan_sheng_yu - delta)
	_ding_zhu_sheng_yu = maxf(0.0, _ding_zhu_sheng_yu - delta)
	var guo_qi: Array = []
	for ming in _zhuang_tai_sheng_yu.keys():
		var sheng := float(_zhuang_tai_sheng_yu[ming]) - delta
		if sheng <= 0.0:
			guo_qi.append(ming)
		else:
			_zhuang_tai_sheng_yu[ming] = sheng
	for ming in guo_qi:
		_zhuang_tai_sheng_yu.erase(ming)
		TeXiaoKu.xia_zhuang_tai(ming, self)  # 状态到期：同名光环同步释放
	# 电麻/毒晕条缓慢回落：不让一次没打满的积累永久挂账
	if _yun_xuan_sheng_yu <= 0.0:
		dian_ma = maxf(0.0, dian_ma - 15.0 * delta)
		du_yun = maxf(0.0, du_yun - 15.0 * delta)
	if _qiang_suan_sheng_yu > 0.0 and not si_le:
		_qiang_suan_sheng_yu = maxf(0.0, _qiang_suan_sheng_yu - delta)
		_qiang_suan_ji_shi += delta
		while _qiang_suan_ji_shi >= 1.0 and not si_le:
			_qiang_suan_ji_shi -= 1.0
			_kou_xue_ji_neng(_qiang_suan_mei_miao * JI_NENG_MEI_JI_HP, null)
		if _qiang_suan_sheng_yu <= 0.0:
			_qiang_suan_mei_miao = 0.0
			_qiang_suan_ji_shi = 0.0
			_qiang_suan_bei_yao = false
	if _gao_liang_sheng_yu > 0.0:
		_gao_liang_sheng_yu = maxf(0.0, _gao_liang_sheng_yu - delta)
		queue_redraw()
	if _deng_ji_sheng_yu > 0.0:
		_deng_ji_sheng_yu = maxf(0.0, _deng_ji_sheng_yu - delta)
		if _deng_ji_sheng_yu <= 0.0 and _deng_ji_biao != null and is_instance_valid(_deng_ji_biao):
			_deng_ji_biao.visible = false


func shou_dao_yao_ji(shang_hai: float, _lai_yuan = null, bu := "shen") -> void:
	# 鸭子类型契约：玩家咬一口。咬玻璃舱 ×3，咬船体 ×1
	if si_le:
		return
	var xi_shu := RUO_DIAN_BEI_LV if bu == "zhi_ming" else 1.0
	# A13：非致命区（船体）护甲减伤 30%；玻璃舱是弱点，不吃护甲
	if bu != "zhi_ming":
		shang_hai *= 1.0 - SHU_ZHI.CHUAN_HU_JIA_JIAN_SHANG
	# 技能/被动兼容：石化期间只对玩家来源加伤；酸蚀期间被咬 ×2（与 YuNpc 语义一致）
	if you_zhuang_tai(&"shi_hua") and _lai_yuan is Node and (_lai_yuan as Node).is_in_group(&"player"):
		shang_hai *= shi_hua_shou_shang_bei
	if _qiang_suan_sheng_yu > 0.0 and _qiang_suan_bei_yao:
		shang_hai *= 2.0
	xue = maxf(0.0, xue - shang_hai * xi_shu)
	_shan_guang()
	# 批次25：旧「玩家咬船转仇清鲸鲨窗口」逻辑删除（9 秒窗口已删，目标按体型最大选择）
	# 连续受击保护：1.5 秒内被打 3 次 → 下一拍出控制招（探照灯）
	if _shou_ji_ji_shi <= 0.0:
		_shou_ji_lian_xu = 0
	_shou_ji_lian_xu += 1
	_shou_ji_ji_shi = 1.5
	if _shou_ji_lian_xu >= 3:
		_gang_shou_ji = true
		_shou_ji_lian_xu = 0
	if xue <= 0.0:
		_chen_mo()


func _shan_guang() -> void:
	# 受击反馈：过曝白闪光——modulate 分量 >1，彩色贴图被乘法推向白色，玩家能确认“咬中了”
	# 染根节点（_chuan_ti 在子树里跟着一起闪），玩家任何时刻咬中都有反馈。
	# 死亡淡出仍写 _chuan_ti.modulate:a，与根节点的白闪互不抢属性。
	if _shan_guang_tween != null and _shan_guang_tween.is_valid():
		_shan_guang_tween.kill()
	modulate = Color(2.8, 2.8, 2.8, 1.0)  # 过曝白起手：2.8 倍亮度
	_shan_guang_tween = create_tween()
	_shan_guang_tween.tween_property(self, "modulate", Color.WHITE, 0.13)  # 0.13 秒回到本色


func _chen_mo() -> void:
	# 打沉：关碰撞、停攻击、广播胜利，再沉下去淡出
	si_le = true
	_gong_ji_dingshi.stop()
	# v2 沉没：淡蓝魂焰从船体升起（固定尺寸，船体本身很大；不随玩家体型）
	TeXiaoKu.bo_ming(&"fb_si_wang", get_parent(), global_position, 220.0)
	$SheDingQu.collision_layer = 0
	$ChuanTiQu.collision_layer = 0
	_dao_dan_ci += 1  # 让未完成的导弹齐射协程失效
	_zha_dan_jin_xing = false
	_mao_jin_xing = false
	_tan_zhao_jin_xing = false
	_wang_jin_xing = false
	_ji_ji_ci += 1  # 让未完成的舰载机编队协程失效
	_ji_ji_jin_xing = false
	_sheng_na_jin_xing = false
	_dian_mai_ci += 1  # 批次 30：让未完成的电磁脉冲协程失效
	_dian_mai_jin_xing = false
	_gui_dao_ci += 1  # 批次 30：让未完成的轨道打击协程失效
	_gui_dao_jin_xing = false
	_yu_chas.clear()
	for dan in _dao_dans:
		_hui_shou_dan_tie(dan)
	_dao_dans.clear()
	_zheng_zai_chu_zhao = false
	# 技能兼容状态收尾：死亡后不再吃控/DoT，等级牌也隐藏
	_zhuang_tai_sheng_yu.clear()
	TeXiaoKu.qing_zhuang_tai(self)  # 沉没：所有头顶状态光环一起收掉
	_yun_xuan_sheng_yu = 0.0
	_ding_zhu_sheng_yu = 0.0
	_qiang_suan_sheng_yu = 0.0
	_gao_liang_sheng_yu = 0.0
	_deng_ji_sheng_yu = 0.0
	if _deng_ji_biao != null and is_instance_valid(_deng_ji_biao):
		_deng_ji_biao.visible = false
	queue_redraw()
	bei_ji_bai.emit()
	# 批次 29：沉没叙事（进水→右倾→没入）已画进 chen_mo 五帧，一次性播完；
	# 保留 2 秒下沉位移 + 末段淡出对齐现役沉没节奏；倾斜/淡出的旧 tween 项删除（帧自表达）。
	# 结局时序零改动：bei_ji_bai 仍在上方同步广播，queue_free 仍 2 秒后执行。
	_chuan_ti.play(&"chen_mo")
	var bu_jian := create_tween()
	bu_jian.set_parallel(true)
	bu_jian.tween_property(self, "position:y", position.y + 260.0, 2.0)
	bu_jian.tween_property(_chuan_ti, "modulate:a", 0.0, 2.0)
	bu_jian.chain().tween_callback(queue_free)


# —— 出招调度 ——

func _on_gong_ji_timeout() -> void:
	if si_le:
		return
	if _zheng_zai_chu_zhao:
		_gong_ji_dingshi.start(GONG_JI_JIAN_GE)
		return
	# 失控保护：整拍跳过，等玩家能动了再出招（设计允许“跳过”）
	if ZhangBen.zai_kong_zhi():
		_gong_ji_dingshi.start(GONG_JI_JIAN_GE)
		return
	# 技能控制/致盲/魅惑：本拍不出招；状态都由限时/抗性收尾，不会无限锁
	if zai_kong_zhi() or you_zhuang_tai(&"zhi_mang") or you_zhuang_tai(&"mei_huo"):
		_gong_ji_dingshi.start(GONG_JI_JIAN_GE)
		return
	var zhao := _ke_xuan_zhao()
	if zhao == &"":
		_gong_ji_dingshi.start(GONG_JI_JIAN_GE)
		return
	_ji_lu_chu_zhao(zhao)
	match zhao:
		ZHAO_ZHA_DAN:
			_kai_shi_shen_zha_dan()
		ZHAO_CHUAN_MAO:
			_kai_shi_chuan_mao()
		ZHAO_TAN_ZHAO:
			_kai_shi_tan_zhao()
		ZHAO_YU_CHA:
			_kai_shi_yu_cha()
		ZHAO_YU_WANG:
			_kai_shi_yu_wang()
		ZHAO_DAO_DAN:
			_kai_shi_dao_dan()
		ZHAO_JI_ZAI_JI:
			_kai_shi_ji_zai_ji()
		ZHAO_SHENG_NA:
			_kai_shi_sheng_na()
		ZHAO_DIAN_MAI:
			_kai_shi_dian_mai()   # 批次 30：第五艘两招接入调度
		ZHAO_GUI_DAO:
			_kai_shi_gui_dao()
	_gong_ji_lun += 1
	_gong_ji_dingshi.start(GONG_JI_JIAN_GE)


func _ji_lu_chu_zhao(zhao: StringName) -> void:
	# 记录 + 清一次性标记：标记只影响紧接的下一拍
	_zui_jin.append(zhao)
	while _zui_jin.size() > 4:
		_zui_jin.pop_front()
	_leng_que[zhao] = float(ZHAO_LENG_QUE.get(zhao, 0.0))
	# 批次 77：出招后不再拉开（旧批次18/20 的 6 秒走位到 620 像打完就跑，玩家实测
	# 「机械船不要躲着玩家」）——出招前后移动口径一致，保持巡航身位继续接敌。
	_mao_ming_zhong = false
	_cha_ming_zhong = false
	_gang_shou_ji = false


func _ke_xuan_zhao() -> StringName:
	# 硬规则（策划案实装）：
	# 1) 冷却中的不出；2) 不连续同招；3) 最近 4 拍同招最多 2 次；
	# 4) 不连续 3 拍伤害招；5) 连续受击 → 下一拍只出控制招（探照灯）；
	# 6) 船锚命中后下一拍不出炸弹；鱼叉命中后下一拍不出船锚。
	# 2026-11-05：取消阶段解锁，开局四招全部可选。
	#
	# 硬规则之间会互相锁死：例如「受击保护只许探照灯」撞上「探照灯刚出过」，
	# 或者鲸鲨窗口只剩两招伤害、又被「不连续 3 拍伤害」卡住。一旦没有任何候选，
	# 标记就永远清不掉（_gang_shou_ji 只在真出招时清），船会彻底停手。
	# 所以下面逐级放宽，只在原规则会空转时才发生；正常情况仍走第一档。
	var biao := _hou_xuan()
	if biao.is_empty() and _gang_shou_ji:
		# 受击保护只许控制招：探照灯若被“连发/次数”卡住，先只给探照灯放开这两条
		biao = _hou_xuan(false, true, true)
	if biao.is_empty():
		biao = _hou_xuan(true, false, false)  # 一次性标记（受击/命中后续）让位
	if biao.is_empty():
		biao = _hou_xuan(true, true, false)  # 次数限制也让位
	if biao.is_empty():
		# 批次25：目标锁鲸鲨时候选全是伤害招（炸弹/鱼叉），撞上「不连续 3 拍伤害」会整拍空转；
		# 没有旧窗口兜底了，最后放宽连续伤害规则——宁可破软规则，不能停手干站
		biao = _hou_xuan(true, true, false, true)
	if biao.is_empty():
		return &""
	var zong := 0.0
	for id in biao:
		zong += _quan_zhong(id, xue / maxf(zui_da_xue, 1.0))
	var gun := randf() * zong
	for id in biao:
		gun -= _quan_zhong(id, xue / maxf(zui_da_xue, 1.0))
		if gun <= 0.0:
			return id
	return biao[-1]


func _hou_xuan(fang_yi_ci := false, fang_ci_shu := false, zhi_kong_zhi := false,
		fang_lian_xu := false) -> Array[StringName]:
	# 按硬规则挑候选。开关只给「锁死时放宽」用，正常调用一律 false：
	#   fang_yi_ci  = 一次性标记（受击保护/命中后续）让位
	#   fang_ci_shu = 放宽“不连续同招 + 最近 4 拍最多 2 次”
	#   zhi_kong_zhi = 只收控制招（受击保护放宽时的专用路径）
	#   fang_lian_xu = 放宽「不连续 3 拍伤害」（批次25：锁鲸鲨时候选全是伤害招的兜底）
	var biao: Array[StringName] = []
	var mu := _mu_biao()
	var da_jing_sha := mu != null and mu == jing_sha
	for id in _chao_zu():  # 四次遭遇：候选只从本艘船自己的招式组合里挑
		if zhi_kong_zhi and not KONG_ZHI_ZHAO.has(id):
			continue
		if float(_leng_que.get(id, 0.0)) > 0.0:
			continue
		if da_jing_sha and id != ZHAO_ZHA_DAN and id != ZHAO_YU_CHA:
			continue
		if not fang_yi_ci:
			if _gang_shou_ji and not KONG_ZHI_ZHAO.has(id):
				continue
			if _mao_ming_zhong and id == ZHAO_ZHA_DAN:
				continue
			if _cha_ming_zhong and id == ZHAO_CHUAN_MAO:
				continue
		if not fang_ci_shu:
			if _zui_jin.size() > 0 and _zui_jin[-1] == id:
				continue
			var ci := 0
			for guo_qu in _zui_jin:
				if guo_qu == id:
					ci += 1
			if ci >= 2:
				continue
		if not fang_lian_xu and _lian_xu_shang_hai(id):
			continue
		biao.append(id)
	return biao


func _lian_xu_shang_hai(id: StringName) -> bool:
	# 不连续 3 拍伤害招：最近两拍都是伤害 → 这一拍不许再伤害
	if not SHANG_HAI_ZHAO.has(id):
		return false
	var shang_hai_ci := 0
	var kan := mini(2, _zui_jin.size())
	for i in range(kan):
		if SHANG_HAI_ZHAO.has(_zui_jin[_zui_jin.size() - 1 - i]):
			shang_hai_ci += 1
	return shang_hai_ci >= 2


func _quan_zhong(id: StringName, bi_lv: float) -> float:
	# 阶段权重：血越少伤害招越重；对鲸鲨则炸弹/鱼叉优先
	if _mu_biao() == jing_sha:
		return 3.0 if (id == ZHAO_ZHA_DAN or id == ZHAO_YU_CHA) else 1.0
	if bi_lv <= 0.15:
		return 2.5 if SHANG_HAI_ZHAO.has(id) else 1.0
	return 1.0


func _mu_biao() -> Node2D:
	# 批次25：目标选择 = 候选里体型最大者（用户拍板：船打最大的那条）
	# 候选 = 玩家 + 扫描半径内的 NPC（鲸鲨 Boss 也在 yu_npc 组里，体型通常最大 →
	# 开局自然先打鲸鲨，旧「降临后 9 秒优先鲸鲨」开窗逻辑整删）
	var shu := get_tree()
	if shu == null:
		return wan_jia
	var zui_da: Node2D = wan_jia
	var zui_da_ti := -1.0
	if wan_jia != null and is_instance_valid(wan_jia):
		zui_da_ti = wan_jia.tixing
	for npc in shu.get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")):
			continue
		if global_position.distance_to(npc.global_position) > MU_BIAO_SAO_MIAO_BAN_JING:
			continue
		var ti := float(npc.get("tixing"))
		if ti > zui_da_ti:
			zui_da_ti = ti
			zui_da = npc
	return zui_da


func _jing_sha_huo() -> bool:
	return jing_sha != null and is_instance_valid(jing_sha) and not jing_sha.si_le


# —— 出招演出（批次 14：旧像素整船帧动画退役，全走 v2 程序特效）——

func _bo_zhao_te_xiao() -> void:
	# 出招起手爆发：船体主题色爆环 + 上方弹口火花双叠——玩家看到船「炸出」一圈
	# 主题色就知道招式出手了。旧 ZhaoTi 帧动画（抡锚/投弹等 4 帧）整删，
	# 招式本体表现由各招自带的 v2 特效链承担（锚影/光锥/箭影/连锁纹/爆炸双叠）。
	_ran_te_jie(&"fb_bao_lie", global_position, CHUAN_TI_BEI_LV * 160.0)
	_ran_te_jie(&"fb_fan_shang",
			global_position + Vector2(0, -60.0 * CHUAN_TI_BEI_LV), 220.0)


func _zhan_yong(shi_chang: float) -> void:
	# 出招占用窗口（沿用旧 _bo_zhao 的时长语义）：窗口结束才允许下一拍出招，
	# 防止前摇/弹道还没收尾就叠下一招。船沉没时协程随节点一起失效。
	await get_tree().create_timer(shi_chang).timeout
	if is_instance_valid(self):
		_zheng_zai_chu_zhao = false


# —— 深水炸弹 ——

func _kai_shi_shen_zha_dan() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	_zha_dan_dian = mu.global_position
	_zha_dan_jin_xing = true
	_zha_dan_sheng_yu = ZHA_DAN_YU_JING
	_zha_dan_bao_sheng_yu = 0.0
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(1.0)
	queue_redraw()


func _geng_xin_zha_dan(delta: float) -> void:
	if _zha_dan_bao_sheng_yu > 0.0:
		_zha_dan_bao_sheng_yu = maxf(0.0, _zha_dan_bao_sheng_yu - delta)
		queue_redraw()
	if not _zha_dan_jin_xing:
		return
	_zha_dan_sheng_yu -= delta
	queue_redraw()
	if _zha_dan_sheng_yu <= 0.0:
		_jie_suan_zha_dan()


func _jie_suan_zha_dan() -> void:
	# 爆炸：对范围内玩家与 NPC 结算；鲸鲨吃 0.8 倍，其余 1.0
	_zha_dan_jin_xing = false
	_zha_dan_bao_sheng_yu = 0.35
	queue_redraw()
	# v2 深水炸弹爆炸：直径 = 爆炸判定圈（240×2），位置锁落点、不随玩家体型
	# 特效衔接：主爆 → 二层主题色冲击环（fb_bao_lie），一层套一层
	_ran_te_jie(&"chuan_zha_dan", _zha_dan_dian, ZHA_DAN_BAN_JING * 2.0)
	_ran_te_jie(&"fb_bao_lie", _zha_dan_dian, ZHA_DAN_BAN_JING * 1.7)
	if wan_jia != null and wan_jia.global_position.distance_to(_zha_dan_dian) <= ZHA_DAN_BAN_JING:
		# G 玩家侧：磁场护壁 → 深水炸弹偏转失效；金属斥力 → 船伤 -30%
		if not wan_jia.zhuan_shu_pi_bi_dan_dao(_zha_dan_dian):
			# 磁场只罩半径内：炸弹落点在圈外照样炸（不再全屏免弹道）
			var shang := (ZHA_DAN_SHANG_HAI \
					+ wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, self)
	for npc in get_tree().get_nodes_in_group("yu_npc"):
		if npc == self or not is_instance_valid(npc) or bool(npc.get("si_le")):
			continue
		if npc.global_position.distance_to(_zha_dan_dian) > ZHA_DAN_BAN_JING:
			continue
		# 批次18：对鲸鲨的直伤维持原样（NPC 侧不吃成长倍率）；×1.5/时间成长只作用于对玩家的六处结算
		# 批次25（需求6）：非首领 NPC 改走「对玩家同款公式」——体型项用该 NPC 当前 tixing
		if bool(npc.get("shi_boss")):
			npc.shou_dao_yao_ji(ZHA_DAN_SHANG_HAI * ZHA_DAN_JING_SHA_BEI_LV, self)
		else:
			npc.shou_dao_yao_ji((ZHA_DAN_SHANG_HAI \
					+ npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) * _shang_hai_bei(), self)


# —— 船锚横扫 ——

func _kai_shi_chuan_mao() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	var cha: Vector2 = mu.global_position - global_position
	_mao_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.DOWN
	_mao_jin_xing = true
	_mao_sheng_yu = MAO_SAO_SHI_CHANG
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(0.9)
	queue_redraw()


func _geng_xin_chuan_mao(delta: float) -> void:
	if not _mao_jin_xing:
		return
	_mao_sheng_yu -= delta
	if _mao_sheng_yu <= 0.0:
		_jie_suan_chuan_mao()


func _jie_suan_chuan_mao() -> void:
	# 扇形判定：内径内/外径外都不吃；命中后击退，并给下一拍炸弹上规则
	_mao_jin_xing = false
	queue_redraw()
	# v2 船锚横扫：铁灰锚影落在扇形中段，宽度按外径（判定最远处）；朝向随挥扫方向
	var mao_wei := global_position + _mao_fang * (MAO_NEI_BAN_JING + MAO_WAI_BAN_JING) * 0.5
	var mao_fx := _ran_te_jie(&"chuan_chuan_mao", mao_wei, MAO_WAI_BAN_JING * 2.0)
	if mao_fx != null:
		mao_fx.rotation = _mao_fang.angle()
	if wan_jia == null or si_le:
		return
	var cha: Vector2 = wan_jia.global_position - global_position
	var ju_li := cha.length()
	if ju_li < MAO_NEI_BAN_JING or ju_li > MAO_WAI_BAN_JING:
		return
	if absf(rad_to_deg(wrapf(cha.angle() - _mao_fang.angle(), -PI, PI))) > MAO_JIAO_DU * 0.5:
		return
	var shang := (MAO_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
			* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
	wan_jia.shou_dao_yao_ji(shang, self)
	# 命中衔接：玩家位置补一枚主题色受击特效
	_ran_te_jie(&"fb_shou_ji", wan_jia.global_position, 160.0)
	wan_jia.tui_kai(cha, MAO_TUI_KAI, MAO_TUI_KAI_SHI_CHANG)
	_mao_ming_zhong = true
	# 批次25（需求6）：船锚横扫命中判定加入 NPC 组——扇形内的 NPC（非首领）同样受击，
	# 伤害走「对玩家同款公式」，体型项用该 NPC 当前 tixing（鲸鲨不在此口径内，走既有通道）
	for npc in get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		var cha_n: Vector2 = npc.global_position - global_position
		var ju_li_n := cha_n.length()
		if ju_li_n < MAO_NEI_BAN_JING or ju_li_n > MAO_WAI_BAN_JING:
			continue
		if absf(rad_to_deg(wrapf(cha_n.angle() - _mao_fang.angle(), -PI, PI))) > MAO_JIAO_DU * 0.5:
			continue
		npc.shou_dao_yao_ji((MAO_SHANG_HAI + npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
				* _shang_hai_bei(), self)


# —— 探照灯扫描 ——

func _kai_shi_tan_zhao() -> void:
	# 无伤害，只减速：指向玩家此刻的位置，扫 0.6 秒 + 0.4 秒残留
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	var cha: Vector2 = mu.global_position - global_position
	_tan_zhao_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.DOWN
	_tan_zhao_jin_xing = true
	_tan_zhao_sheng_yu = TAN_ZHAO_SHI_CHANG
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(0.9)
	queue_redraw()
	# 批次 18 探照灯贴图：锥尖朝左、pivot 左中、横向直排 → 旋转 = 扫描角本身（不再 +90°）；
	# 光锥是循环贴图，按扫描时长（含残留）定时淡出；30% 轻染保留图内钢青高光
	var tan_fx := TeXiaoKu.bo_ming(&"chuan_tan_zhao", get_parent(), global_position,
			TAN_ZHAO_CHANG * 0.8, {"chi_xu": TAN_ZHAO_SHI_CHANG + TAN_ZHAO_CAN_LIU,
			&"mian_cd": true})
	if tan_fx != null:
		tan_fx.rotation = _tan_zhao_fang.angle()
		tan_fx.modulate = Color.WHITE.lerp(ti_se(), 0.3)


func _geng_xin_tan_zhao(delta: float) -> void:
	if not _tan_zhao_jin_xing:
		return
	_tan_zhao_sheng_yu = maxf(0.0, _tan_zhao_sheng_yu - delta)
	if wan_jia != null and _zai_tan_zhao_nei(wan_jia.global_position):
		wan_jia.jia_wai_bu_jian_su(TAN_ZHAO_JIAN_SU_BEI, TAN_ZHAO_CAN_LIU)
	queue_redraw()
	if _tan_zhao_sheng_yu <= 0.0:
		_tan_zhao_jin_xing = false
		queue_redraw()


func _zai_tan_zhao_nei(dian: Vector2) -> bool:
	var cha := dian - global_position
	if cha.length() > TAN_ZHAO_CHANG:
		return false
	return absf(rad_to_deg(wrapf(cha.angle() - _tan_zhao_fang.angle(), -PI, PI))) <= TAN_ZHAO_BAN_JIAO


# —— 鱼叉齐射 ——

func _kai_shi_yu_cha() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(0.7)
	for i in range(YU_CHA_SHU):
		if si_le:
			return
		if i > 0:
			await get_tree().create_timer(YU_CHA_JIAN_GE).timeout
			if si_le:
				return
		_fa_yi_fa(mu)


func _fa_yi_fa(mu: Node2D) -> void:
	# 预判：朝目标当前位置 + 0.15 秒速度；三发按 -10°/0°/+10° 散开
	var mu_dian := mu.global_position
	if mu is Yu:
		var you: Yu = mu
		mu_dian += Vector2.RIGHT.rotated(you.dang_qian_jiao) * you.dang_qian_su_du * YU_CHA_ZHUAN_BEI
	var ji_xian := (mu_dian - global_position).angle()
	# v2 鱼叉齐射：每轮一支钢灰箭影从船体射出，朝向预判角；尺寸固定（弹道本体）
	# 特效衔接：主题色染箭影 + 弹口补一枚同色小火花
	var cha_fx := _ran_te_jie(&"chuan_yu_cha",
			global_position + Vector2.RIGHT.rotated(ji_xian) * 120.0, 220.0)
	if cha_fx != null:
		cha_fx.rotation = ji_xian
	_ran_te_jie(&"fb_fan_shang", global_position + Vector2.RIGHT.rotated(ji_xian) * 130.0, 80.0)
	for pian in [-YU_CHA_PIAN_JIAO, 0.0, YU_CHA_PIAN_JIAO]:
		_yu_chas.append({
			"pos": global_position,
			"fang": Vector2.RIGHT.rotated(ji_xian + deg_to_rad(pian)),
			"fei": 0.0,
		})
	queue_redraw()


func _geng_xin_yu_chas(delta: float) -> void:
	if _yu_chas.is_empty():
		return
	# G：磁场护壁期间，落进磁场圈的鱼叉偏转失效（逐发判位置：圈外照飞，不是全局清空）
	var huo_zhe: Array[Dictionary] = []
	for cha in _yu_chas:
		var pos: Vector2 = cha["pos"] + (cha["fang"] as Vector2) * YU_CHA_SU_DU * delta
		cha["pos"] = pos
		cha["fei"] = float(cha["fei"]) + YU_CHA_SU_DU * delta
		if float(cha["fei"]) > YU_CHA_SHE_CHENG:
			continue
		if wan_jia != null and is_instance_valid(wan_jia) and wan_jia.zhuan_shu_pi_bi_dan_dao(pos):
			_cha_ming_zhong = true
			continue
		if wan_jia != null and is_instance_valid(wan_jia) \
				and pos.distance_to(wan_jia.global_position) <= YU_CHA_BAN_JING:
			var shang := (YU_CHA_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, self)
			_cha_ming_zhong = true
			continue
		if _jing_sha_huo() and pos.distance_to(jing_sha.global_position) <= YU_CHA_BAN_JING * 2.0:
			jing_sha.shou_dao_yao_ji(YU_CHA_SHANG_HAI, self)
			_cha_ming_zhong = true
			continue
		# 批次25（需求6）：鱼叉命中判定加入 NPC 组（非首领）——体型项用该 NPC 当前 tixing，
		# 伤害走「对玩家同款公式」；命中同样标记「下一拍不出船锚」，叉身当靶消耗
		var zha_zhong_npc := false
		for npc in get_tree().get_nodes_in_group("yu_npc"):
			if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
				continue
			if pos.distance_to(npc.global_position) <= YU_CHA_BAN_JING:
				npc.shou_dao_yao_ji((YU_CHA_SHANG_HAI \
						+ npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) * _shang_hai_bei(), self)
				_cha_ming_zhong = true
				zha_zhong_npc = true
				break
		if zha_zhong_npc:
			continue
		huo_zhe.append(cha)
	_yu_chas = huo_zhe
	queue_redraw()


# —— 主题色特效（2026-11-29 三次遭遇：颜色/粒子/特效衔接）——

func _ran_te_jie(key: StringName, wei: Vector2, kuan: float, can_shu: Dictionary = {}) -> Node2D:
	# 主题色染色特效：程序特效节点吃 modulate，乘法调色与帧动画不打架
	# 特效衔接的「第二层」都走它——主特效之后叠一层同色粒子/连锁纹
	# 船招特效是低频招式反馈（冷却 4~7 秒），统一免全局 CD：别让玩家侧的高频
	# CD 表把 0.3 秒间隔的导弹三连爆/连招衔接第二层拦成缺帧（批次 14）。
	var cs := can_shu.duplicate()
	cs[&"mian_cd"] = true
	var jie: Node2D = TeXiaoKu.bo_ming(key, get_parent(), wei, kuan, cs)
	if jie != null and not TeXiaoKu.CHUAN_KU.has(key):
		# 主题色染色只作用于程序绘制层（fb_* 错峰增强层等）；
		# 批次 18 起八招 chuan_* 本体是 v2 贴图，图内已按四船主题色绘制
		#（钢青/琥珀/猩红/电磁紫），再乘船色会把白色高光一起染没 → 贴图本体层豁免染色
		jie.modulate = ti_se()
		# 批次 26：增强层轻削——八招 v2 贴图当主角，fb_* 程序叠加层降为衬托：
		# 透明度与规模各乘 0.6（乘在染色 / bo_ming 的 kuan_px 归一缩放之上，不覆盖原语义）；
		# chuan_* 贴图本体（CHUAN_KU 豁免分支）与玩家技能、NPC 鱼特效不走本函数，一律不动
		jie.modulate.a *= CHUAN_JIA_CENG_JIAN_RUO
		jie.scale *= CHUAN_JIA_CENG_JIAN_RUO
	return jie


func _bo_qian_yao() -> void:
	# 出招前摇：船体沿主题色过曝脉冲 0.22 秒——特效接特效的「起手」，
	# 玩家看到船变色就知道下一招来了（三艘船颜色各不相同）
	if _shan_guang_tween != null and _shan_guang_tween.is_valid():
		_shan_guang_tween.kill()
	var se := ti_se()
	modulate = Color(1.0 + se.r * 1.8, 1.0 + se.g * 1.8, 1.0 + se.b * 1.8, 1.0)
	_shan_guang_tween = create_tween()
	_shan_guang_tween.tween_property(self, "modulate", Color.WHITE, 0.22)


# —— 渔网（渔网机械船专属）——

func _kai_shi_yu_wang() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	var dian := mu.global_position
	if mu is Yu:
		# 预判落网：按目标当前速度外推 WANG_YU_CE 秒
		var you: Yu = mu
		dian += Vector2.RIGHT.rotated(you.dang_qian_jiao) * you.dang_qian_su_du * WANG_YU_CE
	_wang_dian = dian
	_wang_jin_xing = true
	_wang_sheng_yu = WANG_YU_JING
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	# 批次 18 渔网贴图本体：落网→收网一次性（8 帧 @12fps ≈ 0.67s ≈ 预警 0.7s，动画收紧
	# 正好压在收网结算上），直径 = 网罩判定圈；_draw 的预警圈保留（判定可读层），
	# 收网结算的 fb_lian_suo 连锁脉冲保留为错峰增强层
	_ran_te_jie(&"chuan_yu_wang", dian, WANG_BAN_JING * 2.0)
	_zhan_yong(0.9)
	queue_redraw()


func _geng_xin_yu_wang(delta: float) -> void:
	if not _wang_jin_xing:
		return
	_wang_sheng_yu -= delta
	queue_redraw()
	if _wang_sheng_yu <= 0.0:
		_jie_suan_yu_wang()


func _jie_suan_yu_wang() -> void:
	# 收网：圈内玩家被罩住 → 伤害 + 强制失控 WANG_KONG_ZHI 秒；圈外无事
	# 磁场护壁契约：网心落进磁场圈同样偏转失效（与深水炸弹同口径）
	_wang_jin_xing = false
	_wang_can_liu = 0.55
	queue_redraw()
	# 特效衔接：网心连锁脉冲（主判定圈 → 二级连锁纹）
	_ran_te_jie(&"fb_lian_suo", _wang_dian, WANG_BAN_JING * 1.6)
	if wan_jia != null and is_instance_valid(wan_jia) \
			and wan_jia.global_position.distance_to(_wang_dian) <= WANG_BAN_JING:
		if not wan_jia.zhuan_shu_pi_bi_dan_dao(_wang_dian):
			var shang := (WANG_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, self)
			ZhangBen.qiang_zhi_kong_zhi(WANG_KONG_ZHI)
			# 命中反馈：玩家位置补一枚主题色受击特效（衔接第 3 层）
			_ran_te_jie(&"fb_shou_ji", wan_jia.global_position, 160.0)
	# 批次25（需求6）：渔网罩杀并入 NPC 组——圈内 NPC（非首领）按玩家同款公式吃伤害；
	# 「罩杀捕获」最小实现：造成伤害即可（同化吞口由 NPC 自身受击链走，网不真吞）
	for npc in get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		if npc.global_position.distance_to(_wang_dian) <= WANG_BAN_JING:
			npc.shou_dao_yao_ji((WANG_SHANG_HAI + npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei(), self)


# —— 追踪导弹（导弹战舰专属）——

func _kai_shi_dao_dan() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(1.0)
	_dao_dan_ci += 1
	var ci := _dao_dan_ci
	for i in range(DAO_DAN_SHU):
		if si_le or ci != _dao_dan_ci:
			return
		if i > 0:
			await get_tree().create_timer(DAO_DAN_JIAN_GE).timeout
			if si_le or ci != _dao_dan_ci:
				return
		_fa_yi_mei_dao_dan()


func _fa_yi_mei_dao_dan() -> void:
	# 从船腹朝目标方向发射一枚（批次25：目标 = 体型最大者）；转向受限的追踪在 _geng_xin_dao_dans 里逐帧算
	var mu := _mu_biao()
	var qi_dian := global_position + Vector2(0, 60.0)
	var fang := Vector2.RIGHT
	if mu != null and is_instance_valid(mu):
		fang = (mu.global_position - qi_dian).normalized()
	var dan := {
		"pos": qi_dian,
		"fang": fang,
		"sheng": DAO_DAN_SHOU_MING,
	}
	# 批次 18 弹体贴图本体：推进循环（chi_xu=0 → 播放层不自动自毁），弹头朝右、
	# 旋转跟弹道角；贴图在 _geng_xin_dao_dans 里逐帧随弹道同步，
	# 命中/偏转/寿命到/沉没时经 _hui_shou_dan_tie 手动回收
	var dan_tie := TeXiaoKu.bo_ming(&"chuan_dao_dan", get_parent(), qi_dian,
			DAO_DAN_TIE_KUAN, {&"mian_cd": true})
	if dan_tie != null:
		dan_tie.rotation = fang.angle()
		dan["tie"] = dan_tie
	_dao_dans.append(dan)
	# 发射衔接：弹口一枚主题色小火花
	_ran_te_jie(&"fb_fan_shang", qi_dian, 90.0)
	queue_redraw()


func _geng_xin_dao_dans(delta: float) -> void:
	if _dao_dans.is_empty():
		return
	var huo_zhe: Array[Dictionary] = []
	for dan in _dao_dans:
		var pos: Vector2 = dan["pos"]
		var fang: Vector2 = dan["fang"]
		dan["sheng"] = float(dan["sheng"]) - delta
		if float(dan["sheng"]) <= 0.0:
			_hui_shou_dan_tie(dan)
			continue
		# 追踪：朝目标有限转向（批次25：目标 = 体型最大者，通常仍是玩家；每秒 DAO_DAN_ZHUAN_XIANG 弧度，甩得开）
		var zhui := _mu_biao()
		if zhui != null and is_instance_valid(zhui):
			var xiang := (zhui.global_position - pos).angle()
			var cha := wrapf(xiang - fang.angle(), -PI, PI)
			fang = fang.rotated(clampf(cha, -DAO_DAN_ZHUAN_XIANG * delta,
					DAO_DAN_ZHUAN_XIANG * delta))
		pos += fang * DAO_DAN_SU_DU * delta
		dan["pos"] = pos
		dan["fang"] = fang
		# 批次 18：弹体贴图逐帧随弹道（位置+朝向），贴图本体替代原程序绘制弹体
		var tie_v: Variant = dan.get("tie")
		if tie_v is Node2D and is_instance_valid(tie_v):
			(tie_v as Node2D).global_position = pos
			(tie_v as Node2D).rotation = fang.angle()
		# G 磁场护壁：飞进磁场圈的导弹当场偏转失效（主题色小火花收尾）
		if wan_jia != null and is_instance_valid(wan_jia) and wan_jia.zhuan_shu_pi_bi_dan_dao(pos):
			_hui_shou_dan_tie(dan)
			_ran_te_jie(&"fb_fan_shang", pos, 70.0)
			continue
		# 命中玩家：爆炸 AoE 结算
		if wan_jia != null and is_instance_valid(wan_jia) \
				and pos.distance_to(wan_jia.global_position) <= DAO_DAN_BAN_JING:
			_hui_shou_dan_tie(dan)
			_bao_zha_dao_dan(pos)
			continue
		# 鲸鲨兜底：撞到鲸鲨也炸（伤害照旧走 jing_sha 契约）
		if _jing_sha_huo() and pos.distance_to(jing_sha.global_position) <= DAO_DAN_BAN_JING * 2.0:
			_hui_shou_dan_tie(dan)
			jing_sha.shou_dao_yao_ji(DAO_DAN_SHANG_HAI, self)
			_bao_zha_dao_dan(pos, false)
			continue
		# 批次25（需求6）：导弹命中判定加入 NPC 组（非首领）——弹点直接炸，
		# 体型项用该 NPC 当前 tixing，伤害走「对玩家同款公式」
		var zha_zhong_npc := false
		for npc in get_tree().get_nodes_in_group("yu_npc"):
			if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
				continue
			if pos.distance_to(npc.global_position) <= DAO_DAN_BAN_JING:
				_hui_shou_dan_tie(dan)
				npc.shou_dao_yao_ji((DAO_DAN_SHANG_HAI \
						+ npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) * _shang_hai_bei(), self)
				_bao_zha_dao_dan(pos, false)
				zha_zhong_npc = true
				break
		if zha_zhong_npc:
			continue
		huo_zhe.append(dan)
	_dao_dans = huo_zhe
	queue_redraw()


func _hui_shou_dan_tie(dan: Dictionary) -> void:
	# 批次 18：回收弹体贴图——chuan_dao_dan 是推进循环（chi_xu=0 播放层不自动自毁），
	# 弹体消失（命中/偏转/寿命到/船沉）时贴图必须跟着收，否则泄漏常驻
	var tie_v: Variant = dan.get("tie")
	if tie_v is Node2D and is_instance_valid(tie_v):
		(tie_v as Node2D).queue_free()


func _bao_zha_dao_dan(pos: Vector2, ji_wan_jia := true) -> void:
	# 导弹爆炸：弹点 AoE；特效衔接 = 弹体爆炸 → 二层冲击环
	_ran_te_jie(&"chuan_zha_dan", pos, DAO_DAN_BAO_BAN_JING * 2.0)
	_ran_te_jie(&"fb_bao_lie", pos, DAO_DAN_BAO_BAN_JING * 1.6)
	if ji_wan_jia and wan_jia != null and is_instance_valid(wan_jia) \
			and pos.distance_to(wan_jia.global_position) <= DAO_DAN_BAO_BAN_JING:
		if not wan_jia.zhuan_shu_pi_bi_dan_dao(pos):
			var shang := (DAO_DAN_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, self)


# —— 舰载机编队俯冲（航母专属，批次 16）——

func _kai_shi_ji_zai_ji() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	# 走廊：穿过目标当前位置，方向取「目标 − 船」——机群从船侧翼斜插过来
	var cha: Vector2 = mu.global_position - global_position
	_ji_ji_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.RIGHT
	_ji_ji_qi_dian = mu.global_position - _ji_ji_fang * JI_JI_CHANG * 0.5
	_ji_ji_jin_xing = true
	_ji_ji_sheng_yu = JI_JI_YU_JING
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(1.9)
	_ji_ji_ci += 1
	var ci := _ji_ji_ci
	queue_redraw()
	await get_tree().create_timer(JI_JI_YU_JING).timeout
	if si_le or ci != _ji_ji_ci:
		return
	for i in range(JI_JI_SHU):
		if si_le or ci != _ji_ji_ci:
			return
		if i > 0:
			await get_tree().create_timer(JI_JI_JIAN_GE).timeout
			if si_le or ci != _ji_ji_ci:
				return
		_ji_ji_yi_jia_ci(i)
	_ji_ji_jin_xing = false
	queue_redraw()


func _ji_ji_yi_jia_ci(ci: int) -> void:
	# 一架次：机影沿走廊掠过（v2 舰载机节点摆在走廊中段、转角对准俯冲方向），
	# 编队横向错位让三机有纵深；机过即结算走廊内玩家一次（三架次最多三口）
	var pian := (float(ci) - float(JI_JI_SHU - 1) * 0.5) * 46.0
	var zhong_dian := _ji_ji_qi_dian + _ji_ji_fang * JI_JI_CHANG * 0.5 \
			+ _ji_ji_fang.orthogonal() * pian
	var ji_fx := _ran_te_jie(&"chuan_ji_zai_ji", zhong_dian, 320.0)
	if ji_fx != null:
		# 批次 18 贴图素材沿 -45° 对角穿越（机影从左下入、右上出），
		# 节点旋转 = 走廊角 + 45° 才能让机影航迹对准俯冲方向
		ji_fx.rotation = _ji_ji_fang.angle() + PI * 0.25
	_ran_te_jie(&"fb_fan_shang", zhong_dian - _ji_ji_fang * 160.0, 90.0)
	if wan_jia != null and is_instance_valid(wan_jia):
		var dian := wan_jia.global_position
		if _dian_zai_zou_lang(dian) and not wan_jia.zhuan_shu_pi_bi_dan_dao(dian):
			var shang := (JI_JI_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, self)
			_ran_te_jie(&"fb_shou_ji", dian, 160.0)
	# 批次25（需求6）：舰载机走廊命中判定加入 NPC 组（非首领）——走廊内 NPC 同样受击，
	# 伤害走「对玩家同款公式」，体型项用该 NPC 当前 tixing
	for npc in get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		if _dian_zai_zou_lang(npc.global_position):
			npc.shou_dao_yao_ji((JI_JI_SHANG_HAI + npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei(), self)


func _dian_zai_zou_lang(dian: Vector2) -> bool:
	# 走廊判定：沿线投影落在走廊内 + 垂距不超过半宽
	var cha := dian - _ji_ji_qi_dian
	var t := cha.dot(_ji_ji_fang)
	if t < 0.0 or t > JI_JI_CHANG:
		return false
	return absf(cha.cross(_ji_ji_fang)) <= JI_JI_BAN_KUAN


func _geng_xin_ji_zai_ji(delta: float) -> void:
	# 只喂预警倒计时（走廊渐亮）；架次起飞与伤害都在协程里走
	if _ji_ji_jin_xing and _ji_ji_sheng_yu > 0.0:
		_ji_ji_sheng_yu = maxf(0.0, _ji_ji_sheng_yu - delta)
		queue_redraw()


# —— 反潜声呐爆波（航母专属·控制，批次 16）——

func _kai_shi_sheng_na() -> void:
	_zheng_zai_chu_zhao = true
	_sheng_na_jin_xing = true
	_sheng_na_ban_jing = SHENG_NA_QI_BAN
	_sheng_na_ming_zhong = false
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(1.2)
	# v2 声呐起手：船心三圈声呐脉冲；外扩波环本体由 _draw 画（判定与视觉同源）
	_ran_te_jie(&"chuan_sheng_na", global_position, 260.0)
	queue_redraw()


func _geng_xin_sheng_na(delta: float) -> void:
	if not _sheng_na_jin_xing:
		return
	_sheng_na_ban_jing += SHENG_NA_SU_DU * delta
	queue_redraw()
	# 波前扫过玩家：减速残留 + 沿径向推开（无伤害控制招，受击保护专用）
	# 磁场护壁契约：圈内免推免减速（与深水炸弹/渔网同口径）
	if not _sheng_na_ming_zhong and wan_jia != null and is_instance_valid(wan_jia):
		var cha: Vector2 = wan_jia.global_position - global_position
		if absf(cha.length() - _sheng_na_ban_jing) <= SHENG_NA_DAI:
			_sheng_na_ming_zhong = true
			if not wan_jia.zhuan_shu_pi_bi_dan_dao(wan_jia.global_position):
				wan_jia.jia_wai_bu_jian_su(SHENG_NA_JIAN_SU_BEI, SHENG_NA_CAN_LIU)
				wan_jia.tui_kai(cha, SHENG_NA_TUI, 0.3)
				_ran_te_jie(&"fb_shou_ji", wan_jia.global_position, 160.0)
	if _sheng_na_ban_jing >= SHENG_NA_ZUI_DA:
		_sheng_na_jin_xing = false
		queue_redraw()


# —— 电磁脉冲（第五艘·猎杀舰专属·伤害+冷却压制，批次 30）——

func _kai_shi_dian_mai() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	_dian_mai_jin_xing = true
	_dian_mai_dian = mu.global_position  # 预警圈锁定目标当前位置（渔网同款：玩家有时间游出去）
	_dian_mai_sheng_yu = DIAN_MAI_YU_JING
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(DIAN_MAI_YU_JING + 0.4)
	_dian_mai_ci += 1
	var ci := _dian_mai_ci
	queue_redraw()
	await get_tree().create_timer(DIAN_MAI_YU_JING).timeout
	if si_le or ci != _dian_mai_ci:
		return
	_jie_suan_dian_mai()
	_dian_mai_jin_xing = false
	queue_redraw()


func _jie_suan_dian_mai() -> void:
	# 闪爆：圈内玩家吃范围伤害 + 主动技能冷却 ×2 冻结窗口（最小口径：半速倒数 3 秒）；
	# NPC 同口径吃伤害（NPC 没有冷却表可冻，批次 25 同款只结算）
	_dian_mai_bao_sheng_yu = 0.35
	# 批次 32：电磁脉冲主体层换 v2 贴图（环状 EMP 波一次性播完，直径 = 判定圈）；
	# CHUAN_KU 豁免分支不染色不削弱（图内自带深渊金）；fb_* 命中增强层 ×0.6 照旧，
	# _draw 的预警圈/闪爆金环余辉保留（判定可读层不动）
	_ran_te_jie(&"chuan_dian_mai_chong_ji", _dian_mai_dian, DIAN_MAI_BAN_JING * 2.0)
	_ran_te_jie(&"fb_bao_lie", _dian_mai_dian, DIAN_MAI_BAN_JING * 0.9)
	if wan_jia != null and is_instance_valid(wan_jia) \
			and _dian_mai_dian.distance_to(wan_jia.global_position) <= DIAN_MAI_BAN_JING \
			and not wan_jia.zhuan_shu_pi_bi_dan_dao(_dian_mai_dian):
		var shang := (DIAN_MAI_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
				* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
		wan_jia.shou_dao_yao_ji(shang, self)
		wan_jia.jia_dian_mai_chong_ji(DIAN_MAI_DONG_JIE)
		_ran_te_jie(&"fb_shou_ji", wan_jia.global_position, 160.0)
	for npc in get_tree().get_nodes_in_group("yu_npc"):
		if npc == self or not is_instance_valid(npc) or bool(npc.get("si_le")):
			continue
		if npc.global_position.distance_to(_dian_mai_dian) > DIAN_MAI_BAN_JING:
			continue
		if bool(npc.get("shi_boss")):
			npc.shou_dao_yao_ji(DIAN_MAI_SHANG_HAI, self)
		else:
			npc.shou_dao_yao_ji((DIAN_MAI_SHANG_HAI \
					+ npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) * _shang_hai_bei(), self)


func _geng_xin_dian_mai(delta: float) -> void:
	# 预警圈渐亮 + 闪爆余辉（判定与视觉同源）
	if _dian_mai_jin_xing and _dian_mai_sheng_yu > 0.0:
		_dian_mai_sheng_yu = maxf(0.0, _dian_mai_sheng_yu - delta)
		queue_redraw()
	if _dian_mai_bao_sheng_yu > 0.0:
		_dian_mai_bao_sheng_yu = maxf(0.0, _dian_mai_bao_sheng_yu - delta)
		queue_redraw()


# —— 轨道打击（第五艘·猎杀舰专属·横贯走廊激光扫射，批次 30）——

func _kai_shi_gui_dao() -> void:
	var mu := _mu_biao()
	if mu == null:
		return
	_zheng_zai_chu_zhao = true
	# 走廊：穿过目标当前位置，方向取「目标 − 船」（舰载机同源口径，激光从船侧轨道炮扫出）
	var cha: Vector2 = mu.global_position - global_position
	_gui_dao_fang = cha.normalized() if cha.length_squared() > 0.001 else Vector2.RIGHT
	_gui_dao_qi_dian = mu.global_position - _gui_dao_fang * GUI_DAO_CHANG * 0.5
	_gui_dao_jin_xing = true
	_gui_dao_sheng_yu = GUI_DAO_YU_JING
	_gui_dao_sao_sheng_yu = 0.0
	_bo_qian_yao()
	_bo_zhao_te_xiao()
	_zhan_yong(GUI_DAO_YU_JING + GUI_DAO_SAO_SHI_CHANG + 0.4)
	_gui_dao_ci += 1
	var ci := _gui_dao_ci
	queue_redraw()
	await get_tree().create_timer(GUI_DAO_YU_JING).timeout
	if si_le or ci != _gui_dao_ci:
		return
	_jie_suan_gui_dao()  # 两段式：预警红线 0.8 秒 → 光柱起扫瞬间结算（船锚同口径）
	_gui_dao_sao_sheng_yu = GUI_DAO_SAO_SHI_CHANG
	await get_tree().create_timer(GUI_DAO_SAO_SHI_CHANG).timeout
	if si_le or ci != _gui_dao_ci:
		return
	_gui_dao_jin_xing = false
	_gui_dao_sao_sheng_yu = 0.0
	queue_redraw()


func _jie_suan_gui_dao() -> void:
	# 光柱扫过：走廊内玩家/NPC 各结算一次（伤害在起扫瞬间定死，扫过 0.6 秒纯演出）
	_ran_te_jie(&"dian_gan_ming_zhong", global_position, 200.0)  # 轨道炮起爆电光（×0.6 增强层）
	# 批次 32：光柱主体层换 v2 贴图（10 帧 @15fps ≈0.67s ≈ 扫过窗口，一次性自然收尾）——
	# 播在走廊中点、按走廊方向旋转对齐（图内光柱水平朝右画，引擎侧 jiao 全向旋转），
	# 可见宽 = 走廊全长（贴图豁免船色染色，图内自带深渊金）；_draw 预警红线/金柱渐隐保留
	var zhong_dian := _gui_dao_qi_dian + _gui_dao_fang * GUI_DAO_CHANG * 0.5
	_ran_te_jie(&"chuan_gui_dao_da_ji", zhong_dian, GUI_DAO_CHANG,
			{"jiao": _gui_dao_fang.angle()})
	if wan_jia != null and is_instance_valid(wan_jia):
		var dian := wan_jia.global_position
		if _dian_zai_gui_dao(dian) and not wan_jia.zhuan_shu_pi_bi_dan_dao(dian):
			var shang := (GUI_DAO_SHANG_HAI + wan_jia.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) \
					* _shang_hai_bei() * wan_jia.zhuan_shu_chuan_shang_hai_bei()
			wan_jia.shou_dao_yao_ji(shang, self)
			_ran_te_jie(&"fb_shou_ji", dian, 160.0)
	for npc in get_tree().get_nodes_in_group("yu_npc"):
		if npc == null or not is_instance_valid(npc) or bool(npc.get("si_le")) or bool(npc.get("shi_boss")):
			continue
		if _dian_zai_gui_dao(npc.global_position):
			npc.shou_dao_yao_ji((GUI_DAO_SHANG_HAI \
					+ npc.tixing * WAN_JIA_TI_XING_SHANG_HAI_BI) * _shang_hai_bei(), self)


func _dian_zai_gui_dao(dian: Vector2) -> bool:
	# 走廊判定：沿线投影落在走廊内 + 垂距不超过半宽（_dian_zai_zou_lang 同款）
	var cha := dian - _gui_dao_qi_dian
	var t := cha.dot(_gui_dao_fang)
	if t < 0.0 or t > GUI_DAO_CHANG:
		return false
	return absf(cha.cross(_gui_dao_fang)) <= GUI_DAO_BAN_KUAN


func _geng_xin_gui_dao(delta: float) -> void:
	# 只喂两段演出时钟：预警红线渐亮 / 光柱扫过渐隐
	if _gui_dao_jin_xing and _gui_dao_sheng_yu > 0.0:
		_gui_dao_sheng_yu = maxf(0.0, _gui_dao_sheng_yu - delta)
	if _gui_dao_sao_sheng_yu > 0.0:
		_gui_dao_sao_sheng_yu = maxf(0.0, _gui_dao_sao_sheng_yu - delta)
	if _gui_dao_jin_xing:
		queue_redraw()


# —— 绘制（预警/范围提示） ——

func _draw() -> void:
	var se := ti_se()  # 船型主题色：光环/渔网/导弹统一取色
	# 船型主题光环：脉冲呼吸，三艘船一眼可辨（纯表现，无判定）
	var mai := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	draw_arc(Vector2.ZERO, chuan_ti_ban_jing() + 22.0, 0.0, TAU, 48,
			Color(se.r, se.g, se.b, 0.16 + 0.12 * mai), 5.0)
	# 技能标记：声呐/猎手直觉/共生海葵选中船时，画一圈黄环（纯表现）
	if _gao_liang_sheng_yu > 0.0:
		draw_arc(Vector2.ZERO, chuan_ti_ban_jing() + 16.0, 0.0, TAU, 64, Color(1.0, 0.86, 0.3, 0.45), 4.0)
	if _qiang_suan_sheng_yu > 0.0:
		# 酸蚀：淡绿腐蚀环，提示 DoT 正在作用
		draw_arc(Vector2.ZERO, chuan_ti_ban_jing() + 8.0, 0.0, TAU, 64, Color(0.55, 1.0, 0.4, 0.30), 3.0)
	if _zha_dan_jin_xing:
		var dian := to_local(_zha_dan_dian)
		var jin_du := 1.0 - _zha_dan_sheng_yu / ZHA_DAN_YU_JING
		draw_circle(dian, ZHA_DAN_BAN_JING, Color(1.0, 0.45, 0.15, 0.08 + 0.12 * jin_du))
		draw_arc(dian, ZHA_DAN_BAN_JING, 0.0, TAU, 64, Color(1.0, 0.5, 0.15, 0.35 + 0.5 * jin_du), 4.0)
	if _zha_dan_bao_sheng_yu > 0.0:
		var dian := to_local(_zha_dan_dian)
		var a := _zha_dan_bao_sheng_yu / 0.35
		draw_circle(dian, ZHA_DAN_BAN_JING * (1.0 + 0.12 * (1.0 - a)), Color(1.0, 0.55, 0.1, 0.30 * a))
	if _mao_jin_xing:
		_hua_shan_xing(MAO_NEI_BAN_JING, MAO_WAI_BAN_JING, MAO_JIAO_DU, Color(1.0, 0.35, 0.25, 0.18))
	if _tan_zhao_jin_xing:
		var half := deg_to_rad(TAN_ZHAO_BAN_JIAO)
		var ji := _tan_zhao_fang.angle()
		var dian := PackedVector2Array([
			Vector2.ZERO,
			Vector2.RIGHT.rotated(ji - half) * TAN_ZHAO_CHANG,
			Vector2.RIGHT.rotated(ji + half) * TAN_ZHAO_CHANG,
		])
		draw_colored_polygon(dian, Color(1.0, 0.95, 0.55, 0.10))
		draw_line(Vector2.ZERO, Vector2.RIGHT.rotated(ji - half) * TAN_ZHAO_CHANG, Color(1.0, 0.95, 0.55, 0.45), 2.0)
		draw_line(Vector2.ZERO, Vector2.RIGHT.rotated(ji + half) * TAN_ZHAO_CHANG, Color(1.0, 0.95, 0.55, 0.45), 2.0)
	for cha in _yu_chas:
		var pos: Vector2 = cha["pos"]
		var fang: Vector2 = cha["fang"]
		draw_line(to_local(pos), to_local(pos - fang * 38.0), Color(0.9, 0.85, 0.6, 1.0), 6.0)
	# 渔网：预警圈从透明涨到实，收网后网衣残留 0.55 秒
	if _wang_jin_xing or _wang_can_liu > 0.0:
		var wang_dian := to_local(_wang_dian)
		var jin_du := (1.0 - _wang_sheng_yu / WANG_YU_JING) if _wang_jin_xing else 1.0
		draw_circle(wang_dian, WANG_BAN_JING, Color(se.r, se.g, se.b, 0.06 + 0.10 * jin_du))
		draw_arc(wang_dian, WANG_BAN_JING, 0.0, TAU, 64,
				Color(se.r, se.g, se.b, 0.35 + 0.4 * jin_du), 4.0)
		var wang_se := Color(se.r, se.g, se.b, 0.5 if _wang_can_liu > 0.0 else 0.3)
		for jiao in [0.0, PI * 0.5]:
			draw_line(wang_dian + Vector2.RIGHT.rotated(jiao) * WANG_BAN_JING,
					wang_dian - Vector2.RIGHT.rotated(jiao) * WANG_BAN_JING, wang_se, 2.0)
		draw_arc(wang_dian, WANG_BAN_JING * 0.5, 0.0, TAU, 32, wang_se, 2.0)
	# 导弹弹体：批次 18 起由 chuan_dao_dan 循环贴图承担（_fa_yi_mei_dao_dan 生成、
	# _geng_xin_dao_dans 逐帧同步），程序绘制的拖尾+弹头圆点整段移除，避免贴图下再垫一层
	# 舰载机走廊：预警期主题色走廊渐亮，扫射期淡走廊残留
	if _ji_ji_jin_xing:
		var qi := to_local(_ji_ji_qi_dian)
		var zhong := qi + _ji_ji_fang * JI_JI_CHANG * 0.5
		var chui := _ji_ji_fang.orthogonal() * JI_JI_BAN_KUAN
		var liang := (0.30 + 0.45 * (1.0 - _ji_ji_sheng_yu / JI_JI_YU_JING)) if _ji_ji_sheng_yu > 0.0 else 0.22
		var zou_se := Color(se.r, se.g, se.b, liang)
		draw_line(qi + chui, zhong + chui, zou_se, 3.0)
		draw_line(qi - chui, zhong - chui, zou_se, 3.0)
		draw_line(qi + chui, qi - chui, zou_se, 3.0)
		draw_line(zhong + chui, zhong - chui, zou_se, 3.0)
	# 声呐爆波：外扩双环 + 淡波带（判定与视觉同源，波散环淡出）
	if _sheng_na_jin_xing:
		var bo_jin := clampf((_sheng_na_ban_jing - SHENG_NA_QI_BAN) / (SHENG_NA_ZUI_DA - SHENG_NA_QI_BAN), 0.0, 1.0)
		draw_arc(Vector2.ZERO, _sheng_na_ban_jing, 0.0, TAU, 64,
				Color(0.45, 1.0, 0.78, 0.55 * (1.0 - bo_jin)), 5.0)
		draw_arc(Vector2.ZERO, maxf(_sheng_na_ban_jing - 14.0, SHENG_NA_QI_BAN), 0.0, TAU, 64,
				Color(0.45, 1.0, 0.78, 0.30 * (1.0 - bo_jin)), 3.0)
	# 电磁脉冲：预警圈从透明涨到实 → 闪爆金环余辉（判定与视觉同源）
	if _dian_mai_jin_xing:
		var mai_jin := 1.0 - _dian_mai_sheng_yu / DIAN_MAI_YU_JING
		var mai_dian := to_local(_dian_mai_dian)
		draw_circle(mai_dian, DIAN_MAI_BAN_JING, Color(se.r, se.g, se.b, 0.05 + 0.10 * mai_jin))
		draw_arc(mai_dian, DIAN_MAI_BAN_JING, 0.0, TAU, 64,
				Color(se.r, se.g, se.b, 0.30 + 0.5 * mai_jin), 4.0)
	if _dian_mai_bao_sheng_yu > 0.0:
		var mai_a := _dian_mai_bao_sheng_yu / 0.35
		var bao_dian := to_local(_dian_mai_dian)
		draw_arc(bao_dian, DIAN_MAI_BAN_JING * (1.0 + 0.15 * (1.0 - mai_a)), 0.0, TAU, 64,
				Color(se.r, se.g, se.b, 0.55 * mai_a), 6.0)
		draw_circle(bao_dian, DIAN_MAI_BAN_JING * 0.4, Color(se.r, se.g, se.b, 0.22 * mai_a))
	# 轨道打击：预警红线渐亮（红=危险通杀色，与船色解耦）→ 光柱扫过（金柱+白芯渐隐）
	if _gui_dao_jin_xing:
		var dao_qi := to_local(_gui_dao_qi_dian)
		var dao_zhong := dao_qi + _gui_dao_fang * GUI_DAO_CHANG * 0.5
		var dao_chui := _gui_dao_fang.orthogonal() * GUI_DAO_BAN_KUAN
		if _gui_dao_sheng_yu > 0.0:
			var dao_liang := 0.35 + 0.5 * (1.0 - _gui_dao_sheng_yu / GUI_DAO_YU_JING)
			var hong := Color(1.0, 0.22, 0.15, dao_liang)
			draw_line(dao_qi + dao_chui, dao_zhong + dao_chui, hong, 3.0)
			draw_line(dao_qi - dao_chui, dao_zhong - dao_chui, hong, 3.0)
		else:
			var sao := clampf(_gui_dao_sao_sheng_yu / GUI_DAO_SAO_SHI_CHANG, 0.0, 1.0)
			var zhu_se := Color(se.r, se.g, se.b, 0.30 * (1.0 - sao))
			draw_line(dao_qi + dao_chui, dao_zhong + dao_chui, zhu_se, GUI_DAO_BAN_KUAN * 1.6)
			draw_line(dao_qi - dao_chui, dao_zhong - dao_chui, zhu_se, GUI_DAO_BAN_KUAN * 1.6)
			draw_line(dao_qi + dao_chui * 0.4, dao_zhong + dao_chui * 0.4,
					Color(1.0, 1.0, 1.0, 0.45 * (1.0 - sao)), 4.0)


func _hua_shan_xing(nei: float, wai: float, jiao_du: float, yan_se: Color) -> void:
	# 扇形环：外弧正序 + 内弧倒序，闭合成一条带
	var ban := deg_to_rad(jiao_du) * 0.5
	var ji := _mao_fang.angle()
	var dian := PackedVector2Array()
	var fen := 20
	for i in range(fen + 1):
		var a := ji - ban + deg_to_rad(jiao_du) * float(i) / float(fen)
		dian.append(Vector2.RIGHT.rotated(a) * wai)
	for i in range(fen, -1, -1):
		var a := ji - ban + deg_to_rad(jiao_du) * float(i) / float(fen)
		dian.append(Vector2.RIGHT.rotated(a) * nei)
	draw_colored_polygon(dian, yan_se)
