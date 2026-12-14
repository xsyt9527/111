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
# 破空俯冲真位移（批次 C，#11，2026-11-27）：俯冲距离 = 落点半径 × 2（身位，基础 5 身位）。
# 策划没给距离，先按手感定，要调改这里
const PO_KONG_CHONG_JU_BEI := 2.0
const ZHUAN_SHU := preload("res://scripts/zhuan_shu_ku.gd")  # 进化专属技模块分派（2026-11-09）
const YING_YANG := preload("res://scripts/ying_yang.gd")  # 隐藏营养值系统纯逻辑层（2026-11-20）
const DI_TU_DA_XIAO := Vector2(4128, 2304)  # 3×3 拼图世界尺寸（3 × 1376, 3 × 768）
const WAI_HAI_HUO_DONG_BAN_JING := 20000.0  # 批次 3（2026-11-30）：可游出九宫——四向外海活动半径（像素）；批次 68（2026-12-07 玩家实测「某个方向一端走不下去」）从 5000 放宽到 20000，外海纵深大增
# 地图边界夹取：食物可达上限（与 ZhiWuQun.BIAN_JU / ZhiWu 珊瑚碰撞半径同步）
const ROU_KUAI_CHANGJING := preload("res://scenes/RouKuai.tscn")  # 鱼肉块蓝图
const DIAO_ROU_SHU := 2  # 受伤一次掉 2 块（伤害量的临时映射，TASK-012 调参）
const MEI_KUAI_ROU_TI_XING := 0.5  # 每块鱼肉默认携带的体型量（直接调 diao_rou 时的兜底）
const XIAO_HUA_SHI_CHANG := 3.0  # A8 消化一口要 3 秒：吞下去不等于拿到手（策划案 8.4 消化槽）
# ---- 批次 72（需求6）：开局 1 分钟隐藏发育 buff——0~60s 吃鱼经验 ×1.5，无任何 UI/文案提示 ----
# 按「吞下时刻」锁倍率（消化槽延迟 3s，若按结算时刻查钟，59s 吞的鱼 61s 入账会静默丢 buff）：
# _chi_diao 入槽时把倍率锁进槽项，结算时经 shi_jian_jing_yan 的锁存参数走；咬伤经验实时结算天然正确。
# 与批次 68 开局体型保护（管「刷出来的鱼小」）正交：本条管「吃下去的经验多」，常量独立。
const KAI_JU_YIN_CANG_JIA_CHENG := 1.5   # 开局隐藏福利倍率
const KAI_JU_JIA_CHENG_MIAO := 60.0      # 窗口：ZhangBen.ju_nei_shi_jian < 60 生效
const TE_XIAO := preload("res://scripts/te_xiao.gd")  # 放电/中毒的一次性特效生成器
const SHANG_DIAN := preload("res://scripts/shang_dian.gd")  # 批次 45：珍珠商店皮肤主题色换算（静态函数）
const CHI_YU_TI_XING_BEI := 1.2  # 吃 NPC 鱼的体型收益 +20%（缺口 28；鱼肉块不走这条，保持原样）
const XU_YING_SHAN_XIAN := 0.2  # 快闪虚影：硬切登场后镇住多久再散（秒）；2026-11-28 替身镇场改版前是 0.55 秒的「放大到最大」时长
const XU_YING_TOU_MING := 0.55  # 虚影峰值透明度：半透明，不挡住玩家本体
const XU_YING_DA_XIAO := 1.1  # 快闪虚影大小 = 玩家贴图 ×这个倍数（2026-11-28 替身镇场改版：原 1.9 硬拉大，像素颗粒和本体不一致）
const XU_YING_ZHEN_CHANG_BEI := 1.1  # 大招替身镇场：替身体型 = 本体 ×这个倍数（不放大，站着镇场）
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
var _shang_yuan_xing_ban_jing := 55.0  # 被吃区基础半径（tscn 原值）：回退基础形态时还原
var _bin_si_ceng: CanvasLayer = null  # 濒死爆发的屏幕边缘脉冲层（独立 CanvasLayer，挂在自己身上随死亡清理）
var _bin_si_tui: Tween = null  # 脉冲补间：重播前先 kill 旧的，防止旧回调抓着已释放的层报 capture freed
var wudi := false  # 受伤后的短暂无敌标记
var _sheng_ji_tui: Tween = null  # 升级精灵脉冲补间：重复升级先杀掉旧的，避免两条抢子节点 scale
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
var zhu_dong_chong_neng := {}  # 批次31：控制类充能存储：bian_hao -> 剩余次数（>1 连放不进冷却；进冷却清零后按档回满）
var yin_shen := false  # 潜伏中：NPC 索敌跳过玩家（只影响感知，不影响判定）
var _su_du_bei_lv := 1.0  # 极速倍率：1.0 = 正常，2.0 = 双倍
var _su_du_sheng_yu := 0.0  # 极速剩余（秒）
var shi_jian_su_du_bei := 1.0     # 批次 36：随机事件速度倍率（顺风洋流 +40%，结束还原 1.0）
var shi_jian_jing_yan_bei := 1.0  # 批次 36：随机事件经验倍率（污染水域 ×2，结束还原 1.0）
const CHAN_WO_JIAN_SU_BEI := 0.25  # 批次 37：被乌贼触手缠握时的速度倍率（仅剩 25% 推进）
var mo_wu_jian_su_bei := 1.0      # 批次 37：乌贼墨雾减速倍率（雾中 0.7，游出还原 1.0；墨雾节点管还原）
var chan_wo_sheng_yu := 0.0       # 批次 37：触手缠握剩余（>0 = 被抓握：速度受压制；乌贼侧管掉血与挣脱）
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
var _lian_tun_shu := 0  # 连吞狂热：当前连吞窗口内已吞条数（成员变量——lambda 值拷贝教训，计数必须挂成员）
var _lian_tun_ji_shi := 0.0  # 连吞窗口剩余（秒）：归零即断连，重新数
var _lian_tun_sheng_yu := 0.0  # 连锁狂热剩余（秒）：>0 时咬速加倍
var _lie_shou_ji_shi := 0.0  # 猎手直觉扫描节拍（每 0.5 秒扫一圈）
var _yu_jing_sheng_yu := 0.0  # 电感受器预警剩余（秒）：头顶"!"
var _dian_gan_fx_ji_shi := -1000  # 电感受器特效上次播放时刻（毫秒）：多条鱼反复预警时节流，默认 -1000 保证首次触发必定播
var _bei_dong_aur_ji_shi := {}  # 被动常驻光环脉冲节流（TASK-032）：id → 上次播放毫秒
var _yu_jing_biao: Label = null  # 预警标记（懒创建：第一次预警才 new，死后随节点释放）
var _ruo_dian_mu_biao: Node2D = null  # 弱点洞察主锁定：视野内体型最大的敌人（普通鱼或机械船，可空）
var _ruo_dian_mu_biao_lie: Array = []  # 批次 8 群体锁定（2026-12-01）：视野半径内「全部」被锁定敌人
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
# 批次 30：电磁脉冲（第五艘·猎杀舰）命中后的冷却压制窗口——窗口内主动技能冷却
# 按 DIAN_MAI_LENG_QUE_JIAN_SU 半速倒数（= 出招冷却时间 ×2），过期自动解除
var dian_mai_chong_ji_sheng_yu := 0.0  # 冷却压制剩余（秒）
const DIAN_MAI_LENG_QUE_JIAN_SU := 0.5  # 压制窗口内冷却倒数倍率（0.5 = 冷却 ×2）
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
var _fu_chong_fang := Vector2.RIGHT  # 俯冲方向（释放瞬间锁定；滑翔期间摇杆仍可微调落点）
var _fu_chong_su_du := 0.0  # 俯冲线速度（像素/秒）= 落点半径 × PO_KONG_CHONG_JU_BEI ÷ 基础时长
var _huan_feng_sheng_yu := 0.0  # 唤风剩余
var _huan_feng_fang := Vector2.RIGHT  # 洋流方向（施放瞬间定格）
var _fang_dian_tun_chuang := 0.0  # 放电麻痹后的「电软整吞」窗口（秒）：窗口里失控的鱼进嘴圈直接整吞
var _ji_neng_tun_mian_jian := {}  # {鱼实例 id: 免门槛整吞剩余秒}（到点自动清）；鬼火引路/帮吃撕肉共用
var _huan_feng_bei := 1.3  # 同向加速倍率
var _huan_feng_ni_bei := 0.75  # 逆向 NPC 减速倍率
var _huan_feng_er_yan := false  # 唤风二段：本次施法是否已放过首口大风涡
var _huan_feng_er_ji := 0.0  # 唤风二段：小风涡续播节流（秒）
var _ji_guan_sheng_yu := 0.0  # 棘冠反甲剩余
var _ji_guan_fan_bei := 0.4
var _ji_guan_du := 25.0
var _kong_que_sheng_yu := 0.0  # 孔雀幻影剩余
var _kong_que_ying: Array[Node2D] = []  # 幻影节点（2 个）
var _kong_que_ming_zhong := {}  # 幻影已毒过的 NPC：instance_id -> true
var _kong_que_xiang := 0.0  # 幻影绕圈相位
var _kong_que_fx: Node2D = null  # 开技虹彩环节点：连放时先把上一发收掉（#4 残光）
var _kong_que_tuo_ji := 0.0  # 孔雀幻影残影拖尾计时：每 0.12 秒给每条幻影留一张渐隐快照
var _tai_sui_rou: RouKuai = null  # 岁星绽爆掷出的肉灵：落地引鱼，TAI_SUI_HUI_SHOU_DENG 秒后原地爆裂
var _tai_sui_qie := 0.1  # 本次割掉的体型量：爆裂直伤 = 2×此值，炸出的碎肉各回一半
var _tai_sui_sheng_yu := 0.0  # 太岁割肉回收窗口剩余（秒）
var _tai_sui_deng := TAI_SUI_HUI_SHOU_DENG  # 批次31：岁星绽爆等待秒数（默认 1.5 秒；范围类升级每级 ×0.8）
var _tai_sui_rou_ji_shi := 0.0  # 诱饵肉落地多久了：先让鱼追一会儿再往回收
var _shi_hua_qian_yao := 0.0  # 石化之瞳施法前摇剩余
var _shi_hua_neng: NengLi = null
var _shi_hua_qian_fx: Node2D = null  # 前摇瞳光节点：释放瞬间收掉，别和生效特效叠一块儿
const JI_NENG_TUN_MIAN_MIAO := 3.0  # 帮吃：被撕软/反甲刺中的普通鱼，这么多秒内进嘴圈免门槛整吞
const TAI_SUI_HUI_SHOU_DENG := 1.5  # 岁星绽爆（原太岁割肉）：肉灵落地先让鱼追 1.5 秒再爆
const TAI_SUI_LA_SHEN_WEI := 3.0  # 岁星绽爆：炸开的鱼被拉向嘴尖的速度（身位/秒）
const CI_CHANG_LA_SHEN_WEI := 4.0  # 磁场护壁吸食速度兜底（身位/秒）：正式数值在专属能力 ci_chang_hu_bi 的 fu_shu_zhi
const LEI_BAO_LA_SHEN_WEI := 2.0  # 雷暴召唤：被雷劈中的可吞鱼朝嘴尖拉近的身位数
const JIN_SHEN_LA_SHEN_WEI := 1.0  # 近身即麻：每拍把圈内的可吞鱼朝嘴尖拖的身位数
const SHE_FA_SI_ROU_SHANG := 0.5  # 蛇发喷毒：反咬攻击者的额外直伤（级，无视减伤）；撕肉那 0.5 另算
const BANG_CHI_SI_ROU_SHANG := 0.5  # 帮吃通用：每撕一块肉，鱼直扣的体型（级）

## 主动技真正放出来了（空放/被门禁挡下不发）：表现层监听（时停演出/技能释放镜头）
signal zhu_dong_yi_shi_fang(neng: NengLi)
# ---- 脱手选位（批次 E1，2026-11-27）：挂标技能按下先进瞄准态，摇杆拖落点、松手才放 ----
## 瞄准开始/结束。kai=true 进入；false = 已退出（松手释放或再按技能键取消之后）。
## 表现层（Main）监听它做世界暂停/恢复、时停灰、指示器、镜头；没人在听 = 不在对局里，不进瞄准
signal miao_zhun_gai_bian(neng: NengLi, kai: bool)
var miao_zhun_neng: NengLi = null  # 正在瞄准的脱手选位技；null = 没在瞄准
var miao_zhun_wei := Vector2.ZERO  # 当前落点（世界坐标）：指示器每帧回写，松手就在这里放
var _miao_zhun_luo_dian := Vector2.INF  # 释放那一瞬间的落点：技能函数读到就按它摆位，放完即清
var _jin_shen_ji_shi := 0.0  # 近身即麻：每 1 秒结算一次
var _gong_sheng_ji_shi := 0.0  # 共生海葵：每 4 秒结算一次
var _si_wang_zhong := false  # 被吃掉死演出进行中：防止重复切结算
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
	# 批次 45 → 批次61：皮肤外观收口——形态应用（ying_yong_xing_tai）内已按
	# 「专属序列条优先（归白）/ 缺图回退主题色调色」刷新过外观；这里只兜
	# 「没走过形态应用」的裸进局（账本开局形态为空），避免把已归白的序列条染回主题色
	if is_inside_tree() and ZhangBen.dang_qian_xing_tai == null and ZhangBen.dang_qian_jin_hua == null:
		ying_yong_pi_fu(SHANG_DIAN.pi_fu_dang_qian_se())
	zui_qu.area_entered.connect(_on_zui_qu_entered)
	shang_qu.area_entered.connect(_on_shang_qu_entered)
	chi_qu.area_entered.connect(_on_chi_qu_entered)
	chi_qu.area_exited.connect(_on_chi_qu_exited)
	# 被吃区半径要按进化形态的躯干厚度改：tscn 里的 CircleShape2D 是共享资源，
	# 直接改会波及所有 Yu 实例——先复制成实例私有的一份
	var shang_xing := shang_qu.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shang_xing != null and shang_xing.shape != null:
		shang_xing.shape = shang_xing.shape.duplicate()
		_shang_yuan_xing_ban_jing = (shang_xing.shape as CircleShape2D).radius
	wudi_dingshi.timeout.connect(_jiechu_wudi)
	# 批次 55：商店「开局护盾」——开局 N 秒不可被咬（每级 3 秒，0~6 秒；未购买零开销不启动计时）
	var hu_dun := SHANG_DIAN.kai_ju_hu_dun_miao()
	if hu_dun > 0.0:
		jin_ru_wudi(hu_dun)
	# 只连 ti_xing_bian_hua：升级回满、受伤扣血、吃东西回血都会广播它——
	# 一个信号管全部“显示体型变了”，避免和 sheng_ji 两条 tween 抢同一个 scale。
	# TASK-019：sheng_ji 另作升级反馈（0.6 秒免伤 + 子精灵脉冲），不碰根节点 scale。
	ZhangBen.ti_xing_bian_hua.connect(_on_ti_xing_bian_hua)
	ZhangBen.sheng_ji.connect(_on_sheng_ji)  # 只连玩家实例：升级瞬间免伤，YuNpc 不连
	ZhangBen.neng_li_zhuang_bei.connect(_on_neng_li_zhuang_bei)  # 批次31：升级/换装瞬间顶满控制类充能
	ZhangBen.si_wang.connect(_si_wang)  # 体型（血量）归零：切结算
	ZhangBen.jin_hua_wan_cheng.connect(_on_jin_hua_wan_cheng)  # 进化：换外观 + 数值 ×1.5
	_geng_xin_chi_qu_ban_jing()


func _geng_xin_chi_qu_ban_jing() -> void:
	# 电感受器（帮吃 2026-11-28）：磁吸圈半径按层数放大 +15%/30%/50%（档位表 chi_qu_zeng，单位 %）；
	# 没装 = ×1 旧行为。叹号预警那半句照旧（shi_fang_yu_jing）
	var ceng := ZhangBen.dang_qian_bei_dong_ceng(&"dian_gan_shou_qi")
	var zeng := 0.0
	if ceng > 0:
		var neng := ZhangBen.zhao_bei_dong(&"dian_gan_shou_qi")
		if neng != null:
			zeng = clampf(neng.dang_zhi(&"chi_qu_zeng", ceng), 0.0, 300.0)
	chi_qu.scale = Vector2.ONE * (1.0 + zeng / 100.0)
	# 批次 55：商店「拾取磁石」——吸附范围 +10%/级（0~30%，与电感受器层数加成乘算）
	chi_qu.scale *= SHANG_DIAN.shi_qu_ci_shi_bei()


var ben_se := Color.WHITE  # 批次 45：皮肤本色（self_modulate 持有；状态染色走 modulate，互不覆盖）


func ying_yong_pi_fu(se: Color) -> void:
	# 批次 45：应用珍珠商店皮肤主题色——写在 AnimatedSprite2D.self_modulate 上：
	# 全部状态染色（放电蓝/白闪/失控半透明…）都改 modulate 并复原到纯白，
	# self_modulate 与之相乘互不覆盖，皮肤不会被状态演出洗掉；纯白 = 默认原色
	# 批次61 起：这是「缺图回退调色路径」，专属序列条接上时由 _shua_xin_pi_fu_wai_guan 归白
	ben_se = se
	var jing_ling := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if jing_ling != null:
		jing_ling.self_modulate = se


const PI_FU_TIAO_MU_LU := "res://assets/sucai/pi_fu/"  # 批次61：B6 皮肤序列条目录（fu_<皮肤>_<形态>.png）
static var _pi_fu_tiao_huan_cun := {}  # 批次61：已构建的皮肤 SpriteFrames 缓存（键 = 资源路径）


func _pi_fu_xu_lie_tiao(pi_fu_id: StringName, xing_tai_bian_hao: StringName) -> SpriteFrames:
	# 批次61：B6 皮肤序列条选择——当前皮肤有 fu_<皮肤>_<形态>.png 时构建 SpriteFrames：
	# 横排 6 帧 AtlasTexture 切帧 + "you" 10fps 循环，与 data/donghua/*.tres 口径一致
	# （B6 交付条单帧尺寸与现版条逐张一致，已实测对号）；无皮肤 / 缺图 / 无形态编号
	# → null = 回退现版条 + self_modulate 调色路径（游戏不炸）
	if pi_fu_id == &"" or xing_tai_bian_hao == &"":
		return null
	var lu := SHANG_DIAN.pi_fu_xu_lie_tiao_lu(pi_fu_id, xing_tai_bian_hao)
	if lu == "" or not ResourceLoader.exists(lu):
		return null
	if _pi_fu_tiao_huan_cun.has(lu):
		return _pi_fu_tiao_huan_cun[lu]
	var tu := load(lu) as Texture2D
	if tu == null:
		return null
	var zhen_kuan := tu.get_width() / 6
	var zhen_gao := tu.get_height()
	if zhen_kuan <= 0 or zhen_gao <= 0:
		return null
	var kuang := SpriteFrames.new()
	kuang.add_animation(&"you")
	kuang.set_animation_loop(&"you", true)
	kuang.set_animation_speed(&"you", 10.0)
	for i in 6:
		var kuai := AtlasTexture.new()
		kuai.atlas = tu
		kuai.region = Rect2(float(i * zhen_kuan), 0.0, float(zhen_kuan), float(zhen_gao))
		kuang.add_frame(&"you", kuai)
	_pi_fu_tiao_huan_cun[lu] = kuang
	return kuang


func _shua_xin_pi_fu_wai_guan(xing_tai_bian_hao: StringName) -> void:
	# 批次61：皮肤外观统一刷新口（进局 / 换形态都要走）：
	# 专属序列条在 → 换皮肤版贴图、self_modulate 归白（成品配色不再二次调色防偏色）；
	# 缺图 → 保留现版条，回退批次 45 的 self_modulate 主题色调色路径
	var jing_ling := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if jing_ling == null or not is_inside_tree():
		return
	var tiao := _pi_fu_xu_lie_tiao(SHANG_DIAN.pi_fu_dang_qian_id(), xing_tai_bian_hao)
	if tiao != null:
		if jing_ling.sprite_frames != tiao:
			jing_ling.sprite_frames = tiao
		jing_ling.play(&"you")
		ying_yong_pi_fu(Color.WHITE)
	else:
		ying_yong_pi_fu(SHANG_DIAN.pi_fu_dang_qian_se())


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
	_geng_xin_jin_hua_rig(&"")  # 基础形态：收起进化 rig，回到序列帧外观
	_shua_xin_pi_fu_wai_guan(xing_tai.bian_hao)  # 批次61：换形态跟手——皮肤序列条选择随形态重走（缺图回退调色）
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


func _geng_xin_pan_ding_qu() -> void:
	# 判定区跟随进化外观（2026-11-27 玩家反馈“吃/受伤区还是老感觉”）：
	# 此前只按内容占比校正了 rig 渲染缩放，判定区仍全部钉在鱼身中心——
	# 剑鱼嘴在长吻尖、巨鲲躯干巨大，判定却在中腹，咬空/挨打位置全不对。
	# 吃/咬区挪到嘴尖（原画右缘内容带实测），被吃区中心贴躯干质心、半径按躯干厚度；
	# 根 scale 已随体型缩放这些子区域，这里只补“形态差异”。基础形态回零 = 旧行为。
	var rig := get_node_or_null("YuRig") as YuRigYingLing
	if rig == null or not rig.zai_bo():
		zui_qu.position = Vector2.ZERO
		yao_qu.position = Vector2.ZERO
		shang_qu.position = Vector2.ZERO
		_she_shang_ban_jing(_shang_yuan_xing_ban_jing)
		return
	var zui := rig.zui_pian_yi()
	zui_qu.position = zui
	yao_qu.position = zui  # 咬击区跟吃区同一出处：从嘴里咬出来
	shang_qu.position = rig.qu_zhong_pian_yi()
	_she_shang_ban_jing(rig.qu_gan_ban_jing())


func _she_shang_ban_jing(jing: float) -> void:
	# 被吃区半径（shape 已在 _ready 复制为实例私有，改这里不影响别的 Yu）
	var shang_xing := shang_qu.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shang_xing != null and shang_xing.shape is CircleShape2D:
		(shang_xing.shape as CircleShape2D).radius = jing


func _ti_xing_vector() -> Vector2:
	# 体型→缩放向量：曲线 × 形态归一化因子
	# 玩家与 NPC 共用同一条曲线；因子让「可见内容宽」只由体型决定，不吃画布留白的亏
	return Vector2.ONE * ZhangBen.ti_xing_dao_chi_du(tixing) * xing_xiang_bi


