extends Node2D
## 批次 28 全面体检驱动（2026-12-04）：
## 1) 特效库全键可解析（json + 帧数>0 + 帧图加载）
## 2) 主动技映射键逐技 bo_ming 试播（播完自毁）
## 3) 船招增强层 0.6 淡化 + CHUAN_KU 豁免
## 4) 9 持续型被动淡光环 0.35 + 反向确认（zq_* 不淡化）
## 5) CD 健康（全局 CD / mian_cd / CD_BIAO / 鳞光爆闪免 CD）
## 6) 时停/慢动作常量（账本开关 + ce_miao_zhun 口径核对）
## 7) 辅助技固定范围（300 / 112.5）

const SHI_BAI_XIAN := 240

var _dui_cuo := 0
var _yong_li_ji: Array[String] = []

func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	var chang: Node2D = (load("res://scenes/LianXiChang.tscn") as PackedScene).instantiate()
	add_child(chang)
	await _deng(30)
	var zhu: Node2D = chang.get("_zhu")
	var yu: Node2D = chang.get("_yu")
	_dui(zhu != null, "练习场主鱼就位")
	_dui(yu != null, "练习场玩家鱼就位")
	if yu != null:
		yu.zi_dong_yao_ji = false
	if zhu != null and zhu.get("yu_qun") != null:
		zhu.yu_qun.ting_zhi_shua_xin()
	await _deng(20)

	_yong_li_1_te_xiao_ku_quan_jian()
	await _yong_li_2_zhu_dong_ji_shi_bo(yu)
	await _yong_li_3_chuan_zhao_jian_ruo_ceng(yu)
	await _yong_li_4_bei_dong_dan_guang_huan(yu)
	await _yong_li_5_cd_jian_kang()
	_yong_li_6_shi_ting_chang_liang()
	await _yong_li_7_fu_zhu_fan_wei(yu)

	# 收尾：停音频再退场（不 queue_free 播放器：YinXiang._exit_tree 还会来停它们）
	for jie_dian in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		(jie_dian as AudioStreamPlayer).stop()
	for jie_dian in get_tree().root.find_children("*", "AudioStreamPlayer2D", true, false):
		(jie_dian as AudioStreamPlayer2D).stop()
	await get_tree().process_frame
	print("体检结果：通过 %d，失败 %d" % [_yong_li_ji.size() - _dui_cuo, _dui_cuo])
	get_tree().quit(1 if _dui_cuo > 0 else 0)

# ---------- 用例 1：特效库全键可解析 ----------
func _yong_li_1_te_xiao_ku_quan_jian() -> void:
	var zong_shu: int = TeXiaoKuZiYuan.ZI_YUAN.size()
	var huai_jian: Array[String] = []
	var zhen_zong: int = 0
	for jian in TeXiaoKuZiYuan.ZI_YUAN.keys():
		var zi: Dictionary = TeXiaoKuZiYuan.ZI_YUAN[jian]
		var jie: Dictionary = XiangSuTeXiao.qu_lu(zi["lu"])
		if jie.is_empty():
			huai_jian.append(String(jian) + ":json不可读")
			continue
		var kuang: SpriteFrames = jie["kuang"]
		var zhen_shu: int = kuang.get_frame_count(&"bao")
		if zhen_shu <= 0:
			huai_jian.append(String(jian) + ":帧数为0")
			continue
		for di in zhen_shu:
			if kuang.get_frame_texture(&"bao", di) == null:
				huai_jian.append(String(jian) + ":第%d帧图加载失败" % di)
				break
		zhen_zong += zhen_shu
	_dui(huai_jian.is_empty(), "用例1 特效库全键解析：%d 键全过（json+帧数+帧图），坏键=%s" % [zong_shu, str(huai_jian)])
	_dui(zhen_zong > 0, "用例1 总帧数 %d > 0" % zhen_zong)
	print("用例1 特效库键数=%d 总帧数=%d" % [zong_shu, zhen_zong])

