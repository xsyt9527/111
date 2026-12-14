extends RefCounted
class_name VfxImpact

## 《深海食纪》打击感中枢（2026-11-28）
## 暴击 / 大招出手的瞬间，一处调用同时给三件事：
##   · 局部顿帧：2–4 帧内 Engine.time_scale 压到 DUN_ZHEN_LIU_SU（世界冻住、玩家读得出「打中了」）
##   · 1 帧黑白反色闪：CanvasLayer 1 上的全屏反相，只反世界、不反 HUD，下一帧立刻撤
##   · 沿受击方向的阻尼微震：交给场景里的 Main.fang_xiang_zhen_ping（往上找有这个方法的祖先）
## 入口：VfxManager.play_vfx(..., impact_tier) 或直接 VfxImpact.da_ji(节点, 档位, 方向)

const DUN_ZHEN_LIU_SU := 0.02  # 顿帧期间的时间流速（与专属技慢放起点同值，不取 0：别处有 delta / time_scale）
const FAN_SE_ZHE_SE := preload("res://vfx/all_119/shaders/fan_se_shan.gdshader")
const SHAN_NEI_ZHI_CD := 1500  # 批次 11（2026-12-01）：同类来源整套打击感内置 CD 1.5s——顿帧/微震/闪白一起算，1.5s 内第二次全拦（批次 9 只压闪白、批次 8 只闪白；用户口径「连咬太卡，电脑都卡更别说手机」）
const DENG_JI := {
	# chi_ji → 顿帧帧数 / 微震幅度（世界像素）/ 微震时长（秒）/ 反色强度
	1: {"zhen": 2, "zhen_fu": 3.0, "zhen_shi": 0.12, "shan": 0.42},  # 暴击：短、脆
	2: {"zhen": 4, "zhen_fu": 6.0, "zhen_shi": 0.2, "shan": 0.6},  # 大招：长、重
	3: {"zhen": 6, "zhen_fu": 9.0, "zhen_shi": 0.3, "shan": 0.7},  # 批次 72 隐藏主动技「落大招」：幅度 ×1.5、时长 +0.1s
}

static var dun_zhen_sheng_yu := 0  # 还要顿的帧数（> 0 = 正在顿帧；测试可直接读）
static var _dun_zhen_qian := 1.0  # 顿帧前的时间流速（结束时还回去）
static var _shan_nei_zhi := {}  # 来源(StringName 的 String 键) → 上次闪白毫秒时间戳；lai_yuan 为空不登记


class _FanSe extends ColorRect:
	# 全屏反色闪：从 show 那一帧起只亮 1 帧。
	# 实测顺序：帧开头(process_frame → _process) → frame_pre_draw → 绘制 → frame_post_draw → 帧号才加一。
	# 所以不能只看帧号：出手若发生在「刚画完」的回调里，下一帧开头帧号已经变大，会在绘制前就撤 = 一帧都画不到。
	# 做法：frame_pre_draw 时若已亮着就打标；frame_post_draw 时有标才撤（这时那一帧已经画完，撤了也稳）。
	# 不看信号先后：出手即便发生在别的 frame_post_draw 回调里（早于本节点收到信号），当帧没打标 → 不会被撤，留到下一帧画。
	var qi_zhen := 0  # 亮起时的帧号
	var yin_zhen := -1  # 撤掉时的帧号（常规出手 = qi_zhen + 1；画完之后才出手 = qi_zhen + 2）
	var liang_zhe_biao := false  # 本帧绘制前是否已亮着
	var wu_chuang_kou := false  # 无窗口（headless 跑测试）：不画画面、两个信号都不来，退回按帧号

	func _init() -> void:
		wu_chuang_kou = DisplayServer.get_name() == "headless"
		RenderingServer.frame_pre_draw.connect(_hua_qian)
		RenderingServer.frame_post_draw.connect(_hua_wan)

	func _process(_delta: float) -> void:
		if wu_chuang_kou and visible and Engine.get_process_frames() > qi_zhen:
			_che_di()

	func _hua_qian() -> void:
		if visible:
			liang_zhe_biao = true

	func _hua_wan() -> void:
		if visible and liang_zhe_biao:
			_che_di()

	func _che_di() -> void:
		yin_zhen = Engine.get_process_frames()
		hide()


