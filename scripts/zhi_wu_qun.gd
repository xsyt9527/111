extends Node2D
class_name ZhiWuQun
# 可食用植物生成器：按九宫格每格撒几株海草/珊瑚（策划案第十章）
# 体型来源之一——玩家吃了加经验，和吃鱼、吃鱼肉同一条成长通道
# 位置在 _ready 里随机撒一次，之后固定：植物被吃只是隐藏，株位不变
# 无限世界（2026-11-29）：祖海九宫照旧；外海块跟着视野分块生成/回收，
# 每块用「块号哈希」做确定性种子——重访同一块，植物长在老地方（=重访即重生）

const ZHI_WU_CHANGJING := preload("res://scenes/ZhiWu.tscn")  # 植物蓝图（Area2D + 重生计时器）

const HAI_CAO_DONG_HUA: SpriteFrames = preload("res://data/donghua/hai_cao_4zhen.tres")
const SHAN_HU_DONG_HUA: SpriteFrames = preload("res://data/donghua/shan_hu_4zhen.tres")
# 4 帧循环摆动（2026-11-02 新版素材）：动画名 "bai"、5fps、loop=true
const HAI_CAO_XIAN_SHI_BI := 0.5   # 海草输出帧 127×192 → 显示约 64×96
const SHAN_HU_XIAN_SHI_BI := 0.38  # 珊瑚输出帧 248×192 → 显示约 94×73（横宽，别压过鱼）

const HAI_CAO_JING_YAN := 1  # 海草：到处都是，收益低（等同一块鱼肉）
const SHAN_HU_JING_YAN := 2  # 珊瑚：长在地貌区，收益高一点，值得绕路
const HAI_CAO_JI_E := 8.0    # 海草回饥饿：和鱼肉一个档
const SHAN_HU_JI_E := 12.0   # 珊瑚更顶饱：值得为它绕路
const GE_KUAN := 1376.0      # 单格宽（九宫格 3×3，总图 4128×2304）；无限世界块同尺寸
const GE_GAO := 768.0
const BIAN_JU := 120.0       # 格内留边：别贴着格子边界长
const CHU_SHENG_AN_QUAN := 240.0  # 出生点周围不种：开局身边不该堆着食物
const WAI_KUAI_ZHU_SHU := 4  # 外海每块几株
const WAI_KUAI_JIE_PAI := 0.4  # 外海块窗口管理节拍（秒）

@export var mei_ge_qu := 3  # 每格几株（中心格多 2 株，玩家活动最频繁）
@export var chu_sheng_dian := Vector2(2064, 1152)

var _wu_xian := false  # 无限世界模式：Main 注入后开启
var _wai_kuai_zhi_wu := {}  # 外海块号 → 植物节点数组（祖海九宫的植物常驻不回收）
var _jie_pai_ji_shi := 0.0


func _ready() -> void:
	z_index = -1  # 压在鱼下面：鱼从植物前面游过，不会被挡住
	for hang in 3:
		for lie in 3:
			var shu := mei_ge_qu + (2 if hang == 1 and lie == 1 else 0)
			for i in shu:
				var wei_zhi := _sui_ji_wei_zhi(lie, hang)
				if wei_zhi.x < 0.0:
					continue  # 抽不到不撞出生点的位置就少种一株，不硬塞
				_zhong_yi_zhu(wei_zhi)


func kai_qi_wu_xian() -> void:
	# 无限世界（2026-11-29）：外海块跟着视野走；祖海植物已在 _ready 撒好
	_wu_xian = true
	set_process(true)


func _process(delta: float) -> void:
	if not _wu_xian:
		return
	_jie_pai_ji_shi += delta
	if _jie_pai_ji_shi < WAI_KUAI_JIE_PAI:
		return
	_jie_pai_ji_shi = 0.0
	var qu := _shi_jiao_qu()
	var jian := qu.grow(600.0)  # 需求区：视野外 600px 内的外海块要种上
	for key in _fu_gai_kuai(jian):
		if _zai_he_xin(key) or _wai_kuai_zhi_wu.has(key):
			continue
		_zhong_wai_kuai(key)
	# 回收区：整块出回收圈就拔掉（重访时按同一种子重生成 = 植物重生）
	for key in _wai_kuai_zhi_wu.keys():
		if not jian.intersects(_kuai_rect(key)):
			for zhu in _wai_kuai_zhi_wu[key]:
				if is_instance_valid(zhu):
					zhu.queue_free()
			_wai_kuai_zhi_wu.erase(key)


func _shi_jiao_qu() -> Rect2:
	# 视角矩形：相机优先；没有相机（测试夹具）用玩家位置兜一个同尺寸矩形
	var ping_mu := get_viewport_rect().size
	var tou := get_viewport().get_camera_2d()
	if tou != null:
		return Rect2(tou.get_screen_center_position() - ping_mu * 0.5, ping_mu)
	var wan_jia := get_tree().get_first_node_in_group(&"player") as Node2D
	if wan_jia != null:
		return Rect2(wan_jia.global_position - ping_mu * 0.5, ping_mu)
	return Rect2(Vector2.ZERO, ping_mu)


