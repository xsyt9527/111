extends KeChiWu
class_name ErLiaoYu
# 饵料鱼层（浮游小鱼，A 方案生态死锁防护·提案 2/3.2）：1 级 NPC 互吃不过 1.1 门槛，
# 没有这层基础食物谁也长不大。它是「不变」的背景食物，不参与营养 roll、不进图鉴、不进 YuNpc 索敌组。
# 只负责：活着、缓慢漂、被吃掉时给成长。刷新/回收由 YuQun 统一管理。
# 2026-11-27：基类 Node2D → KeChiWu——玩家此前完全吃不到这些"看着像鱼"的背景食物
# （无碰撞体、无红圈），被当成假 NPC。现在挂 layer 4 + HongGuang 红圈，玩家 RouQu 靠近即吃；
# NPC 的距离追食路径（组扫描 + bei_chi(self)）原样保留，两条路共用 bei_chi_le 防同帧重复吃。
const TIE_TU := preload("res://assets/sucai/shenhai_yu/zuan_guang_yu.png")  # 复用钻光鱼贴图（最小可见鱼）
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")
const PENG_ZHUANG_BAN_JING := 20.0  # 可吃判定半径：略小于视觉宽（~49px），避免隔着老远就被吸走

var tixing := SHU_ZHI.ER_LIAO_TI_XING  # 体型远小于 1 级 NPC：1.0 ≥ 0.4×1.1 保证 1 级鱼吃得到
var sudu := 30.0  # 漂移速度（像素/秒）：比 NPC 慢得多，像浮游生物
var fangxiang := -1.0  # 1 向右 / -1 向左
var bei_chi_le := false  # 防止同帧被多条鱼重复吃

var _ti: Sprite2D


func _ready() -> void:
	add_to_group("er_liao_yu")  # NPC 按组找，不靠节点名
	z_index = -2  # 压在 NPC/玩家下面：背景食物层
	_ti = Sprite2D.new()
	_ti.name = "Sprite2D"  # KeChiWu._ready 按 "Sprite2D" 找本体：红光贴图/比例跟着它走
	_ti.texture = TIE_TU
	# 缩到约 0.4 体型的视觉大小（基准贴图约 152px 宽 → 目标 ~50px）
	_ti.scale = Vector2.ONE * 0.32
	_ti.flip_h = fangxiang < 0.0
	_ti.modulate = Color(0.75, 0.85, 0.95, 0.85)  # 淡蓝半透明：与真正的 NPC 小鱼区分
	add_child(_ti)
	# —— 可食物契约（与鱼肉/植物同层同规则）——
	collision_layer = 4
	collision_mask = 0
	ke_chi = true
	jing_yan = 2      # 玩家吃到：少量经验（背景食物，低价值）
	ji_e = 6.0        # 少量饥饿：饿不死但也不顶饱
	ti_xing_liang = 0.0  # 默认就是 0：浮游饵料不回体型，和植物同一档
	var ke := CollisionShape2D.new()
	var yuan := CircleShape2D.new()
	yuan.radius = PENG_ZHUANG_BAN_JING
	ke.shape = yuan
	add_child(ke)
	# 红光层（可吃提示）：KeChiWu 自带机制——挂个 HongGuang 子节点就自动亮红圈
	var hong := Sprite2D.new()
	hong.name = "HongGuang"
	hong.texture = TIE_TU
	hong.scale = _ti.scale * 1.15  # 比本体大一圈，红光轮廓包住小鱼
	add_child(hong)
	super._ready()  # 最后调：KeChiWu 要按上面的子节点初始化红光与本体引用


func _process(delta: float) -> void:
	position.x += fangxiang * sudu * delta
	_ti.flip_h = fangxiang < 0.0
	# 游出当前房间一定距离就回收（YuQun 会补新的）：房间矩形通过元信息注入
	var qu: Rect2 = get_meta("fang_jian_qu", Rect2())
	if qu.size.x > 0.0 and (position.x < qu.position.x - 80.0 or position.x > qu.end.x + 80.0):
		queue_free()


func bei_chi(chi_zhe = null) -> void:
	# 被吃的统一入口（覆写 KeChiWu.bei_chi，签名兼容 NPC 的带参调用）：
	# NPC 咬到 → bei_chi(self)：对方走「吃饵料 +0.2 级」的直接成长（提案 3.2 的成长来源）
	# 玩家吃区 → bei_chi()：经验/饥饿已由玩家 _chi_rou 按 KeChiWu 字段结算，这里只管退场
	if bei_chi_le:
		return
	bei_chi_le = true
	if chi_zhe != null and chi_zhe.has_method("jia_deng_ji_zhi_jie"):
		chi_zhe.call("jia_deng_ji_zhi_jie", 0.2)
	TeXiaoKu.bo_fan_kui(&"shi_rou", get_parent(), global_position, null)  # 拾取金点：和吃肉块同一反馈
	queue_free()