# ---------- 用例 2：主动技映射键逐技试播（播完自毁） ----------
func _yong_li_2_zhu_dong_ji_shi_bo(yu: Node2D) -> void:
	var wei: Vector2 = yu.global_position + Vector2(120.0, -60.0)
	var bo_chu: Array[String] = []
	var kong: Array[String] = []
	var bo_jie: Array[Node2D] = []
	for jian_hao in TeXiaoKu.JI_NENG_KU.keys():
		var jian: StringName = TeXiaoKu.JI_NENG_KU[jian_hao]
		var node: Node2D = TeXiaoKu.bo_ming(jian, self, wei, 200.0, {&"mian_cd": true})
		if node == null:
			kong.append(String(jian_hao) + "->" + String(jian))
		else:
			bo_chu.append(String(jian))
			bo_jie.append(node)
	_dui(kong.is_empty(), "用例2 主动技映射键逐技试播：%d 键全部出特效，空播=%s" % [TeXiaoKu.JI_NENG_KU.size(), str(kong)])
	print("用例2 试播键数=%d（%s）" % [bo_chu.size(), ",".join(bo_chu)])
	# 播完自毁：按真实秒数轮询（大招加料尾巴最长，给足 12s），全部自毁才算过
	var deng_zong := 0.0
	while deng_zong < 12.0:
		var hai_zai := 0
		for jie_dian in bo_jie:
			if is_instance_valid(jie_dian):
				hai_zai += 1
		if hai_zai == 0:
			break
		await get_tree().create_timer(0.5).timeout
		deng_zong += 0.5
	var can_liu: int = 0
	for jie_dian in get_tree().root.find_children("*", "PixelVfxNode", true, false):
		if (jie_dian as Node2D).get_parent() == self:
			can_liu += 1
	_dui(can_liu == 0, "用例2 试播播完自毁：等 %.1fs 后残留 %d 个" % [deng_zong, can_liu])

# ---------- 用例 3：船招增强层 0.6 淡化 + CHUAN_KU 豁免 ----------
func _yong_li_3_chuan_zhao_jian_ruo_ceng(yu: Node2D) -> void:
	var chuan_chang: PackedScene = load("res://scenes/JiQiChuan.tscn")
	var chuan: Node2D = chuan_chang.instantiate()
	chuan.set("chuan_xing", 1)
	chuan.set("wan_jia", yu)
	add_child(chuan)
	chuan.set_physics_process(false)
	chuan.process_mode = Node.PROCESS_MODE_DISABLED
	if chuan.get("_gong_ji_dingshi") != null:
		(chuan.get("_gong_ji_dingshi") as Timer).stop()
	await get_tree().process_frame
	var wei: Vector2 = chuan.global_position + Vector2(80.0, -40.0)
	var jia_ceng: Node2D = chuan._ran_te_jie(&"fb_shou_ji", wei, 160.0)
	_dui(jia_ceng != null, "用例3 船招增强层 fb_shou_ji 出特效")
	if jia_ceng != null:
		_dui(_xiang_deng(jia_ceng.modulate.a, JiQiChuan.CHUAN_JIA_CENG_JIAN_RUO),
				"用例3 增强层透明度 %.3f ≈ 0.6（批次26 口径）" % jia_ceng.modulate.a)
		_dui(_xiang_deng(jia_ceng.scale.x, 160.0 / TeXiaoKu.XIN_KU_JI_ZHUN * JiQiChuan.CHUAN_JIA_CENG_JIAN_RUO),
				"用例3 增强层 scale %.3f ≈ 基准×0.6" % jia_ceng.scale.x)
	# CHUAN_KU 本体不乘 0.6
	var chuan_ben: Node2D = chuan._ran_te_jie(&"chuan_zha_dan", wei, 244.0)
	_dui(chuan_ben != null, "用例3 CHUAN_KU 本体 chuan_zha_dan 出特效")
	if chuan_ben != null:
		_dui(_xiang_deng(chuan_ben.modulate.a, 1.0),
				"用例3 CHUAN_KU 本体透明度 %.3f == 1.0（不乘 0.6）" % chuan_ben.modulate.a)
		var zi: Dictionary = TeXiaoKuZiYuan.ZI_YUAN[&"chuan_zha_dan"]
		var ke_jian: float = XiangSuTeXiao.ke_jian_kuan(XiangSuTeXiao.qu_lu(zi["lu"]))
		_dui(_xiang_deng(chuan_ben.scale.x, 244.0 / ke_jian),
				"用例3 CHUAN_KU 本体 scale %.3f ≈ 基准（无 0.6）" % chuan_ben.scale.x)
	if is_instance_valid(jia_ceng):
		jia_ceng.queue_free()
	if is_instance_valid(chuan_ben):
		chuan_ben.queue_free()
	chuan.queue_free()
	await get_tree().process_frame

