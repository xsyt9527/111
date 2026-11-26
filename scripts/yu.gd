extends Node2D
class_name Yu
# 玩家鱼：移动规则 + 大吃小判定都在这里

@export var yidong_sudu := 300.0  # 移动速度，像素/秒
@export var zui_ba := 1.0  # 嘴巴系数：玩家的咬击伤害倍率（后续能力卡可以强化它）

const TUN_CHI_BEI_LV := 1.1  # A1 吞噬门槛：体型 ≥ 对方 ×1.1 才能整吞
const YAO_JI_LENG_QUE := 0.5  # A3 自动咬击冷却（秒，策划案 8.6.3）
const SHOU_DONG_YAO_JI_JIAN_GE := 2.0  # 手动攻击键独立冷却（秒）：与自动咬分开，不共享 _yao_ji_leng_que
const SHOU_DONG_YAO_SHANG_BEI := 1.5  # 手动命中伤害倍率：比自动咬高一些，鼓励主动操作（已拍板 1.5）
const YAO_SHANG_JING_YAN_MEI_TI := 5.0  # 咬伤经验：目标每实际掉 1 点体型给 5 经验（TASK-026）
const YAO_JI_MIAN_SHANG_SHI_JIAN := 0.6  # 咬中后的接触伤害减免窗口（秒）：同一目标
const YAO_JI_MIAN_SHANG_BEI := 0.2  # 窗口内同一目标接触伤害倍率（减免 80%）
const YAO_JI_BAN_JING_JI_CHU := 85.0  # 咬击圈基础半径（像素 @ scale 1.0，与 Yu.tscn 的 YaoQu 一致）：随体型缩放
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # A 核心数值表（2026-11-08）
const ZHUAN_SHU := preload("res://scripts/zhuan_shu_ku.gd")  # 进化专属技模块分派（2026-11-09）
const YING_YANG := preload("res://scripts/ying_yang.gd")  # 隐藏营养值系统纯逻辑层（2026-11-20）
const DI_TU_DA_XIAO := Vector2(4128, 2304)  # 3×3 拼图世界尺寸（3 × 1376, 3 × 768）
# 地图边界夹取：食物可达上限（与 ZhiWuQun.BIAN_JU / ZhiWu 珊瑚碰撞半径同步）
const SHI_WU_ZUI_DA_BIAN_JU := 120.0  # 植物株位离房间四边的最小距离（见 zhi_wu_qun.gd BIAN_JU）
const SHI_WU_ZUI_DA_BAN_JING := 40.0  # 植物碰撞半径上限：珊瑚 192×0.38×0.55≈40（海草约 35）
const SHI_WU_AN_QUAN := 6.0  # 吃到判定安全余量：别让植物正好卡在触碰边缘
const ROU_KUAI_CHANGJING := preload("res://scenes/RouKuai.tscn")  # 鱼肉块蓝图
const DIAO_ROU_SHU := 2  # 受伤一次掉 2 块（伤害量的临时映射，TASK-012 调参）
const MEI_KUAI_ROU_TI_XING := 0.5  # 每块鱼肉默认携带的体型量（直接调 diao_rou 时的兜底）
const XIAO_HUA_SHI_CHANG := 3.0  # A8 消化一口要 3 秒：吞下去不等于拿到手（策划案 8.4 消化槽）
const TE_XIAO := preload("res://scripts/te_xiao.gd")  # 放电/中毒的一次性特效生成器
const CHI_YU_TI_XING_BEI := 1.2  # 吃 NPC 鱼的体型收益 +20%（缺口 28；鱼肉块不走这条，保持原样）
const XU_YING_SHAN_XIAN := 0.55  # 替身虚影放大到最大的时长（秒），紧接着淡出
const XU_YING_TOU_MING := 0.55  # 虚影峰值透明度：半透明，不挡住玩家本体
const XU_YING_DA_XIAO := 1.9  # 虚影初始大小 = 玩家贴图 ×这个倍数（JOJO 式“身后罩住”）
const SHEN_WEI_JI_CHU := 100.0  # 一「身位」的贴图基准长度（像素 @ scale 1.0）：进化技射程换算用
const TI_CHANG_HUI_TUI := 152.0  # 内容宽兜底（像素 @ scale 1.0）：与默认玩家 you 帧可见体宽一致
# 能力来源鱼 → 鱼种表：按 lai_yuan 中文名映射，数据文件改名不影响这里
const XU_YING_YU_LU := {
	"电鳗": "res://data/yuzhong/lv_yu.tres",
	"旗鱼": "res://data/yuzhong/qi_yu.tres",
	"剑鱼": "res://data/yuzhong/jian_yu.tres",
	"蓑鲉": "res://data/yuzhong/cheng_yu.tres",
	"大眼金枪鱼": "res://data/yuzhong/zong_yu.tres",
}
# F 技能起手音：按技能 id 选专用音（冲刺/电/毒/漩涡/声呐），表外技能仍用通用「能力释放」
# 只影响听感，不改任何判定；同一技能升档后仍用同一条
const SHI_FANG_YIN := {
	&"yu_lei_chong_ci": &"chong_ci",
	&"chang_mao_chuan_ci": &"chong_ci",
	&"fang_dian_ma_bi": &"dian_xi",
	&"she_fa_pen_du": &"du_xi",
	&"xuan_wo": &"xuan_wo",
}

var fang_xiang := Vector2.ZERO  # 摇杆方向（单位向量），由 Main 每帧写入；零向量 = 松手
var dang_qian_jiao := 0.0  # 当前朝向角（弧度）：点可以瞬间改，朝向只能一点点拧
var dang_qian_su_du := 0.0  # 当前实际速度（像素/秒）：松手后平滑减到 0

@export var zhuanxiang_ji_su := 7.0  # 转向基准速率（弧度/秒）；实际速率 = 基准 ÷ √体型
@export var jia_su_du := 900.0  # 速度趋近目标值的加速度（像素/秒²）

var tixing: float:
	get:
		return ZhangBen.dang_qian_ti_xing  # 体型=当前血量：账本是唯一所有者，玩家不另存一份
var xing_xiang_bi := 1.0  # 体型归一化因子：同体型所有鱼「可见内容宽」等宽（见 TiXingGuiYi）
var _ti_xing_nei_rong := Vector2(TI_CHANG_HUI_TUI, 101.0)  # 当前形态 you 动画的最大内容宽/高
var _ti_xing_tui: Tween = null  # 体型补间：连续触发先杀旧 tween，避免多条抢同一个 scale
var _bin_si_ceng: CanvasLayer = null  # 濒死爆发的屏幕边缘脉冲层（独立 CanvasLayer，挂在自己身上随死亡清理）
var wudi := false  # 受伤后的短暂无敌标记
var _sheng_ji_tui: Tween = null  # 升级精灵脉冲补间：重复升级先杀掉旧的，避免两条抢子节点 scale
var yan_chu_kong_zhi := false  # 九图拼合演出锁：不回方向、不游、不咬、不吃（冷却与消化照走）
var bai_shi_jian := 0.0  # 摆尾相位时钟：游动时累积，驱动 sin 摆动
var zi_dong_yao_ji := true  # 自动咬击总闸：测试夹具关掉它，避免咬死布置好的靶鱼
var _yao_ji_leng_que := 0.0  # 自动咬击冷却剩余（秒）
var _shou_dong_leng_que := 0.0  # 手动攻击键冷却剩余（秒）：独立计时，自动咬不占这条
var _yao_shang_jing_yan := 0.0  # 咬伤经验小数池：满 1 点才进账本（避免每口 0.15 被 int 截没）
var _yao_ji_mian_shang_mu: Node2D = null  # 上一条被咬中的目标：只有它对玩家的接触伤害减免
var _yao_ji_mian_shang_ji_shi := 0.0  # 接触减免窗口剩余（秒）
var _xiao_hua: Array = []  # 消化队列：[{fen: 经验, sheng_yu: 剩余秒数, neng: 能力}]，先进先出
var xiao_hua_jin_du := 0.0  # 当前第一口的消化进度 0~1（HUD 只读）
var zhu_dong_leng_que := {}  # 主动冷却表：bian_hao(StringName) -> 剩余秒；各主动独立计时
var yin_shen := false  # 潜伏中：NPC 索敌跳过玩家（只影响感知，不影响判定）
var _su_du_bei_lv := 1.0  # 极速倍率：1.0 = 正常，2.0 = 双倍
var _su_du_sheng_yu := 0.0  # 极速剩余（秒）
var _chong_zhuang_sheng_yu := 0.0  # 冲撞剩余（秒）：>0 时走直线冲撞分支
var _chong_zhuang_fang := Vector2.ZERO  # 冲撞锁定方向（施放瞬间定死）
var _chong_zhuang_ming_zhong := {}  # 冲撞去重：instance_id -> true（每目标只结算一次）
var _chong_zhuang_su_du := 2.2  # 冲撞冲刺速度倍率（施放时从能力表读）
var _chong_zhuang_shang_hai := 2.0  # 冲撞伤害倍率（施放时从能力表读）
var _yin_shen_sheng_yu := 0.0  # 潜伏剩余（秒）
var _qian_fu_zhun_bei := false  # 潜伏下一口 ×2 已就绪
var _dian_ma_biao_xian := 0.0  # 放电闪蓝剩余（秒）：只做表现，不参与判定
var _ni_liu_sheng_yu := 0.0  # 逆流闪避剩余（秒）：>0 时无敌（shou_dao_yao_ji 直接挡下）
var _xuan_wo_sheng_yu := 0.0  # 漩涡剩余（秒）：吸卷周围 NPC
var _xuan_wo_ban_jing := 0.0  # 漩涡半径（施放时按当前档读表定死）
var _xuan_wo_la_li := 1.0  # 漩涡吸力（每拍 10 像素 × 吸力）
var _xuan_wo_ji_shi := 0.0  # 漩涡吸卷节拍（每 0.1 秒拉一把）
var _kuang_bao_sheng_yu := 0.0  # 狂暴撕咬剩余（秒）
var _kuang_bao_bei_lv := 1.0  # 狂暴咬伤倍率（施放时从能力表读）
var _bao_shi_sheng_yu := 0.0  # 暴食连锁窗口剩余（秒）：吞鱼后的下一口加成
var _bao_shi_bei_lv := 1.0  # 暴食咬伤倍率
var _lie_shou_ji_shi := 0.0  # 猎手直觉扫描节拍（每 0.5 秒扫一圈）
var _yu_jing_sheng_yu := 0.0  # 电感受器预警剩余（秒）：头顶"!"
var _dian_gan_fx_ji_shi := -1000  # 电感受器特效上次播放时刻（毫秒）：多条鱼反复预警时节流，默认 -1000 保证首次触发必定播
var _bei_dong_aur_ji_shi := {}  # 被动常驻光环脉冲节流（TASK-032）：id → 上次播放毫秒
var _yu_jing_biao: Label = null  # 预警标记（懒创建：第一次预警才 new，死后随节点释放）
var _ruo_dian_mu_biao: Node2D = null  # 弱点洞察锁定目标：视野内体型最大的敌人（普通鱼或机械船，可空）
var _ruo_dian_sheng_yu := 0.0  # 锁定剩余（秒）：>0 时对锁定目标加伤
var _ruo_dian_bei_lv := 1.0  # 对锁定目标的伤害倍率（施放时按档读表）
var _ying_ke_sheng_yu := 0.0  # 硬壳护体剩余（秒）
var _ying_ke_jian_shang := 0.6  # 硬壳减伤比例（施放时按档读表）
var _ying_ke_ban_jing := 90.0  # 硬壳撞退半径（施放时读表）
var _xue_xing_sheng_yu := 0.0  # 血腥狂热剩余（秒）
var _xue_xing_hui_bei := 1.0  # 进食回体型额外倍率（1.0 = +100%）
var _xue_xing_yao_shang := 0.0  # 狂热期间咬伤额外比例（满档 +25%）
var _wai_bu_jian_su_sheng_yu := 0.0  # 外部减速剩余（秒）：机器船探照灯
var _wai_bu_jian_su_bei := 1.0  # 外部减速倍率（0.55 = 只剩 55% 速度）
var _tui_kai_sheng_yu := 0.0  # 击退剩余（秒）：船锚横扫
var _tui_kai_fang := Vector2.ZERO  # 击退方向（单位向量）
var _tui_kai_su_du := 0.0  # 击退速度（像素/秒）：总位移 ÷ 持续时间
var _boos_yao_bu_dong_ti_shi := false  # “咬不动鲸鲨”提示只弹一次：避免每口刷屏
var _bian_jie_te_xiao_shi_jian := 0  # 上次边界警告特效（毫秒）：触边每 3 秒最多播一次，不刷屏
# ---- 进化专属技扩展状态（2026-11-06）----
var _nei_bu_leng_que := {}  # 被动/触发技内部冷却：bian_hao(StringName) -> 剩余秒
var _mei_ju_yong_ci := {}  # 每局次数已用：bian_hao(StringName) -> 已用次数
var _shui_dao_sheng_yu := 0.0  # 超压水刀蓄力剩余（秒）：>0 时蓄力中，归零放刃
var _shui_dao_fang := Vector2.RIGHT  # 水刀锁定方向（释放瞬间定死）
var _shui_dao_neng: NengLi = null  # 蓄力中的水刀能力（归零时读档位表）
# ---- G 专属技 T1 状态（2026-11-08：电鳗/旗鱼/剑鱼/蓑鲉 ×3 分支）----
var _lei_bao_sheng_yu := 0.0  # 雷暴召唤剩余
var _lei_bao_ban_jing := 0.0  # 雷暴半径（施放时定格）
var _lei_bao_ji_shi := 0.0  # 下一道落雷倒计时
var _lei_bao_neng: NengLi = null  # 雷暴能力（读伤害/电麻）
var _dian_wang_sheng_yu := 0.0  # 九头电网剩余（站桩）
var _dian_wang_qi_dian := Vector2.ZERO  # 电网圆心（施放瞬间定格）
var _dian_wang_ban_jing := 0.0
var _dian_wang_ming_zhong := {}  # 电网去重：instance_id -> true
var _ci_chang_sheng_yu := 0.0  # 磁场护壁剩余（弹道偏转）
var _ci_chang_ban_jing := 0.0
var _zuan_tu_sheng_yu := 0.0  # 螺旋钻突冲刺剩余
var _zuan_tu_fang := Vector2.ZERO
var _zuan_tu_ming_zhong := {}
var _zuan_tu_shu := 0  # 已串目标数（最多 4）
var _zuan_tu_shang_hai := 0.0  # 每人掉肉量（级）
var _zuan_tu_ji_tui := 0.0  # 击退像素
var _zuan_tu_su_du := 0.0  # 冲刺速度：按「总距离 / 持续」算，保证真能走完 5 身位
var _zuan_tu_zui_duo := 4  # 最多串几条（读能力表 fu_shu_zhi）
var _you_ling_dan: Array[Dictionary] = []  # 幽灵齐射待落弹：[{dian, sheng_yu}]
var _fu_chong_sheng_yu := 0.0  # 破空俯冲跃水剩余
var _fu_chong_li_chang := false  # 离场态：只可调落点，屏蔽嘴圈/咬/吃/其他主动
var _fu_chong_ban_jing := 0.0
var _fu_chong_shang_hai := 0.0
var _huan_feng_sheng_yu := 0.0  # 唤风剩余
var _huan_feng_fang := Vector2.RIGHT  # 洋流方向（施放瞬间定格）
var _huan_feng_bei := 1.3  # 同向加速倍率
var _huan_feng_ni_bei := 0.75  # 逆向 NPC 减速倍率
var _ji_guan_sheng_yu := 0.0  # 棘冠反甲剩余
var _ji_guan_fan_bei := 0.4
var _ji_guan_du := 25.0
var _kong_que_sheng_yu := 0.0  # 孔雀幻影剩余
var _kong_que_ying: Array[Node2D] = []  # 幻影节点（2 个）
var _kong_que_ming_zhong := {}  # 幻影已毒过的 NPC：instance_id -> true
var _kong_que_xiang := 0.0  # 幻影绕圈相位
var _shi_hua_qian_yao := 0.0  # 石化之瞳施法前摇剩余
var _shi_hua_neng: NengLi = null
var _jin_shen_ji_shi := 0.0  # 近身即麻：每 1 秒结算一次
var _gong_sheng_ji_shi := 0.0  # 共生海葵：每 4 秒结算一次
var _duo_tou_chuang_kou := 0.0  # 多头容错：掉肉后的 3 秒放电技能免费窗

@onready var zui_qu: Area2D = $ZuiQu  # 嘴圈（吃）：够大才吞——收益的唯一入口
@onready var yao_qu: Area2D = $YaoQu  # 咬击区（咬）：够 0.6 倍就能咬，把大鱼咬小再吞
@onready var shang_qu: Area2D = $ShangQu  # 伤区（伤）：对方 ≥ 我 ×1.1 才掉体型——代价的唯一入口
@onready var chi_qu: Area2D = $ChiQu  # 吸附区（磁吸）：只打标记，判定不归它管——分行为须分 Area2D
@onready var rou_qu: Area2D = $RouQu  # 鱼肉区（吃鱼肉）：只认 layer 4 的鱼肉块
@onready var wudi_dingshi: Timer = $WudiDingshi  # 无敌计时器


func _ready() -> void:
	# 形态必须在体型缩放之前应用：先改速度/嘴巴/转向与贴图，再按新等级算 scale
	var xing_tai := ZhangBen.dang_qian_xing_tai
	if xing_tai != null:
		ying_yong_xing_tai(xing_tai)
	# 继续游戏：账本已经恢复了进化形态 → 关掉已进化的数值与外观（未进化时是 null，不动）
	if ZhangBen.dang_qian_jin_hua != null:
		_ying_yong_jin_hua(ZhangBen.dang_qian_jin_hua)
	_chong_suan_ti_xing_ji_zhun()  # 形态 + 进化外观都定下来后再量内容宽：因子只认最终贴图
	dang_qian_jiao = 0.0  # 开局朝右（贴图默认方向）
	scale = _ti_xing_vector()  # 开局体型=开局血量：场景里的 scale 只是编辑器占位
	add_to_group("player")  # NPC 靠这个组找到玩家，判断自己是不是“红光可吃”
	$AnimatedSprite2D.play("you")  # 播 4 帧游动动画（场景里 autoplay 也开了，这里显式写清意图）
	zui_qu.area_entered.connect(_on_zui_qu_entered)
	shang_qu.area_entered.connect(_on_shang_qu_entered)
	chi_qu.area_entered.connect(_on_chi_qu_entered)
	chi_qu.area_exited.connect(_on_chi_qu_exited)
	wudi_dingshi.timeout.connect(_jiechu_wudi)
	# 只连 ti_xing_bian_hua：升级回满、受伤扣血、吃东西回血都会广播它——
	# 一个信号管全部“显示体型变了”，避免和 sheng_ji 两条 tween 抢同一个 scale。
	# TASK-019：sheng_ji 另作升级反馈（0.6 秒免伤 + 子精灵脉冲），不碰根节点 scale。
	ZhangBen.ti_xing_bian_hua.connect(_on_ti_xing_bian_hua)
	ZhangBen.sheng_ji.connect(_on_sheng_ji)  # 只连玩家实例：升级瞬间免伤，YuNpc 不连
	ZhangBen.si_wang.connect(_si_wang)  # 体型（血量）归零：切结算
	ZhangBen.jin_hua_wan_cheng.connect(_on_jin_hua_wan_cheng)  # 进化：换外观 + 数值 ×1.5


func ying_yong_xing_tai(xing_tai: XingTai) -> void:
	# 应用形态数值与外观：速度/嘴巴/转向 + SpriteFrames
	# 根 scale 仍由体型决定（碰撞圈一起缩放），这里不碰 scale，也不用 modulate
	if xing_tai == null:
		return
	yidong_sudu = maxf(1.0, xing_tai.yi_dong_su_du)
	zui_ba = maxf(0.01, xing_tai.zui_ba)
	zhuanxiang_ji_su = maxf(0.1, xing_tai.zhuan_xiang_ji_su)
	if xing_tai.dong_hua != null:
		$AnimatedSprite2D.sprite_frames = xing_tai.dong_hua
		$AnimatedSprite2D.play("you")
	$AnimatedSprite2D.flip_h = false
	$AnimatedSprite2D.rotation = 0.0
	_chong_suan_ti_xing_ji_zhun()  # 换了形态就换贴图：归一化因子要跟着重算（scale 仍由体型补间管）


func _chong_suan_ti_xing_ji_zhun() -> void:
	# 量当前 you 动画的内容宽高，算出「同体型等宽」的归一化因子
	# 只量站姿动画（you）：玩家判断大小看的就是这一帧，攻击帧的挥砍/水花不参与
	var jing_ling := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if jing_ling == null or jing_ling.sprite_frames == null:
		return
	var kuang := jing_ling.sprite_frames
	xing_xiang_bi = TiXingGuiYi.xing_xiang_bi(kuang, &"you")
	_ti_xing_nei_rong = TiXingGuiYi.zui_da_nei_rong(kuang, &"you")


func _ti_xing_vector() -> Vector2:
	# 体型→缩放向量：曲线 × 形态归一化因子
	# 玩家与 NPC 共用同一条曲线；因子让「可见内容宽」只由体型决定，不吃画布留白的亏
	return Vector2.ONE * ZhangBen.ti_xing_dao_chi_du(tixing) * xing_xiang_bi


