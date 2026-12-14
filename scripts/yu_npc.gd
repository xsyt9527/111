extends Node2D
class_name YuNpc
# NPC 鱼：鱼种数据驱动；有感知→评分→行动的状态机（策划案 8.5、8.6.3）
# 优先级：复仇目标 > 感知范围内最大的小鱼 > 玩家；打不过就逃

@export var bianju := 80.0  # 屏幕外多远才算离开（像素）
const HONG_GUANG_FANG_DA := 2.1  # 红光层比本体大约 110%：TASK-019 放大可吃提示，判定圈不变
const SI_KAO_JIAN_GE := 0.3  # 思考间隔（秒）：不每帧扫全场的性能闸
const YAO_JI_LENG_QUE := 0.5  # 咬击冷却（秒，策划案 8.6.3）
const TAO_PAO_SHI_CHANG := 2.0  # 受击逃跑持续（秒）
const ZUI_XIAO_TI_XING := 0.5  # 被咬到的最小体型：不会被咬成负数
const ZHUI_GAN_JIA_SU := 1.15  # 追击/逃跑步频略快于巡游
const CHI_YU_BEI_LV := 1.1  # 整吞门槛（与玩家 Yu.TUN_CHI_BEI_LV 同值）
const BU_RE_DA_BEI_LV := 2.0  # NPC 不惹大太多：同类比它大 2 倍以上就不去复仇（鱼群磨不死鲸鲨）
const CHOU_HEN_WAN_JIA_BEI_LV := 1.5  # 批次23：NPC 对玩家仇恨 ×1.5（用户拍板：仇恨比例变高）
const DIAN_JI_JIAN_GE := 1.5  # 电鳗放电间隔（秒）
const DIAN_JI_BAN_JING := 90.0  # 电鳗放电半径（世界像素）：身边的鱼和玩家一起被电
const SHOU_HUI_YU_LIANG := 240.0  # 游出镜头多远才回收：留出“刚出生在一屏外排队进场”的纵深
const BOOS_SHENG_JI_JIAN_GE := 30.0  # 首领每 30 秒长一次（想改成长节奏改这里）
const BOOS_MEI_CI_JIA_DENG_JI := 2.0  # ★首领每次加多少等级（体型 +N）：想改成长速度就改这一行
# 批次25：首领追击限时/冷却已删（仇恨玩家持续优先，永远记得玩家）
const BOOS_ZHUI_JI_SU_DU := 240.0  # 首领追击速度（像素/秒）：巡逻仍用鱼种表 sudu；比玩家 300 慢一点，但贴着身体咬时跑不掉
const BOOS_YAO_SHANG_HAI_BEI := 15.0  # 首领“咬中”玩家的痛感倍率：A2 的 3% × 嘴巴 2.0 × 15 = 90%/口，一口几乎见底
const BOOS_PENG_ZHUANG_HAI_BEI := 3.0  # 首领“身体蹭到”玩家的痛感倍率：保持旧版 18%/次，蹭一下很痛但不秒杀
const BOOS_TING_LIU_SHI_CHANG := 2.0  # 到巡逻点后停留几秒
const BOOS_DAO_DIAN_BAN_JING := 80.0  # 离巡逻点多近算“到点”
const FAN_MIAN_SI_QU := 20.0  # 翻面死区（像素）：横向差小于它就不转头，防止正上方追人时疯狂摆头
const BOOS_TUI_SU_DU := 140.0  # 首领推开 NPC 的速度（像素/秒）：重叠时把小鱼顶开，不让它们卡进鲸鲨身体
const BOOS_YAO_JI_JI_CHU := 55.0  # 首领咬击判定的基础半径：与玩家 YaoQu 同值，乘体型→像素曲线用
# ---- TASK-026 NPC 鱼王（第二梯队）：隐藏等级 10 级晋升，残血败退给玩家奖励 ----
const YU_WANG_QI_YONG := true  # 鱼王系统总闸：关掉即回到「所有鱼都只是经验包」
const YU_WANG_DENG_JI := 10  # 隐藏等级达到 10 级晋升鱼王（与鲸鲨同档，但仍是普通鱼）
const YU_WANG_MEI_FANG_SHANG_XIAN := 2  # 每房最多 2 条鱼王
const YU_WANG_TI_XING_JIA := 2.0  # 晋升额外 +2 体型：玩家一眼看得出「这条更大」
const YU_WANG_BAI_TUI_TI_XING := 2.0  # 残血败退阈值：体型 ≤2.0 时算被打退
const YU_WANG_DA_ROU_TI_XING := 1.0  # 败退掉 3 块大肉，每块 1.0 体型
const TE_XIAO := preload("res://scripts/te_xiao.gd")  # 放电/中毒的一次性特效生成器
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # A 核心数值表（2026-11-08）
const ROU_KUAI_CHANGJING := preload("res://scenes/RouKuai.tscn")  # 鱼肉块蓝图：撕裂齿咬掉肉用
const MEI_KUAI_ROU_TI_XING := 0.5  # 每块鱼肉默认携带的体型量（撕裂齿不传量时的兜底）
const TUN_SHI_JIAN_GE := 0.3  # 首领吞食检查间隔（秒）：与思考间隔同量级，不逐帧扫组
const SHENG_JI_BIAO := preload("res://data/shengji/sheng_ji_biao.tres")  # 升级曲线参数：与玩家同表，改表两边同步
const ZHUAN_SHU := preload("res://scripts/zhuan_shu_ku.gd")  # 进化专属技模块分派（2026-11-09）：只问玩家侧被动
const YING_YANG := preload("res://scripts/ying_yang.gd")  # 隐藏营养值系统纯逻辑层（2026-11-20）
# ---- 批次 41：区域专属鱼特性常量 ----
const DU_CI_FAN_SHANG := 1.5  # 毒刺鱼反伤：吞下毒刺鱼扎一口（吃一口扎一口，经验高是补偿）
const RE_QUAN_BAN_JING := 300.0  # 热泉亲和判定半径（像素）：靠近喷口才算泡温泉
const RE_QUAN_JIA_SU := 1.6  # 热泉鱼靠近喷口时的游速倍率
const MANG_YAN_GAN_ZHI := 380.0  # 盲眼鱼警觉半径下限：无视觉，靠大感知半径快速索敌
# ---- 批次 64：Boss 韧性通道（磨血 → 霸体减伤压迫 → 易伤爆发，三段循环拉长 TTK 至 60~90s）----
# 参数实测口径：咬击 0.5s/口 × boss 血池 3%，基线 TTK ≈34s（对齐批次52 记录 20~40s）；
# 本组常量经 tests/ce_ren_xing_tong_dao 模拟战核算：乌贼/利维坦均落 60~90s 区间
const REN_XING_MAN_BI := 0.10  # 韧性阈值：出场血池 ×10% 的玩家伤害积满（百分比口径，随 boss 生成公式自动缩放）
const BA_TI_MIAO := 15.0  # 霸体持续：15 秒固定压迫窗（到点自动破韧进易伤）
const BA_TI_JIAN_SHANG := 1.0  # 批次 68（玩家实测「不要保护 boss」）：霸体阶段不再减伤，伤害 ×1.0；易伤 ×1.5 与霸体压迫（移速/冷却倍率）保留，韧性通道三段节奏仍在
const YI_SHANG_MIAO := 3.0  # 易伤窗口：3 秒爆发期
const YI_SHANG_JIA_CHENG := 1.5  # 易伤加成：玩家伤害 ×1.5（+50%）
const BA_TI_SU_BEI := 1.3  # 霸体压迫：追击移速 ×1.3（只读倍率，不写 sudu 本体，避免与狂暴/热泉倍率互踩）
const BA_TI_CD_BEI := 1.35  # 霸体压迫：技能冷却恢复 ×1.35（出招更频繁）

enum ZhuangTai { YOU_DANG, ZHUI_ZHU, TAO_PAO }  # 巡游 / 追击 / 逃跑

signal bei_ji_bai  # 首领被咬到残血：Main 据此触发「提前开战」奖励（普通鱼永不发）
signal ren_xing_bian_hua(zhuang_tai: int)  # 批次 64：韧性通道切换（0 磨血 / 1 霸体 / 2 易伤），UI/表现层可挂

var yu_zhong: YuZhong  # 鱼种数据（生成器在 add_child 前注入；_ready 里读它）
var _neng_li: NengLi = null  # 鱼种能力（只读引用）：电鳗放电/蓑鲉反毒都从这里查数值
var tixing := 1.0  # 体型=当前血量：被咬会变小，被吃归零
var tixing_chu_shi := 1.0  # 出场时的体型（B2 击杀者「还剩 X%」的基准，只记不改）
var ti_xing_shi_jue_bei := 1.0  # 批次55：视觉体型放大倍率（精英巢注入视觉下限用）——只放大视觉/碰撞体感，血量与伤害仍按 tixing 原口径
var xing_xiang_bi := 1.0  # 体型归一化因子：同体型所有鱼「可见内容宽」等宽（见 TiXingGuiYi）
var _ti_xing_nei_rong := TiXingGuiYi.HUI_TUI_KUAN_GAO  # you 动画的最大内容宽/高（体长/体高换算用）
var jiao_xue_wu_shi := false  # C 首局教学：预排布 NPC 不看玩家、不索敌（黑影/被咬尾巴的大鱼）
var deng_ji_nei := 1  # 隐藏等级（经验曲线索引，只涨不降）：被咬掉 tixing 不倒扣经验进度
var jing_yan_nei := 0  # 隐藏经验条：玩家看不见；吃东西涨，涨满升级=体型 +1（v0.4 生态三件套）
var _deng_ji_yu_liang := 0.0  # A 方案直接加级的小数余量（互吃 +对方×0.5，满 1 级进位；批次 22 起饵料 +0.2 来源已随饵料鱼层删除）
var sudu := 100.0  # 游速（像素/秒），由生成器写入
var fangxiang := -1.0  # 1 向右，-1 向左，由生成器写入
var bei_xi: Yu = null  # 吸附目标（玩家 ChiQu 打的标记）：非空 = 被吸中，朝它游
var ai_kai_qi := true  # 状态机总闸：测试夹具关掉它，鱼就只直线巡游
var gan_zhi := 260.0  # 感知半径（像素），数据表可调
var fan_ying_shi_jian := 0.8  # 反应时间（秒）：被偷袭身体后要懵多久才转头（鱼种表 fan_ying_shi_jian）
var gong_ji_yu_wang := true  # 攻击欲望：路人鱼 false，只在被咬时逃跑
var zui_ba := 1.0  # 嘴巴系数（鱼种表 zui_ba）：咬击伤害的倍率，决定“咬小大鱼”的快慢
var zhuang_tai := ZhuangTai.YOU_DANG  # 当前状态（调试/测试可读）
var si_le := false  # 已被吃掉（queue_free 前先立旗）：防止同一帧被重复咬/重复吞
var dian_ma := 0.0  # 电麻条（0~100）：被电鳗电到会涨，满了失控
var du_yun := 0.0   # 毒晕条（0~100）：被蓑鲉毒到会涨，满了失控
var shi_boss := false  # 首领：不参与普通鱼群刷新；不逃跑，被咬到残血才算击败（TASK-017）
var yu_wang := false  # NPC 鱼王：隐藏等级 10 级晋升；不可整吞、不逃跑、残血败退（TASK-026）
var you_yu_qun_guan_li := false  # 九房鱼群托管：关闭相机出屏回收，由 YuQun 按房间边界管理
# ---- 隐藏营养值系统（2026-11-20）----
var ying_yang_zhi := 1.0  # 营养值：出生按鱼种营养档 roll，玩家吃鱼经验 × 它（半隐藏，不显数字）
var man_yang_pin := false  # 满营养鱼：3% 概率，营养值更高+静默成长+微光信号；同屏唯一由 YuQun 协调
var _man_yang_ji_shi := 0.0  # 满营养静默成长累计（秒）：由本鱼 _process 累加，满 20 秒长 0.5 级
var _zai_ru_ying_yang := -1.0  # 换房恢复载荷：营养值（<0 = 旧调用，保留本鱼已 roll 的值）
var _zai_ru_man_yang := false  # 换房恢复载荷：满营养标记
var _gao_ying_yang := false  # 高营养信号命中（区间上 1/3 或满营养）：供状态染色合成读
var _zai_ru_ti_xing := 0.0  # 换房恢复载荷：体型
var _zai_ru_deng_ji := 1  # 换房恢复载荷：隐藏等级
var _zai_ru_jing_yan := 0  # 换房恢复载荷：隐藏经验
var _you_zai_ru_ti_xing := false  # 是否带恢复载荷进树
# ---- A 方案出生锁 1 级（2026-11-20 提案 4A）：生成前注入，_ready 应用；换房恢复载荷优先级更高 ----
var chu_sheng_suo_ding := false  # true = 出生体型/隐藏等级锁 1 级（普通鱼）；首领保持鱼种等级
var qiang_zhi_man_yang := false  # 强制满营养（A11 高营养专线/C 首局脚本预排布）：跳过 3% roll 直接置满
var qiang_zhi_ying_yang_shang_xian := false  # 营养值取档位上沿（A11 加压期）：与强制满营养独立，可单用
var xun_luo_dian: Array[Vector2] = []  # 首领巡逻点（世界坐标）：Main 注入 4 个，循环游荡
var xian_ding_qu := Rect2()  # 首领房限制矩形（世界坐标）：size=0 不限制；Main 给鲸鲨注入所在房间

var _hong_guang: AnimatedSprite2D  # 红光层：玩家吃得下我时亮，提示“这个是猎物”
var _wan_jia: Yu = null  # 玩家（靠 player 组找）：没有玩家（测试场景）就不亮
var _ben_se := Color.WHITE  # 批次 41：体表本色（区域专属鱼按鱼种色调染色；状态染色还原回它）
var _re_quan_yuan_su := 0.0  # 批次 41：热泉强化前的原速（0 = 当前未强化）
var _guang_shi_jian := 0.0  # 红光呼吸相位（秒）
var _si_kao_ji_shi := 0.0  # 距离下次思考的累计时间（_ready 里注入随机初相位，避免同屏鱼同一帧集体思考）
var _yao_ji_leng_que := 0.0  # 咬击冷却剩余
var _tao_pao_ji_shi := 0.0  # 逃跑剩余时间
var _tao_pao_lai_yuan = null  # 逃跑时背离的那个家伙
var _mu_biao = null  # 当前目标（YuNpc 或 Yu）
var _chou_hen = null  # 仇人：谁咬过我（复仇优先）
var you_jun_sheng_yu := 0.0  # 批次34：友军窗口剩余秒（>0 = 玩家阵营：不索敌玩家、只咬玩家的目标；INF = 常驻友军）
var _fan_ying_ji_shi := 0.0  # 反应延迟剩余（秒）：>0 时不记仇、不转头
var _dai_chou_hen = null  # 反应延迟结束后才记账的偷袭者
var _yan_se_tween: Tween  # 受击闪白补间：只写根节点 modulate，不碰子精灵的状态染色层
var _shan_hong_cd := -1500  # 批次 10：受击闪白内置 CD 时间戳——连咬时鱼身每口过曝白闪太跳（用户实机复验）
var _yun_xuan_ji_shi := 0.0  # 失控剩余时间（秒）：>0 时不动、不咬、不吃
var _kong_zhi_shi_jian := 0.0  # 失控累计时间（驱动抽搐表现）
var _dian_ji_ji_shi := 0.0  # 电鳗放电倒计时
var _neng_li_leng_que := 0.0  # 能力冷却（旗鱼突进/金枪鱼洞察/潜伏突袭共用）
var _ruo_dian_sheng_yu := 0.0  # 弱点洞察剩余（秒）：NPC 金枪鱼咬玩家时加伤
var _ruo_dian_bei_lv := 1.0  # 弱点洞察加伤倍率（起手时按能力表读）
var _deng_ji_sheng_yu := 0.0  # 等级数字标记剩余（秒）：玩家看穿这条鱼
var _deng_ji_biao: Label = null  # 等级数字标记（懒创建：被锁定时才 new）
var _tu_jin_sheng_yu := 0.0  # 旗鱼突进剩余（秒）
var _tu_jin_fang := Vector2.ZERO  # 突进锁定方向
var _chong_zhuang_sheng_yu := 0.0  # 冲撞剩余（秒）：剑鱼穿刺/通用蛮力冲撞共用
var _chong_zhuang_fang := Vector2.ZERO  # 冲撞锁定方向
var _chong_zhuang_ming_zhong := {}  # 冲撞去重：instance_id -> true
var _yin_shen_sheng_yu := 0.0  # 潜伏突袭隐身剩余（秒）
var _qian_fu_zhun_bei := false  # 潜伏下一口 ×2 已就绪
var _boos_sheng_ji_ji_shi := 0.0  # 首领升级计时（秒）
# ---- 批次 64：Boss 韧性通道状态层（只对启用 boss 生效）----
var ren_xing := 0.0  # 当前韧性：磨血态积攒玩家伤害，积满即入霸体（霸体/易伤期间冻结）
var ren_xing_zhuang_tai := 0  # 韧性通道状态：0 磨血 / 1 霸体 / 2 易伤
var _ba_ti_sheng_yu := 0.0  # 霸体剩余秒
var _yi_shang_sheng_yu := 0.0  # 易伤剩余秒
var _ren_xing_tiao: Node2D = null  # 韧性条（程序绘制，启用 boss 在 _ready 挂载）
# 批次25：首领追击剩余/冷却时钟已删（仇恨玩家持续优先）
var _xun_luo_suo_yin := 0  # 当前巡逻目标下标
var _xun_luo_ting_liu := 0.0  # 在巡逻点停留剩余（秒）
var _gao_liang_sheng_yu := 0.0  # 声呐/猎手直觉高亮剩余（秒）：泛黄显示，纯表现
var _tun_shi_ji_shi := 0.0  # 首领吞食检查节流计时（秒）
var _gong_ci := 0  # 咬击动画代次：连咬时旧协程回来不把新动画切掉
var _zai_gong_ji := false  # 咬击动画播放中：红光让位，避免两层帧错位
# ---- 进化专属状态层（2026-11-06，交接文档第十四章 1）----
const ZHUANG_TAI_MING: Array[StringName] = [&"shi_hua", &"feng_kuang", &"kong_ju", \
		&"mei_huo", &"zhi_mang", &"shu_fu"]  # 石化/疯狂/恐惧/魅惑/致盲/束缚
