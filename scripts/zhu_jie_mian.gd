extends CanvasLayer
# 主界面（v0.3 起的启动第一站）：开始 / 继续 / 设置 / 退出
# 场景流变化：ZhuJieMian（本页）→ 开始 → XingTaiXuanZe → Main → JieSuan
# 中途存档生命周期：开始游戏清档（开新局不留旧档）；继续游戏载档直达 Main；
# "返回主界面并保存"由游戏内设置面板写入（scripts/she_zhi.gd）

const BAN_BEN_WEN_BEN := "v0.3-原型"  # 左上角版本号：原型阶段手写，不做自动版本管理
const SHANG_DIAN := preload("res://scripts/shang_dian.gd")  # 批次 45：皮肤切换换算（静态函数，与商店页同一收口）

@onready var an_niu_zu: Container = $AnNiuZu  # 按钮列容器（批次 45：皮肤切换按钮插进来）
@onready var ban_ben: Label = $BanBen
@onready var kai_shi: Button = $AnNiuZu/KaiShi
@onready var ji_xu: Button = $AnNiuZu/JiXu
@onready var she_zhi: Button = $AnNiuZu/SheZhi
@onready var tu_jian: Button = $AnNiuZu/TuJian
@onready var cheng_jiu: Button = $AnNiuZu/ChengJiu
@onready var zhen_zhu_shang_dian: Button = $AnNiuZu/ZhenZhuShangDian  # 批次 39：珍珠商店入口
@onready var lian_xi_chang: Button = $AnNiuZu/LianXiChang
@onready var tui_chu: Button = $AnNiuZu/TuiChu
@onready var zhu_she_zhi_mian_ban: CanvasLayer = $ZhuSheZhiMianBan  # 主界面设置面板：音量+摇杆侧边（scripts/zhu_she_zhi.gd）
@onready var fen_wei_ceng: Control = $FenWeiCeng  # 批次 50：氛围拼装层（群鱼/NPC/小件/主角全部归它，独立节点可单独替换）
@onready var biao_ti_tu: TextureRect = $BiaoTiTu  # 批次 50：Logo 图标题（旧 BiaoTi 文本标签保留隐藏，兼容旧测试断言）


var _pi_fu_an_niu: Button = null            # 批次 45：皮肤切换按钮（程序化创建，插在退出按钮上方）
var _pi_fu_lie_biao: Array[StringName] = [] # 批次 45：可循环的皮肤序列（默认原色 + 已买断皮肤 id）
var _pi_fu_su_yin := 0                      # 批次 45：当前循环游标
var _mei_ri_an_niu: Button = null           # 批次 46：每日挑战入口按钮（程序化创建，插在退出按钮上方）
var _mei_ri_mian_ban: CanvasLayer = null    # 批次 46：每日挑战预告弹层（种子/词缀/最高分 + 开始按钮）
var _you_yu: Array[Dictionary] = []         # 批次 50：横向游动的氛围鱼（jie 节点/su_du 速度/gao_bili 水深比例/qi_dian_bili 起点比例）
var _fu_dong_wu: Array[Dictionary] = []     # 批次 50：原位浮动件（NPC/主角：zuo_bili/gao_bili 比例锚点 + pin 频率/fu 浮幅）
var _shang_sheng_wu: Array[Dictionary] = [] # 批次 50：缓慢上升的气泡（zuo_bili 横向比例/su_du 上升速度）
var _fen_wei_shi := 0.0                     # 批次 50：氛围动画累计时间（sin 浮动的相位源）