func _on_jin_hua_wan_cheng(jin_hua: JinHua) -> void:
	# 进化完成：换进化形态外观 + 数值 ×1.5
	# 演出路径（弹窗选完分支，jin_hua_yan_chu_zhong=true）：三段式逼真演出，
	# 换装推迟到白闪那一帧；直连路径（测试/无弹窗）：立即换装（原行为，零回归）
	if jin_hua == null:
		return
	if ZhangBen.jin_hua_yan_chu_zhong:
		_jin_hua_bi_zhen(jin_hua)
		return
	_ying_yong_jin_hua(jin_hua)
	TeXiaoKu.bo_fan_kui(&"jin_hua", get_parent(), global_position, null,
			1.0, {"shi_zhe": self})  # 进化完成：环身白金爆发，随体型
	jin_ru_wudi(ZhangBen.jin_hua_yan_chu_shi_chang)  # 进化演出免伤
	YinXiang.fang(&"sheng_ji")  # 直连路径无演出，仍用升级琶音兜底
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	var tw := create_tween()
	tw.tween_property(ben, "modulate", Color(1.6, 1.9, 2.0), 0.12)
	tw.tween_property(ben, "modulate", Color.WHITE, 0.28)
	# 精灵缩放脉冲 1 → 1.18 → 1：和根节点（体型）的补间分属两层，不会互相抢 scale
	var mai := create_tween()
	mai.tween_property(ben, "scale", Vector2.ONE * 1.18, 0.35).set_trans(Tween.TRANS_SINE)
	mai.tween_property(ben, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)


const JIN_HUA_HUAN_ZHUANG_SHI_KE := 3.0  # 白闪换装时刻：与 jin_hua_yan_chu.gd 的 HUAN_ZHUANG_SHI_KE 保持一致（2026-11-27 演出放宽到 5 秒，聚能 3 秒）
const JIN_HUA_JU_NENG_ZHE_SE := preload("res://vfx/all_119/shaders/jin_hua_ju_neng.gdshader")  # Gemini T3：鱼身发白 + 金边
var _jin_hua_dai_tui: Tween = null  # 换装补间：重播前先杀旧的，防止两条演出抢同一帧


func _jin_hua_bi_zhen(jin_hua: JinHua) -> void:
	# 三段式进化演出 · 第一段（聚能）：旧形态还挂着，鱼身发白 + 金边渐起（Gemini T3 着色器，2026-11-27），
	# 数字/体型已由账本先一步入账（体型补间正在长大）——外观上的"旧鱼在蓄力"
	jin_ru_wudi(ZhangBen.jin_hua_yan_chu_shi_chang)  # 全程免伤
	YinXiang.fang(&"jin_hua_qi")  # 聚能 riser
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	if ben != null:
		ben.modulate = Color.WHITE  # 防上一次演出的残留亮度
		var cai := ShaderMaterial.new()
		cai.shader = JIN_HUA_JU_NENG_ZHE_SE
		ben.material = cai
		# 先显式写一遍 uniform：ShaderMaterial 只有写过的 shader_parameter 才算「存在的属性」，补间才认
		cai.set_shader_parameter(&"white_out", 0.0)
		cai.set_shader_parameter(&"rim_intensity", 0.0)
		var ju := create_tween()
		ju.tween_interval(0.4)  # 先灰屏涟漪铺开，鱼身再开始发白
		ju.tween_property(cai, "shader_parameter/white_out", 1.0, JIN_HUA_HUAN_ZHUANG_SHI_KE - 0.6) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		ju.parallel().tween_property(cai, "shader_parameter/rim_intensity", 1.0, 1.0) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _jin_hua_dai_tui != null and _jin_hua_dai_tui.is_valid():
		_jin_hua_dai_tui.kill()
	_jin_hua_dai_tui = create_tween()
	_jin_hua_dai_tui.tween_interval(JIN_HUA_HUAN_ZHUANG_SHI_KE)
	_jin_hua_dai_tui.tween_callback(_jin_hua_liang_xiang.bind(jin_hua))


func _jin_hua_liang_xiang(jin_hua: JinHua) -> void:
	# 三段式进化演出 · 第二段（白闪换装亮相）：这一帧才真换外观 + 爆发 + 亮相乐句。
	# 守卫：账本复位过（测试收卷/重开局）就不换——别让旧演出的延迟回调污染新局
	if jin_hua == null or ZhangBen.dang_qian_jin_hua != jin_hua:
		var jiu := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if jiu != null:
			jiu.modulate = Color.WHITE  # 作废时还原聚能段发白，别让旧亮度残留
			jiu.material = null  # 摘掉聚能着色器（2026-11-27）
		return
	_ying_yong_jin_hua(jin_hua)
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	if ben != null:
		ben.material = null  # 换装即摘掉聚能着色器：新形态以原色亮相（2026-11-27）
	# 进化亮相爆发（Gemini T2，2026-11-27）：金色光柱 + 扩散环 + 星屑，宽随体长
	TeXiaoKu.bo_ming(&"jin_hua_bao_fa", get_parent(), global_position, ti_chang() * 2.2)
	TeXiaoKu.bo_fan_kui(&"jin_hua", get_parent(), global_position, null,
			1.0, {"shi_zhe": self})
	YinXiang.fang(&"jin_hua_bao")
	var ben_l := $AnimatedSprite2D as AnimatedSprite2D
	if ben_l != null:
		ben.modulate = Color(2.2, 2.2, 2.4)  # 白闪顶点：换装这一刻最亮
		var luo := create_tween()
		luo.tween_property(ben, "modulate", Color.WHITE, 0.9) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# 第三段（落定）：新形态缩放脉冲 1 → 1.22 → 1，与体型补间分层不抢 scale
		var mai := create_tween()
		mai.tween_property(ben, "scale", Vector2.ONE * 1.22, 0.3) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		mai.tween_property(ben, "scale", Vector2.ONE, 0.6) \
				.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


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
	_geng_xin_jin_hua_rig(jin_hua.bian_hao)  # 30 进化形态：有骨骼 rig 的切 rig，没有的回退序列帧
	# 批次61：进化外观染色管线——rig 播放中 → 当前皮肤十色色板写进 rig BodyMesh 顶点色
	# （按色板取色的梯度染色，替代旧「单色 modulate 镜像」——批次 45 的 self_modulate
	# 只写在序列帧上，rig 不镜像它，调色实际失效）；rig 缺席回退序列帧 →
	# 主题色 self_modulate 调色兜底（批次 45 旧口径保留）
	var rig := get_node_or_null("YuRig") as YuRigYingLing
	if rig != null and rig.zai_bo():
		rig.ying_yong_pi_fu_se_ban(SHANG_DIAN.pi_fu_se_ban(SHANG_DIAN.pi_fu_dang_qian_id()))
		ying_yong_pi_fu(Color.WHITE)  # rig 接管配色：本体归白（本体此刻隐藏，退回基础形态前防串色）
	else:
		ying_yong_pi_fu(SHANG_DIAN.pi_fu_dang_qian_se())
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


func _geng_xin_jin_hua_rig(bian_hao: StringName) -> void:
	# 进化外观切换：rig 可用 → 隐藏序列帧、显示骨骼动画；否则反过来
	# bian_hao 为空串 = 基础形态，直接回退序列帧
	var rig := get_node_or_null("YuRig")
	if rig == null:
		return
	if rig.xian_shi(bian_hao):
		$AnimatedSprite2D.visible = false
	else:
		$AnimatedSprite2D.visible = true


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
	_geng_xin_pan_ding_qu()  # 判定区跟随进化外观：嘴区挪到嘴尖、被吃区套住躯干
	_geng_xin_chi_qu_ban_jing()  # 磁吸圈半径跟着电感受器层数走（升级三选一后当帧生效）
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
	# 星辰隐形（#7，批次 D，2026-11-27）同走半透明：它不置 yin_shen，专属模块每帧写的 0.45
	# 又排在上面「恢复本色」之前被冲掉——结果隐身 4 秒里本体一直不透明，玩家看不出自己在隐身
	elif yin_shen or ZHUAN_SHU.wen(self, &"gan_zhi_bei", {}) <= 0.0:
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
	# 极速突进窗口内松摇杆：沿当前朝向保持突进游速——它是位移技，不能原地站桩空放
	var ji_su_tui := _su_du_sheng_yu > 0.0
	var mu_biao_su_du := yidong_sudu * _su_du_bei_lv * _ti_xing_su_du_bi() \
			if (fang_xiang != Vector2.ZERO or ji_su_tui) else 0.0
	# 站桩：九头电网施放期间 / 石化之瞳前摇——不能游，但朝向照常跟手（提前瞄下一招）。
	# 棘冠反甲不再进这张表（批次 D，#8，2026-11-27）：它是个 4 秒的常驻反伤光环，不是读条技，
	# 原先和电网/前摇并列成站桩，开甲后整整 4 秒动不了，手感上等于自己把自己控住
	if _dian_wang_sheng_yu > 0.0 or _shi_hua_qian_yao > 0.0:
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
	# 批次 36：随机事件速度倍率（顺风洋流标记 +40%；事件结束还原 1.0）
	mu_biao_su_du *= shi_jian_su_du_bei
	# 批次 46：每日挑战「疾速尾流」玩家移速 ×1.3（非挑战局恒 1.0，行为不变）
	mu_biao_su_du *= MeiRiTiaoZhan.wan_jia_su_bei()
	# 批次 37：乌贼墨雾减速（雾中 ×0.7，游出即还原）+ 触手缠握压制（被抓握仅剩 25% 推进）
	mu_biao_su_du *= mo_wu_jian_su_bei
	if chan_wo_sheng_yu > 0.0:
		mu_biao_su_du *= CHAN_WO_JIAN_SU_BEI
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
			# 批次 72：kai_ju_bei = 吞下时刻锁存的开局倍率（结算时刻不再查钟，防 60s 边缘丢 buff）
			ZhangBen.jia_jing_yan(shi_jian_jing_yan(int(dang_qian["fen"]),
					float(dang_qian.get("kai_ju_bei", 0.0))))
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
	# 批次 30：电磁脉冲压制窗口内冷却半速倒数（= 出招冷却时间 ×2），窗口自身全速倒数
	var leng_que_delta := delta
	if dian_mai_chong_ji_sheng_yu > 0.0:
		dian_mai_chong_ji_sheng_yu = maxf(0.0, dian_mai_chong_ji_sheng_yu - delta)
		leng_que_delta = delta * DIAN_MAI_LENG_QUE_JIAN_SU
	# 冷却表逐条倒数（归零保留条目不 erase：容量最多 4 项，len_que_sheng 缺项按 0 算不受影响）
	for bian_hao in zhu_dong_leng_que:
		zhu_dong_leng_que[bian_hao] = maxf(0.0, float(zhu_dong_leng_que[bian_hao]) - leng_que_delta)
	# 批次31：控制类充能——冷却归零时按当前档回满存储次数（升级提高上限；升级/换装另有顶满）
	for bian_hao in zhu_dong_chong_neng:
		if int(zhu_dong_chong_neng[bian_hao]) <= 0 and leng_que_sheng(bian_hao) <= 0.0:
			zhu_dong_chong_neng[bian_hao] = _chong_neng_man(bian_hao)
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
	# 批次 37：乌贼触手缠握剩余——计时玩家自走（到点自动松手），乌贼侧只负责掉血与挣脱判定
	if chan_wo_sheng_yu > 0.0:
		chan_wo_sheng_yu = maxf(0.0, chan_wo_sheng_yu - delta)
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
			# 落点 = 嘴尖（2026-11-28）：进化形态的嘴不在身体中心，拉到中心的鱼卡在身体里进不了嘴圈
			var xin := zui_jian_dian()
			for mu in di_ren_lie():
				if global_position.distance_to(mu.global_position) > _xuan_wo_ban_jing:
					continue
				var cha := xin - mu.global_position
				if cha.length() <= 0.001:
					continue  # 已到嘴尖：不再推，吞不吞由嘴圈自己判
				if mu.has_method("tui_kai"):
					mu.call("tui_kai", cha.normalized(), minf(10.0 * _xuan_wo_la_li, cha.length()))  # 船：no-op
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
	# 连吞狂热：连吞窗口倒数（归零断连清零计数）+ 狂热窗口倒数
	if _lian_tun_ji_shi > 0.0:
		_lian_tun_ji_shi = maxf(0.0, _lian_tun_ji_shi - delta)
		if _lian_tun_ji_shi <= 0.0:
			_lian_tun_shu = 0
	if _lian_tun_sheng_yu > 0.0:
		_lian_tun_sheng_yu = maxf(0.0, _lian_tun_sheng_yu - delta)
	if _yu_jing_sheng_yu > 0.0:
		_yu_jing_sheng_yu = maxf(0.0, _yu_jing_sheng_yu - delta)
		if _yu_jing_sheng_yu <= 0.0 and _yu_jing_biao != null:
			_yu_jing_biao.visible = false
	if _ruo_dian_sheng_yu > 0.0:
		# 弱点洞察：锁定到期 / 目标被吃 / 目标已死，都立刻解除——加伤不留到下一个目标身上
		# 批次 8 群体锁定（2026-12-01）：整组活着才续——全死光才收锁，个别死掉的从组里剔除
		_ruo_dian_sheng_yu = maxf(0.0, _ruo_dian_sheng_yu - delta)
		var huo_lie := []
		for suo in _ruo_dian_mu_biao_lie:
			if is_instance_valid(suo) and suo.get("si_le") != true:
				huo_lie.append(suo)
		_ruo_dian_mu_biao_lie = huo_lie
		if _ruo_dian_sheng_yu <= 0.0 or huo_lie.is_empty():
			_ruo_dian_mu_biao = null
			_ruo_dian_mu_biao_lie = []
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
	# 弱点洞察加伤：只对锁定组生效（批次 8 群体——视野内锁到的每一条都吃加伤；冲撞扫到的漏网鱼不加）
	if _ruo_dian_sheng_yu <= 0.0 or (_ruo_dian_mu_biao == null and _ruo_dian_mu_biao_lie.is_empty()):
		return 1.0
	return _ruo_dian_bei_lv if (mu == _ruo_dian_mu_biao or _ruo_dian_mu_biao_lie.has(mu)) else 1.0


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
			TeXiaoKu.bo_bei_dong(&"lie_shou_zhi_jue", self, mu)  # 猎物锁定：目标身上黄色锁定框（每 0.5 秒刷新重播）


func _qu_xiao_shi_fang() -> void:
	# 取消当前施放（切换主动 / 失控）：只清效果，不动冷却
	# 不碰 _dian_ma_biao_xian：那只是闪蓝表现，清不清都不影响判定
	_su_du_bei_lv = 1.0
	_su_du_sheng_yu = 0.0
	_fang_dian_tun_chuang = 0.0  # 被失控打断：电软整吞窗口一并掐掉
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


# ---- 批次 31（2026-12-04）：五类升级强化 helper（控制充能 / 范围节奏 / 伤害乘算 / 位移冷却 / 辅助增益）----

func _kong_fan_gu_ding_shang(mu) -> void:
	# 控制/范围类固定伤害：体型上限 ×0.2（用户拍板：无视敌人大小，boss/大鱼一样吃满，不折半不缩放）
	# 普通鱼走 shou_zhi_jie_shang 直伤通道；机械船走既有 shou_dao_ji_neng 换算口径
	if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true:
		return
	var shang := ZhangBen.ti_xing_shang_xian() * SHU_ZHI.KONG_FAN_GU_DING_SHANG_HAI_BEI
	if mu.has_method("shou_zhi_jie_shang"):
		mu.call("shou_zhi_jie_shang", shang)
	elif mu.has_method("shou_dao_ji_neng"):
		mu.call("shou_dao_ji_neng", shang, self)


func _qiang_hua_ceng(bian_hao: StringName, bei_dong := false) -> int:
	# 强化级数：主动按当前档、被动按当前层（基础档/层 1 = 0 级强化）；封顶 4 级防数值溢出
	var dang := ZhangBen.dang_qian_bei_dong_ceng(bian_hao) if bei_dong else ZhangBen.dang_qian_zhu_dong_dang(bian_hao)
	return mini(maxi(dang, 1) - 1, SHU_ZHI.SHENG_JI_QIANG_HUA_SHANG_XIAN)


func _shang_hai_qiang_bei(bian_hao: StringName) -> float:
	# 伤害类：每级 ×1.1（乘算）
	# 批次 42（撕裂狂潮接入点）：本函数是伤害类结算统一乘算点（SHANG_HAI_LEI 全部分支都过这）——
	# 伤害套装 2 件技能伤害 +15%、3 件再 ×1.15
	# 批次 46：每日挑战「软甲之躯」伤害 ×0.8（非挑战局恒 1.0，行为不变）
	return pow(SHU_ZHI.SHENG_JI_SHANG_HAI_BEI, float(_qiang_hua_ceng(bian_hao))) \
			* ZhangBen.tao_zhuang_shang_hai_bei() * MeiRiTiaoZhan.shang_hai_bei()


func _wei_yi_cd_bei(bian_hao: StringName) -> float:
	# 位移类：每级冷却 ×0.85
	return pow(SHU_ZHI.SHENG_JI_WEI_YI_CD_BEI, float(_qiang_hua_ceng(bian_hao)))


func _fu_zhu_bei(bian_hao: StringName) -> float:
	# 辅助类：每级增益数值 ×1.15（只乘数值项，不乘时长）
	# 批次 42（深海共生接入点）：本函数是辅助结算统一乘算点——辅助套装 2 件效果 +25%
	return pow(SHU_ZHI.SHENG_JI_FU_ZHU_BEI, float(_qiang_hua_ceng(bian_hao))) \
			* ZhangBen.tao_zhuang_fu_zhu_bei()


func _fan_wei_pin_lv_bei(bian_hao: StringName, bei_dong := false) -> float:
	# 范围类：每级触发间隔 ×0.8
	return pow(SHU_ZHI.FAN_WEI_PIN_LV_BEI, float(_qiang_hua_ceng(bian_hao, bei_dong)))


func _chong_neng_man(bian_hao: StringName) -> int:
	# 控制类充能上限 = 当前档：基础 1 发（旧行为），每升 1 档 +1 发（可连放 N+1 次才进冷却）
	return maxi(1, ZhangBen.dang_qian_zhu_dong_dang(bian_hao))


func chong_neng_sheng(bian_hao: StringName) -> int:
	# 剩余充能读数（技能按钮/测试用）：无记录按当前档懒初始化
	if not zhu_dong_chong_neng.has(bian_hao):
		zhu_dong_chong_neng[bian_hao] = _chong_neng_man(bian_hao)
	return int(zhu_dong_chong_neng[bian_hao])


func _on_neng_li_zhuang_bei(neng_li: NengLi, _ceng: int) -> void:
	# 批次31：升级/换装瞬间按新档顶满控制类充能（升级立刻能多连放几发）
	if neng_li != null and neng_li.shi_zhu_dong() and SHU_ZHI.KONG_ZHI_LEI.has(neng_li.bian_hao):
		zhu_dong_chong_neng[neng_li.bian_hao] = _chong_neng_man(neng_li.bian_hao)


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
	# 脱手选位（批次 E1，2026-11-27）：瞄准中再按同一个技能键 = 取消（不放、不进冷却）；瞄准中别的技能按不动
	if miao_zhun_neng != null:
		if neng.bian_hao == miao_zhun_neng.bian_hao:
			_jie_chu_miao_zhun()
		return false
	# 挂标技能按下先进入瞄准态：世界真时停，等松手才真正放（此刻不进冷却）。
	# 没有表现层接手（不在对局里：纯逻辑自测/观察脚本）就不进瞄准，照旧直放；带着落点回来的那一发也不再进
	if neng.ke_xuan_wei and _miao_zhun_luo_dian.x == INF and miao_zhun_gai_bian.get_connections().size() > 0:
		_jin_ru_miao_zhun(neng)
		return true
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
			if not _shi_fang_tai_sui_ge_rou(neng, dang):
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
			_shi_fang_ju_du(neng, dang)  # 批次 3：空放也出手（朝朝向刺毒牙），不再无反馈白按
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
	# 批次31：控制类充能存储——有余能时消耗一发连放、不进冷却；最后一发才进冷却并把充能清零
	# （冷却归零后由 _geng_xin_zhu_dong 按当前档回满；升级/换装瞬间另有顶满）
	if SHU_ZHI.KONG_ZHI_LEI.has(neng.bian_hao):
		var sheng_yu := chong_neng_sheng(neng.bian_hao)
		if sheng_yu > 1:
			zhu_dong_chong_neng[neng.bian_hao] = sheng_yu - 1
			zhu_dong_yi_shi_fang.emit(neng)  # 表现层钩子：技能释放镜头（大特效要看得全）
			return true
		zhu_dong_chong_neng[neng.bian_hao] = 0
	var leng_que := neng.dang_zhi(&"leng_que", dang) \
			* ZHUAN_SHU.wen(self, &"leng_que_bei", {"neng": neng})  # 顺风翼等：冲刺类冷却缩短
	# 批次31：位移类升级——冷却每级 ×0.85，下限 = 基础冷却 ×0.4（防无限连按）
	if SHU_ZHI.WEI_YI_LEI.has(neng.bian_hao):
		leng_que = maxf(neng.dang_zhi(&"leng_que", 1) * SHU_ZHI.WEI_YI_CD_XIA_XIAN_BEI,
				leng_que * _wei_yi_cd_bei(neng.bian_hao))
	zhu_dong_leng_que[neng.bian_hao] = leng_que
	zhu_dong_yi_shi_fang.emit(neng)  # 表现层钩子：技能释放镜头（大特效要看得全）
	return true


const MIAO_ZHUN_ZHI_XIAN: Array[StringName] = [&"kong_jian_lie_feng", &"deng_li_zi_qi_she", &"chao_ya_shui_dao"]  # 脱手直线技：落点 = 直线中点（批次 4 加超压水刀）
const MIAO_ZHUN_SHAN: Array[StringName] = [&"qian_yan_qi_she", &"shi_hua_zhi_tong"]  # 脱手扇形技（批次 4）：指示器画玩家为圆心、指向落点的扇形
const MIAO_ZHUN_QI_SHI_BEI := 0.5  # 刚进瞄准时落点摆在「朝向前方 × 射程」的多少倍处


func zai_miao_zhun() -> bool:
	return miao_zhun_neng != null


