class_name YuMiaoZhunKu
extends RefCounted
# 瞄准（脱手选位）+ 替身虚影/镇场（批次 85 第一刀，2026-12-14 从 yu.gd 分权）：
# 瞄准几何（射程/圈半径/半角/刃宽）、进退瞄准态、松手释放、替身快闪与替身镇场（含着色器）。
# 行为在组件、瞄准状态在鱼（miao_zhun_neng/miao_zhun_wei 由指示器每帧回写、_miao_zhun_luo_dian
# 释放瞬间被技能函数读、miao_zhun_gai_bian 信号接 HUD，全部留鱼体）；组件经反向引用 `yu` 读写。
# 留鱼体：MIAO_ZHUN_ZHI_XIAN/MIAO_ZHUN_SHAN（指示器 Yu. 静态读 + 测试直读）、
# XU_YING_SHAN_XIAN/TOU_MING/DA_XIAO/ZHEN_CHANG_BEI（测试直读）、几何帮手（zui_jian_dian/
# ji_neng_ban_jing/fan_wei_xiu_zheng/_zhuan_shu_zhi/_shen_wei）与唯一释放入口 shi_fang_zhu_dong。

var yu: Node2D = null  # 反向引用玩家鱼（yu.gd 在 _init 注入；门面 _jie 幂等补注）

const MIAO_ZHUN_QI_SHI_BEI := 0.5  # 刚进瞄准时落点摆在「朝向前方 × 射程」的多少倍处
var _xu_ying_zhen_chang: Node2D = null  # 大招「替身镇场」里站定的替身（挂在玩家身上跟着走；Main 按慢放进度让它退场）

# 能力来源鱼 → 鱼种表：按 lai_yuan 中文名映射，数据文件改名不影响这里
const XU_YING_YU_LU := {
	"电鳗": "res://data/yuzhong/lv_yu.tres",
	"旗鱼": "res://data/yuzhong/qi_yu.tres",
	"剑鱼": "res://data/yuzhong/jian_yu.tres",
	"蓑鲉": "res://data/yuzhong/cheng_yu.tres",
	"大眼金枪鱼": "res://data/yuzhong/zong_yu.tres",
}

# 替身镇场的替身材质：整张贴图平涂半透明像色块贴纸，替身要有「发光人形」的轮廓——去色 + 贴图内侧一圈冷光描边
const XU_YING_ZHEN_CHANG_ZHUO_SE := "
shader_type canvas_item;
render_mode unshaded;
uniform vec4 miao_bian_se : source_color = vec4(0.55, 0.95, 1.0, 1.0);
uniform float hui_du : hint_range(0.0, 1.0) = 0.85;
uniform float miao_bian_qiang : hint_range(0.0, 1.0) = 0.85;
void fragment() {
	vec4 se = texture(TEXTURE, UV);
	float liang = dot(se.rgb, vec3(0.299, 0.587, 0.114));
	vec2 jiao = TEXTURE_PIXEL_SIZE;
	float bian = (1.0 - texture(TEXTURE, UV + vec2(-jiao.x, 0.0)).a)
			+ (1.0 - texture(TEXTURE, UV + vec2(jiao.x, 0.0)).a)
			+ (1.0 - texture(TEXTURE, UV + vec2(0.0, -jiao.y)).a)
			+ (1.0 - texture(TEXTURE, UV + vec2(0.0, jiao.y)).a);
	vec3 shen_se = mix(se.rgb, vec3(liang), hui_du) * vec3(0.78, 0.96, 1.0);
	COLOR = vec4(mix(shen_se, miao_bian_se.rgb, clamp(bian, 0.0, 1.0) * miao_bian_qiang), se.a);
}
"


func zai_miao_zhun() -> bool:
	return yu.miao_zhun_neng != null