func _ready() -> void:
	get_tree().paused = false  # 从游戏内暂停状态切回来也能操作（与选择页/结算页同一道保险）
	YinXiang.bo_bgm()  # 启动第一站就放：之后所有场景无缝续曲
	ban_ben.text = BAN_BEN_WEN_BEN
	ji_xu.visible = CunDang.you_zhong_tu()  # 继续游戏按钮显隐 = 是否存在中途存档（生命周期规则④）
	kai_shi.pressed.connect(_on_kai_shi_pressed)
	ji_xu.pressed.connect(_on_ji_xu_pressed)
	she_zhi.pressed.connect(_on_she_zhi_pressed)
	tu_jian.pressed.connect(_on_tu_jian_pressed)
	cheng_jiu.pressed.connect(_on_cheng_jiu_pressed)
	zhen_zhu_shang_dian.pressed.connect(_on_zhen_zhu_shang_dian_pressed)
	lian_xi_chang.pressed.connect(_on_lian_xi_chang_pressed)
	tui_chu.pressed.connect(_on_tui_chu_pressed)
	_ji_she_pi_fu_an_niu()  # 批次 45：主菜单一键循环切换已购皮肤
	_ji_she_mei_ri_an_niu()  # 批次 46：每日挑战入口（今日种子/词缀预告/个人最高分）
	_gua_gao_liang_yang_shi()
	_geng_xin_an_niu_bu_ju()  # 批次 88：按钮列自适应收纳（继续游戏在场时不溢屏）
	_pin_zhuang_fen_wei_ceng()  # 批次 50：主界面分件拼装（背景之上、按钮之下的氛围层）


func _ji_she_mei_ri_an_niu() -> void:
	# 批次 46：主菜单「每日挑战」入口——程序化建按钮插到「退出游戏」上方（与皮肤按钮同款做法）
	_mei_ri_an_niu = Button.new()
	_mei_ri_an_niu.custom_minimum_size = Vector2(0, 48)
	_mei_ri_an_niu.add_theme_font_size_override("font_size", 22)
	_mei_ri_an_niu.text = "每日挑战"
	_mei_ri_an_niu.pressed.connect(_on_mei_ri_pressed)
	an_niu_zu.add_child(_mei_ri_an_niu)
	an_niu_zu.move_child(_mei_ri_an_niu, tui_chu.get_index())


func _on_mei_ri_pressed() -> void:
	# 打开挑战预告弹层：今日种子/词缀两条/个人最高分/奖励规则，玩家确认后进挑战局
	YinXiang.fang(&"an_niu")
	_da_kai_mei_ri_mian_ban()