func _on_jin_hua_wan_cheng(jin_hua: JinHua) -> void:
	# 进化完成：换进化形态外观 + 数值 ×1.5
	# 只做一次闪白：体型缩放已经由账本的 ti_xing_bian_hua（先一步发出）用同一条 tween 管，
	# 这里再碰 scale 会两条补间抢同一个属性
	if jin_hua == null:
		return
	_ying_yong_jin_hua(jin_hua)
	TeXiaoKu.bo_fan_kui(&"jin_hua", get_parent(), global_position, null,
			1.0, {"shi_zhe": self})  # 进化完成：环身白金爆发，随体型
	jin_ru_wudi(ZhangBen.jin_hua_yan_chu_shi_chang)  # 进化演出 1.7 秒免伤（策划案 v0.18 8.6）
	YinXiang.fang(&"sheng_ji")  # 复用升级琶音：专属进化音效待音频补
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	var tw := create_tween()
	tw.tween_property(ben, "modulate", Color(1.6, 1.9, 2.0), 0.12)
	tw.tween_property(ben, "modulate", Color.WHITE, 0.28)
	# 精灵缩放脉冲 1 → 1.18 → 1：和根节点（体型）的补间分属两层，不会互相抢 scale
	var mai := create_tween()
	mai.tween_property(ben, "scale", Vector2.ONE * 1.18, 0.35).set_trans(Tween.TRANS_SINE)
	mai.tween_property(ben, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


func _on_sheng_ji(_deng_ji: int) -> void:
	# TASK-019：升级瞬间给 0.6 秒无敌（避免刚升级就被同一口咬残）+ 子精灵 1→1.16→1 脉冲
	# 只动 AnimatedSprite2D.scale；根节点 scale 仍归 ti_xing_bian_hua 的体型补间
	jin_ru_wudi(0.6)
	TeXiaoKu.bo_fan_kui(&"sheng_ji", get_parent(), global_position, null,
			1.0, {"shi_zhe": self})  # 升级金光，随体型放大
	if _sheng_ji_tui != null:
		_sheng_ji_tui.kill()  # 连续升级：旧脉冲先停，避免两条 tween 抢同一个子节点 scale
	var jing_ling := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if jing_ling == null:
		return
	jing_ling.scale = Vector2.ONE
	_sheng_ji_tui = create_tween()
	_sheng_ji_tui.tween_property(jing_ling, "scale", Vector2.ONE * 1.16, 0.18) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_sheng_ji_tui.tween_property(jing_ling, "scale", Vector2.ONE, 0.27) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func jin_ru_wudi(shi_chang: float = 1.0) -> void:
	# 无敌 N 秒：进化演出等“剧情性免伤”走这里；平时受伤仍由 _shoushang 自己开 1 秒
	# 计时到点统一走 _jiechu_wudi（解无敌 + 恢复本色）
	wudi = true
	wudi_dingshi.start(maxf(0.01, shi_chang))


func she_yan_chu_kong_zhi(kai: bool) -> void:
	# 人类战九图拼合演出：锁住移动/吞噬/自动咬，只保留冷却与消化
	# 开演先取消正在放的主动技，免得演出结束后带着半个冲刺/电网回来
	yan_chu_kong_zhi = kai
	if kai:
		_qu_xiao_shi_fang()
		fang_xiang = Vector2.ZERO
		dang_qian_su_du = 0.0
		$AnimatedSprite2D.modulate = Color.WHITE


func _ying_yong_jin_hua(jin_hua: JinHua) -> void:
	# 进化数值与外观：速度/嘴巴/转向 ×进化倍率（体型上限由账本乘，不在这里重复）
	# 外观优先级：4 帧游泳动画（美术后续补）→ 静态侧视图单帧兜底（当前就是这条）
	if jin_hua == null:
		return
	var bei := maxf(1.0, jin_hua.shu_zhi_bei)
	yidong_sudu *= bei
	zui_ba *= bei
	zhuanxiang_ji_su *= bei
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	if jin_hua.dong_hua != null:
		ben.sprite_frames = jin_hua.dong_hua
	elif jin_hua.tie_tu != null:
		ben.sprite_frames = _dan_zhen_dong_hua(jin_hua.tie_tu)
	ben.flip_h = false
	ben.rotation = 0.0
	ben.play(&"you")
	# 进化换了整套贴图：归一化因子必须重算并立刻落 scale
	# 账本的体型补间可能正往旧形态的目标值跑——先杀掉，否则旧目标会把鱼拉到错误大小
	_chong_suan_ti_xing_ji_zhun()
	if _ti_xing_tui != null and _ti_xing_tui.is_valid():
		_ti_xing_tui.kill()
	scale = _ti_xing_vector()


func _dan_zhen_dong_hua(tu: Texture2D) -> SpriteFrames:
	# 单帧 SpriteFrames：游泳帧未到位时，用进化静态图充当“1 帧游动动画”
	# 好处：AnimatedSprite2D 的播放/翻转逻辑一行不用改，后续换成 4 帧 .tres 即无缝替换
	var zhen := SpriteFrames.new()
	zhen.add_animation(&"you")
	zhen.set_animation_loop(&"you", true)
	zhen.set_animation_speed(&"you", 1.0)
	zhen.add_frame(&"you", tu)
	return zhen


func _process(delta: float) -> void:
	_yao_ji_leng_que = maxf(0.0, _yao_ji_leng_que - delta)
	_shou_dong_leng_que = maxf(0.0, _shou_dong_leng_que - delta)  # 手动键独立冷却：自动咬不碰它
	# 咬中后的接触减免窗口：演出/失控里也照常倒数，不因早退卡住
	_yao_ji_mian_shang_ji_shi = maxf(0.0, _yao_ji_mian_shang_ji_shi - delta)
	if _yao_ji_mian_shang_ji_shi <= 0.0:
		_yao_ji_mian_shang_mu = null
	_zou_xiao_hua(delta)  # 消化槽照走：失控时肚子里的东西也在消化
	_geng_xin_zhu_dong(delta)  # 主动冷却/持续效果：失控也倒数，但失控会打断施放
	_geng_xin_beidong_aur(delta)  # 被动常驻光环脉冲（TASK-032）：肾上腺 / 隐匿气息
	# 九图拼合演出：位置/朝向由演出主动画接管；不扫嘴圈、不自动咬、不吃鱼肉
	if yan_chu_kong_zhi:
		dang_qian_su_du = 0.0
		return
	# 控制条满（电麻/毒晕）：任人宰割——不能游、不能咬、不能吃，只能挨打
	if ZhangBen.zai_kong_zhi():
		_qu_xiao_shi_fang()  # 失控打断极速/冲撞/隐身：醒来重新按键
		_kong_zhi_zhong(delta)
		return
	$AnimatedSprite2D.modulate = Color.WHITE  # 失控结束：恢复本色
	if _dian_ma_biao_xian > 0.0:
		$AnimatedSprite2D.modulate = Color(0.55, 0.85, 1.0)  # 放电闪蓝
	elif _ying_ke_sheng_yu > 0.0:
		$AnimatedSprite2D.modulate = Color(0.65, 0.9, 1.0)  # 硬壳护体：缩壳期间泛青
	elif _xue_xing_sheng_yu > 0.0:
		# 血腥狂热：窗口期持续泛红，和狂暴撕咬同一套“看得见的状态色”
		$AnimatedSprite2D.modulate = Color(1.0, 0.45, 0.45, 0.45 if yin_shen else 1.0)
	elif _kuang_bao_sheng_yu > 0.0:
		# 狂暴窗口持续泛红：特效只有 0.25 秒，光靠一次性特效玩家看不清“我现在还在狂暴”
		$AnimatedSprite2D.modulate = Color(1.0, 0.55, 0.55, 0.45 if yin_shen else 1.0)
	elif yin_shen:
		$AnimatedSprite2D.modulate.a = 0.45  # 潜伏半透明
	if _chong_zhuang_sheng_yu > 0.0:
		_chong_zhuang(delta)  # 冲撞分支：直线冲、撞一次结算一次，跳过嘴圈吞/自动咬
		return
	if _zuan_tu_sheng_yu > 0.0:
		_zuan_tu(delta)  # 螺旋钻突分支：4 倍速直线穿透，跳过嘴圈吞/自动咬
		return
	# 速度层：有方向就加速到 yidong_sudu（极速时 ×倍率），松手就平滑减到 0
	# 肾上腺（条件加速）与灵敏尾鳍满层追击在这里并进目标速度，走同一条 move_toward
	# A9：每升一级体型，速度 -4%（下限 35%）——大体型代价，和「不容易被吞」对冲
	var mu_biao_su_du := yidong_sudu * _su_du_bei_lv * _ti_xing_su_du_bi() if fang_xiang != Vector2.ZERO else 0.0
	# 站桩：九头电网施放期间 / 石化之瞳前摇 / 棘冠反甲（放弃机动）——不能游，但朝向照常跟手（提前瞄下一招）
	if _dian_wang_sheng_yu > 0.0 or _shi_hua_qian_yao > 0.0 or _ji_guan_sheng_yu > 0.0:
		mu_biao_su_du = 0.0
	# 唤风：顺流同向 +30%（点积 > 0 = 顺着洋流游）
	if _huan_feng_sheng_yu > 0.0 and fang_xiang != Vector2.ZERO \
			and fang_xiang.normalized().dot(_huan_feng_fang) > 0.0:
		mu_biao_su_du *= _huan_feng_bei
	# 探照灯减速：只压目标速度，不碰冲刺/冲撞（那些分支在前面直接 return）
	if _wai_bu_jian_su_sheng_yu > 0.0:
		mu_biao_su_du *= _wai_bu_jian_su_bei
	mu_biao_su_du *= 1.0 + _shen_shang_xian_jia_su() + ZhangBen.bin_si_jia_su() \
			+ ZhangBen.bei_dong_fu_jia(&"ling_min_wei_qi", &"zhui_jia")
	dang_qian_su_du = move_toward(dang_qian_su_du, mu_biao_su_du, jia_su_du * delta)

	# 转向层：有输入才拧朝向；大鱼（tixing 大）拧得慢，小鱼灵活
	if fang_xiang != Vector2.ZERO:
		dang_qian_jiao = _zhuan_xiang(dang_qian_jiao, fang_xiang.angle(), delta)

	# 位移层：永远沿着"当前朝向"游，而不是直接朝摇杆方向瞬移
	if dang_qian_su_du > 0.1:
		position += Vector2.RIGHT.rotated(dang_qian_jiao) * dang_qian_su_du * delta
		_xian_zhi_zai_di_tu_nei()

	# 击退层：船锚命中后短距离推开；走独立位移，不吃速度/朝向，玩家仍能操作
	if _tui_kai_sheng_yu > 0.0:
		position += _tui_kai_fang * _tui_kai_su_du * delta
		_xian_zhi_zai_di_tu_nei()

	# 鱼头朝向当前朝向（贴图默认朝右，朝左时水平翻转）
	# 死区：纯上/下时 cos≈0，浮点符号会把鱼头甩向左边；|cos|<0.15 时保持上一帧朝向
	var heng_xiang := cos(dang_qian_jiao)
	if absf(heng_xiang) > 0.15:
		$AnimatedSprite2D.flip_h = heng_xiang < 0.0
	# 摆尾：sin 周期驱动，速度越快摆得越起劲；摆幅与体型反比（大鱼稳重）
	bai_shi_jian += delta
	var bai_fu := 0.12 / maxf(float(tixing), 0.2) * clampf(dang_qian_su_du / maxf(yidong_sudu, 1.0), 0.0, 1.0)
	$AnimatedSprite2D.rotation = sin(bai_shi_jian * 10.0) * bai_fu
	if not _fu_chong_li_chang:
		_chi_zui_bian()  # 每帧扫嘴圈：被咬小的鱼即使没出过嘴圈，也要能补吞
		if zi_dong_yao_ji and _yao_ji_leng_que <= 0.0 and _chong_zhuang_sheng_yu <= 0.0:
			_chang_shi_yao_ji()  # 咬击区里有咬得动的鱼：自动咬（0.5 秒一口）
		_chi_rou()  # 每帧查鱼肉区：鱼肉过保护期后即使原地重叠也能被吃（area_entered 不会再发一次）


func _kong_zhi_zhong(delta: float) -> void:
	# 失控表现：停住 + 发蓝 + 小幅抽搐（玩家一眼知道“现在动不了”）
	dang_qian_su_du = 0.0
	bai_shi_jian += delta
	$AnimatedSprite2D.modulate = Color(0.65, 0.8, 1.0)
	$AnimatedSprite2D.rotation = sin(bai_shi_jian * 30.0) * 0.05


func _zou_xiao_hua(delta: float) -> void:
	# 消化槽：先进先出，一口 3 秒；消化完才把经验记进账本
	# 消化中死亡 → 队列跟着玩家节点消失，经验白吞（策划案 8.4：死亡损失消化中的猎物）
	# 大胃王：每层 +15% 消化速度 → 有效时长 ÷(1+加成)，其余规则原样
	if _xiao_hua.is_empty():
		xiao_hua_jin_du = 0.0
		return
	var shi_chang := XIAO_HUA_SHI_CHANG / (1.0 + ZhangBen.bei_dong_zhi(&"da_wei_wang"))
	var dang_qian: Dictionary = _xiao_hua[0]
	dang_qian["sheng_yu"] = float(dang_qian["sheng_yu"]) - delta
	if float(dang_qian["sheng_yu"]) <= 0.0:
		_xiao_hua.pop_front()
		# 先记食谱再发经验：本次消化触发的升级弹窗已经能看到最新“最常吃”
		var neng = dang_qian.get("neng")
		if neng is NengLi:
			ZhangBen.ji_chi_yu(neng)
		if int(dang_qian["fen"]) > 0:
			ZhangBen.jia_jing_yan(int(dang_qian["fen"]))
		TeXiaoKu.bo_fan_kui(&"xiao_hua", get_parent(), global_position, null,
				1.0, {"shi_zhe": self})  # 消化完成：环身橙爆
		xiao_hua_jin_du = 0.0
		if not _xiao_hua.is_empty():
			_xiao_hua[0]["sheng_yu"] = shi_chang  # 下一口从满时长开始，不吃上一口的余数
		return
	xiao_hua_jin_du = clampf(1.0 - float(dang_qian["sheng_yu"]) / shi_chang, 0.0, 1.0)


func _geng_xin_zhu_dong(delta: float) -> void:
	# 主动能力时钟：冷却、极速、冲撞、潜伏都在这里倒数
	# 失控时也照样倒数（控 2 秒不该白赚 2 秒冷却），但失控会调 _qu_xiao_shi_fang 打断效果
	# 冷却表逐条倒数（归零保留条目不 erase：容量最多 4 项，len_que_sheng 缺项按 0 算不受影响）
	for bian_hao in zhu_dong_leng_que:
		zhu_dong_leng_que[bian_hao] = maxf(0.0, float(zhu_dong_leng_que[bian_hao]) - delta)
	# 进化专属：被动触发内部冷却 / 超压水刀蓄力（归零即放刃）
	for bian_hao in _nei_bu_leng_que:
		_nei_bu_leng_que[bian_hao] = maxf(0.0, float(_nei_bu_leng_que[bian_hao]) - delta)
	if _shui_dao_sheng_yu > 0.0:
		_shui_dao_sheng_yu = maxf(0.0, _shui_dao_sheng_yu - delta)
		if _shui_dao_sheng_yu <= 0.0:
			_fang_shui_dao()
	_dian_ma_biao_xian = maxf(0.0, _dian_ma_biao_xian - delta)
	# 机器船 debuff 时钟：探照灯减速、船锚击退（击退位移在 _process 里走独立通道）
	if _wai_bu_jian_su_sheng_yu > 0.0:
		_wai_bu_jian_su_sheng_yu = maxf(0.0, _wai_bu_jian_su_sheng_yu - delta)
		if _wai_bu_jian_su_sheng_yu <= 0.0:
			_wai_bu_jian_su_bei = 1.0
	if _tui_kai_sheng_yu > 0.0:
		_tui_kai_sheng_yu = maxf(0.0, _tui_kai_sheng_yu - delta)
	if _su_du_sheng_yu > 0.0:
		_su_du_sheng_yu = maxf(0.0, _su_du_sheng_yu - delta)
		if _su_du_sheng_yu <= 0.0:
			_su_du_bei_lv = 1.0
	if _chong_zhuang_sheng_yu > 0.0:
		_chong_zhuang_sheng_yu = maxf(0.0, _chong_zhuang_sheng_yu - delta)
		if _chong_zhuang_sheng_yu <= 0.0:
			$AnimatedSprite2D.rotation = 0.0
	if _yin_shen_sheng_yu > 0.0:
		_yin_shen_sheng_yu = maxf(0.0, _yin_shen_sheng_yu - delta)
		if _yin_shen_sheng_yu <= 0.0:
			_jie_chu_yin_shen()
	_zeng_yi_shi_chang(delta)  # 通用能力池：逆流/漩涡/狂暴/暴食/预警的倒计时与漩涡吸卷
	_lie_shou_sao_miao(delta)  # 猎手直觉：节拍扫描高亮（失控也照扫，纯表现不参与判定）
	_geng_xin_zhuan_shu(delta)  # G T1：专属主动持续效果 + 触发型被动节拍


func _zeng_yi_shi_chang(delta: float) -> void:
	# 通用能力池的持续状态时钟：逆流无敌 / 漩涡吸卷 / 狂暴窗口 / 暴食窗口 / 电感受器预警
	if _ni_liu_sheng_yu > 0.0:
		_ni_liu_sheng_yu = maxf(0.0, _ni_liu_sheng_yu - delta)
	if _xuan_wo_sheng_yu > 0.0:
		_xuan_wo_sheng_yu = maxf(0.0, _xuan_wo_sheng_yu - delta)
		_xuan_wo_ji_shi -= delta
		if _xuan_wo_ji_shi <= 0.0:
			_xuan_wo_ji_shi = 0.1  # 每 0.1 秒拉一把：10 像素/拍 ≈ 100 像素/秒的向心流速
			for mu in di_ren_lie():
				var cha := global_position - mu.global_position
				if cha.length() <= _xuan_wo_ban_jing:
					if mu.has_method("tui_kai"):
						mu.call("tui_kai", cha.normalized(), 10.0 * _xuan_wo_la_li)  # 船：no-op
					if mu.has_method("ding_zhu"):
						mu.call("ding_zhu", 0.4)  # 被卷住：反应延迟拉满（船有单次上限/抗性）
	if _kuang_bao_sheng_yu > 0.0:
		_kuang_bao_sheng_yu = maxf(0.0, _kuang_bao_sheng_yu - delta)
		if _kuang_bao_sheng_yu <= 0.0:
			_kuang_bao_bei_lv = 1.0
	if _bao_shi_sheng_yu > 0.0:
		_bao_shi_sheng_yu = maxf(0.0, _bao_shi_sheng_yu - delta)
		if _bao_shi_sheng_yu <= 0.0:
			_bao_shi_bei_lv = 1.0
	if _yu_jing_sheng_yu > 0.0:
		_yu_jing_sheng_yu = maxf(0.0, _yu_jing_sheng_yu - delta)
		if _yu_jing_sheng_yu <= 0.0 and _yu_jing_biao != null:
			_yu_jing_biao.visible = false
	if _ruo_dian_sheng_yu > 0.0:
		# 弱点洞察：锁定到期 / 目标被吃 / 目标已死，都立刻解除——加伤不留到下一个目标身上
		_ruo_dian_sheng_yu = maxf(0.0, _ruo_dian_sheng_yu - delta)
		if _ruo_dian_sheng_yu <= 0.0 or _ruo_dian_mu_biao == null \
				or not is_instance_valid(_ruo_dian_mu_biao) or bool(_ruo_dian_mu_biao.get("si_le")):
			_ruo_dian_mu_biao = null
			_ruo_dian_bei_lv = 1.0
	if _ying_ke_sheng_yu > 0.0:
		# 硬壳护体：到点脱壳，减伤清零（冷却仍在自己的表里照常走）
		_ying_ke_sheng_yu = maxf(0.0, _ying_ke_sheng_yu - delta)
		if _ying_ke_sheng_yu <= 0.0:
			_ying_ke_jian_shang = 0.0
	if _xue_xing_sheng_yu > 0.0:
		# 血腥狂热：到点散血，回体型加成与咬伤加成一起清
		_xue_xing_sheng_yu = maxf(0.0, _xue_xing_sheng_yu - delta)
		if _xue_xing_sheng_yu <= 0.0:
			_xue_xing_hui_bei = 0.0
			_xue_xing_yao_shang = 0.0


func _ruo_dian_bei(mu: Node) -> float:
	# 弱点洞察加伤：只对锁定目标生效（冲撞路径扫到别的鱼不加）
	if _ruo_dian_sheng_yu <= 0.0 or _ruo_dian_mu_biao == null or not is_instance_valid(_ruo_dian_mu_biao):
		return 1.0
	return _ruo_dian_bei_lv if mu == _ruo_dian_mu_biao else 1.0


func _bei_ci_bei(mu: Node) -> float:
	# 背刺直觉：从目标背后下口才加伤（目标朝右 → 我在它左侧算背后）
	# 判定只看水平朝向：鱼读贴图 flip_h，机械船走鸭子接口 mian_chao_fang()
	var jia := ZhangBen.bei_dong_zhi(&"bei_ci_zhi_jue")
	if jia <= 0.0 or mu == null or not is_instance_valid(mu):
		return 1.0
	var chao := 1.0
	if mu is YuNpc:
		var ti := mu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if ti == null:
			return 1.0
		chao = -1.0 if ti.flip_h else 1.0  # 目标面朝方向（水平单位向量）
	elif mu.has_method("mian_chao_fang"):
		chao = float(mu.call("mian_chao_fang"))
	else:
		return 1.0
	var cha: Vector2 = global_position - mu.global_position
	if cha.length_squared() < 0.001:
		return 1.0
	# 我在目标身后的判定：从目标指向我的方向，与它面朝方向点积为负
	return 1.0 + jia if cha.normalized().dot(Vector2(chao, 0.0)) < -0.3 else 1.0


func _jue_jing_bei(mu: Node) -> float:
	# 绝境反咬：目标体型比我大才触发；加成随“大多少”线性涨，到 2 倍体型吃满
	# 例：满档 +60%，咬 1.5 倍体型的鱼 → +30%；咬 2 倍及以上 → +60%
	# 机械船 tixing=99，鸭子读属性即可触发，不要求它是 YuNpc
	var zui_da := ZhangBen.bei_dong_zhi(&"jue_jing_fan_yao")
	if zui_da <= 0.0 or mu == null or not is_instance_valid(mu):
		return 1.0
	var ti_bi = mu.get("tixing")
	if ti_bi == null:
		return 1.0
	var mu_ti := maxf(0.0, float(ti_bi))
	if mu_ti <= tixing:
		return 1.0
	var cha_bi := clampf(mu_ti / maxf(tixing, 0.01) - 1.0, 0.0, 1.0)
	return 1.0 + zui_da * cha_bi


func _lie_shou_sao_miao(delta: float) -> void:
	# 猎手直觉：每 0.5 秒扫一圈，范围（260 像素 ×(1+层数加成)）内的 NPC 泛黄高亮
	# 玩家侧没有"感知半径"属性，策划案接线约定以 260 为基准（与路人鱼 gan_zhi 同值）
	_lie_shou_ji_shi -= delta
	if _lie_shou_ji_shi > 0.0:
		return
	_lie_shou_ji_shi = 0.5
	var jia := ZhangBen.bei_dong_zhi(&"lie_shou_zhi_jue")
	if jia <= 0.0:
		return
	var ju := 260.0 * (1.0 + jia)
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= ju and mu.has_method("shi_fang_gao_liang"):
			mu.call("shi_fang_gao_liang", 0.6)


func _qu_xiao_shi_fang() -> void:
	# 取消当前施放（切换主动 / 失控）：只清效果，不动冷却
	# 不碰 _dian_ma_biao_xian：那只是闪蓝表现，清不清都不影响判定
	_su_du_bei_lv = 1.0
	_su_du_sheng_yu = 0.0
	_chong_zhuang_sheng_yu = 0.0
	_chong_zhuang_ming_zhong.clear()
	_ni_liu_sheng_yu = 0.0  # 逆流无敌窗一并掐掉：失控里白嫖无敌太脏
	_xuan_wo_sheng_yu = 0.0
	_kuang_bao_sheng_yu = 0.0
	_kuang_bao_bei_lv = 1.0
	_ying_ke_sheng_yu = 0.0
	_ying_ke_jian_shang = 0.0
	_xue_xing_sheng_yu = 0.0
	_xue_xing_hui_bei = 0.0
	_xue_xing_yao_shang = 0.0
	_shui_dao_sheng_yu = 0.0  # 水刀蓄力被失控打断：不放刃、不退还冷却
	_shui_dao_neng = null
	# G T1：所有专属主动的持续效果一并掐断（冷却不退，和通用池同规则）
	_lei_bao_sheng_yu = 0.0
	_lei_bao_neng = null
	_dian_wang_sheng_yu = 0.0
	_ci_chang_sheng_yu = 0.0
	_zuan_tu_sheng_yu = 0.0
	_zuan_tu_ming_zhong.clear()
	_you_ling_dan.clear()
	_fu_chong_sheng_yu = 0.0
	if _fu_chong_li_chang:
		_fu_chong_li_chang = false  # 取消俯冲：从离场态回到正常，落点数据一并作废
		_fu_chong_ban_jing = 0.0
		_fu_chong_shang_hai = 0.0
		if wudi:
			wudi_dingshi.stop()
			_jiechu_wudi()  # 俯冲的无敌随取消一起掐掉：不能白嫖一个持续无敌
	_huan_feng_sheng_yu = 0.0
	_ji_guan_sheng_yu = 0.0
	_kong_que_sheng_yu = 0.0
	_qing_kong_que_ying()
	_shi_hua_qian_yao = 0.0
	_shi_hua_neng = null
	$AnimatedSprite2D.rotation = 0.0
	_jie_chu_yin_shen()


func _jie_chu_yin_shen() -> void:
	# 破隐：被咬 / 咬中 / 到期 / 切换主动都走这里；本就没潜伏时什么也不做
	if not yin_shen and _yin_shen_sheng_yu <= 0.0 and not _qian_fu_zhun_bei:
		return
	yin_shen = false
	_yin_shen_sheng_yu = 0.0
	_qian_fu_zhun_bei = false
	$AnimatedSprite2D.modulate.a = 1.0


func _zheng_zai_shi_fang() -> bool:
	# 施放中：技能按钮据此变灰；冲撞期间还要屏蔽嘴圈吞/自动咬
	# 通用能力池的持续型主动（逆流/漩涡/狂暴）与极速/冲撞/潜伏同规则互斥
	return _su_du_sheng_yu > 0.0 or _chong_zhuang_sheng_yu > 0.0 or _yin_shen_sheng_yu > 0.0 \
			or _ni_liu_sheng_yu > 0.0 or _xuan_wo_sheng_yu > 0.0 or _kuang_bao_sheng_yu > 0.0 \
			or _ying_ke_sheng_yu > 0.0 or _xue_xing_sheng_yu > 0.0 or _shui_dao_sheng_yu > 0.0 \
			or _zuan_tu_sheng_yu > 0.0 or _dian_wang_sheng_yu > 0.0 or _shi_hua_qian_yao > 0.0 \
			or _fu_chong_sheng_yu > 0.0


func leng_que_sheng(bian_hao: StringName) -> float:
	# 冷却剩余读数：缺项按 0（就绪）算——没释放过的能力天生就绪；技能按钮和测试统一走它
	return float(zhu_dong_leng_que.get(bian_hao, 0.0))


func shi_fang_zhu_dong(neng: NengLi) -> bool:
	# 主动能力唯一释放入口：按传入能力分派（按钮 bind 序号回查、测试直传）；成功才进它自己的冷却
	# 不做无参版本：无参就得定义「默认释放谁」——那是新的隐性状态，宁可让调用方显式传
	if neng == null or not neng.shi_zhu_dong():
		return false
	# 专属技归属校验：按钮回查/未来任何旁路传进来的技能，形态不匹配一律放不出
	if not ZhangBen.neng_li_ke_yong(neng):
		return false
	if ZhangBen.zai_kong_zhi() or _zheng_zai_shi_fang():
		return false  # 失控 / 正在施放：任何主动都按不动（极速/冲撞同时开会互相干扰速度）
	if leng_que_sheng(neng.bian_hao) > 0.0:
		return false  # 该能力自己的冷却：各主动独立计时
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)  # 当前档位：升档改数值与冷却
	match neng.bian_hao:
		&"fang_dian_ma_bi":
			_shi_fang_fang_dian(neng, dang)
		&"ji_su_tu_jin":
			_shi_fang_ji_su(neng)
		&"chang_mao_chuan_ci":
			_shi_fang_chong_zhuang(neng)  # 剑鱼穿刺：直线冲刺 + 路径伤害
		&"ruo_dian_dong_cha":
			if not _shi_fang_ruo_dian(neng, dang):
				return false  # 视野里没有鱼：空放不扣冷却、不响技能音
		&"qian_fu_tu_xi":
			_shi_fang_qian_fu(neng)
		&"yu_lei_chong_ci":
			_shi_fang_chong_zhuang(neng)  # 鱼雷冲刺：直线冲刺 + 路径伤害
		&"ni_liu_shan_bi":
			_shi_fang_ni_liu(neng, dang)
		&"xuan_wo":
			_shi_fang_xuan_wo(neng, dang)
		&"kuang_bao_si_yao":
			_shi_fang_kuang_bao(neng, dang)
		&"ying_ke_hu_ti":
			_shi_fang_ying_ke(neng, dang)
		&"you_er_qi_pao":
			_shi_fang_you_er(neng, dang)
		&"xue_xing_kuang_re":
			_shi_fang_xue_xing(neng, dang)
		&"tai_sui_ge_rou":
			if not _shi_fang_tai_sui_ge_rou(neng):
				return false  # 体型不足 1 级：割不动，空放不扣冷却
		&"qiang_suan_pen_tu":
			_shi_fang_qiang_suan_pen_tu(neng, dang)
		&"chao_ya_shui_dao":
			_shi_fang_chao_ya_shui_dao(neng, dang)
		# ---- G T1 专属主动（2026-11-08）----
		&"lei_bao_zhao_huan":
			_shi_fang_lei_bao(neng, dang)
		&"jiu_tou_dian_wang":
			_shi_fang_dian_wang(neng, dang)
		&"ci_chang_hu_bi":
			_shi_fang_ci_chang(neng, dang)
		&"luo_xuan_zuan_tu":
			_shi_fang_zuan_tu(neng, dang)
		&"ju_du_tu_ci":
			if not _shi_fang_ju_du(neng, dang):
				return false  # 前方没有目标：空放不扣冷却
		&"kong_jian_lie_feng":
			_shi_fang_kong_jian(neng, dang)
		&"huan_feng":
			_shi_fang_huan_feng(neng, dang)
		&"you_ling_qi_she":
			_shi_fang_you_ling(neng, dang)
		&"po_kong_fu_chong":
			_shi_fang_fu_chong(neng, dang)
		&"kong_que_huan_ying":
			_shi_fang_kong_que(neng, dang)
		&"shi_hua_zhi_tong":
			if not _shi_fang_shi_hua(neng, dang):
				return false  # 扇形内没有目标：不空放
		&"ji_guan_fan_jia":
			_shi_fang_ji_guan(neng, dang)
		_:
			# H2/H3/H6/H7/H10/H11 剩余 18 条主动：按鱼种模块分派（scripts/zhuan_shu_ku/）
			# 模块返回 false（空放/条件不足）时不扣冷却、不播音效——与上面各分支同一口径
			if not ZHUAN_SHU.shi_fang(self, neng, dang):
				return false
	_zhao_huan_xu_ying(neng)  # 替身虚影：技能真正放出来才浮现（空放/被门禁挡下不演）
	# F：按技能 id 挑起手音——冲刺 whoosh / 电 / 毒 / 漩涡 / 声呐，表外用通用反馈
	var yin: StringName = SHI_FANG_YIN.get(neng.bian_hao, &"fang_neng_li")
	YinXiang.fang(yin)
	zhu_dong_leng_que[neng.bian_hao] = neng.dang_zhi(&"leng_que", dang) \
			* ZHUAN_SHU.wen(self, &"leng_que_bei", {"neng": neng})  # 顺风翼等：冲刺类冷却缩短
	return true