var _zhuang_tai_sheng_yu := {}  # 六状态剩余秒：StringName -> 秒（不走控制条，受击不打断）
var _mei_huo_dian := Vector2.ZERO  # 魅惑：反向追随的鬼火落点
var _qiang_suan_sheng_yu := 0.0  # 酸蚀剩余秒（强酸喷吐的持续状态，≠六状态）
var _qiang_suan_mei_miao := 0.0  # 酸蚀每秒掉肉量（等级/秒）
var _qiang_suan_ji_shi := 0.0  # 酸蚀节拍累计（满 1 秒结算一次）
var _qiang_suan_bei_yao := false  # 酸蚀期间被咬 ×2：只有强酸喷吐的酸蚀开启；共生海葵毒雾不享受这条
var shi_hua_shou_shang_bei := 1.25  # 石化期间受玩家伤害倍率（施放时按能力表 shu_zhi 覆写）

# ---- 鱼群查询缓存（性能优化 2026-11-20）----
# 原来每条 NPC 每次思考都 get_nodes_in_group("yu_npc") 全场扫一遍，45 条鱼 = 每拍 45 次组扫描 + 45 个临时数组。
# 改为静态缓存：鱼进/出树时版本号 +1，组查询只在版本变化时刷新一次；每条鱼拿到的是过滤掉自己的新数组，
# 调用方 append（如冲撞目标表）不会污染缓存。裸测试夹具的鱼同样入树，行为与优化前一致。
static var _yu_qun_huan_cun: Array[Node] = []  # 缓存的 yu_npc 组快照
static var _yu_qun_huan_cun_ban_ben := -1  # 快照对应的版本号
static var _yu_qun_ban_ben := 0  # 鱼群变更版本号：任一 YuNpc 进/出树 +1

@onready var rou_qu: Area2D = $RouQu  # 鱼肉区：NPC 也能吃鱼肉（策划案 8.1「任何鱼可进食」）


func _enter_tree() -> void:
	_yu_qun_ban_ben += 1  # 有新鱼入树：缓存作废，下次查询重建


func _exit_tree() -> void:
	_yu_qun_ban_ben += 1  # 有鱼离树：缓存作废（含 queue_free 与场景切换）


func _ready() -> void:
	# 体型直接取鱼种等级：同种鱼不再随机大小，玩家一眼能判断吃不吃得下
	tixing = float(yu_zhong.dengji) if yu_zhong != null else 1.0
	tixing_chu_shi = tixing  # B2：记下出场体型，死亡时算「击杀者还剩 X%」
	deng_ji_nei = yu_zhong.dengji if yu_zhong != null else 1  # 隐藏等级从鱼种等级起跳
	if yu_zhong != null:
		# A10：感知半径 = 体型 ×90px、反应延迟 0.4 秒（鱼种表不再逐条配感知）
		gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI
		fan_ying_shi_jian = SHU_ZHI.NPC_FAN_YING_SHI_JIAN
		gong_ji_yu_wang = yu_zhong.gong_ji_yu_wang
		zui_ba = yu_zhong.zui_ba
		shi_boss = yu_zhong.shi_boss
		_neng_li = yu_zhong.neng_li
	# 批次 46：每日挑战「湍流鱼汛」全体鱼游速 ×1.2——生成时一次写入（普通局/旧测试恒 1.0 不变）
	sudu *= MeiRiTiaoZhan.yu_su_bei()
	# 先装贴图再量内容：归一化因子只认最终贴图，顺序反了会读到旧帧
	# A 方案出生锁 1 级：普通 NPC 体型/隐藏等级统一从 1 起跳，大小靠后续进食/互吃成长涌现。
	# 鱼种 dengji 此后只保留给「解锁进度/图鉴」，不再决定出生体型；首领（shi_boss）维持原等级。
	# 放在鱼种默认赋值之后、换房恢复之前：换房鱼的 ti/等级来自记录，重入不会被重新压回 1 级。
	if chu_sheng_suo_ding and not shi_boss:
		var suo_ding_deng := YING_YANG.chu_sheng_deng_ji(shi_boss)
		if suo_ding_deng > 0:
			tixing = float(suo_ding_deng)
			tixing_chu_shi = tixing
			deng_ji_nei = suo_ding_deng
			gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI
	var ti: AnimatedSprite2D = $AnimatedSprite2D
	if yu_zhong != null and yu_zhong.dong_hua != null:
		ti.sprite_frames = yu_zhong.dong_hua  # 4 帧游动动画：鱼种定什么就长什么样
	elif yu_zhong != null and yu_zhong.tie_tu != null:
		ti.sprite_frames = _dan_zhen_dong_hua(yu_zhong.tie_tu)  # 兜底：只有静态图的老数据也能显示
	if ti.sprite_frames != null and ti.sprite_frames.has_animation(&"you"):
		ti.play(&"you")  # 裸鱼（测试夹具没注入鱼种）没有帧资源：不播，避免 "you" 不存在报错
	ti.flip_h = fangxiang < 0.0  # 贴图默认朝右，向左游时翻转
	# 批次 41：区域专属鱼按鱼种色调染色（复用现有图集管线，外观靠色调区分海区主题）
	if yu_zhong != null and yu_zhong.cai_se != Color.WHITE:
		_ben_se = yu_zhong.cai_se
		ti.modulate = _ben_se
	_chong_suan_ti_xing_ji_zhun()
	_ying_she_ti_xing()  # 与玩家共用同一条体型→像素曲线，再乘形态归一化因子
	_geng_xin_bu_wei()  # 部位点跟着朝向翻：嘴永远在脸那一侧
	_hong_guang = $HongGuang
	_hong_guang.sprite_frames = ti.sprite_frames  # 与本体同一套帧：不另做美术资源
	if _hong_guang.sprite_frames != null and _hong_guang.sprite_frames.has_animation(&"you"):
		_hong_guang.play(&"you")
	_hong_guang.scale = Vector2.ONE * HONG_GUANG_FANG_DA
	$BossPengZhuangQu.monitoring = shi_boss  # 推挤层只开在首领身上：普通鱼不用每帧扫身边
	var cai: CanvasItemMaterial = CanvasItemMaterial.new()
	cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD  # 叠加发光：比半透明盖一层更像“光”
	_hong_guang.material = cai
	_hong_guang.visible = false
	add_to_group("yu_npc")  # 同类互相索敌、互相吃：状态机靠这个组扫附近
	# 电鳗错峰放电：一群鱼不会同一帧全开火；间隔读能力表（npc_jian_ge），改表零代码
	if _neng_li != null and _neng_li.bian_hao == &"fang_dian_ma_bi":
		_dian_ji_ji_shi = randf_range(0.0, _neng_li.npc_jian_ge if _neng_li.npc_jian_ge > 0.0 else DIAN_JI_JIAN_GE)
	# 隐藏营养值：新鱼按鱼种营养档 roll 一次（换房恢复的鱼在下面被载荷值覆盖，不重 roll）
	_chu_shi_ying_yang()
	# 换房恢复载荷放在最后：覆盖上面按鱼种默认值写入的体型/隐藏成长，再重算感知与缩放
	if _you_zai_ru_ti_xing:
		tixing = maxf(_zai_ru_ti_xing, ZUI_XIAO_TI_XING)
		tixing_chu_shi = tixing
		deng_ji_nei = maxi(_zai_ru_deng_ji, 1)
		jing_yan_nei = maxi(_zai_ru_jing_yan, 0)
		if _zai_ru_ying_yang >= 0.0:
			ying_yang_zhi = _zai_ru_ying_yang
			man_yang_pin = _zai_ru_man_yang
		gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI
		_ying_she_ti_xing()
		geng_xin_ying_yang_xin_hao()  # 恢复鱼也按最终营养值刷新体色/微光信号
	# TASK-026：换房恢复的鱼王身份（记录里 deng_ji_nei>=10）；载荷 ti 已含晋升 +2，不再加
	_geng_xin_yu_wang_zhuang_tai()
	_te_xing_chu_shi()  # 批次 41：区域特性收尾（盲眼警觉要在恢复重算感知之后补上）
	# 性能优化：AI 思考初相位随机化，把同屏 45 条鱼的首拍从「同一帧」摊到 0.3 秒窗口内，
	# 消除开局/换房瞬间 45 条鱼一起做组扫描和索敌造成的帧尖峰。测试直接调 _si_kao() 不受影响。
	_si_kao_ji_shi = randf() * SI_KAO_JIAN_GE
	if _ren_xing_qi_yong():
		_jian_ren_xing_tiao()  # 批次 64：韧性条挂在启用 boss 身上——无 boss 战自然不显示


func _te_xing_chu_shi() -> void:
	# 批次 41：区域特性初始化（放在换房恢复重算感知之后，否则恢复会把盲眼警觉洗回公式值）
	if yu_zhong != null and yu_zhong.te_xing == &"mang_yan":
		gan_zhi = maxf(gan_zhi, MANG_YAN_GAN_ZHI)  # 盲眼警觉：感知半径下限兜底


func _re_quan_qin_he() -> void:
	# 批次 41 热泉亲和：靠近热泉喷口时游速 ×RE_QUAN_JIA_SU，离开还原（泡温泉的有劲）
	if yu_zhong == null or yu_zhong.te_xing != &"re_quan":
		return
	var jin := false
	for yan in get_tree().get_nodes_in_group(&"re_quan_yan"):
		if yan is Node2D and global_position.distance_to((yan as Node2D).global_position) <= RE_QUAN_BAN_JING:
			jin = true
			break
	if jin:
		if _re_quan_yuan_su <= 0.0:
			_re_quan_yuan_su = sudu
			sudu = _re_quan_yuan_su * RE_QUAN_JIA_SU
	elif _re_quan_yuan_su > 0.0:
		sudu = _re_quan_yuan_su
		_re_quan_yuan_su = 0.0


func zai_ru_ti_xing(ti: float, nei_deng: int, nei_jing_yan: int,
		ying_yang := -1.0, man_yang := false) -> void:
	# 换房恢复载荷：必须在 add_child 前调用；_ready 末尾应用，避免默认初始化覆盖成长
	# ying_yang<0 表示旧调用（无营养字段）：_ready 里 _chu_shi_ying_yang 的 roll 值原样保留
	_zai_ru_ti_xing = maxf(ti, ZUI_XIAO_TI_XING)
	_zai_ru_deng_ji = maxi(nei_deng, 1)
	_zai_ru_jing_yan = maxi(nei_jing_yan, 0)
	_zai_ru_ying_yang = ying_yang
	_zai_ru_man_yang = man_yang
	_you_zai_ru_ti_xing = true


func _chu_shi_ying_yang() -> void:
	# 出生营养值：按鱼种营养档在区间内 roll 一次；再 roll 3% 满营养（满营养取档位上限×1.33）
	# 首领（鲸鲨）固定走 3 档上沿：它本就是顶级营养，一口顶两条半
	var dang := yu_zhong.ying_yang_dang if yu_zhong != null else 1
	if shi_boss:
		dang = 3
	ying_yang_zhi = YING_YANG.roll_ying_yang(dang, randf())
	if qiang_zhi_ying_yang_shang_xian:
		ying_yang_zhi = YING_YANG.qu_jian(dang).y  # A11 加压期：取档位上沿（不强制满营养，仍留成长差异）
	# 强制满营养（A11 专线/C 脚本）或自然 3% roll 命中；换房恢复鱼由载荷覆盖，不在此重 roll
	if qiang_zhi_man_yang or YING_YANG.shi_man_yang(randf()):
		man_yang_pin = true
		ying_yang_zhi = YING_YANG.man_yang_ying_yang(dang)
	# 高营养/满营养的半隐藏信号：出生即按最终营养值刷新体色与微光
	geng_xin_ying_yang_xin_hao()
	# 埋点①：出生营养区间命中分布（提案 6 节）；换房恢复鱼不重复计，只统计新出生个体
	if not _you_zai_ru_ti_xing:
		ZhangBen.ji_mai_dian_chu_sheng(dang, man_yang_pin)


func geng_xin_ying_yang_xin_hao() -> void:
	# 半隐藏信号（提案 3.4）：营养不显数字，只给两档可学习的外部信号
	# 高营养（区间上 1/3）：体色更饱满发亮——用根节点 modulate 轻提亮（不覆盖状态染色）
	# 满营养：额外开体表微光（复用 HongGuang 叠加层做淡金色呼吸光）
	# 注意：满营养微光走 HongGuang 叠加层（_geng_xin_hong_guang 里合成），不碰 modulate，避免与状态染色冲突
	var dang := yu_zhong.ying_yang_dang if yu_zhong != null else 1
	_gao_ying_yang = man_yang_pin or YING_YANG.shi_gao_ying_yang(dang, ying_yang_zhi)


func _zou_man_yang_cheng_zhang(delta: float) -> void:
	# 满营养静默成长（提案 3.2）：每 20 秒 +0.5 级、上限 min(玩家+4, 6)、首 120 秒冻结
	# 成长直接加隐藏经验等级与体型（与玩家/NPC 进食成长共用 jia_jing_yan_nei 的曲线口径除外：
	# 这里按提案固定步长涨，不喂经验条——静默成长是独立时钟，和进食成长叠加）
	if not man_yang_pin or si_le or shi_boss:
		return
	var wan_jia_deng := 0
	var wan := get_tree().get_first_node_in_group("player")
	if wan != null:
		wan_jia_deng = int(ZhangBen.deng_ji)
	if not YING_YANG.ke_cheng_zhang(deng_ji_nei, wan_jia_deng, ZhangBen.ju_nei_shi_jian):
		return
	_man_yang_ji_shi += delta
	while _man_yang_ji_shi >= SHU_ZHI.MAN_YANG_CHENG_ZHANG_JIAN_GE:
		_man_yang_ji_shi -= SHU_ZHI.MAN_YANG_CHENG_ZHANG_JIAN_GE
		if not YING_YANG.ke_cheng_zhang(deng_ji_nei, wan_jia_deng, ZhangBen.ju_nei_shi_jian):
			break
		deng_ji_nei += 1
		tixing += SHU_ZHI.MAN_YANG_CHENG_ZHANG_MEI_CI
		gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI
		_ying_she_ti_xing()
	_geng_xin_dang_qian_fang_jian_ji_lu()