func _da_kai_mei_ri_mian_ban() -> void:
	_guan_mei_ri_mian_ban()
	var ceng := CanvasLayer.new()
	ceng.name = "MeiRiMianBan"
	ceng.layer = 20
	add_child(ceng)
	_mei_ri_mian_ban = ceng
	var zhe_zhao := ColorRect.new()
	zhe_zhao.color = Color(0.02, 0.05, 0.1, 0.72)
	zhe_zhao.set_anchors_preset(Control.PRESET_FULL_RECT)
	ceng.add_child(zhe_zhao)
	var ban := PanelContainer.new()
	ban.name = "MeiRiBan"
	ban.set_anchors_preset(Control.PRESET_CENTER)
	ban.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ban.grow_vertical = Control.GROW_DIRECTION_BOTH
	ban.custom_minimum_size = Vector2(560, 0)
	ban.add_theme_stylebox_override("panel", _bian_kuang_yang_shi())  # 批次 50：弹层底板换 ui_bian_kuang 九宫格
	ceng.add_child(ban)
	var lie := VBoxContainer.new()
	lie.add_theme_constant_override("separation", 10)
	ban.add_child(lie)
	_ban_nei_label(lie, "每日挑战", 26, Color(0.65, 0.9, 1.0))
	var ri := MeiRiTiaoZhan.ri_qi_wen_ben()
	var zhong := MeiRiTiaoZhan.jin_ri_zhong_zi()
	_ban_nei_label(lie, "今日 %s ｜ 种子 %d ｜ 180 秒短局" % [ri, zhong], 15)
	var tiao_zhui := MeiRiTiaoZhan.chou_ci_zhui(zhong)
	for i in tiao_zhui.size():
		var tiao := MeiRiTiaoZhan.zhao_ci_zhui(tiao_zhui[i])
		# 批次59：词缀图标行（B5 96px）——图标 + 文字行；缺图回退纯文字行（ResourceLoader 守卫）。
		# 路径用拼接构造：wen_an_yi_zhi 的氛围层贴图正则会把引号内整段 res:// 路径当真实文件断言，
		# 带占位符的格式串字面量会被误判，故此处不能写成格式串形式
		var ci_lu := "res://assets/tubiao/ci_zhui/" + String(tiao_zhui[i]) + ".png"
		var ci_tu: Texture2D = null
		if ResourceLoader.exists(ci_lu):
			ci_tu = load(ci_lu) as Texture2D
		var hang := HBoxContainer.new()
		hang.add_theme_constant_override("separation", 12)
		lie.add_child(hang)
		if ci_tu != null:
			var ci_kuang := TextureRect.new()
			ci_kuang.texture = ci_tu
			ci_kuang.custom_minimum_size = Vector2(96, 96)
			ci_kuang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ci_kuang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hang.add_child(ci_kuang)
		var ci_biao := _ban_nei_label(hang,
				"词缀 %d：%s——%s" % [i + 1, tiao.get("ming", ""), tiao.get("shuo", "")],
				15, Color(0.9, 0.85, 0.6))
		ci_biao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ci_biao.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var zui_gao := int(CunDang.mei_ri_zui_gao_fen.get(ri, 0))
	var zui_gao_wen := "（暂无成绩）" if zui_gao <= 0 else ""
	_ban_nei_label(lie, "个人最高分：%d%s" % [zui_gao, zui_gao_wen], 15)
	var ling_wen := "今日奖励待领（首通按成绩 +5/+10/+15 珍珠）"
	if CunDang.last_ri_qi == ri:
		ling_wen = "今日奖励已领（重复挑战只刷最高分）"
	_ban_nei_label(lie, ling_wen, 14, Color(0.7, 0.8, 0.85))
	var an_zu := HBoxContainer.new()
	an_zu.alignment = BoxContainer.ALIGNMENT_CENTER
	lie.add_child(an_zu)
	var kai_shi_an := Button.new()
	kai_shi_an.text = "开始挑战"
	kai_shi_an.add_theme_font_size_override("font_size", 20)
	kai_shi_an.pressed.connect(_qi_dong_tiao_zhan_ju)
	_tie_an_niu_yang(kai_shi_an)  # 批次 50：弹层内按钮同贴三态底
	an_zu.add_child(kai_shi_an)
	var guan_an := Button.new()
	guan_an.text = "返回"
	guan_an.add_theme_font_size_override("font_size", 20)
	guan_an.pressed.connect(func() -> void:
		YinXiang.fang(&"an_niu")
		_guan_mei_ri_mian_ban())
	_tie_an_niu_yang(guan_an)
	an_zu.add_child(guan_an)


func _ban_nei_label(lie: Container, wen: String, zi_hao: int, yan := Color.WHITE) -> Label:
	var biao := Label.new()
	biao.text = wen
	biao.add_theme_font_size_override("font_size", zi_hao)
	biao.add_theme_color_override("font_color", yan)
	biao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lie.add_child(biao)
	return biao


func _guan_mei_ri_mian_ban() -> void:
	if _mei_ri_mian_ban != null and is_instance_valid(_mei_ri_mian_ban):
		_mei_ri_mian_ban.queue_free()
	_mei_ri_mian_ban = null