func _zhao_huan_xu_ying(neng: NengLi) -> void:
	# 技能替身虚影（缺口 20）：放主动技的瞬间，身后浮现「这招来自哪条鱼」的半透明影子
	# 纯表现层：不建碰撞、不进组、不参与任何判定；通用池没有来源鱼 → 用玩家自己的形态图当替身
	# 挂在玩家父节点上而不是玩家身上：不继承本体的体型缩放，沉没/死亡时影子也能自己淡完
	var tu := _xu_ying_tie_tu(neng)
	if tu == null or not is_inside_tree() or get_parent() == null:
		return
	var gen := Node2D.new()
	gen.name = "XuYing"  # 固定名：测试按名找，重名时 Godot 自动加后缀（允许连放）
	var ying := Sprite2D.new()
	ying.name = "Ying"
	ying.texture = tu
	ying.modulate = Color(0.6, 0.9, 1.0, 0.0)
	ying.flip_h = cos(dang_qian_jiao) < 0.0  # 影子跟本体同向（贴图默认朝右）
	gen.add_child(ying)
	get_parent().add_child(gen)
	# 位置在身后（当前朝向的反方向）：距离按本体大小走，大鱼影子也贴得住
	gen.global_position = global_position - Vector2.RIGHT.rotated(dang_qian_jiao) * 70.0 * scale.x
	gen.scale = scale * XU_YING_DA_XIAO
	gen.z_index = z_index - 1  # 压在本体后面
	var tw := gen.create_tween()
	tw.tween_property(ying, "modulate:a", XU_YING_TOU_MING, 0.1)
	tw.parallel().tween_property(gen, "scale", scale * (XU_YING_DA_XIAO + 0.45), XU_YING_SHAN_XIAN)
	tw.tween_property(ying, "modulate:a", 0.0, 0.35)
	tw.finished.connect(gen.queue_free)  # 演完自清：不留给下一局，也不堆节点


func _xu_ying_tie_tu(neng: NengLi) -> Texture2D:
	# 虚影贴图：进化专属技优先用「进化后形态贴图」（交接文档：虚影 = 进化形态）；
	# 鱼种能力用来源鱼的静态侧视图；通用池回退玩家当前形态（每个主动都有演出）
	if neng.shi_zhuan_shu():
		var jin_hua := JinHuaKu.zhao(neng.suoshu_xing_tai)
		if jin_hua != null and jin_hua.tie_tu != null:
			return jin_hua.tie_tu
	var lu_jing: String = XU_YING_YU_LU.get(neng.lai_yuan, "")
	if lu_jing != "":
		var yz: YuZhong = load(lu_jing)
		if yz != null and yz.tie_tu != null:
			return yz.tie_tu
	var xing_tai := ZhangBen.dang_qian_xing_tai
	if xing_tai != null:
		if xing_tai.tie_tu != null:
			return xing_tai.tie_tu
		if xing_tai.dong_hua != null:
			return xing_tai.dong_hua.get_frame_texture(&"you", 0)
	# 兜底：形态已被复位（账本 chong_zhi 会清 dang_qian_xing_tai）时，直接读本体正在用的动画帧
	var ben_ti := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if ben_ti != null and ben_ti.sprite_frames != null:
		return ben_ti.sprite_frames.get_frame_texture(&"you", 0)
	return null


func di_ren_lie() -> Array[Node2D]:
	# 统一敌人列表：普通鱼（"yu_npc"）+ 机械船（"ji_qi_chuan"）
	# 船单独成组、绝不混入 "yu_npc"，避免 NPC 吞噬/刷怪/同类逻辑把它当鱼；
	# 这里用鸭子过滤（只要求 Node2D 且有 si_le），去重后供玩家技能与被动扫描。
	var lie: Array[Node2D] = []
	if not is_inside_tree():
		return lie
	var yi_lie := {}
	for zu in [&"yu_npc", &"ji_qi_chuan"]:
		for node in get_tree().get_nodes_in_group(zu):
			var mu := node as Node2D
			if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")):
				continue
			var jian := mu.get_instance_id()
			if yi_lie.has(jian):
				continue
			yi_lie[jian] = true
			lie.append(mu)
	return lie


func _ji_neng_dui_bi_ti(mu) -> float:
	# 技能公式里的「对方体型」：机械船 tixing=99 不能直接进 3% 咬伤公式，
	# 由船提供 ji_neng_dui_bi_ti_xing()（用玩家体型作参照）；普通鱼仍返回真实体型。
	if mu == null or not is_instance_valid(mu):
		return 0.0
	if not mu is YuNpc and mu.has_method("ji_neng_dui_bi_ti_xing"):
		return float(mu.call("ji_neng_dui_bi_ti_xing"))
	var ti = mu.get("tixing")
	return float(ti) if ti != null else 0.0


func zhan_dou_bai_fen_shang(mu, bai_fen: float) -> void:
	# 百分比直伤统一入口：鱼保留原公式（tixing×百分比，首领减半）；
	# 机械船走 shou_dao_ji_neng_bai_fen（max(xue)×百分比×0.5），绝不用船 tixing=99 爆表。
	if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")) or bai_fen <= 0.0:
		return
	if not mu is YuNpc and mu.has_method("shou_dao_ji_neng_bai_fen"):
		mu.call("shou_dao_ji_neng_bai_fen", bai_fen, self)
		return
	if not mu.has_method("shou_zhi_jie_shang"):
		return
	var bi := 0.5 if bool(mu.get("shi_boss")) else 1.0
	var ti = mu.get("tixing")
	mu.call("shou_zhi_jie_shang", (float(ti) if ti != null else 0.0) * bai_fen / 100.0 * bi)


func _shi_fang_fang_dian(neng: NengLi, dang: int) -> void:
	# 放电麻痹：以玩家为圆心，半径内所有敌人叠电麻条；主值 100 = 一次满条 → 失控 2 秒
	# 只打别人，不电自己——玩家的电鳗能力是猎人技能
	# 鸣雷鳞：范围 +30%、电麻 +25%（两条都只在这张被动持有生效）
	var ban := ji_neng_ban_jing(neng, dang, 0.5) * _dian_xi_fan_bei()
	var liang := neng.shu_zhi * _dian_xi_ji_bei()
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= ban and mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", liang)
	_dian_ma_biao_xian = 0.15  # 闪蓝 0.15 秒（表现层，_process 里读）
	# v2：电圈直径 = 实际判定直径（ban 已含体型缩放与鸣雷鳞加成），缺资源回退旧电圈
	if TeXiaoKu.bo_ming(&"jn_fang_dian", get_parent(), global_position, ban * 2.0) == null:
		TE_XIAO.fang_dian(get_parent(), global_position, 1.3)  # 范围型技能放大 30%：手机上一眼能看见电圈
	# 鸣雷鳞（被动）：电系施放时鳞间电场亮一圈——范围/积累加成的可见凭证（TASK-032）
	if _dian_xi_fan_bei() > 1.0:
		TeXiaoKu.bo_bei_dong(&"ming_lei_lin", self)


func _shi_fang_ji_su(neng: NengLi) -> void:
	# 极速突进：0.8 秒内目标速度 ×2；转向仍按体型，不锁方向
	_su_du_bei_lv = maxf(1.0, neng.shu_zhi)
	_su_du_sheng_yu = maxf(0.01, neng.chi_xu)
	if fang_xiang != Vector2.ZERO:
		dang_qian_su_du = maxf(dang_qian_su_du, yidong_sudu * _su_du_bei_lv)
	# v2 极速突进：青白冲刺条沿朝向甩出，长度跟当前体长；旧版没有特效，缺资源即静默跳过
	var fang := fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	TeXiaoKu.bo_ming(&"jn_ji_su", get_parent(),
			global_position + fang.normalized() * ti_chang() * 0.6,
			ti_chang() * 1.5, {"fan": fang.x < 0.0})


