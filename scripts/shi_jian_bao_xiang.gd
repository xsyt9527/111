extends Node2D
# 批次 36（2026-12-04）沉船宝箱实体：随机事件「chen_chuan_bao_xiang」的掉落物
# 程序绘制 + 微光呼吸；玩家咬 3 口开箱，随机三档掉落：
#   0 大量经验（≈ 2 级）/ 1 回满血 / 2 触发一次免费 3 选 1
# 咬击契约对齐 yu.gd _yao_ji_mu_biao 的鸭子接口：shou_dao_yao_ji + qu_dian，
# 判定区挂在 collision_layer=2（与 NPC 判定区同层，玩家咬击区 mask=2 咬得到）。

const YAO_KOU := 3                # 咬 3 口开箱
const JING_YAN_DANG_SHU := 2.0    # 档 0：大量经验 ≈ 2 级（× 当前升级阈值）
var wan_jia: Yu = null            # 玩家（位置参考，仅表现用）
var zhu_chang: Node = null        # 主场景（找能力弹窗用；测试场景没有就跳过）
var qiang_zhi_dang := -1          # 测试钩子：>=0 时固定掉落档（0 经验 / 1 回血 / 2 三选一）
var yi_kai := false               # 已开箱：不再重复结算
var yi_yao_kou := 0               # 已咬口数
var _guang_ji_shi := 0.0          # 微光呼吸时钟
# 批次 57：宝箱专属贴图（美术成品 128px 透明底）；加载失败回退原程序绘制，不炸
const BAO_XIANG_TU := "res://assets/sucai/chang_jing/bao_xiang.png"
var _tie: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists(BAO_XIANG_TU):
		_tie = load(BAO_XIANG_TU) as Texture2D  # 拿不到保持 null → _draw 回退程序绘制
	z_index = 6
	# 批次69：宝箱刷出 → 任务板放行「开宝箱」依赖（实体在场才上板）
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"bao_xiang", true, self)  # 批次72：携带实体引用供追踪箭头
	var qu := Area2D.new()
	qu.name = "YaoMuBiaoQu"
	qu.collision_layer = 2  # 与 NPC 判定区同层：玩家的咬击区（mask=2）能咬到
	qu.collision_mask = 0
	var xing := CollisionShape2D.new()
	var yuan := CircleShape2D.new()
	yuan.radius = 46.0
	xing.shape = yuan
	qu.add_child(xing)
	add_child(qu)


func _process(delta: float) -> void:
	_guang_ji_shi += delta
	queue_redraw()  # 微光呼吸


func qu_dian(_bu: String) -> Vector2:
	# 咬击契约：咬哪儿都算咬箱子本体
	return global_position


func shou_dao_yao_ji(_shang: float, lai_yuan = null, _bu := "shen") -> void:
	# 咬一口记一口（咬击冷却自然限速）；咬满 3 口开箱
	if yi_kai:
		return
	yi_yao_kou += 1
	if yi_yao_kou >= YAO_KOU:
		kai_xiang()


func kai_xiang() -> void:
	# 开箱唯一入口：结算掉落后离场
	if yi_kai:
		return
	yi_kai = true
	# 批次 40：任务板「开启宝箱」事件（不在树时静默跳过）
	var ren_wu := get_node_or_null("/root/RenWuBan")
	if ren_wu != null:
		ren_wu.ji_kai_xiang()
		# 批次69：开箱离场撤回「开宝箱」依赖（下个宝箱事件再放行）
		if ren_wu.has_method("zai_chang_bian"):
			ren_wu.zai_chang_bian(&"bao_xiang", false)
	# 批次 39：开箱必掉珍珠（随机事件奖励；珍珠系统不在树时静默跳过）
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen != null:
		zhen.bi_diao(zhen.BAO_XIANG_DI_DIAO)
	_shu_jiang_li()
	queue_free()


func _shu_jiang_li() -> void:
	# 三档掉落：等概率 roll（qiang_zhi_dang 只给测试/调试钉死档位用）
	var tou := qiang_zhi_dang if qiang_zhi_dang >= 0 else randi_range(0, 2)
	match tou:
		0:
			# 大量经验 ≈ 2 级：走账本经验唯一入口（升级链照常触发）
			ZhangBen.jia_jing_yan(int(JING_YAN_DANG_SHU * float(ZhangBen.dangqian_yuzhi())))
		1:
			# 回满血：回血入口自己封顶到等级上限
			ZhangBen.hui_ti_xing(ZhangBen.ti_xing_shang_xian())
		2:
			_mian_fei_san_xuan()


func _mian_fei_san_xuan() -> void:
	# 免费开一轮 3 选 1：走主场景里的能力弹窗（测试/无弹窗场景静默跳过）
	if zhu_chang == null:
		return
	var dan = zhu_chang.get_node_or_null(^"NengLiDanChuang")
	if dan != null and dan.has_method("mian_fei_san_xuan_yi"):
		dan.mian_fei_san_xuan_yi()


func _draw() -> void:
	# 外圈微光呼吸（贴图/程序绘制共用）
	var mai := 0.5 + 0.5 * sin(_guang_ji_shi * 3.0)
	draw_circle(Vector2.ZERO, 64.0 + 10.0 * mai, Color(1.0, 0.85, 0.4, 0.12 + 0.10 * mai))
	# 批次 57：宝箱主体换成美术贴图（居中 64px，贴合原 68×52 占位）；贴图缺失回退程序绘制
	if _tie != null:
		draw_texture_rect(_tie, Rect2(-32.0, -30.0, 64.0, 64.0), false)
		return
	# —— 程序绘制回退分支 ——
	draw_rect(Rect2(-34, -26, 68, 52), Color(0.55, 0.36, 0.16))
	draw_rect(Rect2(-34, -26, 68, 52), Color(0.95, 0.78, 0.35), false, 3.0)
	draw_rect(Rect2(-34, -6, 68, 12), Color(0.95, 0.78, 0.35, 0.9))
	draw_circle(Vector2.ZERO, 7.0, Color(1.0, 0.9, 0.5, 0.9))
