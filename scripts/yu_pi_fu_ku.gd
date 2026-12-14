class_name YuPiFuKu
extends RefCounted
# 皮肤/进化外观管家（批次 85 第三刀，2026-12-14 从 yu.gd 分权）：
# 主题色应用（缺图回退调色路径）、皮肤序列条选择（横排 6 帧切帧+缓存）、
# 皮肤外观统一刷新口、单帧 SpriteFrames 兜底、进化骨骼 rig 切换。
# 行为在组件、状态在鱼（ben_se 本色被测试直读，留鱼体；self_modulate 写在本体 AnimatedSprite2D 上）；
# 组件经反向引用 `yu` 读写。序列条缓存是组件级 static（键 = 资源路径，跨实例复用）。

var yu: Node2D = null  # 反向引用玩家鱼（yu.gd 在 _init 注入；门面 _jie 幂等补注）

const PI_FU_TIAO_MU_LU := "res://assets/sucai/pi_fu/"  # 批次61：B6 皮肤序列条目录（fu_<皮肤>_<形态>.png）
static var _pi_fu_tiao_huan_cun := {}  # 批次61：已构建的皮肤 SpriteFrames 缓存（键 = 资源路径）


func ying_yong_pi_fu(se: Color) -> void:
	# 批次 45：应用珍珠商店皮肤主题色——写在 AnimatedSprite2D.self_modulate 上：
	# 全部状态染色（放电蓝/白闪/失控半透明…）都改 modulate 并复原到纯白，
	# self_modulate 与之相乘互不覆盖，皮肤不会被状态演出洗掉；纯白 = 默认原色
	# 批次61 起：这是「缺图回退调色路径」，专属序列条接上时由 _shua_xin_pi_fu_wai_guan 归白
	yu.ben_se = se
	var jing_ling := yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if jing_ling != null:
		jing_ling.self_modulate = se


func _pi_fu_xu_lie_tiao(pi_fu_id: StringName, xing_tai_bian_hao: StringName) -> SpriteFrames:
	# 批次61：B6 皮肤序列条选择——当前皮肤有 fu_<皮肤>_<形态>.png 时构建 SpriteFrames：
	# 横排 6 帧 AtlasTexture 切帧 + "you" 10fps 循环，与 data/donghua/*.tres 口径一致
	# （B6 交付条单帧尺寸与现版条逐张一致，已实测对号）；无皮肤 / 缺图 / 无形态编号
	# → null = 回退现版条 + self_modulate 调色路径（游戏不炸）
	if pi_fu_id == &"" or xing_tai_bian_hao == &"":
		return null
	var lu: String = yu.SHANG_DIAN.pi_fu_xu_lie_tiao_lu(pi_fu_id, xing_tai_bian_hao)
	if lu == "" or not ResourceLoader.exists(lu):
		return null
	if _pi_fu_tiao_huan_cun.has(lu):
		return _pi_fu_tiao_huan_cun[lu] as SpriteFrames
	var tu := load(lu) as Texture2D
	if tu == null:
		return null
	var zhen_kuan := tu.get_width() / 6
	var zhen_gao := tu.get_height()
	if zhen_kuan <= 0 or zhen_gao <= 0:
		return null
	var kuang := SpriteFrames.new()
	kuang.add_animation(&"you")
	kuang.set_animation_loop(&"you", true)
	kuang.set_animation_speed(&"you", 10.0)
	for i in 6:
		var kuai := AtlasTexture.new()
		kuai.atlas = tu
		kuai.region = Rect2(float(i * zhen_kuan), 0.0, float(zhen_kuan), float(zhen_gao))
		kuang.add_frame(&"you", kuai)
	_pi_fu_tiao_huan_cun[lu] = kuang
	return kuang


func _shua_xin_pi_fu_wai_guan(xing_tai_bian_hao: StringName) -> void:
	# 批次61：皮肤外观统一刷新口（进局 / 换形态都要走）：
	# 专属序列条在 → 换皮肤版贴图、self_modulate 归白（成品配色不再二次调色防偏色）；
	# 缺图 → 保留现版条，回退批次 45 的 self_modulate 主题色调色路径
	var jing_ling := yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if jing_ling == null or not yu.is_inside_tree():
		return
	var tiao := _pi_fu_xu_lie_tiao(yu.SHANG_DIAN.pi_fu_dang_qian_id(), xing_tai_bian_hao)
	if tiao != null:
		if jing_ling.sprite_frames != tiao:
			jing_ling.sprite_frames = tiao
		jing_ling.play(&"you")
		ying_yong_pi_fu(Color.WHITE)
	else:
		ying_yong_pi_fu(yu.SHANG_DIAN.pi_fu_dang_qian_se())


func _dan_zhen_dong_hua(tu: Texture2D) -> SpriteFrames:
	# 单帧 SpriteFrames：游泳帧未到位时，用进化静态图充当“1 帧游动动画”
	# 好处：AnimatedSprite2D 的播放/翻转逻辑一行不用改，后续换成 4 帧 .tres 即无缝替换
	var zhen := SpriteFrames.new()
	zhen.add_animation(&"you")
	zhen.set_animation_loop(&"you", true)
	zhen.set_animation_speed(&"you", 1.0)
	zhen.add_frame(&"you", tu)
	return zhen


func _geng_xin_jin_hua_rig(bian_hao: StringName) -> void:
	# 进化外观切换：rig 可用 → 隐藏序列帧、显示骨骼动画；否则反过来
	# bian_hao 为空串 = 基础形态，直接回退序列帧
	var rig := yu.get_node_or_null("YuRig")
	if rig == null:
		return
	if rig.xian_shi(bian_hao):
		yu.get_node("AnimatedSprite2D").visible = false
	else:
		yu.get_node("AnimatedSprite2D").visible = true
