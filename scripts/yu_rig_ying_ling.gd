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
var _se_ban: Array = []              # 批次61：当前皮肤十色色板（空 = 默认原色 / 未知皮肤，不上梯度）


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
	_shua_xin_rig_ding_dian_se()  # 批次61：新 rig 落地即按当前皮肤色板染顶点色（无皮肤 = 全白原画）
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


# ---------- 批次61：进化形态染色管线（十色色板顶点梯度，替代单色 modulate 镜像） ----------

func ying_yong_pi_fu_se_ban(se_ban: Array) -> void:
	# 把当前皮肤十色色板交给 rig：单个 BodyMesh 是整张原画骨骼皮，没有分部位节点，
	# 改按顶点坐标取色板梯度染色（色板语义见 shang_dian.PI_FU_SE_BAN，批次61）。
	# 空色板（默认原色 / 未知皮肤）→ 顶点色全白 = 原画本色，行为与旧版完全一致。
	_se_ban = se_ban
	_shua_xin_rig_ding_dian_se()


func _shua_xin_rig_ding_dian_se() -> void:
	# 顶点染色：按顶点 x 从尾（左）到头（右）铺梯度，色板槽位按需求文档 §4 十色
	# 语义取用（批次61）。批次61修注（两轮根因）：
	# ① 旧分段让暗端（熔岩橙实测：描边 V0.07 / 暗基 V0.09 / 基 V0.22）占前 45% 顶点
	#   面积 → 暗端收窄到尾梢 6%，主体大面积落 亮基→高光；
	# ② 分段修正后渲染仍暗红棕——取证证实顶点色/modulate 全对，真根因是乘色数学：
	#   高饱和色板色（亮基 G/B 仅 0.18/0.12）乘亮粉原画把 G/B 通道压到 0.1 级，
	#   感知亮度（0.3R+0.59G+0.11B≈0.22）远低于 V 值，V 高 ≠ 视觉亮。
	#   → 最终顶点色统一向白 lerp 0.55：保留原画大部分亮度只叠色相梯度，
	#   观感 ≥ 原色 85%（清晰可辨不更暗），暗槽另做防黑保底（V≥0.35）。
	# modulate 镜像照旧只管状态演出色，与顶点色相乘互不覆盖。
	if _rig == null or not is_instance_valid(_rig):
		return
	var wang := _rig.get_node_or_null("Visuals/BodyMesh") as Polygon2D
	if wang == null:
		return
	var ding_dian := wang.polygon
	var shu := ding_dian.size()
	if shu <= 0:
		return
	var yan_se := PackedColorArray()
	yan_se.resize(shu)
	if _se_ban.size() < 10:
		for i in shu:
			yan_se[i] = Color.WHITE
		wang.vertex_colors = yan_se
		return
	var miao := _ti_liang(_se_ban[8])   # 9 描边深色（尾梢压深，防黑保底）
	var an := _ti_liang(_se_ban[0])     # 1 暗基色
	var ji := _ti_liang(_se_ban[1])     # 2 基色
	var liang: Color = _se_ban[2]       # 3 亮基色
	var gao: Color = _se_ban[3]         # 4 高光色
	var fa: Color = _se_ban[6]          # 7 发光色（嘴尖点睛）
	var zui_xiao := ding_dian[0].x
	var zui_da := zui_xiao
	for dian in ding_dian:
		zui_xiao = minf(zui_xiao, dian.x)
		zui_da = maxf(zui_da, dian.x)
	var kuan := maxf(zui_da - zui_xiao, 1.0)
	for i in shu:
		var t := clampf((ding_dian[i].x - zui_xiao) / kuan, 0.0, 1.0)
		var se: Color
		if t < 0.06:
			se = miao.lerp(an, t / 0.06)            # 尾梢 6%：描边深 → 暗基
		elif t < 0.18:
			se = an.lerp(ji, (t - 0.06) / 0.12)     # 尾段过渡：暗基 → 基色
		elif t < 0.42:
			se = ji.lerp(liang, (t - 0.18) / 0.24)  # 中段：基色 → 亮基
		elif t < 0.85:
			se = liang.lerp(gao, (t - 0.42) / 0.43) # 主体 43%：亮基 → 高光
		else:
			se = gao                                # 头部：高光铺满
		if t > 0.93:
			se = se.lerp(fa, (t - 0.93) / 0.07 * 0.3)  # 嘴尖 7% 叠 30% 发光色点睛
		yan_se[i] = se.lerp(Color.WHITE, 0.55)  # 批次61修注：向白混 55% 保原画亮度（防乘色压暗）
	wang.vertex_colors = yan_se


func _ti_liang(se: Color) -> Color:
	# 批次61修注：暗槽防黑保底——明度 V<0.35 时保色相、微降饱和提到 V=0.35
	#（描边可比基色深，但不能黑到乘穿原画纹理而隐形）
	if se.v >= 0.35:
		return se
	return Color.from_hsv(se.h, minf(se.s * 0.85, 0.9), 0.35, se.a)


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
