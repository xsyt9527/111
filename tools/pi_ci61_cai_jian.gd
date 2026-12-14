extends SceneTree
# 批次61 截图中心放大裁剪（一次性工具，非门禁）：把三张取证图中心 30% 区域
# 最近邻放大 3 倍另存，供人工目检皮肤/染色效果
func _init() -> void:
	for i in 3:
		var yuan: Image = Image.load_from_file("D:/新游戏001/jie_tu/fu_rong_yan_cheng.png" if i == 0 else ("D:/新游戏001/jie_tu/fu_jin_hua_ran_se.png" if i == 1 else "D:/新游戏001/jie_tu/fu_shang_dian_an_niu.png"))
		var w := yuan.get_width()
		var h := yuan.get_height()
		var kuan := int(w * 0.3)
		var gao := int(h * 0.3)
		var kuang := Image.new()
		kuang.copy_from(yuan.get_region(Rect2i((w - kuan) / 2, (h - gao) / 2, kuan, gao)))
		kuang.resize(kuan * 3, gao * 3, Image.INTERPOLATE_NEAREST)
		var lu := "D:/新游戏001/jie_tu/_fang_da_%d.png" % (i + 1)
		var cuo := kuang.save_png(lu)
		print("cai_jian %d cuo_wu=%d" % [i + 1, cuo])
	quit(0)