# ---------- 用例 4：9 持续型被动淡光环 0.35 + 反向确认 ----------
func _yong_li_4_bei_dong_dan_guang_huan(yu: Node2D) -> void:
	var jiu_ge: Array[StringName] = [&"shun_feng_yi", &"you_ming_ti", &"xing_zuo_yu_hui",
			&"ju_qun", &"xian_shan_zhi_bei", &"xing_yu_ling_yu", &"shen_shang_xian",
			&"yin_ni_qi_xi", &"ling_min_wei_qi"]
	var huai: Array[String] = []
	for bian in jiu_ge:
		var huan: Node2D = TeXiaoKu.bo_dan_guang_huan(yu, bian, 1.2)
		if huan == null:
			huai.append(String(bian) + ":未挂环")
			continue
		var key_name: String = "dan_guang_huan_" + String(bian)
		var gua: Node2D = yu.get_meta(key_name, null)
		if gua == null or gua != huan:
			huai.append(String(bian) + ":meta未回挂")
	await get_tree().create_timer(0.6).timeout  # 0.25s 淡入完成（按真实秒数等，帧率无关）
	for bian in jiu_ge:
		var gua: Node2D = yu.get_meta("dan_guang_huan_" + String(bian), null)
		if gua == null or not is_instance_valid(gua):
			huai.append(String(bian) + ":环已丢")
			continue
		if not _xiang_deng(gua.modulate.a, 0.35):
			huai.append(String(bian) + ":透明度%.3f≠0.35" % gua.modulate.a)
		if gua.get("texture") != TeXiaoKu.DAN_GUANG_HUAN_TU:
			huai.append(String(bian) + ":贴图≠bo_dan_guang_huan")
	_dui(huai.is_empty(), "用例4 9 持续型被动淡光环：%s" % (str(huai) if not huai.is_empty() else "全过（透明度≈0.35、贴图=淡光环）"))
	# 续期不重复挂环
	var shan: Node2D = yu.get_meta("dan_guang_huan_xian_shan_zhi_bei", null)
	TeXiaoKu.bo_dan_guang_huan(yu, &"xian_shan_zhi_bei", 1.2)
	var shan_er: Node2D = yu.get_meta("dan_guang_huan_xian_shan_zhi_bei", null)
	_dui(shan == shan_er, "用例4 同一被动续期复用同一光环（不重复挂）")
	# 反向确认：玩家增强层（zq_*）不被 0.35 / 0.6 稀释
	var zeng_ceng: Node2D = TeXiaoZengQiang.bo(&"zq_tai_sui_halo", self, yu.global_position + Vector2(60.0, 40.0),
			100.0, {&"chi_xu": 1.0})
	_dui(zeng_ceng != null, "用例4 zq_* 玩家增强层出特效")
	if zeng_ceng != null:
		_dui(_xiang_deng(zeng_ceng.modulate.a, 1.0), "用例4 zq_* 增强层透明度 %.3f == 1.0（未被淡化）" % zeng_ceng.modulate.a)
		_dui(zeng_ceng.z_index == 6, "用例4 zq_* 增强层 z_index=%d（增强层专属，非光环 -1）" % zeng_ceng.z_index)
	# 反向确认：船招增强层常量与玩家增强层无关（0.6 只在船招分支）
	_dui(JiQiChuan.CHUAN_JIA_CENG_JIAN_RUO == 0.6 and TeXiaoKu.DAN_GUANG_HUAN_TU != null,
			"用例4 淡化常量隔离：船招 0.6 / 光环贴图独立")
	# 清理光环，避免影响后续用例与退场
	for bian in jiu_ge:
		var gua: Node2D = yu.get_meta("dan_guang_huan_" + String(bian), null)
		if gua != null and is_instance_valid(gua):
			gua.queue_free()
		yu.remove_meta("dan_guang_huan_" + String(bian))
	if is_instance_valid(zeng_ceng):
		zeng_ceng.queue_free()
	await get_tree().process_frame