func miao_zhun_she_cheng(neng: NengLi, dang: int) -> float:
	# 脱手落点离鱼身的最远距离（世界像素）：和各技能自己的释放函数同一口径，指示器夹取/镜头取景都读它。
	# 空间裂缝没有「体长下限」那一步（释放函数直接用表值 × 身位），单独对齐；其余走通用口径
	# 批次 3（2026-11-30）：两条直线技的射程同乘 JI_NENG_FAN_WEI_BEI（与各自释放函数同步改）
	if neng.bian_hao == &"kong_jian_lie_feng":
		# 空间裂缝没有「体长下限」那一步（释放函数直接用表值 × 身位），单独对齐；上限与 _shi_fang_kong_jian 同款
		return minf(_zhuan_shu_zhi(neng, &"ban_jing", dang) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(),
				ti_chang() * WEI_YI_SHANG_BEI)
	if neng.bian_hao == &"deng_li_zi_qi_she":
		return fan_wei_xiu_zheng(neng.dang_zhi(&"ban_jing", dang) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(), 1.5)
	if neng.bian_hao == &"you_ling_qi_she":
		# 批次 4：幽灵齐射拖动版——落点散布圈的落点投射距离，专用键 she_cheng（射程）；位移类上限 ×3
		return minf(maxf(1.0, _zhuan_shu_zhi(neng, &"she_cheng", dang)) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(),
				ti_chang() * WEI_YI_SHANG_BEI)
	return ji_neng_ban_jing(neng, dang)  # 以后挂标的范围技：射程 = 技能判定半径


func miao_zhun_ban_jing(neng: NengLi, dang: int) -> float:
	# 指示器圈半径（= 技能判定参数）：直线技的圈套住整条直线，半径 = 射程一半；范围技 = 判定半径
	if MIAO_ZHUN_ZHI_XIAN.has(neng.bian_hao):
		return miao_zhun_she_cheng(neng, dang) * 0.5
	if neng.bian_hao == &"you_ling_qi_she":
		# 批次 4：落点圈 = 弹着散布半径（键 luo_ban），不是单发爆圈 ban_jing；范围圈上限 ×1.5（与 _shi_fang_you_ling 同口径）
		return minf(maxf(0.5, _zhuan_shu_zhi(neng, &"luo_ban", dang)) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(),
				ti_chang() * FAN_WEI_SHANG_BEI)
	return ji_neng_ban_jing(neng, dang)


func miao_zhun_ban_jiao(neng: NengLi, dang: int) -> float:
	# 扇形技指示器半角（度）：千眼齐射读表键 ban_jiao；石化之瞳 = 基础 30° + 档位加宽
	if neng.bian_hao == &"qian_yan_qi_she":
		return maxf(10.0, _zhuan_shu_zhi(neng, &"ban_jiao", dang))
	if neng.bian_hao == &"shi_hua_zhi_tong":
		return SHU_ZHI.SHI_HUA_BAN_JIAO + maxf(0.0, _zhuan_shu_zhi(neng, &"ban_jiao_kuo", dang))
	return 35.0


func miao_zhun_zhi_xian_kuan(neng: NengLi) -> float:
	# 直线技刃宽（世界像素）：指示器画刃身用。空间裂缝 = KONG_JIAN_KUAN 身位；等离子齐射 = 1 身位（2 × 半宽）
	return (SHU_ZHI.KONG_JIAN_KUAN if neng.bian_hao == &"kong_jian_lie_feng" else 1.0) * _shen_wei()


func _miao_zhun_fang(mo_ren: Vector2) -> Vector2:
	# 脱手释放的方向 = 鱼 → 落点；落点贴着鱼身（分不清方向）就沿用默认朝向
	if _miao_zhun_luo_dian.x == INF:
		return mo_ren
	var cha := _miao_zhun_luo_dian - global_position
	return cha.normalized() if cha.length() > 1.0 else mo_ren


func _miao_zhun_qi_dian(fang: Vector2, chang: float) -> Vector2:
	# 直线技起点：普通释放从嘴尖起（批次 6：用户反馈水刀「隔空释放」——鱼身中心对长吻形态看着悬空）；
	# 脱手释放从落点往回半个射程起——整条直线以落点为中心
	if _miao_zhun_luo_dian.x == INF:
		return zui_jian_dian()
	return _miao_zhun_luo_dian - fang * chang * 0.5


func _jin_ru_miao_zhun(neng: NengLi) -> void:
	# 进瞄准态：记下技能，落点先摆在朝向前方半个射程处；摇杆归零、鱼停住——瞄准期间摇杆只归指示器管
	miao_zhun_neng = neng
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	miao_zhun_wei = global_position + Vector2.RIGHT.rotated(dang_qian_jiao) * (miao_zhun_she_cheng(neng, dang) * MIAO_ZHUN_QI_SHI_BEI)
	fang_xiang = Vector2.ZERO
	dang_qian_su_du = 0.0
	miao_zhun_gai_bian.emit(neng, true)


func _jie_chu_miao_zhun() -> void:
	# 取消瞄准（瞄准中再按一次技能键）：只退瞄准态——不放、不进冷却
	if miao_zhun_neng == null:
		return
	var neng := miao_zhun_neng
	miao_zhun_neng = null
	miao_zhun_gai_bian.emit(neng, false)


func _shi_fang_miao_zhun() -> bool:
	# 松手释放（指示器在「推过再松」那一帧调）：先退瞄准态（表现层同步解冻、撤灰屏），再带着落点走唯一释放入口。
	# 落点只在这一次调用里有效：空放、被门禁挡下也一样清掉，绝不漏给下一发
	if miao_zhun_neng == null:
		return false
	var neng := miao_zhun_neng
	var wei := miao_zhun_wei
	_jie_chu_miao_zhun()
	_miao_zhun_luo_dian = wei
	var fang_chu := shi_fang_zhu_dong(neng)
	_miao_zhun_luo_dian = Vector2.INF
	return fang_chu


var _xu_ying_zhen_chang: Node2D = null  # 大招「替身镇场」里站定的替身（挂在玩家身上跟着走；Main 按慢放进度让它退场）

# 替身镇场的替身材质：整张贴图平涂半透明像色块贴纸，替身要有「发光人形」的轮廓——去色 + 贴图内侧一圈冷光描边
const XU_YING_ZHEN_CHANG_ZHUO_SE := "
shader_type canvas_item;
render_mode unshaded;
uniform vec4 miao_bian_se : source_color = vec4(0.55, 0.95, 1.0, 1.0);
uniform float hui_du : hint_range(0.0, 1.0) = 0.85;
uniform float miao_bian_qiang : hint_range(0.0, 1.0) = 0.85;
void fragment() {
	vec4 se = texture(TEXTURE, UV);
	float liang = dot(se.rgb, vec3(0.299, 0.587, 0.114));
	vec2 jiao = TEXTURE_PIXEL_SIZE;
	float bian = (1.0 - texture(TEXTURE, UV + vec2(-jiao.x, 0.0)).a)
			+ (1.0 - texture(TEXTURE, UV + vec2(jiao.x, 0.0)).a)
			+ (1.0 - texture(TEXTURE, UV + vec2(0.0, -jiao.y)).a)
			+ (1.0 - texture(TEXTURE, UV + vec2(0.0, jiao.y)).a);
	vec3 shen_se = mix(se.rgb, vec3(liang), hui_du) * vec3(0.78, 0.96, 1.0);
	COLOR = vec4(mix(shen_se, miao_bian_se.rgb, clamp(bian, 0.0, 1.0) * miao_bian_qiang), se.a);
}
"


func _zhao_huan_xu_ying(neng: NengLi) -> void:
	# 技能替身虚影（缺口 20）：放主动技的瞬间，身后浮现「这招来自哪条鱼」的半透明影子
	# 纯表现层：不建碰撞、不进组、不参与任何判定；通用池没有来源鱼 → 用玩家自己的形态图当替身
	# 2026-11-28「替身镇场」改版：大招演出升级后，原来那套「涨大再淡出」全发生在镜头拉远途中，
	# 镜头落定影子已经没了，比大招还抢戏。现在分两套：
	#   · 专属技（非脱手）＝替身镇场：出手那一帧硬切登场、不放大，站到时间流速恢复时跟着灰屏同步退场；
	#   · 其他主动技＝快闪：硬切登场，镇 XU_YING_SHAN_XIAN 秒就散，不涨大。
	var tu := _xu_ying_tie_tu(neng)
	if tu == null or not is_inside_tree():
		return
	if neng.shi_zhuan_shu() and not neng.ke_xuan_wei:
		_kai_xu_ying_zhen_chang(tu)
	else:
		_yan_xu_ying_kuai_shan(tu)


func _zao_xu_ying(tu: Texture2D) -> Node2D:
	# 影子节点：挂在哪由调用方定；固定名 XuYing（测试按名找，重名时 Godot 自动加后缀），下面只挂一张贴图 Ying
	var gen := Node2D.new()
	gen.name = "XuYing"
	var ying := Sprite2D.new()
	ying.name = "Ying"
	ying.texture = tu
	ying.flip_h = cos(dang_qian_jiao) < 0.0  # 影子跟本体同向（贴图默认朝右）
	gen.add_child(ying)
	return gen


func _yan_xu_ying_kuai_shan(tu: Texture2D) -> void:
	if get_parent() == null:
		return
	var gen := _zao_xu_ying(tu)
	var ying := gen.get_node("Ying") as Sprite2D
	ying.modulate = Color(0.6, 0.9, 1.0, 0.0)
	# 挂在玩家父节点上而不是玩家身上：不继承本体的体型缩放，沉没/死亡时影子也能自己淡完
	get_parent().add_child(gen)
	# 位置在身后（当前朝向的反方向）：距离按本体大小走，大鱼影子也贴得住
	gen.global_position = global_position - Vector2.RIGHT.rotated(dang_qian_jiao) * 70.0 * scale.x
	gen.scale = scale * XU_YING_DA_XIAO
	gen.z_index = z_index - 1  # 压在本体后面
	var tw := gen.create_tween()
	tw.tween_property(ying, "modulate:a", XU_YING_TOU_MING, 0.04)  # 硬切登场：一瞬间亮到峰值
	tw.tween_interval(XU_YING_SHAN_XIAN)  # 镇住：不放大，站着
	tw.tween_property(ying, "modulate:a", 0.0, 0.08)
	tw.finished.connect(gen.queue_free)  # 演完自清：不留给下一局，也不堆节点


func _kai_xu_ying_zhen_chang(tu: Texture2D) -> void:
	# 替身镇场登场：出手那一帧出现，体型随本体 ×1.1（不再硬拉 2 倍多），之后一动不动等 Main 推进度
	san_xu_ying_zhen_chang()
	var gen := _zao_xu_ying(tu)
	var ying := gen.get_node("Ying") as Sprite2D
	var cai := ShaderMaterial.new()
	var zhuo_se := Shader.new()
	zhuo_se.code = XU_YING_ZHEN_CHANG_ZHUO_SE
	cai.shader = zhuo_se
	ying.material = cai
	# 挂在玩家身上：解冻后本体慢速游动时替身跟着走，不掉队
	add_child(gen)
	gen.position = -Vector2.RIGHT.rotated(dang_qian_jiao) * 70.0  # 本地坐标：身后一个身位（随本体体型等比）
	gen.scale = Vector2.ONE * XU_YING_ZHEN_CHANG_BEI
	gen.z_index = z_index - 1  # 压在本体后面
	gen.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_xu_ying_zhen_chang = gen
	var tw := gen.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # 出手就全场定格：补间暂停中照跑，替身才能在定格那一帧登场
	tw.tween_property(gen, "modulate:a", XU_YING_TOU_MING, 0.06)


func xu_ying_an_jin_du_tui(jin_du: float) -> void:
	# 大招慢放进度推给替身（Main 每帧调）：和时停灰用同一个进度退场；进度走满就散
	if not is_instance_valid(_xu_ying_zhen_chang):
		return
	if jin_du >= 1.0:
		san_xu_ying_zhen_chang()
		return
	_xu_ying_zhen_chang.modulate = Color(1.0, 1.0, 1.0, XU_YING_TOU_MING * (1.0 - jin_du))


func san_xu_ying_zhen_chang() -> void:
	# 当场散掉（慢放被打断 / 又放大招时由 Main 调）：不把替身漏给后面的画面
	if is_instance_valid(_xu_ying_zhen_chang):
		_xu_ying_zhen_chang.queue_free()
	_xu_ying_zhen_chang = null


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
			if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true:
				continue
			if float(mu.get("you_jun_sheng_yu") or 0.0) > 0.0:
				continue  # 批次34：友军不进玩家敌人列表（技能扫描/极速贴身吞都以此为源）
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
	# 批次 6：两条通道各补「体型上限×SHANG_HAI_TI_XING_JIA」的级数伤害（与 _zhuan_shu_shang_npc 同款）。
	if mu == null or not is_instance_valid(mu) or mu.get("si_le") == true or bai_fen <= 0.0:
		return
	# 批次25：技能伤害基数绑定体型上限（用户拍板：不看当前体型）——
	# 级数伤害按「等级对应上限体型」结算，被打残不再削弱技能输出
	var jia: float = ZhangBen.ti_xing_shang_xian() * SHANG_HAI_TI_XING_JIA
	if not mu is YuNpc and mu.has_method("shou_dao_ji_neng_bai_fen"):
		mu.call("shou_dao_ji_neng_bai_fen", bai_fen, self)
		if jia > 0.0 and mu.has_method("shou_dao_ji_neng"):
			mu.call("shou_dao_ji_neng", jia, self)  # 船 HP 通道：级数伤害走等级→HP 换算
		return
	if not mu.has_method("shou_zhi_jie_shang"):
		return
	var bi := 0.5 if mu.get("shi_boss") == true else 1.0
	var ti = mu.get("tixing")
	mu.call("shou_zhi_jie_shang", (float(ti) if ti != null else 0.0) * bai_fen / 100.0 * bi
			+ jia * bi)


func _shi_fang_fang_dian(neng: NengLi, dang: int) -> void:
	# 放电麻痹：以玩家为圆心，半径内所有敌人叠电麻条；主值 100 = 一次满条 → 失控 2 秒
	# 只打别人，不电自己——玩家的电鳗能力是猎人技能
	# 鸣雷鳞：范围 +30%、电麻 +25%（两条都只在这张被动持有生效）
	var ban := ji_neng_ban_jing(neng, dang, 0.5) * _dian_xi_fan_bei()
	var liang := neng.shu_zhi * _dian_xi_ji_bei()
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) > ban:
			continue
		if mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", liang, true)  # 批次 42：玩家施加的控制，时长吃「冰渊之握」加成
		_kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——体型上限×0.2，无视敌人大小
	# 帮吃（2026-11-28）：电晕的鱼浑身发软——和失控同一时长的窗口里，进嘴圈直接整吞（不看体型门槛）
	_fang_dian_tun_chuang = ZhangBen.YUN_XUAN_SHI_CHANG
	_dian_ma_biao_xian = 0.15  # 闪蓝 0.15 秒（表现层，_process 里读）
	# v2：电圈直径 = 实际判定直径（ban 已含体型缩放与鸣雷鳞加成）；批次 11：旧像素电圈回退退役
	TeXiaoKu.bo_ming(&"jn_fang_dian_ma_bi", get_parent(), global_position, ban * 2.0)  # 批次27：本体层换序列帧贴图
	# 鸣雷鳞（被动）：电系施放时鳞间电场亮一圈——范围/积累加成的可见凭证（TASK-032）
	if _dian_xi_fan_bei() > 1.0:
		TeXiaoKu.bo_bei_dong(&"ming_lei_lin", self)


func _shi_fang_ji_su(neng: NengLi) -> void:
	# 极速突进：0.8 秒内目标速度 ×2；转向仍按体型，不锁方向
	_su_du_bei_lv = maxf(1.0, neng.shu_zhi)
	_su_du_sheng_yu = maxf(0.01, neng.chi_xu)
	if fang_xiang != Vector2.ZERO:
		dang_qian_su_du = maxf(dang_qian_su_du, yidong_sudu * _su_du_bei_lv)
	# 极速突进：青白冲刺条沿朝向甩出，长度跟当前体长（jiao 全向：#22 同族，不再只有左右镜像）
	var fang := fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	TeXiaoKu.bo_ming(&"jn_ji_su_tu_jin", get_parent(),
			global_position + fang.normalized() * ti_chang() * 0.6,
			ti_chang() * 1.5, {"jiao": fang.angle()})


func zui_jian_dian() -> Vector2:
	# 嘴尖世界坐标（批次 B2，2026-11-27）：弹道/喷射/突刺类技能的统一起点。
	# 进化形态的嘴在长吻尖，从鱼身中心出招会「隔空发射」；基础形态没有 rig 数据 = 旧行为（中心）。
	var rig := get_node_or_null("YuRig") as YuRigYingLing
	if rig == null or not rig.zai_bo():
		return global_position
	return to_global(rig.zui_pian_yi())