func _shi_fang_chong_zhuang(neng: NengLi) -> void:
	# 蛮力冲撞 / 长矛穿刺：锁死施放瞬间的方向，直线冲刺；每目标只撞一次，不整吞
	var fang := fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)  # 没按摇杆：沿当前朝向冲
	_chong_zhuang_fang = fang.normalized()
	_chong_zhuang_su_du = maxf(1.0, neng.fu_shu_zhi)
	_chong_zhuang_shang_hai = maxf(0.0, neng.shu_zhi)
	_chong_zhuang_sheng_yu = maxf(0.01, neng.chi_xu)
	_chong_zhuang_ming_zhong.clear()
	dang_qian_jiao = _chong_zhuang_fang.angle()
	if absf(_chong_zhuang_fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = _chong_zhuang_fang.x < 0.0
	var fan_xiang := _chong_zhuang_fang.x < 0.0
	if neng.bian_hao == &"yu_lei_chong_ci":
		# 鱼雷冲刺起手：喷焰鱼雷沿冲刺方向轰出（宽度随体长拉长）；长矛穿刺 / 蛮力冲撞不播这套特效
		if TeXiaoKu.bo_ming(&"jn_yu_lei", get_parent(), global_position,
				ti_chang() * 1.8, {"fan": fan_xiang}) == null:
			TE_XIAO.yu_lei(get_parent(), global_position)
	elif neng.bian_hao == &"chang_mao_chuan_ci":
		# 长矛穿刺：钢白矛影沿冲刺方向甩出，长度随体长（v2 补全分配）
		TeXiaoKu.bo_ming(&"jn_chang_mao", get_parent(), global_position,
				ti_chang() * 1.8, {"fan": fan_xiang})


func _shi_fang_ruo_dian(neng: NengLi, dang: int) -> bool:
	# 弱点洞察：锁定视野半径内体型最大的敌人（含首领/机械船），亮出它的等级；持续期对它加伤
	# 返回 false = 视野里没有敌人：调用方不扣冷却（空放不罚）
	var mu: Node2D = null
	var ban := ji_neng_ban_jing(neng, dang, 0.5)
	for lie_mu in di_ren_lie():
		if global_position.distance_to(lie_mu.global_position) > ban:
			continue
		var ti = lie_mu.get("tixing")
		var mu_ti := float(ti) if ti != null else 0.0
		if mu == null:
			mu = lie_mu
		else:
			var dang_ti = mu.get("tixing")
			if mu_ti > (float(dang_ti) if dang_ti != null else 0.0):
				mu = lie_mu
	if mu == null:
		return false
	_ruo_dian_mu_biao = mu
	_ruo_dian_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	_ruo_dian_bei_lv = maxf(1.0, neng.dang_zhi(&"shu_zhi", dang))
	if mu.has_method("xian_shi_deng_ji"):
		mu.call("xian_shi_deng_ji", _ruo_dian_sheng_yu)  # 头顶亮 Lv.N：看穿目标的分量
	# v2 弱点洞察：青绿扫描框套在锁定目标头顶，尺寸随目标体型
	TeXiaoKu.bo_ming(&"jn_ruo_dian", get_parent(),
			mu.global_position + Vector2(0.0, -TeXiaoKu.ti_gao(mu) * 0.9),
			TeXiaoKu.ti_kuan(mu) * 0.9, {"gen_sui": mu})
	return true


func _shi_fang_qian_fu(neng: NengLi) -> void:
	# 潜伏突袭：2 秒隐身 + 下一口 ×2；破隐时机 = 咬中 / 受伤 / 到期
	yin_shen = true
	_yin_shen_sheng_yu = maxf(0.01, neng.chi_xu)
	_qian_fu_zhun_bei = true
	$AnimatedSprite2D.modulate.a = 0.45
	# v2 潜伏突袭：暗青解构粒子在玩家身上收束，尺寸随体长
	TeXiaoKu.bo_ming(&"jn_qian_fu", get_parent(), global_position, ti_chang() * 1.2)


func _shi_fang_ni_liu(neng: NengLi, dang: int) -> void:
	# 逆流闪避：短无敌窗（档 2 起加长）；档 3（shu_zhi 覆写 ≥ 1）把身边的鱼推开一段
	_ni_liu_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 无敌窗开启瞬间的闪身特效；v2 青白相位残影，缺资源回退旧 ni_liu
	if TeXiaoKu.bo_ming(&"jn_ni_liu", get_parent(), global_position,
			ti_chang() * 1.2, {"fan": fang_xiang.x < 0.0}) == null:
		TE_XIAO.ni_liu(get_parent(), global_position)
	if neng.dang_zhi(&"shu_zhi", dang) >= 1.0:
		var ban := ji_neng_ban_jing(neng, dang, 0.5)
		for mu in di_ren_lie():
			var cha := mu.global_position - global_position
			if cha.length() > ban:
				continue
			if cha.length_squared() < 0.001:
				cha = Vector2.RIGHT.rotated(randf() * TAU)  # 完全重叠：随机方向弹开
			if mu.has_method("tui_kai"):
				mu.call("tui_kai", cha.normalized(), 130.0)  # 船：no-op，不推 boss


func _shi_fang_xuan_wo(neng: NengLi, dang: int) -> void:
	# 漩涡：以自身为涡心，持续把半径内的 NPC 往里卷（吸卷节奏见 _zeng_yi_shi_chang）
	_xuan_wo_ban_jing = ji_neng_ban_jing(neng, dang, 0.5)
	_xuan_wo_la_li = maxf(0.1, neng.shu_zhi)
	_xuan_wo_ji_shi = 0.0  # 第一拍立刻拉
	_xuan_wo_sheng_yu = maxf(0.01, neng.chi_xu)
	# 专属涡纹：以玩家为涡心；v2 直径 = 判定直径，涡纹循环到技能结束
	if TeXiaoKu.bo_ming(&"jn_xuan_wo", get_parent(), global_position,
			_xuan_wo_ban_jing * 2.0, {"chi_xu": _xuan_wo_sheng_yu}) == null:
		TE_XIAO.xuan_wo(get_parent(), global_position)


func _shi_fang_kuang_bao(neng: NengLi, dang: int) -> void:
	# 狂暴撕咬：窗口期内自动咬击全部按倍率结算（档 2 起窗口加长）
	_kuang_bao_bei_lv = maxf(1.0, neng.shu_zhi)
	_kuang_bao_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# v2：猩红怒气罩身 + 前方爪影，尺寸随体长；缺资源回退旧狂暴特效
	var fang := _chao_xiang_fang()
	if TeXiaoKu.bo_ming(&"jn_kuang_bao", get_parent(), global_position, ti_chang() * 1.3,
			{"gen_sui": self}) == null:
		TE_XIAO.kuang_bao(get_parent(), global_position, 1.25)  # 狂暴窗口开启：玩家身上亮出撕咬特效（放大 25%）
	TeXiaoKu.bo_ming(&"jn_kuang_bao_zhua", get_parent(),
			global_position + fang * ti_chang() * 0.8,
			ti_chang() * 0.9, {"fan": fang.x < 0.0})


func _shi_fang_ying_ke(neng: NengLi, dang: int) -> void:
	# 硬壳护体：缩进壳里，窗口内受到的伤害按比例削减；咬我的人被撞退
	# 数值口径：shu_zhi 是减伤比例（0.6 = 减 60%），不是倍率
	_ying_ke_jian_shang = clampf(neng.dang_zhi(&"shu_zhi", dang), 0.0, 0.9)
	_ying_ke_ban_jing = maxf(1.0, ji_neng_ban_jing(neng, dang, 0.5))
	_ying_ke_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	var bi := clampf(_ying_ke_ban_jing / 90.0, 0.9, 2.0)
	# v2 硬壳护体：灰白护盾成形，直径 = 实际判定圈；缺资源回退旧壳特效
	if TeXiaoKu.bo_ming(&"jn_ying_ke", get_parent(), global_position,
			_ying_ke_ban_jing * 2.0, {"gen_sui": self}) == null:
		TE_XIAO.ying_ke_hu_ti(get_parent(), global_position, bi)  # 缩壳成形：罩住玩家


func _shi_fang_you_er(neng: NengLi, dang: int) -> void:
	# 诱饵气泡：朝面前吐一颗会漂的泡；NPC 会优先去咬它，替玩家拉走仇恨
	var fang := fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	var qi := YouErQiPao.new()
	qi.chi_xu = maxf(0.1, neng.dang_zhi(&"chi_xu", dang))
	qi.ban_jing = maxf(1.0, ji_neng_ban_jing(neng, dang, 0.5))
	qi.zha_yun = neng.dang_zhi(&"zha_yun", dang) > 0.0  # 满档：咬破会被炸晕
	qi.position = global_position + fang.normalized() * 110.0
	# 吐泡起手：v2 金色气泡先亮一下再漂走，尺寸随玩家体长；缺资源回退旧泡
	if TeXiaoKu.bo_ming(&"jn_you_er", get_parent(), qi.position,
			maxf(70.0, ti_chang() * 0.9), {"chi_xu": qi.chi_xu}) == null:
		TE_XIAO.you_er_qi_pao(get_parent(), qi.position)
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(qi)
	else:
		get_parent().add_child(qi)


func _shi_fang_xue_xing(neng: NengLi, dang: int) -> void:
	# 血腥狂热：窗口内吃鱼回体型加倍；满档额外给咬伤加成
	_xue_xing_hui_bei = maxf(0.0, neng.dang_zhi(&"shu_zhi", dang))
	_xue_xing_yao_shang = maxf(0.0, neng.dang_zhi(&"yao_shang", dang))
	_xue_xing_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 血雾卷起：狂热开始；v2 红雾开花随体长，缺资源回退旧特效
	if TeXiaoKu.bo_ming(&"jn_xue_xing", get_parent(), global_position, ti_chang() * 1.3,
			{"gen_sui": self}) == null:
		TE_XIAO.xue_xing_kuang_re(get_parent(), global_position, 1.3)


func _xue_xing_hui(liang: float) -> float:
	# 血腥狂热的回体型加成：只放大“进食回复”，不碰升级回满与饥饿
	if _xue_xing_sheng_yu <= 0.0:
		return liang
	return liang * (1.0 + _xue_xing_hui_bei)


# ---- 进化专属主动（2026-11-06，P0：凹凸蜗牛鱼 3 分支）----

func _shen_wei() -> float:
	# 一「身位」的实际像素：贴图基准身长 × 当前体型缩放——大鱼放技能自然更远
	return SHEN_WEI_JI_CHU * maxf(scale.x, 0.01)


func ti_chang() -> float:
	# 当前实际体长（世界像素）：当前形态 you 动画的最大「可见内容宽」× root scale
	# 不用画布宽：美术留白不算鱼身，否则技能圈/地图边距会把空气当身体
	return _ti_xing_nei_rong.x * maxf(scale.x, 0.01)


func ti_gao() -> float:
	# 当前实际体高（世界像素）：同 ti_chang，用内容高——上下边界、上下夹取按鱼身真实高度算
	return _ti_xing_nei_rong.y * maxf(scale.x, 0.01)


func fan_wei_xiu_zheng(shijie_ban_jing: float, zui_xiao_bei := 0.5) -> float:
	# 视觉下限：范围圆/自身圆至少 0.5 体长，突进/直线至少 1.5 体长
	# 只修“显示/判定半径过小”，不乘额外身位——调用方原有的基因/状态乘数保持
	return maxf(shijie_ban_jing, ti_chang() * maxf(zui_xiao_bei, 0.0))


func ji_neng_ban_jing(neng: NengLi, dang: int, zui_xiao_bei := 0.5) -> float:
	# 技能半径唯一换算入口：ban_jing_shen_wei=true 按「身位」→世界像素；
	# false 按固定像素基准随体型缩放；最后统一过 fan_wei_xiu_zheng 的体长下限
	var ban := neng.dang_zhi(&"ban_jing", maxi(dang, 1))
	if ban <= 0.0:
		ban = neng.ban_jing
	var shijie := ban
	if neng.ban_jing_shen_wei:
		shijie = ban * _shen_wei()
	else:
		shijie = ban * maxf(1.0, scale.x)
	return fan_wei_xiu_zheng(shijie, zui_xiao_bei)


func yao_ji_ban_jing() -> float:
	# 咬击圈实际半径（世界像素）：YaoQu 跟着体型缩放——首领判断“你够得着我”时必须算上它
	return YAO_JI_BAN_JING_JI_CHU * maxf(scale.x, 0.01)


func _chao_xiang_fang() -> Vector2:
	# 施放方向：摇杆优先；没按摇杆就沿当前朝向（和冲撞同一口径）
	if fang_xiang != Vector2.ZERO:
		return fang_xiang.normalized()
	return Vector2.RIGHT.rotated(dang_qian_jiao)


func _ji_yin_bei() -> float:
	# 基因摄录：吃鱼获得的能力数值参数统一 ×1.5（单档被动，未持有返回 1.0）
	var bei := ZhangBen.bei_dong_zhi(&"ji_yin_she_lu")
	return bei if bei > 1.0 else 1.0


func _zhuan_shu_zhi(neng: NengLi, jian: StringName, dang: int) -> float:
	# 专属主动读表：冷却与 NPC 间隔不放大，其余数值（伤害/时长/半径/积累量）吃基因摄录
	var zhi := neng.dang_zhi(jian, dang)
	if jian != &"leng_que" and jian != &"npc_jian_ge":
		zhi *= _ji_yin_bei()
	return zhi


func nei_bu_leng_que_sheng(bian_hao: StringName) -> float:
	# 被动内部冷却读数：0 = 就绪（触发技按它限频）
	return float(_nei_bu_leng_que.get(bian_hao, 0.0))


func _dong_nei_bu_leng_que(bian_hao: StringName, miao: float) -> void:
	# 触发内部冷却：只延长不缩短，避免多条触发路径互相覆盖
	if miao <= 0.0:
		return
	_nei_bu_leng_que[bian_hao] = maxf(nei_bu_leng_que_sheng(bian_hao), miao)


func mei_ju_yong_ci(bian_hao: StringName) -> int:
	# 每局已用次数读数（亡灵骨躯等「每局 N 次」用）
	return int(_mei_ju_yong_ci.get(bian_hao, 0))


func hai_neng_yong_mei_ju(neng: NengLi) -> bool:
	# 每局次数校验：mei_ju_ci_shu=0 视为不限；用满即不可触发
	if neng == null or neng.mei_ju_ci_shu <= 0:
		return true
	return mei_ju_yong_ci(neng.bian_hao) < neng.mei_ju_ci_shu


func _ji_mei_ju_yong_ci(bian_hao: StringName) -> void:
	# 每局次数 +1：只在真正生效后调用
	_mei_ju_yong_ci[bian_hao] = mei_ju_yong_ci(bian_hao) + 1


func _shi_fang_tai_sui_ge_rou(neng: NengLi) -> bool:
	# 太岁割肉：割下 1 级体型化作大块诱饵肉；自己吃回按 2 块结算，但可能被大鱼抢走
	var qie := maxf(0.1, neng.shu_zhi)
	var ke_qie := ZhangBen.dang_qian_ti_xing - 0.5  # 永远给自己留半级：割肉不能自杀
	if ke_qie < 0.5:
		return false
	qie = minf(qie, ke_qie)
	ZhangBen.shou_shang(qie)
	_sa_you_er_rou(qie, maxf(1.0, neng.fu_shu_zhi), maxf(60.0, neng.ban_jing))
	# v2 太岁割肉：粉白肉雾在割肉处爆开，尺寸随当前体长；缺资源回退旧鳞闪
	if TeXiaoKu.bo_ming(&"tai_sui_poof", get_parent(), global_position, ti_chang() * 1.1) == null:
		TE_XIAO.ying_lin(get_parent(), global_position, 0.8)
	return true


func _sa_you_er_rou(ti_xing_liang: float, you_er_shi_chang: float, xi_yin_ban_jing: float) -> void:
	# 撒一块「大块诱饵肉」：发光引 NPC 抢食；zi_shi_chi_bei=2.0 让玩家吃回按 2 块算
	var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
	rou.ti_xing_liang = ti_xing_liang
	rou.fu_rou_you_er_sheng_yu = you_er_shi_chang
	rou.xi_yin_ban_jing = xi_yin_ban_jing
	rou.zi_shi_chi_bei = 2.0
	rou.scale = Vector2.ONE * 1.6  # 大块诱饵：比普通碎肉显眼一圈
	rou.position = position + Vector2.RIGHT.rotated(dang_qian_jiao) * 40.0
	rou.position.x = clampf(rou.position.x, 40.0, DI_TU_DA_XIAO.x - 40.0)
	rou.position.y = clampf(rou.position.y, 40.0, DI_TU_DA_XIAO.y - 40.0)
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(rou)
	else:
		get_parent().add_child(rou)


func _shi_fang_qiang_suan_pen_tu(neng: NengLi, dang: int) -> void:
	# 强酸喷吐：前方 45° 锥形酸雾——命中者挂 4 秒「酸蚀」：每秒掉肉、期间被咬掉肉 ×2
	var ban_jing := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var ban_jiao := deg_to_rad(_zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) * 0.5)
	var shi_chang := _zhuan_shu_zhi(neng, &"chi_xu", dang)
	var mei_miao := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var fang := _chao_xiang_fang()
	var yuan_jiao := fang.angle()
	dang_qian_jiao = yuan_jiao
	if absf(fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fang.x < 0.0
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
		if cha.length() > ban_jing:
			continue
		if absf(wrapf(cha.angle() - yuan_jiao, -PI, PI)) > ban_jiao:
			continue
		if mu.has_method("jia_qiang_suan"):
			mu.call("jia_qiang_suan", shi_chang, mei_miao)  # 船：酸蚀折算 HP/s
	# v2 强酸喷吐：锥心处紫绿酸雾，长轴 = 技能半径，朝向跟手；缺资源回退旧毒雾
	if TeXiaoKu.bo_ming(&"qiang_suan", get_parent(), global_position + fang * ban_jing * 0.5,
			ban_jing * 1.2, {"fan": fang.x < 0.0}) == null:
		TE_XIAO.zhong_du(get_parent(), global_position + fang * ban_jing * 0.5, 1.6)


func _shi_fang_chao_ya_shui_dao(neng: NengLi, dang: int) -> void:
	# 超压水刀：先蓄力 chi_xu 秒（蓄力中不能放别的主动），归零在 _geng_xin_zhu_dong 里放刃
	_shui_dao_fang = _chao_xiang_fang()
	_shui_dao_neng = neng
	_shui_dao_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	dang_qian_jiao = _shui_dao_fang.angle()
	if absf(_shui_dao_fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = _shui_dao_fang.x < 0.0


func _fang_shui_dao() -> void:
	# 放刃：直线矩形命中（长 6 身位、宽 1 身位），无视减伤直扣当前体型 12%（首领减半）
	var neng := _shui_dao_neng
	_shui_dao_neng = null
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var ju_li := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var kuan := _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) * _shen_wei()
	var bai_fen := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var fang := _shui_dao_fang
	if fang.length_squared() < 0.001:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	var ce_fang := Vector2(-fang.y, fang.x)
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
		var qian := cha.dot(fang)
		if qian < 0.0 or qian > ju_li:
			continue
		if absf(cha.dot(ce_fang)) > kuan * 0.5:
			continue
		# 首领减半（boss 口径）：普通鱼直扣当前体型；机械船按 max(xue)×百分比×0.5
		zhan_dou_bai_fen_shang(mu, bai_fen)
	# v2 超压水刀：水刃沿射线铺开，长度 = 技能射程；缺资源回退旧水花
	if TeXiaoKu.bo_ming(&"chao_ya", get_parent(), global_position + fang * ju_li * 0.45,
			ju_li * 0.9, {"fan": fang.x < 0.0}) == null:
		TE_XIAO.yu_lei(get_parent(), global_position + fang * ju_li * 0.45, 1.8)
	# 泄压机动：水刀放出后自动后座 1 身位，弹开途中 0.3 秒无敌（无独立冷却）
	var bei_dong := ZhangBen.zhao_bei_dong(&"xie_ya_ji_dong")
	if bei_dong != null:
		var hou_ju := bei_dong.dang_zhi(&"shu_zhi", 1) * _shen_wei()
		var wu_di := bei_dong.dang_zhi(&"fu_shu_zhi", 1)
		if hou_ju > 0.0 and wu_di > 0.0:
			tui_kai(-fang, hou_ju, wu_di)
			_ni_liu_sheng_yu = maxf(_ni_liu_sheng_yu, wu_di)  # 弹开途中无敌
			# 泄压机动（被动）：水刀放完向后喷蒸汽（TASK-032）——水刀特效朝 fang，蒸汽朝反向
			TeXiaoKu.bo_bei_dong(&"xie_ya_ji_dong", self, null, {"fan": fang.x > 0.0})


# ---- G 专属主动 T1（2026-11-08）：电鳗 / 旗鱼 / 剑鱼 / 蓑鲉 ×3 分支 ----

func _dian_xi_fan_bei() -> float:
	# 鸣雷鳞：全部电系效果范围 +30%（主值字段 shu_zhi）
	var neng := ZhangBen.zhao_bei_dong(&"ming_lei_lin")
	if neng == null:
		return 1.0
	var jia := neng.dang_zhi(&"shu_zhi", 1)
	return (1.0 + jia / 100.0) if jia > 0.0 else 1.0


func _dian_xi_ji_bei() -> float:
	# 鸣雷鳞：电麻积累 +25%——与范围加成是同一张被动的两半（附加字段 fu_shu_zhi）
	var neng := ZhangBen.zhao_bei_dong(&"ming_lei_lin")
	if neng == null:
		return 1.0
	return 1.0 + neng.dang_zhi(&"fu_shu_zhi", 1) / 100.0


func _zhuan_shu_npc_ju(mu, ban_jing: float) -> bool:
	# 专属技共用：目标还活着且在半径内
	if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")):
		return false
	return global_position.distance_to(mu.global_position) <= ban_jing


func _zhuan_shu_shang_npc(mu, liang: float, dian_ma := 0.0, du_yun := 0.0) -> void:
	# 专属技统一结算入口：普通鱼走咬击通道（记仇/反毒/酸蚀×2 全部照常），再补电麻/毒晕
	# 伤害口径是「掉多少级体型」，不是百分比——和自动咬击同一把尺子
	# 机械船优先走船自己的换算入口（等级→HP）；它的 shou_dao_yao_ji 是 HP 通道，不能混用。
	if mu == null or not is_instance_valid(mu) or bool(mu.get("si_le")):
		return
	if not mu is YuNpc and mu.has_method("shou_dao_ji_neng"):
		if liang > 0.0:
			mu.call("shou_dao_ji_neng", liang, self)
		if dian_ma > 0.0 and mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", dian_ma)
		if du_yun > 0.0 and mu.has_method("jia_du_yun"):
			mu.call("jia_du_yun", du_yun)
		return
	if not mu.has_method("shou_dao_yao_ji"):
		return
	if liang > 0.0:
		mu.call("shou_dao_yao_ji", liang, self, "shen")
		if mu is YuNpc:
			ZhangBen.ji_zao_cheng_diao_rou(liang)  # B2 战绩：专属技造成的掉肉也计入玩家输出
	if dian_ma > 0.0 and mu.has_method("jia_dian_ma"):
		mu.call("jia_dian_ma", dian_ma)
	if du_yun > 0.0 and mu.has_method("jia_du_yun"):
		mu.call("jia_du_yun", du_yun)


func _shi_fang_lei_bao(neng: NengLi, dang: int) -> void:
	# 雷暴召唤：以玩家为圆心 4 身位，持续 5 秒，每 0.8 秒随机落一道雷
	_lei_bao_neng = neng
	_lei_bao_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei() * _dian_xi_fan_bei()
	_lei_bao_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_lei_bao_ji_shi = 0.0  # 施放瞬间先落第一道：按下就有反馈
	# v2 雷暴召唤：紫电云盖住整个雷暴半径，持续到窗口结束；缺资源回退旧漩涡
	if TeXiaoKu.bo_ming(&"lei_bao_yun", get_parent(), global_position,
			_lei_bao_ban_jing * 2.0, {"chi_xu": _lei_bao_sheng_yu}) == null:
		TE_XIAO.xuan_wo(get_parent(), global_position, maxf(1.0, _lei_bao_ban_jing / 110.0))


func _geng_xin_lei_bao(delta: float) -> void:
	if _lei_bao_sheng_yu <= 0.0:
		return
	_lei_bao_sheng_yu = maxf(0.0, _lei_bao_sheng_yu - delta)
	_lei_bao_ji_shi -= delta
	while _lei_bao_ji_shi <= 0.0 and _lei_bao_sheng_yu > 0.0:
		_lei_bao_ji_shi += SHU_ZHI.LEI_BAO_LUO_LEI_JIAN_GE
		_luo_lei()
	if _lei_bao_sheng_yu <= 0.0:
		_lei_bao_neng = null


func _luo_lei() -> void:
	# 单道落雷：雷暴范围内随机点，1 身位判定圈；电麻 35%、掉肉 0.3 级
	var neng := _lei_bao_neng
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var shang := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var dian := SHU_ZHI.LEI_BAO_DIAN_MA * _dian_xi_ji_bei()
	var wei := global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0.0, _lei_bao_ban_jing)
	var ban := SHU_ZHI.LEI_BAO_LUO_LEI_BAN_JING * maxf(1.0, scale.x) * _dian_xi_fan_bei()
	# v2 落雷：单道闪电砸在随机落点，宽度 = 落雷判定直径；缺资源回退旧电圈
	if TeXiaoKu.bo_ming(&"lei_bao_lei", get_parent(), wei, ban * 2.0) == null:
		TE_XIAO.fang_dian(get_parent(), wei, 0.9)
	for mu in di_ren_lie():
		if wei.distance_to(mu.global_position) <= ban:
			_zhuan_shu_shang_npc(mu, shang, dian)