func _qi_dong_tiao_zhan_ju() -> void:
	# 挑战局开局唯一入口：清中途档 → 账本复位 → 先 qi_dong（词缀/种子/倒计时生效）再装配形态
	#（顺序不能反：kai_ju_xing_tai 的初始血量要吃到「脆弱之躯」等词缀倍率）
	YinXiang.fang(&"an_niu")
	CunDang.qing_chu_zhong_tu()
	ZhangBen.chong_zhi()
	MeiRiTiaoZhan.qi_dong()
	if not ZhangBen.kai_ju_xing_tai(CunDang.dang_qian_xing_tai()):
		MeiRiTiaoZhan.fu_wei()  # 装配失败（理论不可达）：按普通局回退，不留挑战残状态
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _ji_she_pi_fu_an_niu() -> void:
	# 批次 45：主菜单切换当前皮肤——程序化建一个按钮插到「退出游戏」上方，
	# 循环序列 = 默认原色 + 已买断皮肤（与商店页 shi_yong_pi_fu 同一收口，写档跨局保持）
	_pi_fu_an_niu = Button.new()
	_pi_fu_an_niu.custom_minimum_size = Vector2(0, 48)
	_pi_fu_an_niu.add_theme_font_size_override("font_size", 22)
	_pi_fu_an_niu.pressed.connect(_on_pi_fu_huan_dian)
	an_niu_zu.add_child(_pi_fu_an_niu)
	an_niu_zu.move_child(_pi_fu_an_niu, tui_chu.get_index())
	_shua_xin_pi_fu_an_niu()


func _on_pi_fu_huan_dian() -> void:
	# 点一下切下一款：默认原色 → 已买断皮肤依次循环；没有已购皮肤时点了等于换回默认（幂等）
	YinXiang.fang(&"an_niu")
	if _pi_fu_lie_biao.size() <= 1:
		return
	_pi_fu_su_yin = (_pi_fu_su_yin + 1) % _pi_fu_lie_biao.size()
	SHANG_DIAN.shi_yong_pi_fu(_pi_fu_lie_biao[_pi_fu_su_yin])
	_shua_xin_pi_fu_an_niu()


func _shua_xin_pi_fu_an_niu() -> void:
	# 按钮文字显示当前皮肤名；可切序列与游标每次都按存档重推（商店买了新皮肤主菜单立刻可见）
	_pi_fu_lie_biao.clear()
	_pi_fu_lie_biao.append(&"")  # 序列首位固定是默认原色
	var zhu_dong: StringName = SHANG_DIAN.pi_fu_dang_qian_id()
	_pi_fu_su_yin = 0
	for shang_pin in SHANG_DIAN.SHANG_PIN:
		var id := shang_pin.id as StringName
		if SHANG_DIAN.shi_pi_fu(id) and SHANG_DIAN.shi_fou_yi_gou_pi_fu(id):
			_pi_fu_lie_biao.append(id)
			if id == zhu_dong:
				_pi_fu_su_yin = _pi_fu_lie_biao.size() - 1
	var ming := "默认原色"
	if _pi_fu_su_yin > 0:
		ming = str(SHANG_DIAN.zhao_shang_pin(_pi_fu_lie_biao[_pi_fu_su_yin]).ming)
	_pi_fu_an_niu.text = "皮肤：%s" % ming


func _gua_gao_liang_yang_shi() -> void:
	# 批次 50：全部主菜单按钮统一贴 ui_an_niu 三态底（竖排三帧：暗=常态/亮=悬停/暗=按下），
	# 文字压在按钮底上；程序化按钮（皮肤/每日挑战）同样式，焦点态复用亮帧保证键盘可见
	for an_niu: Button in [kai_shi, ji_xu, she_zhi, tu_jian, cheng_jiu, zhen_zhu_shang_dian, lian_xi_chang, _pi_fu_an_niu, _mei_ri_an_niu, tui_chu]:
		_tie_an_niu_yang(an_niu)


func _tie_an_niu_yang(an_niu: Button) -> void:
	var di_tu: Texture2D = load("res://assets/ui_zhu_jie_mian/ui_an_niu.png")
	an_niu.add_theme_stylebox_override("normal", _an_niu_zhen_yang(di_tu, 0))
	an_niu.add_theme_stylebox_override("hover", _an_niu_zhen_yang(di_tu, 1))
	an_niu.add_theme_stylebox_override("pressed", _an_niu_zhen_yang(di_tu, 2))
	an_niu.add_theme_stylebox_override("focus", _an_niu_zhen_yang(di_tu, 1))
	an_niu.add_theme_color_override("font_shadow_color", Color(0.0, 0.1, 0.2, 0.8))
	an_niu.add_theme_constant_override("shadow_offset_x", 1)
	an_niu.add_theme_constant_override("shadow_offset_y", 2)