func _shi_fang_chong_zhuang(neng: NengLi) -> void:
	# 蛮力冲撞 / 长矛穿刺：锁死施放瞬间的方向，直线冲刺；每目标只撞一次，不整吞
	var fang := fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)  # 没按摇杆：沿当前朝向冲
	_chong_zhuang_fang = fang.normalized()
	_chong_zhuang_su_du = maxf(1.0, neng.fu_shu_zhi)
	_chong_zhuang_shang_hai = maxf(0.0, neng.shu_zhi)
	if SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		_chong_zhuang_shang_hai *= _shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算）
	_chong_zhuang_sheng_yu = maxf(0.01, neng.chi_xu)
	_chong_zhuang_ming_zhong.clear()
	dang_qian_jiao = _chong_zhuang_fang.angle()
	if absf(_chong_zhuang_fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = _chong_zhuang_fang.x < 0.0
	# 起点走嘴尖 + jiao 全向（#19 长矛突刺 / #22 鱼雷冲刺，2026-11-27）：
	# 位移本体本来就沿冲刺方向，只有特效还钉在水平——现在特效跟位移同向。
	var qi := zui_jian_dian()
	var jiao := _chong_zhuang_fang.angle()
	if neng.bian_hao == &"yu_lei_chong_ci":
		# 鱼雷冲刺起手：喷焰鱼雷沿冲刺方向轰出（宽度随体长拉长）；长矛穿刺 / 蛮力冲撞不播这套特效
		# 批次 11：旧像素鱼雷回退退役
		TeXiaoKu.bo_ming(&"jn_yu_lei_chong_ci", get_parent(), qi,
				ti_chang() * 1.8, {"jiao": jiao})
	elif neng.bian_hao == &"chang_mao_chuan_ci":
		# 长矛穿刺：钢白矛影沿冲刺方向甩出，长度随体长
		TeXiaoKu.bo_ming(&"jn_chang_mao_chuan_ci", get_parent(), qi,
				ti_chang() * 1.8, {"jiao": jiao})


func _shi_fang_ruo_dian(neng: NengLi, dang: int) -> bool:
	# 弱点洞察：锁定视野半径内「全部」敌人（含首领/机械船），逐个亮出等级；持续期对整组加伤
	# 批次 8 群体（2026-12-01）：原来只锁体型最大 1 个——现在视野内全部锁定
	# 返回 false = 视野里没有敌人：调用方不扣冷却（空放不罚）
	var ban := ji_neng_ban_jing(neng, dang, 0.5)
	var lie := []
	var zui_da: Node2D = null
	var zui_da_ti := -1.0
	for lie_mu in di_ren_lie():
		if global_position.distance_to(lie_mu.global_position) > ban:
			continue
		lie.append(lie_mu)
		var ti = lie_mu.get("tixing")
		var mu_ti := float(ti) if ti != null else 0.0
		if mu_ti > zui_da_ti:
			zui_da_ti = mu_ti
			zui_da = lie_mu
	if lie.is_empty():
		return false
	_ruo_dian_mu_biao_lie = lie
	_ruo_dian_mu_biao = zui_da  # 主目标仍取体型最大（口径不变：显示/老断言都认它）
	_ruo_dian_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	_ruo_dian_bei_lv = maxf(1.0, neng.dang_zhi(&"shu_zhi", dang) * _fu_zhu_bei(neng.bian_hao))  # 批次31：辅助类升级——增益数值每级 ×1.15
	for mu in lie:
		if mu.has_method("xian_shi_deng_ji"):
			mu.call("xian_shi_deng_ji", _ruo_dian_sheng_yu)  # 头顶亮 Lv.N：看穿目标的分量
		# v2 弱点洞察：青绿扫描框套在锁定目标头顶，尺寸随目标体型
		TeXiaoKu.bo_ming(&"jn_ruo_dian_dong_cha", get_parent(),
				mu.global_position + Vector2(0.0, -TeXiaoKu.ti_gao(mu) * 0.9),
				TeXiaoKu.ti_kuan(mu) * 0.9, {"gen_sui": mu, "xun_huan": true, "chi_xu": _ruo_dian_sheng_yu})  # 标记循环到洞察窗口结束（2026-11-27）
	return true


func _shi_fang_qian_fu(neng: NengLi) -> void:
	# 潜伏突袭：2 秒隐身 + 下一口 ×2；破隐时机 = 咬中 / 受伤 / 到期
	yin_shen = true
	_yin_shen_sheng_yu = maxf(0.01, neng.chi_xu)
	_qian_fu_zhun_bei = true
	$AnimatedSprite2D.modulate.a = 0.45
	# v2 潜伏突袭：暗青解构粒子在玩家身上收束，尺寸随体长
	TeXiaoKu.bo_ming(&"jn_qian_fu_tu_xi", get_parent(), global_position, ti_chang() * 1.2)  # 批次27：本体层换序列帧贴图


func _shi_fang_ni_liu(neng: NengLi, dang: int) -> void:
	# 逆流闪避：短无敌窗（档 2 起加长）；档 3（shu_zhi 覆写 ≥ 1）把身边的鱼推开一段
	_ni_liu_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 无敌窗开启瞬间的闪身特效；v2 青白相位残影；批次 11：旧像素残影回退退役
	TeXiaoKu.bo_ming(&"jn_ni_liu_shan_bi", get_parent(), global_position,
			ti_chang() * 1.2, {"fan": fang_xiang.x < 0.0})  # 批次27：本体层换序列帧贴图
	if neng.dang_zhi(&"shu_zhi", dang) >= 1.0:
		var ban := _fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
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
	_xuan_wo_ban_jing = _fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
	# 阶梯质变（2026-11-29）：拉力/时长改吃档（原直读基础字段，升档无感）
	_xuan_wo_la_li = maxf(0.1, neng.dang_zhi(&"shu_zhi", dang))
	_xuan_wo_ji_shi = 0.0  # 第一拍立刻拉
	_xuan_wo_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 批次31：控制类固定伤害——开涡瞬间全圈结算一次（体型上限×0.2，无视敌人大小）
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= _xuan_wo_ban_jing:
			_kong_fan_gu_ding_shang(mu)
	# 专属涡纹：以玩家为涡心；v2 直径 = 判定直径，涡纹循环到技能结束；批次 11：旧像素涡纹回退退役
	TeXiaoKu.bo_ming_yuan_su(&"jn_xuan_wo", get_parent(), global_position,
			_xuan_wo_ban_jing * 2.0, {"chi_xu": _xuan_wo_sheng_yu})


func _shi_fang_kuang_bao(neng: NengLi, dang: int) -> void:
	# 狂暴撕咬：窗口期内自动咬击全部按倍率结算（档 2 起窗口加长）
	_kuang_bao_bei_lv = maxf(1.0, neng.shu_zhi * _fu_zhu_bei(neng.bian_hao))  # 批次31：辅助类升级——增益数值每级 ×1.15
	_kuang_bao_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# v2：猩红怒气罩身 + 前方爪影，尺寸随体长；批次 11：旧像素狂特效回退退役
	var fang := _chao_xiang_fang()
	TeXiaoKu.bo_ming(&"jn_kuang_bao_si_yao", get_parent(), global_position, ti_chang() * 1.3,
			{"gen_sui": self, "xun_huan": true, "chi_xu": _kuang_bao_sheng_yu})  # 怒气罩身循环到窗口结束（2026-11-27）
	TeXiaoKu.bo_ming_yuan_su(&"jn_kuang_bao_zhua", get_parent(),
			global_position + fang * ti_chang() * 0.8,
			ti_chang() * 0.9, {"fan": fang.x < 0.0})


func _shi_fang_ying_ke(neng: NengLi, dang: int) -> void:
	# 硬壳护体：缩进壳里，窗口内受到的伤害按比例削减；咬我的人被撞退
	# 数值口径：shu_zhi 是减伤比例（0.6 = 减 60%），不是倍率
	_ying_ke_jian_shang = clampf(neng.dang_zhi(&"shu_zhi", dang) * _fu_zhu_bei(neng.bian_hao), 0.0, 0.9)  # 批次31：辅助类升级——减伤比例每级 ×1.15（仍封顶 0.9）
	_ying_ke_ban_jing = _fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
	_ying_ke_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	var bi := clampf(_ying_ke_ban_jing / 90.0, 0.9, 2.0)
	# v2 硬壳护体：灰白护盾成形，直径 = 实际判定圈，持续到技能窗口结束；
	# 新库这条是循环特效，必须传 chi_xu，否则护盾会永久挂在身上；批次 11：旧像素壳回退退役
	TeXiaoKu.bo_ming(&"jn_ying_ke_hu_ti", get_parent(), global_position,
			_ying_ke_ban_jing * 2.0,
			{"gen_sui": self, "chi_xu": _ying_ke_sheng_yu})  # 批次27：本体层换序列帧贴图


func _shi_fang_you_er(neng: NengLi, dang: int) -> void:
	# 诱饵气泡：朝面前吐一颗会漂的泡；NPC 会优先去咬它，替玩家拉走仇恨
	var fang := fang_xiang
	if fang == Vector2.ZERO:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	var qi := YouErQiPao.new()
	qi.chi_xu = maxf(0.1, neng.dang_zhi(&"chi_xu", dang))
	qi.ban_jing = _fu_zhu_gu_ding_ban_jing(neng)  # 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）
	qi.zha_yun = neng.dang_zhi(&"zha_yun", dang) > 0.0  # 满档：咬破会被炸晕
	qi.position = global_position + fang.normalized() * 110.0
	# 吐泡起手：v2 金色气泡先亮一下再漂走，尺寸随玩家体长；批次 11：旧像素泡回退退役
	TeXiaoKu.bo_ming(&"jn_you_er_qi_pao", get_parent(), qi.position,
			maxf(70.0, ti_chang() * 0.9), {"chi_xu": qi.chi_xu})
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(qi)
	else:
		get_parent().add_child(qi)


func _shi_fang_xue_xing(neng: NengLi, dang: int) -> void:
	# 血腥狂热：窗口内吃鱼回体型加倍；满档额外给咬伤加成
	_xue_xing_hui_bei = maxf(0.0, neng.dang_zhi(&"shu_zhi", dang) * _fu_zhu_bei(neng.bian_hao))  # 批次31：辅助类升级——增益数值每级 ×1.15（时长不乘）
	_xue_xing_yao_shang = maxf(0.0, neng.dang_zhi(&"yao_shang", dang) * _fu_zhu_bei(neng.bian_hao))
	_xue_xing_sheng_yu = maxf(0.01, neng.dang_zhi(&"chi_xu", dang))
	# 血雾卷起：狂热开始；v2 红雾开花随体长；批次 11：旧像素血雾回退退役
	TeXiaoKu.bo_ming(&"jn_xue_xing_kuang_re", get_parent(), global_position, ti_chang() * 1.3,
			{"gen_sui": self, "xun_huan": true, "chi_xu": _xue_xing_sheng_yu})  # 血雾循环到窗口结束（2026-11-27）


func _xue_xing_hui(liang: float) -> float:
	# 血腥狂热的回体型加成：只放大“进食回复”，不碰升级回满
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


const FAN_WEI_SHANG_BEI := 1.5  # 范围圈上限（体长倍数）：爆炸圈/领域圈/散布圈半径封顶
const WEI_YI_SHANG_BEI := 3.0   # 位移/射程上限（体长倍数）：冲刺/直线类放宽到 ×3 保留冲感
const ZHUAN_SHU_SHANG_BEI := 4.0  # 专属大招上限（体长倍数）：鲸鲨三形态专属技放宽到 ×4（用户 2026-12-02 定）
const FU_ZHU_FAN_WEI_FENG_DING := 300.0  # 批次20：辅助技固定范围封顶（3 身位满档基准，基准身位 100px）
const SHANG_HAI_TI_XING_JIA := 0.5  # 批次 6：所有有伤害的技能统一加「体型上限×此倍数」级数伤害（批次25：基数改为等级对应上限体型，不看当前体型）


func fan_wei_xiu_zheng(shijie_ban_jing: float, zui_xiao_bei := 0.5, shang_bei := -1.0) -> float:
	# 视觉下限：范围圆/自身圆至少 0.5 体长，突进/直线至少 1.5 体长
	# 批次 5（2026-11-30）上限：范围圈最大 1.5 体长、位移/射程类（zui_xiao_bei>=1）最大 3 体长——
	# 技能再大也不能远超玩家身长（用户反馈：一些技能太大了）；所有释放函数与 ji_neng_ban_jing 都走这里，一处封顶全局生效
	# 批次 15 遗留修复（2026-12-02）：专属大招传 shang_bei（鲸鲨三形态 ×4）豁免通用封顶——
	# boss 级技能吸 6/8 身位是核心爽点，被 1.5 体长误伤后技能报废（孤儿测试实锤）
	var shang_xian := ti_chang() * (WEI_YI_SHANG_BEI if zui_xiao_bei >= 1.0 else FAN_WEI_SHANG_BEI)
	if shang_bei > 0.0:
		shang_xian = ti_chang() * shang_bei
	return clampf(shijie_ban_jing, ti_chang() * maxf(zui_xiao_bei, 0.0), shang_xian)


func ji_neng_ban_jing(neng: NengLi, dang: int, zui_xiao_bei := 0.5) -> float:
	# 技能半径唯一换算入口：ban_jing_shen_wei=true 按「身位」→世界像素；
	# false 按固定像素基准随体型缩放；统一乘批次 3 的范围乘数后，再过 fan_wei_xiu_zheng 的体长下限
	var ban := neng.dang_zhi(&"ban_jing", maxi(dang, 1))
	if ban <= 0.0:
		ban = neng.ban_jing
	var shijie := ban
	if neng.ban_jing_shen_wei:
		shijie = ban * _shen_wei()
	else:
		shijie = ban * maxf(1.0, scale.x)
	return fan_wei_xiu_zheng(shijie * SHU_ZHI.JI_NENG_FAN_WEI_BEI, zui_xiao_bei)


func _fu_zhu_gu_ding_ban_jing(neng: NengLi) -> float:
	# 批次20：辅助技范围固定为最大值，不随体型/档位成长（用户拍板）——
	# 直接取满档（zui_da_dang）档表半径 × 范围乘数定格；玩家等级/体型无上限（半径纯线性×体型
	# 没有天然的「最大体型」），统一封顶 3 身位（300px）满档基准：漩涡/气泡满档公式值 450 被封到
	# 300，硬壳/逆流 112.5 原样定格。伤害技不走这里，照旧随体型/档位成长。
	var man_dang := neng.dang_zhi(&"ban_jing", neng.zui_da_dang)
	return minf(man_dang * SHU_ZHI.JI_NENG_FAN_WEI_BEI, FU_ZHU_FAN_WEI_FENG_DING)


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


func _shi_fang_tai_sui_ge_rou(neng: NengLi, dang: int) -> bool:
	# 岁星绽爆（批次 4 重做，原「太岁割肉」）：割 1 级体型化作肉灵掷出，落地引鱼来抢，
	# 1.5 秒后原地爆裂——圈内鱼吃 2×割肉量直伤 + 毒晕并被拉向嘴尖，炸出 2 块碎肉刚好回本
	var qie := maxf(0.1, neng.shu_zhi)
	var ke_qie := ZhangBen.dang_qian_ti_xing - 0.5  # 永远给自己留半级：割肉不能自杀
	if ke_qie < 0.5:
		return false
	qie = minf(qie, ke_qie)
	ZhangBen.shou_shang(qie)
	_tai_sui_qie = qie
	var tou_fang := _miao_zhun_fang(_chao_xiang_fang())
	if tou_fang == Vector2.ZERO:
		tou_fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	var tou_ju := 4.0 * _shen_wei()  # 目标掷距：4 身位
	var tou_su := tou_fang.normalized() * sqrt(2.0 * 36.0 * tou_ju)  # 36 = 投掷肉水阻（rou_kuai）
	var bao_ban := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	_tai_sui_deng = TAI_SUI_HUI_SHOU_DENG * _fan_wei_pin_lv_bei(neng.bian_hao)  # 批次31：范围类升级——绽放等待每级 ×0.8（诱饵时长同步缩，肉不会等爆了还在亮）
	_tai_sui_rou = _sa_you_er_rou(qie, _tai_sui_deng, maxf(60.0, bao_ban), tou_su)
	_tai_sui_rou.bao_di_hui_ti_xing = qie  # 碎肉捡回来至少不亏（回本线）
	_tai_sui_rou_ji_shi = 0.0
	_tai_sui_sheng_yu = _tai_sui_deng
	# v2 岁星绽爆：粉白肉雾在割肉处爆开，尺寸随当前体长；批次 11：旧像素鳞闪回退退役
	# 表现加强批（只动视觉层）：起手肉雾 ×1.5，看着更有「割肉掷星」的分量
	TeXiaoKu.bo_ming(&"jn_tai_sui_ge_rou", get_parent(), global_position, ti_chang() * 1.65)  # 批次27：本体层（起手肉雾）换序列帧贴图；岁星绽爆 5 层错峰增强层保留不动
	return true


func _sa_you_er_rou(ti_xing_liang: float, you_er_shi_chang: float, xi_yin_ban_jing: float,
		tou_su := Vector2.ZERO) -> RouKuai:
	# 撒一块「大块诱饵肉」：发光引 NPC 抢食；zi_shi_chi_bei=2.0 让玩家吃回按 2 块算
	# tou_su 非零 = 脱手投掷（太岁割肉）：肉沿该方向飞出去，把仇恨从自己身边引开
	var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
	rou.ti_xing_liang = ti_xing_liang
	rou.fu_rou_you_er_sheng_yu = you_er_shi_chang
	rou.xi_yin_ban_jing = xi_yin_ban_jing
	rou.zi_shi_chi_bei = 2.0
	rou.chu_su = tou_su
	rou.scale = Vector2.ONE * 1.6  # 大块诱饵：比普通碎肉显眼一圈
	rou.position = position + Vector2.RIGHT.rotated(dang_qian_jiao) * 40.0
	rou.position.x = clampf(rou.position.x, 40.0 - WAI_HAI_HUO_DONG_BAN_JING, DI_TU_DA_XIAO.x - 40.0 + WAI_HAI_HUO_DONG_BAN_JING)
	rou.position.y = clampf(rou.position.y, 40.0 - WAI_HAI_HUO_DONG_BAN_JING, DI_TU_DA_XIAO.y - 40.0 + WAI_HAI_HUO_DONG_BAN_JING)
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(rou)
	else:
		get_parent().add_child(rou)
	return rou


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
		_kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
	# 强酸喷吐（批次 4）：酸柱真从嘴尖吐出来（用户反馈：以前是隔空吐的）——起点贴嘴尖
	# + 三层叠加（外锥酸雾 + 内芯亮流 + 嘴尖爆点）
	var zui := zui_jian_dian()
	TeXiaoKu.bo_ming(&"jn_qiang_suan_pen_tu", get_parent(), zui,
			ban_jing * 1.3, {"jiao": yuan_jiao})  # 批次27：本体层换序列帧贴图（图内自带酸绿，不叠染色）
	# 内芯亮流 = 同一次释放的组成部分（批次 11：带 mian_cd 跳过统一 CD，否则 1.5s 内第二层被拦）
	TeXiaoKu.bo_ming_yuan_su(&"qiang_suan", get_parent(), zui,
			ban_jing * 0.55, {"jiao": yuan_jiao, "tint": Color(0.75, 1.0, 0.35), &"mian_cd": true})
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), zui, ti_chang() * 0.6, {"chi_xu": 0.5})
	TeXiaoZengQiang.bo(&"zq_qiang_suan_pao", get_parent(), zui, ban_jing * 0.55,
			{"jiao": yuan_jiao, "chi_xu": 0.8})  # 位图增强层：酸绿冒泡（程序特效打底）


func _shi_fang_chao_ya_shui_dao(neng: NengLi, dang: int) -> void:
	# 超压水刀（批次 4 拖动版）：拖动瞄准方向 → 蓄力 chi_xu 秒（蓄力中不能放别的主动），归零在 _geng_xin_zhu_dong 里放刃
	_shui_dao_fang = _miao_zhun_fang(_chao_xiang_fang())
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
	var ju_li := minf(_zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei(),
			ti_chang() * WEI_YI_SHANG_BEI)  # 批次 5：直线射程上限体长×3（水刃判定与特效同长）
	var kuan := _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) * _shen_wei()
	var bai_fen := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	if SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		bai_fen *= _shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算）
	var fang := _shui_dao_fang
	if fang.length_squared() < 0.001:
		fang = Vector2.RIGHT.rotated(dang_qian_jiao)
	var ce_fang := Vector2(-fang.y, fang.x)
	var qi := zui_jian_dian()  # 批次 6：水刃从嘴尖喷出（判定矩形与特效同起点，不再隔空）
	for mu in di_ren_lie():
		var cha := mu.global_position - qi
		var qian := cha.dot(fang)
		if qian < 0.0 or qian > ju_li:
			continue
		if absf(cha.dot(ce_fang)) > kuan * 0.5:
			continue
		# 首领减半（boss 口径）：普通鱼直扣当前体型；机械船按 max(xue)×百分比×0.5
		zhan_dou_bai_fen_shang(mu, bai_fen)
	# v2 超压水刀：水刃沿射线铺开，长度 = 技能射程；批次 11：旧像素水花回退退役
	# jiao（#18 超压水刀，批次 D，2026-11-27）：以前只用 fan 左右翻，朝上/斜着放时水刃还横躺着，
	# 和判定矩形错位；改成按 fang 旋转，铺满整条判定射线（中心 0.5、长 = 射程）
	TeXiaoKu.bo_ming(&"jn_chao_ya_shui_dao", get_parent(), qi + fang * ju_li * 0.5,
			ju_li, {"jiao": fang.angle()})
	# 泄压机动：水刀放出后自动后座 1 身位，弹开途中 0.3 秒无敌（无独立冷却）
	var bei_dong := ZhangBen.zhao_bei_dong(&"xie_ya_ji_dong")
	# 2026-11-28 修：层数为 0（存档恢复丢弃）不算装备，后座和蒸汽都不出
	if bei_dong != null and ZhangBen.dang_qian_bei_dong_ceng(&"xie_ya_ji_dong") > 0:
		var hou_ju := bei_dong.dang_zhi(&"shu_zhi", 1) * _shen_wei()
		var wu_di := bei_dong.dang_zhi(&"fu_shu_zhi", 1)
		if hou_ju > 0.0 and wu_di > 0.0:
			tui_kai(-fang, hou_ju, wu_di)
			_ni_liu_sheng_yu = maxf(_ni_liu_sheng_yu, wu_di)  # 弹开途中无敌
			# 泄压机动（被动）：水刀放完向后喷蒸汽（TASK-032）——蒸汽朝水刀的反方向（jiao 全向）
			TeXiaoKu.bo_bei_dong(&"xie_ya_ji_dong", self, null, {"jiao": (-fang).angle()})


# ---- G 专属主动 T1（2026-11-08）：电鳗 / 旗鱼 / 剑鱼 / 蓑鲉 ×3 分支 ----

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
	return global_position.distance_to(mu.global_position) <= ban_jing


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
		if bian_hao != &"" and SHU_ZHI.SHANG_HAI_LEI.has(bian_hao):
			liang *= _shang_hai_qiang_bei(bian_hao)
		# 批次25：技能伤害基数绑定体型上限（用户拍板：不看当前体型）——
		# 级数伤害按「等级对应上限体型」结算，被打残不再削弱技能输出
		liang += ZhangBen.ti_xing_shang_xian() * SHANG_HAI_TI_XING_JIA
	if not mu is YuNpc and mu.has_method("shou_dao_ji_neng"):
		if liang > 0.0:
			mu.call("shou_dao_ji_neng", liang, self)
		if dian_ma > 0.0 and mu.has_method("jia_dian_ma"):
			mu.call("jia_dian_ma", dian_ma, true)  # 批次 42：玩家施加的控制
		if du_yun > 0.0 and mu.has_method("jia_du_yun"):
			mu.call("jia_du_yun", du_yun, true)  # 批次 42：玩家施加的控制
		return
	if not mu.has_method("shou_dao_yao_ji"):
		return
	if liang > 0.0:
		mu.call("shou_dao_yao_ji", liang, self, "shen")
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
	if get_parent() != null:
		TeXiaoKu.bo_ming(&"si_lie_rou_kuai", get_parent(), mu.global_position, TeXiaoKu.ti_kuan(mu) * 0.6)
	var fei_fang: Vector2 = mu.global_position - global_position
	if fei_fang == Vector2.ZERO:
		fei_fang = Vector2.RIGHT.rotated(dang_qian_jiao)  # 贴脸命中：往自己面朝方向撕飞
	var shu := 2 if liang >= 2.0 else 1
	for i in range(shu):
		var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
		rou.ti_xing_liang = MEI_KUAI_ROU_TI_XING
		rou.chu_su = fei_fang.normalized() * 150.0 + fei_fang.orthogonal().normalized() \
				* (60.0 if i == 0 else -60.0)  # 主块直飞 + 副块往侧向岔开，不叠在一起
		rou.position = mu.global_position
		# 伤害结算可能在物理帧（Area2D 回调链），直接 add_child 会报状态错误，与 diao_rou 同口径
		if Engine.is_in_physics_frame():
			get_parent().add_child.call_deferred(rou)
		else:
			get_parent().add_child(rou)


func _shi_fang_lei_bao(neng: NengLi, dang: int) -> void:
	# 雷暴召唤：以玩家为圆心 4 身位，持续 5 秒，每 0.8 秒随机落一道雷
	_lei_bao_neng = neng
	_lei_bao_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei() * _dian_xi_fan_bei()
	_lei_bao_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_lei_bao_ji_shi = 0.0  # 施放瞬间先落第一道：按下就有反馈
	# v2 雷暴召唤：范围填充（2026-11-28）——不再把雷云拉成一张盖全场的大图，改在雷暴圈内
	# 撒多份原始大小的小雷云（循环到窗口结束），范围越大份数越多，单份封顶 225px；批次 11：旧像素涡纹回退退役
	TeXiaoKu.bo_ming(&"jn_lei_bao_zhao_huan", get_parent(), global_position,
			_lei_bao_ban_jing * 2.0, {"chi_xu": _lei_bao_sheng_yu, "xun_huan": true,
				"tian": &"san", "tian_kuan": _lei_bao_ban_jing * 2.0})  # 雷云循环到召唤结束（2026-11-27）


func _geng_xin_lei_bao(delta: float) -> void:
	if _lei_bao_sheng_yu <= 0.0:
		return
	_lei_bao_sheng_yu = maxf(0.0, _lei_bao_sheng_yu - delta)
	_lei_bao_ji_shi -= delta
	# 阶梯质变（2026-11-29 档2 起）：每拍落雷 2→3 道
	var lei_shu := 1
	if _lei_bao_neng != null:
		lei_shu = maxi(1, int(_lei_bao_neng.dang_zhi(&"luo_lei_shu",
				maxi(ZhangBen.dang_qian_zhu_dong_dang(&"lei_bao_zhao_huan"), 1))))
	while _lei_bao_ji_shi <= 0.0 and _lei_bao_sheng_yu > 0.0:
		_lei_bao_ji_shi += SHU_ZHI.LEI_BAO_LUO_LEI_JIAN_GE
		for i in lei_shu:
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
	# 帮吃（2026-11-28）：雷暴圈里离玩家最近的敌人必中——雷劈在它头上，1 身位判定圈照旧（旁边溅射到的也算）
	# 圈内没敌人才砸随机空地；被劈中的普通鱼额外撕一块肉（3 秒免门槛整吞），吞得下的再拖向嘴尖 2 身位
	var wei := global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0.0, _lei_bao_ban_jing)
	var mu_biao: Node2D = null
	var zui_jin := INF
	for mu in di_ren_lie():
		var ju := global_position.distance_to(mu.global_position)
		if ju <= _lei_bao_ban_jing and ju < zui_jin:
			zui_jin = ju
			mu_biao = mu
	if mu_biao != null:
		wei = mu_biao.global_position
	var ban := SHU_ZHI.LEI_BAO_LUO_LEI_BAN_JING * maxf(1.0, scale.x) * _dian_xi_fan_bei()
	# v2 落雷：单道闪电砸在随机落点，宽度 = 落雷判定直径；批次 11：旧像素电圈回退退役；
	# 落雷带 mian_cd——同拍 1~3 道雷是档位质变机制（特效被 CD 拦 = 少劈雷），落雷拍频 0.8s 本身低频
	TeXiaoKu.bo_ming_yuan_su(&"lei_bao_lei", get_parent(), wei, ban * 2.0, {&"mian_cd": true})
	for mu in di_ren_lie():
		if wei.distance_to(mu.global_position) <= ban:
			_zhuan_shu_shang_npc(mu, shang, dian, 0.0, false)  # 雷暴自带扯肉表现，入口不重复弹
			_kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——体型上限×0.2，无视敌人大小
	if mu_biao != null and _bang_chi_si_rou(mu_biao) and _tun_de_xia(mu_biao):
		_la_xiang_zui(mu_biao, zui_jian_dian(), LEI_BAO_LA_SHEN_WEI * _shen_wei())