func _geng_xin_dang_qian_fang_jian_ji_lu() -> void:
	# 静默成长后把体型/隐藏等级即时回写当前房记录（雷达与换房加载读记录为权威）
	if you_yu_qun_guan_li:
		var qun := get_parent() as YuQun
		if qun != null and qun.has_method("hui_xie_ji_lu"):
			qun.hui_xie_ji_lu(self)


func _dan_zhen_dong_hua(tie: Texture2D) -> SpriteFrames:
	# 兜底：把一张静态图包成单帧 SpriteFrames，保证 AnimatedSprite2D 一定有 "you" 可播
	var kuang := SpriteFrames.new()
	kuang.add_animation(&"you")
	kuang.set_animation_speed(&"you", 1.0)
	kuang.set_animation_loop(&"you", true)
	kuang.add_frame(&"you", tie)
	return kuang


func _process(delta: float) -> void:
	if not is_inside_tree():
		return  # 场景切换时旧场景节点可能还会被 processing 一帧：不在树里不读视口
	if ZhangBen.jin_hua_dong_jie:
		return  # 进化时停（2026-11-27）：野鱼定在原地，不游不咬不成长
	# 批次34：友军窗口倒数（万鱼朝宗限时收编 / 生态霸主常驻 INF 不倒数）
	if you_jun_sheng_yu > 0.0 and you_jun_sheng_yu < 86400.0:
		you_jun_sheng_yu = maxf(0.0, you_jun_sheng_yu - delta)
		if you_jun_sheng_yu <= 0.0:
			_mu_biao = null  # 窗口结束：下帧思考回到普通 AI
	_yao_ji_leng_que = maxf(0.0, _yao_ji_leng_que - delta)
	_zou_kong_zhi(delta)  # 控制条消退 / 失控倒数
	_zou_zhuang_tai(delta)  # 六状态倒数（石化/疯狂/恐惧/魅惑/致盲/束缚）
	_zou_qiang_suan(delta)  # 酸蚀：每秒掉肉一次
	_geng_xin_neng_li(delta)  # 能力冷却/突进/冲撞/潜伏倒数
	if shi_boss:
		zou_boos_sheng_ji(delta)  # 首领随时间成长：就算被电麻/毒晕也照长
		_geng_ren_xing(delta)  # 批次 64：韧性通道节拍（霸体/易伤倒计时；未启用单位空转即回）
	else:
		_zou_fan_ying(delta)  # 普通鱼：反应延迟读秒（时间到了才记仇/逃跑）
		_zou_man_yang_cheng_zhang(delta)  # 满营养鱼静默成长：独立于 AI 状态，照常推进
	if zai_kong_zhi():
		_kong_zhi_zhong(delta)
		_geng_xin_bu_wei()
		_geng_xin_hong_guang(delta)  # 失控时照样亮红光：玩家可以放心去吃
		return
	# 失控结束：恢复本色。性能优化——已是本色就不写，避免每帧触发 CanvasItem 属性更新。
	var jing_ling := $AnimatedSprite2D as AnimatedSprite2D
	if jing_ling != null and not jing_ling.modulate.is_equal_approx(_ben_se):
		jing_ling.modulate = _ben_se  # 批次 41：区域鱼的「本色」是鱼种色调，不是纯白
	# 石化 / 束缚：完全静止——不游、不咬、不吃（受击不打断，计时走完才动）
	if you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"shu_fu"):
		$AnimatedSprite2D.modulate = Color(0.62, 0.62, 0.7)  # 石化发灰 / 束缚泛暗
		$AnimatedSprite2D.rotation = 0.0
		_geng_xin_bu_wei()
		_geng_xin_hong_guang(delta)
		return
	if _yin_shen_sheng_yu > 0.0:
		$AnimatedSprite2D.modulate.a = 0.45  # 潜伏突袭隐身：半透明
	if _gao_liang_sheng_yu > 0.0:
		$AnimatedSprite2D.modulate = Color(1.0, 0.92, 0.45)  # 声呐/猎手直觉标记：泛黄一瞬
	$AnimatedSprite2D.rotation = 0.0
	_fang_dian(delta)  # 电鳗：醒着才放电（被动能力）
	# 恐惧：朝玩家反方向逃窜（六状态之一，不受控制条影响）
	if you_zhuang_tai(&"kong_ju"):
		var wan_kong := _zhao_wan_jia()
		if wan_kong != null:
			var cha_kong := global_position - wan_kong.global_position
			if cha_kong.length_squared() > 0.001:
				_xiang(cha_kong.normalized(), delta * 1.25)
		_geng_xin_bu_wei()
		_geng_xin_hong_guang(delta)
		return
	# 魅惑：反向追随鬼火落点（不是追玩家）
	if you_zhuang_tai(&"mei_huo"):
		var cha_mei := _mei_huo_dian - global_position
		if cha_mei.length_squared() > 0.001:
			_xiang(cha_mei.normalized(), delta)
		_geng_xin_bu_wei()
		_geng_xin_hong_guang(delta)
		return
	if bei_xi != null:
		# 被吸中：朝玩家游（吸力略快于自身游速）；路自己走（设计决策 1A：NPC 自决）
		# 落点 = 玩家嘴尖（2026-11-28）：进化形态的嘴不在身体中心，吸到身体中心的鱼卡在身体里进不了嘴圈
		var xi_dian: Vector2 = bei_xi.global_position
		if bei_xi.has_method("zui_jian_dian"):
			xi_dian = bei_xi.call("zui_jian_dian")
		var cha_xi: Vector2 = xi_dian - global_position
		position = position.move_toward(xi_dian, sudu * 1.2 * delta)
		_chao_xiang(cha_xi)
	elif not ai_kai_qi:
		_you_dang(delta)  # 测试/演示用：关 AI 就是一条直线巡游的鱼
	elif shi_boss:
		_boos_xing_dong(delta)  # 首领：平时 4 处巡逻，看见玩家追 8 秒
	elif _tu_jin_sheng_yu > 0.0:
		_tu_jin(delta)  # 旗鱼突进：直线冲刺，够近就咬
	elif _chong_zhuang_sheng_yu > 0.0:
		_chong_zhuang_npc(delta)  # 直线冲撞（剑鱼穿刺/蛮力冲撞共用）：每目标一次伤害
	else:
		_si_kao_ji_shi += delta
		if _si_kao_ji_shi >= SI_KAO_JIAN_GE:
			_si_kao_ji_shi = 0.0
			_si_kao()  # 想：选目标
		_xing_dong(delta)  # 动：追、咬、吞、逃
	_geng_xin_bu_wei()  # 朝向可能变了：把嘴/致命点挪到脸侧（咬击取点要用）
	if shi_boss or yu_wang:
		_tui_kai_zhou_wei(delta)  # 首领/鱼王推挤：把挡路的 NPC 顶开（BossPengZhuangQu）
	# 以相机可视矩形为边界：相机走到哪，鱼群就在哪一屏生成/回收
	# 首领例外：它要满地图巡逻，不能被“出屏回收”删掉；鱼王同理（由 YuQun 按房间托管）
	var fan_wei := _shi_jiao_fan_wei()
	if not shi_boss and not yu_wang and not you_yu_qun_guan_li and (position.x < fan_wei.position.x - SHOU_HUI_YU_LIANG or position.x > fan_wei.end.x + SHOU_HUI_YU_LIANG):
		queue_free()  # 游出当前镜头：释放节点，避免越积越多；托管鱼改由 YuQun 按房间边界管理
	_chi_rou()
	_geng_xin_hong_guang(delta)


func _si_kao() -> void:
	# 批次 41：热泉亲和先算——游速变化与索敌解耦，两种状态互不干扰
	_re_quan_qin_he()
	# 选目标：先看逃不逃，再按“复仇 > 最大的小鱼 > 玩家”挑猎物（策划案 8.5）
	# 反应延迟里：保持原目标/原路线——被偷袭的鱼还没意识到是谁咬的，不能立刻转头
	if jiao_xue_wu_shi:
		# C 首局教学专用：影子大鱼/被咬尾巴的猎物绝不索敌，玩家可安全观察与试咬
		_mu_biao = null
		zhuang_tai = ZhuangTai.YOU_DANG
		return
	# 批次34 隐藏技（万鱼朝宗/生态霸主）：友军鱼不索敌玩家/普通鱼，只咬玩家的当前目标；
	# 玩家没咬住东西时就近挑一条敌鱼兜底；优先级压过逃跑/复仇/诱饵等一切常规索敌
	if you_jun_sheng_yu > 0.0:
		_mu_biao = _zhao_you_jun_mu_biao()
		zhuang_tai = ZhuangTai.ZHUI_ZHU if _mu_biao != null else ZhuangTai.YOU_DANG
		return
	if _fan_ying_ji_shi > 0.0:
		return
	# 疯狂：敌我不分，追最近的一条鱼（含同类与玩家）
	if you_zhuang_tai(&"feng_kuang"):
		_mu_biao = _zhao_zui_jin_ren()
		zhuang_tai = ZhuangTai.ZHUI_ZHU if _mu_biao != null else ZhuangTai.YOU_DANG
		return
	if _tao_pao_ji_shi > 0.0:
		_mu_biao = null
		zhuang_tai = ZhuangTai.TAO_PAO
		return
	# 诱饵优先于一切常规目标：气泡是主动技吐出来的“假猎物”，腐肉是咬出来的发光肉
	# 放在 gong_ji_yu_wang 之前：连不主动攻击的路人鱼也会被诱饵骗走
	var qi := _zhao_you_er_qi_pao()
	if qi != null:
		_mu_biao = qi
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		return
	var fu_rou := _zhao_fu_rou_you_er()
	if fu_rou != null:
		_mu_biao = fu_rou
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		return
	if not gong_ji_yu_wang:
		# 路人鱼不主动索敌（批次 22：饵料鱼层已删，路人鱼无啃食兜底，回巡游）
		_mu_biao = null
		zhuang_tai = ZhuangTai.YOU_DANG
		return
	# ① 复仇：咬过我的家伙，只要还在感知的 1.5 倍范围内就去找它
	# 批次25（用户拍板：NPC 也会反抗咬敌人）：玩家也算复仇目标——与 NPC 同一门槛：
	# 仇人体型 > 自身×BU_RE_DA_BEI_LV（打不过）不反咬，被咬时走逃跑（见 _ji_zhang_chou_hen）
	# 感知半径走 dang_qian_gan_zhi()：被淤泥雾罩住时复仇圈一起缩水
	if is_instance_valid(_chou_hen) \
			and not (_chou_hen is Yu and _chou_hen.yin_shen) \
			and float(_chou_hen.tixing) <= tixing * BU_RE_DA_BEI_LV \
			and global_position.distance_to(_chou_hen.global_position) <= dang_qian_gan_zhi() * 1.5:
		_mu_biao = _chou_hen
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		return
	# ② 感知范围内比自己小的鱼里，体型最大的那条（吃最划算的）
	var zui_da = null
	var zui_da_ti := -1.0
	for yu in _zhou_wei_yu():
		if yu.tixing >= tixing:
			continue
		if global_position.distance_to(yu.global_position) > dang_qian_gan_zhi():
			continue
		if yu.tixing > zui_da_ti:
			zui_da_ti = yu.tixing
			zui_da = yu
	if zui_da != null:
		_mu_biao = zui_da
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		return
	# ③ 玩家：没有体型门槛——小鱼也敢咬大玩家（小挑战）；追不追得到是另一回事
	# 批次23：NPC 对玩家仇恨 ×1.5（用户拍板：仇恨比例变高）——本作索敌无显式仇恨值，
	# 替代口径：「选玩家当目标」的感知/锁定判定圈放大 1.5 倍；复仇链（①）与同类互追（②）口径不动
	# 潜伏中的玩家看不见：不索敌（只影响感知，不影响玩家主动咬它）
	# 看玩家用 _wan_jia_gan_zhi()：淤泥隐匿（档3）与隐匿气息被动都在这里打折
	# 电感受器：一锁定玩家就通知一声——装了被动的玩家头顶亮"!"
	var wan := _zhao_wan_jia()
	if is_instance_valid(wan) and not wan.yin_shen and global_position.distance_to(wan.global_position) <= _wan_jia_gan_zhi() * CHOU_HEN_WAN_JIA_BEI_LV:
		_mu_biao = wan
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		wan.shi_fang_yu_jing()
		return
	# 批次 22：饵料层兜底已删（er_liao_yu 整链移除）——没小鱼/玩家目标就回巡游
	_mu_biao = null
	zhuang_tai = ZhuangTai.YOU_DANG


func _xing_dong(delta: float) -> void:
	if _tao_pao_ji_shi > 0.0:
		_tao_pao_ji_shi = maxf(0.0, _tao_pao_ji_shi - delta)
		_tao_pao(delta)
		return
	# 潜伏中的玩家追丢了：放弃目标，回到巡游（破隐后会重新索敌）
	if is_instance_valid(_mu_biao) and _mu_biao is Yu and _mu_biao.yin_shen:
		_mu_biao = null
	if not is_instance_valid(_mu_biao):
		_you_dang(delta)
		return
	# 诱饵气泡：游到嘴边就咬破；被咬破由气泡自己播特效（满档会炸晕咬它的鱼）
	if _mu_biao is YouErQiPao:
		var qi := _mu_biao as YouErQiPao
		var cha_qi: Vector2 = qi.global_position - global_position
		if cha_qi.length() <= _yao_ji_ju_li():
			qi.bei_yao(self)
			_mu_biao = null
			zhuang_tai = ZhuangTai.YOU_DANG
			return
		_xiang(cha_qi.normalized(), delta)
		return
	# 腐肉诱饵：游到发光的肉旁边直接吃掉，涨隐藏经验（和路过吃同一套账）
	if _mu_biao is RouKuai:
		var rou := _mu_biao as RouKuai
		var cha_rou: Vector2 = rou.global_position - global_position
		if cha_rou.length() <= _yao_ji_ju_li() and rou.ke_chi:
			jia_jing_yan_nei(rou.jing_yan)
			rou.bei_chi()
			_mu_biao = null
			zhuang_tai = ZhuangTai.YOU_DANG
			return
		_xiang(cha_rou.normalized(), delta)
		return
	# 批次 22：饵料鱼分支已删（er_liao_yu 整链移除），捕食目标只剩活鱼/腐肉/诱饵
	if _chang_shi_neng_li():
		return  # 旗鱼突进 / 剑鱼穿刺：本帧启动位移，交给专用分支
	var cha: Vector2 = _mu_biao.global_position - global_position
	var ju_li := cha.length()
	# 玩家永远不整吞：玩家是体验核心，只吃咬击的消耗（策划案 8.6.3）
	if _mu_biao is Yu:
		if ju_li <= _yao_ji_ju_li():
			_yao(_mu_biao)
		_xiang(cha.normalized(), delta)
		return
	# 够大又够近：整吞
	if ju_li <= _chi_yu_ju_li(_mu_biao) and tixing >= float(_mu_biao.tixing) * CHI_YU_BEI_LV:
		_tun_diao(_mu_biao)
		return
	# 到了咬击距离：先咬一口（没有资格门槛），再继续靠近
	if ju_li <= _yao_ji_ju_li():
		_yao(_mu_biao)
	_xiang(cha.normalized(), delta)