func _an_niu_zhen_yang(di_tu: Texture2D, zhen: int) -> StyleBoxTexture:
	# ui_an_niu.png 360x270 = 三帧竖排（每帧 360x90）：帧 0 暗=常态、帧 1 亮=悬停、帧 2 暗=按下
	var zhen_tu := AtlasTexture.new()
	zhen_tu.atlas = di_tu
	zhen_tu.region = Rect2(0, 90.0 * zhen, 360, 90)
	var yang := StyleBoxTexture.new()
	yang.texture = zhen_tu
	yang.texture_margin_left = 18.0
	yang.texture_margin_top = 18.0
	yang.texture_margin_right = 18.0
	yang.texture_margin_bottom = 18.0
	# content_margin 不显式给会回退用 texture_margin(18)，按钮最小高被顶到 69，
	# 9 颗按钮列(≈685)超出 AnNiuZu 锚区(460.8)把「皮肤/每日挑战/退出」推出屏底。
	# 上下压回 6 恢复设计高 44/48，整列回到屏内；左右保持回退 18 不动。
	yang.content_margin_top = 6.0
	yang.content_margin_bottom = 6.0
	return yang


func _geng_xin_an_niu_bu_ju() -> void:
	# 批次 88：按钮列自适应收纳——「继续游戏」按存档在场时列高 512px 超出锚区(0.64×屏高
	# ≈460.8@720p)，底部按钮直接推出屏（用户实测）。按可见颗数动态进紧凑布局：
	# 分隔 8→2、逐颗 min 高按锚区实际高均分（下限 36），任何分辨率都收得进锚区。
	var an_niu_lie: Array[Button] = [kai_shi, ji_xu, she_zhi, tu_jian, cheng_jiu,
			zhen_zhu_shang_dian, lian_xi_chang, _pi_fu_an_niu, _mei_ri_an_niu, tui_chu]
	var ke_jian := 0
	for an: Button in an_niu_lie:
		if an != null and an.visible:
			ke_jian += 1
	if ke_jian == 0:
		return
	var qu_yu_gao: float = an_niu_zu.size.y
	if qu_yu_gao <= 0.0:
		qu_yu_gao = get_viewport().get_visible_rect().size.y * (0.94 - 0.3)  # 锚区高 0.64 屏
	var fen_ge := 8.0
	var mei_ke := 44.0
	var xu_yao := ke_jian * 44.0 + (ke_jian - 1) * 8.0
	if xu_yao > qu_yu_gao:
		fen_ge = 2.0
		mei_ke = clampf((qu_yu_gao - (ke_jian - 1) * fen_ge) / float(ke_jian), 36.0, 44.0)
	an_niu_zu.add_theme_constant_override("separation", int(fen_ge))
	for an: Button in an_niu_lie:
		if an != null:
			an.custom_minimum_size = Vector2(0, mei_ke)


func _on_kai_shi_pressed() -> void:
	# 开始游戏 = 开新局：进形态选择页前先清中途存档（生命周期规则②：新局不留旧档）
	YinXiang.fang(&"an_niu")
	CunDang.qing_chu_zhong_tu()
	get_tree().change_scene_to_file("res://scenes/XingTaiXuanZe.tscn")


func _on_ji_xu_pressed() -> void:
	# 继续游戏：读中途存档 → 写回账本 → 直达 Main（鱼位置/NPC 不恢复，场景重新生成）
	YinXiang.fang(&"an_niu")
	var shu_ju := CunDang.du_zhong_tu()
	if shu_ju.is_empty():
		ji_xu.visible = false  # 档在列目录后被删/损坏：按钮当场藏掉，别给玩家一个空点击
		_geng_xin_an_niu_bu_ju()  # 批次 88：藏掉后列变 9 颗，恢复标准布局
		return
	var xing_tai := CunDang.an_bian_hao_zhao_xing_tai(StringName(String(shu_ju.get("xing_tai", ""))))
	if xing_tai == null:
		# 形态 id 认不出来（版本改动/数据缺失）：档作废，回退到"没有存档"的状态
		CunDang.qing_chu_zhong_tu()
		ji_xu.visible = false
		_geng_xin_an_niu_bu_ju()  # 批次 88：藏掉后列变 9 颗，恢复标准布局
		return
	if not ZhangBen.zai_ru_zhong_tu(shu_ju, xing_tai):
		return
	get_tree().change_scene_to_file("res://scenes/Main.tscn")