func _shi_fang_dian_wang(neng: NengLi, dang: int) -> void:
	# 九头电网：以施放点为圆心 8 向射线，2 秒内穿越者掉肉 0.5 级 + 电麻 50%
	_dian_wang_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_dian_wang_qi_dian = global_position
	_dian_wang_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei() * _dian_xi_fan_bei()
	_dian_wang_ming_zhong.clear()
	# v2 九头电网：八向电弧阵覆盖整个电网半径，持续到窗口结束；批次 11：旧像素电脉冲回退退役
	TeXiaoKu.bo_ming(&"jn_jiu_tou_dian_wang", get_parent(), global_position,
			_dian_wang_ban_jing * 2.0, {"chi_xu": _dian_wang_sheng_yu})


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
	# 阶梯质变（2026-11-29 档2 起）：电网电麻 +50%→+100%
	var dian := SHU_ZHI.JIU_TOU_DIAN_WANG_DIAN_MA * _dian_xi_ji_bei() \
			* (1.0 + _zhuan_shu_zhi(neng, &"dian_ma_jia", dang))
	# 阶梯质变（2026-11-29 档3）：命中的鱼被电网拖向嘴边
	var tuo_xiang := _zhuan_shu_zhi(neng, &"tuo_xiang", dang)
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
			_kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
			# 阶梯质变（2026-11-29 档3）：吞得下的鱼被电网拖向嘴边
			if tuo_xiang > 0.0 and _tun_de_xia(mu):
				_la_xiang_zui(mu, zui_jian_dian(), 2.0 * _shen_wei())


func _shi_fang_ci_chang(neng: NengLi, dang: int) -> void:
	# 磁场护壁：6 秒内偏转机器船弹道招（深水炸弹/鱼叉），并画一圈磁场；
	# 帮吃（2026-11-28）：圈里吞得下的鱼和肉块同时被吸向嘴尖（_geng_xin_ci_chang_la）
	_ci_chang_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_ci_chang_ban_jing = _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei() * _dian_xi_fan_bei()
	# v2 磁场护壁：范围填充（2026-11-28）——不再把电力场拉成一张大图，改在判定圈周上
	# 铺一圈原始大小的小电场（跟着玩家走），范围越大份数越多，单份封顶 225px；批次 11：旧像素电圈回退退役
	TeXiaoKu.bo_ming(&"jn_ci_chang_hu_bi", get_parent(), global_position,
			_ci_chang_ban_jing * 2.0,
			{"chi_xu": _ci_chang_sheng_yu, "gen_sui": self,
				"tian": &"quan", "tian_kuan": _ci_chang_ban_jing * 2.0})
	# 阶梯质变（2026-11-29 档2 起）：开圈瞬间电麻全圈鱼（50→100）
	var bao_dian := _zhuan_shu_zhi(neng, &"ci_bao_dian", dang)
	if bao_dian > 0.0:
		for mu in di_ren_lie():
			if global_position.distance_to(mu.global_position) <= _ci_chang_ban_jing \
					and mu.has_method("jia_dian_ma"):
				mu.call("jia_dian_ma", bao_dian * _dian_xi_ji_bei(), true)  # 批次 42：玩家施加的控制
	# 批次31：范围类固定伤害——开圈瞬间全圈结算一次（体型上限×0.2，无视敌人大小；与档2电麻质变相互独立）
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= _ci_chang_ban_jing:
			_kong_fan_gu_ding_shang(mu)


func _geng_xin_ci_chang_la(delta: float) -> void:
	# 帮吃（2026-11-28）：磁场开着的时候，圈里吞得下的鱼和场上的肉块以 fu_shu_zhi 身位/秒吸向嘴尖
	#（偏转船弹那半句照旧）；没配专属能力的测试/旧存档按 4 身位/秒
	var neng := ZhangBen.zhao_zhu_dong(&"ci_chang_hu_bi")
	var su := CI_CHANG_LA_SHEN_WEI
	if neng != null:
		# 帮吃成长（2026-11-29）：拉速按当前档读（吞食自动升档后 4→5→6 身位/秒）
		su = maxf(0.0, neng.dang_zhi(&"fu_shu_zhi", maxi(ZhangBen.dang_qian_zhu_dong_dang(&"ci_chang_hu_bi"), 1)))
	_xi_yin_bang_chi(_ci_chang_ban_jing, su, delta)


func _geng_xin_tai_sui(delta: float) -> void:
	# 岁星绽爆（批次 4 重做）：肉灵落地先让鱼追 TAI_SUI_HUI_SHOU_DENG 秒（发光引鱼照常），
	# 然后原地爆裂——不再是肉自己飞回嘴里的「割肉钓鱼」
	if _tai_sui_sheng_yu <= 0.0:
		return
	_tai_sui_sheng_yu = maxf(0.0, _tai_sui_sheng_yu - delta)
	if not is_instance_valid(_tai_sui_rou) or _tai_sui_rou.is_queued_for_deletion():
		_tai_sui_rou = null
		_tai_sui_sheng_yu = 0.0
		return
	_tai_sui_rou_ji_shi += delta
	if _tai_sui_rou_ji_shi < _tai_sui_deng:  # 批次31：等待秒数吃范围类升级（每级 ×0.8）
		return
	_tai_sui_bao()


func _tai_sui_bao() -> void:
	# 岁星绽爆结算：圈内鱼吃 2×割肉量直伤 + 毒晕并被拉向嘴尖；炸出 2 块可食碎肉刚好回本
	var neng := ZhangBen.zhao_zhu_dong(&"tai_sui_ge_rou")
	var dian := _tai_sui_rou.global_position if is_instance_valid(_tai_sui_rou) else global_position
	_tai_sui_rou = null
	_tai_sui_sheng_yu = 0.0
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"tai_sui_ge_rou"), 1)
	var ban := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var du_yun := _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)  # 毒晕秒数（表值 0.8/1.0/1.2）
	var shang := _tai_sui_qie * 2.0  # 爆裂直伤 = 2 × 割肉量（1 级割 → 2 级炸伤）
	for mu in di_ren_lie():
		if dian.distance_to(mu.global_position) > ban:
			continue
		_zhuan_shu_shang_npc(mu, shang, 0.0, du_yun, false)  # 绽爆自带炸碎肉，入口不重复弹
		_kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
		_la_xiang_zui(mu, zui_jian_dian(), TAI_SUI_LA_SHEN_WEI * _shen_wei())
	# 炸出 2 块可食碎肉（各割肉量一半、无诱饵光环）：玩家捡回来刚好回本
	for i in 2:
		var rou := _sa_you_er_rou(_tai_sui_qie * 0.5, 0.0, 0.0)
		rou.position = dian + Vector2(28.0 * (1.0 if i == 0 else -1.0), -14.0 if i == 0 else 14.0)
	# 特效叠加（批次 4）：外圈粉白肉雾 + 内芯亮层 + 打击顿帧；批次 11：旧像素鳞闪回退退役
	# 表现加强批（只动视觉层）：外圈/内芯/金橙绽爆同步 ×1.5，叠 fb_bao_lie 火花二层变体 +
	# 0.2 秒后二次肉雾错峰（免 CD 兜住同键叠层），绽爆更大更持久
	TeXiaoKu.bo_ming(&"tai_sui_poof", get_parent(), dian, ban * 3.0)
	# 内芯亮层 = 同一次绽爆的组成部分（批次 11：带 mian_cd 跳过统一 CD）
	TeXiaoKu.bo_ming(&"tai_sui_poof", get_parent(), dian, ban * 1.65,
			{"tint": Color(1.0, 0.55, 0.8), &"mian_cd": true})
	TeXiaoKu.bo_ming(&"fb_bao_lie", get_parent(), dian, ban * 2.6,
			{&"mian_cd": true})  # 二层变体：爆裂火花扫过绽爆圈
	TeXiaoZengQiang.bo(&"zq_tai_sui_bao", get_parent(), dian, ban * 3.0)  # 位图增强层：金橙绽爆主体（同步 ×1.5）
	# 三层错峰：0.2 秒后原地补一发二次肉雾，绽爆余韵更长（鱼没了 tween 随树自灭）
	var er_bao := create_tween()
	er_bao.tween_interval(0.2)
	er_bao.tween_callback(func() -> void:
		if is_instance_valid(self) and is_inside_tree():
			TeXiaoKu.bo_ming(&"tai_sui_poof", get_parent(), dian, ban * 1.5,
					{"tint": Color(1.0, 0.55, 0.8), &"mian_cd": true}))
	VfxImpact.da_ji(self, 1, (dian - global_position).normalized(), &"ji_neng")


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
	# v2 螺旋钻突：钻头水花随冲刺朝向，尺寸随体长；批次 11：旧像素水花回退退役
	TeXiaoKu.bo_ming(&"jn_luo_xuan_zuan_tu", get_parent(), global_position, ti_chang() * 1.5,
			{"fan": _zuan_tu_fang.x < 0.0})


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
		# 命中火花（批次 11：旧像素水花回退退役；走统一内置 CD，0.5 秒窗内多目标命中只冒一次）
		TeXiaoKu.bo_ming(&"jn_luo_xuan_zuan_tu", get_parent(), mu.global_position,
				TeXiaoKu.ti_kuan(mu) * 0.9)
		if _zuan_tu_shu >= _zuan_tu_zui_duo:
			return


func _zhao_zhui_jin_fan_wei(fang: Vector2, ju_li: float, ban_jiao: float) -> Node2D:
	# 前方扇形里最近的敌人：石化之瞳空放判定共用（机械船同样可被瞄准）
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


func _zhao_zhui_quan_fan_wei(fang: Vector2, ju_li: float, ban_jiao: float) -> Array:
	# 批次 8（2026-12-01）：前方扇形里「全部」敌人（按距离升序）——单体技改群体用；机械船同样可被瞄准
	var lie := []
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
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
	var fang := _chao_xiang_fang()
	var ju := SHU_ZHI.JU_DU_TU_CI_JU_LI * _shen_wei()
	var lie := _zhao_zhui_quan_fan_wei(fang, ju, deg_to_rad(SHU_ZHI.JU_DU_TU_CI_BAN_JIAO))
	dang_qian_jiao = fang.angle()
	if absf(fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fang.x < 0.0
	if lie.is_empty():
		# 空放：只演不伤。毒牙从嘴尖朝朝向刺出，宽按玩家体长（同有目标时的玩家兜底口径）
		# 批次 4 特效叠加：主毒牙 + 内芯亮束 + 嘴尖毒爆点，三层一次到位
		TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", get_parent(), zui_jian_dian(),
				ti_chang() * 0.8, {"jiao": fang.angle()})
		TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", get_parent(), zui_jian_dian(),
				ti_chang() * 0.45, {"jiao": fang.angle(), "tint": Color(1.0, 1.0, 0.4)})
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), zui_jian_dian(), ti_chang() * 0.5, {"chi_xu": 0.5})
		return true
	var shou_mu: Node2D = lie[0]  # 主毒牙锚点取最近目标（列表按距离升序）
	# 机械船 tixing=99 会爆表：走船的参照体型（玩家当前体型），再由 _zhuan_shu_shang_npc 换 HP
	for mu in lie:
		var shang := ZhanDou.yao_ji_shang_hai(tixing, _ji_neng_dui_bi_ti(mu), zui_ba) * SHU_ZHI.JU_DU_TU_CI_BEI_LV
		_zhuan_shu_shang_npc(mu, shang, 0.0, _zhuan_shu_zhi(neng, &"shu_zhi", dang), true, neng.bian_hao)  # 批次31：传 bian_hao 走伤害类 ×1.1 乘算
	# v2 剧毒突刺：毒牙从玩家嘴尖朝目标刺出，尺寸吃玩家体长（目标更大时才跟目标）；批次 11：旧像素毒雾回退退役
	# 2026-11-28 按用户口径改：以前按目标体长缩放、挂在目标身上——目标小的时候整条特效才几十像素，
	# 压在玩家嘴边看不见；现在和其余射击类技能同一口径：起点 zui_jian_dian()、按 jiao 朝目标、层级盖在鱼上面
	TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", get_parent(), zui_jian_dian(),
			maxf(ti_chang() * 0.8, TeXiaoKu.ti_kuan(shou_mu) * 1.2), {"jiao": fang.angle()})
	# 批次 4 特效叠加（大招加料）：每个目标处毒爆 + 毒沼残留——主毒牙之上再压；打击顿帧结算一次
	# （批次 11：同一大招的组成层，带 mian_cd 跳过统一 CD，不然 1.5s 内全被主毒牙拦掉）
	for mu in lie:
		TeXiaoKu.bo_ming(&"jn_ju_du_tu_ci", get_parent(), mu.global_position,
				TeXiaoKu.ti_kuan(mu) * 0.9, {"jiao": fang.angle(), "tint": Color(0.7, 1.0, 0.4), &"mian_cd": true})
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), mu.global_position,
				maxf(ti_chang() * 0.8, TeXiaoKu.ti_kuan(mu) * 1.2), {"chi_xu": 0.8, &"mian_cd": true})
	VfxImpact.da_ji(self, 1, fang, &"ji_neng")
	return true


func _shi_fang_kong_jian(neng: NengLi, dang: int) -> void:
	# 空间裂缝：8 身位长、1 身位宽的真空刃，无视防御直扣 15% 当前体型（首领减半）
	var fang := _miao_zhun_fang(_chao_xiang_fang())
	var ju_li := minf(_zhuan_shu_zhi(neng, &"ban_jing", dang) * SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(),
			ti_chang() * WEI_YI_SHANG_BEI)  # 批次 5：位移/射程上限体长×3（与 miao_zhun_she_cheng 同口径）
	var qi := _miao_zhun_qi_dian(fang, ju_li)  # 脱手落点（E1）：普通释放 = 鱼身；脱手释放 = 落点往回半个射程，刀身正压在落点上
	var kuan := SHU_ZHI.KONG_JIAN_KUAN * _shen_wei()
	var bai_fen := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	if SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		bai_fen *= _shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算）
	var ce := Vector2(-fang.y, fang.x)
	for mu in di_ren_lie():
		var cha := mu.global_position - qi
		var qian := cha.dot(fang)
		if qian < 0.0 or qian > ju_li:
			continue
		if absf(cha.dot(ce)) > kuan * 0.5:
			continue
		# 普通鱼直扣体型；机械船按 max(xue)×百分比×0.5（都是无视防御通道）
		zhan_dou_bai_fen_shang(mu, bai_fen)
		# 阶梯质变（2026-11-29 档3）：普通鱼被裂隙扯向你 3 身位，并撕下一块肉
		if mu is YuNpc:
			var si_la := _zhuan_shu_zhi(neng, &"si_lie_la", dang)
			if si_la > 0.0 and mu.get("si_le") != true:
				mu.global_position = mu.global_position.move_toward(global_position, si_la * _shen_wei())
				_bang_chi_si_rou(mu)
	# v2 空间裂缝：紫黑裂隙沿射线撕开，长度 = 技能射程；批次 11：旧像素水花回退退役
	# jiao（2026-11-27，同 #18）：按 fang 旋转，不再只用 fan 左右翻
	TeXiaoKu.bo_ming(&"jn_kong_jian_lie_feng", get_parent(), qi + fang * ju_li * 0.5,
			ju_li, {"jiao": fang.angle()})


func _shi_fang_huan_feng(neng: NengLi, dang: int) -> void:
	# 唤风：5 秒洋流顺着施放朝向；同向玩家 +30%，逆向 NPC -25%
	_huan_feng_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_huan_feng_fang = _chao_xiang_fang()
	_huan_feng_bei = 1.0 + _zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0
	_huan_feng_ni_bei = 1.0 - _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang) / 100.0
	_huan_feng_er_yan = false  # 二段风涡重新计时：首口卷到才放
	_huan_feng_er_ji = 0.0
	# v2 唤风：顺流风带绕在玩家周围，持续到窗口结束；批次 11：旧像素涡纹回退退役
	TeXiaoKu.bo_ming(&"jn_huan_feng", get_parent(), global_position,
			ti_chang() * 2.6, {"chi_xu": _huan_feng_sheng_yu,
			"fan": _huan_feng_fang.x < 0.0})  # 批次27：本体层换序列帧贴图；二级风涡 blasts 走旧键程序特效保留


const HUAN_FENG_LA_JU_SHEN_WEI := 6.0  # 唤风帮吃：前方多少身位内的鱼/肉会被卷（行为常量）
const HUAN_FENG_LA_ZUI_XIAO_DIAN := 0.5  # 唤风帮吃：半角 60°（cos60° = 0.5）
const HUAN_FENG_LA_SHEN_WEI := 5.0  # 唤风帮吃：每秒卷多少身位


func _geng_xin_huan_feng_la(delta: float) -> void:
	# 帮吃（2026-11-28）：洋流前方 6 身位、半角 60° 的锥形里，吞得下的鱼和场上的肉块
	# 以 5 身位/秒卷向玩家——进嘴圈照常走 _chi_zui_bian（门槛不变，首领/鱼王不卷）
	var su := HUAN_FENG_LA_SHEN_WEI * _shen_wei() * maxf(0.0, delta)
	var ban := HUAN_FENG_LA_JU_SHEN_WEI * _shen_wei()
	var fang := _huan_feng_fang.normalized()
	# 落点 = 嘴尖（2026-11-28）：进化形态的嘴不在身体中心，卷到中心的鱼卡在身体里进不了嘴圈。
	# 锥形（够不够近、在不在前方）仍按身体中心量，只有「卷去哪」改成嘴尖；基础形态嘴 = 中心 = 旧行为
	var xin := zui_jian_dian()
	var la_le := false
	for mu in di_ren_lie():
		if not _ke_ji_neng_tun(mu) or not _tun_de_xia(mu):
			continue
		var cha: Vector2 = mu.global_position - global_position
		if cha.length() <= 0.001 or cha.length() > ban or cha.normalized().dot(fang) < HUAN_FENG_LA_ZUI_XIAO_DIAN:
			continue
		if _la_xiang_zui(mu, xin, su):
			la_le = true
	for rou in get_tree().get_nodes_in_group(&"rou_kuai"):
		var cha: Vector2 = rou.global_position - global_position
		if cha.length() <= 0.001 or cha.length() > ban or cha.normalized().dot(fang) < HUAN_FENG_LA_ZUI_XIAO_DIAN:
			continue
		if _la_xiang_zui(rou, xin, su):
			la_le = true
	if la_le:
		_huan_feng_er_duan(xin, fang, delta)


