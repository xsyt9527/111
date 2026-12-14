class_name XiangJiGuan
extends RefCounted
# 相机管家（批次 80，2026-12-14 从 main.gd 分权）：镜头跟随、体型口径取景、
# 人类战战区 limit、震屏/定向微震，全部镜头行为归这里。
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


func _zai_ren_lei_zhan() -> bool:
	# 船已生成且未沉：人类战相机特例；结算前 1.2 秒船已沉，会回到普通取景
	# （直接对成员 is_instance_valid：船 queue_free 后引用残留，类型化赋值会报 freed 错）
	return is_instance_valid(zhu_chang.ji_qi_chuan) and not zhu_chang.ji_qi_chuan.si_le


func geng_xin(delta: float, yan_chu: YanChuGuan) -> void:
	# 每帧镜头行为（main._process 编排进来）：按人类战/探索分支取景，最后叠震屏
	var camera: Camera2D = zhu_chang.camera
	var yu: Yu = zhu_chang.yu
	if _zai_ren_lei_zhan():
		# 决战取景：先恢复战区 limit，再彻底清零 offset。
		# 旧版固定 offset=(0,-260) 会让 Camera2D 绕过 limit 上移画面，向上游就看到背景外灰区；
		# 现在中心由纯函数按地图可见矩形夹取，offset 必须保持 0。
		suo_zhan_qu()
		camera.offset = Vector2.ZERO
		# 批次 22：船战取景平滑化（用户反馈「打着打着，游到某些地方视角会切一下」）。
		# 根因：旧版关 smoothing + 每帧直拍中心/zoom——玩家跨祖海边界时 _zhan_qu() 从
		# 全图 QUAN_TU_LIMIT 切到以玩家为中心的虚拟区，clamp 出的中心一帧最多跳半图宽，
		# 直拍让这个跳变原样上屏。改法：与探索分支同口径——保持平滑开启只写目标位置，
		# zoom 走同系数 lerp 收敛；目标点瞬跳被平滑拉成连续运镜，船战全程无突变，
		# 也不在战斗中 reset_smoothing（_on_jie_duan_gai_bian 的瞬拍已一并移除）。
		camera.position_smoothing_enabled = true
		_ying_yong_ren_lei_qu_zhuang()
	else:
		camera.global_position = yu.global_position
		camera.offset = Vector2.ZERO
		# 普通探索（含船沉后的收尾）解除全部 limit：把人类战借用的战区取景归还给无限世界
		jie_chu_limit()
		camera.position_smoothing_enabled = true
		# 跟随速度随移速自适应（2026-12-06，用户反馈「走着走着人物不在画面中心」）：
		# 场景里固定 position_smoothing_speed=8，快游时相机拖尾，人物甩向移动方向前方；
		# 滞后距离 ≈ 速度 ÷ 平滑速度，按当前速度把平滑速度抬到 v÷40，保证滞后 ≤40px。
		# 静止时回到 8 的原手感；船战分支不走这里（保留连续运镜的刻意平滑）。
		camera.position_smoothing_speed = clampf(yu.dang_qian_su_du / 40.0, 8.0, 30.0)
		# 镜头拉远：体型越大看得越远（批次 68：1 档 1.0× → 顶格 2.5×，3.0 封顶，单鱼 ≤ 屏高 1/4）
		# Camera2D.zoom 是放大倍数，>1 看得更少；范围 ×N 等价于 zoom ÷N
		# 专属技演出镜头（拉远/停留/滑回）在跑、或大招慢放恢复中时不抢 zoom：否则解冻当帧就被拍回基准，停留和滑回全白做（批次 F 修）
		if not yan_chu._man_fang_zhong and not yan_chu.jing_tou_yan_chu_zhong():
			# 批次 10：lerp 平滑收敛到基准——船战取景（zoom 0.85）退出、升级拉远都不再瞬跳
			#（用户反馈「打完机械船视角被拉小」：0.85 直接拍回 1.0，视野瞬间缩一截）
			camera.zoom = camera.zoom.lerp(Vector2.ONE / shi_jiao_bei(), 0.08)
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


func suo_zhan_qu() -> void:
	# 人类战战区 limit：玩家在祖海内用全图；在外海时以玩家为中心虚拟一块同尺寸战区
	var qu := zhan_qu()
	var camera: Camera2D = zhu_chang.camera
	camera.limit_left = int(qu.position.x)
	camera.limit_top = int(qu.position.y)
	camera.limit_right = int(qu.end.x)
	camera.limit_bottom = int(qu.end.y)


func zhan_qu() -> Rect2:
	# 战区矩形（纯读）：外海开战时战区跟着玩家走，演出/取景同源，不会露灰区
	var yu: Yu = zhu_chang.yu
	if yu == null or not zhu_chang.is_inside_tree():
		return HaiTu.QUAN_TU_LIMIT
	var wei := yu.global_position
	if wei.x >= 0.0 and wei.x <= HaiTu.DI_TU_CHI_CUN.x and wei.y >= 0.0 and wei.y <= HaiTu.DI_TU_CHI_CUN.y:
		return HaiTu.QUAN_TU_LIMIT
	return Rect2(wei - HaiTu.DI_TU_CHI_CUN * 0.5, HaiTu.DI_TU_CHI_CUN)


func _ying_yong_ren_lei_qu_zhuang() -> void:
	# 运行时胶水：读玩家/船/视口，调用纯函数并落到 Camera2D；船未生成时先以玩家为中心。
	# 批次 22：平滑落地——位置交给 Camera2D 内部平滑追目标，zoom 用与探索分支同系数
	# 的 lerp 收敛；战斗全程连续运镜，目标点被 limit/战区切换跳变时也不再瞬切。
	# 批次 77：zoom 只由玩家体型决定（_shi_jiao_bei）——咬船/船游走都不再泵动镜头；
	# 震屏仍由 VfxImpact.da_ji 走偏移抖动，与缩放互不相干。
	var yu: Yu = zhu_chang.yu
	var chuan = zhu_chang.ji_qi_chuan  # 无类型接：freed 守卫口径与原实现一致
	var wan_jia_wei := yu.global_position
	var chuan_wei := wan_jia_wei
	if is_instance_valid(chuan):
		chuan_wei = chuan.global_position
	var shi_kou := zhu_chang.get_viewport_rect().size
	if shi_kou.x <= 0.0 or shi_kou.y <= 0.0:
		shi_kou = Vector2(1280.0, 720.0)  # 无头/尚未布局时的兜底视口
	var qu_zhuang := HaiTu.ren_lei_qu_zhuang(wan_jia_wei, chuan_wei, shi_jiao_bei(),
			shi_kou, zhan_qu())
	var zhong_xin: Vector2 = qu_zhuang["zhong_xin"]
	var zoom: float = qu_zhuang["zoom"]
	zhu_chang.camera.global_position = zhong_xin
	zhu_chang.camera.zoom = zhu_chang.camera.zoom.lerp(Vector2.ONE * zoom, 0.08)  # 与探索分支 0.08 同口径（批次 22）


func zhong_zhi_pinghua() -> void:
	# 结局收口等时刻的瞬拍（原 main._on_jie_ju_guan_bi / _on_jie_ju_jin_wu_jin 用）
	zhu_chang.camera.reset_smoothing()