func _on_she_zhi_pressed() -> void:
	# 主界面设置 = 游戏外设置：音量滑条 + 摇杆侧边（不含暂停——主界面没有一局在跑）
	YinXiang.fang(&"an_niu")
	zhu_she_zhi_mian_ban.da_kai()


func _on_tu_jian_pressed() -> void:
	# 图鉴：抓鱼船 / 鱼 / 主动技能 / 被动四分类，只读展示
	YinXiang.fang(&"an_niu")
	get_tree().change_scene_to_file("res://scenes/TuJian.tscn")


func _on_cheng_jiu_pressed() -> void:
	# 成就：花成就值永久解锁开局技能
	YinXiang.fang(&"an_niu")
	get_tree().change_scene_to_file("res://scenes/ChengJiu.tscn")


func _on_zhen_zhu_shang_dian_pressed() -> void:
	# 批次 39：珍珠商店（局外），珍珠买的加成永久生效、开局自动装上
	YinXiang.fang(&"an_niu")
	get_tree().change_scene_to_file("res://scenes/ShangDian.tscn")


func _on_lian_xi_chang_pressed() -> void:
	# 练习场：真 Main 场景 + 全技能面板（不写中途存档，随时进出）
	YinXiang.fang(&"an_niu")
	get_tree().change_scene_to_file("res://scenes/LianXiChang.tscn")


func _on_tui_chu_pressed() -> void:
	get_tree().quit()


func _bian_kuang_yang_shi() -> StyleBoxTexture:
	# 批次 50：弹层底板九宫格样式（ui_bian_kuang.png 金青方框 256x256，边角 28px 保形，
	# content_margin 把文字推离边框装饰）
	var yang := StyleBoxTexture.new()
	yang.texture = load("res://assets/ui_zhu_jie_mian/ui_bian_kuang.png")
	yang.texture_margin_left = 28.0
	yang.texture_margin_top = 28.0
	yang.texture_margin_right = 28.0
	yang.texture_margin_bottom = 28.0
	yang.content_margin_left = 44.0
	yang.content_margin_top = 30.0
	yang.content_margin_right = 44.0
	yang.content_margin_bottom = 30.0
	return yang