func _huan_feng_er_duan(xin: Vector2, fang: Vector2, delta: float) -> void:
	# 唤风二段（批次 4）：洋流真卷到东西了才放——首次卷到补一口大风涡，
	# 之后每 0.5 秒在嘴尖续一小口，特效跟着「效果触发」走，不再只有一个挂身光圈
	if not _huan_feng_er_yan:
		_huan_feng_er_yan = true
		TeXiaoKu.bo_ming_yuan_su(&"huan_feng", get_parent(), xin, ti_chang() * 2.0, {"jiao": fang.angle()})
		TeXiaoZengQiang.bo(&"zq_feng_juan_er", get_parent(), xin, ti_chang() * 2.0,
				{"jiao": fang.angle(), "chi_xu": 0.6})  # 位图增强层：大风涡（程序特效打底）
		return
	_huan_feng_er_ji -= delta
	if _huan_feng_er_ji <= 0.0:
		_huan_feng_er_ji = 0.5
		TeXiaoKu.bo_ming_yuan_su(&"huan_feng", get_parent(), xin, ti_chang() * 1.0, {"jiao": fang.angle()})
		TeXiaoZengQiang.bo(&"zq_feng_juan_er", get_parent(), xin, ti_chang() * 1.0,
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
	var bu := shen_wei_su * _shen_wei() * maxf(0.0, delta)
	var xin := zui_jian_dian()
	var zhong := global_position if yuan == Vector2.INF else yuan
	for mu in di_ren_lie():
		if _ke_ji_neng_tun(mu) and _tun_de_xia(mu) and zhong.distance_to(mu.global_position) <= ban_jing:
			_la_xiang_zui(mu, xin, bu)
	if is_inside_tree():
		for rou in get_tree().get_nodes_in_group(&"rou_kuai"):
			if rou is Node2D and rou != _tai_sui_rou and zhong.distance_to(rou.global_position) <= ban_jing:
				_la_xiang_zui(rou, xin, bu)


func _bang_chi_si_rou(mu: Node2D, zhi_kou := BANG_CHI_SI_ROU_SHANG) -> bool:
	# 帮吃通用：从普通鱼（非首领）身上撕下一块肉；被撕软的鱼 3 秒内进嘴免门槛整吞
	# zhi_kou 是这一口的直扣量：默认 0.5，雷眼锁定/棘冠反甲帮吃成长后按档位传更大的值（2026-11-29）
	if not _ke_ji_neng_tun(mu):
		return false
	# 撕肉这一口直扣（无视减伤/反甲，不走 shou_dao_yao_ji：不算玩家的「咬击」，不触发记仇连击）
	mu.shou_zhi_jie_shang(zhi_kou)
	if not is_instance_valid(mu) or mu.get("si_le"):
		return false
	mu.diao_rou(1, 0.5)
	jia_ji_neng_tun_mian_jian(mu, JI_NENG_TUN_MIAN_MIAO)
	if get_parent() != null:
		TeXiaoKu.bo_ming(&"si_lie_rou_kuai", get_parent(), mu.global_position, TeXiaoKu.ti_kuan(mu) * 0.6)
	return true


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
	# 幽灵齐射（批次 4 拖动版）：拖动瞄准落点，落点散布圈（luo_ban 身位）内齐射 N 发
	# 幻影炮弹（葵花散布、间隔 0.4 秒依次炸开），每发 1.5 身位、掉肉 0.6 级
	_you_ling_dan.clear()
	var fang := _miao_zhun_fang(_chao_xiang_fang())
	var ban := minf(_zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei(),
			ti_chang() * FAN_WEI_SHANG_BEI)  # 批次 5：弹着爆圈属范围圈，上限体长×1.5
	var shang := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	if SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		shang *= _shang_hai_qiang_bei(neng.bian_hao)  # 批次31：伤害类升级——每级 ×1.1（乘算，入弹表后各发同享）
	var luo_ban := minf(maxf(0.5, _zhuan_shu_zhi(neng, &"luo_ban", dang)) \
			* SHU_ZHI.JI_NENG_FAN_WEI_BEI * _shen_wei(),
			ti_chang() * FAN_WEI_SHANG_BEI)  # 批次 5：散布圈上限体长×1.5（范围圈类）
	var luo_dian := _miao_zhun_luo_dian if _miao_zhun_luo_dian.x != INF \
			else global_position + fang * minf(4.0 * _shen_wei(),
					ti_chang() * WEI_YI_SHANG_BEI)  # 无表现层直放：前方 4 身位，位移类上限体长×3
	dang_qian_jiao = (luo_dian - global_position).angle()
	if absf(fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fang.x < 0.0
	# 起点走嘴尖（#5 幽灵齐射，批次 B2，2026-11-27）：长吻形态从鱼身中心出招是「隔空发射」。
	# 必须先翻身再取嘴尖：嘴位偏移随 flip_h 取反，掉头放时先取会取到翻身前那一侧的嘴
	var qi := zui_jian_dian()
	var shu := SHU_ZHI.YOU_LING_QI_SHE_SHU
	for i in shu:
		# 葵花散布（确定性）：散点均匀铺满落点圈，测试可复现、观感比随机撒更像「齐射覆盖」
		var pian := TAU * (float(i) + 0.5) / float(shu) + 0.7
		var ban_c := luo_ban * sqrt((float(i) + 0.5) / float(shu))
		var dian := luo_dian + Vector2.RIGHT.rotated(pian) * ban_c
		_you_ling_dan.append({
			"dian": dian,
			"jiao": (dian - qi).angle(),  # 每发各自的弹道角：落点特效按它旋转，不再恒朝右
			"sheng_yu": SHU_ZHI.YOU_LING_QI_SHE_JIAN_GE * float(i + 1),
			"ban_jing": ban,
			"shang": shang,
		})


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
	# v2 幽灵齐射：幽蓝炮弹在落点炸开，尺寸随玩家体长；批次 11：旧像素涡纹回退退役；
	# 落点爆带 mian_cd——一轮齐射多弹连爆是弹幕机制表现（拦了就只剩第一发冒爆点）
	# jiao = 该发弹道角（#5 全向，2026-11-27）：落点特效的朝向跟施放方向一致
	TeXiaoKu.bo_ming(&"jn_you_ling_qi_she", get_parent(), dian, ti_chang() * 1.2,
			{"jiao": float(dan.get("jiao", 0.0)), &"mian_cd": true})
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
	# 真位移（批次 C，#11，2026-11-27）：以前只播特效，鱼原地漂 2 秒，冲击波炸在脚下。
	# 现在沿释放方向匀速俯冲一段（滑翔翼延长的 0.5 秒照常多滑半段），摇杆仍可微调落点
	var fu_fang := _chao_xiang_fang()
	_fu_chong_fang = fu_fang
	_fu_chong_su_du = _fu_chong_ban_jing * PO_KONG_CHONG_JU_BEI / maxf(0.05, _fu_chong_sheng_yu)
	var yi := ZhangBen.zhao_bei_dong(&"hua_xiang_yi")
	# 2026-11-28 修：层数为 0（存档恢复丢弃）不算装备，滑翔延长和气流环都不出
	if yi != null and ZhangBen.dang_qian_bei_dong_ceng(&"hua_xiang_yi") > 0:
		_fu_chong_sheng_yu += yi.dang_zhi(&"shu_zhi", 1)
		# 滑翔翼（被动）：延长的滑翔窗口里青绿气流环贴身（TASK-032）
		TeXiaoKu.bo_bei_dong(&"hua_xiang_yi", self, null, {"gen_sui": self})
	dang_qian_jiao = fu_fang.angle()
	if absf(fu_fang.x) > 0.05:
		$AnimatedSprite2D.flip_h = fu_fang.x < 0.0
	jin_ru_wudi(_fu_chong_sheng_yu)
	# v2 破空俯冲：跃出水面时幽紫冲击，尺寸随体长；jiao = 俯冲方向；批次 11：旧像素气泡回退退役
	TeXiaoKu.bo_ming(&"jn_po_kong_fu_chong", get_parent(), global_position, ti_chang() * 1.5,
			{"jiao": fu_fang.angle()})


func _luo_di_fu_chong() -> void:
	# 落点轰炸：2.5 身位内掉肉 1 级 + 硬直 0.5 秒（boss 免疫硬直，伤害照吃）
	_fu_chong_li_chang = false  # 落地回到正常态：嘴圈/咬/吃恢复
	var ban := _fu_chong_ban_jing
	var shang := _fu_chong_shang_hai
	# v2 破空俯冲落点：落地冲击波盖住判定圈；批次 11：旧像素涡纹回退退役（起手/落点间隔 >2s，不受 1.5s CD 影响）
	TeXiaoKu.bo_ming(&"jn_po_kong_fu_chong", get_parent(), global_position, ban * 2.0)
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
	# #4 孔雀幻影残光（2026-11-27）：连放时上一发的虹彩环还在播，叠成两层——先收旧的
	if _kong_que_fx != null and is_instance_valid(_kong_que_fx) and _kong_que_fx.has_method("stop_vfx"):
		_kong_que_fx.call("stop_vfx")
	elif is_instance_valid(_kong_que_fx) and _kong_que_fx is AnimatedSprite2D:
		# 批次27：本体层换成序列帧贴图节点（无 stop_vfx），连放时直接回收上一发（等效旧收场，防叠环）
		# 先 is_instance_valid 再 is：_kong_que_fx 可能持有已释放实例（Godot 4 对 freed 实例做 is 判断会报错中止函数）
		_kong_que_fx.queue_free()
	_kong_que_fx = null
	_kong_que_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_kong_que_xiang = 0.0
	_kong_que_ming_zhong.clear()
	var du := _zhuan_shu_zhi(neng, &"shu_zhi", dang)
	var shang := _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	var ben := $AnimatedSprite2D as AnimatedSprite2D
	var kuang: SpriteFrames = ben.sprite_frames
	# 帮吃成长（2026-11-29）：幻影数按档读（2→3→4）；幻影引鱼圈也跟 la_ban 档位走（3→3.75→4.5 身位）
	for i in maxi(SHU_ZHI.KONG_QUE_HUAN_YING_SHU, int(round(neng.dang_zhi(&"ying_shu", dang)))):
		var ying := YouErQiPao.new()
		ying.chi_xu = _kong_que_sheng_yu
		ying.ban_jing = maxf(1.0, neng.dang_zhi(&"la_ban", dang)) * _shen_wei()  # 吸引 NPC 的半径：身位内会来追幻影
		ying.bu_shang_fu = true
		ying.wei_zhuang_frames = kuang
		ying.huan_ying_zhu = self
		ying.huan_ying_du = du
		ying.huan_ying_diao_rou = shang
		ying.scale = scale
		ying.position = global_position + Vector2.RIGHT.rotated(float(i) * PI) * 2.2 * _shen_wei()
		get_parent().add_child(ying)
		_kong_que_ying.append(ying)
		# 批次 4（2026-11-30）：旧「幻影光环」（每条幻影挂一圈循环虹彩环）废弃，
		# 换成残影拖尾——游动时每 0.12 秒留一张渐隐快照（_geng_xin_kong_que 里统一撒）
	# v2 孔雀幻影：范围填充（2026-11-28）——开技环不再随体型拉大，改在身周撒多份原始大小的
	# 小虹彩闪（幻影四散的观感），体型越大份数越多，单份封顶 225px；批次 11：旧像素涡纹回退退役
	_kong_que_fx = TeXiaoKu.bo_ming(&"jn_kong_que_huan_ying", get_parent(), global_position, ti_chang() * 1.6,
			{"tian": &"san", "tian_kuan": ti_chang() * 1.6})


func _geng_xin_kong_que(delta: float) -> void:
	if _kong_que_sheng_yu <= 0.0:
		return
	_kong_que_sheng_yu = maxf(0.0, _kong_que_sheng_yu - delta)
	_kong_que_xiang += delta
	# 批次 4 残影拖尾：每 0.12 秒给每条幻影留一张渐隐快照（旧的循环虹彩环已废弃）。
	# 放在装备查找之前——残影只依赖在场幻影，练习场跨形态直调也能留影
	_kong_que_tuo_ji += delta
	if _kong_que_tuo_ji >= 0.12:
		_kong_que_tuo_ji = 0.0
		for ying_tu in _kong_que_ying:
			if is_instance_valid(ying_tu):
				# 幻影本体是 YouErQiPao（不是序列帧），快照要传它内部的 _biao 动画节点
				TeXiaoKu.can_ying(get_parent(), ying_tu, Color(1.0, 0.75, 0.95, 0.5), 0.35,
						ying_tu.get("_biao") as AnimatedSprite2D)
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
	# 帮吃（2026-11-28）：幻影身边 la_ban 身位内的鱼和肉块被引住，以 la_su 身位/秒吸向嘴尖（数值在档位表里）
	var la_ban := maxf(0.0, neng.dang_zhi(&"la_ban", dang)) * _shen_wei()
	var la_su := maxf(0.0, neng.dang_zhi(&"la_su", dang))
	if la_ban > 0.0 and la_su > 0.0:
		for ying in _kong_que_ying:
			if is_instance_valid(ying):
				_xi_yin_bang_chi(la_ban, la_su, delta, ying.global_position)
	for mu in di_ren_lie():
		for ying in _kong_que_ying:
			if is_instance_valid(ying) and ying.global_position.distance_to(mu.global_position) <= ban:
				_kong_que_ying_bei_yao(mu, du, shang)
				break
	if _kong_que_sheng_yu <= 0.0:
		_qing_kong_que_ying()


func _kong_que_ying_bei_yao(yu_npc: Node2D, du: float, shang: float) -> void:
	# 幻影被「攻击」的统一结算口：主动贴脸 / NPC 真咬幻影都走这里，同一目标只吃一次
	if yu_npc == null or not is_instance_valid(yu_npc) or yu_npc.get("si_le") == true:
		return
	var jian := yu_npc.get_instance_id()
	if _kong_que_ming_zhong.has(jian):
		return
	_kong_que_ming_zhong[jian] = true
	_zhuan_shu_shang_npc(yu_npc, shang, 0.0, du)
	# 毒爆反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD，多幻影连咬只冒一次）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), yu_npc.global_position,
			TeXiaoKu.ti_kuan(yu_npc) * 0.8, {"chi_xu": 0.8})


func _qing_kong_que_ying() -> void:
	for ying in _kong_que_ying:
		if is_instance_valid(ying):
			ying.queue_free()
	_kong_que_ying.clear()


func _shi_fang_shi_hua(neng: NengLi, dang: int) -> bool:
	# 石化之瞳（批次 4 拖动版）：拖动瞄准方向 → 前摇 0.6 秒（原地不动）后，该方向 60° 扇形 4 身位内全部石化 2 秒
	var fang := _miao_zhun_fang(_chao_xiang_fang())
	var ju := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	# 阶梯质变（2026-11-29 档3）：扇形半角 30°→45°
	if _zhao_zhui_jin_fan_wei(fang, ju,
			deg_to_rad(SHU_ZHI.SHI_HUA_BAN_JIAO + _zhuan_shu_zhi(neng, &"ban_jiao_kuo", dang))) == null:
		return false
	_shi_hua_neng = neng
	_shi_hua_qian_yao = SHU_ZHI.SHI_HUA_QIAN_YAO
	dang_qian_jiao = fang.angle()
	# jiao（#10a 石化之瞳，2026-11-27）：瞳光是「朝右画」的凝视光锥，不转就恒朝右，
	# 与按 dang_qian_jiao 判定的 60° 扇形对不上；前摇期间每帧再跟一次手（见 _geng_xin_zhuan_shu）
	_shi_hua_qian_fx = TeXiaoKu.bo_ming(&"jn_shi_hua_zhi_tong", get_parent(), global_position, ti_chang() * 1.4,
			{"jiao": dang_qian_jiao})  # 批次27：本体层换序列帧贴图；目标石化裂纹反馈走旧键保留
	return true


func _fang_shi_hua() -> void:
	var neng := _shi_hua_neng
	_shi_hua_neng = null
	# 前摇瞳光收掉：释放生效特效已经在播，再叠一层前摇光就是「现在的+之前的」糊一块
	if _shi_hua_qian_fx != null:
		if is_instance_valid(_shi_hua_qian_fx) and _shi_hua_qian_fx.has_method("stop_vfx"):
			_shi_hua_qian_fx.call("stop_vfx")
		_shi_hua_qian_fx = null
	if neng == null:
		return
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var fang := Vector2.RIGHT.rotated(dang_qian_jiao)
	var ju := _zhuan_shu_zhi(neng, &"ban_jing", dang) * _shen_wei()
	var shi: float = _zhuan_shu_zhi(neng, &"chi_xu", dang) \
			* ZhangBen.tao_zhuang_kong_zhi_shi_chang_bei()  # 批次 42（冰渊之握接入点）：石化也是玩家施加的控制，时长吃套装加成
	var yuan_jiao := fang.angle()
	# 阶梯质变（2026-11-29 档3）：扇形半角 30°→45°（与施放判定同一口径）
	var ban_jiao := SHU_ZHI.SHI_HUA_BAN_JIAO + _zhuan_shu_zhi(neng, &"ban_jiao_kuo", dang)
	TeXiaoZengQiang.bo(&"zq_shi_hua_bo", get_parent(), global_position, ju * 1.2,
			{"jiao": yuan_jiao})  # 位图增强层：石化扇面波纹从玩家身上展开（程序特效打底）
	for mu in di_ren_lie():
		var cha := mu.global_position - global_position
		if cha.length() > ju:
			continue
		if absf(wrapf(cha.angle() - yuan_jiao, -PI, PI)) > deg_to_rad(ban_jiao):
			continue
		_kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——boss 免疫石化也照吃
		var shang_le := mu.has_method("jia_zhuang_tai") and bool(mu.call("jia_zhuang_tai", &"shi_hua", shi))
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
			mu.set("shi_hua_shou_shang_bei", 1.0 + _zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0)
			# v2 石化生效：目标身上灰白石化裂纹，尺寸随目标体长；批次 11：旧像素电光回退退役；
			# 生效特效带 mian_cd——0.6s 前摇后立刻生效，同 key 会被前摇特效的 CD 拦掉（石化核心反馈不能丢）
			TeXiaoKu.bo_ming_yuan_su(&"shi_hua_tong", get_parent(), mu.global_position,
					TeXiaoKu.ti_kuan(mu) * 1.2, {&"mian_cd": true})


func _shi_fang_ji_guan(neng: NengLi, dang: int) -> void:
	# 棘冠反甲：4 秒内反弹所受伤害 40%，反弹附毒晕 25%/次
	_ji_guan_sheng_yu = _zhuan_shu_zhi(neng, &"chi_xu", dang)
	_ji_guan_fan_bei = _zhuan_shu_zhi(neng, &"shu_zhi", dang) / 100.0
	_ji_guan_du = _zhuan_shu_zhi(neng, &"fu_shu_zhi", dang)
	# v2 棘冠反甲：荆棘环展开，直径随体长；批次 11：旧像素鳞闪回退退役
	# 批次 4（2026-11-30）：gen_sui 跟身——荆棘环跟着玩家游，不再钉死在施放位置
	TeXiaoKu.bo_ming(&"jn_ji_guan_fan_jia", get_parent(), global_position,
			ti_chang() * 1.4, {"chi_xu": _ji_guan_sheng_yu, "gen_sui": self})  # 批次27：本体层换序列帧贴图；受击触发反馈走旧键保留


func _geng_xin_zhuan_shu(delta: float) -> void:
	# G T1：专属主动持续效果 + 触发型被动节拍统一收口（每帧一次）
	_geng_xin_lei_bao(delta)
	_geng_xin_dian_wang(delta)
	_geng_xin_you_ling(delta)
	_geng_xin_kong_que(delta)
	_ci_chang_sheng_yu = maxf(0.0, _ci_chang_sheng_yu - delta)
	if _ci_chang_sheng_yu > 0.0:
		_geng_xin_ci_chang_la(delta)  # 帮吃：磁场把圈内的鱼和肉吸向嘴尖
	_geng_xin_tai_sui(delta)
	if _huan_feng_sheng_yu > 0.0:
		_geng_xin_huan_feng_la(delta)  # 帮吃：先卷这一帧的鱼和肉，再倒数
	_huan_feng_sheng_yu = maxf(0.0, _huan_feng_sheng_yu - delta)
	_ji_guan_sheng_yu = maxf(0.0, _ji_guan_sheng_yu - delta)
	_fang_dian_tun_chuang = maxf(0.0, _fang_dian_tun_chuang - delta)
	if not _ji_neng_tun_mian_jian.is_empty():
		for jian in _ji_neng_tun_mian_jian.keys():
			var sheng := float(_ji_neng_tun_mian_jian[jian]) - maxf(0.0, delta)
			if sheng <= 0.0:
				_ji_neng_tun_mian_jian.erase(jian)
			else:
				_ji_neng_tun_mian_jian[jian] = sheng
	if _fu_chong_sheng_yu > 0.0:
		# 真位移（#11）：沿锁定方向匀速俯冲，最后一帧只走剩余时间的量（总距离才准）
		var fu_bu := minf(delta, _fu_chong_sheng_yu)
		position += _fu_chong_fang * _fu_chong_su_du * fu_bu
		_xian_zhi_zai_di_tu_nei()
		_fu_chong_sheng_yu = maxf(0.0, _fu_chong_sheng_yu - delta)
		if _fu_chong_sheng_yu <= 0.0:
			_luo_di_fu_chong()
	if _shi_hua_qian_yao > 0.0:
		_shi_hua_qian_yao = maxf(0.0, _shi_hua_qian_yao - delta)
		# 前摇里玩家还能拧朝向提前瞄（站桩但朝向跟手）：瞳光跟着 dang_qian_jiao 转
		if _shi_hua_qian_fx != null and is_instance_valid(_shi_hua_qian_fx):
			_shi_hua_qian_fx.rotation = dang_qian_jiao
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
	# 近身即麻：每 1 秒给 1.5 身位内所有 NPC +15% 毒晕；
	# 帮吃（2026-11-28）：同一拍里，圈内的普通鱼被麻软撕下一块肉（3 秒免门槛整吞），吞得下的再被拖向嘴尖
	var neng := ZhangBen.zhao_bei_dong(&"jin_shen_ji_ma")
	if neng == null:
		return
	_jin_shen_ji_shi += delta
	if _jin_shen_ji_shi < SHU_ZHI.JIN_SHEN_JI_MA_MIAO:
		return
	_jin_shen_ji_shi -= SHU_ZHI.JIN_SHEN_JI_MA_MIAO
	# 帮吃成长（2026-11-29）：麻圈半径按当前层读（1.5→1.875→2.25 身位）
	var ban := neng.dang_zhi(&"ban_jing", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"jin_shen_ji_ma"), 1)) * _shen_wei()
	var du := ZhangBen.bei_dong_zhi(&"jin_shen_ji_ma")
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= ban:
			if mu.has_method("jia_du_yun"):
				mu.call("jia_du_yun", du, true)  # 船：毒晕条满后短失控，受抗性约束；批次 42：玩家施加
			_kong_fan_gu_ding_shang(mu)  # 批次31：控制类固定伤害——体型上限×0.2，无视敌人大小
	for mu in di_ren_lie():
		if global_position.distance_to(mu.global_position) <= ban and _bang_chi_si_rou(mu) and _tun_de_xia(mu):
			_la_xiang_zui(mu, zui_jian_dian(), JIN_SHEN_LA_SHEN_WEI * _shen_wei())


