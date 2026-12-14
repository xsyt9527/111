extends Node2D
class_name VfxAmbientPool

## 《深海食纪》共享余韵微粒池（2026-11-28）
## 全局只有一个节点，承接大招 / 命中散出来的「余韵」：上浮气泡、电火花、余烬（各活 0.8–1.5 秒），
## 外加瞬时染色光斑（叠亮层，照亮周边鱼群）。所有微粒在同一个 _draw 里画方块 = 1 个 Draw Call；
## 光斑单独一层叠亮 = 再加 1 个。超 SHANG_XIAN 丢最老的，绝不限帧也不泄漏。
## 一行调用：VfxAmbientPool.pen(任意在树的节点, 世界位置, 类型, 数量, 颜色, 大小倍率)

const SHANG_XIAN := 160  # 微粒总数上限
const GUANG_SHANG_XIAN := 8  # 同时存在的染色光斑上限
const GUANG_SHI_CHANG := 0.35  # 染色光斑时长（秒）
const WEI_QI_PAO := 0  # 上浮气泡
const WEI_DIAN_HUO := 1  # 电火花
const WEI_YU_JIN := 2  # 余烬

var pixel_snap: float = 2.0
var _wei: Array[Dictionary] = []  # 微粒：{wei, su, sheng, zong, lei, se, da, miao}
var _guang: Array[Dictionary] = []  # 光斑：{wei, ban_jing, sheng, zong, se}
var _guang_ceng: Node2D = null
var _miao_zi := 0  # 微粒序号（当哈希种子：闪烁 / 摆动相位各不相同）


static func qu(shu: SceneTree) -> VfxAmbientPool:
	# 取当前场景的微粒池（懒建一个，挂在场景根下：换场景自动清掉）
	if shu == null:
		return null
	var chang_jing: Node = shu.current_scene
	if chang_jing == null or not chang_jing.is_inside_tree():
		chang_jing = shu.root
	if chang_jing == null:
		return null
	var chi := chang_jing.get_node_or_null(^"VfxAmbientPool") as VfxAmbientPool
	if chi == null:
		chi = VfxAmbientPool.new()
		chi.name = "VfxAmbientPool"
		chi.z_index = 6  # 技能特效已与鱼同层（z=0）：余韵粒子池压在鱼前飘，不埋进场景
		var ceng := Node2D.new()
		ceng.name = "Guang"
		var cai := CanvasItemMaterial.new()
		cai.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		ceng.material = cai
		ceng.draw.connect(func() -> void: chi._hua_guang(ceng))
		chi.add_child(ceng)
		chi._guang_ceng = ceng
		chang_jing.add_child(chi)
	return chi


static func pen(jie: Node, wei: Vector2, lei: int, shu: int, se: Color, bei: float = 1.0) -> int:
	# 喷一把微粒，返回真正放进去的粒数（没在树里 / 池建不出来 = 0）
	if jie == null or not jie.is_inside_tree():
		return 0
	var chi := qu(jie.get_tree())
	if chi == null:
		return 0
	return chi.tian(wei, lei, shu, se, bei)


static func guang_ban(jie: Node, wei: Vector2, ban_jing: float, se: Color) -> bool:
	# 瞬时染色光斑：0.35 秒内把周围一圈海水 / 鱼群染成大招主色再退净
	if jie == null or not jie.is_inside_tree():
		return false
	var chi := qu(jie.get_tree())
	if chi == null:
		return false
	chi._guang.append({"wei": wei, "ban_jing": maxf(ban_jing, 8.0), "sheng": GUANG_SHI_CHANG,
			"zong": GUANG_SHI_CHANG, "se": se})
	while chi._guang.size() > GUANG_SHANG_XIAN:
		chi._guang.pop_front()
	return true


func tian(wei: Vector2, lei: int, shu: int, se: Color, bei: float) -> int:
	var fang := 0
	for i in maxi(shu, 0):
		var miao := _miao_zi
		_miao_zi += 1
		var h1 := _ha(miao, 1)
		var h2 := _ha(miao, 2)
		var h3 := _ha(miao, 3)
		var zong := lerpf(0.8, 1.5, h3)
		var qi := wei
		var su := Vector2.ZERO
		var da := 2.0
		var yan := se
		match lei:
			WEI_DIAN_HUO:
				# 电火花：朝随机方向蹦出去，越飞越慢，活着的时候一闪一闪
				su = Vector2.from_angle(h1 * TAU) * lerpf(120.0, 220.0, h2) * bei
				zong = lerpf(0.8, 1.0, h3)
				da = 2.0
				yan = se.lerp(Color.WHITE, 0.7)
			WEI_YU_JIN:
				# 余烬：原地慢慢往上飘，颜色按散热色阶从亮金退到暗烬
				qi = wei + Vector2((h1 - 0.5) * 36.0, (h2 - 0.5) * 24.0) * bei
				su = Vector2(0.0, -lerpf(12.0, 24.0, h3))
				yan = se.lerp(Color.WHITE, 0.4)
			_:
				# 气泡：从命中点附近冒出来往上浮，左右轻微摆
				qi = wei + Vector2((h1 - 0.5) * 36.0, (h2 - 0.5) * 20.0) * bei
				su = Vector2(0.0, -lerpf(26.0, 46.0, h3)) * bei
				da = 2.0 + float(int(h2 * 2.0)) * pixel_snap
				yan = se.lerp(Color.WHITE, 0.55)
		_wei.append({"wei": qi, "su": su, "sheng": zong, "zong": zong, "lei": lei, "se": yan,
				"da": da * bei, "miao": miao})
		fang += 1
	while _wei.size() > SHANG_XIAN:
		_wei.pop_front()
	queue_redraw()
	return fang


