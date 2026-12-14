extends CanvasLayer
# 成就页（主界面入口）：显示成就值 + 全部形态（进化形态 + 鱼种），花成就值买断解锁
# 批次 15 改版：技能商店下架，商品 = 形态；买断即解锁，开局在形态选择页直接可选
# 价格与解锁逻辑全在 CunDang（唯一数据源）；本页只做展示与调用，不自己记状态
# 批次 54：珍珠奖励展示位——形态成就卡 + 新成就卡都带珍珠奖励徽标（已领亮金 / 未领暗金）；
# 形态之外的长线成就（含「猎杀精英 x/y」）在网格尾部补卡，进度数据全读 CunDang

@onready var fan_hui: Button = $FanHui
@onready var chong_zhi: Button = $ChongZhi
@onready var que_ren: ConfirmationDialog = $QueRen
@onready var cheng_jiu_zhi: Label = $ChengJiuZhi
@onready var shuo_ming: Label = $ShuoMing
@onready var diao_shi: Button = $DiaoShi
@onready var wang_ge: GridContainer = $GunDong/WangGe


func _ready() -> void:
	get_tree().paused = false
	fan_hui.pressed.connect(_on_fan_hui_pressed)
	chong_zhi.pressed.connect(_on_chong_zhi_pressed)
	que_ren.confirmed.connect(_on_chong_zhi_que_ren)
	diao_shi.visible = _ce_shi_mo_shi()  # 批次 62：只在明确测试模式露出（原 debug 构建全显，普通玩家路径太显眼）
	diao_shi.pressed.connect(_on_diao_shi_pressed)
	_shua_xin()


func _ce_shi_mo_shi() -> bool:
	# 批次 62：明确测试模式 = 环境变量 CE_SHI_BAN=1 或 user args 含 --ce-shi-ban（与 neng_li_ui 同口径）
	if OS.get_environment("CE_SHI_BAN") == "1":
		return true
	return OS.get_cmdline_user_args().has("--ce-shi-ban")


func _shua_xin() -> void:
	cheng_jiu_zhi.text = "成就值：%d" % CunDang.cheng_jiu_zhi
	var mai_duan := CunDang.yong_jiu_xing_tai.size()
	var quan_bu := CunDang.suo_you_xing_tai()
	shuo_ming.text = "每次通关 +10。已买断 %d / %d 个形态。买断的形态立刻永久解锁，开局直接可选。" \
			% [mai_duan, quan_bu.size()]
	for zi in wang_ge.get_children():
		wang_ge.remove_child(zi)
		zi.queue_free()
	for xt in quan_bu:
		_jia_ka(xt)
	# 批次 54：形态之外的新成就卡（进度 + 珍珠奖励徽标）——「猎杀精英 x/y」的展示位在这
	for id in CunDang.CHENG_JIU_MING:
		_jia_xin_cheng_jiu_ka(id)


func _jia_bao_shi(you: VBoxContainer, id: StringName) -> void:
	# 珍珠奖励徽标：显示该成就对应珍珠数（CHENG_JIU_ZHEN_ZHU 唯一数据源）；
	# 已领（yi_ling_cheng_jiu 有记录）亮金「已领奖励 ✓」，未领暗金「奖励 N 珍珠」
	var jiang := int(CunDang.CHENG_JIU_ZHEN_ZHU.get(id, 0))
	if jiang <= 0:
		return
	var yi_ling := CunDang.yi_ling_cheng_jiu.has(id)
	var hui := Label.new()
	hui.text = ("已领奖励 ✓ %d 珍珠" if yi_ling else "奖励 %d 珍珠") % jiang
	hui.add_theme_font_size_override("font_size", 13)
	hui.add_theme_color_override("font_color",
			Color(0.98, 0.82, 0.35) if yi_ling else Color(0.6, 0.56, 0.4))
	you.add_child(hui)


