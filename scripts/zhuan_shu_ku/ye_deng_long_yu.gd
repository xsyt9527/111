extends RefCounted
# 灯笼鱼（ye_deng_long_yu）专属技模块——3 分支 ×（1 主动 + 1 被动）
# 契约见 docs/专属技模块_开发契约.md
# 三条分支：幽冥引路灯（鬼火引路/幽冥体）、星落游魂（星辰隐形/星座余晖）、
# 爆裂磷光兽（磷光爆闪/爆裂体质）。数值全部从 NengLi 读，模块只管行为与状态。

const ZHU_DONG_IDS: Array[StringName] = [&"gui_huo_yin_lu", &"xing_chen_yin_xing", &"lin_guang_bao_shan"]
const BEI_DONG_IDS: Array[StringName] = [&"you_ming_ti", &"xing_zuo_yu_hui", &"bao_lie_ti_zhi"]

# 每玩家状态：全部走 yu 的 meta，不给 Yu 加成员变量
const META_GUI_HUO := &"zs_gui_huo_yin_lu_huo"  # 条目数组（批次 8 群体）：飞行段 {huo, mu}；命中后 {mu, sheng_yu} 引路段
const META_YIN_SHEN := &"zs_xing_chen_yin_xing"  # {sheng_yu: float, shou_ci: bool}
const META_LIN_GUANG := &"zs_lin_guang_bao_shan"  # {qian_yao: float, fan_zhi_mang: float}

const GUI_HUO_ZHEN_MING := "YeDengGuiHuo"  # 鬼火节点名：自测按名查找
const QIAN_YAO_SHI_CHANG := 0.5  # 行为常量：磷光爆闪前摇（前摇期间玩家仍可行动）
const FAN_ZHI_MANG_YAO_SHANG_BEI := 0.75  # 反致盲期间咬伤倍率：看不见弱点 = ×0.75
const GUI_HUO_CHU_SHI_BIAN := 0.55  # 鬼火视觉大小（像素倍数，行为常量）
const GUI_HUO_TU_BIAN := 24  # 鬼火光球贴图边长（像素）：×0.55 后约 13px，与体长比例相称
const GUI_HUO_ZI_HUI_JIE_DIAN := "ZiHui"  # 鬼火自毁计时器名

static var _GUI_HUO_TU: ImageTexture = null  # 程序生成的鬼火光球（全进程共用一份）


static func guan_zhu_dong(bian_hao: StringName) -> bool:
	return ZHU_DONG_IDS.has(bian_hao)


static func zhu_dong_ids() -> Array[StringName]:
	return ZHU_DONG_IDS


static func bei_dong_ids() -> Array[StringName]:
	return BEI_DONG_IDS


static func shi_fang(yu, neng: NengLi, dang: int) -> bool:
	# 主动释放：返回 true 才扣冷却/播音效；false = 空放（条件不足）
	if yu == null or neng == null:
		return false
	match neng.bian_hao:
		&"gui_huo_yin_lu":
			return _shi_fang_gui_huo(yu, neng, dang)
		&"xing_chen_yin_xing":
			return _shi_fang_xing_chen(yu, neng, dang)
		&"lin_guang_bao_shan":
			return _shi_fang_lin_guang(yu, neng, dang)
	return false


static func geng_xin(yu, neng: NengLi, delta: float) -> void:
	# 每帧：只对已装备技能调用（框架已过滤）；持续效果、召唤物、节拍都写这里
	if yu == null or neng == null:
		return
	match neng.bian_hao:
		&"gui_huo_yin_lu":
			_geng_gui_huo(yu, neng, delta)
		&"xing_chen_yin_xing":
			_geng_xing_chen(yu, neng, delta)
		&"lin_guang_bao_shan":
			_geng_lin_guang(yu, neng, delta)
		&"you_ming_ti":
			# 幽冥体（被动）：暗雾裹身常驻脉冲（TASK-032）：7 秒一轮，资源窗口 3 秒
			if TeXiaoKu.aur_ma_chong(yu, &"you_ming_ti", 7.0):
				TeXiaoKu.bo_dan_guang_huan(yu, &"you_ming_ti", 7.6)  # 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_you_ming_ti 资源与注册保留
		_:
			pass  # 三个被动没有每帧效果：xing_zuo 的 1s 由隐身结束/破隐瞬间给