func _chang_shi_neng_li() -> bool:
	# 普通鱼能力起手：旗鱼突进/剑鱼穿刺返回 true（本帧不再走常规移动）
	# 金枪鱼洞察返回 false：只挂加伤，移动仍走常规追击
	# 潜伏突袭返回 false：隐身之后继续正常追击，下一口才爆发
	if _neng_li == null or _neng_li_leng_que > 0.0:
		return false
	if not is_instance_valid(_mu_biao):
		return false
	var ju := global_position.distance_to(_mu_biao.global_position)
	match _neng_li.bian_hao:
		&"ji_su_tu_jin":
			if ju > _yao_ji_ju_li() and ju <= _neng_li.ban_jing:
				_qi_dong_tu_jin()
				return true
		&"chang_mao_chuan_ci":
			if ju <= _neng_li.ban_jing:
				_qi_dong_chong_zhuang()  # 剑鱼穿刺：直线冲 + 路径穿透；数值看能力表
				return true
		&"qian_fu_tu_xi":
			if ju > _yao_ji_ju_li() and ju <= dang_qian_gan_zhi() and _yin_shen_sheng_yu <= 0.0:
				_qi_dong_yin_shen_npc()
		&"ruo_dian_dong_cha":
			# 弱点洞察：看见目标就锁定，接下来几秒咬它更痛；不改变移动，继续正常追击
			if ju <= _neng_li.ban_jing and _ruo_dian_sheng_yu <= 0.0:
				_ruo_dian_sheng_yu = maxf(0.01, _neng_li.chi_xu)
				_ruo_dian_bei_lv = maxf(1.0, _neng_li.npc_zhi())
				_neng_li_leng_que = _neng_li.npc_jian_ge if _neng_li.npc_jian_ge > 0.0 else 12.0
	return false


func _qi_dong_tu_jin() -> void:
	# 旗鱼突进：锁定目标方向，0.8 秒内以 2 倍速冲过去；冷却读能力表
	_neng_li_leng_que = _neng_li.npc_jian_ge if _neng_li.npc_jian_ge > 0.0 else 6.0
	_tu_jin_sheng_yu = maxf(0.01, _neng_li.chi_xu)
	_tu_jin_fang = (_mu_biao.global_position - global_position).normalized()
	if _tu_jin_fang == Vector2.ZERO:
		_tu_jin_fang = Vector2.RIGHT.rotated(rotation)
	_chao_xiang(_tu_jin_fang * 100.0)


func _tu_jin(delta: float) -> void:
	# 突进分支：直线位移，够近就咬（伤害仍走 _yao 的常规公式）
	if is_instance_valid(_mu_biao) and _mu_biao is Yu and _mu_biao.yin_shen:
		_tu_jin_sheng_yu = 0.0  # 目标潜伏：突进落空，回巡逻
		_mu_biao = null
		return
	position += _tu_jin_fang * sudu * maxf(1.0, _neng_li.shu_zhi) * delta
	_chao_xiang(_tu_jin_fang * 100.0)
	if is_instance_valid(_mu_biao) \
			and global_position.distance_to(_mu_biao.global_position) <= _yao_ji_ju_li():
		_yao(_mu_biao)


func _qi_dong_chong_zhuang() -> void:
	# 蛮力冲撞 / 剑鱼穿刺：锁定方向，以 fu_shu_zhi 倍速直线冲；每目标只结算一次，不整吞
	_neng_li_leng_que = _neng_li.npc_jian_ge if _neng_li.npc_jian_ge > 0.0 else 7.0
	_chong_zhuang_sheng_yu = maxf(0.01, _neng_li.chi_xu)
	_chong_zhuang_fang = (_mu_biao.global_position - global_position).normalized()
	if _chong_zhuang_fang == Vector2.ZERO:
		_chong_zhuang_fang = Vector2.RIGHT.rotated(rotation)
	_chong_zhuang_ming_zhong.clear()
	_chao_xiang(_chong_zhuang_fang * 100.0)


func _chong_zhuang_npc(delta: float) -> void:
	# 冲撞分支：直线位移 + 距离命中；伤害 ×shu_zhi，调同一套 shou_dao_yao_ji
	if is_instance_valid(_mu_biao) and _mu_biao is Yu and _mu_biao.yin_shen:
		_chong_zhuang_sheng_yu = 0.0  # 目标潜伏：冲撞落空
		_mu_biao = null
		return
	position += _chong_zhuang_fang * sudu * maxf(1.0, _neng_li.fu_shu_zhi) * delta
	_chao_xiang(_chong_zhuang_fang * 100.0)
	var mu_biao_men: Array = _zhou_wei_yu()
	var wan := _zhao_wan_jia()
	if is_instance_valid(wan) and not wan.yin_shen:
		mu_biao_men.append(wan)
	for mu in mu_biao_men:
		if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true:
			continue
		if global_position.distance_to(mu.global_position) > _yao_ji_ju_li():
			continue
		var jian: int = mu.get_instance_id()
		if _chong_zhuang_ming_zhong.has(jian):
			continue
		_chong_zhuang_ming_zhong[jian] = true
		# A2：冲撞也按目标当前体型 3% 结算
		var shou_ti := float(mu.get("tixing")) if mu.get("tixing") != null else 0.0
		var yi_ji := ZhanDou.yao_ji_shang_hai(tixing, shou_ti, zui_ba) if shou_ti > 0.0 \
				else ZhanDou.jiu_yao_ji_shang_hai(tixing, zui_ba)
		mu.call("shou_dao_yao_ji", yi_ji * _neng_li.shu_zhi, self, "shen")


func _qi_dong_yin_shen_npc() -> void:
	# 潜伏突袭：隐身 2 秒 + 下一口 ×2；冷却读表（8 秒）
	_neng_li_leng_que = _neng_li.npc_jian_ge if _neng_li.npc_jian_ge > 0.0 else 8.0
	_yin_shen_sheng_yu = maxf(0.01, _neng_li.chi_xu)
	_qian_fu_zhun_bei = true
	$AnimatedSprite2D.modulate.a = 0.45


func _jie_chu_yin_shen_npc() -> void:
	# NPC 破隐：咬中/受击/失控/到期都走这里
	if _yin_shen_sheng_yu <= 0.0 and not _qian_fu_zhun_bei:
		return
	_yin_shen_sheng_yu = 0.0
	_qian_fu_zhun_bei = false
	$AnimatedSprite2D.modulate.a = 1.0


func _geng_xin_neng_li(delta: float) -> void:
	# 能力时钟：冷却与三种持续效果一起倒数
	_neng_li_leng_que = maxf(0.0, _neng_li_leng_que - delta)
	_gao_liang_sheng_yu = maxf(0.0, _gao_liang_sheng_yu - delta)  # 声呐/猎手直觉标记到点熄灭
	if _tu_jin_sheng_yu > 0.0:
		_tu_jin_sheng_yu = maxf(0.0, _tu_jin_sheng_yu - delta)
	if _chong_zhuang_sheng_yu > 0.0:
		_chong_zhuang_sheng_yu = maxf(0.0, _chong_zhuang_sheng_yu - delta)
		if _chong_zhuang_sheng_yu <= 0.0:
			_chong_zhuang_ming_zhong.clear()
	if _yin_shen_sheng_yu > 0.0:
		_yin_shen_sheng_yu = maxf(0.0, _yin_shen_sheng_yu - delta)
		if _yin_shen_sheng_yu <= 0.0:
			_jie_chu_yin_shen_npc()
	if _ruo_dian_sheng_yu > 0.0:
		_ruo_dian_sheng_yu = maxf(0.0, _ruo_dian_sheng_yu - delta)
		if _ruo_dian_sheng_yu <= 0.0:
			_ruo_dian_bei_lv = 1.0
	if _deng_ji_sheng_yu > 0.0:
		# 玩家看穿的等级数字：到期关掉；期间每帧刷新——目标被咬小后数字跟着变
		_deng_ji_sheng_yu = maxf(0.0, _deng_ji_sheng_yu - delta)
		if _deng_ji_biao != null and _deng_ji_biao.visible:
			_deng_ji_biao.text = "Lv.%d" % int(tixing)
		if _deng_ji_sheng_yu <= 0.0 and _deng_ji_biao != null:
			_deng_ji_biao.visible = false


func _tun_diao(mu) -> void:
	# 吃 NPC 记隐藏经验（先记账再吞：经验取被吞方的鱼种分值）
	# TASK-026：首领与鱼王不可被 NPC 整吞（双保险，选目标处也会过滤）
	if mu is YuNpc and (mu.shi_boss or mu.yu_wang):
		return
	if mu is YuNpc:
		if shi_boss:
			# 首领（鲸鲨）按旧口径吃 fenzhi 经验：A 方案成长系统不覆盖 boss（A13 不变）
			jia_jing_yan_nei(int(mu.yu_zhong.fenzhi) if mu.yu_zhong != null else 1)
		else:
			# A 方案（提案 3.2）：实体互吃成长 = 吞掉对方的隐藏等级 ×0.5 级，直接加级不走 fenzhi 经验表
			jia_deng_ji_zhi_jie(YING_YANG.hu_chi_cheng_zhang_lian(mu.deng_ji_nei))
	mu.bei_chi(false, self)  # NPC 吃 NPC：不给玩家记经验（玩家没参与）；毒鱼照样毒到吃它的鱼
	_mu_biao = null
	zhuang_tai = ZhuangTai.YOU_DANG


func dang_qian_gan_zhi() -> float:
	# 有效感知半径：本体感知 × 淤泥雾系数（站在雾里就瞎）——索敌/起手/复仇圈都读这一处
	# 致盲：感知直接归零（独立状态，不受「感知最低保留 20%」保护）
	if you_zhuang_tai(&"zhi_mang"):
		return 0.0
	var xi_shu := 1.0
	for wu in get_tree().get_nodes_in_group("yu_ni_wu"):
		var yu_ni_wu := wu as YuNiWu
		if yu_ni_wu != null \
				and global_position.distance_to(yu_ni_wu.global_position) <= yu_ni_wu.ban_jing:
			xi_shu *= yu_ni_wu.gan_zhi_xi_shu
	return gan_zhi * xi_shu


func _wan_jia_gan_zhi() -> float:
	# 专门用来看玩家的感知半径：有效感知 × 雾中玩家隐匿（淤泥档3）× 隐匿气息被动
	var gan := dang_qian_gan_zhi()
	for wu in get_tree().get_nodes_in_group("yu_ni_wu"):
		var yu_ni_wu := wu as YuNiWu
		if yu_ni_wu != null and yu_ni_wu.wan_jia_yin_bi > 0.0 \
				and global_position.distance_to(yu_ni_wu.global_position) <= yu_ni_wu.ban_jing:
			gan *= yu_ni_wu.wan_jia_yin_bi
	gan *= ZhangBen.wan_jia_yin_bi_xi_shu()
	# 2026-11-09 专属技模块：隐匿类被动让玩家更晚被发现（默认 ×1，旧数值完全不变）
	var wan := _zhao_wan_jia()
	if wan != null:
		gan *= ZHUAN_SHU.wen(wan, &"gan_zhi_bei", {})
	return gan


func ding_zhu(shi_chang: float) -> void:
	# 被定身（声呐档3 / 被漩涡卷住）：拉长反应延迟——延迟里不索敌、不记仇、按原路线游
	# 复用 _fan_ying_ji_shi 通道：不新增状态，计时走完自然恢复（首领不读它，定不住是预期）
	if si_le or not is_inside_tree():
		return
	_fan_ying_ji_shi = maxf(_fan_ying_ji_shi, shi_chang)


# ---- 进化专属：六状态层 + 酸蚀 + 无视防御直伤（2026-11-06）----

func jia_zhuang_tai(ming: StringName, shi_chang: float, mu_dian := Vector2.ZERO) -> bool:
	# 六状态统一入口：直接生效 X 秒、不进控制条、受击不打断
	# boss（敌方鲸鲨/机器船）免疫全部六种；玩家鲸鲨是本类之外的玩家节点，不免疫
	if si_le or not is_inside_tree():
		return false
	if shi_boss:
		return false
	if shi_chang <= 0.0 or not ZHUANG_TAI_MING.has(ming):
		return false
	_zhuang_tai_sheng_yu[ming] = maxf(float(_zhuang_tai_sheng_yu.get(ming, 0.0)), shi_chang)
	if ming == &"mei_huo":
		_mei_huo_dian = mu_dian
	if ming == &"zhi_mang":
		_mu_biao = null  # 致盲瞬间丢失目标：要重新感知才能再锁定
	# v2 状态光环：挂头顶、随目标体型；寿命取施加时长（循环资源默认寿命会提前淡出）
	TeXiaoKu.gua_zhuang_tai(ming, self, 1.2, {"chi_xu": shi_chang})
	return true


func you_zhuang_tai(ming: StringName) -> bool:
	# 是否处于某状态：索敌/行动/测试统一读它
	return float(_zhuang_tai_sheng_yu.get(ming, 0.0)) > 0.0


func she_you_jun(miao: float) -> void:
	# 批次34：变友军——不索敌玩家/普通鱼，只咬玩家的当前目标（万鱼朝宗/生态霸主共用）。
	# 收编瞬间清仇+放弃咬玩家的目标，不然转身就咬玩家；反应延迟一并清掉（收编同帧就能咬新目标）
	if si_le:
		return
	you_jun_sheng_yu = maxf(you_jun_sheng_yu, miao)
	_chou_hen = null
	_dai_chou_hen = null
	_fan_ying_ji_shi = 0.0
	if _mu_biao is Yu:
		_mu_biao = null


func _shen_yuan_jian_su_bei() -> float:
	# 批次34 隐藏被动：深渊凝视——标记内（玩家每帧刷新，400ms 自过期）速度 ×0.7
	if has_meta(&"shen_yuan_jian_su") and Time.get_ticks_msec() <= int(get_meta(&"shen_yuan_jian_su")):
		return 0.7
	return 1.0


func _zhao_you_jun_mu_biao():
	# 友军的目标：优先玩家的咬击目标（万鱼朝宗/生态霸主「攻击你当前目标」）；
	# 目标是船/是友军/玩家没咬住任何东西时，就近挑一条敌鱼兜底（感知 ×1.5 圈，不含首领）
	var wan := _zhao_wan_jia()
	if wan != null and is_instance_valid(wan) and wan.has_method("_yao_ji_mu_biao"):
		var wan_mu = wan.call("_yao_ji_mu_biao")
		if wan_mu != null and is_instance_valid(wan_mu) and wan_mu is YuNpc \
				and wan_mu != self and not bool(wan_mu.get("si_le")) \
				and not float(wan_mu.get("you_jun_sheng_yu") or 0.0) > 0.0:
			return wan_mu
	var zui_jin: Node2D = null
	var zui_jin_ju := INF
	for yu in _zhou_wei_yu():
		if yu == self or float(yu.get("you_jun_sheng_yu") or 0.0) > 0.0 or bool(yu.get("shi_boss")):
			continue
		var ju := global_position.distance_to(yu.global_position)
		if ju <= dang_qian_gan_zhi() * 1.5 and ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = yu
	return zui_jin


func zhuang_tai_sheng_yu(ming: StringName) -> float:
	# 状态剩余秒数：0 = 不在该状态
	return float(_zhuang_tai_sheng_yu.get(ming, 0.0))


func _zou_zhuang_tai(delta: float) -> void:
	# 六状态倒数：归零即移除；同类再施加取更长的那个，不叠成两条
	if _zhuang_tai_sheng_yu.is_empty():
		return
	var guo_qi: Array[StringName] = []
	for ming in _zhuang_tai_sheng_yu:
		var sheng := maxf(0.0, float(_zhuang_tai_sheng_yu[ming]) - delta)
		_zhuang_tai_sheng_yu[ming] = sheng
		if sheng <= 0.0:
			guo_qi.append(ming)
	for ming in guo_qi:
		_zhuang_tai_sheng_yu.erase(ming)
		TeXiaoKu.xia_zhuang_tai(ming, self)  # 状态结束：头顶光环跟着撤（不留在鱼头上）


func _zhao_zui_jin_ren():
	# 疯狂用：最近的「任何鱼」——同类与玩家都算，敌我不分
	var zui = null
	var zui_ju := INF
	for yu in _zhou_wei_yu():
		if yu == null or yu.si_le:
			continue
		var ju := global_position.distance_to(yu.global_position)
		if ju < zui_ju:
			zui_ju = ju
			zui = yu
	var wan := _zhao_wan_jia()
	if wan != null:
		var ju_wan := global_position.distance_to(wan.global_position)
		if ju_wan < zui_ju:
			zui = wan
	return zui