func _jia_xin_cheng_jiu_ka(id: StringName) -> void:
	# 批次 54：新成就卡（形态成就之外的长线成就）：成就名 + 进度行 + 珍珠奖励徽标
	var ka := PanelContainer.new()
	ka.custom_minimum_size = Vector2(370, 0)
	var yang_shi := StyleBoxFlat.new()
	yang_shi.bg_color = Color(0.08, 0.1, 0.06, 0.92)  # 灰金底：与形态卡（深海蓝）区分开
	yang_shi.set_corner_radius_all(10)
	yang_shi.set_border_width_all(1)
	yang_shi.border_color = Color(0.55, 0.48, 0.3, 0.5)
	yang_shi.content_margin_left = 10
	yang_shi.content_margin_right = 10
	yang_shi.content_margin_top = 8
	yang_shi.content_margin_bottom = 8
	ka.add_theme_stylebox_override("panel", yang_shi)
	wang_ge.add_child(ka)

	var you := VBoxContainer.new()
	you.add_theme_constant_override("separation", 3)
	you.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 批次59：长线成就徽标（B7 96px）——卡面左侧加徽标位；缺图回退纯文字卡（ResourceLoader 守卫）
	var hui_lu := "res://assets/tubiao/cheng_jiu/%s.png" % id
	var hui_tu: Texture2D = null
	if ResourceLoader.exists(hui_lu):
		hui_tu = load(hui_lu) as Texture2D
	if hui_tu != null:
		var hang := HBoxContainer.new()
		hang.add_theme_constant_override("separation", 10)
		ka.add_child(hang)
		var hui_kuang := TextureRect.new()
		hui_kuang.texture = hui_tu
		hui_kuang.custom_minimum_size = Vector2(88, 88)
		hui_kuang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hui_kuang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hang.add_child(hui_kuang)
		hang.add_child(you)
	else:
		ka.add_child(you)

	var ming := Label.new()
	ming.text = str(CunDang.CHENG_JIU_MING.get(id, id))
	ming.add_theme_font_size_override("font_size", 20)
	ming.add_theme_color_override("font_color", Color(0.94, 0.84, 0.55))
	you.add_child(ming)

	var jin := Label.new()
	jin.text = _xin_cheng_jiu_jin_du(id)
	jin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	jin.add_theme_font_size_override("font_size", 13)
	jin.add_theme_color_override("font_color", Color(0.78, 0.85, 0.93))
	jin.custom_minimum_size = Vector2(250, 34)
	you.add_child(jin)

	_jia_bao_shi(you, id)


func _xin_cheng_jiu_jin_du(id: StringName) -> String:
	# 新成就进度行文案（数据源全在 CunDang，本页只读不写）
	match id:
		&"tun_chi_500":
			return "累计吞噬 %d / %d" % [CunDang.lei_ji_tun_chi_shu, CunDang.TUN_CHI_MU_BIAO]
		&"lian_ji_50":
			return "单局连击达到 %d（局内结算刷新）" % CunDang.LIAN_JI_MU_BIAO
		&"kai_kuang_10":
			return "累计开采珍珠矿 %d / %d" % [CunDang.lei_ji_kai_kuang_shu, CunDang.KAI_KUANG_MU_BIAO]
		&"jiu_qu_da_wei":
			return "九区专属鱼已吃 %d / %d" % [_jiu_qu_yi_chi_shu(), _jiu_qu_zong_shu()]
		&"tu_yuan_zhe":
			return "击杀深渊利维坦（Lv.25 起遭遇）"
		&"lie_sha_jing_ying":
			# 批次 78：分母从 JING_YING_YU_ZU 推导（裁掉五区无鱼区后 9→4），防文案与表漂移
			return "猎杀精英 %d / %d（精英巢）" % [CunDang.yi_sha_jing_ying.size(), CunDang.JING_YING_YU_ZU.size()]
	return "长线目标"


func _jiu_qu_yi_chi_shu() -> int:
	# 九区专属鱼已吃条数（跨局集合口径；成就判定走 CunDang 合并口径，这里只做展示）
	var shu := 0
	for pian in CunDang.HAI_QU_YU_ZU:
		for id in CunDang.HAI_QU_YU_ZU[pian]:
			if CunDang.yi_chi_yu_zhong.has(id):
				shu += 1
	return shu


func _jiu_qu_zong_shu() -> int:
	# 九区专属鱼总数：从 HAI_QU_YU_ZU 推导（批次 76 裁掉幽光晶蝶鱼 12→11；批次 78 再裁六条
	# 轻作用区域鱼且五区清空出表 11→5），防文案与表漂移
	var zong := 0
	for pian in CunDang.HAI_QU_YU_ZU:
		zong += (CunDang.HAI_QU_YU_ZU[pian] as Array).size()
	return zong