static func _kuai_hao(wei: Vector2) -> Vector2i:
	return Vector2i(int(floor(wei.x / GE_KUAN)), int(floor(wei.y / GE_GAO)))


static func _kuai_rect(key: Vector2i) -> Rect2:
	return Rect2(Vector2(float(key.x) * GE_KUAN, float(key.y) * GE_GAO), Vector2(GE_KUAN, GE_GAO))


static func _zai_he_xin(key: Vector2i) -> bool:
	return key.x >= 0 and key.x <= 2 and key.y >= 0 and key.y <= 2


static func _fu_gai_kuai(qu: Rect2) -> Array[Vector2i]:
	var qi := _kuai_hao(qu.position)
	var mo := _kuai_hao(qu.end)
	var men: Array[Vector2i] = []
	for y in range(qi.y, mo.y + 1):
		for x in range(qi.x, mo.x + 1):
			men.append(Vector2i(x, y))
	return men


func _zhong_wai_kuai(key: Vector2i) -> void:
	# 外海块播种：块号哈希做种子，位置/种类全确定性——同块重访长得一模一样
	var sui := RandomNumberGenerator.new()
	sui.seed = hash(key)
	var zhu_shu: Array = []
	for i in WAI_KUAI_ZHU_SHU:
		var wei := Vector2(
			float(key.x) * GE_KUAN + sui.randf_range(BIAN_JU, GE_KUAN - BIAN_JU),
			float(key.y) * GE_GAO + sui.randf_range(BIAN_JU, GE_GAO - BIAN_JU))
		zhu_shu.append(_zhong_yi_zhu_que_ding(wei, sui.randf() < 0.55))
	_wai_kuai_zhi_wu[key] = zhu_shu


func _zhong_yi_zhu_que_ding(wei_zhi: Vector2, yong_hai_cao: bool) -> Node2D:
	# 种一株指定类型的植物（外海播种用：种类由块种子决定，不掷全局骰子）
	var zhu: ZhiWu = ZHI_WU_CHANGJING.instantiate()
	var dong := zhu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if yong_hai_cao:
		dong.sprite_frames = HAI_CAO_DONG_HUA
		zhu.xian_shi_bi = HAI_CAO_XIAN_SHI_BI
		zhu.jing_yan = HAI_CAO_JING_YAN
		zhu.ji_e = HAI_CAO_JI_E
	else:
		dong.sprite_frames = SHAN_HU_DONG_HUA
		zhu.xian_shi_bi = SHAN_HU_XIAN_SHI_BI
		zhu.jing_yan = SHAN_HU_JING_YAN
		zhu.ji_e = SHAN_HU_JI_E
	dong.animation = ZhiWu.DONG_HUA_MING
	zhu.position = wei_zhi
	add_child(zhu)
	return zhu


func wai_kuai_zhu_shu() -> int:
	# 测试只读接口：在册外海块数
	return _wai_kuai_zhi_wu.size()


func wai_kuai_zhu(key: Vector2i) -> Array:
	# 测试只读接口：某外海块的植物（含 null = 已被吃掉正在重生）
	return _wai_kuai_zhi_wu.get(key, [])


func _sui_ji_wei_zhi(lie: int, hang: int) -> Vector2:
	# 格内随机取点；撞到出生安全区就重抽，抽 10 次仍不合适就放弃
	for i in 10:
		var p := Vector2(
			lie * GE_KUAN + randf_range(BIAN_JU, GE_KUAN - BIAN_JU),
			hang * GE_GAO + randf_range(BIAN_JU, GE_GAO - BIAN_JU)
		)
		if p.distance_to(chu_sheng_dian) > CHU_SHENG_AN_QUAN:
			return p
	return Vector2(-1.0, -1.0)


func _zhong_yi_zhu(wei_zhi: Vector2) -> void:
	var zhu: ZhiWu = ZHI_WU_CHANGJING.instantiate()
	# 先注入动画与经验，再进树：植物 _ready 要按当前帧尺寸算碰撞半径、并按类型定显示比例
	var dong := zhu.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if randf() < 0.55:  # 海草略多于珊瑚（食物链底层该更常见）
		dong.sprite_frames = HAI_CAO_DONG_HUA
		zhu.xian_shi_bi = HAI_CAO_XIAN_SHI_BI
		zhu.jing_yan = HAI_CAO_JING_YAN
		zhu.ji_e = HAI_CAO_JI_E
	else:
		dong.sprite_frames = SHAN_HU_DONG_HUA
		zhu.xian_shi_bi = SHAN_HU_XIAN_SHI_BI
		zhu.jing_yan = SHAN_HU_JING_YAN
		zhu.ji_e = SHAN_HU_JI_E
	dong.animation = ZhiWu.DONG_HUA_MING  # 只设名字；_ready 里统一 play，保证 4 帧从第 1 帧开始摆
	zhu.position = wei_zhi
	add_child(zhu)
