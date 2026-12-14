extends Node2D
# 热泉喷口（批次 41）：热泉鱼（te_xing = re_quan）的强化点，摆在热泉所在海区
# 批次 57：美术贴图优先（128px 透明底，缩放对齐原占位直径 2×YAN_BAN_JING=92px），
# 贴图缺失回退原程序绘制（橙红泉口 + 深色岩圈）；两种形态都保留缓慢呼吸脉动
# 进 re_quan_yan 组供 YuNpc._re_quan_qin_he 扫描
# （YuNpc 每 0.3 秒思考节拍扫一次组：RE_QUAN_BAN_JING 内游速 ×RE_QUAN_JIA_SU）

const YAN_BAN_JING := 46.0  # 岩圈半径
const KOU_BAN_JING := 22.0  # 泉口半径
# 批次 57：热泉专属贴图；加载失败回退原程序绘制，不炸
const RE_QUAN_TU := "res://assets/sucai/chang_jing/re_quan_yan.png"

var _mai_dong_ji_shi := 0.0  # 呼吸相位（秒）
var quan_kou: Polygon2D = null
var yan_quan: Polygon2D = null
var _tie: Texture2D = null  # 批次 57：贴图（null = 回退程序绘制）
var _tie_jie_dian: Sprite2D = null


func _ready() -> void:
	add_to_group(&"re_quan_yan")
	if ResourceLoader.exists(RE_QUAN_TU):
		_tie = load(RE_QUAN_TU) as Texture2D
	if _tie != null:
		# 128px 原图缩放对齐原占位直径 2×YAN_BAN_JING=92px
		_tie_jie_dian = Sprite2D.new()
		_tie_jie_dian.name = "ReQuanTie"
		_tie_jie_dian.texture = _tie
		_tie_jie_dian.scale = Vector2.ONE * (2.0 * YAN_BAN_JING / float(_tie.get_width()))
		_tie_jie_dian.z_index = -2
		add_child(_tie_jie_dian)
	else:
		yan_quan = Polygon2D.new()
		yan_quan.name = "YanQuan"
		yan_quan.polygon = _yuan_ding(Vector2.ZERO, YAN_BAN_JING, 16)
		yan_quan.color = Color(0.24, 0.18, 0.16)
		yan_quan.z_index = -2
		add_child(yan_quan)
		quan_kou = Polygon2D.new()
		quan_kou.name = "QuanKou"
		quan_kou.polygon = _yuan_ding(Vector2.ZERO, KOU_BAN_JING, 14)
		quan_kou.color = Color(1.0, 0.55, 0.22, 0.95)
		quan_kou.z_index = -1
		add_child(quan_kou)


func _process(delta: float) -> void:
	# 呼吸脉动：纯表现，不参与任何判定（贴图/程序绘制两种形态共用）
	_mai_dong_ji_shi += delta
	var mai := 0.85 + 0.15 * sin(_mai_dong_ji_shi * 3.0)
	if _tie_jie_dian != null:
		_tie_jie_dian.modulate = Color(mai, mai, mai)
	elif quan_kou != null:
		quan_kou.modulate = Color(mai, mai, mai)


func _yuan_ding(zhong_xin: Vector2, ban_jing: float, shu: int) -> PackedVector2Array:
	# 画圆：与珍珠矿同款
	var ding: PackedVector2Array = []
	for i in shu:
		var jiao := TAU * float(i) / float(shu)
		ding.append(zhong_xin + Vector2(cos(jiao), sin(jiao)) * ban_jing)
	return ding