func _jia_ka(xt: XingTai) -> void:
	var ka := PanelContainer.new()
	ka.custom_minimum_size = Vector2(370, 0)
	var yang_shi := StyleBoxFlat.new()
	yang_shi.bg_color = Color(0.045, 0.11, 0.18, 0.92)
	yang_shi.set_corner_radius_all(10)
	yang_shi.set_border_width_all(1)
	yang_shi.border_color = Color(0.25, 0.45, 0.6, 0.5)
	yang_shi.content_margin_left = 10
	yang_shi.content_margin_right = 10
	yang_shi.content_margin_top = 8
	yang_shi.content_margin_bottom = 8
	ka.add_theme_stylebox_override("panel", yang_shi)
	wang_ge.add_child(ka)

	var hang := HBoxContainer.new()
	hang.add_theme_constant_override("separation", 10)
	ka.add_child(hang)

	var tu := TextureRect.new()
	tu.custom_minimum_size = Vector2(88, 88)
	tu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# 预览图口径与形态选择页一致：优先 3 视图静态侧视，回退游泳动画首帧
	if xt.tie_tu != null:
		tu.texture = xt.tie_tu
	elif xt.dong_hua != null and xt.dong_hua.has_animation(&"you"):
		tu.texture = xt.dong_hua.get_frame_texture(&"you", 0)
	# 批次59：形态成就徽标（B7 96px）——按形态 id 覆盖卡面图；凹凸蜗牛鱼/鲸鲨首领无徽标
	# 文件沿用现有立绘，缺图回退原立绘（ResourceLoader 守卫）
	var xing_hui_lu := "res://assets/tubiao/cheng_jiu/%s.png" % xt.bian_hao
	if ResourceLoader.exists(xing_hui_lu):
		var xing_hui := load(xing_hui_lu) as Texture2D
		if xing_hui != null:
			tu.texture = xing_hui
	hang.add_child(tu)

	var you := VBoxContainer.new()
	you.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	you.add_theme_constant_override("separation", 3)
	hang.add_child(you)

	var ming := Label.new()
	ming.text = xt.ming_zi
	ming.add_theme_font_size_override("font_size", 20)
	ming.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
	you.add_child(ming)

	var jia := CunDang.xing_tai_cheng_jiu_dai_jia(xt)
	var yi_jie := CunDang.shi_fou_jie_suo(xt.bian_hao)
	var zhuang := "已解锁" if yi_jie else "%d 成就值" % jia
	var zi := Label.new()
	zi.text = zhuang
	zi.add_theme_font_size_override("font_size", 14)
	zi.add_theme_color_override("font_color",
			Color(0.45, 0.95, 0.6) if yi_jie else Color(0.7, 0.78, 0.9))
	you.add_child(zi)
	_jia_bao_shi(you, xt.bian_hao)  # 批次 54：珍珠奖励徽标（已领/未领区分）

	var miao := Label.new()
	miao.text = xt.miao_shu
	miao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	miao.add_theme_font_size_override("font_size", 13)
	miao.add_theme_color_override("font_color", Color(0.78, 0.85, 0.93))
	miao.custom_minimum_size = Vector2(250, 52)
	you.add_child(miao)

	var an_niu := Button.new()
	an_niu.custom_minimum_size = Vector2(0, 32)
	an_niu.add_theme_font_size_override("font_size", 15)
	if yi_jie:
		an_niu.text = "已解锁"
		an_niu.disabled = true
		an_niu.modulate = Color(0.65, 1.0, 0.7)
	else:
		an_niu.text = "买断（%d）" % jia
		an_niu.disabled = CunDang.cheng_jiu_zhi < jia
		if an_niu.disabled:
			an_niu.tooltip_text = "成就值不足：还差 %d。也可以%s" \
					% [jia - CunDang.cheng_jiu_zhi, CunDang.jie_suo_ti_shi(xt)]
	an_niu.pressed.connect(func() -> void: _jie_suo(xt.bian_hao))
	you.add_child(an_niu)


func _jie_suo(bian_hao: StringName) -> void:
	if not CunDang.jie_suo_xing_tai_yong_jiu(bian_hao):
		return
	YinXiang.fang(&"an_niu")
	TeXiaoKu.bo_jie_mian(&"cheng_jiu")  # v2 成就解锁弹窗：屏幕顶部金光
	_shua_xin()


func _on_chong_zhi_pressed() -> void:
	# 重置是破坏性操作：先弹确认，避免误触把攒的成就值清空
	YinXiang.fang(&"an_niu")
	que_ren.popup_centered()


func _on_chong_zhi_que_ren() -> void:
	# 真正的清账在 CunDang：本页只负责调用与刷新（数据源唯一）
	CunDang.chong_zhi_cheng_jiu()
	YinXiang.fang(&"an_niu")
	_shua_xin()


func _on_diao_shi_pressed() -> void:
	# 仅编辑器：快速攒成就值试玩（导出包不显示这个按钮）
	CunDang.tiao_shi_jia_cheng_jiu(100)
	_shua_xin()


func _on_fan_hui_pressed() -> void:
	YinXiang.fang(&"an_niu")
	get_tree().change_scene_to_file("res://scenes/ZhuJieMian.tscn")