func miao_zhun_she_cheng(neng: NengLi, dang: int) -> float:
	# 脱手落点离鱼身的最远距离（世界像素）：和各技能自己的释放函数同一口径，指示器夹取/镜头取景都读它。
	# 空间裂缝没有「体长下限」那一步（释放函数直接用表值 × 身位），单独对齐；其余走通用口径
	# 批次 3（2026-11-30）：两条直线技的射程同乘 JI_NENG_FAN_WEI_BEI（与各自释放函数同步改）
	if neng.bian_hao == &"kong_jian_lie_feng":
		# 空间裂缝没有「体长下限」那一步（释放函数直接用表值 × 身位），单独对齐；上限与 _shi_fang_kong_jian 同款
		return float(minf(yu._zhuan_shu_zhi(neng, &"ban_jing", dang) * yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei(),
				yu.ti_chang() * yu.WEI_YI_SHANG_BEI))
	if neng.bian_hao == &"deng_li_zi_qi_she":
		return float(yu.fan_wei_xiu_zheng(neng.dang_zhi(&"ban_jing", dang) * yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei(), 1.5))
	if neng.bian_hao == &"you_ling_qi_she":
		# 批次 4：幽灵齐射拖动版——落点散布圈的落点投射距离，专用键 she_cheng（射程）；位移类上限 ×3
		return float(minf(maxf(1.0, yu._zhuan_shu_zhi(neng, &"she_cheng", dang)) * yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei(),
				yu.ti_chang() * yu.WEI_YI_SHANG_BEI))
	return float(yu.ji_neng_ban_jing(neng, dang))  # 以后挂标的范围技：射程 = 技能判定半径


func miao_zhun_ban_jing(neng: NengLi, dang: int) -> float:
	# 指示器圈半径（= 技能判定参数）：直线技的圈套住整条直线，半径 = 射程一半；范围技 = 判定半径
	if yu.MIAO_ZHUN_ZHI_XIAN.has(neng.bian_hao):
		return miao_zhun_she_cheng(neng, dang) * 0.5
	if neng.bian_hao == &"you_ling_qi_she":
		# 批次 4：落点圈 = 弹着散布半径（键 luo_ban），不是单发爆圈 ban_jing；范围圈上限 ×1.5（与 _shi_fang_you_ling 同口径）
		return float(minf(maxf(0.5, yu._zhuan_shu_zhi(neng, &"luo_ban", dang)) * yu.SHU_ZHI.JI_NENG_FAN_WEI_BEI * yu._shen_wei(),
				yu.ti_chang() * yu.FAN_WEI_SHANG_BEI))
	return float(yu.ji_neng_ban_jing(neng, dang))


func miao_zhun_ban_jiao(neng: NengLi, dang: int) -> float:
	# 扇形技指示器半角（度）：千眼齐射读表键 ban_jiao；石化之瞳 = 基础 30° + 档位加宽
	if neng.bian_hao == &"qian_yan_qi_she":
		return float(maxf(10.0, yu._zhuan_shu_zhi(neng, &"ban_jiao", dang)))
	if neng.bian_hao == &"shi_hua_zhi_tong":
		return float(yu.SHU_ZHI.SHI_HUA_BAN_JIAO + maxf(0.0, yu._zhuan_shu_zhi(neng, &"ban_jiao_kuo", dang)))
	return 35.0


func miao_zhun_zhi_xian_kuan(neng: NengLi) -> float:
	# 直线技刃宽（世界像素）：指示器画刃身用。空间裂缝 = KONG_JIAN_KUAN 身位；等离子齐射 = 1 身位（2 × 半宽）
	return float((yu.SHU_ZHI.KONG_JIAN_KUAN if neng.bian_hao == &"kong_jian_lie_feng" else 1.0) * yu._shen_wei())


func _miao_zhun_fang(mo_ren: Vector2) -> Vector2:
	# 脱手释放的方向 = 鱼 → 落点；落点贴着鱼身（分不清方向）就沿用默认朝向
	if yu._miao_zhun_luo_dian.x == INF:
		return mo_ren
	var cha: Vector2 = yu._miao_zhun_luo_dian - yu.global_position
	return cha.normalized() if cha.length() > 1.0 else mo_ren


func _miao_zhun_qi_dian(fang: Vector2, chang: float) -> Vector2:
	# 直线技起点：普通释放从嘴尖起（批次 6：用户反馈水刀「隔空释放」——鱼身中心对长吻形态看着悬空）；
	# 脱手释放从落点往回半个射程起——整条直线以落点为中心
	if yu._miao_zhun_luo_dian.x == INF:
		return yu.zui_jian_dian()
	return yu._miao_zhun_luo_dian - fang * chang * 0.5