func jia_qiang_suan(shi_chang: float, mei_miao: float, bei_yao := true) -> bool:
	# 酸蚀（强酸喷吐）：持续 X 秒，每秒掉 mei_miao 级体型；期间被咬掉肉 ×2
	# 不走六状态：它可以作用在 boss 身上（boss 只免疫六种即时控制）
	# bei_yao=false：共生海葵的毒雾只掉肉+毒晕，不触发「被咬 ×2」的强酸配套弱点
	if si_le or not is_inside_tree():
		return false
	if shi_chang <= 0.0 or mei_miao <= 0.0:
		return false
	_qiang_suan_sheng_yu = maxf(_qiang_suan_sheng_yu, shi_chang)
	_qiang_suan_mei_miao = maxf(_qiang_suan_mei_miao, mei_miao)
	_qiang_suan_bei_yao = _qiang_suan_bei_yao or bei_yao
	return true


func qiang_suan_sheng_yu() -> float:
	# 酸蚀剩余读数：测试与表现层用
	return _qiang_suan_sheng_yu


func _zou_qiang_suan(delta: float) -> void:
	# 酸蚀节拍：满 1 秒掉一次肉（掉出的肉块玩家/NPC 都能捡）
	if _qiang_suan_sheng_yu <= 0.0:
		return
	_qiang_suan_ji_shi += delta
	while _qiang_suan_ji_shi >= 1.0 and _qiang_suan_sheng_yu > 0.0:
		_qiang_suan_ji_shi -= 1.0
		_qiang_suan_sheng_yu = maxf(0.0, _qiang_suan_sheng_yu - 1.0)
		var diao := minf(_qiang_suan_mei_miao, tixing - ZUI_XIAO_TI_XING)
		if diao > 0.0:
			tixing -= diao
			_ying_she_ti_xing()
			diao_rou(1, diao)  # 掉肉走现有流程：肉块会掉出来（批次 12：连咬零特效，白闪已删）
	if _qiang_suan_sheng_yu <= 0.0:
		_qiang_suan_mei_miao = 0.0
		_qiang_suan_ji_shi = 0.0
		_qiang_suan_bei_yao = false


func shou_zhi_jie_shang(liang: float) -> void:
	# 无视防御直伤（超压水刀/空间裂缝/等离子齐射）：直扣当前体型，
	# 不经过 shou_dao_yao_ji——跳过减伤/反甲/反毒/记仇，只保留首领败退判定
	if si_le or not is_inside_tree() or liang <= 0.0:
		return
	_jie_chu_yin_shen_npc()
	tixing = maxf(ZUI_XIAO_TI_XING, tixing - liang)
	_ying_she_ti_xing()  # 批次 12：连咬零特效，直伤白闪已删
	if shi_boss and tixing <= _boos_bai_ti_xian():
		_bei_ji_bai()
	else:
		_jian_cha_yu_wang_bai_tui(null)  # TASK-026：直伤也可能把鱼王打到残血


func shi_fang_gao_liang(shi_chang: float) -> void:
	# 被声呐/猎手直觉标记：本体泛黄一小会儿（纯表现：告诉玩家“这条鱼在感知里”）
	if si_le:
		return
	_gao_liang_sheng_yu = maxf(_gao_liang_sheng_yu, shi_chang)


func diao_rou(shu: int, mei_kuai_ti_xing := MEI_KUAI_ROU_TI_XING,
		fu_rou_sheng_yu := 0.0, xi_yin_ban_jing := 0.0) -> void:
	# 被玩家的撕裂齿咬掉肉：往四周随机方向弹出去（镜像玩家版 diao_rou；NPC 互咬不掉肉）
	# fu_rou_sheng_yu/xi_yin_ban_jing 只给「腐肉诱饵」用：>0 时这块肉会发光并吸引附近的鱼
	if si_le:
		return
	for i in range(shu):
		var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
		rou.ti_xing_liang = mei_kuai_ti_xing  # 每块肉携带的体型量：玩家吃回来时 ÷1.5
		rou.fu_rou_you_er_sheng_yu = fu_rou_sheng_yu
		rou.xi_yin_ban_jing = xi_yin_ban_jing
		var jiao := randf_range(0.0, TAU)
		rou.position = position + Vector2(cos(jiao), sin(jiao)) * randf_range(46.0, 58.0)
		rou.position.x = clampf(rou.position.x, 40.0 - Yu.WAI_HAI_HUO_DONG_BAN_JING, Yu.DI_TU_DA_XIAO.x - 40.0 + Yu.WAI_HAI_HUO_DONG_BAN_JING)
		rou.position.y = clampf(rou.position.y, 40.0 - Yu.WAI_HAI_HUO_DONG_BAN_JING, Yu.DI_TU_DA_XIAO.y - 40.0 + Yu.WAI_HAI_HUO_DONG_BAN_JING)
		# 咬击信号可能来自物理帧：直接 add_child(Area2D) 会报状态错误，必须推迟到空闲帧
		if Engine.is_in_physics_frame():
			get_parent().add_child.call_deferred(rou)
		else:
			get_parent().add_child(rou)


static func boos_yao_shang_hai(shou_ti: float, zui_ba: float, gong_ti := -1.0) -> float:
	# 首领“咬中”玩家一口的伤害：A2 的 3% × 嘴巴 × 15 倍痛感（boss 口径唯一出口，测试可直算）
	# TASK-019：可选第三参传入攻击者（首领）当前体型；按「目标体型、攻击者体型」取小结算。
	# 这样小体型 Boss 咬大体型玩家时，不会再按玩家的大体型咬出 90%；两参旧调用保持原结果。
	var you_xiao_ti_xing := shou_ti
	if gong_ti > 0.0:
		you_xiao_ti_xing = minf(shou_ti, gong_ti)
	return ZhanDou.yao_ji_shang_hai(0.0, you_xiao_ti_xing, zui_ba) * BOOS_YAO_SHANG_HAI_BEI


func _boos_kou_shang(shou_ti: float) -> float:
	# 首领咬玩家一口的倍率出口（批次 37 开口子）：鲸鲨沿用 ×15（90%/口）；乌贼覆写为 25%/口档
	return boos_yao_shang_hai(shou_ti, zui_ba, tixing)


func _boos_bai_ti_xian() -> float:
	# 首领败退阈值（批次 37 开口子）：鲸鲨按绝对体型 2.0；血池型 boss（乌贼）覆写为血池比例
	return ZhangBen.BOOS_BAI_TI_XING


func peng_zhuang_shang_bei() -> float:
	# 首领身体碰撞伤倍率出口（批次 37 开口子）：鲸鲨 18%/蹭；乌贼覆写为中档 9%/蹭
	return BOOS_PENG_ZHUANG_HAI_BEI


func _yao(mu) -> void:
	if _yao_ji_leng_que > 0.0:
		return
	_yao_ji_leng_que = YAO_JI_LENG_QUE
	_bo_gong_ji()  # 咬中同帧播 4 帧咬击动画：有素材的鱼种才播，没有就沿用游动帧
	# A2：NPC 咬击同样按目标当前体型 3% 结算（玩家/NPC 一视同仁）
	var shou_ti := float(mu.get("tixing")) if mu.get("tixing") != null else 0.0
	var shang_hai := ZhanDou.yao_ji_shang_hai(tixing, shou_ti, zui_ba) if shou_ti > 0.0 \
			else ZhanDou.jiu_yao_ji_shang_hai(tixing, zui_ba)
	# 批次22：NPC 伤害随体型等比成长（用户拍板）——A2 口径伤害只认「目标当前体型」，
	# 大鱼小鱼咬人一样疼。这里在结算点乘「当前体型 / 出场基准体型(tixing_chu_shi)」，
	# 同一条鱼长得越大咬得越疼；×0.5 封底防被咬瘦的幼鱼彻底打不出伤害。
	# 基准表（ZhanDou / SHU_ZHI 的 3% 系数）不动，只乘结算比值；
	# 批次25：boss 咬伤并入 NPC 口径——同样乘「当前体型/出场体型」比值（×0.5 封底，基准=出场体型），
	# 不再豁免；突出项：boss 咬玩家保留 ×15 倍率（BOOS_YAO_SHANG_HAI_BEI）
	shang_hai *= maxf(tixing / maxf(tixing_chu_shi, 0.0001), 0.5)
	# 首领咬玩家走 boss 口径：突出项：×15 倍率（2026-11-10 难度修正：一口 90%，普通鱼保持 A2 的 3%）
	if shi_boss and mu is Yu:
		shang_hai = _boos_kou_shang(shou_ti) \
				* maxf(tixing / maxf(tixing_chu_shi, 0.0001), 0.5)
	if _qian_fu_zhun_bei:
		shang_hai *= _neng_li.shu_zhi  # 潜伏突袭：下一口 ×2
		_jie_chu_yin_shen_npc()
	if _ruo_dian_sheng_yu > 0.0:
		shang_hai *= _ruo_dian_bei_lv  # 弱点洞察：锁定期间咬得更痛
	# 传来源：玩家毒棘护体 / NPC 蓑鲉反毒都靠它判断“谁咬了我”
	if mu is Yu:
		YinXiang.fang(&"yao", -4.0)  # 咬到玩家才出声：NPC 互咬一屏会太吵
	mu.shou_dao_yao_ji(shang_hai, self)


func _bo_gong_ji() -> void:
	# 咬击动画：临时把本体 SpriteFrames 换成 gong 四帧，播完切回 you
	# 攻击帧只有 0.4 秒（4 帧 @10fps）；用代次 _gong_ci 防止连咬时旧计时器把新动画打断
	if yu_zhong == null or yu_zhong.gong_ji_dong_hua == null:
		return
	var ti: AnimatedSprite2D = $AnimatedSprite2D
	_gong_ci += 1
	var ci := _gong_ci
	_zai_gong_ji = true
	ti.sprite_frames = yu_zhong.gong_ji_dong_hua
	ti.play(&"gong")
	# 攻击帧画布内容宽与游动帧不一致：等比补偿精灵缩放，咬一口不再瞬间变大/变小
	# 补偿比 = 攻击帧因子 ÷ 游动帧因子（= 游动内容宽 ÷ 攻击内容宽）；只动精灵层，根 scale/碰撞不受影响
	var gong_bi := TiXingGuiYi.xing_xiang_bi(yu_zhong.gong_ji_dong_hua, &"gong")
	var you_bi := TiXingGuiYi.xing_xiang_bi(yu_zhong.dong_hua, &"you")
	ti.scale = Vector2.ONE * (gong_bi / maxf(you_bi, 0.0001)) if you_bi > 0.0 else Vector2.ONE
	if _hong_guang != null:
		_hong_guang.visible = false
	await get_tree().create_timer(0.4).timeout
	if not is_instance_valid(self) or ci != _gong_ci:
		return
	_zai_gong_ji = false
	ti.scale = Vector2.ONE  # 攻击帧补偿缩放还原
	if yu_zhong != null and yu_zhong.dong_hua != null:
		ti.sprite_frames = yu_zhong.dong_hua
		ti.play(&"you")


func xian_shi_deng_ji(shi_chang: float) -> void:
	# 弱点洞察：头顶亮出等级数字（纯表现，不参与判定）
	_deng_ji_sheng_yu = maxf(_deng_ji_sheng_yu, shi_chang)
	if _deng_ji_biao == null:
		_deng_ji_biao = Label.new()
		_deng_ji_biao.position = Vector2(-26.0, -124.0)
		_deng_ji_biao.add_theme_font_size_override("font_size", 24)
		_deng_ji_biao.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		add_child(_deng_ji_biao)
	_deng_ji_biao.text = "Lv.%d" % int(tixing)
	_deng_ji_biao.visible = true