func _shi_fang_dian_wang(neng: NengLi, dang: int) -> void:
	# 九头电网：以施放点为圆心 8 向射线，2 秒内穿越者掉肉 0.5 级 + 电麻 50%
	_dian_wang_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_dian_wang_qi_dian = global_position
	_dian_wang_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei() * _dian_xi_fan_bei()
	_dian_wang_ming_zhong.clear()
	# v2 九头电网：八向电弧阵覆盖整个电网半径，持续到窗口结束；缺资源回退旧电脉冲
	if TeXiaoKu.bo_ming(&"jiu_tou", get_parent(), global_position,
			_dian_wang_ban_jing * 2.0, {"chi_xu": _dian_wang_sheng_yu}) == null:
		TE_XIAO.dian_mai_chong(get_parent(), global_position, 1.5)


func _geng_xin_dian_wang(delta: float) -> void:
	if _dian_wang_sheng_yu <= 0.0:
		return
	if ZhangBen.zai_kong_zhi():
		_dian_wang_sheng_yu = 0.0  # 被硬直（电麻/毒晕满条）即中断：设计写死的弱点
		return
	_dian_wang_sheng_yu = maxf(0.0, _dian_wang_sheng_yu - delta)
	var neng := ZhangBen.zhao_zhu_dong(&"jiu_tou_dian_wang")
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var shang := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var dian := SHU_ZHI.JIU_TOU_DIAN_WANG_DIAN_MA * _dian_xi_ji_bei()
	var kuan := SHU_ZHI.JIU_TOU_DIAN_WANG_KUAN * maxf(1.0, scale.x)
	# 8 向射线：点到线段的距离判定 = 前向投影 + 侧向偏移；同一个敌人整场电网只结算一次
	var di_ren := di_ren_lie()
	for i in 8:
		var fang := Vector2.RIGHT.rotated(TAU * float(i) / 8.0)
		var ce := Vector2(-fang.y, fang.x)
		for mu in di_ren:
			var jian := mu.get_instance_id()
			if _dian_wang_ming_zhong.has(jian):
				continue
			var cha := mu.global_position - _dian_wang_qi_dian
			var qian := cha.dot(fang)
			if qian < 0.0 or qian > _dian_wang_ban_jing:
				continue
			if absf(cha.dot(ce)) > kuan:
				continue
			_dian_wang_ming_zhong[jian] = true
			_zhuan_shu_shang_npc(mu, shang, dian)


func _shi_fang_ci_chang(neng: NengLi, dang: int) -> void:
	# 磁场护壁：6 秒内偏转机器船弹道招（深水炸弹/鱼叉），并画一圈磁场
	_ci_chang_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_ci_chang_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei() * _dian_xi_fan_bei()
	# v2 磁场护壁：电力场罩住判定圈，持续到磁场结束；缺资源回退旧电圈
	if TeXiaoKu.bo_ming(&"ci_chang", get_parent(), global_position,
			_ci_chang_ban_jing * 2.0,
			{"chi_xu": _ci_chang_sheng_yu, "gen_sui": self}) == null:
		TE_XIAO.fang_dian(get_parent(), global_position, maxf(1.0, _ci_chang_ban_jing / 90.0))


func zhuan_shu_pi_bi_dan_dao(dian := Vector2.INF) -> bool:
	# 磁场护壁对外契约：机器船在弹道命中前查这一句
	# 传了弹道点就按「是否落在磁场圈内」判（只罩半径内，不是全屏免疫）；不传则只问磁场开没开（旧调用/测试兼容）
	if _ci_chang_sheng_yu <= 0.0:
		return false
	if dian == Vector2.INF:
		return true
	return global_position.distance_to(dian) <= _ci_chang_ban_jing


func zhuan_shu_chuan_shang_hai_bei() -> float:
	# 金属斥力：机器船所有招式伤害 -30%（独立于软鳞/硬壳的通用减伤，不占那条封顶）
	var jian := ZhangBen.bei_dong_zhi(&"jin_shu_chi_li")
	if jian <= 0.0:
		return 1.0
	# 金属斥力（被动）：船伤被磁壁折减时亮六边形磁壁（TASK-032）。
	# 三处船伤害入口都汇到这一个函数，节流 1 秒防连炸刷屏——取值带表现，注释即契约
	if _bei_dong_aur_ma(&"jin_shu_chi_li", 1.0):
		TeXiaoKu.bo_bei_dong(&"jin_shu_chi_li", self)
	return 1.0 - clampf(jian / 100.0, 0.0, 0.9)