# ---------- 用例 5：CD 健康 ----------
func _yong_li_5_cd_jian_kang() -> void:
	var wei := Vector2(40.0, 40.0)
	var shou_fa: Node2D = TeXiaoKu.bo_ming(&"jn_yu_lei", self, wei, 120.0)
	_dui(shou_fa != null, "用例5 全局 CD：首次 bo_ming（无 mian_cd）放行")
	var zai_fa: Node2D = TeXiaoKu.bo_ming(&"jn_yu_lei", self, wei, 120.0)
	_dui(zai_fa == null and TeXiaoKu._quan_ju_bei_lan, "用例5 全局 CD：1.5s 内重播被拦（拦截≠缺失）")
	_dui(TeXiaoKu.TE_XIAO_NEI_ZHI_CD == 1500, "用例5 特效内建全局 CD=%dms（1500 口径）" % TeXiaoKu.TE_XIAO_NEI_ZHI_CD)
	_dui(TeXiaoKu.CD_BIAO.size() == 8 and int(TeXiaoKu.CD_BIAO[&"lie_shou_zhi_jue"]) == 500,
			"用例5 短 CD 表 8 条（杀手锏双键+电感+5 光环脉冲）、杀手锏 500ms")
	# 鳞光爆闪免 CD 层：连播两次都放行
	var lin_yi: Node2D = TeXiaoKu.bo_ming(&"jn_lin_guang_bao_shan", self, wei, 300.0, {&"mian_cd": true})
	var lin_er: Node2D = TeXiaoKu.bo_ming(&"jn_lin_guang_bao_shan", self, wei, 300.0, {&"mian_cd": true})
	_dui(lin_yi != null and lin_er != null, "用例5 鳞光爆闪 mian_cd 免全局 CD 连播放行（批次18 口径）")
	if is_instance_valid(shou_fa):
		shou_fa.queue_free()
	if is_instance_valid(lin_yi):
		lin_yi.queue_free()
	if is_instance_valid(lin_er):
		lin_er.queue_free()
	await get_tree().process_frame