func _jin_ru_miao_zhun(neng: NengLi) -> void:
	# 进瞄准态：记下技能，落点先摆在朝向前方半个射程处；摇杆归零、鱼停住——瞄准期间摇杆只归指示器管
	yu.miao_zhun_neng = neng
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	yu.miao_zhun_wei = yu.global_position + Vector2.RIGHT.rotated(yu.dang_qian_jiao) * (miao_zhun_she_cheng(neng, dang) * MIAO_ZHUN_QI_SHI_BEI)
	yu.fang_xiang = Vector2.ZERO
	yu.dang_qian_su_du = 0.0
	yu.miao_zhun_gai_bian.emit(neng, true)


func _jie_chu_miao_zhun() -> void:
	# 取消瞄准（瞄准中再按一次技能键）：只退瞄准态——不放、不进冷却
	if yu.miao_zhun_neng == null:
		return
	var neng: NengLi = yu.miao_zhun_neng
	yu.miao_zhun_neng = null
	yu.miao_zhun_gai_bian.emit(neng, false)


func _shi_fang_miao_zhun() -> bool:
	# 松手释放（指示器在「推过再松」那一帧调）：先退瞄准态（表现层同步解冻、撤灰屏），再带着落点走唯一释放入口。
	# 落点只在这一次调用里有效：空放、被门禁挡下也一样清掉，绝不漏给下一发
	if yu.miao_zhun_neng == null:
		return false
	var neng: NengLi = yu.miao_zhun_neng
	var wei: Vector2 = yu.miao_zhun_wei
	_jie_chu_miao_zhun()
	yu._miao_zhun_luo_dian = wei
	var fang_chu: bool = yu.shi_fang_zhu_dong(neng)
	yu._miao_zhun_luo_dian = Vector2.INF
	return fang_chu


func _zhao_huan_xu_ying(neng: NengLi) -> void:
	# 技能替身虚影（缺口 20）：放主动技的瞬间，身后浮现「这招来自哪条鱼」的半透明影子
	# 纯表现层：不建碰撞、不进组、不参与任何判定；通用池没有来源鱼 → 用玩家自己的形态图当替身
	# 2026-11-28「替身镇场」改版：大招演出升级后，原来那套「涨大再淡出」全发生在镜头拉远途中，
	# 镜头落定影子已经没了，比大招还抢戏。现在分两套：
	#   · 专属技（非脱手）＝替身镇场：出手那一帧硬切登场、不放大，站到时间流速恢复时跟着灰屏同步退场；
	#   · 其他主动技＝快闪：硬切登场，镇 XU_YING_SHAN_XIAN 秒就散，不涨大。
	var tu := _xu_ying_tie_tu(neng)
	if tu == null or not yu.is_inside_tree():
		return
	if neng.shi_zhuan_shu() and not neng.ke_xuan_wei:
		_kai_xu_ying_zhen_chang(tu)
	else:
		_yan_xu_ying_kuai_shan(tu)


func _zao_xu_ying(tu: Texture2D) -> Node2D:
	# 影子节点：挂在哪由调用方定；固定名 XuYing（测试按名找，重名时 Godot 自动加后缀），下面只挂一张贴图 Ying
	var gen := Node2D.new()
	gen.name = "XuYing"
	var ying := Sprite2D.new()
	ying.name = "Ying"
	ying.texture = tu
	ying.flip_h = cos(yu.dang_qian_jiao) < 0.0  # 影子跟本体同向（贴图默认朝右）
	gen.add_child(ying)
	return gen


func _yan_xu_ying_kuai_shan(tu: Texture2D) -> void:
	if yu.get_parent() == null:
		return
	var gen := _zao_xu_ying(tu)
	var ying := gen.get_node("Ying") as Sprite2D
	ying.modulate = Color(0.6, 0.9, 1.0, 0.0)
	# 挂在玩家父节点上而不是玩家身上：不继承本体的体型缩放，沉没/死亡时影子也能自己淡完
	yu.get_parent().add_child(gen)
	# 位置在身后（当前朝向的反方向）：距离按本体大小走，大鱼影子也贴得住
	gen.global_position = yu.global_position - Vector2.RIGHT.rotated(yu.dang_qian_jiao) * 70.0 * yu.scale.x
	gen.scale = yu.scale * yu.XU_YING_DA_XIAO
	gen.z_index = yu.z_index - 1  # 压在本体后面
	var tw := gen.create_tween()
	tw.tween_property(ying, "modulate:a", yu.XU_YING_TOU_MING, 0.04)  # 硬切登场：一瞬间亮到峰值
	tw.tween_interval(yu.XU_YING_SHAN_XIAN)  # 镇住：不放大，站着
	tw.tween_property(ying, "modulate:a", 0.0, 0.08)
	tw.finished.connect(gen.queue_free)  # 演完自清：不留给下一局，也不堆节点


