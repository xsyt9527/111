extends Node
# 批次 71（玩家自产序列帧美术接入）常景测试：
# A 7 鱼种 donghua SpriteFrames——帧数/帧尺寸/10fps 循环/AtlasTexture 切帧落位/yuzhong 接线
#   （批次 76 裁掉幽光晶蝶鱼 14→13；批次 78 裁掉微光群游鱼等 6 条轻作用区域鱼 13→7，
#    被裁鱼序列帧资产保留在 data/yuzhong 防回滚，只不再进验收清单）
# B 2 boss 不再借旗鱼帧（运行断言 + 源码钉死）；5 特效注册可播（切帧首帧渲染无错，只注册不接线）
# C 图鉴 7 鱼卡口径——dong_hua 首帧优先（自动跟随），鱼页 16 卡实例化渲染无错
# 测试纪律：退出码唯一门禁语言；不入树的节点 quit 前 free；打印文案不带「ERROR」字样。

var _tong := 0
var _guo := 0
var _hong: Array[String] = []

const YU_71 := [
	# (id, 帧数, 帧宽, 帧高, is_boss)——manifest_pici71_art.json 口径
	# 批次 78：微光群游鱼/锚链剃刀鱼/钟楼灯诱鱼/荧光洞鲶/森林荧光鲹/宝库守卫鱼六条轻作用鱼已裁，
	# 不再进验收清单（资产与 SpriteFrames 保留防回滚）
	[&"shan_hu_du_wei_yu", 6, 192, false],
	[&"jing_ci_du_wei_yu", 6, 192, false],
	[&"mang_yan_ji_yu", 6, 192, false],
	[&"re_quan_pen_kou_yu", 6, 192, false],
	[&"he_xin_xun_you_yu", 6, 256, false],
	[&"da_wang_wu_zei", 8, 384, true],
	[&"shen_yuan_li_wei_tan", 8, 384, true],
]

const TE_71 := [
	# (key, 帧数, fps, 循环, 帧宽, 帧高)——帧宽 960 = 大招冲击波 1920 走批次35缩放规则 0.5x
	[&"jn_da_zhao_chong_ji_bo", 4, 14.0, false, 960, 128],
	[&"tx_yun_xing_wei_yan", 6, 12.0, true, 256, 256],
	[&"tx_hai_xiao_pao_mo", 6, 12.0, true, 256, 256],
	[&"tx_hei_dong_xi_ji", 6, 12.0, true, 256, 256],
	[&"tx_shou_bian_guang_huan", 6, 12.0, true, 256, 256],
]


func _du(tiao_jian: bool, shuo: String) -> bool:
	_tong += 1
	if tiao_jian:
		_guo += 1
		print("  [绿] ", shuo)
	else:
		_hong.append(shuo)
		printerr("  [红] ", shuo)
	return tiao_jian


func _dui(a, b, shuo: String) -> bool:
	return _du(a == b, "%s（实际 %s / 期望 %s）" % [shuo, str(a), str(b)])


func _ready() -> void:
	print("== 批次 71 常景：序列帧美术接入（7 鱼种 / boss 换自有 8 帧 / 5 特效注册 / 图鉴口径） ==")
	_chang_jing_A()
	_chang_jing_B()
	await _chang_jing_C()
	print("批次71 汇总：%d/%d 绿" % [_guo, _tong])
	print("Results: %d passed, %d failed" % [_guo, _hong.size()])
	if _hong.is_empty():
		print("全绿：批次 71 可以交付")
		get_tree().quit(0)
	else:
		for x in _hong:
			printerr("红项：", x)
		printerr("批次 71 有红项，退出码 1")
		get_tree().quit(1)


# ================= A：13 鱼种序列帧接线（照抄老鱼 6zhen 管线口径） =================
func _chang_jing_A() -> void:
	print("---- A：7 鱼种 SpriteFrames 接线 ----")
	for xing in YU_71:
		var yu_id: StringName = xing[0]
		var zhen_shu: int = xing[1]
		var zhen_kuan: int = xing[2]
		var shi_boss: bool = xing[3]
		var yz: Resource = load("res://data/yuzhong/%s.tres" % yu_id)
		var dong: SpriteFrames = yz.get("dong_hua") if yz != null else null
		_du(dong != null and dong.has_animation(&"you"), "%s dong_hua 含 you 动画（接线到位）" % yu_id)
		_dui(dong.get_frame_count(&"you"), zhen_shu, "%s you 帧数" % yu_id)
		_dui(dong.get_animation_speed(&"you"), 10.0, "%s you 速度 10fps（manifest 口径）" % yu_id)
		_du(dong.get_animation_loop(&"you"), "%s you 循环播放" % yu_id)
		var qie_dui := true
		for i in range(zhen_shu):
			var z: Texture2D = dong.get_frame_texture(&"you", i)
			if not (z is AtlasTexture):
				qie_dui = false
				continue
			var at := z as AtlasTexture
			if at.region.position.x != float(i * zhen_kuan) or at.region.size != Vector2(zhen_kuan, zhen_kuan):
				qie_dui = false
			if not String(at.atlas.resource_path).ends_with("%s_%dzhen.png" % [yu_id, zhen_shu]):
				qie_dui = false
		_du(qie_dui, "%s %d 帧横排切帧落位（region 递进 + 源图 %s_%dzhen.png）" % [yu_id, zhen_shu, yu_id, zhen_shu])
		var tie: Texture2D = yz.get("tie_tu") if yz != null else null
		_du(tie != null and String(tie.resource_path).contains(String(yu_id)),
				"%s tie_tu 仍指向本鱼 id 命名贴图（批次59 契约不动）" % yu_id)
		if shi_boss:
			_du(dong.has_animation(&"gong"), "%s 含 gong 攻击动画（咬中临时替换口径）" % yu_id)
			_dui(dong.get_frame_count(&"gong"), 4, "%s gong 4 帧（0.4s 对齐 _bo_gong_ji 回切）" % yu_id)
			_du(not dong.get_animation_loop(&"gong"), "%s gong 非循环" % yu_id)


