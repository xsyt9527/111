extends Node2D
# 批次 66（2026-12-07）图鉴收录奖励页截图：鱼分类卡片带「收录可领 +N 珍珠 / 收录奖励已领」角标。
# 存档走临时路径（不碰真实进度）；lan_yu/zong_yu 已领、qi_yu 旧档已收录，其余可领，一眼看出三态。

const CHANG_JING := preload("res://scenes/TuJian.tscn")
const LIN_SHI_DANG := "user://pi_ci66_jie_tu_lin_shi.json"


func _ready() -> void:
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		cun.lu_jing = LIN_SHI_DANG
		cun.zai_ru()  # 临时空档回默认，下面的展示态只在内存里（不写真实存档）
		cun.yi_ling_tu_jian_jiang.append(&"lan_yu")   # 已发奖 → 已领
		cun.yi_ling_tu_jian_jiang.append(&"zong_yu")  # 已发奖 → 已领
		cun.yi_chi_yu_zhong.append(&"qi_yu")          # 旧档已收录 → 视为已领
	var ye := CHANG_JING.instantiate()
	add_child(ye)
	ye._qie_huan(&"yu")  # 切到「鱼」分类：22 张鱼卡全部带收录奖励角标
	await get_tree().process_frame
	await get_tree().process_frame
	var tu := get_viewport().get_texture().get_image()
	tu.save_png("res://jie_tu/pi_ci66_tu_jian.png")
	print("截图完成：res://jie_tu/pi_ci66_tu_jian.png")
	get_tree().quit()