func _shi_fang_zuan_tu(neng: NengLi, dang: int) -> void:
	# 螺旋钻突：锁方向直线冲刺 0.5 秒（约 5 身位），穿透路径目标，最多串 4 条
	_zuan_tu_fang = _chao_xiang_fang()
	_zuan_tu_sheng_yu = maxf(0.1, _zhuan_shu_zhi(neng, &"chi_xu", dang))
	_zuan_tu_ming_zhong.clear()
	_zuan_tu_shu = 0
	_zuan_tu_shang_hai = _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	_zuan_tu_ji_tui = SHU_ZHI.ZUAN_TU_JI_TUI * _shen_wei()
	_zuan_tu_zui_duo = maxi(1, int(round(_zhuan_shu_zhi(neng, &"fu_shu_zhi", dang))))
	var ju_li := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	_zuan_tu_su_du = ju_li / maxf(0.01, _zuan_tu_sheng_yu)  # 距离/持续：0.5 秒内走满 5 身位
	dang_qian_jiao = _zuan_tu_fang.angle()
	if absf(_zuan_tu_fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = _zuan_tu_fang.x < 0.0
	# v2 螺旋钻突：钻头水花随冲刺朝向，尺寸随体长；缺资源回退旧水花
	if TeXiaoKu.bo_ming(&"luo_xuan", get_parent(), global_position, ti_chang() * 1.5,
			{"fan": _zuan_tu_fang.x < 0.0}) == null:
		TE_XIAO.yu_lei(get_parent(), global_position, 1.2)


func _zuan_tu(delta: float) -> void:
	# 钻突分支：按「5 身位 / 0.5 秒」的定速直线位移；每个目标只结算一次，跳过嘴圈吞/自动咬
	position += _zuan_tu_fang * _zuan_tu_su_du * delta
	_xian_zhi_zai_di_tu_nei()
	bai_shi_jian += delta
	$AnimatedSprite2D.rotation = sin(bai_shi_jian * 24.0) * 0.12
	_zuan_tu_sheng_yu = maxf(0.0, _zuan_tu_sheng_yu - delta)
	if _zuan_tu_sheng_yu <= 0.0:
		$AnimatedSprite2D.rotation = 0.0
		return
	if _zuan_tu_shu >= _zuan_tu_zui_duo:
		return
	var ban := 0.9 * _shen_wei()
	for mu in di_ren_lie():
		var jian := mu.get_instance_id()
		if _zuan_tu_ming_zhong.has(jian):
			continue
		if global_position.distance_to(mu.global_position) > ban:
			continue
		_zuan_tu_ming_zhong[jian] = true
		_zuan_tu_shu += 1
		var bei := 1.0
		if _zuan_tu_shu >= 3:
			bei = 1.0 - SHU_ZHI.ZUAN_TU_DI_SAN_JIAN  # 第 3 条起每条 -20%
		_zhuan_shu_shang_npc(mu, _zuan_tu_shang_hai * bei)
		var cha := mu.global_position - global_position
		if cha.length_squared() < 0.001:
			cha = _zuan_tu_fang
		if mu.has_method("tui_kai"):
			mu.call("tui_kai", cha.normalized(), _zuan_tu_ji_tui)  # 船：no-op
		if TeXiaoKu.bo_ming(&"luo_xuan", get_parent(), mu.global_position,
				TeXiaoKu.ti_kuan(mu) * 0.9) == null:
			TE_XIAO.yu_lei(get_parent(), mu.global_position, 0.8)
		if _zuan_tu_shu >= _zuan_tu_zui_duo:
			return


func _zhao_zhui_jin_fan_wei(fang: Vector2, ju_li: float, ban_jiao: float) -> Node2D:
	# 前方扇形里最近的敌人：剧毒突刺/石化之瞳共用（空放判定也靠它）；机械船同样可被瞄准
	var zui: Node2D = null
	var zui_ju := INF
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
		if cha.length() > ju_li:
			continue
		if absf(wrapf(cha.angle() - fang.angle(), -PI, PI)) > ban_jiao:
			continue
		var ju := cha.length_squared()
		if ju < zui_ju:
			zui_ju = ju
			zui = mu
	return zui


func _shi_fang_ju_du(neng: NengLi, dang: int) -> bool:
	# 剧毒突刺：1.6 身位锥形内最近目标，双倍咬伤 + 注入 60% 毒晕条
	var fang := _chao_xiang_fang()
	var ju := SHU_ZHI.JU_DU_TU_CI_JU_LI * _shen_wei()
	var mu := _zhao_zhui_jin_fan_wei(fang, ju, deg_to_rad(SHU_ZHI.JU_DU_TU_CI_BAN_JIAO))
	if mu == null:
		return false
	dang_qian_jiao = fang.angle()
	if absf(fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fang.x < 0.0
	# 机械船 tixing=99 会爆表：走船的参照体型（玩家当前体型），再由 _zhuan_shu_shang_npc 换 HP
	var shang := ZhanDou.yao_ji_shang_hai(tixing, _ji_neng_dui_bi_ti(mu), zui_ba) * SHU_ZHI.JU_DU_TU_CI_BEI_LV
	_zhuan_shu_shang_npc(mu, shang, 0.0, _zhuan_shu_zhi(neng, &"shu_zhi", dang))
	# v2 剧毒突刺：毒牙命中点紫绿毒花，尺寸随目标体长；缺资源回退旧毒雾
	if TeXiaoKu.bo_ming(&"ju_du", get_parent(), mu.global_position,
			TeXiaoKu.ti_kuan(mu) * 1.2) == null:
		TE_XIAO.zhong_du(get_parent(), mu.global_position, 0.8)
	return true


func _shi_fang_kong_jian(neng: NengLi, dang: int) -> void:
	# 空间裂缝：8 身位长、1 身位宽的真空刃，无视防御直扣 15% 当前体型（首领减半）
	var fang := _chao_xiang_fang()
	var ju_li := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var kuan := SHU_ZHI.KONG_JIAN_KUAN * _shen_wei()
	var bai_fen := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var ce := Vector2(-fang.y, fang.x)
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
		var qian := cha.dot(fang)
		if qian < 0.0 or qian > ju_li:
			continue
		if absf(cha.dot(ce)) > kuan * 0.5:
			continue
		# 普通鱼直扣体型；机械船按 max(xue)×百分比×0.5（都是无视防御通道）
		zhan_dou_bai_fen_shang(mu, bai_fen)
	# v2 空间裂缝：紫黑裂隙沿射线撕开，长度 = 技能射程；缺资源回退旧水花
	if TeXiaoKu.bo_ming(&"kong_jian", get_parent(), global_position + fang * ju_li * 0.5,
			ju_li, {"fan": fang.x < 0.0}) == null:
		TE_XIAO.yu_lei(get_parent(), global_position + fang * ju_li * 0.5, 2.0)


func _shi_fang_huan_feng(neng: NengLi, dang: int) -> void:
	# 唤风：5 秒洋流顺着施放朝向；同向玩家 +30%，逆向 NPC -25%
	_huan_feng_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_huan_feng_fang = _chao_xiang_fang()
	_huan_feng_bei = 1.0 + _zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0
	_huan_feng_ni_bei = 1.0 - _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) / 100.0
	# v2 唤风：顺流风带绕在玩家周围，持续到窗口结束；缺资源回退旧漩涡
	if TeXiaoKu.bo_ming(&"huan_feng", get_parent(), global_position,
			ti_chang() * 2.6, {"chi_xu": _huan_feng_sheng_yu,
			"fan": _huan_feng_fang.x < 0.0}) == null:
		TE_XIAO.xuan_wo(get_parent(), global_position, 2.6)


func zhuan_shu_feng_xi_shu(npc: Node2D, fang := Vector2.ZERO) -> float:
	# 唤风对外契约：NPC 游速倍率——顺着洋流 ×1.3，逆着 ×0.75，横向不判
	# 传真实移动方向（点积），不传就退回旧 fangxiang 标量，兼容测试/旧调用
	if _huan_feng_sheng_yu <= 0.0:
		return 1.0
	if fang == Vector2.ZERO:
		var npc_fang = npc.get("fangxiang")
		if npc_fang == null:
			return 1.0
		fang = Vector2(float(npc_fang), 0.0)
	if fang.length_squared() < 0.000001:
		return 1.0
	var dian := fang.normalized().dot(_huan_feng_fang.normalized())
	if dian >= 0.25:
		return _huan_feng_bei
	if dian <= -0.25:
		return _huan_feng_ni_bei
	return 1.0


func _shi_fang_you_ling(neng: NengLi, dang: int) -> void:
	# 幽灵齐射：前方 60° 扇形落 3 发幻影炮弹（间隔 0.4 秒），每发 1.5 身位、掉肉 0.6 级
	_you_ling_dan.clear()
	var fang := _chao_xiang_fang()
	var ban := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var shang := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	for i in SHU_ZHI.YOU_LING_QI_SHE_SHU:
		var pian := (float(i) - 1.0) * deg_to_rad(SHU_ZHI.YOU_LING_QI_SHE_SHAN_JIAO)
		var dian := global_position + Vector2.RIGHT.rotated(fang.angle() + pian) * 3.0 * _shen_wei()
		_you_ling_dan.append({
			"dian": dian,
			"sheng_yu": SHU_ZHI.YOU_LING_QI_SHE_JIAN_GE * float(i + 1),
			"ban_jing": ban,
			"shang": shang,
		})
	dang_qian_jiao = fang.angle()
	if absf(fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fang.x < 0.0


func _geng_xin_you_ling(delta: float) -> void:
	if _you_ling_dan.is_empty():
		return
	var sheng: Array[Dictionary] = []
	for dan in _you_ling_dan:
		dan["sheng_yu"] = float(dan["sheng_yu"]) - delta
		if float(dan["sheng_yu"]) <= 0.0:
			_bao_you_ling_dan(dan)
		else:
			sheng.append(dan)
	_you_ling_dan = sheng


func _bao_you_ling_dan(dan: Dictionary) -> void:
	var dian: Vector2 = dan["dian"]
	var ban := float(dan["ban_jing"])
	var shang := float(dan["shang"])
	var ji_tui := SHU_ZHI.YOU_LING_QI_SHE_JI_TUI * _shen_wei()
	# v2 幽灵齐射：幽蓝炮弹在落点炸开，尺寸随玩家体长；缺资源回退旧漩涡
	if TeXiaoKu.bo_ming(&"you_ling", get_parent(), dian, ti_chang() * 1.2) == null:
		TE_XIAO.xuan_wo(get_parent(), dian, maxf(0.8, ban / 110.0))
	for mu in di_ren_lie():
		if dian.distance_to(mu.global_position) > ban:
			continue
		_zhuan_shu_shang_npc(mu, shang)
		var cha := mu.global_position - dian
		if cha.length_squared() < 0.001:
			cha = Vector2.RIGHT.rotated(randf() * TAU)
		if mu.has_method("tui_kai"):
			mu.call("tui_kai", cha.normalized(), ji_tui)  # 船：no-op


func _shi_fang_fu_chong(neng: NengLi, dang: int) -> void:
	# 破空俯冲：跃出水面 2 秒（离场无敌 + 仍可移动，落点自然就是可控的）；滑翔翼再延 0.5 秒
	_fu_chong_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_fu_chong_li_chang = true  # 跃出水面：这期间只可调落点，不能咬/吃/放别的主动
	_fu_chong_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	_fu_chong_shang_hai = _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var yi := ZhangBen.zhao_bei_dong(&"hua_xiang_yi")
	if yi != null:
		_fu_chong_sheng_yu += yi.dang_zhi(&"shu_zhi", 1)
		# 滑翔翼（被动）：延长的滑翔窗口里青绿气流环贴身（TASK-032）
		TeXiaoKu.bo_bei_dong(&"hua_xiang_yi", self, null, {"gen_sui": self})
	dang_qian_jiao = _chao_xiang_fang().angle()
	jin_ru_wudi(_fu_chong_sheng_yu)
	# v2 破空俯冲：跃出水面时幽紫冲击，尺寸随体长；缺资源回退旧气泡
	if TeXiaoKu.bo_ming(&"po_kong", get_parent(), global_position, ti_chang() * 1.5) == null:
		TE_XIAO.you_er_qi_pao(get_parent(), global_position, 1.4)


func _luo_di_fu_chong() -> void:
	# 落点轰炸：2.5 身位内掉肉 1 级 + 硬直 0.5 秒（boss 免疫硬直，伤害照吃）
	_fu_chong_li_chang = false  # 落地回到正常态：嘴圈/咬/吃恢复
	var ban := _fu_chong_ban_jing
	var shang := _fu_chong_shang_hai
	# v2 破空俯冲落点：落地冲击波盖住判定圈；缺资源回退旧漩涡
	if TeXiaoKu.bo_ming(&"po_kong", get_parent(), global_position, ban * 2.0) == null:
		TE_XIAO.xuan_wo(get_parent(), global_position, maxf(1.0, ban / 110.0))
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) > ban:
			continue
		_zhuan_shu_shang_npc(mu, shang)
		if mu.has_method("ding_zhu"):
			mu.call("ding_zhu", SHU_ZHI.PO_KONG_FU_CHONG_DING_ZHU)  # 船：限时硬控
	_fu_chong_ban_jing = 0.0
	_fu_chong_shang_hai = 0.0


func _shi_fang_kong_que(neng: NengLi, dang: int) -> void:
	# 孔雀幻影：2 个独立游动幻影 5 秒；NPC 咬到幻影 → 毒晕 40% + 掉肉 0.2 级
	# 幻影是真节点（YouErQiPao + 玩家同款动画）：NPC 会把它当目标追、贴脸咬破
	_qing_kong_que_ying()
	_kong_que_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_kong_que_xiang = 0.0
	_kong_que_ming_zhong.clear()
	var du := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var shang := _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	var kuang: SpriteFrames = ben.sprite_frames
	for i in SHU_ZHI.KONG_QUE_HUAN_YING_SHU:
		var ying := YouErQiPao.new()
		ying.chi_xu = _kong_que_sheng_yu
		ying.ban_jing = 3.0 * _shen_wei()  # 吸引 NPC 的半径：3 身位内会来追幻影
		ying.bu_shang_fu = true
		ying.wei_zhuang_frames = kuang
		ying.huan_ying_zhu = self
		ying.huan_ying_du = du
		ying.huan_ying_diao_rou = shang
		ying.scale = scale
		ying.position = global_position + Vector2.RIGHT.rotated(float(i) * PI) * 2.2 * _shen_wei()
		get_parent().add_child(ying)
		_kong_que_ying.append(ying)
	# v2 孔雀幻影：开技瞬间虹彩环展开，尺寸随体长；缺资源回退旧漩涡
	if TeXiaoKu.bo_ming(&"kong_que", get_parent(), global_position, ti_chang() * 1.6) == null:
		TE_XIAO.xuan_wo(get_parent(), global_position, 1.2)


func _geng_xin_kong_que(delta: float) -> void:
	if _kong_que_sheng_yu <= 0.0:
		return
	_kong_que_sheng_yu = maxf(0.0, _kong_que_sheng_yu - delta)
	_kong_que_xiang += delta
	var neng := ZhangBen.zhao_zhu_dong(&"kong_que_huan_ying")
	if neng == null:
		_qing_kong_que_ying()
		_kong_que_sheng_yu = 0.0
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var du := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var shang := _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	var ban := SHU_ZHI.KONG_QUE_HUAN_YING_BAN_JING * _shen_wei()
	for i in _kong_que_ying.size():
		var ying := _kong_que_ying[i]
		if not is_instance_valid(ying):
			continue
		var jiao := float(i) * PI + _kong_que_xiang * 0.7
		ying.global_position = global_position + Vector2(cos(jiao), sin(jiao)) * 2.2 * _shen_wei()
	for mu in di_ren_lie():
		for ying in _kong_que_ying:
			if is_instance_valid(ying) and ying.global_position.distance_to(mu.global_position) <= ban:
				_kong_que_ying_bei_yao(mu, du, shang)
				break
	if _kong_que_sheng_yu <= 0.0:
		_qing_kong_que_ying()


func _kong_que_ying_bei_yao(yu_npc: Node2D, du: float, shang: float) -> void:
	# 幻影被「攻击」的统一结算口：主动贴脸 / NPC 真咬幻影都走这里，同一目标只吃一次
	if yu_npc == null or not is_instance_valid(yu_npc) or bool(yu_npc.get("si_le")):
		return
	var jian := yu_npc.get_instance_id()
	if _kong_que_ming_zhong.has(jian):
		return
	_kong_que_ming_zhong[jian] = true
	_zhuan_shu_shang_npc(yu_npc, shang, 0.0, du)
	if TeXiaoKu.bo_ming(&"jn_du_puddle", get_parent(), yu_npc.global_position,
			TeXiaoKu.ti_kuan(yu_npc) * 0.8, {"chi_xu": 0.8}) == null:
		TE_XIAO.zhong_du(get_parent(), yu_npc.global_position, 0.5)


func _qing_kong_que_ying() -> void:
	for ying in _kong_que_ying:
		if is_instance_valid(ying):
			ying.queue_free()
	_kong_que_ying.clear()


func _shi_fang_shi_hua(neng: NengLi, dang: int) -> bool:
	# 石化之瞳：前摇 0.6 秒（原地不动）后，前方 60° 扇形 4 身位内全部石化 2 秒
	var fang := _chao_xiang_fang()
	var ju := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	if _zhao_zhui_jin_fan_wei(fang, ju, deg_to_rad(SHU_ZHI.SHI_HUA_BAN_JIAO)) == null:
		return false
	_shi_hua_neng = neng
	_shi_hua_qian_yao = SHU_ZHI.SHI_HUA_QIAN_YAO
	dang_qian_jiao = fang.angle()
	# v2 石化之瞳：灰白瞳光在眼部聚起（前摇提示），尺寸随体长；缺资源回退旧壳光
	if TeXiaoKu.bo_ming(&"shi_hua_tong", get_parent(), global_position, ti_chang() * 1.4) == null:
		TE_XIAO.ying_ke_hu_ti(get_parent(), global_position, 0.8)
	return true


func _fang_shi_hua() -> void:
	var neng := _shi_hua_neng
	_shi_hua_neng = null
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var fang := Vector2.RIGHT.rotated(dang_qian_jiao)
	var ju := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var shi := _zhuan_shu_zhi(neng, &"chi_xu", dang)
	var yuan_jiao := fang.angle()
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
		if cha.length() > ju:
			continue
		if absf(wrapf(cha.angle() - yuan_jiao, -PI, PI)) > deg_to_rad(SHU_ZHI.SHI_HUA_BAN_JIAO):
			continue
		if mu.has_method("jia_zhuang_tai") and bool(mu.call("jia_zhuang_tai", &"shi_hua", shi)):
			# 船：状态限时（1.2 秒上限 + 抗性），受击倍率只对玩家来源生效
			mu.set("shi_hua_shou_shang_bei", 1.0 + _zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0)
			# v2 石化生效：目标身上灰白石化裂纹，尺寸随目标体长；缺资源回退旧电光
			if TeXiaoKu.bo_ming(&"shi_hua_tong", get_parent(), mu.global_position,
					TeXiaoKu.ti_kuan(mu) * 1.2) == null:
				TE_XIAO.dian_gan(get_parent(), mu.global_position, 0.9)


func _shi_fang_ji_guan(neng: NengLi, dang: int) -> void:
	# 棘冠反甲：4 秒内反弹所受伤害 40%，反弹附毒晕 25%/次
	_ji_guan_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_ji_guan_fan_bei = _zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0
	_ji_guan_du = _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	# v2 棘冠反甲：荆棘环展开，直径随体长；缺资源回退旧鳞闪
	if TeXiaoKu.bo_ming(&"ji_guan", get_parent(), global_position,
			ti_chang() * 1.4, {"chi_xu": _ji_guan_sheng_yu}) == null:
		TE_XIAO.ying_lin(get_parent(), global_position, 1.2)


func _geng_xin_zhuan_shu(delta: float) -> void:
	# G T1：专属主动持续效果 + 触发型被动节拍统一收口（每帧一次）
	_geng_xin_lei_bao(delta)
	_geng_xin_dian_wang(delta)
	_geng_xin_you_ling(delta)
	_geng_xin_kong_que(delta)
	_ci_chang_sheng_yu = maxf(0.0, _ci_chang_sheng_yu - delta)
	_huan_feng_sheng_yu = maxf(0.0, _huan_feng_sheng_yu - delta)
	_ji_guan_sheng_yu = maxf(0.0, _ji_guan_sheng_yu - delta)
	if _fu_chong_sheng_yu > 0.0:
		_fu_chong_sheng_yu = maxf(0.0, _fu_chong_sheng_yu - delta)
		if _fu_chong_sheng_yu <= 0.0:
			_luo_di_fu_chong()
	if _shi_hua_qian_yao > 0.0:
		_shi_hua_qian_yao = maxf(0.0, _shi_hua_qian_yao - delta)
		if _shi_hua_qian_yao <= 0.0:
			_fang_shi_hua()
	_jin_shen_ji_ma_ji(delta)
	_gong_sheng_hai_kui_ji(delta)
	ZHUAN_SHU.geng_xin(self, delta)  # 进化专属技模块：已装备的主动/被动每帧各自的持续效果
	if _duo_tou_chuang_kou > 0.0:
		# 多头容错窗口：3 秒内电系主动持续保持就绪（新放完也会被立刻清零）
		for bian_hao in zhu_dong_leng_que.keys():
			if float(zhu_dong_leng_que[bian_hao]) <= 0.0:
				continue
			var zd := ZhangBen.zhao_zhu_dong(bian_hao)
			if zd != null and zd.lei_bie.has(&"dian_xi"):
				zhu_dong_leng_que[bian_hao] = 0.0
		_duo_tou_chuang_kou = maxf(0.0, _duo_tou_chuang_kou - delta)


func _jin_shen_ji_ma_ji(delta: float) -> void:
	# 近身即麻：每 1 秒给 1.5 身位内所有 NPC +15% 毒晕
	var neng := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if neng == null:
		return
	_jin_shen_ji_shi += delta
	if _jin_shen_ji_shi < SHU_ZHI.JIN_SHEN_JI_MA_MIAO:
		return
	_jin_shen_ji_shi -= SHU_ZHI.JIN_SHEN_JI_MA_MIAO
	var ban := neng.dang_zhi(&"ban_jing", 1) * _shen_wei()
	var du := ZhangBen.bei_dong_zhi(&"jin_shen_ji_ma")
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= ban and mu.has_method("jia_du_yun"):
			mu.call("jia_du_yun", du)  # 船：毒晕条满后短失控，受抗性约束


func _gong_sheng_hai_kui_ji(delta: float) -> void:
	# 共生海葵：每 4 秒对 3 身位内最近的敌人放毒雾：毒晕 20% + 每秒掉肉 0.1 级×3 秒
	var neng := ZhangBen.zhao_bei_dong(&"gong_sheng_hai_kui")
	if neng == null:
		return
	var jian_ge := neng.nei_bu_leng_que if neng.nei_bu_leng_que > 0.0 else SHU_ZHI.GONG_SHENG_HAI_KUI_JIAN_GE
	_gong_sheng_ji_shi += delta
	if _gong_sheng_ji_shi < jian_ge:
		return
	_gong_sheng_ji_shi -= jian_ge
	var ban := neng.dang_zhi(&"ban_jing", 1) * _shen_wei()
	var mu: Node2D = null
	var zui_ju := INF
	for lie_mu in di_ren_lie():
		var ju := global_position.distance_squared_to(lie_mu.global_position)
		if ju <= ban * ban and ju < zui_ju:
			zui_ju = ju
			mu = lie_mu
	if mu == null:
		return
	if mu.has_method("jia_du_yun"):
		mu.call("jia_du_yun", neng.dang_zhi(&"shu_zhi", 1))
	var shi := neng.dang_zhi(&"chi_xu", 1)
	if shi <= 0.0:
		shi = SHU_ZHI.GONG_SHENG_HAI_KUI_SHI_CHANG
	if mu.has_method("jia_qiang_suan"):
		mu.call("jia_qiang_suan", shi, neng.dang_zhi(&"fu_shu_zhi", 1), false)  # 毒雾的酸蚀不带「被咬 ×2」
	if TeXiaoKu.bo_ming(&"jn_du_puddle", get_parent(), mu.global_position,
			TeXiaoKu.ti_kuan(mu) * 0.9, {"chi_xu": 1.0}) == null:
		TE_XIAO.zhong_du(get_parent(), mu.global_position, 0.8)


func _duo_tou_rong_cuo_chu_fa() -> void:
	# 多头容错：掉肉后 3 秒内「电系」主动冷却清零；内部 CD 8 秒。分类读能力表的 lei_bie 标签
	var neng := ZhangBen.zhao_bei_dong(&"duo_tou_rong_cuo")
	if neng == null or nei_bu_leng_que_sheng(&"duo_tou_rong_cuo") > 0.0:
		return
	_duo_tou_chuang_kou = 3.0  # 窗口先开：这 3 秒内新放的电系技能也会被清零
	var you := false
	for bian_hao in zhu_dong_leng_que.keys():
		if float(zhu_dong_leng_que[bian_hao]) <= 0.0:
			continue
		var zd := ZhangBen.zhao_zhu_dong(bian_hao)
		if zd != null and zd.lei_bie.has(&"dian_xi"):
			zhu_dong_leng_que[bian_hao] = 0.0
			you = true
	_dong_nei_bu_leng_que(&"duo_tou_rong_cuo", neng.nei_bu_leng_que)
	if you:
		# 多头容错（被动）：断头幽灵电弧重连 + 群头复明（TASK-032）
		if TeXiaoKu.bo_bei_dong(&"duo_tou_rong_cuo", self) == null:
			TeXiaoKu.bo_ming(&"jn_dian_gan", get_parent(), global_position, ti_chang() * 1.1)


func _chong_zhuang(delta: float) -> void:
	# 冲撞分支：直接位移（不经过转向层），撞到谁就算一次伤害
	position += _chong_zhuang_fang * yidong_sudu * _chong_zhuang_su_du * delta
	_xian_zhi_zai_di_tu_nei()
	if absf(_chong_zhuang_fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = _chong_zhuang_fang.x < 0.0
	bai_shi_jian += delta
	$AnimatedSprite2D.rotation = sin(bai_shi_jian * 20.0) * 0.04
	for qu in yao_qu.get_overlapping_areas():
		var mu := qu.get_parent() as Node2D
		if mu == null or not is_instance_valid(mu):
			continue
		if not mu.has_method("shou_dao_yao_ji") or mu.get("si_le") == true:
			continue
		var jian := mu.get_instance_id()
		if _chong_zhuang_ming_zhong.has(jian):
			continue  # 同一目标冲撞期间只结算一次
		_chong_zhuang_ming_zhong[jian] = true
		# A2：冲撞也按目标当前体型 3% 结算（拿不到体型的对象沿用旧公式）
		# 机械船 tixing=99 只表示“吞不下”，冲撞公式改用玩家参照体型，避免单次爆表
		var shou_ti := float(mu.get("tixing")) if mu.get("tixing") != null else 0.0
		if not mu is YuNpc:
			shou_ti = _ji_neng_dui_bi_ti(mu)
		var yi_ji := ZhanDou.yao_ji_shang_hai(tixing, shou_ti, zui_ba) if shou_ti > 0.0 \
				else ZhanDou.jiu_yao_ji_shang_hai(tixing, zui_ba)
		yi_ji *= _chong_zhuang_shang_hai
		var zui_zhong := yi_ji * _ruo_dian_bei(mu)  # 洞察加伤只给锁定目标
		if mu is YuNpc:
			ZhangBen.ji_zao_cheng_diao_rou(zui_zhong)
			mu.call("shou_dao_yao_ji", zui_zhong, self, "shen")
		else:
			# 机械船：等级伤害走船的换算入口（1 级 ≈ 8 HP），不混用 HP 咬击通道
			_zhuan_shu_shang_npc(mu, zui_zhong)


func _zhao_bei_dong(bian_hao: StringName) -> NengLi:
	# 从本局获得历史里反查被动 Resource（层数账本只存 id，数值仍由 Resource 提供）
	for neng in ZhangBen.yi_xuan_neng_li:
		if neng != null and neng.bian_hao == bian_hao:
			return neng
	return null


func _chi_rou() -> void:
	# 吃可食物：鱼肉与海草/珊瑚同一入口（策划案 8.1「任何鱼可进食」+ 第十章可食用植物）
	for qu in rou_qu.get_overlapping_areas():
		var wu := qu as KeChiWu
		if wu != null and wu.ke_chi:
			# 食腐者：吃鱼肉块经验加成 50/100/150%；先记账再退场：bei_chi 之后节点可能已释放
			ZhangBen.jia_jing_yan(int(round(float(wu.jing_yan) * (1.0 + ZhangBen.bei_dong_zhi(&"shi_fu_zhe")))))
			# 体型恢复只认“肉”：鱼肉按自身携带的体型 ÷1.5 回血；植物 ti_xing_liang=0，只给经验/饥饿
			if wu.ti_xing_liang > 0.0:
				ZhangBen.hui_ti_xing(_xue_xing_hui(ZhangBen.chi_wu_hui_ti_xing(wu.chi_shi_ti_xing())))
				# 贪食回复（被动）：吃肉回体型时治疗花开（TASK-032）
				if ZhangBen.bei_dong_zhi(&"tan_shi_hui_fu") > 0.0:
					TeXiaoKu.bo_bei_dong(&"tan_shi_hui_fu", self)
			ZhangBen.hui_ji_e(wu.ji_e)  # 回饥饿：植物/鱼肉都是「双给」的一部分
			var fu_jia := ZhangBen.bei_dong_fu_jia(&"shi_fu_zhe", &"ji_e")
			if fu_jia > 0.0:
				ZhangBen.hui_ji_e(fu_jia)  # 食腐者满层附加：腐肉额外垫 3 点饥饿
			# F12：鱼肉块用咀嚼音；海草/珊瑚（ti_xing_liang=0）沿用旧吞吃音
			YinXiang.fang(&"jiao_zhi" if wu.ti_xing_liang > 0.0 else &"chi")
			TeXiaoKu.bo_fan_kui(&"chi_rou", get_parent(), wu.global_position, null)  # 吃肉小点：固定尺寸不缩放
			wu.bei_chi()


func _zhuan_xiang(dang_qian: float, mu_biao: float, delta: float) -> float:
	# 朝目标角一点点拧过去：差角取最短方向（避免绕远路），每帧步长 = 转向速率 × delta
	# A9：每级体型转向 -6%（下限 25%），取代旧的 √体型 惩罚——高等级仍然转得动
	# 灵敏尾鳍：每层 +15% 转向速率（大鱼也能灵活一点）
	var cha := wrapf(mu_biao - dang_qian, -PI, PI)
	var wei_qi := 1.0 + ZhangBen.bei_dong_zhi(&"ling_min_wei_qi")
	# 夜叉帆：高速态转头 +25%（以「当前等级真正能达到的最高速度」为基准，低速时不生效）
	var su_du_shang_xian := yidong_sudu * _ti_xing_su_du_bi()
	if dang_qian_su_du >= su_du_shang_xian * 0.85:
		wei_qi += ZhangBen.bei_dong_zhi(&"ye_cha_fan") / 100.0
		# 夜叉帆（被动）：高速转向瞬间鬼火拖尾一闪（TASK-032，1.2 秒节流防刷屏）
		if absf(cha) > 0.2 and _bei_dong_aur_ma(&"ye_cha_fan", 1.2):
			TeXiaoKu.bo_bei_dong(&"ye_cha_fan", self, null, {"fan": cos(dang_qian) < 0.0})
	var bu_chang := zhuanxiang_ji_su * wei_qi * _ti_xing_zhuan_xiang_bi() * delta
	return dang_qian + clampf(cha, -bu_chang, bu_chang)


func _ti_xing_su_du_bi() -> float:
	# A9：速度倍率 = 1 - 4%/级，下限 0.35；专属被动可再叠一层（默认 ×1，完全不影响旧数值）
	var bi := maxf(SHU_ZHI.SU_DU_ZUI_DI_BI,
			1.0 - SHU_ZHI.MEI_JI_JIAN_SU * float(maxi(ZhangBen.deng_ji, 0)))
	return bi * ZHUAN_SHU.wen(self, &"su_du_bei", {})


func _ti_xing_zhuan_xiang_bi() -> float:
	# A9：转向倍率 = 1 - 6%/级，下限 0.25
	return maxf(SHU_ZHI.ZHUAN_XIANG_ZUI_DI_BI,
			1.0 - SHU_ZHI.MEI_JI_ZHUAN_XIANG_JIAN * float(maxi(ZhangBen.deng_ji, 0)))


func _xian_zhi_zai_di_tu_nei() -> void:
	# 别游出九宫格大地图：X 按体宽、Y 按体高各留半个鱼身。
	# 旧版两个轴都用体长（画布宽）：上排 1/2/3 图、下排 7/8/9 图的半高只有 384px，
	# 大体型鱼被顶在地图中间（y≈384），上下边缘的植物永远吃不到。
	# 边距上限再按「食物可达」压一次：植物株位离房间四边至少 120px、碰撞半径最大约 40px、
	# 玩家 RouQu=55×scale；四角植物要吃到，玩家中心离房间边最多 120+(55×scale+40-6)/√2。
	# 极端体型下鱼身可能被镜头裁掉最外缘一点：优先保证“食物吃得到”。
	var yuan := position  # 钳制前的坐标：用来判断“这一帧是不是撞边了”
	var ban_kuan := maxf(30.0, ti_chang() * 0.5)
	var ban_gao := maxf(30.0, ti_gao() * 0.5)
	var shi_wu_shang_xian := SHI_WU_ZUI_DA_BIAN_JU + maxf(0.0,
			(55.0 * maxf(scale.x, 0.01) + SHI_WU_ZUI_DA_BAN_JING - SHI_WU_AN_QUAN) / sqrt(2.0))
	# 上限同时不越过「地图一半再减 1」：极端 scale 时 clamp 上下界不会反序
	ban_kuan = minf(ban_kuan, minf(shi_wu_shang_xian, DI_TU_DA_XIAO.x * 0.5 - 1.0))
	ban_gao = minf(ban_gao, minf(shi_wu_shang_xian, DI_TU_DA_XIAO.y * 0.5 - 1.0))
	position.x = clampf(position.x, ban_kuan, DI_TU_DA_XIAO.x - ban_kuan)
	position.y = clampf(position.y, ban_gao, DI_TU_DA_XIAO.y - ban_gao)
	# 边界警告（v2）：撞边那一下按“朝地图外的方向”贴屏幕边缘，3 秒最多一次——连续顶边不刷屏
	if Time.get_ticks_msec() >= _bian_jie_te_xiao_shi_jian:
		var chao := Vector2.ZERO
		if yuan.x < ban_kuan:
			chao.x = -1.0
		elif yuan.x > DI_TU_DA_XIAO.x - ban_kuan:
			chao.x = 1.0
		elif yuan.y < ban_gao:
			chao.y = -1.0
		elif yuan.y > DI_TU_DA_XIAO.y - ban_gao:
			chao.y = 1.0
		if chao != Vector2.ZERO:
			_bian_jie_te_xiao_shi_jian = Time.get_ticks_msec() + 3000
			TeXiaoKu.bian_jie(chao)


func _on_zui_qu_entered(_qu: Area2D) -> void:
	# 闯进嘴圈：只管吃（收益的唯一入口）。比我大的进嘴圈直接无视——掉血归伤区管
	if _chong_zhuang_sheng_yu > 0.0:
		return  # 冲撞期间不整吞：撞击伤害由 _chong_zhuang 单独结算
	_chi_zui_bian()  # 立刻扫一遍；每帧的兜底扫描见 _process


func _chi_zui_bian() -> void:
	# 嘴圈里够大的鱼就吞：每帧扫一次，不只是 area_entered——
	# “把大鱼咬小再吃掉”时鱼一直在嘴圈里，不会再发第二次 area_entered
	if _chong_zhuang_sheng_yu > 0.0:
		return
	for qu in zui_qu.get_overlapping_areas():
		var yu_npc := qu.get_parent() as YuNpc
		if yu_npc == null or not is_instance_valid(yu_npc) or yu_npc.si_le:
			continue
		if yu_npc.get("shi_boss") == true:
			continue  # 首领只能咬死，不能整吞（鲸鲨要打到残血才算击败）
		if yu_npc.get("yu_wang") == true:
			continue  # TASK-026：鱼王只能打到残血败退，禁止整吞
		# 吞噬门槛：我要比它大 10% 才吞得下；同体型/略大略小都吞不动（咬击带，TASK-012 兑现）
		# 专属被动可放大「有效体型」（吞天门类专属被动，默认 ×1 不变）
		if tixing * ZHUAN_SHU.wen(self, &"tun_men_kan", {"mu": yu_npc}) >= yu_npc.tixing * TUN_CHI_BEI_LV:
			_chi_diao(yu_npc)
			_tun_chi_maichong()  # 吞吃反馈：玩家轻弹一下


func _chi_diao(yu_npc: YuNpc) -> void:
	# 吃掉一条鱼：回体型/回饥饿立即生效；经验先进消化槽，3 秒后才入账（策划案 8.4）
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
	# 只乘经验，不碰体型/饥饿（两条收益线分开，防双乘算失控）；营养值下限 0.6 已由 roll 保证
	fen = YING_YANG.jing_yan_cheng_shu(fen, yu_npc.ying_yang_zhi)
	# 埋点②：高营养鱼优先猎杀率（提案 6 节）——用半隐藏信号命中的鱼作分子
	ZhangBen.ji_mai_dian_tun(yu_npc.man_yang_pin or yu_npc._gao_ying_yang)
	yu_npc.bei_chi(false, self)  # 经验由消化槽结算；毒鱼会把毒传给吞它的人
	_bao_shi_chu_fa()  # 暴食连锁：吞下鱼就刷新加成窗口（经验走消化槽，加成先到手）
	# A7：吞一条回复自身上限 4% 的体型（再走 ÷1.5 恢复系数与贪食加成）
	# 2026-11-03 缺口 28 的「吃 NPC 鱼 +20%」仍保留：只加在吞鱼这一条上
	ZhangBen.hui_ti_xing(_xue_xing_hui(ZhangBen.chi_yu_hui_ti_xing(dui_fang_ti_xing) * CHI_YU_TI_XING_BEI))
	ZhangBen.hui_ji_e(ZhangBen.chi_yu_hui_ji_e(dui_fang_ti_xing))  # A7：吞一条饥饿 +25
	# B1/B2 战绩：吞噬数/击杀数/本局吞过的鱼种（首次吞噬新鱼种按鱼种 id 去重）
	var yu_zhong_bian: StringName = &""
	var yu_zhong_ming := ""
	if yu_npc.yu_zhong != null:
		yu_zhong_bian = yu_npc.yu_zhong.bian_hao
		yu_zhong_ming = str(yu_npc.yu_zhong.ming_zi)
	ZhangBen.ji_tun_chi(yu_zhong_bian, yu_zhong_ming)
	if fen > 0 or neng != null:
		_xiao_hua.append({"fen": fen, "sheng_yu": XIAO_HUA_SHI_CHANG, "neng": neng})
	YinXiang.fang(&"tun_xia")  # F2 吞噬成功音：反馈要跟嘴合上，等消化到账再响就晚了


func ke_yao_mu_biao(mu_biao: Node2D) -> bool:
	# 首领门槛：Lv.5 前普通咬击无效（专属直伤不在此列，避免低等级靠直伤磨死鲸鲨）
	if mu_biao == null:
		return false
	return not (mu_biao.get("shi_boss") == true and ZhangBen.deng_ji < ZhangBen.TIQIAN_DENG_JI)


func _boos_yao_bu_dong() -> void:
	# 咬不动首领：一次性提示，让玩家知道是等级门槛而不是操作问题
	if _boos_yao_bu_dong_ti_shi:
		return
	_boos_yao_bu_dong_ti_shi = true
	var chang_jing := get_tree().current_scene
	if chang_jing != null and chang_jing.has_method("_xian_shi_xiao_xi"):
		chang_jing.call("_xian_shi_xiao_xi", "鲸鲨皮糙肉厚，Lv.5 才咬得动")


func yao_ji_shou_dong() -> bool:
	# 手动咬击入口：右下角攻击键按下时调用（仅在机械船战斗期间显示）
	# 2026-11-17：与自动咬完全分开——自己的 2 秒冷却、命中伤害 ×1.5
	# 手动冷却中/冲撞中/失控/九图演出锁 → 直接拒绝；空挥由 _chang_shi_yao_ji 返回 false 且不进冷却
	# 返回 true 表示真的咬中（按钮侧只看返回值，不重复结算伤害）
	if _shou_dong_leng_que > 0.0 or _chong_zhuang_sheng_yu > 0.0 \
			or ZhangBen.zai_kong_zhi() or yan_chu_kong_zhi:
		return false
	return _chang_shi_yao_ji(true)


func _chang_shi_yao_ji(shou_dong := false) -> bool:
	# 咬击结算：自动（shou_dong=false）与手动（shou_dong=true）同一套目标/伤害/联动
	# 自动咬击：咬击区里挑最近的、咬得动的目标；咬头且体型够大 → 直接带走
	# 返回是否真的咬中（TASK-029 手动攻击键与 TASK-026 咬伤经验都靠它；旧调用可忽略返回值）
	var mu_biao := _yao_ji_mu_biao()
	if mu_biao == null:
		return false  # 空挥不进冷却
	# A3：基础 0.5 秒一口；狂暴撕咬窗口翻倍攻速（0.25 秒）
	# A8：消化期间再咬，咬速 -30%（冷却 ×1/(1-0.3)）
	if shou_dong:
		_shou_dong_leng_que = SHOU_DONG_YAO_JI_JIAN_GE  # 手动键独立 2 秒：自动咬的冷却不占这条
	else:
		var jian_ge := YAO_JI_LENG_QUE
		if _kuang_bao_sheng_yu > 0.0:
			jian_ge = SHU_ZHI.KUANG_BAO_JIAN_GE
		if not _xiao_hua.is_empty():
			jian_ge *= 1.0 / (1.0 - SHU_ZHI.XIAO_HUA_JIAN_SU)
		_yao_ji_leng_que = jian_ge  # 有目标才进冷却：空挥不计时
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
			tixing * ZHUAN_SHU.wen(self, &"tun_men_kan", {"mu": mu_biao}), mu_ti_xing):
		var yu_mu := mu_biao as YuNpc
		# 首领/鱼王不可整吞（鲸鲨要咬到残血、鱼王要打到败退），只有普通鱼才走吞食分支
		if yu_mu != null and yu_mu.get("shi_boss") != true and yu_mu.get("yu_wang") != true:
			_jie_chu_yin_shen()  # 整吞也算“咬中”：潜伏状态消耗掉，不把 ×2 留到下一次
			if shou_dong:
				_bo_shou_dong_ming_zhong(yu_mu, bu)  # 整吞也在吞下前播一次手动命中特效
			_chi_diao(yu_mu)
			_tun_chi_maichong()
			return true  # 整吞不给普通咬伤经验：经验已按鱼种分值走消化槽
	# A2：普通咬击 = 对方当前体型 3%；机器船拿不到鱼体型，沿用旧公式（船战节奏不动）
	# A4：咬中鱼/首领的致命区 = ×3；机器船玻璃舱的 ×3 在 JiQiChuan 内部结算，不能叠两次
	var shang_hai := ZhanDou.yao_ji_shang_hai(tixing, mu_ti_xing, zui_ba) if shi_yu \
			else ZhanDou.jiu_yao_ji_shang_hai(tixing, zui_ba)
	if bu == "zhi_ming" and shi_yu:
		shang_hai = ZhanDou.zhi_ming_shang_hai(tixing, mu_ti_xing, zui_ba)
	if _qian_fu_zhun_bei and ZhangBen.zhuang_lei(&"qian_fu_tu_xi"):
		# 潜伏下一口 ×2：双保险——_qian_fu_zhun_bei 管时机，账本管「确实还装备着它」
		shang_hai *= ZhangBen.zhao_zhu_dong(&"qian_fu_tu_xi").shu_zhi
		_jie_chu_yin_shen()
	if _kuang_bao_sheng_yu > 0.0:
		shang_hai *= _kuang_bao_bei_lv  # 狂暴撕咬：窗口内每一口都按倍率结算
	if _bao_shi_sheng_yu > 0.0:
		shang_hai *= _bao_shi_bei_lv  # 暴食连锁：刚吞完鱼的下一口加倍
	shang_hai *= _ruo_dian_bei(mu_biao)  # 弱点洞察：只对锁定目标加伤
	shang_hai *= _bei_ci_bei(mu_biao)  # 背刺直觉：咬到目标背后才加成
	shang_hai *= _jue_jing_bei(mu_biao)  # 绝境反咬：目标比我大得越多，这一口越狠
	if shang_hai > 0.0 and ZhangBen.bei_dong_zhi(&"jue_jing_fan_yao") > 0.0 and mu_ti_xing > tixing:
		TeXiaoKu.bo_bei_dong(&"jue_jing_fan_yao", self)  # 绝境反咬（被动）：以小博大那一口的血红爆闪（TASK-032）
	if _xue_xing_sheng_yu > 0.0:
		shang_hai *= 1.0 + _xue_xing_yao_shang  # 血腥狂热满档：窗口内咬伤加成
	# G T1 被动：破甲龙鳞——对体型比我大的敌人咬伤 +30%（机械船 tixing=99 同样触发）
	var po_jia := ZhangBen.bei_dong_zhi(&"po_jia_long_lin")
	if po_jia > 0.0 and mu_ti_xing > tixing:
		shang_hai *= 1.0 + po_jia / 100.0
		TeXiaoKu.bo_bei_dong(&"po_jia_long_lin", self, mu_biao)  # 破甲龙鳞（被动）：咬穿厚甲的鳞光碎裂（TASK-032）
	# 2026-11-09 专属技模块：咬伤倍率（默认 ×1）；模块可读 mu/bu 做条件判定（如只对某鱼种生效）
	shang_hai *= ZHUAN_SHU.wen(self, &"yao_shang_bei", {"mu": mu_biao, "bu": bu})
	if shou_dong:
		# 手动命中 ×1.5：放在全部被动/专属倍率之后、真正掉肉之前；
		# 致命区整吞分支在上面已返回，不吃这个倍率，吞噬门槛也照旧
		shang_hai *= SHOU_DONG_YAO_SHANG_BEI
	# B2 战绩：玩家对鱼/首领造成的掉肉总量（机器船不掉肉，不计）
	if shi_yu:
		ZhangBen.ji_zao_cheng_diao_rou(shang_hai)
	mu_biao.call("shou_dao_yao_ji", shang_hai, self, bu)
	if shou_dong:
		_bo_shou_dong_ming_zhong(mu_biao, bu)  # 手动攻击命中才播像素命中特效
	# 2026-11-09 专属技模块：命中事件（吸血/上状态类被动在此结算）
	ZHUAN_SHU.shi_jian(self, &"yao_zhong", {"mu": mu_biao, "bu": bu, "shang_hai": shang_hai})
	_yao_ji_lian_dong(mu_biao, shang_hai)  # 咬击落定后的被动联动：毒腺上毒 / 撕裂齿掉肉
	# TASK-026 咬伤经验：必须放在全部联动之后，读目标最终体型——撕裂齿/腐肉诱饵额外掉的肉也算
	if shi_yu:
		_ji_suan_yao_shang_jing_yan(mu_biao as YuNpc, mu_ti_xing)
		# 咬中后 0.6 秒内，同一目标蹭到我的接触伤害 ×0.2：给“咬住再贴身”留缓冲，不双倍惩罚
		if mu_biao != null and is_instance_valid(mu_biao) and not bool(mu_biao.get("si_le")):
			_yao_ji_mian_shang_mu = mu_biao
			_yao_ji_mian_shang_ji_shi = YAO_JI_MIAN_SHANG_SHI_JIAN
	return true


func _bo_shou_dong_ming_zhong(mu_biao: Node2D, bu: String) -> void:
	# 手动攻击命中特效（v2）：自动咬 / 空挥 / 咬不动都不播
	# 位置优先目标部位点（嘴 / 致命区 / 船体），没有 qu_dian 的目标退回身体中心；
	# 大小随施放者体长放大；致命区额外叠金色暴击爆点 + CRIT 数字
	var gen := get_parent()
	var wei := mu_biao.global_position
	if mu_biao.has_method("qu_dian"):
		wei = mu_biao.call("qu_dian", bu)
	if TeXiaoKu.bo_fan_kui(&"ming_zhong", gen, wei, mu_biao, 1.0, {"shi_zhe": self}) == null:
		# 资源缺失：回退旧的“待用”像素火花（选项 1 永久保留路径）
		var mu_ti_xing := float(mu_biao.get("tixing"))
		var bi := clampf(0.9 + mu_ti_xing * 0.06, 0.9, 2.2)
		TE_XIAO.shou_dong_yao_zhong(gen, wei, bi)
	if bu == "zhi_ming" and mu_biao is YuNpc:
		TeXiaoKu.bo_fan_kui(&"zhi_ming", gen, wei, mu_biao, 1.0, {"shi_zhe": self})  # 金色暴击爆点
		TeXiaoKu.bo_fan_kui(&"zhi_ming_shu", gen, wei, mu_biao)  # CRIT! 数字浮在致命区上方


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
	_yao_shang_jing_yan += sun_shi * YAO_SHANG_JING_YAN_MEI_TI
	var zheng := int(floor(_yao_shang_jing_yan))
	if zheng > 0:
		_yao_shang_jing_yan -= float(zheng)
		ZhangBen.jia_jing_yan(zheng)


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
			# 毒腺（被动专属，TASK-032）：毒绿泉在目标身上泛开；缺资源回退旧毒雾
			if TeXiaoKu.bo_bei_dong(&"du_xian", self, yu_npc) == null:
				TE_XIAO.zhong_du(get_parent(), yu_npc.global_position, 0.4)
	# 撕裂齿：咬中撕下肉块（块数 = 主值四舍五入：2/3/3——每块肉带 咬伤÷块数 的体型）
	var lie_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"si_lie_chi")
	if lie_ceng > 0:
		var lie_neng := ZhangBen.zhao_bei_dong(&"si_lie_chi")
		if lie_neng != null:
			var kuai := int(round(lie_neng.ceng_shu_zhi(lie_ceng)))
			yu_npc.diao_rou(kuai, shang_hai / maxf(float(kuai), 1.0))
	# 腐肉诱饵：咬中的鱼额外掉一块“发光肉”，把周围的鱼引过去抢食
	# 与撕裂齿分开算：这一块是诱饵，不是伤害折算；时长/半径都从能力表读
	var fu_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"fu_rou_you_er")
	if fu_ceng > 0:
		var fu_neng := ZhangBen.zhao_bei_dong(&"fu_rou_you_er")
		if fu_neng != null:
			yu_npc.diao_rou(1, maxf(0.1, shang_hai * 0.5), fu_neng.ceng_shu_zhi(fu_ceng), fu_neng.ban_jing)
	# G T1 被动：近身即麻——我主动咬中时额外叠毒晕（fu_shu_zhi=10，与每秒光环是同一张被动的两半）
	var jin := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if jin != null:
		yu_npc.jia_du_yun(jin.dang_zhi(&"fu_shu_zhi", 1))