func _xiang(fang: Vector2, delta: float) -> void:
	# 朝目标直线游；带 0.05 死区，纯上下追时不会反复转头
	if fang == Vector2.ZERO:
		return
	position += fang * sudu * ZHUI_GAN_JIA_SU * _feng_xi_bei(fang) * _shen_yuan_jian_su_bei() * delta
	if absf(fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fang.x < 0.0


func _you_dang(delta: float) -> void:
	position.x += fangxiang * sudu * _feng_xi_bei(Vector2(fangxiang, 0.0)) * _shen_yuan_jian_su_bei() * delta
	$AnimatedSprite2D.flip_h = fangxiang < 0.0  # 贴图默认朝右，向左游时翻转


func _feng_xi_bei(fang := Vector2.ZERO) -> float:
	# 唤风：玩家展开骨帆期间，顺流 NPC 加速 30%、逆流 -25%；首领/鱼王不吃洋流（洋流是玩家的场地技）
	if shi_boss or yu_wang:
		return 1.0
	var wan := _zhao_wan_jia()
	if wan == null or not wan.has_method("zhuan_shu_feng_xi_shu"):
		return 1.0
	return wan.zhuan_shu_feng_xi_shu(self, fang)


func jia_jing_yan_nei(fen: int) -> void:
	# NPC 隐藏经验条（v0.4）：吃东西涨经验，涨满升级 = 体型 +1（视觉变大，顺带回 1 点血——
	# 单值模型下「变大」与「不回血」不可兼得，拍板取变大：大鱼变强即压迫感）
	# deng_ji_nei 只涨不降：被咬掉 tixing 不倒扣经验进度（隐藏成长永不回退）
	# TASK-026：隐藏等级 10 级晋升鱼王；每房名额上限 2，满员停在 9 级保留溢出经验
	if fen <= 0:
		return
	if YU_WANG_QI_YONG and deng_ji_nei >= YU_WANG_DENG_JI and not yu_wang and not shi_boss:
		_geng_xin_yu_wang_zhuang_tai()  # 直接摆出的高等级鱼：先恢复身份（不加 +2）
	jing_yan_nei += fen
	var bao_xian := 0
	while jing_yan_nei >= _sheng_ji_yu_zhi() and bao_xian < 32:  # while：鲸鲨一口吞一群可能连升
		var xia_yi := deng_ji_nei + 1
		if YU_WANG_QI_YONG and xia_yi >= YU_WANG_DENG_JI and deng_ji_nei < YU_WANG_DENG_JI \
				and _yu_wang_ming_e_man():
			break  # 名额满：停在 9 级，经验留着；鱼王败退腾出名额后下一口自然晋升
		jing_yan_nei -= _sheng_ji_yu_zhi()
		deng_ji_nei = xia_yi
		tixing += 1.0
		if YU_WANG_QI_YONG and xia_yi >= YU_WANG_DENG_JI and not yu_wang and not shi_boss:
			_jin_sheng_yu_wang()
		gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI  # A10：感知随体型同步长大
		_ying_she_ti_xing()
		bao_xian += 1
	if yu_wang:
		_hui_xie_dang_qian_fang_jian()  # 晋升后立即回写：同帧名额统计以记录为准


func jia_deng_ji_zhi_jie(ji_shu: float) -> void:
	# A 方案 NPC 成长（提案 3.2）：按「级」直接成长，不走 fenzhi 经验表。
	# 互吃吞掉对方 +对方等级×0.5 级（小数累积，满 1 级进位）；批次 22 起饵料 +0.2 来源已随饵料鱼层删除。
	# 升级副作用（鱼王名额/晋升/感知/缩放/回写）与经验表口径一致，避免两套曲线。
	if ji_shu <= 0.0 or shi_boss:
		return
	_deng_ji_yu_liang += ji_shu
	while _deng_ji_yu_liang >= 1.0:
		var xia_yi := deng_ji_nei + 1
		if YU_WANG_QI_YONG and xia_yi >= YU_WANG_DENG_JI and deng_ji_nei < YU_WANG_DENG_JI \
				and _yu_wang_ming_e_man():
			break  # 鱼王名额满：余量留着，腾位后下一口自然晋升
		_deng_ji_yu_liang -= 1.0
		deng_ji_nei = xia_yi
		tixing += 1.0
		if YU_WANG_QI_YONG and xia_yi >= YU_WANG_DENG_JI and not yu_wang and not shi_boss:
			_jin_sheng_yu_wang()
		gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI
		_ying_she_ti_xing()
	if yu_wang and ji_shu > 0.0:
		_hui_xie_dang_qian_fang_jian()


func _yu_wang_ming_e_man() -> bool:
	# 每房名额：父节点是 YuQun 时以九房记录为权威；裸夹具（测试）退回 yu_wang 组统计
	var qun := get_parent() as YuQun
	if qun != null and qun.has_method("yu_wang_shu"):
		return qun.yu_wang_shu() >= YU_WANG_MEI_FANG_SHANG_XIAN
	var shu := 0
	for y in get_tree().get_nodes_in_group("yu_wang"):
		if y is YuNpc and not y.si_le and y != self:
			shu += 1
	return shu >= YU_WANG_MEI_FANG_SHANG_XIAN


func _jin_sheng_yu_wang() -> void:
	# 晋升：+2 体型、开推挤层、入组、隐藏红光；立即回写当前房记录
	if yu_wang or shi_boss or not YU_WANG_QI_YONG:
		return
	yu_wang = true
	tixing += YU_WANG_TI_XING_JIA
	gan_zhi = tixing * SHU_ZHI.NPC_GAN_ZHI_MEI_TI
	_ying_she_ti_xing()
	add_to_group("yu_wang")
	var tui := $BossPengZhuangQu as Area2D
	if tui != null:
		tui.monitoring = true
	if _hong_guang != null:
		_hong_guang.visible = false
	_hui_xie_dang_qian_fang_jian()


func _geng_xin_yu_wang_zhuang_tai() -> void:
	# 换房恢复/直接摆鱼：隐藏等级 ≥10 的鱼恢复鱼王身份（载荷 ti 已含 +2，这里不再加）
	# 名额在晋升时已核过；恢复只认记录事实，不重复占位
	if yu_wang or shi_boss or not YU_WANG_QI_YONG:
		return
	if deng_ji_nei < YU_WANG_DENG_JI:
		return
	yu_wang = true
	add_to_group("yu_wang")
	var tui := $BossPengZhuangQu as Area2D
	if tui != null:
		tui.monitoring = true


func she_jing_ying_shen_fen() -> void:
	# 批次 54（区域精英巢）：外部强化注入口——按鱼王晋升口径把这条鱼置为「区域精英」：
	# 不可整吞（bei_chi/chi_diao 双闸）+ 被咬不逃跑锁仇反咬 + 残血败退（给肉给经验）。
	# 只置身份位，不走晋升 +2：体型/游速等强化数值由巢穴经 zai_ru_ti_xing 载荷与 sudu 注入。
	# 必须在 add_child 之后调用（需要 BossPengZhuangQu 就位）
	if yu_wang or shi_boss or si_le:
		return
	yu_wang = true
	add_to_group("yu_wang")
	var tui := $BossPengZhuangQu as Area2D
	if tui != null:
		tui.monitoring = true


func _hui_xie_dang_qian_fang_jian() -> void:
	# 鱼王晋升后立即把体型/隐藏等级写回当前房记录：名额统计不能等下一帧同步
	var qun := get_parent() as YuQun
	if qun != null and qun.has_method("hui_xie_ji_lu"):
		qun.hui_xie_ji_lu(self)


func _jian_cha_yu_wang_bai_tui(lai_yuan = null) -> void:
	# 所有直伤入口（咬击/技能）扣完体型后统一检查：鱼王残血 → 败退
	if not yu_wang or si_le:
		return
	if tixing <= YU_WANG_BAI_TUI_TI_XING:
		_yu_wang_bai_tui(lai_yuan)


func _yu_wang_bai_tui(lai_yuan = null) -> void:
	# 鱼王败退：先掉 3 块大肉、给玩家 2 倍鱼种经验，再静默消失
	# 绝不 emit bei_ji_bai（那是鲸鲨/首领早开战的专属信号）
	if si_le or not yu_wang:
		return
	diao_rou(3, YU_WANG_DA_ROU_TI_XING)
	var wan = lai_yuan
	if wan == null or not is_instance_valid(wan) or not wan.is_in_group("player"):
		wan = _zhao_wan_jia()
	if wan != null and is_instance_valid(wan) and wan.is_in_group("player") and yu_zhong != null:
		ZhangBen.jia_jing_yan(int(yu_zhong.fenzhi) * 2)
	si_le = true
	set_process(false)
	TeXiaoKu.bo_fan_kui(&"bei_yao_si", get_parent(), global_position, self)  # 鱼王败退：暗红消散
	if _hong_guang != null:
		_hong_guang.visible = false
	var bu_jian := create_tween()
	bu_jian.set_parallel(true)
	bu_jian.tween_property(self, "modulate:a", 0.0, 0.6)
	bu_jian.tween_property(self, "scale", scale * 0.6, 0.6)
	bu_jian.chain().tween_callback(queue_free)


func _sheng_ji_yu_zhi() -> int:
	# 升级阈值：读与玩家同一张 sheng_ji_biao.tres（10 × 1.2^等级），按自己的隐藏等级算。
	# 不调 ZhangBen.dangqian_yuzhi()——账本曲线读玩家的 deng_ji 且有状态，NPC 借它会污染玩家账本
	return ceili(SHENG_JI_BIAO.ji_chu * pow(SHENG_JI_BIAO.zeng_zhang, maxi(deng_ji_nei, 0)))


func zou_boos_sheng_ji(delta: float) -> void:
	# 首领随时间升级：每 BOOS_SHENG_JI_JIAN_GE 秒，体型 +BOOS_MEI_CI_JIA_DENG_JI
	# 体型=血量：升级同时回血——越拖越硬，逼玩家早点去祭坛挑战（用户可调上面两个常量）
	if not shi_boss:
		return
	_boos_sheng_ji_ji_shi += delta
	while _boos_sheng_ji_ji_shi >= BOOS_SHENG_JI_JIAN_GE:
		_boos_sheng_ji_ji_shi -= BOOS_SHENG_JI_JIAN_GE
		tixing += BOOS_MEI_CI_JIA_DENG_JI
		_ying_she_ti_xing()


# ---------- 批次 64：Boss 韧性通道（磨血积攒 → 霸体减伤压迫 → 易伤爆发输出，循环直至击杀） ----------


func _ren_xing_qi_yong() -> bool:
	# 韧性通道启用口：只接大王乌贼/深渊利维坦（两个 boss 脚本覆写返回 true）；
	# 鲸鲨/机械船/普通 NPC/鱼王一律不启用——韧性条与三段节奏只属于两场 boss 战
	return false


func ren_xing_man_zhi() -> float:
	# 韧性阈值：出场血池 ×REN_XING_MAN_BI 的玩家伤害积满（百分比口径，boss 生成公式缩放自动生效）
	return maxf(tixing_chu_shi, 1.0) * REN_XING_MAN_BI


func ren_xing_su_bei() -> float:
	# 霸体压迫：追击移速 ×BA_TI_SU_BEI（只读倍率，不写 sudu 本体，避免与狂暴/热泉存还原型倍率互踩）
	return BA_TI_SU_BEI if ren_xing_zhuang_tai == 1 else 1.0


func _ren_xing_cd_jia() -> float:
	# 霸体压迫：技能冷却恢复 ×BA_TI_CD_BEI（乌贼三招/利维坦冲撞尾扫共用这一个加速口）
	return BA_TI_CD_BEI if ren_xing_zhuang_tai == 1 else 1.0


func _geng_ren_xing(delta: float) -> void:
	# 韧性通道节拍：霸体/易伤倒计时（由 _process 的 shi_boss 分支驱动；未启用单位空转即回）
	if not _ren_xing_qi_yong() or si_le:
		return
	if ren_xing_zhuang_tai == 1:
		_ba_ti_sheng_yu = maxf(_ba_ti_sheng_yu - delta, 0.0)
		if _ba_ti_sheng_yu <= 0.0:
			_jin_ru_yi_shang()  # 霸体走完：自动破韧，开易伤爆发窗
	elif ren_xing_zhuang_tai == 2:
		_yi_shang_sheng_yu = maxf(_yi_shang_sheng_yu - delta, 0.0)
		if _yi_shang_sheng_yu <= 0.0:
			_jin_ru_mo_xue()  # 易伤走完：回磨血，韧性从零再攒


func _jin_ru_ba_ti() -> void:
	# 韧性积满：进霸体——减伤 70% + 追击提速 + 出招加速（压迫期，硬磨是亏的，节奏交给易伤窗口）
	ren_xing_zhuang_tai = 1
	_ba_ti_sheng_yu = BA_TI_MIAO
	ren_xing = 0.0
	ren_xing_bian_hua.emit(1)


func _jin_ru_yi_shang() -> void:
	# 霸体结束：进易伤——受伤 +50%，玩家有明确的爆发输出期
	ren_xing_zhuang_tai = 2
	_yi_shang_sheng_yu = YI_SHANG_MIAO
	ren_xing_bian_hua.emit(2)


func _jin_ru_mo_xue() -> void:
	# 易伤结束：回磨血态，韧性清零重新积攒（三段节奏循环直至击杀）
	ren_xing_zhuang_tai = 0
	ren_xing = 0.0
	ren_xing_bian_hua.emit(0)


func _jian_ren_xing_tiao() -> void:
	# 韧性条：程序绘制（风格对齐利维坦 BossXueTiao）；挂在启用 boss 身上——无 boss 战自然不显示
	var tiao := RenXingTiao.new()
	tiao.mu_biao = self
	tiao.top_level = true  # 脱离体型缩放：boss 变大条不跟着糊
	tiao.z_index = 95
	_ren_xing_tiao = tiao
	add_child(tiao)


func _tui_kai_zhou_wei(delta: float) -> void:
	# 首领推挤层：BossPengZhuangQu 只开在首领身上，把重叠的 NPC 沿远离方向挤出去
	# NPC 是纯 Node2D、没有物理刚体——这里直接改对方位置，效果等价于“被大鲸鲨顶开”
	var tui_qu := $BossPengZhuangQu as Area2D
	if not tui_qu.monitoring:
		return  # 测试可能先 add_child 再设 shi_boss：_ready 时监控已按旧值关闭，查重叠会刷 ERROR
	for qu in tui_qu.get_overlapping_areas():
		var yu := qu.get_parent() as YuNpc
		if yu == null or yu == self or yu.si_le:
			continue
		var cha := yu.global_position - global_position
		if cha.length_squared() < 0.001:
			cha = Vector2.RIGHT.rotated(randf() * TAU)  # 完全重叠：随机方向挤开，避免除零
		yu.tui_kai(cha.normalized(), BOOS_TUI_SU_DU * delta)


func tui_kai(fang: Vector2, ju_li: float) -> void:
	# 被首领顶开：位移一小段；不打断 AI，鱼会继续按自己的目标游
	if si_le or not is_inside_tree():
		return
	position += fang * ju_li


func _tun_shen_bian_yu(delta: float) -> void:
	# 首领同食（v0.4）：巨口吞入不分玩家与 NPC——巡游/追击路上碰到吃得下的小鱼照吞。
	# 节流 0.3 秒查一次（组扫描 O(n)，不逐帧扫）；吞不掉的交给推挤层顶开，两不误。
	# 失控中不吞（电麻/毒晕的鲸鲨嘴张不开）：_process 的失控分支提前 return，走不到这里
	_tun_shi_ji_shi += delta
	if _tun_shi_ji_shi < TUN_SHI_JIAN_GE:
		return
	_tun_shi_ji_shi = 0.0
	for mu in _zhou_wei_yu():
		if mu.si_le:
			continue
		if global_position.distance_to(mu.global_position) > _chi_yu_ju_li(mu):
			continue
		if tixing < float(mu.tixing) * CHI_YU_BEI_LV:
			continue  # 吞不动的大鱼：留给推挤层顶开
		_tun_diao(mu)  # 吃 NPC 管道现成：隐藏经验自动挂上


func zai_xian_ding_qu(dian: Vector2) -> bool:
	# 首领房限制：true = 允许在该点索敌/追击；空矩形（size=0）表示不限制，普通鱼与旧夹具照旧
	return xian_ding_qu.size == Vector2.ZERO or xian_ding_qu.has_point(dian)


func _boos_xing_dong(delta: float) -> void:
	# 首领两态：玩家在感知/战斗范围内 → 持续优先追击；平时在 4 个巡逻点之间游荡
	# 同食两态都吃（策划案：巡游路上碰到的小鱼照吞不误）
	# TASK-021：只在本房间内索敌/追击——玩家不在首领房就安心巡逻，禁止跨房贴脸
	# 批次25：仇恨玩家持续优先（用户拍板：boss 永远记得玩家）——「看见玩家追 8 秒 + 追后冷却」
	# 整删；玩家离开房间/感知范围回巡逻，回来立刻续追，不设冷却、不重置目标
	_tun_shen_bian_yu(delta)
	var wan := _zhao_wan_jia()
	if is_instance_valid(wan) and wan.yin_shen:
		# 潜伏中的玩家：首领也看不见——回巡逻（潜伏是首领战的脱战手段，破隐后立刻续追）
		wan = null
	var wan_zai_qu := is_instance_valid(wan) and zai_xian_ding_qu(wan.global_position)
	if wan_zai_qu and global_position.distance_to(wan.global_position) <= _wan_jia_gan_zhi():
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		_boos_zhui_ji(wan, delta)
		return
	zhuang_tai = ZhuangTai.YOU_DANG  # 玩家不在房内/感知范围：回巡逻（目标不重置，回来立刻续追）
	_boos_xun_luo(delta)


func _boos_zhui_ji(wan, delta: float) -> void:
	# 追玩家：直线压过去，够得着就咬（复用普通鱼的咬击入口，伤害按首领体型算）
	if wan == null or not is_instance_valid(wan):
		return
	var cha: Vector2 = wan.global_position - global_position
	if cha.length() > 1.0:
		position += cha.normalized() * BOOS_ZHUI_JI_SU_DU * ren_xing_su_bei() * delta  # 批次 64：霸体压迫——追击提速 ×1.3
		_chao_xiang(cha)
	# TASK-021：追击位移夹在首领房内（四周留 8px），防止贴边抖动/越界
	if xian_ding_qu.size != Vector2.ZERO:
		position.x = clampf(position.x, xian_ding_qu.position.x + 8.0, xian_ding_qu.end.x - 8.0)
		position.y = clampf(position.y, xian_ding_qu.position.y + 8.0, xian_ding_qu.end.y - 8.0)
	if _neng_yao_dao(wan):
		_yao(wan)


func _neng_yao_dao(mu: Node2D) -> bool:
	# 咬到判定的唯一口径：本体判定圈 + 目标自己的咬击圈。玩家能咬首领的边缘，首领也能咬到玩家。
	# 旧版只比本体圈（85px）对玩家咬圈边缘（≈111px）——中间那条 26px “安全带”就是白嫖的根因
	var ban_jing := _yao_ji_ju_li()
	if mu is Yu:
		ban_jing += mu.yao_ji_ban_jing()
	return global_position.distance_to(mu.global_position) <= ban_jing


func _boos_xun_luo(delta: float) -> void:
	# 巡逻：朝当前点游，到了停几秒，再换下一个点（循环）
	if xun_luo_dian.is_empty():
		_you_dang(delta)  # 没设巡逻点：退回普通直线巡游（测试/兜底）
		return
	if _xun_luo_ting_liu > 0.0:
		_xun_luo_ting_liu = maxf(0.0, _xun_luo_ting_liu - delta)
		return
	var mu_biao_dian: Vector2 = xun_luo_dian[_xun_luo_suo_yin]
	var cha := mu_biao_dian - global_position
	if cha.length() <= BOOS_DAO_DIAN_BAN_JING:
		_xun_luo_ting_liu = BOOS_TING_LIU_SHI_CHANG  # 到点：歇几秒再走
		_xun_luo_suo_yin = (_xun_luo_suo_yin + 1) % xun_luo_dian.size()
		return
	position += cha.normalized() * sudu * delta
	_chao_xiang(cha)


func _chao_xiang(cha: Vector2) -> void:
	# 翻面：横向差要够大才转头。目标在正上/正下方时保持原朝向——
	# 否则玩家站在头顶，x 的浮点抖动会每帧翻一次，看起来像“疯狂摆头”
	if absf(cha.x) > FAN_MIAN_SI_QU:
		$AnimatedSprite2D.flip_h = cha.x < 0.0


func _tao_pao(delta: float) -> void:
	if is_instance_valid(_tao_pao_lai_yuan):
		var fang: Vector2 = global_position - _tao_pao_lai_yuan.global_position
		if fang.length_squared() > 0.001:
			fang = fang.normalized()
			position += fang * sudu * 1.3 * _feng_xi_bei(fang) * delta
			if absf(fang.x) > 0.05:
				$AnimatedSprite2D.flip_h = fang.x < 0.0
	if _tao_pao_ji_shi <= 0.0:
		_tao_pao_lai_yuan = null
		zhuang_tai = ZhuangTai.YOU_DANG


func jia_dian_ma(liang: float, wan_jia_shi_jia := false) -> void:
	# 被电到：叠电麻条，满 → 失控（策划案 8.6.3）；失控中不再叠，免得无限晕
	# 批次 42：wan_jia_shi_jia = 玩家施加（鱼技/专属技/被动灌的条）→ 失控时长吃「冰渊之握」加成；
	# NPC 自己放电（_fang_dian）不传，保持原 2 秒
	if si_le or not is_inside_tree() or _yun_xuan_ji_shi > 0.0:
		return
	dian_ma = minf(ZhangBen.KONG_ZHI_SHANG_XIAN, dian_ma + liang)
	if dian_ma >= ZhangBen.KONG_ZHI_SHANG_XIAN:
		_chu_fa_yun_xuan(wan_jia_shi_jia)
		_bo_kong_zhi_tu_biao(&"dian_ma", _yun_xuan_ji_shi)  # 满条被控制：头顶电麻图标（替代旧光环爆闪）


func jia_du_yun(liang: float, wan_jia_shi_jia := false) -> void:
	# 被毒到：叠毒晕条，规则与电麻完全一致（批次 42：玩家施加传 wan_jia_shi_jia）
	if si_le or not is_inside_tree() or _yun_xuan_ji_shi > 0.0:
		return
	du_yun = minf(ZhangBen.KONG_ZHI_SHANG_XIAN, du_yun + liang)
	if du_yun >= ZhangBen.KONG_ZHI_SHANG_XIAN:
		_chu_fa_yun_xuan(wan_jia_shi_jia)
		_bo_kong_zhi_tu_biao(&"du_yun", _yun_xuan_ji_shi)  # 满条被控制：头顶毒晕图标


func zai_kong_zhi() -> bool:
	# 失控判定：只认这一个状态，AI 与表现都读它
	return _yun_xuan_ji_shi > 0.0


func _bo_kong_zhi_tu_biao(ming: StringName, sheng_yu := -1.0) -> void:
	# 被控制（电麻/毒晕）状态图标：头顶一枚，寿命=失控时长；替代旧的光环爆闪
	# 批次 42：寿命跟随实际失控时长（冰渊之握 2 件把失控拉长后图标不能提前消失）
	var zi := ZhuangTaiTuBiao.new()
	zi.texture = load("res://assets/sucai/zhuang_tai/%s.png" % String(ming))
	zi.mu_biao = self
	zi.gao_pian = ti_gao() * 0.62 + 30.0
	zi.sheng_yu = sheng_yu if sheng_yu > 0.0 else ZhangBen.kong_zhi_shi_chang(false)
	get_parent().add_child(zi)


func _chu_fa_yun_xuan(wan_jia_shi_jia := false) -> void:
	# 任一条满：两条一起清零 + 失控（默认 2 秒）；顺手放弃当前目标（醒来自会重新思考）
	# 批次 42：玩家施加的控制吃「冰渊之握」套装加成（ZhangBen.kong_zhi_shi_chang 统一算）
	_yun_xuan_ji_shi = ZhangBen.kong_zhi_shi_chang(wan_jia_shi_jia)
	dian_ma = 0.0
	du_yun = 0.0
	_kong_zhi_shi_jian = 0.0
	_mu_biao = null
	_tao_pao_lai_yuan = null
	_tao_pao_ji_shi = 0.0
	_tu_jin_sheng_yu = 0.0  # 失控打断突进/冲撞/潜伏
	_chong_zhuang_sheng_yu = 0.0
	_chong_zhuang_ming_zhong.clear()
	_jie_chu_yin_shen_npc()
	zhuang_tai = ZhuangTai.YOU_DANG


func _zou_kong_zhi(delta: float) -> void:
	if _yun_xuan_ji_shi > 0.0:
		_yun_xuan_ji_shi = maxf(0.0, _yun_xuan_ji_shi - delta)
		return
	dian_ma = maxf(0.0, dian_ma - ZhangBen.KONG_ZHI_XIA_JIANG * delta)
	du_yun = maxf(0.0, du_yun - ZhangBen.KONG_ZHI_XIA_JIANG * delta)


func _kong_zhi_zhong(delta: float) -> void:
	# 失控表现：停住 + 发蓝 + 抽搐；不游、不咬、不吃——任人宰割
	_kong_zhi_shi_jian += delta
	$AnimatedSprite2D.modulate = Color(0.65, 0.8, 1.0)
	$AnimatedSprite2D.rotation = sin(_kong_zhi_shi_jian * 30.0) * 0.06


func _fang_dian(delta: float) -> void:
	# 电鳗：能力表 bian_hao = fang_dian_ma_bi 的鱼，每 npc_jian_ge 秒电一次身边的鱼与玩家
	# 数值走 npc_zhi()：玩家拿 100（一次满条），NPC 用 55（保留原来的两下节奏）
	if _neng_li == null or _neng_li.bian_hao != &"fang_dian_ma_bi":
		return
	_dian_ji_ji_shi -= delta
	if _dian_ji_ji_shi > 0.0:
		return
	_dian_ji_ji_shi = _neng_li.npc_jian_ge if _neng_li.npc_jian_ge > 0.0 else DIAN_JI_JIAN_GE
	var ban_jing := _neng_li.ban_jing if _neng_li.ban_jing > 0.0 else DIAN_JI_BAN_JING
	# 先亮电圈：玩家能看到“这一下从哪来”（批次 11：旧像素电圈回退退役，全走 v2 电圈）
	TeXiaoKu.bo_ming(&"jn_fang_dian_ma_bi", get_parent(), global_position, TeXiaoKu.ti_kuan(self))  # 批次27：本体层换序列帧贴图
	for yu in _zhou_wei_yu():
		if global_position.distance_to(yu.global_position) <= ban_jing:
			yu.jia_dian_ma(_neng_li.npc_zhi())
	var wan := _zhao_wan_jia()
	if wan != null and global_position.distance_to(wan.global_position) <= ban_jing:
		wan.jia_dian_ma(_neng_li.npc_zhi())


func shou_dao_yao_ji(shang_hai: float, lai_yuan = null, bu := "shen") -> void:
	# 被咬：掉体型、闪红、记仇；咬我的是同级或更大的 → 逃 2 秒（策划案 8.6.3 受击反应）
	# 不按“是不是玩家”区别对待：玩家体型不够大时，大鱼也不该怕他——才能站着被咬小
	# bu 是部位：普通鱼全身一个价；但「正面咬嘴」与「偷袭身体」的反应速度不同（见下方反应时间）
	if si_le or not is_inside_tree():
		return
	_jie_chu_yin_shen_npc()  # 受击破隐：潜伏的 ×2 不留给下一次
	# G T1 石化之瞳的配套规则：石化期间受玩家伤害 +25%（只认玩家，NPC 互咬不加成）
	# boss 免疫石化 → 这条对 boss 永不触发，不需要额外判 shi_boss
	if you_zhuang_tai(&"shi_hua") and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.is_in_group("player"):
		shang_hai *= shi_hua_shou_shang_bei
	# 批次 42（冰渊之握 3 件接入点）：失控中（电麻/毒晕满条）受玩家伤害 +25%（石化自带加成另算）
	if _yun_xuan_ji_shi > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.is_in_group("player"):
		shang_hai *= ZhangBen.tao_zhuang_kong_zhi_shou_shang_bei()
	if _qiang_suan_sheng_yu > 0.0 and _qiang_suan_bei_yao:
		shang_hai *= 2.0  # 酸蚀期间被咬掉肉 ×2（强酸喷吐的配套弱点；共生毒雾不触发）
	# 批次 34 隐藏被动：深渊凝视——标记内（玩家每帧刷新，400ms 自过期）受玩家伤害 +50%，
	# 咬击与技能伤害同一通道（_zhuan_shu_shang_npc 全走 shou_dao_yao_ji）
	if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan.is_in_group("player") \
			and has_meta(&"shen_yuan_jian_su") \
			and Time.get_ticks_msec() <= int(get_meta(&"shen_yuan_jian_su")):
		shang_hai *= 1.5
	# 批次 64：Boss 韧性通道——霸体减伤/易伤加成只认玩家伤害（乌贼/利维坦启用）；
	# 调度结算（lai_yuan=null）、船招与 NPC 互咬不经此通道，既有击杀钩子全量无感
	if shi_boss and _ren_xing_qi_yong() and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.is_in_group("player"):
		if ren_xing_zhuang_tai == 1:
			shang_hai *= BA_TI_JIAN_SHANG  # 霸体减伤 70%
		elif ren_xing_zhuang_tai == 2:
			shang_hai *= YI_SHANG_JIA_CHENG  # 易伤爆发 +50%
	tixing = maxf(ZUI_XIAO_TI_XING, tixing - shang_hai)
	_ying_she_ti_xing()
	# 批次 64：韧性只在磨血态积攒（霸体/易伤期间冻结），积满立即进霸体压迫期
	if shi_boss and _ren_xing_qi_yong() and ren_xing_zhuang_tai == 0 \
			and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.is_in_group("player"):
		ren_xing = minf(ren_xing + shang_hai, ren_xing_man_zhi())
		if ren_xing >= ren_xing_man_zhi():
			_jin_ru_ba_ti()
	# 批次 12（2026-12-02）用户实测「连咬一直闪」：受击白闪（per-fish CD，多鱼轮着闪=元凶）
	# 与 shou_ji 红闪反馈整删——连咬零特效，安静吃鱼
	# 蓑鲉反毒：谁咬我，谁就叠毒晕条（被咬也中毒，逼玩家换目标或速战速决）
	# 能力表 bian_hao = du_ji_hu_ti；NPC 用 npc_zhi()（没覆写就是 45）
	if _neng_li != null and _neng_li.bian_hao == &"du_ji_hu_ti" and _neng_li.npc_zhi() > 0.0 \
			and lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan.has_method("jia_du_yun"):
		lai_yuan.jia_du_yun(_neng_li.npc_zhi())
		# 毒雾喷在蓑鲉身上：咬人者中毒的反馈（批次 11：旧像素毒雾回退退役，全走 v2 毒洼）
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), global_position,
				TeXiaoKu.ti_kuan(self) * 0.8, {"chi_xu": 0.8})
	# 首领被咬到残血 = 击败：不是被吞，而是“打服了”——发信号给 Main 触发提前开战
	if shi_boss and tixing <= _boos_bai_ti_xian():
		_bei_ji_bai()
		return
	if yu_wang:
		# TASK-026：鱼王残血败退（给肉给经验、静默消失）；否则锁仇站着打，绝不逃跑
		_jian_cha_yu_wang_bai_tui(lai_yuan)
		return
	if shi_boss:
		# 批次25：boss 永远记得玩家——被咬不再摆弄追击窗口（8 秒限时/冷却已删），
		# 索敌每帧跑 _boos_xing_dong：玩家在感知/战斗范围内就持续优先追
		return  # 首领不逃跑：站着挨咬才打得动
	# 反应时间：偷袭身体/头 → 先懵一会儿；正面咬嘴（zui）算当面咬，立刻反应
	# 延迟中再挨咬不刷新计时——否则玩家连咬就能把鱼永远定住
	if lai_yuan != null and is_instance_valid(lai_yuan):
		if bu == "zui" or lai_yuan == _mu_biao:
			_ji_zhang_chou_hen(lai_yuan)
		elif _fan_ying_ji_shi > 0.0:
			pass  # 还在懵：保持原来的反应节奏
		elif fan_ying_shi_jian > 0.0:
			_dai_chou_hen = lai_yuan
			_fan_ying_ji_shi = fan_ying_shi_jian
		else:
			_ji_zhang_chou_hen(lai_yuan)


