extends Node2D
class_name YuRigYingLing
# 进化形态骨骼动画显示层（玩家鱼用）：
# 挂在 Yu 场景根节点下、与 $AnimatedSprite2D 并列。进化成 30 个形态之一时，
# 用它替换 6 帧序列帧外观；没有 rig 的形态自动回退（显示层保持隐藏）。
# 变换同步：位置/缩放/旋转/染色/翻转每帧镜像自 $AnimatedSprite2D，
# 因此 yu.gd 里既有的 flip_h / modulate / rotation / 升级脉冲逻辑一行不用改。
# 动画映射：you→you_yong（移动循环）、chi→ken_shi（吃一口）、bei→bei_chi（被吃掉消失）

const ZHONG_XIN := Vector2(512.0, 512.0)  # rig 画布中心（1024x1024 原画坐标）
# 每形态内容占比改为按原画实测（JinHuaRigKu.NEI_RONG_BI_BIAO，0.83~0.99）：
# 旧的全局 0.86 会让大内容占比的形态渲染偏大最多 ~13%，吃/被吃判定区与外观对不上

var ben_ti: AnimatedSprite2D = null  # 同步源（玩家鱼场景里的 AnimatedSprite2D）
var _rig: Node2D = null              # 当前实例化的 rig 场景根
var _dong: StringName = &"you_yong"
var _chi_sheng_yu := 0.0             # 吃动画剩余秒数
var _k := 0.2                        # 基准缩放：sprite 内容宽 → rig 内容宽
var _bi := 0.86                      # 当前形态原画内容占比（xian_shi 时按 bian_hao 取实测值）
var _pan := {}                       # 当前形态判定区实测数据（JinHuaRigKu.pan_ding）


func _ready() -> void:
	if ben_ti == null:
		ben_ti = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	visible = false


func zai_bo() -> bool:
	# 当前是否有 rig 在显示
	return visible and _rig != null and is_instance_valid(_rig)


func xian_shi(bian_hao: StringName) -> bool:
	# 切到指定进化形态的 rig；返回 false = 没有该 rig（调用方保留序列帧外观）
	xian_shi_kong()
	if not JinHuaRigKu.you(bian_hao):
		return false
	var ps := JinHuaRigKu.chang_jing(bian_hao)
	if ps == null:
		return false
	_rig = ps.instantiate() as Node2D
	if _rig == null:
		return false
	_rig.name = "Rig"
	add_child(_rig)
	_bi = JinHuaRigKu.nei_rong_bi(bian_hao)
	_pan = JinHuaRigKu.pan_ding(bian_hao)
	_k = _ji_suan_suo_fang()
	_bofang(&"you_yong")
	_dong = &"you_yong"
	_chi_sheng_yu = 0.0
	visible = true
	return true


func xian_shi_kong() -> void:
	# 收起 rig（回退序列帧外观时调用）
	if _rig != null and is_instance_valid(_rig):
		_rig.queue_free()
	_rig = null
	visible = false
	_chi_sheng_yu = 0.0
	_pan = {}


func zui_pian_yi() -> Vector2:
	# 嘴部判定区偏移（父节点局部坐标，已含左右翻转）：rig 原画坐标 → 游戏坐标
	# 没在播 rig 时返回零向量 = 旧行为（判定区在鱼身中心）
	if _pan.is_empty():
		return Vector2.ZERO
	var f := -1.0 if (ben_ti != null and ben_ti.flip_h) else 1.0
	var wei: Vector2 = _pan[&"zui"]
	return (wei - ZHONG_XIN) * _k * Vector2(f, 1.0)


func qu_zhong_pian_yi() -> Vector2:
	# 被吃区中心偏移（父节点局部坐标，已含左右翻转）
	if _pan.is_empty():
		return Vector2.ZERO
	var f := -1.0 if (ben_ti != null and ben_ti.flip_h) else 1.0
	var wei: Vector2 = _pan[&"zhong"]
	return (wei - ZHONG_XIN) * _k * Vector2(f, 1.0)