func _yao_ji_lian_dong_chuan(mu_biao: Node2D, shang_hai: float) -> void:
	# 机械船版咬击联动：不掉肉块，把「撕裂齿/腐肉诱饵」折算成少量船体 HP；
	# 毒腺/近身即麻照常灌毒晕条（船满条后短失控，受内部抗性限制）。
	if mu_biao == null or not is_instance_valid(mu_biao) or bool(mu_biao.get("si_le")):
		return
	var du_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"du_xian")
	if du_ceng > 0 and mu_biao.has_method("jia_du_yun"):
		mu_biao.call("jia_du_yun", ZhangBen.bei_dong_zhi(&"du_xian"))
		TE_XIAO.zhong_du(get_parent(), mu_biao.global_position, 0.4)
	var lie_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"si_lie_chi")
	if lie_ceng > 0 and mu_biao.has_method("shou_dao_ji_neng_hp"):
		# 船不产生可拾取的肉块：按这一口实际 HP 的 50% 追加“撕裂”伤害
		mu_biao.call("shou_dao_ji_neng_hp", maxf(0.05, shang_hai * 0.5), self)
	var fu_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"fu_rou_you_er")
	if fu_ceng > 0 and mu_biao.has_method("shou_dao_ji_neng_hp"):
		# 腐肉诱饵对船不生成诱饵肉，只折算这一口 HP 的 25%
		mu_biao.call("shou_dao_ji_neng_hp", maxf(0.05, shang_hai * 0.25), self)
	var jin := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if jin != null and mu_biao.has_method("jia_du_yun"):
		mu_biao.call("jia_du_yun", jin.dang_zhi(&"fu_shu_zhi", 1))


func _geng_xin_beidong_aur(_delta: float) -> void:
	# 被动常驻光环脉冲（TASK-032）：按节流间隔重播循环特效，窗口由资源表 chi_xu 收
	# 肾上腺：低血/饥饿加速生效期间，血红速度线每 1.5 秒亮一波
	if _shen_shang_xian_jia_su() > 0.0 and _bei_dong_aur_ma(&"shen_shang_xian", 1.5):
		TeXiaoKu.bo_bei_dong(&"shen_shang_xian", self)
	# 隐匿气息：装备即有暗灰蓝薄雾贴身，每 4 秒续一轮（资源 2.8 秒窗口）
	if ZhangBen.bei_dong_zhi(&"yin_ni_qi_xi") > 0.0 and _bei_dong_aur_ma(&"yin_ni_qi_xi", 4.0):
		TeXiaoKu.bo_bei_dong(&"yin_ni_qi_xi", self)


func _bei_dong_aur_ma(bian_hao: StringName, jian_ge: float) -> bool:
	# 光环脉冲节流：到点返回 true 并记账（毫秒；默认远古保证首次必播）
	var xian_zai := Time.get_ticks_msec()
	var shang: float = float(_bei_dong_aur_ji_shi.get(bian_hao, -100000.0))
	if xian_zai - shang < jian_ge * 1000.0:
		return false
	_bei_dong_aur_ji_shi[bian_hao] = float(xian_zai)
	return true


func _shen_shang_xian_jia_su() -> float:
	# 肾上腺：当前体型 ≤ 上限 30% 时，每层 +30% 速度（0.3/0.6/0.9）
	# 满层附加：饥饿 ≤ 30（dang_biao.ji_e_yu）也触发——绝境里多一条活路
	var jia := ZhangBen.bei_dong_zhi(&"shen_shang_xian")
	if jia <= 0.0:
		return 0.0
	var chu_fa := tixing <= ZhangBen.ti_xing_shang_xian() * 0.3
	if not chu_fa:
		var yu := ZhangBen.bei_dong_fu_jia(&"shen_shang_xian", &"ji_e_yu")
		chu_fa = yu > 0.0 and ZhangBen.ji_e <= yu
	return jia if chu_fa else 0.0


func shi_fang_yu_jing() -> void:
	# 电感受器（被动）：NPC 把玩家锁定为目标时被叫到——头顶"!"预警（时长 0.5/0.75/1.0 秒）
	# 简化版：不做反应延迟减免，只给"背后有鱼盯上我"的信息
	var shi_chang := ZhangBen.bei_dong_zhi(&"dian_gan_shou_qi")
	if shi_chang <= 0.0:
		return
	_yu_jing_sheng_yu = maxf(_yu_jing_sheng_yu, shi_chang)
	if _yu_jing_biao == null:
		_yu_jing_biao = Label.new()
		_yu_jing_biao.text = "!"
		_yu_jing_biao.position = Vector2(-8.0, -92.0)
		_yu_jing_biao.add_theme_font_size_override("font_size", 30)
		_yu_jing_biao.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		add_child(_yu_jing_biao)
	_yu_jing_biao.visible = true
	# 电感受器特效：多条鱼可能在同一帧反复锁定玩家，这里按 0.5 秒节流，避免特效刷屏
	# 播放位置用玩家自身：这是“玩家感知到被盯上”的被动，贴在玩家身上不会被误读成 NPC 放电
	var xian_zai := Time.get_ticks_msec()
	if xian_zai - _dian_gan_fx_ji_shi >= 500:
		_dian_gan_fx_ji_shi = xian_zai
		if TeXiaoKu.bo_ming(&"jn_dian_gan", get_parent(), global_position, ti_chang() * 1.1) == null:
			TE_XIAO.dian_gan(get_parent(), global_position)


func _bao_shi_chu_fa() -> void:
	# 暴食连锁：吞下整鱼 → 窗口期内下一口咬伤 ×2（档 3 窗口 5 秒，重复吞刷新时长）
	var ceng := ZhangBen.dang_qian_bei_dong_ceng(&"bao_shi_lian_suo")
	if ceng <= 0:
		return
	var neng := ZhangBen.zhao_bei_dong(&"bao_shi_lian_suo")
	if neng == null:
		return
	_bao_shi_bei_lv = maxf(1.0, neng.shu_zhi)
	_bao_shi_sheng_yu = maxf(_bao_shi_sheng_yu, neng.dang_zhi(&"chi_xu", ceng))
	TeXiaoKu.lian_suo()  # 暴食连锁触发：UI 层金数字（x2 COMBO），不随体型缩放


func _yao_ji_mu_biao() -> Node2D:
	# 咬击区里最近的可咬目标：鱼、鲸鲨、机器船——只要会 shou_dao_yao_ji / qu_dian
	# 不写死 as YuNpc：机器船不继承鱼，但玩家该能用同一套咬击打它（鸭子类型）
	var zui_jin: Node2D = null
	var zui_jin_ju := INF
	for qu in yao_qu.get_overlapping_areas():
		var mu := qu.get_parent() as Node2D
		if mu == null or not is_instance_valid(mu):
			continue
		if not mu.has_method("shou_dao_yao_ji") or not mu.has_method("qu_dian"):
			continue  # 将来的水雷、道具不一定是可咬目标：只认契约，不认类型
		if mu.get("si_le") == true:
			continue
		var ju := global_position.distance_squared_to(mu.global_position)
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
		var ju := global_position.distance_squared_to(dian)
		if ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = bu
	return zui_jin


func _on_shang_qu_entered(qu: Area2D) -> void:
	# 闯进伤区：只管掉体型（代价的唯一入口）。吃逻辑已移嘴圈；无敌期内跳过，不重复伤
	var yu_npc := qu.get_parent() as YuNpc
	if yu_npc == null:
		return  # 不是鱼群（将来可能有别的区域闯进来），直接忽略
	# 对方要大到能吞我（它 ≥ 我 ×1.1）才伤得到；中间带同样无事发生
	if yu_npc.tixing >= tixing * TUN_CHI_BEI_LV and not wudi:
		# A2：接触伤害 = 我的当前体型 3%（由撞上来的鱼结算嘴巴系数）
		# 首领的“绝对体型碾压”：嘴咬走 BOOS_YAO_SHANG_HAI_BEI（90%），
		# 身体蹭到只走 BOOS_PENG_ZHUANG_HAI_BEI（18%）——蹭一下很痛，但不至于秒杀
		# 传来源：毒棘护体要反毒给撞上来的鱼（和咬击走同一条入口）
		var jie_chu := ZhanDou.yao_ji_shang_hai(yu_npc.tixing, tixing, yu_npc.zui_ba)
		if yu_npc.shi_boss:
			jie_chu *= YuNpc.BOOS_PENG_ZHUANG_HAI_BEI
		# TASK-026：刚咬中它 0.6 秒内，同一目标的接触伤害 ×0.2（首领倍率先算，再乘减免）
		if yu_npc == _yao_ji_mian_shang_mu and _yao_ji_mian_shang_ji_shi > 0.0:
			jie_chu *= YAO_JI_MIAN_SHANG_BEI
		shou_dao_yao_ji(jie_chu, yu_npc, "shen")


func _on_chi_qu_entered(qu: Area2D) -> void:
	# 小鱼游进吸附大圈：只给它打标记，路让它自己走（设计决策 1A：NPC 自决）
	var yu_npc := qu.get_parent() as YuNpc
	if yu_npc != null and tixing > yu_npc.tixing:
		yu_npc.bei_xi = self  # 打得过的小鱼才吸；大鱼不吸


func _on_chi_qu_exited(qu: Area2D) -> void:
	# 游出吸附圈：放手（不吸一辈子）
	var yu_npc := qu.get_parent() as YuNpc
	if yu_npc != null:
		yu_npc.bei_xi = null


