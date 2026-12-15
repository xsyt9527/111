class_name XiangJiGuan
extends RefCounted
# 相机管家（批次 80，2026-12-14 从 main.gd 分权）：镜头跟随、体型口径取景、
# 震屏/定向微震，全部镜头行为归这里。
# 批次 87（2026-12-15 用户拍板）：船战专用决战取景退役——旧口径中心取玩家与船中点
# + 按地图可见矩形夹取 + 战区 limit，船吊玩家上方时玩家恒偏画面下方、贴边更甚。
# 无限世界的无限平铺海图下不存在灰区，探索/船战统一同口径：玩家恒居中、四向外海随便游。
# RefCounted 组件：main 声明成员即实例化（裸测试实例也自带），_init 由 main 注入 zhu_chang；
# 节点引用一律读 zhu_chang.camera / zhu_chang.yu / zhu_chang.ji_qi_chuan，组件自己不持有节点。

var zhu_chang: Node2D = null  # 反向引用主场景（main.gd 在 _init 注入）；节点与状态都从它读

const SHI_JIAO_TI_XING_DING_GE := 100.0  # 体型口径顶格：账本体型 1.0 起步，等级上限 Lv.99 对应 100（测试口径顶格）
const SHI_JIAO_TI_XING_XI_SHU := 1.5  # 批次 68 用户口径：体型从 1.0 到顶格，可见范围线性 ×1.5
const SHI_JIAO_FENG_DING := 3.0  # 批次 68：可见范围封顶从 2.0 放宽到 3.0（顶格 2.5 倍起步，顶格以上还有余量）

# ---- 震屏状态（随机震 + 定向微震各一套，互不覆盖）----
var _zhen_sheng_yu := 0.0  # 震屏剩余秒数（>0 = 正在震）
var _zhen_fu_du := 0.0  # 本次震屏起始幅度（世界像素）
var _zhen_shi_chang := 0.01  # 本次震屏总时长（算衰减比例用）
var _fang_zhen_sheng_yu := 0.0  # 定向微震剩余秒数（>0 = 正在震）
var _fang_zhen_fu_du := 0.0  # 定向微震起始幅度（世界像素）
var _fang_zhen_shi_chang := 0.01  # 定向微震总时长（算衰减比例用）
var _fang_zhen_fang := Vector2.RIGHT  # 受击方向（镜头沿这条轴来回摆）


static func shi_jiao_bei() -> float:
	# 批次 68：可见范围倍率改体型口径（等级口径删除——等级封顶后镜头不再拉远，
	# Lv.27 玩家实测「一只鱼占半个屏幕」）。体型 1 档 → 1.0 倍；顶格体型 100 → 2.5 倍；
	# 顶格以上线性到 3.0 封顶。camera.zoom = 1.0 / shi_jiao_bei()
	var zeng := maxf(0.0, ZhangBen.dang_qian_ti_xing - ZhangBen.JI_CHU_TI_XING)
	var ti_xing_bei := 1.0 + clampf(
			zeng / maxf(0.001, SHI_JIAO_TI_XING_DING_GE - ZhangBen.JI_CHU_TI_XING),
			0.0, 2.0) * SHI_JIAO_TI_XING_XI_SHU
	return minf(ti_xing_bei, SHI_JIAO_FENG_DING)


func kai_ju_dui_jing() -> void:
	# 开局镜头对准玩家 + 解除 limit（main._ready 调）：先对准再开平滑，避免从 (0,0) 滑过来
	var camera: Camera2D = zhu_chang.camera
	var yu: Yu = zhu_chang.yu
	camera.global_position = yu.global_position
	camera.reset_smoothing()
	camera.zoom = Vector2.ONE / shi_jiao_bei()  # 首帧就按开局等级取景，避免 Lv.1 电鳗镜头跳变