func _ji_zhang_chou_hen(lai_yuan) -> void:
	# 记仇：批次25（用户拍板：NPC 也会反抗咬敌人）——统一门槛「攻击者体型 > 自身×BU_RE_DA_BEI_LV」
	# 才逃跑不反咬；打得过的（含玩家）当场记仇，由 _si_kao 复仇链转头反击。
	# 船没有「被咬通道」（咬不还口），不作为复仇目标——被船招打中时改记玩家或感知内最近 NPC。
	if lai_yuan == null or not is_instance_valid(lai_yuan):
		return
	var chou = lai_yuan
	if not (chou is Yu) and not (chou is YuNpc):
		chou = _fu_chou_ti_dai()
		if chou == null:
			return  # 周围没有可咬的目标：白挨这招，不进复仇
	_chou_hen = chou
	if yu_wang:
		# TASK-026：鱼王不逃跑：锁死仇人继续追打（它是第二梯队挑战，不是猎物）
		_mu_biao = chou
		zhuang_tai = ZhuangTai.ZHUI_ZHU
		return
	if float(chou.tixing) > tixing * BU_RE_DA_BEI_LV:
		_tao_pao_lai_yuan = chou
		_tao_pao_ji_shi = TAO_PAO_SHI_CHANG
		_mu_biao = null
		zhuang_tai = ZhuangTai.TAO_PAO


func _fu_chou_ti_dai():
	# 批次25：船招命中 NPC 时的替代记仇目标——优先玩家（在感知内且没潜伏），
	# 否则感知内最近一条 NPC；都没有就不记仇（船本身咬不到，不当仇人挂账）
	var wan := _zhao_wan_jia()
	if is_instance_valid(wan) and not wan.yin_shen \
			and global_position.distance_to(wan.global_position) <= dang_qian_gan_zhi():
		return wan
	var zui_jin = null
	var zui_jin_ju := INF
	for yu in _zhou_wei_yu():
		var ju := global_position.distance_to(yu.global_position)
		if ju <= dang_qian_gan_zhi() and ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = yu
	return zui_jin


func _zou_fan_ying(delta: float) -> void:
	# 反应延迟：被偷袭后先按原路线游；计时结束才“反应过来”记仇/逃跑/反击
	if _fan_ying_ji_shi <= 0.0:
		return
	_fan_ying_ji_shi = maxf(0.0, _fan_ying_ji_shi - delta)
	if _fan_ying_ji_shi > 0.0:
		return
	var chou = _dai_chou_hen
	_dai_chou_hen = null
	_ji_zhang_chou_hen(chou)


func _bei_ji_bai() -> void:
	# 首领败退：立死旗、停 AI、淡出并释放；广播放在最前面，Main 立刻能收到
	si_le = true
	set_process(false)
	TeXiaoKu.bo_fan_kui(&"bei_yao_si", get_parent(), global_position, self)  # 首领败退：暗红消散
	bei_ji_bai.emit()
	var bu_jian := create_tween()
	bu_jian.set_parallel(true)
	bu_jian.tween_property(self, "modulate:a", 0.0, 0.6)
	bu_jian.tween_property(self, "scale", scale * 0.6, 0.6)
	bu_jian.chain().tween_callback(queue_free)


func _chong_suan_ti_xing_ji_zhun() -> void:
	# 量当前 you 动画的内容宽高，算出「同体型等宽」的归一化因子（与玩家同一套工具）
	var ti: AnimatedSprite2D = $AnimatedSprite2D
	if ti == null or ti.sprite_frames == null:
		return
	xing_xiang_bi = TiXingGuiYi.xing_xiang_bi(ti.sprite_frames, &"you")
	_ti_xing_nei_rong = TiXingGuiYi.zui_da_nei_rong(ti.sprite_frames, &"you")


func _ying_she_ti_xing() -> void:
	# 体型变了，贴图大小跟着变：玩家能一眼看出“这条鱼被我咬小了”
	# 批次55：乘 ti_xing_shi_jue_bei 视觉放大层——精英巢的「显眼下限」只改这一层，
	# tixing（血量/咬伤/败退阈值）不动，精英战力仍是批次54「区等级+2」口径
	scale = Vector2.ONE * ZhangBen.ti_xing_dao_chi_du(tixing) * xing_xiang_bi * ti_xing_shi_jue_bei