func _kai_xu_ying_zhen_chang(tu: Texture2D) -> void:
	# 替身镇场登场：出手那一帧出现，体型随本体 ×1.1（不再硬拉 2 倍多），之后一动不动等 Main 推进度
	san_xu_ying_zhen_chang()
	var gen := _zao_xu_ying(tu)
	var ying := gen.get_node("Ying") as Sprite2D
	var cai := ShaderMaterial.new()
	var zhuo_se := Shader.new()
	zhuo_se.code = XU_YING_ZHEN_CHANG_ZHUO_SE
	cai.shader = zhuo_se
	ying.material = cai
	# 挂在玩家身上：解冻后本体慢速游动时替身跟着走，不掉队
	yu.add_child(gen)
	gen.position = -Vector2.RIGHT.rotated(yu.dang_qian_jiao) * 70.0  # 本地坐标：身后一个身位（随本体体型等比）
	gen.scale = Vector2.ONE * yu.XU_YING_ZHEN_CHANG_BEI
	gen.z_index = yu.z_index - 1  # 压在本体后面
	gen.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_xu_ying_zhen_chang = gen
	var tw := gen.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # 出手就全场定格：补间暂停中照跑，替身才能在定格那一帧登场
	tw.tween_property(gen, "modulate:a", yu.XU_YING_TOU_MING, 0.06)


func xu_ying_an_jin_du_tui(jin_du: float) -> void:
	# 大招慢放进度推给替身（Main 每帧调）：和时停灰用同一个进度退场；进度走满就散
	if not is_instance_valid(_xu_ying_zhen_chang):
		return
	if jin_du >= 1.0:
		san_xu_ying_zhen_chang()
		return
	_xu_ying_zhen_chang.modulate = Color(1.0, 1.0, 1.0, yu.XU_YING_TOU_MING * (1.0 - jin_du))


func san_xu_ying_zhen_chang() -> void:
	# 当场散掉（慢放被打断 / 又放大招时由 Main 调）：不把替身漏给后面的画面
	if is_instance_valid(_xu_ying_zhen_chang):
		_xu_ying_zhen_chang.queue_free()
	_xu_ying_zhen_chang = null


func _xu_ying_tie_tu(neng: NengLi) -> Texture2D:
	# 虚影贴图：进化专属技优先用「进化后形态贴图」（交接文档：虚影 = 进化形态）；
	# 鱼种能力用来源鱼的静态侧视图；通用池回退玩家当前形态（每个主动都有演出）
	if neng.shi_zhuan_shu():
		var jin_hua := JinHuaKu.zhao(neng.suoshu_xing_tai)
		if jin_hua != null and jin_hua.tie_tu != null:
			return jin_hua.tie_tu
	var lu_jing: String = XU_YING_YU_LU.get(neng.lai_yuan, "")
	if lu_jing != "":
		var yz: YuZhong = load(lu_jing)
		if yz != null and yz.tie_tu != null:
			return yz.tie_tu
	var xing_tai := ZhangBen.dang_qian_xing_tai
	if xing_tai != null:
		if xing_tai.tie_tu != null:
			return xing_tai.tie_tu
		if xing_tai.dong_hua != null:
			return xing_tai.dong_hua.get_frame_texture(&"you", 0)
	# 兜底：形态已被复位（账本 chong_zhi 会清 dang_qian_xing_tai）时，直接读本体正在用的动画帧
	var ben_ti := yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if ben_ti != null and ben_ti.sprite_frames != null:
		return ben_ti.sprite_frames.get_frame_texture(&"you", 0)
	return null