func geng_xin(delta: float, yan_chu: YanChuGuan) -> void:
	# 每帧镜头行为（main._process 编排进来）：恒玩家居中 + 无 limit，最后叠震屏。
	# 批次 87：探索/船战统一同口径（旧船战中点取景 + 战区 limit 已整体退役，见头注释）。
	var camera: Camera2D = zhu_chang.camera
	var yu: Yu = zhu_chang.yu
	camera.global_position = yu.global_position
	camera.offset = Vector2.ZERO
	# 无限世界（2026-11-29）：不设任何 limit——四向外海随便游，无限平铺海图不露灰区
	jie_chu_limit()
	camera.position_smoothing_enabled = true
	# 跟随速度随移速自适应（2026-12-06，用户反馈「走着走着人物不在画面中心」）：
	# 场景里固定 position_smoothing_speed=8，快游时相机拖尾，人物甩向移动方向前方；
	# 滞后距离 ≈ 速度 ÷ 平滑速度，按当前速度把平滑速度抬到 v÷40，保证滞后 ≤40px。
	# 静止时回到 8 的原手感。
	camera.position_smoothing_speed = clampf(yu.dang_qian_su_du / 40.0, 8.0, 30.0)
	# 镜头拉远：体型越大看得越远（批次 68：1 档 1.0× → 顶格 2.5×，3.0 封顶，单鱼 ≤ 屏高 1/4）
	# Camera2D.zoom 是放大倍数，>1 看得更少；范围 ×N 等价于 zoom ÷N
	# 专属技演出镜头（拉远/停留/滑回）在跑、或大招慢放恢复中时不抢 zoom：否则解冻当帧就被拍回基准，停留和滑回全白做（批次 F 修）
	if not yan_chu._man_fang_zhong and not yan_chu.jing_tou_yan_chu_zhong():
		# 批次 10：lerp 平滑收敛到基准——船战取景（zoom 0.85）退出、升级拉远都不再瞬跳
		#（用户反馈「打完机械船视角被拉小」：0.85 直接拍回 1.0，视野瞬间缩一截）
		# 批次 89（用户拍板）：机械船在场且未沉 → 可见范围 ×2 拉远（战斗取景），战后滑回体型口径
		var zhan_dou: bool = is_instance_valid(zhu_chang.ji_qi_chuan) \
				and not zhu_chang.ji_qi_chuan.si_le
		var bei := shi_jiao_bei() * (2.0 if zhan_dou else 1.0)
		camera.zoom = camera.zoom.lerp(Vector2.ONE / bei, 0.08)
	zou_zhen_ping(delta)  # 震屏（2026-11-27）：在上面把 offset 归零之后再抖，否则每帧被冲掉
	zou_fang_xiang_zhen_ping(delta)  # 定向微震（2026-11-28）：同理，叠在随机震屏之后


func zhen_ping(fu_du: float, shi_chang: float) -> void:
	# 震屏（2026-11-27，项目首次接入）：短促随机抖动，幅度线性衰减到 0；连着震取「更强」的那次
	if _zhen_sheng_yu <= 0.0 or fu_du * shi_chang >= _zhen_fu_du * _zhen_sheng_yu:
		_zhen_fu_du = fu_du
		_zhen_sheng_yu = shi_chang
		_zhen_shi_chang = maxf(shi_chang, 0.01)


func zou_zhen_ping(delta: float) -> void:
	# 震屏每帧：offset = 随机方向 × 幅度 × 剩余比例；震完那一帧偏移已是 0，不留残偏移
	if _zhen_sheng_yu <= 0.0:
		return
	_zhen_sheng_yu = maxf(0.0, _zhen_sheng_yu - delta)
	zhu_chang.camera.offset = Vector2.from_angle(randf() * TAU) * randf_range(0.35, 1.0) \
			* _zhen_fu_du * (_zhen_sheng_yu / _zhen_shi_chang)


func fang_xiang_zhen_ping(fu_du: float, shi_chang: float, fang: Vector2) -> void:
	# 定向微震（2026-11-28，打击感中枢用）：暴击 / 大招出手时镜头沿受击方向「被顶一下再弹回来」。
	# 与随机震屏（zhen_ping）分开记：两个可以同时存在，互不覆盖；VfxImpact 往上找到 Main 就调这里
	_fang_zhen_fu_du = maxf(fu_du, 0.0)
	_fang_zhen_shi_chang = maxf(shi_chang, 0.01)
	_fang_zhen_sheng_yu = _fang_zhen_shi_chang
	_fang_zhen_fang = fang.normalized() if fang.length() > 0.01 else Vector2.RIGHT


func zou_fang_xiang_zhen_ping(delta: float) -> void:
	# 阻尼微震：幅度 = 起始幅度 × 剩余比例²（平方衰减 = 越到后面越软），沿受击方向来回摆 1.5 个来回。
	# 取负号：镜头往受击的反方向被顶开，画面上的鱼群看起来是「朝受击方向被撞了一下」；最后一帧偏移归 0
	if _fang_zhen_sheng_yu <= 0.0:
		return
	_fang_zhen_sheng_yu = maxf(0.0, _fang_zhen_sheng_yu - delta)
	var bi := _fang_zhen_sheng_yu / _fang_zhen_shi_chang
	zhu_chang.camera.offset -= _fang_zhen_fang * sin((1.0 - bi) * PI * 3.0) * _fang_zhen_fu_du * bi * bi


func jie_chu_limit() -> void:
	# 无限世界（2026-11-29）：探索解除全部相机 limit——四向外海随便游
	var camera: Camera2D = zhu_chang.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000


func zhong_zhi_pinghua() -> void:
	# 结局收口等时刻的瞬拍（原 main._on_jie_ju_guan_bi / _on_jie_ju_jin_wu_jin 用）
	zhu_chang.camera.reset_smoothing()
