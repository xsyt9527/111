extends Node2D
class_name VfxWaiHai

## 《深海食纪》批次 3（2026-11-30）：无限世界外海装饰层
## 用户反馈「外面的无限世界是没有背景的」：深海纯色底盘（main.gd z=-20）太空，
## 本层在九宫矩形之外撒确定性排布的岩石/沙斑/海草（z=-15，在海图之下、暗层与鱼之上由暗层压暗）。
## 严格遵循改动说明书 §1.5：纯函数单帧绘制 + 确定性 hash 排布（禁止 randi/randf），
## 同参数生成两次结果完全一致；所有元素只落在九宫（含缓冲带）之外、半径之内。

const YUAN_SU_SHU := 200  # 元素总数（岩石 + 沙斑 + 海草）
const HU_CHONG_BIAN_JU := 800.0  # 九宫外的缓冲带：别贴着海图边缘挤一排
const ZUI_DA_BAN_JING := 12000.0  # 装饰铺展半径（像素）：远超 WAI_HAI_HUO_DONG_BAN_JING=5000 的活动边界

# 深海色板：比底盘 WU_XIAN_DI_SE(0.016,0.039,0.078) 略亮一档，暗层压过之后仍读得出轮廓
const SE_YAN_SHI := Color(0.055, 0.105, 0.165)      # 岩石主体（蓝灰）
const SE_YAN_SHI_LIANG := Color(0.10, 0.175, 0.245) # 岩石顶部受光棱
const SE_SHA_BAN := Color(0.045, 0.09, 0.135)       # 沙斑（微亮斑）
const SE_HAI_CAO := Color(0.035, 0.10, 0.105)       # 海草条（墨绿）

var jiu_gong := Rect2(Vector2.ZERO, Vector2(4128.0, 2304.0))  # 祖海九宫矩形（main.gd 接线时覆写）
var zui_da_ban_jing := ZUI_DA_BAN_JING

## 确定性哈希（仿 vfx_yan_chu.hash01：两次混合，禁止 randi/randf）
static func hash01(i: int, zhong := 0) -> float:
	var n: int = ((i + 1) * 0x9e3779b1) ^ ((zhong + 1) * 0x85ebca6b)
	n = n & 0xffffffff
	n = ((n ^ (n >> 16)) * 0x21f0aaad) & 0xffffffff
	n = (n ^ (n >> 15)) & 0xffffffff
	return float(n) / 4294967296.0

## 确定性生成元素列表：{wei, lei, da_xiao, jiao, se_pian}；
## 同参数调用两次结果逐字段相等（测试钉这条）
static func sheng_cheng_yuan_su(jiu_gong: Rect2, zui_da: float, shu := YUAN_SU_SHU) -> Array:
	var zhong_xin := jiu_gong.get_center()
	var bi_kai := jiu_gong.grow(HU_CHONG_BIAN_JU)  # 缓冲带：九宫外圈留空，别贴着海图边
	var lie := []
	var i := 0
	while lie.size() < shu and i < shu * 40:
		i += 1
		var wei := zhong_xin + Vector2.from_angle(hash01(i, 1) * TAU) \
				* (sqrt(hash01(i, 2)) * zui_da)  # √r：按面积均匀铺满圆盘
		if bi_kai.has_point(wei):
			continue  # 九宫里已有海图装饰：外海层只画外面
		var lei := int(hash01(i, 3) * 3.0)  # 0 岩石 / 1 沙斑 / 2 海草
		lie.append({
			"wei": wei,
			"lei": lei,
			"da_xiao": 18.0 + hash01(i, 4) * 52.0,
			"jiao": hash01(i, 5) * TAU,
			"se_pian": hash01(i, 6),  # 同类元素之间的明度变奏
		})
	return lie

func _ready() -> void:
	z_index = -15  # 海图(z=-10)之下、底盘(z=-20)之上；渐暗层(z=3)会把它压暗出纵深
	queue_redraw()

func _draw() -> void:
	for yuan in sheng_cheng_yuan_su(jiu_gong, zui_da_ban_jing):
		match int(yuan["lei"]):
			0: _hua_yan_shi(yuan)
			1: _hua_sha_ban(yuan)
			2: _hua_hai_cao(yuan)

## 岩石：7 顶点不规则多边形（确定性变奏）+ 顶部一条受光棱
func _hua_yan_shi(yuan: Dictionary) -> void:
	var i := 0
	var zhong: Vector2 = yuan["wei"]
	var r: float = yuan["da_xiao"]
	var jiao: float = yuan["jiao"]
	var ding: PackedVector2Array = PackedVector2Array()
	for k in 7:
		i += 1
		var hu := jiao + TAU * float(k) / 7.0
		var jing := r * (0.62 + 0.38 * hash01(int(zhong.x) + i, 7))
		ding.append(zhong + Vector2(cos(hu), sin(hu) * 0.72) * jing)  # 压扁 0.72：俯视扁石
	var se := SE_YAN_SHI.lerp(Color(0.03, 0.06, 0.10), float(yuan["se_pian"]) * 0.6)
	draw_colored_polygon(ding, se)
	var liang := PackedVector2Array([ding[6], ding[0], ding[1], zhong + Vector2(0.0, r * 0.18)])
	draw_colored_polygon(liang, Color(SE_YAN_SHI_LIANG, 0.5))

## 沙斑：压扁椭圆（12 点），明度按 se_pian 变奏
func _hua_sha_ban(yuan: Dictionary) -> void:
	var zhong: Vector2 = yuan["wei"]
	var r: float = yuan["da_xiao"] * 0.9
	var ding: PackedVector2Array = PackedVector2Array()
	for k in 12:
		var hu := TAU * float(k) / 12.0
		ding.append(zhong + Vector2(cos(hu) * r, sin(hu) * r * 0.42).rotated(float(yuan["jiao"])))
	var se := SE_SHA_BAN.lerp(Color(0.06, 0.115, 0.17), float(yuan["se_pian"]))
	draw_colored_polygon(ding, se)

## 海草：3~4 段向上的短条，逐段错开角度模拟 sway（静态画法，无状态）
func _hua_hai_cao(yuan: Dictionary) -> void:
	var gen: Vector2 = yuan["wei"]
	var chang: float = yuan["da_xiao"] * 0.8
	var duan := 3 + int(hash01(int(gen.y), 8) * 2.0)  # 3~4 段
	var qing := -PI * 0.5 + (float(yuan["jiao"]) - PI) * 0.12  # 大体朝上，微歪
	var se := SE_HAI_CAO.lerp(Color(0.05, 0.13, 0.13), float(yuan["se_pian"]))
	var qian := gen
	for k in duan:
		var hu := qing + sin(float(k) * 1.7 + float(yuan["jiao"])) * 0.28
		var hou := qian + Vector2.from_angle(hu) * (chang / float(duan))
		draw_line(qian, hou, se, 3.0)
		qian = hou
	draw_circle(gen, 2.5, se)  # 根部小结