func qu_gan_ban_jing() -> float:
	# 被吃区半径（父节点局部坐标）：躯干厚度的一半，钳到与旧判定（55px）同一量级
	if _pan.is_empty():
		return 55.0
	return clampf(_pan[&"qu_gan_gao"] * _k * 0.5, 42.0, 92.0)


func bo_chi() -> void:
	# 吃：播一次 ken_shi（0.7 秒）后自动回 you_yong
	if not zai_bo():
		return
	_bofang(&"ken_shi")
	_dong = &"ken_shi"
	_chi_sheng_yu = 0.7


func bo_bei_chi() -> void:
	# 被吃掉：播 bei_chi（0.55 秒收缩消失），由调用方等它演完再切场景
	if not zai_bo():
		return
	_bofang(&"bei_chi")
	_dong = &"bei_chi"
	_chi_sheng_yu = 0.0


func _bofang(ming: StringName) -> void:
	if _rig == null:
		return
	var ap := _rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap != null and ap.has_animation(ming):
		ap.play(ming)


func _ji_suan_suo_fang() -> float:
	# 让 rig 看起来和原序列帧一样大：量 sprite 可见内容宽，换算缩放
	if ben_ti == null or ben_ti.sprite_frames == null:
		return 0.2
	var dong := &"you"
	if not ben_ti.sprite_frames.has_animation(dong):
		return 0.2
	var tu := ben_ti.sprite_frames.get_frame_texture(dong, 0)
	if tu == null:
		return 0.2
	var kuan := TiXingGuiYi.nei_rong_kuan_gao(tu).x
	return maxf(0.04, kuan / (1024.0 * _bi))


func _process(delta: float) -> void:
	if _rig == null or not is_instance_valid(_rig):
		return
	# 镜像 AnimatedSprite2D 的变换：翻转决定 x 方向，内容中心始终压在父节点原点
	var jing := ben_ti
	var f := 1.0
	var jing_suo := Vector2.ONE
	if jing != null:
		f = -1.0 if jing.flip_h else 1.0
		jing_suo = jing.scale
	var sx := _k * f * jing_suo.x
	var sy := _k * jing_suo.y
	scale = Vector2(sx, sy)
	# y 向再叠本体序列帧的显示偏移（2026-11-27 流星跃悬空只抬本体，rig 每帧照抄跟抬；平时为 0）
	position = Vector2(-ZHONG_XIN.x * sx, -ZHONG_XIN.y * sy + (jing.position.y if jing != null else 0.0))
	if jing != null:
		rotation = jing.rotation
		modulate = jing.modulate
	# 吃动画计时结束 → 回移动循环
	if _chi_sheng_yu > 0.0:
		_chi_sheng_yu -= delta
		if _chi_sheng_yu <= 0.0 and _dong == &"ken_shi":
			_bofang(&"you_yong")
			_dong = &"you_yong"


static func jian_ui(bian_hao: StringName, kuan: float) -> Node2D:
	# UI 卡面预览：建一个「内容宽 ≈ kuan」的 rig 容器（没有 rig 返回 null）
	# 返回的容器由调用方 add_child 并摆位置；已设 PROCESS_MODE_ALWAYS（弹窗暂停时照常动）
	var ps := JinHuaRigKu.chang_jing(bian_hao)
	if ps == null:
		return null
	var bao := Node2D.new()
	bao.process_mode = Node.PROCESS_MODE_ALWAYS
	var rig := ps.instantiate() as Node2D
	if rig == null:
		bao.queue_free()
		return null
	bao.add_child(rig)
	var bi := JinHuaRigKu.nei_rong_bi(bian_hao)
	var k := (kuan / (1024.0 * bi)) if kuan > 1.0 else 0.2
	rig.scale = Vector2(k, k)
	rig.position = -ZHONG_XIN * k
	var ap := rig.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap != null and ap.has_animation(&"you_yong"):
		ap.play(&"you_yong")
	return bao