func shu_liang() -> int:
	return _wei.size()


func _ha(miao: int, lie: int) -> float:
	# 微粒级哈希 0~1：同一粒每次取值恒定（不用 randf：粒子行为可复现）
	var x := (miao * 73856093) ^ (lie * 19349663)
	x = (x ^ (x >> 13)) & 0xFFFFFFFF
	x = (x * 1274126177) & 0xFFFFFF
	return float(x) / 16777216.0


func _process(delta: float) -> void:
	var i := _wei.size() - 1
	while i >= 0:
		var w: Dictionary = _wei[i]
		w["sheng"] = float(w["sheng"]) - delta
		if float(w["sheng"]) <= 0.0:
			_wei.remove_at(i)
			i -= 1
			continue
		match int(w["lei"]):
			WEI_QI_PAO:
				w["wei"] = (w["wei"] as Vector2) + Vector2(
						sin((float(w["zong"]) - float(w["sheng"])) * 5.0 + float(w["miao"])) * 10.0,
						(w["su"] as Vector2).y) * delta
			WEI_DIAN_HUO:
				var su: Vector2 = (w["su"] as Vector2) * maxf(0.0, 1.0 - 4.5 * delta)
				w["su"] = su
				w["wei"] = (w["wei"] as Vector2) + su * delta
			WEI_YU_JIN:
				w["wei"] = (w["wei"] as Vector2) + Vector2(
						sin((float(w["zong"]) - float(w["sheng"])) * 3.0 + float(w["miao"])) * 6.0,
						(w["su"] as Vector2).y) * delta
		i -= 1
	i = _guang.size() - 1
	while i >= 0:
		var g: Dictionary = _guang[i]
		g["sheng"] = float(g["sheng"]) - delta
		if float(g["sheng"]) <= 0.0:
			_guang.remove_at(i)
		i -= 1
	queue_redraw()
	if _guang_ceng != null:
		_guang_ceng.queue_redraw()


func _draw() -> void:
	# 全部微粒画在同一个 CanvasItem 里：只有方块、没有贴图切换 → 1 个 Draw Call
	var ge := maxf(pixel_snap, 1.0)
	var zhen := Engine.get_process_frames()
	for w in _wei:
		var u := 1.0 - float(w["sheng"]) / float(w["zong"])  # 0 刚生 → 1 将死
		var se: Color = w["se"]
		var a := 1.0
		match int(w["lei"]):
			WEI_QI_PAO:
				if u > 0.7:
					a = (1.0 - u) / 0.3  # 前 70% 生命满亮，后面才淡
			WEI_DIAN_HUO:
				var shan := 1.0 if _ha(zhen + int(w["miao"]), 7) > 0.4 else 0.35
				a = (1.0 - u) * shan
			WEI_YU_JIN:
				var jie := mini(int(u * 4.0), 3)
				var lie: Color = PixelVfxNode.RE_LIE_HUO[3 - jie] if se.r >= se.b else PixelVfxNode.RE_LIE_DIAN[3 - jie]
				se = Color(lie.r, lie.g, lie.b, 1.0)
				a = (1.0 - u * u) * (1.0 if _ha(zhen / 3 + int(w["miao"]), 9) > 0.25 else 0.6)
		if a <= 0.01:
			continue
		var d := maxf(ge, snappedf(float(w["da"]), ge))
		var zuo_shang := ((w["wei"] as Vector2) - Vector2(d, d) * 0.5).snapped(Vector2(ge, ge))
		draw_rect(Rect2(zuo_shang, Vector2(d, d)), Color(se.r, se.g, se.b, a))


func _hua_guang(ceng: CanvasItem) -> void:
	# 瞬时染色光斑：4 圈同心色带（半径按 4px 取整）叠亮，照亮下面的鱼群与海水；按剩余寿命退净
	for g in _guang:
		var bi := clampf(float(g["sheng"]) / float(g["zong"]), 0.0, 1.0)
		var se: Color = g["se"]
		var ban_jing := float(g["ban_jing"])
		for k in 4:
			var r := maxf(4.0, floorf(ban_jing * (1.0 - float(k) * 0.24) / 4.0) * 4.0)
			ceng.draw_circle(g["wei"] as Vector2, r, Color(se.r, se.g, se.b, bi * (0.07 + float(k) * 0.045)))