static func shi_jian(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> bool:
	# 事件钩子：返回 true = 事件被吃掉（主流程立刻 return）
	if yu == null or neng == null:
		return false
	match neng.bian_hao:
		&"xing_chen_yin_xing":
			return _shi_jian_xing_chen(yu, neng, jian, shu_ju)
		&"xing_zuo_yu_hui":
			return _shi_jian_xing_zuo(yu, neng, jian, shu_ju)
		&"bao_lie_ti_zhi":
			return _shi_jian_bao_lie(yu, neng, jian, shu_ju)
	return false


static func wen(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> float:
	# 数值查询：返回倍率；没装备时框架直接不调用，默认 1.0
	if yu == null or neng == null:
		return 1.0
	match neng.bian_hao:
		&"xing_chen_yin_xing":
			return _wen_xing_chen(yu, neng, jian, shu_ju)
		&"you_ming_ti":
			return _wen_you_ming(yu, neng, jian, shu_ju)
		&"lin_guang_bao_shan":
			return _wen_lin_guang(yu, neng, jian, shu_ju)
	return 1.0


# ---- 通用小工具 ----

static func _zhi(neng: NengLi, jian: StringName, dang: int) -> float:
	# 统一从能力表读值：专属技单档，dang_zhi 没写档位表就回退基础字段
	return neng.dang_zhi(jian, dang)


static func _di_ren(yu) -> Array:
	# 统一敌人列表：普通鱼 + 机械船；旧假人/测试退回 "yu_npc"
	if yu != null and is_instance_valid(yu) and yu.has_method("di_ren_lie"):
		return yu.di_ren_lie()
	if yu != null and is_instance_valid(yu) and yu.is_inside_tree():
		return yu.get_tree().get_nodes_in_group(&"yu_npc")
	return []


static func _zui_jin_npc(yu) -> Node2D:
	# 最近的活目标：跳过 si_le / 无效实例；机械船也可被鬼火锁定（魅惑限时）
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return null
	var zui_jin: Node2D = null
	var zui_jin_ju := INF
	for npc in _di_ren(yu):
		var ju: float = yu.global_position.distance_squared_to(npc.global_position)
		if ju < zui_jin_ju:
			zui_jin_ju = ju
			zui_jin = npc
	return zui_jin


# ---- 鬼火引路（幽冥引路灯·主动）----

static func _shi_fang_gui_huo(yu, neng: NengLi, dang: int) -> bool:
	# 批次 8 群体（2026-12-01）：探测范围（10 身位，下限 600px）内「每条」活目标各飞一颗鬼火
	# ——原来只挑最近 1 条；每颗鬼火独立飞行/命中/引路，互不牵连
	# 空放：范围内没有可飞向的活鱼 → false（不扣冷却）
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return false
	var ju_li := maxf(yu._shen_wei() * 10.0, 600.0)
	var zhuang_lie := []
	for npc in _di_ren(yu):
		if yu.global_position.distance_to(npc.global_position) > ju_li:
			continue
		var huo := _zao_gui_huo(yu, neng, dang)
		if huo == null:
			return false  # 鬼火生成失败（无场景层）：整体空放，不扣冷却（老口径）
		zhuang_lie.append({"huo": huo, "mu": npc})
	if zhuang_lie.is_empty():
		return false
	yu.set_meta(META_GUI_HUO, zhuang_lie)
	return true


static func _zao_gui_huo(yu, neng: NengLi, dang: int) -> Node2D:
	# 鬼火视觉：挂场景层，不继承玩家体型缩放；Timer 自毁保证卸下技能也不会留孤儿节点
	var gen: Node = yu.get_parent()
	if gen == null or not is_instance_valid(gen) or not gen.is_inside_tree():
		return null
	var huo := Sprite2D.new()
	huo.name = GUI_HUO_ZHEN_MING
	huo.texture = _gui_huo_tu()
	huo.scale = Vector2.ONE * GUI_HUO_CHU_SHI_BIAN
	huo.modulate = Color(0.55, 1.0, 0.82, 1.0)
	huo.z_index = 5
	var cai := CanvasItemMaterial.new()
	cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD  # 发光叠色，深海里不会出现黑方块
	huo.material = cai
	gen.add_child(huo)
	huo.global_position = yu.global_position
	var timer := Timer.new()
	timer.name = GUI_HUO_ZI_HUI_JIE_DIAN
	timer.wait_time = maxf(0.01, _zhi(neng, &"fu_shu_zhi", dang))
	timer.one_shot = true
	timer.timeout.connect(huo.queue_free)
	huo.add_child(timer)
	timer.start()
	return huo


static func _gui_huo_tu() -> Texture2D:
	# 鬼火外观程序生成（A5，2026-11-27）：不再取旧 v2 图集首帧、也不再兜底旧电光帧。
	# 一颗灰绿光球（中心亮、边缘透明），配加法混合在深海里就是一团幽火；首次调用生成后缓存。
	if _GUI_HUO_TU == null:
		var bian := GUI_HUO_TU_BIAN
		var tu: Image = Image.create_empty(bian, bian, false, Image.FORMAT_RGBA8)
		var zhong := Vector2(bian * 0.5, bian * 0.5)
		for y in bian:
			for x in bian:
				var ju: float = Vector2(x + 0.5, y + 0.5).distance_to(zhong) / (bian * 0.5)
				var liang: float = clampf(1.0 - ju, 0.0, 1.0)
				tu.set_pixel(x, y, Color(0.62, 1.0, 0.85, pow(liang, 0.6)))
		_GUI_HUO_TU = ImageTexture.create_from_image(tu)
	return _GUI_HUO_TU


static func _geng_gui_huo(yu, neng: NengLi, delta: float) -> void:
	# 批次 8 群体（2026-12-01）：META_GUI_HUO 是条目数组——逐条推进/命中/引路，失效条目剔除，全没了清 meta
	if not yu.has_meta(META_GUI_HUO):
		return
	var lie_v: Variant = yu.get_meta(META_GUI_HUO)
	if not (lie_v is Array):
		return
	var xin_lie := []
	for zhuang in lie_v:
		if _geng_gui_huo_yi_tiao(yu, neng, delta, zhuang):
			xin_lie.append(zhuang)
	if xin_lie.is_empty():
		yu.remove_meta(META_GUI_HUO)
	else:
		yu.set_meta(META_GUI_HUO, xin_lie)


static func _geng_gui_huo_yi_tiao(yu, neng: NengLi, delta: float, zhuang: Dictionary) -> bool:
	# 单条鬼火的推进/命中/引路（原单条逻辑原样搬）：返回 false = 该条目结束
	# 2026-11-30 崩溃修复：魅惑鱼被吞后 meta 残留 freed 引用，`as Node2D` 对已释放对象
	# 每帧抛「Trying to cast a freed object」（练习场日志 14:12/14:13 两场确凿复现，_process 刷屏干爆）——
	# 必须先 is_instance_valid 再转换，与爆裂体质 bei_yao 分支同款顺序
	var huo_v: Variant = zhuang.get("huo", null)
	var huo: Node2D = huo_v as Node2D if is_instance_valid(huo_v) else null
	var mu_v: Variant = zhuang.get("mu", null)
	var mu: Node2D = mu_v as Node2D if is_instance_valid(mu_v) else null
	var you_huo := huo != null and is_instance_valid(huo)
	if not you_huo and not zhuang.has(&"sheng_yu"):
		return false  # 鬼火节点没了又不在引路段：状态作废
	if mu == null or not is_instance_valid(mu) or mu.is_queued_for_deletion() or bool(mu.get("si_le")):
		if you_huo:
			huo.queue_free()  # 目标先死：鬼火散掉，不飞向尸体
		return false
	if not you_huo:
		# 引路段（2026-11-28 帮吃）：魅惑还在，就把落点每帧刷到玩家嘴前——被魅惑的鱼一路追进嘴里
		var sheng := float(zhuang.get(&"sheng_yu", 0.0)) - maxf(0.0, delta)
		if sheng <= 0.0 or not (mu.has_method("you_zhuang_tai") and bool(mu.call("you_zhuang_tai", &"mei_huo"))):
			return false  # 魅惑到点 / 中途解除：鬼火散尽，鱼恢复自主
		zhuang[&"sheng_yu"] = sheng
		# 批次 4（2026-11-30）加固：_mei_huo_dian 是 YuNpc 的变量，机械船没有——
		# 以前对船每帧 set() 未声明属性，控制台错误刷屏（疑似「游戏干爆」元凶之一）；船的魅惑=限时停攻击，不追火
		if mu is YuNpc and yu.has_method("zui_jian_dian"):
			mu.set(&"_mei_huo_dian", yu.zui_jian_dian())
		return true
	var bu: float = maxf(0.0, _zhi(neng, &"shu_zhi", 1)) * yu._shen_wei() * maxf(0.0, delta)
	if bu <= 0.0:
		return true
	if huo.global_position.distance_to(mu.global_position) <= bu + 8.0:
		# 命中：上魅惑，落点=鬼火当前位置（NPC 反向追随该点）
		var mei_huo_miao := maxf(0.0, _zhi(neng, &"chi_xu", 1))
		if mu.has_method("jia_zhuang_tai"):
			mu.call("jia_zhuang_tai", &"mei_huo", mei_huo_miao, huo.global_position)
		if yu.get_parent() != null:
			# 鬼火抵达：灰绿鬼火在目标身上爆开；尺寸随目标体长
			TeXiaoKu.bo_ming(&"jn_gui_huo_yin_lu", yu.get_parent(), huo.global_position,
					TeXiaoKu.ti_kuan(mu) * 1.0, {"chi_xu": 0.8})
		huo.queue_free()
		# 帮吃（2026-11-28）：鬼火不散，改挂在玩家嘴前引路；这条鱼魅惑期间进嘴圈免门槛整吞
		if mu.has_method("you_zhuang_tai") and bool(mu.call("you_zhuang_tai", &"mei_huo")):
			zhuang.clear()
			zhuang["mu"] = mu
			zhuang["sheng_yu"] = mei_huo_miao
			if yu.has_method("shan_bai_chong_zhi"):
				yu.shan_bai_chong_zhi()  # 批次 8：鬼火引路段开启=技能激活，重置「吃」来源闪白 CD
			if yu.has_method("jia_ji_neng_tun_mian_jian"):
				yu.jia_ji_neng_tun_mian_jian(mu, mei_huo_miao)
			return true
		return false  # 魅惑没挂上（首领免疫）：条目照常清理
	huo.global_position = huo.global_position.move_toward(mu.global_position, bu)
	return true


# ---- 星辰隐形（星落游魂·主动）----

static func _shi_fang_xing_chen(yu, neng: NengLi, dang: int) -> bool:
	# 4s 完全隐身：wudi + _ni_liu_sheng_yu 双重覆盖；感知倍率在 wen 里给 0
	var chi_xu := maxf(0.01, _zhi(neng, &"chi_xu", dang))
	# 批次33：星辰隐形接线（隐身启动/破隐特效）——启动瞬间播星尘循环贴身，节点记进 meta 供破隐收口
	var te_xiao := _bo_xing_chen_te_xiao(yu, chi_xu)
	yu.set_meta(META_YIN_SHEN, {"sheng_yu": chi_xu, "shou_ci": true, "te_xiao": te_xiao})
	yu.jin_ru_wudi(chi_xu)
	yu._ni_liu_sheng_yu = maxf(yu._ni_liu_sheng_yu, chi_xu)
	_she_yin_shen_tou_ming(yu, true)
	return true


static func _geng_xing_chen(yu, _neng: NengLi, delta: float) -> void:
	# 到期结束：清 meta、恢复透明度；若装了星座余晖，给 1s 无敌（“隐身结束”触发）
	if not yu.has_meta(META_YIN_SHEN):
		return
	var zhuang = yu.get_meta(META_YIN_SHEN)
	if not (zhuang is Dictionary):
		return
	var sheng_yu := float(zhuang.get("sheng_yu", 0.0)) - maxf(0.0, delta)
	if sheng_yu > 0.0:
		zhuang["sheng_yu"] = sheng_yu
		yu.set_meta(META_YIN_SHEN, zhuang)
		yu._ni_liu_sheng_yu = maxf(yu._ni_liu_sheng_yu, sheng_yu)  # 连续覆盖
		_she_yin_shen_tou_ming(yu, true)
		return
	_jie_shu_yin_shen(yu)
	_gei_xing_zuo_yu_hui(yu)


static func _jie_shu_yin_shen(yu) -> void:
	# 结束/破隐的唯一收口：清状态 + 恢复半透明；不主动改 wudi/_ni_liu（让它们按自身计时走完）
	if yu == null or not is_instance_valid(yu):
		return
	if yu.has_meta(META_YIN_SHEN):
		var zhuang = yu.get_meta(META_YIN_SHEN)
		if zhuang is Dictionary:
			_ting_xing_chen_te_xiao(zhuang.get("te_xiao", null))
		yu.remove_meta(META_YIN_SHEN)
		# 批次33：星辰隐形接线（隐身启动/破隐特效）——破隐瞬间同一键再播一次消散感
		#（循环片不传 xun_huan，按帧播完走 chi_xu 淡出；mian_cd 防与启动播撞 1.5s 全局 CD）
		if yu.get_parent() != null:
			TeXiaoKu.bo_ming(&"jn_xing_chen_yin_xing", yu.get_parent(), yu.global_position,
					TeXiaoKu.ti_kuan(yu) * 1.6, {"chi_xu": 0.7, &"mian_cd": true})
	_she_yin_shen_tou_ming(yu, false)


static func _bo_xing_chen_te_xiao(yu, chi_xu: float) -> Node2D:
	# 批次33：星辰隐形接线（隐身启动/破隐特效）——启动瞬间播 jn_xing_chen_yin_xing：
	# 星尘贴身循环到隐身窗口结束（gen_sui 跟随）；贴图豁免染色（StarDust 自带色，不传 tint）；
	# 特效层是独立节点，透明度不叠本体 alpha（本体显隐仍只走 _she_yin_shen_tou_ming）
	if yu == null or not is_instance_valid(yu) or yu.get_parent() == null:
		return null
	return TeXiaoKu.bo_ming(&"jn_xing_chen_yin_xing", yu.get_parent(), yu.global_position,
			TeXiaoKu.ti_kuan(yu) * 1.6,
			{"gen_sui": yu, "chi_xu": chi_xu, &"mian_cd": true})


static func _ting_xing_chen_te_xiao(fx_v: Variant) -> void:
	# 批次33：破隐时停掉启动循环星尘（新库节点 stop_vfx 自带渐隐；旧贴图循环片直接收掉，
	# 消散感交给紧随其后的二次播放，绝不碰本体 modulate）
	if fx_v == null or not is_instance_valid(fx_v):
		return
	var fx: Node = fx_v as Node
	if fx == null or fx.is_queued_for_deletion():
		return
	if fx.has_method("stop_vfx"):
		fx.call("stop_vfx")
	else:
		fx.queue_free()


static func _she_yin_shen_tou_ming(yu, kai: bool) -> void:
	# 玩家本体半透明反馈；破隐恢复时若通用潜伏还在，就不抢它的 0.45
	if yu == null or not is_instance_valid(yu) or not yu.is_inside_tree():
		return
	var ben := yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if ben == null:
		return
	if kai:
		ben.modulate.a = 0.45
	elif not yu.yin_shen and float(yu._yin_shen_sheng_yu) <= 0.0:
		ben.modulate.a = 1.0


static func _yin_shen_zhong(yu) -> bool:
	return yu != null and is_instance_valid(yu) and yu.has_meta(META_YIN_SHEN)


static func _gei_xing_zuo_yu_hui(yu) -> void:
	# 星座余晖：只在装了被动时给，秒数从被动表读（默认 1.0）
	if yu == null or not is_instance_valid(yu):
		return
	if ZhangBen.dang_qian_bei_dong_ceng(&"xing_zuo_yu_hui") <= 0:
		return
	var bei := ZhangBen.zhao_bei_dong(&"xing_zuo_yu_hui")
	if bei == null:
		return
	var miao := maxf(0.0, bei.dang_zhi(&"shu_zhi", 1))
	if miao <= 0.0:
		return
	yu._ni_liu_sheng_yu = maxf(yu._ni_liu_sheng_yu, miao)
	if yu.get_parent() != null:
		# 星座余晖（被动专属，TASK-032）：星座护盾绕身覆盖无敌秒
		# 批次27：被动视觉简化为淡光环（用户拍板：减性能消耗）；旧 bd_xing_zuo_yu_hui 资源与注册保留
		TeXiaoKu.bo_dan_guang_huan(yu, &"xing_zuo_yu_hui", maxf(0.2, miao))


static func _wen_xing_chen(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> float:
	if jian == &"gan_zhi_bei":
		# 完全隐身：NPC 看玩家的感知半径归零（不是 -25%，是彻底失去目标）
		return 0.0 if _yin_shen_zhong(yu) else 1.0
	if jian == &"yao_shang_bei":
		if not _yin_shen_zhong(yu):
			return 1.0
		var bu := StringName(str(shu_ju.get("bu", "")))
		if bu != &"zhi_ming":
			return 1.0  # 只对致命区；普通咬击不消耗首次加成
		var zhuang = yu.get_meta(META_YIN_SHEN, null)
		if zhuang == null or not (zhuang is Dictionary):
			return 1.0
		if not bool(zhuang.get("shou_ci", false)):
			return 1.0
		zhuang["shou_ci"] = false
		yu.set_meta(META_YIN_SHEN, zhuang)
		return maxf(0.0, _zhi(neng, &"shu_zhi", 1))
	return 1.0


static func _shi_jian_xing_chen(yu, _neng: NengLi, jian: StringName, shu_ju: Dictionary) -> bool:
	# 批次 4（2026-11-30）定时隐身：只有「咬中比自己大的目标」才破隐；
	# 受击不再破隐（bei_yao 忽略），持续到期自动现形。返回 false，不吞掉命中/伤害事件
	if jian != &"yao_zhong" or not _yin_shen_zhong(yu):
		return false
	var mu = shu_ju.get("mu", null)
	if mu == null or not is_instance_valid(mu):
		return false
	if float(mu.get("tixing")) <= float(yu.tixing):
		return false  # 咬的是比自己小的：隐身照旧，倍率不消耗
	_jie_shu_yin_shen(yu)
	_gei_xing_zuo_yu_hui(yu)
	return false


# ---- 星座余晖（星落游魂·被动）----

static func _shi_jian_xing_zuo(_yu, _neng: NengLi, jian: StringName, _shu_ju: Dictionary) -> bool:
	# 批次 4 定时隐身：受击不再破隐——星座余晖只跟「隐身结束/咬大鱼破隐」走（_gei_xing_zuo_yu_hui）。
	# 这里保持被动钩子不吞事件：直接 false
	return false


# ---- 磷光爆闪（爆裂磷光兽·主动）----

static func _shi_fang_lin_guang(yu, _neng: NengLi, _dang: int) -> bool:
	# 只写前摇状态：玩家仍可移动/转向/咬击，不锁动作
	if yu == null or not is_instance_valid(yu):
		return false
	yu.set_meta(META_LIN_GUANG, {"qian_yao": QIAN_YAO_SHI_CHANG, "fan_zhi_mang": 0.0})
	return true


static func _geng_lin_guang(yu, neng: NengLi, delta: float) -> void:
	if not yu.has_meta(META_LIN_GUANG):
		return
	var zhuang = yu.get_meta(META_LIN_GUANG)
	if not (zhuang is Dictionary):
		return
	# 反致盲窗口：先倒数，归零清 meta
	var fan := float(zhuang.get("fan_zhi_mang", 0.0))
	if fan > 0.0:
		fan -= maxf(0.0, delta)
		if fan <= 0.0:
			yu.remove_meta(META_LIN_GUANG)
			return
		zhuang["fan_zhi_mang"] = fan
		yu.set_meta(META_LIN_GUANG, zhuang)
		return
	var qian := float(zhuang.get("qian_yao", 0.0)) - maxf(0.0, delta)
	if qian > 0.0:
		zhuang["qian_yao"] = qian
		yu.set_meta(META_LIN_GUANG, zhuang)
		return
	# 前摇结束：以玩家为圆心结算一次
	# 阶梯质变（2026-11-29）：半径/电麻/直伤/致盲时长按当前档（原硬编码档 1）
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(&"lin_guang_bao_shan"), 1)
	var ban_jing := maxf(0.0, _zhi(neng, &"ban_jing", dang))
	if neng.ban_jing_shen_wei:
		ban_jing *= yu._shen_wei()
	ban_jing = float(yu.fan_wei_xiu_zheng(ban_jing, 0.5))
	var chi_xu := maxf(0.0, _zhi(neng, &"chi_xu", dang))
	var dian_ma := maxf(0.0, _zhi(neng, &"shu_zhi", dang))
	var zhi_shang := maxf(0.0, _zhi(neng, &"fu_shu_zhi", dang))
	var yuan: Vector2 = yu.global_position
	for npc in _di_ren(yu):
		if yuan.distance_to(npc.global_position) > ban_jing:
			continue
		if npc.has_method("jia_zhuang_tai"):
			npc.call("jia_zhuang_tai", &"zhi_mang", chi_xu)  # 船：致盲限时，只停攻击
		if npc.has_method("jia_dian_ma"):
			npc.call("jia_dian_ma", dian_ma)
		# 无视防御直伤对首领减半；机械船由自己的入口把「级」换 HP
		if npc.has_method("shou_zhi_jie_shang"):
			npc.call("shou_zhi_jie_shang", zhi_shang * (0.5 if bool(npc.get("shi_boss")) else 1.0))
		if yu.get_parent() != null:
			# 磷光爆闪：每个被致盲目标头上炸一朵青绿磷光；尺寸随目标体长
			# 表现加强批（只动视觉层）：花径 ×1.5 + 带 mian_cd（多目标时原版只有第一朵
			# 能冒出来，全局 CD 把其余全拦了）；fan_zhi_mang / 判定参数一律不动
			TeXiaoKu.bo_ming_yuan_su(&"lin_guang", yu.get_parent(), npc.global_position,
					TeXiaoKu.ti_kuan(npc) * 1.4, {"chi_xu": chi_xu, &"mian_cd": true})
	var fan_zhi := maxf(0.0, _zhi(neng, &"npc_shu_zhi", dang))
	if fan_zhi <= 0.0:
		yu.remove_meta(META_LIN_GUANG)
	else:
		zhuang["qian_yao"] = 0.0
		zhuang["fan_zhi_mang"] = fan_zhi
		yu.set_meta(META_LIN_GUANG, zhuang)
	if yu.get_parent() != null:
		# 磷光爆闪中心：以玩家为圆心的磷光冲击波（表现加强批：×1.5 + 免 CD + 视觉余韵拉长，
		# chi_xu 只喂特效节点寿命，致盲判定用的还是 chi_xu 原值）
		TeXiaoKu.bo_ming(&"jn_lin_guang_bao_shan", yu.get_parent(), yuan, ban_jing * 3.0,
				{"chi_xu": chi_xu + 0.3, &"mian_cd": true})  # 批次27：本体层（中心冲击波）换序列帧贴图；逐条目标小花走旧键保留
		# 二层变体：星尘亮屑撒满闪圈（免 CD）；三层错峰 0.15 秒后补一发爆裂火花
		TeXiaoKu.bo_ming(&"fb_jing_sha", yu.get_parent(), yuan, ban_jing * 2.2,
				{&"mian_cd": true})
		var er_shan: Tween = yu.create_tween()
		er_shan.tween_interval(0.15)
		er_shan.tween_callback(func() -> void:
			if yu != null and is_instance_valid(yu) and yu.is_inside_tree() \
					and yu.get_parent() != null:
				TeXiaoKu.bo_ming(&"fb_bao_lie", yu.get_parent(), yu.global_position,
						ban_jing * 2.4, {&"mian_cd": true}))


static func _wen_lin_guang(yu, _neng: NengLi, jian: StringName, _shu_ju: Dictionary) -> float:
	# 玩家侧没有状态层：反致盲用 meta 计时，期间咬伤 ×0.75（“看不见弱点”的等价取舍）
	if jian != &"yao_shang_bei" or not yu.has_meta(META_LIN_GUANG):
		return 1.0
	var zhuang = yu.get_meta(META_LIN_GUANG)
	if zhuang is Dictionary and float(zhuang.get("fan_zhi_mang", 0.0)) > 0.0:
		return FAN_ZHI_MANG_YAO_SHANG_BEI
	return 1.0


# ---- 幽冥体（幽冥引路灯·被动）----

static func _wen_you_ming(_yu, neng: NengLi, jian: StringName, _shu_ju: Dictionary) -> float:
	# 原案“暗区再 -15%”在当前工程没有暗区判定；这里只实装基础 -25%，报告写明取舍
	if jian == &"gan_zhi_bei":
		return maxf(0.0, _zhi(neng, &"shu_zhi", 1))
	return 1.0


# ---- 爆裂体质（爆裂磷光兽·被动）----

static func _shi_jian_bao_lie(yu, neng: NengLi, jian: StringName, shu_ju: Dictionary) -> bool:
	# 被咬：30% 概率反致盲 1s + 电麻 20；内部 CD 3s。返回 false——不整口免伤。
	if jian != &"bei_yao":
		return false
	if yu.nei_bu_leng_que_sheng(&"bao_lie_ti_zhi") > 0.0:
		return false
	var lai = shu_ju.get("lai_yuan", null)
	if lai == null or not is_instance_valid(lai) or not (lai is YuNpc):
		return false
	var npc := lai as YuNpc
	if npc.si_le:
		return false
	var gai := clampf(_zhi(neng, &"shu_zhi", 1), 0.0, 1.0)
	if randf() >= gai:
		return false
	var chi_xu := maxf(0.0, _zhi(neng, &"chi_xu", 1))
	var dian_ma := maxf(0.0, _zhi(neng, &"fu_shu_zhi", 1))
	npc.jia_zhuang_tai(&"zhi_mang", chi_xu)
	npc.jia_dian_ma(dian_ma)
	yu._dong_nei_bu_leng_que(&"bao_lie_ti_zhi", maxf(0.0, neng.nei_bu_leng_que))
	if yu.get_parent() != null:
		# 爆裂体质（被动专属，TASK-032）：白青爆闪在咬击者身上炸开
		if TeXiaoKu.bo_bei_dong(&"bao_lie_ti_zhi", yu, npc) == null:
			TeXiaoKu.bo_ming(&"fb_bao_lie", yu.get_parent(), npc.global_position,
					TeXiaoKu.ti_kuan(npc) * 0.8)
	return false