func _pin_zhuang_fen_wei_ceng() -> void:
	# 批次 50：主界面氛围层程序拼装——全部独立 TextureRect 节点（可单独替换），
	# 位置用「比例基准 + 逐帧漂移」驱动，窗口缩放自动按比例重排，不写死像素。
	# 顺序即绘制层次：远景 NPC → 贴底小件 → 主角 → 气泡 → 群鱼（近景最后画压在上）。
	var su_cai := "res://assets/ui_zhu_jie_mian/"
	# —— 远景 NPC 摆件（透明度调低做景深）——
	_bai_fang_jing_wu("NPC3", su_cai + "ui_npc_3.png", Vector2(0.895, 0.13), 200.0, 0.40, 0.9, 4.0)   # 鲸鲨右上远处
	_bai_fang_jing_wu("NPC1", su_cai + "ui_npc_1.png", Vector2(0.80, 0.85), 300.0, 0.50, 1.4, 5.0)   # 机械船右下远景
	_bai_fang_jing_wu("NPC2", su_cai + "ui_npc_2.png", Vector2(0.075, 0.84), 280.0, 0.62, 1.8, 6.0)  # 大王乌贼左下
	_bai_fang_jing_wu("NPC4", su_cai + "ui_npc_4.png", Vector2(0.88, 0.60), 560.0, 0.45, 0.5, 5.0)   # 利维坦右中大剪影
	# —— 贴底氛围小件（水草/珊瑚/珍珠）——
	_bai_fang_jing_wu("FenWei2", su_cai + "ui_fen_wei_2.png", Vector2(0.055, 0.93), 120.0, 1.0, 0.4, 4.0)
	_bai_fang_jing_wu("FenWei3", su_cai + "ui_fen_wei_3.png", Vector2(0.36, 0.955), 100.0, 1.0, 0.2, 4.0)
	_bai_fang_jing_wu("FenWei4", su_cai + "ui_fen_wei_4.png", Vector2(0.945, 0.925), 110.0, 1.0, 0.6, 4.0)
	# —— 主角立绘：左中偏下，缓慢悬浮呼吸 ——
	# 批次58：主角位换 B8 电鳗形态专属大立绘（ResourceLoader 守卫：缺失回退批次50 通用主角鱼）。
	var zhu_jue_tu_lu := su_cai + "ui_zhu_jue_dian_man.png"
	if not ResourceLoader.exists(zhu_jue_tu_lu):
		zhu_jue_tu_lu = su_cai + "ui_zhu_jue_li_hui.png"
	_bai_fang_jing_wu("ZhuJue", zhu_jue_tu_lu, Vector2(0.235, 0.68), 330.0, 1.0, 2.1, 8.0)
	# —— 上升气泡（水泡群/气泡柱/浮游颗粒）——
	_jia_shang_sheng("FenWei1", su_cai + "ui_fen_wei_1.png", Vector2(0.20, 0.45), 90.0, 26.0, 1.1, 10.0, 0.9)
	_jia_shang_sheng("FenWei5", su_cai + "ui_fen_wei_5.png", Vector2(0.47, 0.30), 84.0, 34.0, 0.9, 14.0, 0.85)
	_jia_shang_sheng("FenWei6", su_cai + "ui_fen_wei_6.png", Vector2(0.84, 0.62), 96.0, 22.0, 1.4, 12.0, 0.7)
	# —— 群鱼 ×4：不同深度/速度缓游，到边回绕 + flip_h（3 号暖色写实风不符弃用；第 4 条改冰蓝飞鱼）——
	_jia_qun_yu("QunYu1", su_cai + "ui_qun_yu_1.png", 0.30, 62.0, 130.0, 0.85, 0.35)
	_jia_qun_yu("QunYu2", su_cai + "ui_qun_yu_2.png", 0.46, -44.0, 150.0, 0.80, 0.60)
	_jia_qun_yu("QunYu4", su_cai + "ui_qun_yu_4.png", 0.64, 36.0, 120.0, 0.90, 0.15)
	_jia_qun_yu("QunYuFeiYu", "res://assets/sucai/jinhua/lie_kong_fei_yu.png", 0.22, 88.0, 110.0, 0.75, 0.80)


func _xin_fen_wei_jie(ming: String, lu_jing: String, chi_cun: float, an_du: float) -> TextureRect:
	# 氛围件通用生成：ignore-size + keep-aspect 居中，不挡鼠标；an_du 同时压暗降透明做景深
	var jie := TextureRect.new()
	jie.name = ming
	jie.texture = load(lu_jing)
	jie.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	jie.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	jie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jie.size = Vector2(chi_cun, chi_cun)
	jie.modulate = Color(an_du, an_du, an_du, clampf(an_du + 0.2, 0.0, 1.0))
	fen_wei_ceng.add_child(jie)
	return jie


func _bai_fang_jing_wu(ming: String, lu_jing: String, zhong_xin: Vector2, chi_cun: float, an_du: float, pin: float, fu: float) -> void:
	# 静态摆件（NPC/贴底小件/主角）：按比例锚点原位缓浮
	var jie := _xin_fen_wei_jie(ming, lu_jing, chi_cun, an_du)
	_fu_dong_wu.append({
		jie = jie,
		zuo_bili = zhong_xin.x,
		gao_bili = zhong_xin.y,
		pin = pin,
		fu = fu,
		xiang_wei = zhong_xin.x * TAU,
	})