func _gong_sheng_hai_kui_ji(delta: float) -> void:
	# 共生海葵：每 4 秒对 3 身位内最近的敌人放毒雾：毒晕 20% + 每秒掉肉 0.1 级×3 秒
	var neng := ZhangBen.zhao_bei_dong(&"gong_sheng_hai_kui")
	if neng == null:
		return
	var jian_ge := neng.nei_bu_leng_que if neng.nei_bu_leng_que > 0.0 else SHU_ZHI.GONG_SHENG_HAI_KUI_JIAN_GE
	jian_ge *= _fan_wei_pin_lv_bei(&"gong_sheng_hai_kui", true)  # 批次31：范围类升级——触发间隔每级 ×0.8（被动按层数）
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
		mu.call("jia_du_yun", neng.dang_zhi(&"shu_zhi", 1), true)  # 批次 42：玩家施加的控制
	var shi := neng.dang_zhi(&"chi_xu", 1)
	if shi <= 0.0:
		shi = SHU_ZHI.GONG_SHENG_HAI_KUI_SHI_CHANG
	if mu.has_method("jia_qiang_suan"):
		mu.call("jia_qiang_suan", shi, neng.dang_zhi(&"fu_shu_zhi", 1), false)  # 毒雾的酸蚀不带「被咬 ×2」
	_kong_fan_gu_ding_shang(mu)  # 批次31：范围类固定伤害——体型上限×0.2，无视敌人大小
	# 共生毒雾毒洼反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), mu.global_position,
			TeXiaoKu.ti_kuan(mu) * 0.9, {"chi_xu": 1.0})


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
			TeXiaoKu.bo_ming_yuan_su(&"jn_dian_gan", get_parent(), global_position, ti_chang() * 1.1)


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
			ZhangBen.jia_jing_yan(shi_jian_jing_yan(
					int(round(float(wu.jing_yan) * (1.0 + ZhangBen.bei_dong_zhi(&"shi_fu_zhe"))))))
			# 食腐者（被动补全批）：吃到肉的经验粒流卷入口中
			if ZhangBen.bei_dong_zhi(&"shi_fu_zhe") > 0.0 and wu.ti_xing_liang > 0.0:
				TeXiaoKu.bo_bei_dong(&"shi_fu_zhe", self)
			# 体型恢复只认“肉”：鱼肉按自身携带的体型 ÷1.5 回血；植物 ti_xing_liang=0，只给经验
			if wu.ti_xing_liang > 0.0:
				# 太岁割肉（帮吃 2026-11-28）：诱饵肉自带「回本线」，至少长回割掉的量
				ZhangBen.hui_ti_xing(_xue_xing_hui(maxf(ZhangBen.chi_wu_hui_ti_xing(wu.chi_shi_ti_xing()), wu.bao_di_hui_ti_xing)))
				# 贪食回复（被动）：吃肉回体型时治疗花开（TASK-032）
				if ZhangBen.bei_dong_zhi(&"tan_shi_hui_fu") > 0.0:
					TeXiaoKu.bo_bei_dong(&"tan_shi_hui_fu", self)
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
		# 2026-11-28 修：以前只节流不查装备，没装夜叉帆的鱼高速转向也满屏闪紫环——没装就不播
		if ZhangBen.bei_dong_zhi(&"ye_cha_fan") > 0.0 and absf(cha) > 0.2 \
				and _bei_dong_aur_ma(&"ye_cha_fan", 1.2):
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
	# 无限世界（批次 3，2026-11-30）：祖海九宫只是「家」——四向外海随便游，
	# 活动范围 = 九宫向外扩 WAI_HAI_HUO_DONG_BAN_JING 的矩形，边距按体宽/体高各留半个鱼身。
	# 旧版夹死在九宫内 + 食物可达上限：植物在房间四边，夹在图里才吃得到；
	# 现在图外没有墙，植株可达性不再约束移动范围，外海随便逛。
	# 边界警告照新边界算「朝外」方向：3 秒最多一次——连续顶边不刷屏
	var yuan := position  # 钳制前的坐标：用来判断「这一帧是不是撞边了」
	var ban_kuan := maxf(30.0, ti_chang() * 0.5)
	var ban_gao := maxf(30.0, ti_gao() * 0.5)
	position.x = clampf(position.x, ban_kuan - WAI_HAI_HUO_DONG_BAN_JING,
			DI_TU_DA_XIAO.x - ban_kuan + WAI_HAI_HUO_DONG_BAN_JING)
	position.y = clampf(position.y, ban_gao - WAI_HAI_HUO_DONG_BAN_JING,
			DI_TU_DA_XIAO.y - ban_gao + WAI_HAI_HUO_DONG_BAN_JING)
	if yuan != position and Time.get_ticks_msec() >= _bian_jie_te_xiao_shi_jian:
		_bian_jie_te_xiao_shi_jian = Time.get_ticks_msec() + 3000
		TeXiaoKu.bian_jie(Vector2(signf(yuan.x - position.x), signf(yuan.y - position.y)))


func _on_zui_qu_entered(_qu: Area2D) -> void:
	# 闯进嘴圈：只管吃（收益的唯一入口）。比我大的进嘴圈直接无视——掉血归伤区管
	if _chong_zhuang_sheng_yu > 0.0:
		return  # 冲撞期间不整吞：撞击伤害由 _chong_zhuang 单独结算
	_chi_zui_bian()  # 立刻扫一遍；每帧的兜底扫描见 _process


func _chi_zui_bian() -> void:
	# 嘴圈里够大的鱼就吞：每帧扫一次，不只是 area_entered——
	# “把大鱼咬小再吃掉”时鱼一直在嘴圈里，不会再发第二次 area_entered
	# monitoring 关着时直接返回：get_overlapping_areas 在关侦测时会报引擎错
	if _chong_zhuang_sheng_yu > 0.0 or not zui_qu.monitoring:
		return
	for qu in zui_qu.get_overlapping_areas():
		var yu_npc := qu.get_parent() as YuNpc
		if yu_npc == null or not is_instance_valid(yu_npc) or yu_npc.si_le:
			continue
		if yu_npc.you_jun_sheng_yu > 0.0:
			continue  # 批次34：友军是自家阵营，贴进嘴圈也不许整吞
		if yu_npc.get("shi_boss") == true:
			continue  # 首领只能咬死，不能整吞（鲸鲨要打到残血才算击败）
		if yu_npc.get("yu_wang") == true:
			continue  # TASK-026：鱼王只能打到残血败退，禁止整吞
		if _tun_de_xia(yu_npc):
			_chi_diao(yu_npc)
			_tun_chi_maichong()  # 吞吃反馈：玩家轻弹一下
		elif _ke_ji_neng_tun(yu_npc) and (_fang_dian_tun_chuang > 0.0 and yu_npc.zai_kong_zhi()
				or float(_ji_neng_tun_mian_jian.get(yu_npc.get_instance_id(), 0.0)) > 0.0):
			# 帮吃（2026-11-28）：放电窗口里被电软的鱼 / 鬼火引路带进嘴的鱼，免门槛整吞
			ji_neng_tun(yu_npc)
	_ji_su_tie_shen_tun()


func _ji_su_tie_shen_tun() -> void:
	# 帮吃（2026-11-28）：极速突进贴身擦过的鱼——够门槛吞得下的，碰到鱼身直接吞，不用正好钻进嘴圈
	# 独立成函数：嘴圈关侦测（测试/演出）时也照常走，不受上面那个 return 影响
	if _su_du_sheng_yu <= 0.0 or _chong_zhuang_sheng_yu > 0.0:
		return
	for mu in di_ren_lie():
		if not _ke_ji_neng_tun(mu) or not _tun_de_xia(mu):
			continue
		if global_position.distance_to(mu.global_position) <= ti_chang() * 0.6 + ti_gao() * 0.5:
			ji_neng_tun(mu)

func _tun_de_xia(yu_npc: YuNpc) -> bool:
	# 吞噬门槛：我要比它大 10% 才吞得下；同体型/略大略小都吞不动（咬击带，TASK-012 兑现）
	# 专属被动可放大「有效体型」（吞天门类专属被动，默认 ×1 不变）
	return tixing * ZHUAN_SHU.wen(self, &"tun_men_kan", {"mu": yu_npc}) >= yu_npc.tixing * TUN_CHI_BEI_LV


func _ke_ji_neng_tun(mu) -> bool:
	# 技能帮吃的整吞资格：活着的普通鱼（首领/鱼王只能咬死，任何技能都不许整吞；机械船不参与）
	if mu == null or not is_instance_valid(mu) or not (mu is YuNpc):
		return false
	var yu_npc := mu as YuNpc
	return not yu_npc.si_le and not yu_npc.shi_boss and not yu_npc.yu_wang


func ji_neng_tun(yu_npc: YuNpc) -> void:
	# 技能帮吃的整吞（2026-11-28）：收益走同一条 _chi_diao（回体型/消化槽一个不少）
	# 批次 8（2026-12-01）用户反馈「吃的特效太卡」：吞食爆发整套退役，只留 1 帧闪白
	# （内置 CD 300ms 按「吃」归类，连吞时不狂闪；顿帧/微震一并去掉——那两下才是卡感的主体。
	#   批次 12（2026-12-02）：连咬零特效只收自动咬路径；技能吞是低频主动动作，闪白+鬼火重置口保留）
	# 批次 79（2026-12-09）用户再次反馈吃闪白卡顿：&"chi" 来源闪白全部退役（含质变节点档），
	# shan_bai_chong_zhi 口保留（鬼火接线仍在，只是不再触发任何白闪）
	_chi_diao(yu_npc)
	_tun_chi_maichong()
	_ji_neng_tun_mian_jian.erase(yu_npc.get_instance_id())  # 鱼已下肚：鬼火的免门槛登记顺手销掉


func shan_bai_chong_zhi() -> void:
	# 批次 8（2026-12-01）：吞食闪白改纯内置 CD 后，重置口 = 清「吃」来源的 CD 时间戳，
	# 下一次技能吞必闪（鬼火引路段开启 ye_deng_long_yu 仍从这里接线）
	VfxImpact.shan_bai_chong_zhi(&"chi")


func jia_ji_neng_tun_mian_jian(mu, miao: float) -> void:
	# 鬼火引路命中时登记：这条鱼 miao 秒内进嘴圈免门槛整吞（每帧在 _geng_xin_zhuan_shu 里倒数）
	if mu == null or not is_instance_valid(mu):
		return
	_ji_neng_tun_mian_jian[mu.get_instance_id()] = maxf(0.0, miao)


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
	fen = YING_YANG.jing_yan_cheng_shu(fen, yu_npc.ying_yang_zhi)
	# 埋点②：高营养鱼优先猎杀率（提案 6 节）——用半隐藏信号命中的鱼作分子
	ZhangBen.ji_mai_dian_tun(yu_npc.man_yang_pin or yu_npc._gao_ying_yang)
	yu_npc.bei_chi(false, self)  # 经验由消化槽结算；毒鱼会把毒传给吞它的人
	_bao_shi_chu_fa()  # 暴食连锁：吞下鱼就刷新加成窗口（经验走消化槽，加成先到手）
	# A7：吞一条回复自身上限 4% 的体型（再走 ÷1.5 恢复系数与贪食加成）
	# 2026-11-03 缺口 28 的「吃 NPC 鱼 +20%」仍保留：只加在吞鱼这一条上
	ZhangBen.hui_ti_xing(_xue_xing_hui(ZhangBen.chi_yu_hui_ti_xing(dui_fang_ti_xing) * CHI_YU_TI_XING_BEI))
	# B1/B2 战绩：吞噬数/击杀数/本局吞过的鱼种（首次吞噬新鱼种按鱼种 id 去重）
	var yu_zhong_bian: StringName = &""
	var yu_zhong_ming := ""
	if yu_npc.yu_zhong != null:
		yu_zhong_bian = yu_npc.yu_zhong.bian_hao
		yu_zhong_ming = str(yu_npc.yu_zhong.ming_zi)
	ZhangBen.ji_tun_chi(yu_zhong_bian, yu_zhong_ming)
	# 批次 39：吃鱼小概率掉珍珠——普通鱼 2%，精英（高营养/满营养）+4%，大鱼（体型 ≥ 玩家上限）+6%，
	# 再乘商店「珍珠嗅觉」加成。珍珠系统不在树（--script 纯逻辑测试）时静默跳过
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen != null:
		zhen.chi_yu_diao_luo(bool(yu_npc.man_yang_pin or yu_npc._gao_ying_yang),
				dui_fang_ti_xing >= ZhangBen.ti_xing_shang_xian())
	_lian_tun_ji_shu()  # 连吞狂热：每吞一条计数，短窗口连吞达标触发连锁狂热
	# 批次 40：连击计数（连续进食）+ 任务板「吃鱼」事件——未启用/不在树时静默跳过
	var lian_guan := get_node_or_null("/root/LianJi")
	if lian_guan != null:
		lian_guan.ji_yi_kou()
	var ren_wu_guan := get_node_or_null("/root/RenWuBan")
	if ren_wu_guan != null:
		ren_wu_guan.ji_chi_yu()
	# 批次 44：跨局成就/图鉴集齐实时检查（吞噬计数 + 海区集齐/九区通吃；不在树时静默跳过）
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		cun.ji_yu_zhong_tun_shi(yu_zhong_bian)
	# 批次 34 隐藏被动：吞噬轮回——击杀（整吞）回 15% 血 + 永久叠伤 +2%（无上限）
	# 叠伤计数挂玩家 meta（wen 的 yao_shang_bei 倍率读这里）；新 Yu 实例天然归零
	if ZhangBen.dang_qian_bei_dong_ceng(&"tun_shi_lun_hui") > 0:
		set_meta(&"tun_shi_die", float(get_meta(&"tun_shi_die", 0.0)) + 0.02)
		ZhangBen.hui_ti_xing(ZhangBen.ti_xing_shang_xian() * 0.15)
		if TeXiaoKu.bo_bei_dong(&"tun_shi_lun_hui", self) == null:
			# 批次 35：击杀触发短播专属图集（轮回涡纹，播完即毁）
			TeXiaoKu.bo_ming(&"jn_tun_shi_lun_hui", get_parent(), global_position, ti_chang() * 1.1)
	if fen > 0 or neng != null:
		# 批次 72：入槽即锁开局隐藏倍率（按吞下时刻判，结算时经锁存参数走，不双乘）
		_xiao_hua.append({"fen": fen, "sheng_yu": XIAO_HUA_SHI_CHANG, "neng": neng,
				"kai_ju_bei": _kai_ju_jia_cheng_bei()})
	YinXiang.fang(&"tun_xia")  # F2 吞噬成功音：反馈要跟嘴合上，等消化到账再响就晚了


func ke_yao_mu_biao(mu_biao: Node2D) -> bool:
	# 首领门槛：首艘机械船门槛等级（Lv.6）前普通咬击无效（专属直伤不在此列，
	# 避免低等级靠直伤磨死鲸鲨/机械船）；沿用三次遭遇的最低门槛
	if mu_biao == null:
		return false
	return not (mu_biao.get("shi_boss") == true and ZhangBen.deng_ji < ZhangBen.CHUAN_DENG_JI_MEN_JIAN[0])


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
	# 手动冷却中/冲撞中/失控 → 直接拒绝；空挥由 _chang_shi_yao_ji 返回 false 且不进冷却
	# 返回 true 表示真的咬中（按钮侧只看返回值，不重复结算伤害）
	if _shou_dong_leng_que > 0.0 or _chong_zhuang_sheng_yu > 0.0 \
			or ZhangBen.zai_kong_zhi():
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
		if _lian_tun_sheng_yu > 0.0:
			jian_ge *= SHU_ZHI.LIAN_TUN_JIA_SU  # 连吞狂热：攻速再翻倍（可与狂暴撕咬叠加）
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
			pass  # 批次 4 定时隐身：整吞对象必然比自己小（吞得下），不再消耗潜伏/破隐
			if shou_dong:
				_bo_shou_dong_ming_zhong(yu_mu, bu)  # 整吞也在吞下前播一次手动命中特效
			_chi_diao(yu_mu)
			_tun_chi_maichong()
			if ZhangBen.bei_dong_zhi(&"da_wei_wang") > 0.0:
				TeXiaoKu.bo_bei_dong(&"da_wei_wang", self)  # 大胃王：整吞后腹部消化热浪（被动补全批）
			return true  # 整吞不给普通咬伤经验：经验已按鱼种分值走消化槽
	# A2：普通咬击 = 对方当前体型 3%；机器船拿不到鱼体型，沿用旧公式（船战节奏不动）
	# A4：咬中鱼/首领的致命区 = ×3；机器船玻璃舱的 ×3 在 JiQiChuan 内部结算，不能叠两次
	var shang_hai := ZhanDou.yao_ji_shang_hai(tixing, mu_ti_xing, zui_ba) if shi_yu \
			else ZhanDou.jiu_yao_ji_shang_hai(tixing, zui_ba)
	if bu == "zhi_ming" and shi_yu:
		shang_hai = ZhanDou.zhi_ming_shang_hai(tixing, mu_ti_xing, zui_ba)
	if _qian_fu_zhun_bei and ZhangBen.zhuang_lei(&"qian_fu_tu_xi"):
		# 潜伏下一口（批次 4 定时隐身）：只有咬到「比自己大的鱼」才吃 ×2 并破隐；
		# 咬小鱼照常结算但倍率不消耗、不破隐（倍率留给下一个大的），持续到期自动现形
		if mu_ti_xing > tixing:
			shang_hai *= ZhangBen.zhao_zhu_dong(&"qian_fu_tu_xi").shu_zhi
			_jie_chu_yin_shen()
	if _kuang_bao_sheng_yu > 0.0:
		shang_hai *= _kuang_bao_bei_lv  # 狂暴撕咬：窗口内每一口都按倍率结算
	if _bao_shi_sheng_yu > 0.0:
		shang_hai *= _bao_shi_bei_lv  # 暴食连锁：刚吞完鱼的下一口加倍
	shang_hai *= _ruo_dian_bei(mu_biao)  # 弱点洞察：只对锁定目标加伤
	var bei_ci_bei := _bei_ci_bei(mu_biao)  # 背刺直觉：咬到目标背后才加成
	shang_hai *= bei_ci_bei
	if bei_ci_bei > 1.0:
		TeXiaoKu.bo_bei_dong(&"bei_ci_zhi_jue", self, mu_biao)  # 背刺命中：目标身上白色刺青+暴击星芒（被动补全批）
		# 批次 12（2026-12-02）用户实测「连咬一直闪」：连咬零特效——自动咬路径的 da_ji 打击感整删，只有手动攻击保留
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
	# 帮吃（2026-11-28）：弱点洞察锁定的目标，每咬中一口额外撕下一块肉——边咬边掉肉，咬完就地捡
	if _ruo_dian_sheng_yu > 0.0 and (mu_biao == _ruo_dian_mu_biao or _ruo_dian_mu_biao_lie.has(mu_biao)) \
			and _ke_ji_neng_tun(mu_biao):
		mu_biao.call("diao_rou", 1, 0.5)
		TeXiaoKu.bo_ming(&"si_lie_rou_kuai", get_parent(), mu_biao.global_position,
				TeXiaoKu.ti_kuan(mu_biao) * 0.6)
	if shou_dong:
		_bo_shou_dong_ming_zhong(mu_biao, bu)  # 手动攻击命中才播像素命中特效
	# 2026-11-09 专属技模块：命中事件（吸血/上状态类被动在此结算）
	ZHUAN_SHU.shi_jian(self, &"yao_zhong", {"mu": mu_biao, "bu": bu, "shang_hai": shang_hai})
	_yao_ji_lian_dong(mu_biao, shang_hai)  # 咬击落定后的被动联动：毒腺上毒 / 撕裂齿掉肉
	# TASK-026 咬伤经验：必须放在全部联动之后，读目标最终体型——撕裂齿/腐肉诱饵额外掉的肉也算
	if shi_yu:
		_ji_suan_yao_shang_jing_yan(mu_biao as YuNpc, mu_ti_xing)
		# 咬中后 0.6 秒内，同一目标蹭到我的接触伤害 ×0.2：给“咬住再贴身”留缓冲，不双倍惩罚
		if mu_biao != null and is_instance_valid(mu_biao) and mu_biao.get("si_le") != true:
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
	# 手动命中爆点（批次 11：旧像素火花回退退役，全走 v2 反馈库；ming_zhong 自带 1.5s 内置 CD）
	TeXiaoKu.bo_fan_kui(&"ming_zhong", gen, wei, mu_biao, 1.0, {"shi_zhe": self})
	if bu == "zhi_ming" and mu_biao is YuNpc:
		TeXiaoKu.bo_fan_kui(&"zhi_ming", gen, wei, mu_biao, 1.0, {"shi_zhe": self})  # 金色暴击爆点
		TeXiaoKu.bo_fan_kui(&"zhi_ming_shu", gen, wei, mu_biao)  # CRIT! 数字浮在致命区上方
		# 打击感中枢 1 档（2026-11-28）：致命区暴击那一下 2 帧顿帧 + 1 帧反色闪 + 朝目标的阻尼微震
		VfxImpact.da_ji(self, 1, wei - global_position, &"chi")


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
		ZhangBen.jia_jing_yan(shi_jian_jing_yan(zheng))


func _kai_ju_jia_cheng_bei() -> float:
	# 批次 72 需求6：局内时钟 0~60s 内 = ×1.5，之后 ×1.0（隐藏福利，无提示）
	return KAI_JU_YIN_CANG_JIA_CHENG if ZhangBen.ju_nei_shi_jian < KAI_JU_JIA_CHENG_MIAO else 1.0


func shi_jian_jing_yan(fen: int, kai_ju_bei := 0.0) -> int:
	# 批次 36：随机事件经验倍率统一出口（污染水域 ×2 等，结束还原 1.0）——
	# 消化/吃食/咬伤三条经验入口全走这里，单一口径便于测试与还原
	# 批次 72：开局隐藏发育倍率——kai_ju_bei > 0 = 消化槽传来的「吞下时刻锁存倍率」；
	# 缺省 0 = 实时查钟（咬伤等即时线天然正确），防止 59s 吞的鱼在 61s 结算时静默丢 buff
	var bei := shi_jian_jing_yan_bei * (kai_ju_bei if kai_ju_bei > 0.0 else _kai_ju_jia_cheng_bei())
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
			TeXiaoKu.bo_bei_dong(&"du_xian", self, yu_npc)
	# 撕裂齿：咬中撕下肉块（块数 = 主值四舍五入：2/3/3——每块肉带 咬伤÷块数 的体型）
	var lie_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"si_lie_chi")
	if lie_ceng > 0:
		var lie_neng := ZhangBen.zhao_bei_dong(&"si_lie_chi")
		if lie_neng != null:
			var kuai := int(round(lie_neng.ceng_shu_zhi(lie_ceng)))
			yu_npc.diao_rou(kuai, shang_hai / maxf(float(kuai), 1.0))
			# 撕裂齿（被动专属）：目标身上齿痕撕扯特效（新库 si_lie_chi）
			TeXiaoKu.bo_bei_dong(&"si_lie_chi", self, yu_npc)
	# 雷眼锁定（帮吃 2026-11-28）：被锁定的普通鱼每口多撕一块肉（3 秒免门槛整吞）——雷眼指哪口，哪口就掉肉
	# 帮吃成长（2026-11-29）：撕肉直扣按当前层读（0.5→0.75→1.0）
	if yu_npc.get_instance_id() == int(get_meta(&"zs_lei_yan_suo_ding_mu", 0)):
		var lei_yan_neng := ZhangBen.zhao_bei_dong(&"lei_yan_suo_ding")
		var lei_kou := BANG_CHI_SI_ROU_SHANG if lei_yan_neng == null \
				else lei_yan_neng.dang_zhi(&"si_rou_shang", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"lei_yan_suo_ding"), 1))
		_bang_chi_si_rou(yu_npc, lei_kou)
	# 腐肉诱饵：咬中的鱼额外掉一块“发光肉”，把周围的鱼引过去抢食
	# 与撕裂齿分开算：这一块是诱饵，不是伤害折算；时长/半径都从能力表读
	var fu_ceng := ZhangBen.dang_qian_bei_dong_ceng(&"fu_rou_you_er")
	if fu_ceng > 0:
		var fu_neng := ZhangBen.zhao_bei_dong(&"fu_rou_you_er")
		if fu_neng != null:
			yu_npc.diao_rou(1, maxf(0.1, shang_hai * 0.5), fu_neng.ceng_shu_zhi(fu_ceng), fu_neng.ban_jing)
			TeXiaoKu.bo_bei_dong(&"fu_rou_you_er", self, yu_npc)  # 腐肉诱饵：目标身上腐气托肉+引诱波纹（被动补全批）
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
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), mu_biao.global_position,
				TeXiaoKu.ti_kuan(mu_biao) * 0.8, {"chi_xu": 0.8})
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
		mu_biao.call("jia_du_yun", jin.dang_zhi(&"fu_shu_zhi", 1), true)  # 批次 42：玩家施加