func _shoushang(shang_hai: float = 1.0, lai_yuan = null) -> void:
	# 受伤统一入口：闪红 + 无敌 + 扣当前体型（血量）；默认 1.0 是接触伤害（策划案 8.6.3）
	# 等级（体型上限）不动——被打只觉得鱼变小了，不会掉级、更不会因为掉级丢进度
	# 软鳞：减伤 8/16/36%（满层质变写档位表覆写）——先减再扣，掉肉也按实扣的量折算
	var lin := ZhangBen.bei_dong_zhi(&"ruan_lin")
	if lin > 0.0:
		shang_hai *= 1.0 - clampf(lin / 100.0, 0.0, 0.9)
	# B2「差一点」：这一口会致死时，先记下击杀者与反杀口数（玩家当前体型是死亡前的值）
	if lai_yuan != null and is_instance_valid(lai_yuan) \
			and ZhangBen.dang_qian_ti_xing > 0.0 and shang_hai >= ZhangBen.dang_qian_ti_xing:
		ZhangBen.ji_lu_sha_shou(lai_yuan, ZhangBen.dang_qian_ti_xing)
	wudi = true
	modulate = Color(1.0, 0.4, 0.4)  # 闪红示警
	TeXiaoKu.bo_fan_kui(&"shou_ji", get_parent(), global_position, self)  # v2 受击红闪，随自身体型
	wudi_dingshi.start()
	YinXiang.fang(&"shou_shang")  # 受伤音：闪红和声音同一帧，反馈才对得上
	ZhangBen.shou_shang(shang_hai)  # 账本扣血 → ti_xing_bian_hua → 平滑缩小；归零时账本广播 si_wang
	# 多头容错：掉肉后 3 秒窗口内把「电系」主动冷却清零（内部 CD 8 秒，一次掉肉只触发一次）
	if shang_hai > 0.0 and ZhangBen.dang_qian_ti_xing > 0.0:
		_duo_tou_rong_cuo_chu_fa()
	if ZhangBen.dang_qian_ti_xing > 0.0:
		# 掉肉按伤害折算：1 点伤害 = 2 块（策划案 8.6.3）；轻咬不掉，免得满地是肉
		var rou_shu := int(round(shang_hai * float(DIAO_ROU_SHU)))
		if rou_shu > 0:
			# 每块肉带 伤害÷块数 的体型：捡回来也要 ÷1.5 折算，不能靠掉肉回满
			diao_rou(rou_shu, shang_hai / float(rou_shu))


func shou_dao_yao_ji(shang_hai: float, lai_yuan = null, _bu := "shen") -> void:
	# 被咬一口 / 被大鱼撞到：先反毒（毒棘护体），再走同一条受伤流程
	# lai_yuan/_bu 有默认值：机器船等旧调用方仍可单参调用；_bu 预留给分部位反应
	if wudi or _ni_liu_sheng_yu > 0.0:
		return  # 无敌：受伤后的短暂无敌 / 逆流闪避窗口都从这里挡下
	# 濒死逃逸爆发：最终伤害 ×0.5，放在所有减伤之前——致命判定/反伤都按减半后的数算
	shang_hai *= ZhangBen.bin_si_shang_hai_xi_shu()
	# G T1 被动：裂空步——每 5 秒一次，受击瞬间朝攻击者反方向瞬移 0.5 身位，并免掉这一口
	var lie := ZhangBen.zhao_bei_dong(&"lie_kong_bu")
	if lie != null and nei_bu_leng_que_sheng(&"lie_kong_bu") <= 0.0:
		_dong_nei_bu_leng_que(&"lie_kong_bu", lie.nei_bu_leng_que)
		var chao := -Vector2.RIGHT.rotated(dang_qian_jiao)
		if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan is Node2D:
			chao = global_position - (lai_yuan as Node2D).global_position
		if chao.length_squared() < 0.001:
			chao = -Vector2.RIGHT.rotated(dang_qian_jiao)
		position += chao.normalized() * lie.dang_zhi(&"shu_zhi", 1) * _shen_wei()
		_xian_zhi_zai_di_tu_nei()
		_ni_liu_sheng_yu = maxf(_ni_liu_sheng_yu, 0.3)  # 瞬移后 0.3 秒无敌：挡掉同一帧的连续接触
		# 裂空步（被动）：原位紫隙撕开 + 侧移闪现流光（TASK-032）；缺资源回退旧闪身
		if TeXiaoKu.bo_bei_dong(&"lie_kong_bu", self) == null:
			if TeXiaoKu.bo_ming(&"jn_ni_liu", get_parent(), global_position, ti_chang() * 0.9) == null:
				TE_XIAO.ni_liu(get_parent(), global_position, 0.9)
		return
	# G T1 被动：幽灵船骸——25% 概率虚化穿身免掉这一口；内部 CD 4 秒
	# 只认鱼咬：船炮/炸弹不是“被咬”，不能靠虚化白免
	var you := ZhangBen.zhao_bei_dong(&"you_ling_chuan_hai")
	if you != null and lai_yuan is YuNpc \
			and nei_bu_leng_que_sheng(&"you_ling_chuan_hai") <= 0.0 \
			and randf() * 100.0 < ZhangBen.bei_dong_zhi(&"you_ling_chuan_hai"):
		_dong_nei_bu_leng_que(&"you_ling_chuan_hai", you.nei_bu_leng_que)
		# 幽灵船骸（被动）：船骸肋骨剪影穿身免伤（TASK-032）；缺资源回退旧闪身
		if TeXiaoKu.bo_bei_dong(&"you_ling_chuan_hai", self) == null:
			if TeXiaoKu.bo_ming(&"jn_ni_liu", get_parent(), global_position, ti_chang() * 0.9) == null:
				TE_XIAO.ni_liu(get_parent(), global_position, 0.9)
		return
	# G T1 被动：破甲龙鳞——咬我的比我大，这一口再 -10%
	var po := ZhangBen.zhao_bei_dong(&"po_jia_long_lin")
	if po != null and lai_yuan is YuNpc:
		var lai_ti = lai_yuan.get("tixing")
		if lai_ti != null and float(lai_ti) > tixing:
			shang_hai *= 1.0 - clampf(po.dang_zhi(&"fu_shu_zhi", 1) / 100.0, 0.0, 0.9)
			# 破甲龙鳞（被动受击侧）：厚甲挡下这一口的鳞光（TASK-032）
			TeXiaoKu.bo_bei_dong(&"po_jia_long_lin", self)
	# 锈鳞：咬我的人被锈蚀鳞片电到，电麻条上涨（25/32.5/40）
	var xiu := ZhangBen.bei_dong_zhi(&"xiu_lin")
	if xiu > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != self and lai_yuan.has_method("jia_dian_ma"):
		lai_yuan.jia_dian_ma(xiu)
		var dian_wei: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else global_position
		if TeXiaoKu.bo_ming(&"jn_dian_gan", get_parent(), dian_wei,
				TeXiaoKu.ti_kuan(lai_yuan) * 0.8) == null:
			TE_XIAO.fang_dian(get_parent(), dian_wei, 0.5)  # 小电圈挂在攻击者身上：一眼看出是谁被电
	# 凝胶弹肤（进化专属被动）：掉体型伤害 -20%，其中 20% 反弹给咬击者
	var ning := ZhangBen.bei_dong_zhi(&"ning_jiao_tan_fu")
	if ning > 0.0:
		shang_hai *= 1.0 - clampf(ning / 100.0, 0.0, 0.6)
		# 凝胶弹肤（被动）：被咬凹陷弹回拉丝（TASK-032）
		TeXiaoKu.bo_bei_dong(&"ning_jiao_tan_fu", self)
		if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan != self \
				and lai_yuan.has_method("shou_dao_yao_ji"):
			lai_yuan.shou_dao_yao_ji(shang_hai * ning / 100.0, self)
	# 硬壳护体：先削伤害，再把咬我的人顶开（顶退不改变伤害结算）
	if _ying_ke_sheng_yu > 0.0:
		shang_hai *= 1.0 - clampf(_ying_ke_jian_shang, 0.0, 0.9)
		if TeXiaoKu.bo_ming(&"jn_ying_ke", get_parent(), global_position, ti_chang() * 0.9) == null:
			TE_XIAO.ying_ke_hu_ti(get_parent(), global_position, 0.7)  # 壳被咬中：亮一圈
		if lai_yuan is YuNpc and is_instance_valid(lai_yuan) and not lai_yuan.si_le \
				and lai_yuan.has_method("tui_kai"):
			var cha: Vector2 = lai_yuan.global_position - global_position
			if cha.length_squared() < 0.001:
				cha = Vector2.RIGHT.rotated(randf() * TAU)
			lai_yuan.tui_kai(cha.normalized(), 130.0)  # 咬硬壳被弹开：壳的“反作用力”
	# G T1 被动：蛇发喷毒——受击自动向攻击者喷毒晕 30%，内部 CD 2 秒
	var she := ZhangBen.zhao_bei_dong(&"she_fa_pen_du")
	if she != null and nei_bu_leng_que_sheng(&"she_fa_pen_du") <= 0.0 \
			and lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan != self \
			and lai_yuan.has_method("jia_du_yun"):
		_dong_nei_bu_leng_que(&"she_fa_pen_du", she.nei_bu_leng_que)
		lai_yuan.jia_du_yun(she.dang_zhi(&"shu_zhi", 1))
		var du_wei: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else global_position
		if TeXiaoKu.bo_ming(&"jn_du_puddle", get_parent(), du_wei,
				TeXiaoKu.ti_kuan(lai_yuan) * 0.9, {"chi_xu": 0.8}) == null:
			TE_XIAO.zhong_du(get_parent(), global_position, 0.6)
	# 毒棘护体：被动层数从账本读，数值从能力表读；咬我的人叠毒晕条
	# 反毒放在扣血之前：即使这一口把我咬死，对方也得中毒（高风险食物的定位）
	var ceng := ZhangBen.dang_qian_bei_dong_ceng(&"du_ji_hu_ti")
	if ceng > 0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.has_method("jia_du_yun"):
		var neng := _zhao_bei_dong(&"du_ji_hu_ti")
		if neng != null:
			lai_yuan.jia_du_yun(neng.ceng_shu_zhi(ceng))
			var du_wei2: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else global_position
			# 毒棘护体（被动）：毒荆棘在攻击者身上炸开（TASK-032）；缺资源回退旧毒雾
			if TeXiaoKu.bo_bei_dong(&"du_ji_hu_ti", self, lai_yuan) == null:
				if TeXiaoKu.bo_ming(&"jn_du_puddle", get_parent(), du_wei2,
						TeXiaoKu.ti_kuan(lai_yuan) * 0.8, {"chi_xu": 0.8}) == null:
					TE_XIAO.zhong_du(get_parent(), global_position)  # 毒棘反弹：让玩家看到“这一口带毒”
	# 硬鳞反击：这一口的部分伤害弹回攻击者（20/25/30%）
	# 反伤也走 shou_dao_yao_ji：NPC 那边会闪红记仇——“打了反而更凶”是设计的一部分
	var fan := ZhangBen.bei_dong_zhi(&"ying_lin_fan_ji")
	if fan > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != self and lai_yuan.has_method("shou_dao_yao_ji"):
		lai_yuan.shou_dao_yao_ji(shang_hai * fan, self)
		# 硬鳞反击（被动）：钢鳞弧排闪光 + 反击弧甩回（TASK-032）；缺资源回退旧弹片/鳞片闪光
		if TeXiaoKu.bo_bei_dong(&"ying_lin_fan_ji", self) == null:
			if TeXiaoKu.bo_fan_kui(&"fan_shang", get_parent(), global_position, null,
					1.0, {"shi_zhe": self}) == null:
				TE_XIAO.ying_lin(get_parent(), global_position)  # 硬鳞真正弹伤时才亮，普通受击不播
	# G T1 被动：棘冠反甲——窗口期内反弹所受伤害 40%，反弹带毒晕 25%/次
	if _ji_guan_sheng_yu > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != self and lai_yuan.has_method("shou_dao_yao_ji"):
		lai_yuan.shou_dao_yao_ji(shang_hai * _ji_guan_fan_bei, self)
		if lai_yuan.has_method("jia_du_yun"):
			lai_yuan.jia_du_yun(_ji_guan_du)
		if TeXiaoKu.bo_ming(&"ji_guan", get_parent(), global_position,
				ti_chang() * 1.2, {"chi_xu": 0.8}) == null:
			TE_XIAO.ying_lin(get_parent(), global_position, 1.0)
	# G T1 被动：亡灵骨躯——这一口本来会致死时改成掉 3 级体型，每局 2 次
	# 只认鱼咬（船炮不是“致命区被咬”）；判定放在所有减伤之后，按最终伤害算，转换后至少留 1 级
	var wang := ZhangBen.zhao_bei_dong(&"wang_ling_gu_qu")
	if wang != null and lai_yuan is YuNpc \
			and shang_hai >= ZhangBen.dang_qian_ti_xing and hai_neng_yong_mei_ju(wang):
		_ji_mei_ju_yong_ci(wang.bian_hao)
		shang_hai = clampf(wang.dang_zhi(&"shu_zhi", 1), 0.0, maxf(0.0, ZhangBen.dang_qian_ti_xing - 1.0))
		# 亡灵骨躯（被动）：骨白骨架重组成形 + 幽蓝魂环（TASK-032）；缺资源回退死亡白光/旧鳞片
		if TeXiaoKu.bo_bei_dong(&"wang_ling_gu_qu", self) == null:
			if TeXiaoKu.bo_fan_kui(&"si_wang", get_parent(), global_position, null,
					1.0, {"shi_zhe": self}) == null:
				TE_XIAO.ying_lin(get_parent(), global_position, 1.2)
	# 2026-11-09 专属技模块：受击结算的两道钩子——
	# 1) shou_shang_bei：专属被动的受击减伤/增伤倍率（默认 ×1，旧数值完全不变）
	# 2) bei_yao：闪避类被动可整口吃掉（返回 true = 这一口免伤，模块自己播特效/扣次数）
	shang_hai *= ZHUAN_SHU.wen(self, &"shou_shang_bei",
			{"lai_yuan": lai_yuan, "shang_hai": shang_hai, "bu": _bu})
	if ZHUAN_SHU.shi_jian(self, &"bei_yao",
			{"lai_yuan": lai_yuan, "shang_hai": shang_hai, "bu": _bu}):
		_jie_chu_yin_shen()
		return
	_jie_chu_yin_shen()  # 受伤破隐：潜伏的 ×2 不留给下一次
	_shoushang(shang_hai, lai_yuan)


func jia_dian_ma(liang: float) -> void:
	# 被电鳗电到：只记进账本（玩家不自己存控制条，HUD 与失控判定都读账本）
	ZhangBen.jia_dian_ma(liang)
	if TeXiaoKu.bo_ming(&"jn_fang_dian", get_parent(), global_position,
			ti_chang() * 0.8) == null:
		TE_XIAO.fang_dian(get_parent(), global_position, 0.5)  # 小号电圈：告诉玩家“你被电了”


func jia_du_yun(liang: float) -> void:
	# 被蓑鲉毒到（被它咬）：同样记进账本
	ZhangBen.jia_du_yun(liang)
	if TeXiaoKu.bo_ming(&"jn_du_puddle", get_parent(), global_position,
			ti_chang() * 0.8, {"chi_xu": 0.6}) == null:
		TE_XIAO.zhong_du(get_parent(), global_position, 0.4)  # 小号毒雾：中毒反馈


func chi_du_yu(liang: float) -> void:
	# 吃毒鱼（吞下带毒鱼种）：走递减入口——8 秒内连吃收益 ×0.7/0.4/0.3；被咬仍走 jia_du_yun
	ZhangBen.jia_du_yun_chi_du_yu(liang)
	if TeXiaoKu.bo_ming(&"jn_du_puddle", get_parent(), global_position,
			ti_chang() * 0.8, {"chi_xu": 0.6}) == null:
		TE_XIAO.zhong_du(get_parent(), global_position, 0.4)


func tui_kai(fang_xiang: Vector2, ju_li: float, shi_chang: float) -> void:
	# 外部击退唯一入口（机器船船锚）：位移独立于游动速度，方向固定、持续时间内匀速推走
	# 玩家被推时仍能操作——击退不抢控制权，只在 _process 末尾叠一段位移
	if ju_li <= 0.0 or shi_chang <= 0.0:
		return
	_tui_kai_fang = fang_xiang.normalized() if fang_xiang.length_squared() > 0.001 else Vector2.UP
	_tui_kai_su_du = ju_li / shi_chang
	_tui_kai_sheng_yu = shi_chang


func jia_wai_bu_jian_su(bei_lv: float, shi_chang: float) -> void:
	# 外部减速唯一入口（机器船探照灯）：取更狠的倍率、更长的剩余时间，不叠加相乘
	if bei_lv <= 0.0 or shi_chang <= 0.0:
		return
	if _wai_bu_jian_su_sheng_yu > 0.0:
		_wai_bu_jian_su_bei = minf(_wai_bu_jian_su_bei, bei_lv)
	else:
		_wai_bu_jian_su_bei = bei_lv
	_wai_bu_jian_su_sheng_yu = maxf(_wai_bu_jian_su_sheng_yu, shi_chang)


func diao_rou(shu: int, mei_kuai_ti_xing := MEI_KUAI_ROU_TI_XING) -> void:
	# 掉鱼肉：往四周随机方向弹出去，避免和受伤者叠在一起被秒吃
	for i in range(shu):
		var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
		rou.ti_xing_liang = mei_kuai_ti_xing  # 每块肉携带的体型量：吃回来时 ÷1.5
		var jiao := randf_range(0.0, TAU)
		rou.position = position + Vector2(cos(jiao), sin(jiao)) * randf_range(46.0, 58.0)
		rou.position.x = clampf(rou.position.x, 40.0, DI_TU_DA_XIAO.x - 40.0)
		rou.position.y = clampf(rou.position.y, 40.0, DI_TU_DA_XIAO.y - 40.0)
		# 受伤信号来自物理查询刷新期间，此时直接 add_child(Area2D) 会报
		# "Can't change this state while flushing queries"——物理帧里必须延迟到空闲帧
		if Engine.is_in_physics_frame():
			get_parent().add_child.call_deferred(rou)
		else:
			get_parent().add_child(rou)  # 挂到场景层，不跟玩家一起移动/缩放


func _si_wang() -> void:
	# 体型跌破死亡线：切结算页。change_scene_to_file 整场景销毁重建——
	# Main 全树（玩家 buff/bei_xi 标记/鱼群/弹窗）就地释放，账本（Autoload）常驻带走数据
	# v2 转场挂根节点：场景切走后像素溶解还能盖在结算页上走完，不会随 Main 一起被拆掉
	TeXiaoKu.zhuan_chang()
	get_tree().change_scene_to_file("res://scenes/JieSuan.tscn")


func _jiechu_wudi() -> void:
	wudi = false
	modulate = Color.WHITE  # 恢复原色


func _on_ti_xing_bian_hua(dang_qian: float, _shang_xian: float) -> void:
	# 显示体型变了（升级回满 / 受伤变小 / 吃东西回血）：账本已是新值，显示层 Tween 追过去
	# 0.25 秒——受伤要立刻看得见"我变小了"，回血也别慢吞吞
	# 记住这条 Tween：连续受伤 / 进化换外观时先杀掉旧的，避免两条抢同一个 scale
	if _ti_xing_tui != null and _ti_xing_tui.is_valid():
		_ti_xing_tui.kill()
	_ti_xing_tui = create_tween()
	_ti_xing_tui.tween_property(self, "scale", _ti_xing_vector(), 0.25).set_ease(Tween.EASE_OUT)
	# 保底在体型变化时判定：受伤掉到 15% 以下立刻给逃逸窗口，不等下一帧输入
	_try_chu_fa_bin_si(dang_qian)


func _try_chu_fa_bin_si(dang_qian: float) -> void:
	# 濒死逃逸爆发（缺口 11）：每局 1 次，触发后 5 秒速度/受伤/NPC 感知三效果同时生效
	if not ZhangBen.chu_fa_bin_si(dang_qian):
		return
	# 死亡爆发特效就近取用（小尺寸挂在身上，避免误读成"已经死了"）
	TeXiaoKu.bo_ming(&"fb_si_wang", get_parent(), global_position, ti_chang() * 0.6)
	_bin_si_bian_yuan_mai_chong()


func _bin_si_bian_yuan_mai_chong() -> void:
	# 屏幕边缘暗红脉冲：4 条 ColorRect 挂在独立 CanvasLayer（layer=50，盖住世界、不挡 HUD 输入）
	# 20 个 0.25 秒半周期 = 5 秒，与账本窗口同步；层随玩家节点一起释放，不留残影
	if _bin_si_ceng != null and is_instance_valid(_bin_si_ceng):
		_bin_si_ceng.queue_free()
	var ceng := CanvasLayer.new()
	ceng.name = "BinSiBianYuan"
	ceng.layer = 50
	add_child(ceng)
	_bin_si_ceng = ceng
	# 四条边放进同一个容器：只 tween 容器的 modulate:a，一次调用四条一起亮/暗
	var rong := Node2D.new()
	rong.modulate = Color.WHITE
	rong.modulate.a = 0.0
	ceng.add_child(rong)
	var hou := SHU_ZHI.BIN_SI_BIAN_YUAN_HOU_DU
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
	var tween := create_tween()
	for i in range(10):  # (0.25 亮 + 0.25 暗) × 10 = 5 秒，与账本窗口同步
		tween.tween_property(rong, "modulate:a", 0.5, 0.25)
		tween.tween_property(rong, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func() -> void:
		if is_instance_valid(ceng):
			ceng.queue_free()
		_bin_si_ceng = null)


func _tun_chi_maichong() -> void:
	# 吞吃瞬间脉冲：链式两段——先快速弹大 8%，再回弹到真实体型（每次都以 tixing 收尾，不漂移）
	var tween := create_tween()
	tween.tween_property(self, "scale", _ti_xing_vector() * 1.08, 0.08)
	tween.tween_property(self, "scale", _ti_xing_vector(), 0.12)