# ================= B：boss 不借旗鱼帧 + 5 特效注册可播 =================
func _chang_jing_B() -> void:
	print("---- B：boss 换自有 8 帧 / 特效注册 ----")
	# B1：运行断言——利维坦动画帧来自自有 8zhen 源图，不来自旗鱼
	var tan_yz: Resource = load("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
	var tan_dong: SpriteFrames = tan_yz.get("dong_hua")
	var tan_z0 := tan_dong.get_frame_texture(&"you", 0) as AtlasTexture
	_du(tan_z0 != null and String(tan_z0.atlas.resource_path).contains("shen_yuan_li_wei_tan_8zhen"),
			"利维坦 you 首帧源图 = 自有 8zhen（运行断言）")
	_du(tan_z0 == null or not String(tan_z0.atlas.resource_path).contains("qi_yu"),
			"利维坦动画帧不再来自旗鱼（运行断言）")
	# B2：源码钉死——yuzhong tres 全文无 qi_yu 借帧接线
	var tan_wen := FileAccess.get_file_as_string("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
	_du(not tan_wen.contains("qi_yu"), "利维坦 tres 源码钉死：无 qi_yu 借帧接线点")
	_du(tan_wen.contains("shen_yuan_li_wei_tan_8zhen.tres"),
			"利维坦 tres 源码钉死：dong_hua/gong_ji_dong_hua 指向自有 8zhen")
	var zei_wen := FileAccess.get_file_as_string("res://data/yuzhong/da_wang_wu_zei.tres")
	_du(zei_wen.contains("da_wang_wu_zei_8zhen.tres") and not zei_wen.contains("da_wang_wu_zei_1zhen.tres"),
			"大王乌贼 tres 接线升到自有 8zhen")
	# B3：5 特效注册可播（TeXiaoKu.you / qu_lu 解析 / bo_ming 切帧首帧渲染无错）
	var gen := Node2D.new()
	add_child(gen)
	for te in TE_71:
		var jian: StringName = te[0]
		var zhen_shu: int = te[1]
		var fps: float = te[2]
		var xun_huan: bool = te[3]
		var zhen_kuan: int = te[4]
		var zhen_gao: int = te[5]
		_du(TeXiaoKu.you(jian), "特效 %s 已注册进 ZI_YUAN（you 查询可用）" % jian)
		var zi := TeXiaoKu.zi_yuan(jian)
		_du(not zi.is_empty() and String(zi.get("lu", "")).contains(jian),
				"特效 %s 注册行 lu 路径对齐命名规范" % jian)
		var jie := XiangSuTeXiao.qu_lu(String(zi["lu"]))
		_du(not jie.is_empty(), "特效 %s JSON 解析成功（图集可 load）" % jian)
		var kuang: SpriteFrames = jie.get("kuang")
		_dui(kuang.get_frame_count(XiangSuTeXiao.DONG), zhen_shu, "特效 %s 帧数" % jian)
		_dui(kuang.get_animation_speed(XiangSuTeXiao.DONG), fps, "特效 %s fps（manifest 口径）" % jian)
		_du(kuang.get_animation_loop(XiangSuTeXiao.DONG) == xun_huan,
				"特效 %s 循环口径 %s" % [jian, str(xun_huan)])
		var z0 := kuang.get_frame_texture(XiangSuTeXiao.DONG, 0)
		_du(z0 != null and int(z0.get_width()) == zhen_kuan and int(z0.get_height()) == zhen_gao,
				"特效 %s 切帧首帧尺寸 %dx%d（渲染无错）" % [jian, zhen_kuan, zhen_gao])
		var fx := TeXiaoKu.bo_ming(jian, gen, Vector2.ZERO, 300.0, {})
		_du(fx != null and fx is AnimatedSprite2D, "特效 %s bo_ming 可播（返回 AnimatedSprite2D）" % jian)
		if fx != null:
			var fx_as := fx as AnimatedSprite2D
			_du(fx_as.is_playing() and fx_as.sprite_frames.has_animation(XiangSuTeXiao.DONG),
					"特效 %s 播放中且动画名对齐（bao）" % jian)
			_du(String(fx_as.get_meta(&"texiao_key", &"")) == String(jian),
					"特效 %s meta texiao_key 链路对齐" % jian)
			_du((fx_as.sprite_frames.get_frame_texture(XiangSuTeXiao.DONG, 0)) != null,
					"特效 %s 实例帧纹理非空" % jian)
			if xun_huan:
				_du(fx_as.sprite_frames.get_animation_loop(XiangSuTeXiao.DONG),
						"特效 %s 实例循环口径（chi_xu=%s 兜底收口）" % [jian, str(zi.get("chi_xu", 0.0))])
			else:
				_du(not fx_as.sprite_frames.get_animation_loop(XiangSuTeXiao.DONG),
						"特效 %s 实例非循环（播完 animation_finished 自毁）" % jian)
	# B4：只注册不接线——批次 72 才做技能/被动接线，JI_NENG_KU / BEI_DONG_KU 不得引用
	# （JI_NENG_KU 值为 StringName、BEI_DONG_KU 值为 {key, bei} 字典，两种形态都兼容）
	var jie_xian := true
	var jie_xian_2 := true
	for te in TE_71:
		var jian_wen := String(te[0])
		for neng in TeXiaoKu.JI_NENG_KU.values():
			var dai := &""
			if neng is Dictionary:
				dai = neng.get(&"dai", &"")
			elif neng is StringName or neng is String:
				dai = neng
			if String(dai) == jian_wen:
				jie_xian = false
		for bei in TeXiaoKu.BEI_DONG_KU.values():
			var bei_dai := &""
			if bei is Dictionary:
				bei_dai = bei.get(&"key", bei.get(&"dai", &""))
			elif bei is StringName or bei is String:
				bei_dai = bei
			if String(bei_dai) == jian_wen:
				jie_xian_2 = false
	_du(jie_xian, "5 特效未接进 JI_NENG_KU（本批次只注册，接线留批次 72）")
	_du(jie_xian_2, "5 特效未接进 BEI_DONG_KU（本批次只注册，接线留批次 72）")


# ================= C：图鉴 13 鱼卡口径（dong_hua 首帧优先，自动跟随） =================
func _chang_jing_C() -> void:
	print("---- C：图鉴 13 鱼卡口径 ----")
	var TuJianJiaoBen := load("res://scripts/tu_jian.gd")
	var yu_ka: Array = TuJianJiaoBen.YU_KA
	var yuan_wen := FileAccess.get_file_as_string("res://scripts/tu_jian.gd")
	_du(yuan_wen.contains("鱼卡面改用游动动画首帧") and yuan_wen.contains('get_frame_texture(&"you", 0)'),
			"tu_jian.gd 源码钉死：鱼卡面 dong_hua 首帧优先（对齐机械船卡口径）")
	_du(not yuan_wen.contains("wei_guang_qun_yu_cheng_qun.png"),
			"微光群游鱼已裁（批次 78），成群版卡面特殊位随卡移除")
	_du(ResourceLoader.exists("res://assets/sucai/shenhai_yu/wei_guang_qun_yu_cheng_qun.png"),
			"成群立绘资产保留防回滚（特殊位移除但素材不删）")
	var lu_biao := {}
	for ka in yu_ka:
		lu_biao[String(ka["id"])] = String(ka["path"])
	for xing in YU_71:
		var yu_id: StringName = xing[0]
		_du(lu_biao.has(String(yu_id)) and lu_biao[String(yu_id)] != "",
				"图鉴注册表含 %s 卡（path 指向 yuzhong tres）" % yu_id)
		var yz: Resource = load("res://data/yuzhong/%s.tres" % yu_id)
		var dong: SpriteFrames = yz.get("dong_hua") if yz != null else null
		var shou_zhen: Texture2D = null
		if dong != null and dong.has_animation(&"you"):
			shou_zhen = dong.get_frame_texture(&"you", 0)
		_du(shou_zhen != null, "图鉴卡 %s 首帧源可用（换贴图后图鉴自动跟随）" % yu_id)
	# 实例化图鉴场景：鱼页 16 卡渲染无错（新卡面首帧路径跑真管线）
	var tu_jian = load("res://scenes/TuJian.tscn").instantiate()
	add_child(tu_jian)
	await get_tree().process_frame
	tu_jian._qie_huan(&"yu")
	await get_tree().process_frame
	var ka_shu: int = tu_jian.wang_ge.get_child_count()
	_dui(ka_shu, 16, "鱼页实例化渲染 16 张卡无错（含批次 71 新图卡面；批次 76 裁 1 + 批次 78 裁 6 后 22→16）")
	tu_jian.queue_free()
	await get_tree().process_frame