static func da_ji(jie: Node, chi_ji: int, fang: Vector2 = Vector2.ZERO,
		lai_yuan: StringName = &"") -> ColorRect:
	# 打击档位：0 / 负 = 不给；1 = 暴击；2 及以上 = 大招。树正被暂停（专属技定格）时只闪不顿：那一下本来就冻着
	# lai_yuan（批次 3，2026-11-30）：闪白内置 CD 的来源归类（&"chi" 吃 / &"ji_neng" 技能 / &"bei_dong" 被动）。
	# 同一来源 SHAN_NEI_ZHI_CD 毫秒内第二次只压闪白（顿帧 + 微震照给），不同来源互不影响；空 = 不限（旧行为）
	# 返回那张反色闪（没给 = null；被同类节流压掉也是 null）
	if chi_ji <= 0 or jie == null or not jie.is_inside_tree():
		return null
	var shu := jie.get_tree()
	if shu == null:
		return null
	var can: Dictionary = DENG_JI[mini(chi_ji, DENG_JI.size())]  # 批次 72：新增 3 档（隐藏技落大招）
	if lai_yuan != &"":
		var xian_zai := Time.get_ticks_msec()
		var jian := String(lai_yuan)
		if xian_zai - int(_shan_nei_zhi.get(jian, -SHAN_NEI_ZHI_CD)) < SHAN_NEI_ZHI_CD:
			# 批次 11（2026-12-01）：咬击（chi）1.5s 内整套打击感（顿帧/微震/闪白）只给一次——
			# 连咬每口都顿帧+微震是「卡」的主观元凶（批次 9 口径「顿帧微震照给」实测打回）。
			# 大招（ji_neng）/被动（bei_dong）的顿帧是按键触发的机制反馈（低频不刷屏），
			# 保持批次 9 口径：只压闪白，顿帧+微震照给
			if lai_yuan != &"chi":
				if shu.paused:
					return null
				var mu := _zhao_main(jie)
				if mu == null or not bool(mu.get("_man_fang_zhong")):
					dun_zhen(shu, int(can["zhen"]))
				if mu != null:
					mu.call(&"fang_xiang_zhen_ping", float(can["zhen_fu"]), float(can["zhen_shi"]), fang)
			return null
		_shan_nei_zhi[jian] = xian_zai
	var shan := fan_se_shan(shu, float(can["shan"]))
	if shu.paused:
		return shan
	var mu := _zhao_main(jie)
	# 大招慢放坡道期间只闪不顿（与树暂停同例）：坡道每帧自己写流速，顿帧压下去的下一帧就被坡道盖掉，
	# 玩家根本读不出那一下，只会把「先快后慢」的恢复曲线打脏（咬击 / 连吞爆发撞进大招演出时）
	if mu == null or not bool(mu.get("_man_fang_zhong")):
		dun_zhen(shu, int(can["zhen"]))
	if mu != null:
		mu.call(&"fang_xiang_zhen_ping", float(can["zhen_fu"]), float(can["zhen_shi"]), fang)
	return shan


static func shan_bai(jie: Node, lai_yuan: StringName, qiang := 0.42) -> ColorRect:
	# 纯闪白（批次 8，2026-12-01）：只要 1 帧反色闪 + 来源内置 CD，不给顿帧/微震/粒子特效
	# 用户反馈「吃的特效太卡」：吞食反馈退役整套爆发，只留这一下白闪（lai_yuan 300ms 内同类只闪一下）
	# 返回那张反色闪（被同类节流压掉 = null）
	if jie == null or not jie.is_inside_tree():
		return null
	var shu := jie.get_tree()
	if shu == null:
		return null
	if lai_yuan != &"":
		var xian_zai := Time.get_ticks_msec()
		var jian := String(lai_yuan)
		if xian_zai - int(_shan_nei_zhi.get(jian, -SHAN_NEI_ZHI_CD)) < SHAN_NEI_ZHI_CD:
			return null  # 同类节流：压掉，不刷新 CD 时间戳
		_shan_nei_zhi[jian] = xian_zai
	return fan_se_shan(shu, qiang)


static func shan_bai_chong_zhi(lai_yuan: StringName) -> void:
	# 清掉某来源的闪白内置 CD 时间戳：下一次该来源闪白必定亮（鬼火引路段开启等重置口用）
	_shan_nei_zhi.erase(String(lai_yuan))