func ti_chang() -> float:
	# 视觉体长（世界像素）：you 动画内容宽 × 体型缩放——与玩家 yu.gd 同一条尺子
	# 状态光环 / 命中特效靠它随目标体型放大（TASK-031 用户硬要求）
	return _ti_xing_nei_rong.x * maxf(scale.x, 0.01)


func ti_gao() -> float:
	# 视觉体高（世界像素）：同 ti_chang 用内容高——头顶光环的挂点高度
	return _ti_xing_nei_rong.y * maxf(scale.x, 0.01)


func _shan_hong() -> void:
	# 受击闪白：过曝白——modulate 分量 >1，彩色贴图被乘法推向白色，比淡红染色更显眼
	# 只染根节点 modulate：石化发灰/声呐泛黄/潜伏半透明等状态色染在子精灵 $AnimatedSprite2D.modulate，
	# 根与子精灵是两层乘法染色、互不覆盖；若把白闪改到子精灵上，就会盖掉状态染色
	# 批次 10：内置 CD 1.5s——v2 红闪/爆点已同口径，鱼身白闪是最后漏网（连咬时每口都在闪）
	var xian_zai := Time.get_ticks_msec()
	if xian_zai - _shan_hong_cd < 1500:
		return
	_shan_hong_cd = xian_zai
	_shan_hong_he()


func _shan_hong_he() -> void:
	# 闪白核心（无 CD）：di_kang_fan_kui 等低频高价值反馈直接走这里，不被咬击 CD 吞掉
	if _yan_se_tween != null and _yan_se_tween.is_valid():
		_yan_se_tween.kill()  # 连续受击：先杀旧 Tween，后一下重新起闪，不叠成多份补间
	modulate = Color(2.8, 2.8, 2.8, 1.0)  # 过曝白起手：2.8 倍亮度，彩色贴图被推向纯白
	_yan_se_tween = create_tween()
	_yan_se_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)  # 缓出：起手最亮，末段减速回落
	_yan_se_tween.tween_property(self, "modulate", Color.WHITE, 0.14)  # 0.14 秒回到本色


func di_kang_fan_kui() -> void:
	# 控制技打到免疫目标时的「它扛住了」反馈（#10b，2026-11-27）：复用受击闪白，
	# 配合调用方挂的 0.4 秒灰白光环——原先对首领放石化一点反应都没有，像技能空放
	_shan_hong()


func _geng_xin_bu_wei() -> void:
	# 部位点（本地坐标）随贴图翻转：否则鱼朝左时“嘴”还留在右边，锁点会锁错
	var chao := -1.0 if $AnimatedSprite2D.flip_h else 1.0
	$ZuiDian.position = Vector2(62.0 * chao, 0.0)
	$ZhiMingDian.position = Vector2(35.0 * chao, -34.0)


func qu_dian(bu: String) -> Vector2:
	# 取世界坐标的部位点：zui=鱼嘴，zhi_ming=头部致命区，其余=身体中心
	match bu:
		"zui":
			return $ZuiDian.global_position
		"zhi_ming":
			return $ZhiMingDian.global_position
		_:
			return global_position


func _zhou_wei_yu() -> Array:
	# 性能优化：组快照按鱼群版本号缓存，避免每条鱼每拍重复全场扫描。
	var shu := get_tree()
	if shu == null:
		return []  # 裸夹具离树调用：与原行为一致（空表）
	if _yu_qun_huan_cun_ban_ben != _yu_qun_ban_ben:
		_yu_qun_huan_cun_ban_ben = _yu_qun_ban_ben
		_yu_qun_huan_cun = shu.get_nodes_in_group("yu_npc")
	var jie_guo := []
	for n in _yu_qun_huan_cun:
		if n != self and is_instance_valid(n):
			jie_guo.append(n)
	return jie_guo


func _zhao_you_er_qi_pao() -> YouErQiPao:
	# 找感知内最近的诱饵气泡：气泡自带吸引半径，只有圈里的鱼才被骗
	var zui_jin: YouErQiPao = null
	var zui_jin_ju := INF
	for node in get_tree().get_nodes_in_group("you_er_qi_pao"):
		var qi := node as YouErQiPao
		if qi == null or not is_instance_valid(qi):
			continue
		var ju := global_position.distance_to(qi.global_position)
		if ju <= qi.ban_jing and ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = qi
	return zui_jin


func _zhao_fu_rou_you_er() -> RouKuai:
	# 找腐肉诱饵：只认被玩家咬出来的“发光肉”，普通鱼肉不吸鱼
	var zui_jin: RouKuai = null
	var zui_jin_ju := INF
	for node in get_tree().get_nodes_in_group("rou_kuai"):
		var rou := node as RouKuai
		if rou == null or not is_instance_valid(rou) or rou.fu_rou_you_er_sheng_yu <= 0.0:
			continue
		var ju := global_position.distance_to(rou.global_position)
		if ju <= rou.xi_yin_ban_jing and ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = rou
	return zui_jin


func _zhao_wan_jia() -> Yu:
	if _wan_jia == null or not is_instance_valid(_wan_jia):
		_wan_jia = get_tree().get_first_node_in_group("player") as Yu
	return _wan_jia


func _yao_ji_ju_li() -> float:
	# 能咬到多远的鱼：体型越大嘴越远
	# 首领例外：走玩家同款「基础半径 × 体型→像素」曲线——开局与视觉等大，
	# 随每 30 秒的成长（zou_boos_sheng_ji）逐渐变大；不再一出场就是超视觉的大判定圈，
	# 玩家从鲸鲨旁边路过不会被隔空咬死（试玩反馈 2026-10-30）
	if shi_boss:
		# 直接读 root scale：已含体型曲线 + 形态归一化因子，判定圈与眼睛看到的鱼身同宽
		return BOOS_YAO_JI_JI_CHU * maxf(scale.x, 0.01)
	return 55.0 + 14.0 * tixing


func _chi_yu_ju_li(mu) -> float:
	# 整吞距离：比咬击更近，得“贴脸”
	return 35.0 + 14.0 * tixing + 14.0 * float(mu.tixing)


func _geng_xin_hong_guang(delta: float) -> void:
	# “玩家能不能吃我”与 yu.gd 嘴圈的判定共用同一常数 Yu.TUN_CHI_BEI_LV——两边永不分叉
	# TASK-026：鱼王不是猎物——永远不亮红光（它只能被打到败退）
	if yu_wang:
		if _hong_guang != null:
			_hong_guang.visible = false
		return
	if _wan_jia == null:
		_wan_jia = get_tree().get_first_node_in_group("player") as Yu
	# 满营养体表微光（提案 3.4）：淡金色慢呼吸，复用同一叠加层，无新增美术资源
	# 放在可吃红光之前：微光是隐藏信息、优先级更高；帧/朝向同样对齐本体
	if man_yang_pin and not si_le and not _zai_gong_ji:
		_guang_shi_jian += delta
		_hong_guang.visible = true
		_hong_guang.flip_h = $AnimatedSprite2D.flip_h
		_hong_guang.frame = $AnimatedSprite2D.frame
		_hong_guang.modulate = Color(1.6, 1.35, 0.5, 0.28 + 0.16 * sin(_guang_shi_jian * 2.5))
		return
	if _zai_gong_ji:
		_hong_guang.visible = false  # 咬击帧和游动帧不是同一套图：红光层先让位
		return
	if _wan_jia == null or _wan_jia.tixing < tixing * Yu.TUN_CHI_BEI_LV:
		_hong_guang.visible = false  # 吃不下 / 没有玩家：关灯，少画一层
		return
	_guang_shi_jian += delta
	_hong_guang.visible = true
	_hong_guang.flip_h = $AnimatedSprite2D.flip_h  # 跟着本体翻转，红光不会偏到一侧
	_hong_guang.frame = $AnimatedSprite2D.frame  # 帧也对齐：红光轮廓始终贴着本体当前姿态
	# 红通道给到 3.2（Color 分量可以 >1）：贴图多半偏暗，只乘 1 倍的红光根本看不清
	_hong_guang.modulate = Color(3.2, 0.1, 0.1, 0.5 + 0.18 * sin(_guang_shi_jian * 5.0))


func _chi_rou() -> void:
	# NPC 吃可食物：涨隐藏经验（v0.4 吃白吃时代结束）；路过就吃，不主动追
	for qu in rou_qu.get_overlapping_areas():
		var wu := qu as KeChiWu
		if wu != null and wu.ke_chi:
			jia_jing_yan_nei(wu.jing_yan)
			wu.bei_chi()


func bei_chi(ji_yu_jiang_li := true, chi_zhe = null) -> void:
	# 被吃掉的统一入口：先记账再释放（第 3 课挖好的挂钩点在此兑现）
	# ji_yu_jiang_li=false：被别的 NPC 吃掉 / 玩家走消化槽时调用——这里不记玩家经验
	# chi_zhe：吞它的那张嘴。蓑鲉有毒 → 吞下去的人叠毒晕条（策划案 8.6.3）
	if si_le or shi_boss or yu_wang:
		return  # 首领/鱼王不可整吞：只能一口口咬到残血（TASK-017 / TASK-026）
	si_le = true
	# v2 被吞两段：水青水花 + 白烟散，尺寸吃目标当前体长（吞大鱼时不会只剩个小点）
	TeXiaoKu.bo_fan_kui(&"tun_shui", get_parent(), global_position, self)
	TeXiaoKu.bo_fan_kui(&"tun_yan", get_parent(), global_position, self)
	if _neng_li != null and _neng_li.bian_hao == &"du_ji_hu_ti" and _neng_li.npc_zhi() > 0.0 \
			and chi_zhe != null and is_instance_valid(chi_zhe):
		# 玩家吃毒鱼走递减入口（TASK-026）；NPC 吃毒鱼仍走原来的满额入口
		if chi_zhe.has_method("chi_du_yu"):
			chi_zhe.chi_du_yu(_neng_li.npc_zhi())
		elif chi_zhe.has_method("jia_du_yun"):
			chi_zhe.jia_du_yun(_neng_li.npc_zhi())
	# 批次 41 毒刺鱼：吞下毒刺鱼受少量反伤（吃一口扎一口，经验高是补偿）；
	# NPC 走直伤通道（不触发反甲/记仇），玩家走标准受伤流程（毒刺扎嘴）
	if yu_zhong != null and yu_zhong.te_xing == &"du_ci" and chi_zhe != null \
			and is_instance_valid(chi_zhe) and chi_zhe.get("si_le") != true:
		if chi_zhe.has_method("shou_zhi_jie_shang"):
			chi_zhe.shou_zhi_jie_shang(DU_CI_FAN_SHANG)
		elif chi_zhe.has_method("shou_dao_yao_ji"):
			chi_zhe.shou_dao_yao_ji(DU_CI_FAN_SHANG, null, "du_ci")
	if ji_yu_jiang_li and yu_zhong != null:
		ZhangBen.jia_jing_yan(int(yu_zhong.fenzhi))  # 吃兜底鱼不给经验
	# 营养肉块（提案 3.5）：满营养鱼死亡掉 1 块，经验 = 基础分值 × 该鱼营养值
	# 体型按普通鱼肉块结算（A7）；营养不转移给 NPC 捕食者——NPC 吃掉即消失（提案③默认）
	if man_yang_pin and yu_zhong != null:
		_diao_ying_yang_rou()
	queue_free()


func _diao_ying_yang_rou() -> void:
	# 满营养鱼的遗产：掉一块金色营养肉块，经验已含营养乘算
	var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
	rou.ying_yang_rou = true
	rou.jing_yan = YING_YANG.jing_yan_cheng_shu(int(yu_zhong.fenzhi), ying_yang_zhi)
	rou.ti_xing_liang = MEI_KUAI_ROU_TI_XING  # 体型按普通鱼肉块（A7）
	var jiao := randf_range(0.0, TAU)
	rou.position = position + Vector2(cos(jiao), sin(jiao)) * randf_range(46.0, 58.0)
	rou.position.x = clampf(rou.position.x, 40.0 - Yu.WAI_HAI_HUO_DONG_BAN_JING, Yu.DI_TU_DA_XIAO.x - 40.0 + Yu.WAI_HAI_HUO_DONG_BAN_JING)
	rou.position.y = clampf(rou.position.y, 40.0 - Yu.WAI_HAI_HUO_DONG_BAN_JING, Yu.DI_TU_DA_XIAO.y - 40.0 + Yu.WAI_HAI_HUO_DONG_BAN_JING)
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(rou)
	else:
		get_parent().add_child(rou)


func _shi_jiao_fan_wei() -> Rect2:
	# 相机在世界里的可视矩形；没有相机（测试场景）时退回视口，保持旧行为
	if not is_inside_tree():
		return Rect2()  # 已离开树：没有视口，交给上层按“空范围”处理
	var pingmu := get_viewport_rect().size
	var shi_jiao := get_viewport().get_camera_2d()
	if shi_jiao != null:
		return Rect2(shi_jiao.get_screen_center_position() - pingmu * 0.5, pingmu)
	return Rect2(Vector2.ZERO, pingmu)


class RenXingTiao extends Node2D:
	# 批次 64：boss 韧性条（程序绘制，画法口径对齐利维坦 BossXueTiao：底槽 + 填充 + 描边 + fallback 字）：
	# 磨血态 = 橙色进度（韧性积攒进度）；霸体态 = 整条紫 + 「霸体 · 减伤」；易伤态 = 整条金 + 「易伤 · 爆发」。
	# 节点只挂启用韧性通道的 boss——无 boss 战时不存在，天然不显示；boss 死亡/离树自动隐藏。
	const KUAN := 160.0
	const GAO := 10.0
	const PAO_YI := 86.0  # 头顶偏移基数：血条族统一 0.62×scale×100 公式，再 +46 让出利维坦头顶血条高度
	var mu_biao = null  # 绑定的 boss（弱类型：读韧性通道字段；节点随 boss 一起释放）

	func _process(_delta: float) -> void:
		if mu_biao == null or not is_instance_valid(mu_biao) or bool(mu_biao.get("si_le")):
			visible = false
			queue_redraw()
			return
		visible = true
		var jie := mu_biao as Node2D
		global_position = jie.global_position + Vector2(0.0, -(jie.scale.y * 100.0 * 0.62 + PAO_YI))
		queue_redraw()

	func _draw() -> void:
		if mu_biao == null or not is_instance_valid(mu_biao):
			return
		var zhuang := int(mu_biao.get("ren_xing_zhuang_tai"))
		var bili := 0.0
		var se := Color(0.92, 0.56, 0.15, 0.9)  # 磨血橙：韧性积攒进度
		if zhuang == 1:
			bili = 1.0
			se = Color(0.58, 0.32, 0.88, 0.95)  # 霸体紫
		elif zhuang == 2:
			bili = 1.0
			se = Color(1.0, 0.84, 0.25, 0.95)  # 易伤金
		else:
			var man := float(mu_biao.call("ren_xing_man_zhi"))
			bili = clampf(float(mu_biao.get("ren_xing")) / maxf(man, 0.001), 0.0, 1.0)
		draw_rect(Rect2(-KUAN * 0.5, 0.0, KUAN, GAO), Color(0.02, 0.06, 0.12, 0.75))  # 底槽
		if bili > 0.0:
			draw_rect(Rect2(-KUAN * 0.5, 0.0, KUAN * bili, GAO), se)
		draw_rect(Rect2(-KUAN * 0.5, 0.0, KUAN, GAO), Color(0.45, 0.72, 0.92, 0.65), false, 2.0)  # 描边
		var wen := "韧性"
		if zhuang == 1:
			wen = "霸体 · 狂暴"  # 批次 68：霸体不再减伤（用户口径），文案从「减伤」改「狂暴」
		elif zhuang == 2:
			wen = "易伤 · 爆发"
		var zi_ti := ThemeDB.fallback_font
		if zi_ti != null:
			draw_string(zi_ti, Vector2(-KUAN * 0.5, GAO + 15.0), wen,
					HORIZONTAL_ALIGNMENT_LEFT, KUAN, 13, Color(1.0, 0.92, 0.72, 0.95))
