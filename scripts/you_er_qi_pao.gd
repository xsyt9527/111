extends Node2D
class_name YouErQiPao
# 诱饵气泡：主动「诱饵气泡」吐出的常驻目标。
# 本体只负责“活着、漂着、被咬破时演出”；吸引谁、谁去咬，由 YuNpc 的目标选择负责。
const TE_XIAO := preload("res://scripts/te_xiao.gd")
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # 批次31：范围类固定伤害倍率入口
const PIAO_SU := 8.0  # 上浮速度（像素/秒）：让气泡看起来是“活的”
const PIAO_BAN_JING := 7.0  # 气泡半径（世界像素）

var chi_xu := 3.0  # 存在时长（秒）：施放时从能力表读
var ban_jing := 360.0  # 吸引半径（世界像素）：NPC 只在这个圈里被吸过来
var zha_yun := false  # 满档：被咬破时炸晕咬它的鱼
var sheng_yu := 3.0  # 剩余寿命（秒）
# 孔雀幻影：不是气泡，而是「长得像玩家」的假鱼；被咬时把毒/掉肉结算回真身
var wei_zhuang_frames: SpriteFrames = null  # 伪装用的鱼动画帧（空 = 原气泡外观）
var wei_zhuang_anim: StringName = &"you"
var huan_ying_zhu = null  # 真身（玩家）：被咬时回调它统一结算
var huan_ying_du := 0.0  # 咬幻影的 NPC 吃多少毒晕
var huan_ying_diao_rou := 0.0  # 咬幻影的 NPC 掉多少级体型
var bu_shang_fu := false  # 幻影不随水泡上浮

var _biao: AnimatedSprite2D
var _po_le := false
var _shi_qi_pao := false  # 当前是气泡外观（非幻影）：由 _draw 画，不再贴帧图
var _shi_jian := 0.0


func _ready() -> void:
	add_to_group("you_er_qi_pao")  # NPC 与测试都按组找，不靠节点名
	z_index = 5  # 盖在鱼上面：玩家一眼能看到诱饵
	sheng_yu = maxf(0.1, chi_xu)
	_biao = AnimatedSprite2D.new()
	if wei_zhuang_frames != null and wei_zhuang_frames.has_animation(wei_zhuang_anim) \
			and wei_zhuang_frames.get_frame_count(wei_zhuang_anim) > 0:
		# 孔雀幻影：直接套玩家当前的鱼动画，NPC 眼里就是另一条“玩家”
		_biao.sprite_frames = wei_zhuang_frames
		_biao.play(wei_zhuang_anim)
		_biao.modulate = Color(0.7, 0.9, 1.0, 0.6)
		add_child(_biao)
		return
	# 气泡外观走程序化绘制（#1，2026-11-27）：原先拿爆破四帧图的前两帧当常驻图，
	# 那两帧本身是方框占位，在场上就是一颗方块。被咬破的演出仍交给 jn_you_er 爆破特效。
	_shi_qi_pao = true
	add_child(_biao)
	queue_redraw()


func _process(delta: float) -> void:
	sheng_yu = maxf(0.0, sheng_yu - delta)
	if not bu_shang_fu:
		position.y -= PIAO_SU * delta  # 慢慢上浮：不是钉在原地的图标
	if _shi_qi_pao:
		_shi_jian += delta
		queue_redraw()  # 轻微呼吸：半径随时间起伏，像一颗活的水泡
	if sheng_yu <= 0.0:
		po(null)


func _draw() -> void:
	if not _shi_qi_pao:
		return
	var r := PIAO_BAN_JING * (1.0 + 0.06 * sin(_shi_jian * 3.0))
	draw_circle(Vector2.ZERO, r, Color(0.55, 0.85, 1.0, 0.22))  # 半透明水膜
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(0.75, 0.95, 1.0, 0.85), 1.0)  # 泡壁
	draw_circle(Vector2(-0.4, -0.45) * r, 1.6, Color(1.0, 1.0, 1.0, 0.9))  # 左上高光
	draw_arc(Vector2.ZERO, r * 0.7, PI * 0.75, PI * 1.05, 6, Color(1.0, 1.0, 1.0, 0.55), 1.0)  # 内圈反光


func bei_yao(yu) -> void:
	# 被 NPC 咬破：播完整四帧爆破；满档顺手炸晕咬它的鱼
	# 孔雀幻影：咬中的 NPC 统一由真身结算（毒晕 + 掉肉），同一目标只吃一次
	if _po_le:
		return
	_po_le = true
	# v2 金色气泡破裂：小尺寸固定（批次 11：旧像素泡回退退役，全走新库）
	TeXiaoKu.bo_ming(&"jn_you_er", get_parent(), global_position, 70.0)
	if huan_ying_zhu != null and is_instance_valid(huan_ying_zhu) \
			and huan_ying_zhu.has_method("_kong_que_ying_bei_yao"):
		huan_ying_zhu._kong_que_ying_bei_yao(yu, huan_ying_du, huan_ying_diao_rou)
	else:
		# 批次31：范围类固定伤害——咬破气泡的鱼吃「体型上限×0.2」直伤（无视敌人大小，boss 一样吃满）。
		# 幻影不算气泡：走上面真身统一结算，不在这里算；到期自爆（yu=null）也不算
		if yu != null and is_instance_valid(yu) and yu.has_method("shou_zhi_jie_shang"):
			yu.shou_zhi_jie_shang(ZhangBen.ti_xing_shang_xian() * SHU_ZHI.KONG_FAN_GU_DING_SHANG_HAI_BEI)
		if zha_yun and yu != null and is_instance_valid(yu) and yu.has_method("jia_du_yun"):
			yu.jia_du_yun(ZhangBen.KONG_ZHI_SHANG_XIAN)
	queue_free()


func po(yu = null) -> void:
	# 到期 / 被咬破共用出口：没被咬也播一次破裂，避免气泡凭空消失
	bei_yao(yu)
