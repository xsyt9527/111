extends Node2D
class_name MiaoZhunZhiShiQi
# 脱手选位指示器（批次 E1，2026-11-27，交接文档《23 条修复》E1）
# 挂标技能（NengLi.ke_xuan_wei）按下后进入瞄准态：世界真时停，摇杆不再推鱼、只推这个落点；松手就在落点释放。
# 画法：以鱼为心的射程圈（落点最远到这）+ 落点圈（半径 = 技能判定参数）+ 鱼→落点连线；
# 直线技（空间裂缝/等离子齐射）再画出以落点为中心的刃身矩形——所见即所中。
# 输入分档：轻推慢走微调，推满快走拉远。
# 节点是 Always：瞄准期间整棵树暂停，只有它、摇杆和技能按钮还醒着。
# 松手判定认「推过再松」这一下沿：刚进瞄准时摇杆本来就在零位，不能当成松手立刻放掉。
# 落点夹取：最远到技能射程，且不出当前房间（房外没有可打的目标，镜头也照不到）。

const MAN_SUDU := 110.0  # 轻推落点速度（像素/秒）：微调
const KUAI_SUDU := 780.0  # 推满落点速度（像素/秒）：拉远
const YUAN_HU_DIAN_SHU := 96  # 整圆分段数
const SHE_CHENG_SE := Color(0.72, 0.92, 1.0, 0.75)  # 射程圈：冷白蓝（贴时停灰的调子）
const LUO_SE := Color(1.0, 0.92, 0.52, 0.95)  # 落点圈 / 刃身：金
const LUO_TIAN_SE := Color(1.0, 0.92, 0.52, 0.16)
const REN_SE := Color(1.0, 0.92, 0.52, 0.24)
const XIAN_SE := Color(1.0, 1.0, 1.0, 0.4)

var luo_dian := Vector2.ZERO  # 当前落点（世界坐标）
var _zhu: Node2D = null
var _yu: Yu = null
var _neng: NengLi = null
var _dang := 1
var _tui_guo := false  # 进瞄准后摇杆推过没有：只有「推过再松」才算松手释放
var _ji_shi := 0.0  # 累计时间（落点圈呼吸用）


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	top_level = true
	z_index = 5
	visible = false


func kai(zhu: Node2D, wan: Yu, neng: NengLi) -> void:
	# 进瞄准：落点从 Yu 给的初始位置（朝向前方半个射程）起步
	_zhu = zhu
	_yu = wan
	_neng = neng
	_dang = maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	luo_dian = _yu.miao_zhun_wei
	_tui_guo = false
	_ji_shi = 0.0
	visible = true
	_jia_qu()
	queue_redraw()


func guan() -> void:
	visible = false


func she_cheng() -> float:
	return _yu.miao_zhun_she_cheng(_neng, _dang)


func _process(delta: float) -> void:
	if not visible or _yu == null or not is_instance_valid(_yu):
		return
	_ji_shi += delta
	var fang: Vector2 = _zhu._du_qu_fang_xiang()
	if fang != Vector2.ZERO:
		_tui_guo = true
		# 分档：速度在慢/快之间按「推力平方」插值——推 30% 只有约 9% 速度，轻推足够细；推满才拉远
		var su := lerpf(MAN_SUDU, KUAI_SUDU, pow(_zhu._du_qu_tui_du(), 2.0))
		luo_dian += fang * su * delta
		_jia_qu()
		queue_redraw()
	elif _tui_guo:
		_yu._shi_fang_miao_zhun()  # 松手即放


func _jia_qu() -> void:
	# 落点夹取：夹到射程圈上（到最大射程停住）——无限世界（2026-11-29）不再夹房间，四向随便指
	var xiang := luo_dian - _yu.global_position
	var chao := xiang.length() - she_cheng()
	if chao > 0.0:
		luo_dian -= xiang.normalized() * chao
	_yu.miao_zhun_wei = luo_dian


func _draw() -> void:
	if not visible or _yu == null or not is_instance_valid(_yu):
		return
	var yu_wei := _yu.global_position
	var ban_jing := _yu.miao_zhun_ban_jing(_neng, _dang)
	var xiang := luo_dian - yu_wei
	# 射程圈
	draw_arc(yu_wei, she_cheng(), 0.0, TAU, YUAN_HU_DIAN_SHU, SHE_CHENG_SE, 3.0, true)
	# 鱼 → 落点
	if xiang.length() > 1.0:
		draw_line(yu_wei, luo_dian, XIAN_SE, 2.0)
	if Yu.MIAO_ZHUN_SHAN.has(_neng.bian_hao) and xiang.length() > 1.0:
		# 扇形技（批次 4）：玩家为圆心、指向落点的扇形（半角读表）——所见即所中
		var fang := xiang.normalized()
		var ban_jiao := deg_to_rad(_yu.miao_zhun_ban_jiao(_neng, _dang))
		var she := she_cheng()
		var dian_shu := 24
		var dian_m: PackedVector2Array = [yu_wei]
		for i in dian_shu + 1:
			dian_m.append(yu_wei + Vector2.RIGHT.rotated(fang.angle() - ban_jiao
					+ 2.0 * ban_jiao * float(i) / float(dian_shu)) * she)
		draw_colored_polygon(dian_m, REN_SE)
		draw_arc(yu_wei, she, fang.angle() - ban_jiao, fang.angle() + ban_jiao,
				YUAN_HU_DIAN_SHU / 2, LUO_SE, 3.0 + 1.5 * sin(_ji_shi * 6.0), true)
		draw_line(yu_wei, yu_wei + Vector2.RIGHT.rotated(fang.angle() - ban_jiao) * she, LUO_SE, 2.0)
		draw_line(yu_wei, yu_wei + Vector2.RIGHT.rotated(fang.angle() + ban_jiao) * she, LUO_SE, 2.0)
	else:
		# 落点圈（呼吸描边）
		draw_circle(luo_dian, ban_jing, LUO_TIAN_SE)
		draw_arc(luo_dian, ban_jing, 0.0, TAU, YUAN_HU_DIAN_SHU, LUO_SE, 3.0 + 1.5 * sin(_ji_shi * 6.0), true)
		# 刃身：以落点为中点、沿「鱼 → 落点」方向、宽 = 刃宽
		if Yu.MIAO_ZHUN_ZHI_XIAN.has(_neng.bian_hao) and xiang.length() > 1.0:
			var fang := xiang.normalized()
			var ce := Vector2(-fang.y, fang.x)
			var ban_kuan := _yu.miao_zhun_zhi_xian_kuan(_neng) * 0.5
			draw_colored_polygon(PackedVector2Array([
				luo_dian - fang * ban_jing - ce * ban_kuan,
				luo_dian + fang * ban_jing - ce * ban_kuan,
				luo_dian + fang * ban_jing + ce * ban_kuan,
				luo_dian - fang * ban_jing + ce * ban_kuan,
			]), REN_SE)