static func shan_cd_zai(lai_yuan: StringName) -> bool:
	# 该来源的闪白内置 CD 是否正在生效（测试/调用方的确定性查询：时间戳同步写入，无帧级竞态）
	var shang := int(_shan_nei_zhi.get(String(lai_yuan), -1))
	return shang >= 0 and Time.get_ticks_msec() - shang < SHAN_NEI_ZHI_CD


static func dun_zhen(shu: SceneTree, zhen: int) -> void:
	# 顿帧：按「帧」计，不按秒——挂在 SceneTree.process_frame 上逐帧倒数，场景切了也会走完，绝不把流速漏在 0.02
	if zhen <= 0 or shu == null:
		return
	if dun_zhen_sheng_yu <= 0:
		_dun_zhen_qian = Engine.time_scale
		Engine.time_scale = DUN_ZHEN_LIU_SU
		if not shu.process_frame.is_connected(_zou_dun_zhen):
			shu.process_frame.connect(_zou_dun_zhen)
	# 顿帧里又挨一下：只续帧数，不重新记「之前的流速」（否则会把 0.02 记成正常值，永远回不来）
	dun_zhen_sheng_yu = maxi(dun_zhen_sheng_yu, zhen)


static func _zou_dun_zhen() -> void:
	dun_zhen_sheng_yu -= 1
	if dun_zhen_sheng_yu > 0:
		return
	dun_zhen_sheng_yu = 0
	var shu := Engine.get_main_loop() as SceneTree
	if shu != null and shu.process_frame.is_connected(_zou_dun_zhen):
		shu.process_frame.disconnect(_zou_dun_zhen)
	# 只有流速还是我们压下去的那个值才还回去：专属技慢放期间 Main 每帧自己写流速，不抢
	if is_equal_approx(Engine.time_scale, DUN_ZHEN_LIU_SU):
		Engine.time_scale = _dun_zhen_qian


static func fan_se_shan(shu: SceneTree, qiang: float) -> ColorRect:
	# 反色闪：懒建 CanvasLayer 1「FanSeShanCeng」（与 HUD 同层，插到场景最前 = 先于 HUD 绘制），返回全屏 ColorRect
	if shu == null:
		return null
	var chang_jing: Node = shu.current_scene
	if chang_jing == null or not chang_jing.is_inside_tree():
		chang_jing = shu.root
	if chang_jing == null:
		return null
	var ceng := chang_jing.get_node_or_null(^"FanSeShanCeng") as CanvasLayer
	if ceng == null:
		ceng = CanvasLayer.new()
		ceng.name = "FanSeShanCeng"
		ceng.layer = 1
		ceng.process_mode = Node.PROCESS_MODE_ALWAYS  # 树暂停时也照常按时撤
		var ju := _FanSe.new()
		ju.name = "Shan"
		ju.set_anchors_preset(Control.PRESET_FULL_RECT)
		ju.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cai := ShaderMaterial.new()
		cai.shader = FAN_SE_ZHE_SE
		cai.set_shader_parameter(&"qiang_du", qiang)
		ju.material = cai
		ju.visible = false
		ceng.add_child(ju)
		chang_jing.add_child(ceng)
		chang_jing.move_child(ceng, 0)
	var ju := ceng.get_node(^"Shan") as _FanSe
	(ju.material as ShaderMaterial).set_shader_parameter(&"qiang_du", qiang)
	ju.qi_zhen = Engine.get_process_frames()
	ju.liang_zhe_biao = false
	ju.show()
	return ju


static func fan_se_zhong(shu: SceneTree) -> bool:
	# 当前是否正亮着反色闪（测试用）
	if shu == null or shu.current_scene == null:
		return false
	var ceng := shu.current_scene.get_node_or_null(^"FanSeShanCeng/Shan") as ColorRect
	return ceng != null and ceng.visible


static func _zhao_main(jie: Node) -> Node:
	# 往上找会「沿方向微震」的场景协调者（Main）；找不到就不震，不报错
	var p := jie
	while p != null:
		if p.has_method(&"fang_xiang_zhen_ping"):
			return p
		p = p.get_parent()
	return null