func _jia_shang_sheng(ming: String, lu_jing: String, qi_dian: Vector2, chi_cun: float, su_du: float, pin: float, fu: float, an_du: float) -> void:
	# 气泡：从起点比例处缓慢上升，出顶后回到底部循环；横向按 sin 轻摆
	var jie := _xin_fen_wei_jie(ming, lu_jing, chi_cun, an_du)
	_shang_sheng_wu.append({
		jie = jie,
		zuo_bili = qi_dian.x,
		qi_dian_gao = qi_dian.y,
		su_du = su_du,
		pin = pin,
		fu = fu,
		xiang_wei = qi_dian.y * TAU,
		yi_ding = false,
	})


func _jia_qun_yu(ming: String, lu_jing: String, gao_bili: float, su_du: float, chi_cun: float, an_du: float, qi_dian_bili: float) -> void:
	# 氛围鱼：素材统一朝右，向左游时 flip_h；深度用 y 比例 + 明暗表达
	var jie := _xin_fen_wei_jie(ming, lu_jing, chi_cun, an_du)
	jie.flip_h = su_du < 0.0
	_you_yu.append({
		jie = jie,
		su_du = su_du,
		gao_bili = gao_bili,
		pin = 1.3 + absf(su_du) * 0.004,
		fu = 7.0,
		qi_dian_bili = qi_dian_bili,
		xiang_wei = qi_dian_bili * TAU,
		yi_ding = false,
	})


func _process(delta: float) -> void:
	# 批次 50：氛围层驱动——标题轻浮、鱼缓游回绕、摆件呼吸、气泡上升。
	# 首帧先按当前层尺寸落位（yi_ding），窗口缩放后比例基准逐帧重算，布局不散架
	if fen_wei_ceng == null or not is_instance_valid(fen_wei_ceng):
		return
	_fen_wei_shi += delta
	var kuan := fen_wei_ceng.size.x
	var gao := fen_wei_ceng.size.y
	var biao_kuan := kuan * 0.45  # 标题约屏宽 45%
	biao_ti_tu.size = Vector2(biao_kuan, biao_kuan * 320.0 / 1024.0)
	biao_ti_tu.position = Vector2(kuan * 0.5 - biao_kuan * 0.5, gao * 0.02 + sin(_fen_wei_shi * 0.9) * 6.0)
	for yu in _you_yu:
		var yu_jie: TextureRect = yu.jie
		if not yu.yi_ding:
			yu_jie.position = Vector2(kuan * yu.qi_dian_bili, gao * yu.gao_bili)
			yu.yi_ding = true
		yu_jie.position.x += yu.su_du * delta
		if yu.su_du > 0.0 and yu_jie.position.x > kuan:
			yu_jie.position.x = -yu_jie.size.x  # 右出左进回绕
		elif yu.su_du < 0.0 and yu_jie.position.x < -yu_jie.size.x:
			yu_jie.position.x = kuan  # 左出右进回绕
		yu_jie.position.y = gao * yu.gao_bili + sin(_fen_wei_shi * yu.pin + yu.xiang_wei) * yu.fu
	for fu in _fu_dong_wu:
		var fu_jie: TextureRect = fu.jie
		fu_jie.position = Vector2(
				kuan * fu.zuo_bili - fu_jie.size.x * 0.5,
				gao * fu.gao_bili - fu_jie.size.y * 0.5 + sin(_fen_wei_shi * fu.pin + fu.xiang_wei) * fu.fu)
	for sheng in _shang_sheng_wu:
		var sheng_jie: TextureRect = sheng.jie
		if not sheng.yi_ding:
			sheng_jie.position = Vector2(kuan * sheng.zuo_bili, gao * sheng.qi_dian_gao)
			sheng.yi_ding = true
		sheng_jie.position.y -= sheng.su_du * delta
		sheng_jie.position.x = kuan * sheng.zuo_bili + sin(_fen_wei_shi * sheng.pin + sheng.xiang_wei) * sheng.fu
		if sheng_jie.position.y < -sheng_jie.size.y:
			sheng_jie.position.y = gao  # 升出顶回底部循环
