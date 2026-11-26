extends SceneTree
# TASK-032 验收截图：逐个播「新写/换绑的主动 + 32 条被动专属」并保存 PNG
# 用法（窗口模式，headless 无渲染不出图）：
#   Godot控制台.exe --path D:\新游戏001 --script res://tools/texiao/yan_shou_jietu_032.gd
# 输出：tools/texiao/jietu_032/<key>.png（每键一张中段帧）

const JI_HUO := [
	# 主动替换 6 条
	"jn_yu_lei", "jn_xue_xing", "jn_kuang_bao", "jn_qian_fu", "you_ling", "kong_jian",
	# 被动专属 32 条
	"bd_ning_jiao_tan_fu", "bd_ji_yin_she_lu", "bd_xie_ya_ji_dong", "bd_duo_tou_rong_cuo",
	"bd_ming_lei_lin", "bd_jin_shu_chi_li", "bd_ye_cha_fan", "bd_hua_xiang_yi",
	"bd_you_ling_chuan_hai", "bd_wang_ling_gu_qu", "bd_lie_kong_bu", "bd_po_jia_long_lin",
	"bd_gong_sheng_hai_kui", "bd_jin_shen_ji_ma", "bd_she_fa_pen_du", "bd_shun_feng_yi",
	"bd_gu_zhi_zhong_jia", "bd_you_ming_ti", "bd_xing_zuo_yu_hui", "bd_bao_lie_ti_zhi",
	"bd_xian_shan_zhi_bei", "bd_shen_yuan_zhuang_jia", "bd_xing_yu_ling_yu", "bd_ju_qun",
	"bd_xing_chuan_bo_san", "bd_ying_lin_fan_ji", "bd_du_ji_hu_ti", "bd_du_xian",
	"bd_jue_jing_fan_yao", "bd_shen_shang_xian", "bd_tan_shi_hui_fu", "bd_yin_ni_qi_xi",
]

const SHU_CHU := "res://tools/texiao/jietu_032"


func _initialize() -> void:
	_run()


func _run() -> void:
	root.size = Vector2(560, 400)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHU_CHU))
	var holder := Node2D.new()
	root.add_child(holder)
	await process_frame
	await process_frame
	var zhong := root.size * 0.5
	for key in JI_HUO:
		var zi: Dictionary = TeXiaoKuZiYuan.ZI_YUAN.get(key, {})
		if zi.is_empty():
			print(key, " | ZI_YUAN MISS")
			continue
		var can_shu := {}
		if bool(zi["xun_huan"]):
			can_shu["chi_xu"] = 1.2
		var fx := TeXiaoKu.bo_ming(StringName(key), holder, zhong, 170.0, can_shu)
		if fx == null:
			print(key, " | bo_ming NULL")
			continue
		# 播到中段再截：0.25 秒（帧率 30，约第 7 帧——多数特效的爆点/显形帧）
		var shi := 0.0
		while shi < 0.25 and is_instance_valid(fx):
			await process_frame
			shi += 1.0 / 60.0
		await RenderingServer.frame_post_draw
		var tu := root.get_texture()
		if tu != null:
			var img := tu.get_image()
			if img != null:
				img.save_png(ProjectSettings.globalize_path(SHU_CHU + "/" + key + ".png"))
		print(key, " | 截图完成")
		# 清场等特效自然走完一小段，防叠帧
		if is_instance_valid(fx):
			fx.queue_free()
		for i in 6:
			await process_frame
	print("全部完成: ", JI_HUO.size(), " 张")
	quit(0)
