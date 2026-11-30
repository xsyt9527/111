extends Node2D
# 玩家头顶体型血条：hud2 贴图（空槽+红色填充层按比例裁剪）
# Main 挂上时设 top_level = true：脱离玩家鱼的根缩放，屏幕恒定大小；
# 每帧贴到鱼头顶（鱼基准身位 100px × 根缩放，条悬在其上方），血量比读账本（体型=血量）

const XUE_TI_KONG := preload("res://assets/sucai/hud/xue_ti_kong.png")  # 空槽（含心形图标/边框）
const XUE_TI_TIAN := preload("res://assets/sucai/hud/xue_ti_tian.png")  # 满血原图（左端裁剪出当前血量）

var mu_biao: Node2D = null  # 跟随的玩家鱼
var kuan := 96.0
var gao := 15.0
var bi_li := 1.0  # 当前血量比：当前体型/上限
var _shang_ci_bi := 1.0  # 上一帧血量比：掉血超过 2% 才播受击特效，回升不回放


func _process(_delta: float) -> void:
	if mu_biao == null or not is_instance_valid(mu_biao):
		return
	bi_li = clampf(ZhangBen.dang_qian_ti_xing / maxf(ZhangBen.ti_xing_shang_xian(), 0.01), 0.0, 1.0)
	# 鱼头顶世界位：基准贴图高 100px × 根缩放的 0.62（身高占比），再悬空 16px
	global_position = mu_biao.global_position + Vector2(0, -(100.0 * mu_biao.scale.y * 0.62 + 16.0))
	# v2 血条受击：掉血瞬间在血条上闪一下红（固定 UI 尺寸，不随体型放大）
	if bi_li < _shang_ci_bi - 0.02:
		TeXiaoKu.bo_ming(&"sys_xue_tiao", self, global_position + Vector2(0, -gao - 6.0), kuan * 1.5)
	_shang_ci_bi = bi_li
	queue_redraw()


func _draw() -> void:
	# 先铺整条空槽（含心形图标/边框），再从左端裁出当前血量的满血贴图段
	draw_texture_rect(XUE_TI_KONG, Rect2(-kuan * 0.5, -gao, kuan, gao), false)
	if bi_li > 0.0:
		draw_texture_rect_region(XUE_TI_TIAN,
				Rect2(-kuan * 0.5, -gao, kuan * bi_li, gao),
				Rect2(0.0, 0.0, XUE_TI_TIAN.get_width() * bi_li, float(XUE_TI_TIAN.get_height())))
