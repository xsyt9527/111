extends Node2D
# 区域专属物件管理器（批次 41）：珍珠矿刷点 + 热泉喷口
# 珍珠矿：祖海九宫每海区随机 MEI_QU_KUANG_FAN[0]~[1] 个，随机落点带边距；
# 热泉喷口：只在 RE_QUAN_PIAN（正中 · 核心海山交汇大殿）摆一个，供热泉鱼强化。
# 只摆祖海九宫——外海是四向无界的荒野，不刷矿不摆泉。

const KUANG_CHANGJING := preload("res://scripts/zhen_zhu_kuang.gd")
const RE_QUAN_CHANGJING := preload("res://scripts/re_quan_yan.gd")
const ZHU_CHANG_JIAO_BEN := preload("res://scripts/main.gd")  # 读 DI_TU_MEI_GE 常量（与主场景同源）
const MEI_QU_KUANG_FAN := Vector2i(1, 2)  # 每海区矿点数区间（策划案：1~2 个）
const RE_QUAN_PIAN := 4  # 热泉所在海区 pian（行优先九宫格：4 = 正中）
const WAI_BIAN_JU := 90.0  # 矿点距海区四边的最小边距（避免贴墙看不见）

var kuang_men: Array = []  # 全部矿点（测试观察用）
var re_quan: Node2D = null  # 热泉喷口（测试观察用）


func _ready() -> void:
	bu_shu()


func bu_shu() -> void:
	# 布点：幂等可重跑（清旧再铺新），Main 开局调用，测试可反复调用刷随机种子
	for kuang in kuang_men:
		if is_instance_valid(kuang):
			kuang.queue_free()
	kuang_men.clear()
	if is_instance_valid(re_quan):
		re_quan.queue_free()
	re_quan = null
	var ge := ZHU_CHANG_JIAO_BEN.DI_TU_MEI_GE as Vector2
	for pian in range(9):
		var qu := _hai_qu_ju(pian, ge)
		var shu := randi_range(MEI_QU_KUANG_FAN.x, MEI_QU_KUANG_FAN.y)
		for i in shu:
			var kuang: Node2D = KUANG_CHANGJING.new()
			kuang.position = _sui_ji_dian(qu)
			kuang.hai_qu_pian = pian  # 批次 44：矿产量海区加成的判定键（图鉴集齐该区 +1）
			add_child(kuang)
			kuang_men.append(kuang)
	# 热泉喷口：热泉鱼所在海区的偏心落点（不在区中心，免得和出生点重合）
	var yan_qu := _hai_qu_ju(RE_QUAN_PIAN, ge)
	re_quan = RE_QUAN_CHANGJING.new()
	re_quan.position = Vector2(yan_qu.get_center().x + 180.0, yan_qu.get_center().y - 120.0)
	add_child(re_quan)


func kuang_shu(pian: int) -> int:
	# 某海区的矿点数（测试观察用）
	var shu := 0
	for kuang in kuang_men:
		if is_instance_valid(kuang) and _hai_qu_pian((kuang as Node2D).position) == pian:
			shu += 1
	return shu


func _hai_qu_ju(pian: int, ge: Vector2) -> Rect2:
	# 第 pian 格的矩形（行优先九宫格，与 YuQun.fang_jian_qu_an 同口径）
	var p := clampi(pian, 0, 8)
	var ge_x := p % 3
	var ge_y := int(float(p) / 3.0)
	return Rect2(Vector2(float(ge_x) * ge.x, float(ge_y) * ge.y), ge)


func _hai_qu_pian(wei: Vector2) -> int:
	# 世界坐标 → 海区 pian（与 main.qu_yu_pian 同口径，出界夹回）
	var ge := ZHU_CHANG_JIAO_BEN.DI_TU_MEI_GE as Vector2
	var ge_x := clampi(int(floor(wei.x / ge.x)), 0, 2)
	var ge_y := clampi(int(floor(wei.y / ge.y)), 0, 2)
	return ge_y * 3 + ge_x


func _sui_ji_dian(qu: Rect2) -> Vector2:
	# 区内随机落点：四边各留 WAI_BIAN_JU
	return Vector2(
		randf_range(qu.position.x + WAI_BIAN_JU, qu.end.x - WAI_BIAN_JU),
		randf_range(qu.position.y + WAI_BIAN_JU, qu.end.y - WAI_BIAN_JU))