# ---------- 用例 6：时停/慢动作常量 ----------
func _yong_li_6_shi_ting_chang_liang() -> void:
	var zhu_jiao_ben: GDScript = load("res://scripts/main.gd")
	var chang_liang: Dictionary = zhu_jiao_ben.get_script_constant_map()
	var huan_chong: float = float(chang_liang.get("ZHUAN_SHU_SHI_TING_HUAN_CHONG", -1.0))
	_dui(_xiang_deng(huan_chong, 0.8), "用例6 脱手技时停缓冲 %.3f s（ce_miao_zhun 口径 0.8）" % huan_chong)
	var hua_dong: float = float(chang_liang.get("ZHUAN_SHU_JING_TOU_HUA_DONG", -1.0))
	var ting_dun: float = float(chang_liang.get("ZHUAN_SHU_LUO_DING_TING_DUN", -1.0))
	var ting_liu: float = float(chang_liang.get("ZHUAN_SHU_HUI_FU_HOU_TING_LIU", -1.0))
	var hui_hua: float = float(chang_liang.get("ZHUAN_SHU_JING_TOU_HUI_HUA", -1.0))
	var liu_su: float = float(chang_liang.get("MAN_FANG_ZUI_DI_LIU_SU", -1.0))
	var hui_se: float = float(chang_liang.get("SHI_TING_HUI_QU_SE", -1.0))
	_dui(_xiang_deng(hua_dong, 1.2), "用例6 大招镜头滑动 %.3f s" % hua_dong)
	_dui(_xiang_deng(ting_dun, 0.3), "用例6 大招落定停顿 %.3f s（paused=true 树暂停口径）" % ting_dun)
	_dui(_xiang_deng(ting_liu, 0.5) and _xiang_deng(hui_hua, 0.6),
			"用例6 大招恢复停留 %.3f s + 镜头回滑 %.3f s" % [ting_liu, hui_hua])
	_dui(_xiang_deng(liu_su, 0.02), "用例6 慢动作最低流速 %.3f（Engine.time_scale 口径）" % liu_su)
	_dui(_xiang_deng(hui_se, 0.85), "用例6 时停回去色 %.3f s（ce_miao_zhun 断言一致）" % hui_se)
	_dui(ZhangBen.jin_hua_dong_jie == false, "用例6 进化时停走账本开关 jin_hua_dong_jie（bool，非 time_scale）")
	var jin_hua_jiao_ben: GDScript = load("res://scripts/jin_hua_yan_chu.gd")
	_dui(_xiang_deng(float(jin_hua_jiao_ben.get("HUI_QU_SE")), 0.9), "用例6 进化演出时停灰去色 0.9")

# ---------- 用例 7：辅助技固定范围 ----------
func _yong_li_7_fu_zhu_fan_wei(yu: Node2D) -> void:
	_dui(_xiang_deng(yu._fu_zhu_gu_ding_ban_jing(load("res://data/nengli/xuan_wo.tres")), 300.0),
			"用例7 漩涡固定范围 300px（批次20 口径）")
	_dui(_xiang_deng(yu._fu_zhu_gu_ding_ban_jing(load("res://data/nengli/you_er_qi_pao.tres")), 300.0),
			"用例7 诱饵气泡固定范围 300px")
	_dui(_xiang_deng(yu._fu_zhu_gu_ding_ban_jing(load("res://data/nengli/ying_ke_hu_ti.tres")), 112.5),
			"用例7 硬壳护体固定范围 112.5px")
	_dui(_xiang_deng(yu._fu_zhu_gu_ding_ban_jing(load("res://data/nengli/ni_liu_shan_bi.tres")), 112.5),
			"用例7 逆流闪避固定范围 112.5px")
	_dui(_xiang_deng(Yu.FU_ZHU_FAN_WEI_FENG_DING, 300.0), "用例7 辅助技封顶常量 300px")

# ---------- 工具 ----------
func _deng(zhen_shu_liang: int) -> void:
	for _i in zhen_shu_liang:
		await get_tree().process_frame

func _xiang_deng(shi: float, wang: float, rong := 0.01) -> bool:
	return absf(shi - wang) <= rong

func _dui(yao: bool, shuo: String) -> void:
	if yao:
		_yong_li_ji.append("PASS " + shuo)
		print("PASS " + shuo)
	else:
		_dui_cuo += 1
		_yong_li_ji.append("FAIL " + shuo)
		print("FAIL " + shuo)
		if _dui_cuo >= SHI_BAI_XIAN:
			print("失败超上限，提前退出")
			get_tree().quit(1)
