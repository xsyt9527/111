class_name HaiTu
extends RefCounted
# 海图（批次 80，2026-12-14 从 main.gd 分权）：3×3 祖海 + 无限外海的空间纯函数库。
# 只做「坐标 → 名字/格号/矩形」的纯换算，不读写任何节点状态；无头测试可在裸 main 实例上直调。
# 取景数学（ren_lei_qu_zhuang）也归这里：它本质是「地图约束下的镜头几何」。

const DI_TU_MEI_GE := Vector2(1376.0, 768.0)  # 3×3 拼图单格尺寸（源图原生 1376×768）；无限世界的块与它同尺寸
const DI_TU_CHI_CUN := Vector2(4128.0, 2304.0)  # 祖海整图尺寸：核心九宫的边界，也是外海原点参照
const QUAN_TU_LIMIT := Rect2(Vector2.ZERO, DI_TU_CHI_CUN)  # 祖海内人类战的全图 limit
const WAI_HAI_MING := ["远海", "荒海", "渊海", "无尽深渊"]  # 外海分层名（按环数 1/2/3/4+）
const DI_TU_MING := [
	"西北 · 沉船锚链悬崖",
	"中北 · 微光珊瑚悬崖",
	"东北 · 浮空遗迹钟楼",
	"西侧 · 古沉船荧光溶洞",
	"正中 · 核心海山交汇大殿",
	"东侧 · 远古遗迹荧光森林",
	"西南 · 沉船宝库深渊",
	"中南 · 幽光晶洞深谷",
	"东南 · 远古祭坛地宫",
]  # 行优先：左上→中上→右上→左中→正中→右中→左下→中下→右下


static func kuai_hao(wei: Vector2) -> Vector2i:
	# 世界坐标 → 块号（与 YuQun 同口径）
	return Vector2i(int(floor(wei.x / DI_TU_MEI_GE.x)), int(floor(wei.y / DI_TU_MEI_GE.y)))


static func _zai_zu_hai(kuai: Vector2i) -> bool:
	# 是否祖海核心九宫
	return kuai.x >= 0 and kuai.x <= 2 and kuai.y >= 0 and kuai.y <= 2


static func fang_jian_qu(pian: int) -> Rect2:
	# 九宫格第 pian 格的矩形：行优先，越界夹到 0..8
	var p := clampi(pian, 0, 8)
	var ge_x := p % 3
	var ge_y := int(floor(float(p) / 3.0))
	return Rect2(Vector2(ge_x * DI_TU_MEI_GE.x, ge_y * DI_TU_MEI_GE.y), DI_TU_MEI_GE)


static func qu_yu_pian(shijie_wei: Vector2) -> int:
	# 世界坐标落在哪一格：行优先九宫格（格边界归右下格）
	var ge_x := clampi(int(floor(shijie_wei.x / DI_TU_MEI_GE.x)), 0, 2)
	var ge_y := clampi(int(floor(shijie_wei.y / DI_TU_MEI_GE.y)), 0, 2)
	return ge_y * 3 + ge_x


static func qu_yu_ming(weizhi: Vector2) -> String:
	# 区域名（无限世界，2026-11-29）：祖海九宫报原房名；外海按环数分层 + 八方向
	var ge_x := int(floor(weizhi.x / DI_TU_MEI_GE.x))
	var ge_y := int(floor(weizhi.y / DI_TU_MEI_GE.y))
	if ge_x >= 0 and ge_x <= 2 and ge_y >= 0 and ge_y <= 2:
		return DI_TU_MING[ge_y * 3 + ge_x]
	return "%s · %s" % [wai_hai_ceng_ming(weizhi), _ba_fang_wei(ge_x - 1, ge_y - 1)]


static func wai_hai_ceng_ming(weizhi: Vector2) -> String:
	# 外海层名：环 1 远海 / 环 2 荒海 / 环 3 渊海 / 环 4+ 无尽深渊
	var ring := wai_hai_huan_shu(weizhi)
	return WAI_HAI_MING[mini(maxi(ring, 1), WAI_HAI_MING.size()) - 1]


static func wai_hai_huan_shu(weizhi: Vector2) -> int:
	# 世界坐标 → 距祖海核心的环数（与 YuQun.kuai_ring 同口径）
	return YuQun.kuai_ring(YuQun.kuai_hao(weizhi))


static func _ba_fang_wei(dx: int, dy: int) -> String:
	# 八方向名（y 向下为南）；轴向占优给四正向，否则给斜向
	if absi(dx) >= 2 * absi(dy):
		return "东" if dx > 0 else "西"
	if absi(dy) >= 2 * absi(dx):
		return "南" if dy > 0 else "北"
	var zhong := ("东" if dx > 0 else "西") + ("南" if dy > 0 else "北")
	return zhong


static func ren_lei_qu_zhuang(wan_jia_wei: Vector2, chuan_wei: Vector2, wan_jia_ti_xing_bei: float,
		shi_kou_chi_cun: Vector2, di_tu_qu: Rect2 = QUAN_TU_LIMIT) -> Dictionary:
	# 人类战取景纯函数：只算中心与 zoom，不读写节点状态（无头测试可直接调用）。
	# Camera2D.zoom 是放大倍数：越小看得越多；可见世界矩形 = 视口尺寸 ÷ zoom。
	# 中心必须按“可见矩形”夹在地图/战区内，否则会露灰区。
	# 批次 77（玩家实测「打机械船的时候视角不知道为什么会奇怪的改变」）：
	# 旧口径把船体直径、玩家与船的实时分离距离都算进 zoom 需求——玩家一贴近船、
	# 船一游走，zoom 目标每帧都在变，lerp 收敛过程中镜头持续呼吸式缩放。
	# 改口径：zoom 只由玩家自身体型决定（1/体型倍率，与探索 _shi_jiao_bei 同源），
	# 与船的位置/体型彻底无关；巡航身位（±300 侧偏 + 480 悬浮）在体型口径 zoom 下
	# 恒在画面内，中点取景不变。
	var zoom := 1.0 / maxf(0.001, wan_jia_ti_xing_bei)
	# zoom 下限：可见矩形不能超过地图/战区，否则中心怎么夹都会露灰区；+0.01 留 1% 余量
	var xia_zoom := maxf(shi_kou_chi_cun.x / di_tu_qu.size.x,
			shi_kou_chi_cun.y / di_tu_qu.size.y) + 0.01
	zoom = maxf(zoom, xia_zoom)
	var zhong_xin := (wan_jia_wei + chuan_wei) * 0.5  # 期望中心：玩家与船的中点
	# 用最终 zoom 反推可见矩形半宽/半高，把中心夹进地图：整块可见矩形都落在战区内
	var ban_kuan := shi_kou_chi_cun.x / (2.0 * zoom)
	var ban_gao := shi_kou_chi_cun.y / (2.0 * zoom)
	zhong_xin.x = clampf(zhong_xin.x, di_tu_qu.position.x + ban_kuan, di_tu_qu.end.x - ban_kuan)
	zhong_xin.y = clampf(zhong_xin.y, di_tu_qu.position.y + ban_gao, di_tu_qu.end.y - ban_gao)
	return {"zhong_xin": zhong_xin, "zoom": zoom}