func _geng_xin_beidong_aur(_delta: float) -> void:
	# 被动常驻光环脉冲（TASK-032）：按节流间隔重播循环特效，窗口由资源表 chi_xu 收
	# 肾上腺：低血加速生效期间，血红速度线每 1.5 秒亮一波
	if _shen_shang_xian_jia_su() > 0.0 and _bei_dong_aur_ma(&"shen_shang_xian", 1.5):
		# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_shen_shang_xian 资源与注册保留
		TeXiaoKu.bo_dan_guang_huan(self, &"shen_shang_xian", 2.1)
	# 隐匿气息：装备即有暗灰蓝薄雾贴身，每 4 秒续一轮（资源 2.8 秒窗口）
	if ZhangBen.bei_dong_zhi(&"yin_ni_qi_xi") > 0.0 and _bei_dong_aur_ma(&"yin_ni_qi_xi", 4.0):
		# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_yin_ni_qi_xi 资源与注册保留
		TeXiaoKu.bo_dan_guang_huan(self, &"yin_ni_qi_xi", 4.6)
	# 灵敏尾鳍（被动补全批）：游动时青色流线尾迹，每 2.6 秒续一轮（资源 2.5 秒循环窗口）；站着不播
	if ZhangBen.bei_dong_zhi(&"ling_min_wei_qi") > 0.0 and fang_xiang != Vector2.ZERO \
			and _bei_dong_aur_ma(&"ling_min_wei_qi", 2.6):
		# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_ling_min_wei_qi 资源与注册保留
		TeXiaoKu.bo_dan_guang_huan(self, &"ling_min_wei_qi", 3.2)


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
	var jia := ZhangBen.bei_dong_zhi(&"shen_shang_xian")
	if jia <= 0.0:
		return 0.0
	return jia if tixing <= ZhangBen.ti_xing_shang_xian() * 0.3 else 0.0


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
		# 电感受器（被动专属，批次 11：旧像素电杆回退退役；bei_dong 统一内置 CD 走 CD_BIAO 短 CD）
		TeXiaoKu.bo_bei_dong(&"dian_gan_shou_qi", self)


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
	TeXiaoKu.bo_bei_dong(&"bao_shi_lian_suo", self)  # 暴食连锁（被动专属）：身体上的连锁锁链特效


func _lian_tun_ji_shu() -> void:
	# 连吞狂热（2026-11-29 阶梯质变·爽感批次 1）：连吞窗口内计数，达标触发连锁狂热
	if _lian_tun_ji_shi > 0.0:
		_lian_tun_shu += 1
	else:
		_lian_tun_shu = 1  # 窗口已断：从这一条重新数
	_lian_tun_ji_shi = SHU_ZHI.LIAN_TUN_CHUANG_KOU
	if _lian_tun_shu >= SHU_ZHI.LIAN_TUN_MU_BIAO:
		_lian_tun_bao_fa()
		_lian_tun_shu = 0  # 触发后重新数：窗口内继续吞可再次触发


func _lian_tun_bao_fa() -> void:
	# 连锁狂热：咬速翻倍 3 秒 + 身边吞得下的鱼全被吸向嘴边 + 金字 COMBO + 1 帧闪白
	# 批次 8（2026-12-01）：吞食爆发特效退役（用户反馈太卡），COMBO 字样与吸附保留
	_lian_tun_sheng_yu = SHU_ZHI.LIAN_TUN_KUANG_RE_SHI_CHANG
	TeXiaoKu.lian_suo()
	# 批次 79（2026-12-09）：质变节点吃闪白一并退役（用户反馈卡顿），COMBO 字样与吸附保留
	var xi := SHU_ZHI.LIAN_TUN_XI_SHEN * _shen_wei()
	for mu in di_ren_lie():
		if not (mu is YuNpc) or mu.get("si_le") == true:
			continue
		if mu.get("jiao_xue_wu_shi") == true:
			continue  # 教学鱼（稻草人/教学预排布）是保险丝，连锁收割不许把它拽进嘴
		if global_position.distance_to(mu.global_position) > xi:
			continue
		if _tun_de_xia(mu):
			_la_xiang_zui(mu, zui_jian_dian(), xi)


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
		if float(mu.get("you_jun_sheng_yu") or 0.0) > 0.0:
			continue  # 批次34：友军是玩家阵营，咬击不选它（自动咬/手动咬都走这里）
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
			jie_chu *= yu_npc.peng_zhuang_shang_bei()  # 批次 37：倍率出口开到实例（乌贼覆写中档 9%）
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
		TeXiaoKu.bo_bei_dong(&"ruan_lin", self)  # 软鳞卸力：身上柔粉胶质波纹（被动补全批）
	# B2「差一点」：这一口会致死时，先记下击杀者与反杀口数（玩家当前体型是死亡前的值）
	if lai_yuan != null and is_instance_valid(lai_yuan) \
			and ZhangBen.dang_qian_ti_xing > 0.0 and shang_hai >= ZhangBen.dang_qian_ti_xing:
		ZhangBen.ji_lu_sha_shou(lai_yuan, ZhangBen.dang_qian_ti_xing)
	wudi = true
	modulate = Color(1.0, 0.4, 0.4)  # 闪红示警
	TeXiaoKu.bo_fan_kui(&"shou_ji", get_parent(), global_position, self)  # v2 受击红闪，随自身体型
	wudi_dingshi.start()
	YinXiang.fang(&"shou_shang")  # 受伤音：闪红和声音同一帧，反馈才对得上
	ZhangBen.shou_shang(shang_hai, lai_yuan)  # 账本扣血 → ti_xing_bian_hua → 平滑缩小；归零时账本广播 si_wang（批次 68：带来源，死亡定格凶手）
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
		# 裂空步（被动）：原位紫隙撕开 + 侧移闪现流光（TASK-032）；批次 11：旧像素闪身回退退役
		if TeXiaoKu.bo_bei_dong(&"lie_kong_bu", self) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_ni_liu", get_parent(), global_position, ti_chang() * 0.9)
		return
	# G T1 被动：幽灵船骸——25% 概率虚化穿身免掉这一口；内部 CD 4 秒
	# 只认鱼咬：船炮/炸弹不是“被咬”，不能靠虚化白免
	var you := ZhangBen.zhao_bei_dong(&"you_ling_chuan_hai")
	if you != null and lai_yuan is YuNpc \
			and nei_bu_leng_que_sheng(&"you_ling_chuan_hai") <= 0.0 \
			and randf() * 100.0 < ZhangBen.bei_dong_zhi(&"you_ling_chuan_hai"):
		_dong_nei_bu_leng_que(&"you_ling_chuan_hai", you.nei_bu_leng_que)
		# 幽灵船骸（被动）：船骸肋骨剪影穿身免伤（TASK-032）；批次 11：旧像素闪身回退退役
		if TeXiaoKu.bo_bei_dong(&"you_ling_chuan_hai", self) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_ni_liu", get_parent(), global_position, ti_chang() * 0.9)
		return
	# G T1 被动：破甲龙鳞——咬我的比我大，这一口再 -10%
	var po := ZhangBen.zhao_bei_dong(&"po_jia_long_lin")
	# 2026-11-28 修：层数为 0（存档恢复丢弃）不算装备，减伤和鳞光都不出
	if po != null and ZhangBen.dang_qian_bei_dong_ceng(&"po_jia_long_lin") > 0 and lai_yuan is YuNpc:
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
		# 锈鳞（被动专属）：新库特效挂在攻击者身上（批次 11：旧像素电圈回退退役；
		# bei_dong 被 1.5s CD 拦时不再坠到旧库刷屏——连咬触发最多 1.5s 亮一次）
		if TeXiaoKu.bo_bei_dong(&"xiu_lin", self, lai_yuan) == null:
			TeXiaoKu.bo_ming_yuan_su(&"jn_dian_gan", get_parent(), dian_wei,
					TeXiaoKu.ti_kuan(lai_yuan) * 0.8)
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
		# 壳被咬中亮一圈（批次 11：旧像素壳回退退役；走统一内置 CD，连咬只 1.5s 亮一次）
		TeXiaoKu.bo_ming_yuan_su(&"jn_ying_ke", get_parent(), global_position, ti_chang() * 0.9)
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
		# 帮吃（2026-11-28）：反咬一口——攻击者是普通鱼时直接撕一块肉（3 秒免门槛整吞）+ 直伤
		# 帮吃成长（2026-11-29）：反咬直伤按当前层读（0.5→0.75→1.0）
		if _bang_chi_si_rou(lai_yuan):
			lai_yuan.shou_zhi_jie_shang(maxf(0.0, she.dang_zhi(&"fan_yao_shang", maxi(ZhangBen.dang_qian_bei_dong_ceng(&"she_fa_pen_du"), 1))))
		var du_wei: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else global_position
		# 批次 11：旧像素毒雾回退退役；毒洼走统一内置 CD
		TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), du_wei,
				TeXiaoKu.ti_kuan(lai_yuan) * 0.9, {"chi_xu": 0.8})
	# 毒棘护体：被动层数从账本读，数值从能力表读；咬我的人叠毒晕条
	# 反毒放在扣血之前：即使这一口把我咬死，对方也得中毒（高风险食物的定位）
	var ceng := ZhangBen.dang_qian_bei_dong_ceng(&"du_ji_hu_ti")
	if ceng > 0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan.has_method("jia_du_yun"):
		var neng := _zhao_bei_dong(&"du_ji_hu_ti")
		if neng != null:
			lai_yuan.jia_du_yun(neng.ceng_shu_zhi(ceng))
			var du_wei2: Vector2 = lai_yuan.global_position if lai_yuan is Node2D else global_position
			# 毒棘护体（被动）：毒荆棘在攻击者身上炸开（TASK-032）；批次 11：旧像素毒雾回退退役
			if TeXiaoKu.bo_bei_dong(&"du_ji_hu_ti", self, lai_yuan) == null:
				TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), du_wei2,
						TeXiaoKu.ti_kuan(lai_yuan) * 0.8, {"chi_xu": 0.8})
	# 硬鳞反击：这一口的部分伤害弹回攻击者（20/25/30%）
	# 反伤也走 shou_dao_yao_ji：NPC 那边会闪红记仇——“打了反而更凶”是设计的一部分
	var fan := ZhangBen.bei_dong_zhi(&"ying_lin_fan_ji")
	if fan > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != self and lai_yuan.has_method("shou_dao_yao_ji"):
		lai_yuan.shou_dao_yao_ji(shang_hai * fan, self)
		# 硬鳞反击（被动）：钢鳞弧排闪光 + 反击弧甩回（TASK-032）；批次 11：旧像素弹片回退退役
		if TeXiaoKu.bo_bei_dong(&"ying_lin_fan_ji", self) == null:
			TeXiaoKu.bo_fan_kui(&"fan_shang", get_parent(), global_position, null,
					1.0, {"shi_zhe": self})
	# G T1 被动：棘冠反甲——窗口期内反弹所受伤害 40%，反弹带毒晕 25%/次；
	# 帮吃（2026-11-28）：窗口内咬你的普通鱼被冠棘刺掉一块肉（3 秒免门槛整吞）
	if _ji_guan_sheng_yu > 0.0 and lai_yuan != null and is_instance_valid(lai_yuan) \
			and lai_yuan != self and lai_yuan.has_method("shou_dao_yao_ji"):
		lai_yuan.shou_dao_yao_ji(shang_hai * _ji_guan_fan_bei, self)
		if lai_yuan.has_method("jia_du_yun"):
			lai_yuan.jia_du_yun(_ji_guan_du)
		# 帮吃成长（2026-11-29）：冠棘撕肉直扣按当前档读（0.5→0.75→1.0）
		var ji_guan_neng := ZhangBen.zhao_zhu_dong(&"ji_guan_fan_jia")
		var ji_kou := BANG_CHI_SI_ROU_SHANG if ji_guan_neng == null \
				else ji_guan_neng.dang_zhi(&"si_rou_shang", maxi(ZhangBen.dang_qian_zhu_dong_dang(&"ji_guan_fan_jia"), 1))
		_bang_chi_si_rou(lai_yuan, ji_kou)
		# 批次 11：旧像素鳞闪回退退役；ji_guan 走统一内置 CD（连咬触发 1.5s 亮一次）
		TeXiaoKu.bo_ming_yuan_su(&"ji_guan", get_parent(), global_position,
				ti_chang() * 1.2, {"chi_xu": 0.8})
	# G T1 被动：亡灵骨躯——这一口本来会致死时改成掉 3 级体型，每局 2 次
	# 只认鱼咬（船炮不是“致命区被咬”）；判定放在所有减伤之后，按最终伤害算，转换后至少留 1 级
	var wang := ZhangBen.zhao_bei_dong(&"wang_ling_gu_qu")
	if wang != null and lai_yuan is YuNpc \
			and shang_hai >= ZhangBen.dang_qian_ti_xing and hai_neng_yong_mei_ju(wang):
		_ji_mei_ju_yong_ci(wang.bian_hao)
		shang_hai = clampf(wang.dang_zhi(&"shu_zhi", 1), 0.0, maxf(0.0, ZhangBen.dang_qian_ti_xing - 1.0))
		# 亡灵骨躯（被动）：骨白骨架重组成形 + 幽蓝魂环（TASK-032）；批次 11：旧像素鳞片回退退役
		if TeXiaoKu.bo_bei_dong(&"wang_ling_gu_qu", self) == null:
			TeXiaoKu.bo_fan_kui(&"si_wang", get_parent(), global_position, null,
					1.0, {"shi_zhe": self})
	# 2026-11-09 专属技模块：受击结算的两道钩子——
	# 1) shou_shang_bei：专属被动的受击减伤/增伤倍率（默认 ×1，旧数值完全不变）
	# 2) bei_yao：闪避类被动可整口吃掉（返回 true = 这一口免伤，模块自己播特效/扣次数）
	shang_hai *= ZHUAN_SHU.wen(self, &"shou_shang_bei",
			{"lai_yuan": lai_yuan, "shang_hai": shang_hai, "bu": _bu})
	if ZHUAN_SHU.shi_jian(self, &"bei_yao",
			{"lai_yuan": lai_yuan, "shang_hai": shang_hai, "bu": _bu}):
		return  # 批次 4 定时隐身：受伤不再破隐，隐身只到时间或咬大鱼为止
	# 批次 34 隐藏被动：空间裂隙——受击 20% 撕开空间瞬移 150px，并把这一击 ×1.5 反弹给攻击者
	var lie_xi := ZhangBen.zhao_bei_dong(&"kong_jian_lie_xi")
	if lie_xi != null and shang_hai > 0.0 and randf() * 100.0 < lie_xi.shu_zhi:
		var chao_lie := -_chao_xiang_fang()
		if lai_yuan is Node2D and is_instance_valid(lai_yuan):
			chao_lie = global_position - (lai_yuan as Node2D).global_position
		if chao_lie.length_squared() < 1.0:
			chao_lie = -_chao_xiang_fang()
		position += chao_lie.normalized() * 150.0
		_xian_zhi_zai_di_tu_nei()
		# 批次 35：瞬移触发改播专属图集（裂隙撕开扩大，播完即毁）；kuan/jiao 保持批次 34 口径
		TeXiaoKu.bo_ming(&"jn_kong_jian_lie_xi", get_parent(), global_position,
				150.0, {"jiao": chao_lie.angle()})
		if lai_yuan != null and is_instance_valid(lai_yuan) and lai_yuan != self \
				and lai_yuan.has_method("shou_dao_yao_ji"):
			lai_yuan.shou_dao_yao_ji(shang_hai * 1.5, self)
	# 批次 34 隐藏被动：不死玄龟——致命伤免死 + 回满血，冷却 30 秒（HUD 小提示）
	# 判定放在所有减伤/反伤之后：按「本来会死的那一击」算，免死后这一口按 0 伤害落地
	var xuan_gui := ZhangBen.zhao_bei_dong(&"bu_si_xuan_gui")
	if xuan_gui != null and shang_hai >= ZhangBen.dang_qian_ti_xing \
			and nei_bu_leng_que_sheng(&"bu_si_xuan_gui") <= 0.0:
		_dong_nei_bu_leng_que(&"bu_si_xuan_gui", maxf(30.0, xuan_gui.nei_bu_leng_que))
		shang_hai = 0.0
		ZhangBen.hui_ti_xing(ZhangBen.ti_xing_shang_xian())
		if TeXiaoKu.bo_bei_dong(&"bu_si_xuan_gui", self) == null:
			# 批次 35：免死触发播专属图集（龟甲纹播一轮，播完即毁）
			TeXiaoKu.bo_ming(&"jn_bu_si_xuan_gui", get_parent(), global_position, ti_chang() * 1.6)
		var chang_jing_gui := get_tree().current_scene
		if chang_jing_gui != null and chang_jing_gui.has_method("_xian_shi_xiao_xi"):
			chang_jing_gui.call("_xian_shi_xiao_xi", "不死玄龟：致命伤挡下，回满血（30 秒冷却）")
	_shoushang(shang_hai, lai_yuan)


func jia_dian_ma(liang: float) -> void:
	# 被电鳗电到：只记进账本（玩家不自己存控制条，HUD 与失控判定都读账本）
	ZhangBen.jia_dian_ma(liang)
	# 被电反馈（批次 11：旧像素电圈回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_fang_dian", get_parent(), global_position,
			ti_chang() * 0.8)


func jia_du_yun(liang: float) -> void:
	# 被蓑鲉毒到（被它咬）：同样记进账本
	ZhangBen.jia_du_yun(liang)
	# 被毒反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), global_position,
			ti_chang() * 0.8, {"chi_xu": 0.6})


func chi_du_yu(liang: float) -> void:
	# 吃毒鱼（吞下带毒鱼种）：走递减入口——8 秒内连吃收益 ×0.7/0.4/0.3；被咬仍走 jia_du_yun
	ZhangBen.jia_du_yun_chi_du_yu(liang)
	# 吃毒鱼反馈（批次 11：旧像素毒雾回退退役；走统一内置 CD）
	TeXiaoKu.bo_ming_yuan_su(&"jn_du_puddle", get_parent(), global_position,
			ti_chang() * 0.8, {"chi_xu": 0.6})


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


func bei_chan_wo(miao: float) -> void:
	# 批次 37：被大王乌贼触手缠握——速度压制窗口（计时自走；掉血与挣脱判定在乌贼侧）
	chan_wo_sheng_yu = maxf(chan_wo_sheng_yu, miao)


func jia_dian_mai_chong_ji(miao: float) -> void:
	# 电磁脉冲冷却压制唯一入口（第五艘·猎杀舰，批次 30）：窗口内主动技能冷却半速倒数
	#（= 出招冷却时间 ×2）；取更长剩余时间，不叠加相乘
	if miao <= 0.0:
		return
	dian_mai_chong_ji_sheng_yu = maxf(dian_mai_chong_ji_sheng_yu, miao)


func diao_rou(shu: int, mei_kuai_ti_xing := MEI_KUAI_ROU_TI_XING) -> void:
	# 掉鱼肉：往四周随机方向弹出去，避免和受伤者叠在一起被秒吃
	for i in range(shu):
		var rou: RouKuai = ROU_KUAI_CHANGJING.instantiate()
		rou.ti_xing_liang = mei_kuai_ti_xing  # 每块肉携带的体型量：吃回来时 ÷1.5
		var jiao := randf_range(0.0, TAU)
		rou.position = position + Vector2(cos(jiao), sin(jiao)) * randf_range(46.0, 58.0)
		rou.position.x = clampf(rou.position.x, 40.0 - WAI_HAI_HUO_DONG_BAN_JING, DI_TU_DA_XIAO.x - 40.0 + WAI_HAI_HUO_DONG_BAN_JING)
		rou.position.y = clampf(rou.position.y, 40.0 - WAI_HAI_HUO_DONG_BAN_JING, DI_TU_DA_XIAO.y - 40.0 + WAI_HAI_HUO_DONG_BAN_JING)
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
	if _si_wang_zhong:
		return  # 已经死过：不重复播演出/切场景
	_si_wang_zhong = true
	# 被吃掉：进化形态先播 bei_chi（收缩旋转消失），让"被吞"这一口看得见
	var rig := get_node_or_null("YuRig")
	if rig != null and rig.zai_bo():
		rig.bo_bei_chi()
		await get_tree().create_timer(0.55).timeout
	# 批次 38 无尽死亡 = 真正结局：不切结算页（沉没演出照播），
	# 无尽终局画面（统计 + 最高层数）由 WuJinChao 盖层，结算页由终局画面的「查看结算」再切
	if ZhangBen.wu_jin_zhong:
		return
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
	# 先杀上一轮 tween：濒死后死亡会连播两次脉冲——旧 tween 的 rong/ceng 已随层释放，
	# 不 kill 的话它会快进到收尾回调，捕获的 ceng 已释放 → "Lambda capture was freed"
	if _bin_si_tui != null and _bin_si_tui.is_valid():
		_bin_si_tui.kill()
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
	_bin_si_tui = create_tween()
	for i in range(10):  # (0.25 亮 + 0.25 暗) × 10 = 5 秒，与账本窗口同步
		_bin_si_tui.tween_property(rong, "modulate:a", 0.5, 0.25)
		_bin_si_tui.tween_property(rong, "modulate:a", 0.0, 0.25)
	# 捕获走 WeakRef：层被提前释放时回调也不会抓着已释放对象报 capture freed
	var ruan: WeakRef = weakref(ceng)
	_bin_si_tui.tween_callback(func() -> void:
		var zhu = ruan.get_ref()
		if zhu != null and is_instance_valid(zhu):
			zhu.queue_free()
		_bin_si_ceng = null)


func _tun_chi_maichong() -> void:
	# 吞吃瞬间脉冲：链式两段——先快速弹大 8%，再回弹到真实体型（每次都以 tixing 收尾，不漂移）
	var rig := get_node_or_null("YuRig")
	if rig != null:
		rig.bo_chi()  # 进化形态：吞下一口播一次 ken_shi 咬合
	var tween := create_tween()
	tween.tween_property(self, "scale", _ti_xing_vector() * 1.08, 0.08)
	tween.tween_property(self, "scale", _ti_xing_vector(), 0.12)
