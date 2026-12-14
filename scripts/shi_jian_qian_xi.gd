extends Node2D
# 批次 67（2026-12-07）迁徙大军控制器：随机事件「qian_xi_da_jun」的主体
# 35 秒大军过境：每 10 秒从随机一侧放一波（4~5 条）温和的中型食用鱼（核心巡游鱼），
# 以 160~260 慢速直线横穿全屏，玩家追着咬杀/整吞，走真鱼正常经验与掉落规则。
# 【与风暴鱼潮区分：慢速、无伤害、可追着吃】——复用 yu_npc 现成的「关 AI 直线巡游」
# 通道（ai_kai_qi=false → _you_dang），鱼不索敌、不咬人、不追玩家；不改 yu_npc 核心行为。
# 托管标记 you_yu_qun_guan_li 关闭相机出屏回收：入场点（±900px）在回收线（半屏+240px）外，
# 不关会出生即删；出屏横穿完毕的鱼与剩余鱼都在收口时随控制器一起离场。

const CHI_XU := 35.0          # 大军过境时长（秒）
const BO_JIAN_GE := 10.0      # 放波间隔（秒）：35 秒放 4 波，总数 16~20 落在策划 12~20 区间
const MEI_BO_MIN := 4         # 每波条数下限（策划口径每波 4~6 条）
const MEI_BO_MAX := 5         # 每波条数上限（与 4 波相乘保证总数 ≤20）
const SU_DU_MIN := 160.0      # 横穿速度下限（远慢于鱼潮小鱼 460~580，追得上）
const SU_DU_MAX := 260.0      # 横穿速度上限（策划建议区间 160~260）
const SAN_KAI := 450.0        # 入场 y 在玩家上下 ±450px 内散开
const RU_CHAO_JU := 900.0     # 入场点距玩家的水平距离（对齐鱼潮口径）
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const YU_ZHONG := preload("res://data/yuzhong/he_xin_xun_you_yu.tres")  # 核心巡游鱼：非首领/无毒电特性/dengji 4 中型
var wan_jia: Yu = null     # 玩家（生成位置参考）
var cong_zuo := true       # 大军从哪一侧来（调度器随机定）
var rng := RandomNumberGenerator.new()  # 潮内随机源（调度器播种，测试可复现）
var _bo_ji_shi := 0.0
var _sheng_yu := CHI_XU
var _fang_xiang := 1.0     # 1 向右 / -1 向左：写入 YuNpc.fangxiang 走直线巡游通道


func _ready() -> void:
	_fang_xiang = 1.0 if cong_zuo else -1.0


func _process(delta: float) -> void:
	jie_suan_yi_zhen(minf(delta, 0.25))


func jie_suan_yi_zhen(delta: float) -> void:
	# 单帧推进（测试可手动喂时间）：放波 + 到点收尾
	_sheng_yu -= delta
	if _sheng_yu <= 0.0:
		queue_free()  # 大军过境：剩余鱼随控制器一起离场
		return
	_bo_ji_shi -= delta
	if _bo_ji_shi <= 0.0:
		_bo_ji_shi = BO_JIAN_GE
		shua_yi_bo()


func shua_yi_bo() -> void:
	# 放一波：玩家水平 ±900px 处入场，y 在玩家上下 ±450px 内散开
	if wan_jia == null or not is_instance_valid(wan_jia):
		return
	var qi_dian_x := (wan_jia.global_position.x - RU_CHAO_JU) if cong_zuo \
			else (wan_jia.global_position.x + RU_CHAO_JU)
	for i in rng.randi_range(MEI_BO_MIN, MEI_BO_MAX):
		_shua_yi_tiao(qi_dian_x)


func _shua_yi_tiao(qi_dian_x: float) -> void:
	# 单条迁徙鱼：鱼种/速度/朝向在 add_child 前注入（_ready 统一应用），落位在 add_child 后
	var yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	yu.yu_zhong = YU_ZHONG
	yu.fangxiang = _fang_xiang
	yu.sudu = rng.randf_range(SU_DU_MIN, SU_DU_MAX)
	yu.ai_kai_qi = false          # 关 AI：只走 _you_dang 直线巡游，不索敌不咬人
	yu.you_yu_qun_guan_li = true  # 关相机出屏回收（出生点在回收线外）；离场由控制器收口统一负责
	add_child(yu)
	yu.global_position = Vector2(qi_dian_x,
			wan_jia.global_position.y + rng.randf_range(-SAN_KAI, SAN_KAI))
	yu.gong_ji_yu_wang = false  # 温和食用鱼：落位后改回（_ready 从鱼种覆写过）——纵有 AI 也只当路人
