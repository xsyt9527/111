extends Node2D
# 批次 36（2026-12-04）污染水域实体：随机事件「wu_ran_shui_yu」的毒雾区
# 以玩家为中心生成后固定不动；玩家在圈内每秒掉 1% 体型上限，
# 但圈内吃鱼/咬击/消化经验全部 ×2——风险换收益。
# 结算纪律：经验倍率走玩家身上的标记（wan.shi_jian_jing_yan_bei），事件收口统一还原 1.0。

const BAN_JING := 380.0    # 毒雾圈半径（像素）
const DU_SHANG_BI := 0.01  # 每秒掉 1% 体型上限
const JING_YAN_BEI := 2.0  # 圈内经验倍率
var wan_jia: Yu = null     # 玩家（判定进出 + 挂经验倍率标记）
var zai_qu_nei := false    # 玩家当前是否在圈内
var _mai_chong := 0.0      # 脉动时钟（只做表现）


func _process(delta: float) -> void:
	jie_suan_yi_zhen(minf(delta, 0.25))


func jie_suan_yi_zhen(miao: float) -> void:
	# 单帧结算（测试可手动喂时间）：进出判定 + 持续掉血 + 经验倍率标记切换
	if wan_jia == null or not is_instance_valid(wan_jia):
		return
	var zai := global_position.distance_to(wan_jia.global_position) <= BAN_JING
	if zai:
		# 持续掉血：按秒数比例扣，走账本受伤唯一入口
		ZhangBen.shou_shang(ZhangBen.ti_xing_shang_xian() * DU_SHANG_BI * miao)
	if zai != zai_qu_nei:
		zai_qu_nei = zai
		wan_jia.shi_jian_jing_yan_bei = JING_YAN_BEI if zai else 1.0
	_mai_chong += miao
	queue_redraw()


func _draw() -> void:
	# 程序绘制：半透明毒雾底 + 外圈 + 呼吸脉动环
	var mai := 0.5 + 0.5 * sin(_mai_chong * 4.0)
	draw_circle(Vector2.ZERO, BAN_JING, Color(0.15, 0.6, 0.25, 0.10 + 0.04 * mai))
	draw_arc(Vector2.ZERO, BAN_JING, 0.0, TAU, 48, Color(0.3, 0.9, 0.4, 0.5), 6.0, true)
	draw_arc(Vector2.ZERO, BAN_JING * (0.4 + 0.5 * mai), 0.0, TAU, 40,
			Color(0.3, 0.9, 0.4, 0.25), 3.0, true)
