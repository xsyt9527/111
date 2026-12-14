extends Node2D
# 批次 36（2026-12-04）风暴鱼潮小鱼：随机事件「feng_bao_yu_chao」的横冲小鱼
# 一侧生成、直线横穿全屏；撞上玩家按两路结算（只结算一次）：
#   吃到（嘴圈口径 = 玩家体长一半）→ 经验 9（基础 3 × 鱼潮倍率 3）
#   被撞（体长九成口径）→ 掉 5% 体型上限
# 程序绘制：小三角鱼身，游出界自毁。

const JING_YAN := 9             # 吃到一条 = 经验 9（基础 3 × 3）
const ZHUANG_SHANG_BI := 0.05   # 被撞掉 5% 体型上限
var mu_biao: Yu = null          # 玩家（结算吃/撞都认它）
var fang_xiang := Vector2.RIGHT # 冲刺方向（从哪侧来就朝另一侧冲）
var su_du := 520.0              # 冲刺速度（像素/秒）
var yi_jie_suan := false        # 已结算（吃或撞只发生一次）


func _process(delta: float) -> void:
	if yi_jie_suan:
		return
	if mu_biao != null and is_instance_valid(mu_biao):
		jie_suan_peng_zhuang()
	_zhi_chong(delta)


func jie_suan_peng_zhuang() -> void:
	# 吃/撞两路结算：吃到给经验，被撞掉血；一次结算后立即离场
	if yi_jie_suan or mu_biao == null or not is_instance_valid(mu_biao):
		return
	var ju := global_position.distance_to(mu_biao.global_position)
	if ju <= mu_biao.ti_chang() * 0.5:
		yi_jie_suan = true
		ZhangBen.jia_jing_yan(JING_YAN)
		queue_free()
	elif ju <= mu_biao.ti_chang() * 0.9:
		yi_jie_suan = true
		ZhangBen.shou_shang(ZhangBen.ti_xing_shang_xian() * ZHUANG_SHANG_BI)
		queue_free()


func _zhi_chong(delta: float) -> void:
	# 直线横冲；游出全屏边界自毁（防泄漏）
	position += fang_xiang * su_du * delta
	if (fang_xiang.x > 0.0 and position.x > 6000.0) \
			or (fang_xiang.x < 0.0 and position.x < -6000.0):
		queue_free()


func _draw() -> void:
	# 程序绘制：小三角鱼身 + 尾鳍（朝向随 fang_xiang 翻转）
	var se := Color(0.55, 0.85, 1.0, 0.9)
	var wei := -1.0 if fang_xiang.x > 0.0 else 1.0
	draw_polygon(PackedVector2Array([Vector2(10.0 * wei, 0.0), Vector2(-8.0 * wei, 6.0),
			Vector2(-8.0 * wei, -6.0)]), PackedColorArray([se, se, se]))
	draw_polygon(PackedVector2Array([Vector2(-8.0 * wei, 0.0), Vector2(-14.0 * wei, 4.0),
			Vector2(-14.0 * wei, -4.0)]), PackedColorArray([Color(0.4, 0.7, 0.9, 0.8),
			Color(0.4, 0.7, 0.9, 0.8), Color(0.4, 0.7, 0.9, 0.8)]))
