class_name HaiYangBuJing
extends RefCounted
# 海洋布景（批次 80，2026-12-14 从 main.gd 分权）：无限世界的三层视觉——
# 深海底色（z=-20）、无缝海图平铺（场景自带 z=-10）、远海渐暗层（z=3）、外海装饰层（z=-15）。
# 只在开局搭建一次；搭建完的层引用留在组件里供后续排查，不参与每帧逻辑。

var zhu_chang: Node2D = null  # 反向引用主场景（main.gd 在 _init 注入）

const WU_XIAN_DI_SE := Color(0.016, 0.039, 0.078)  # 外海深海底色（取海图边缘深蓝水的近似值）
const WU_XIAN_AN_SE := Color(0.0, 0.008, 0.02)  # 远海渐暗色（压向蓝黑，鱼影仍可辨认）
const WU_XIAN_AN_ZUI_DA := 0.5  # 最远处压暗上限：留可读性（技能特效 z>3 在暗层之上，越黑越亮）
const WU_XIAN_AN_NEI_BAN_JING := 2600.0  # 祖海亮圈半径（覆盖九宫大部分，边缘开始入戏）
const WU_XIAN_AN_WAI_BAN_JING := 6400.0  # 全暗半径：约祖海外 2~3 块彻底入夜
const WU_XIAN_DI_PAN_BAN_JING := 100000.0  # 底色/暗层铺展半径：远超实际可游范围，杜绝露底
const WAI_HAI_ZHUANG_SHI_SHU := 200  # 批次 3：外海装饰元素数量（岩石/沙斑/海草）
const WAI_HAI_ZHUANG_SHI_BAN_JING := 12000.0  # 批次 3：外海装饰铺展半径（像素）

var _shen_hai_di_pan: Node2D = null  # 无限深海底色层（z=-20，海图之下）
var _yuan_hai_an_ceng: Node2D = null  # 远海渐暗层（z=3，鱼之上、技能特效之下）


func da_jian_wu_xian_hai_yang() -> void:
	# 无限世界视觉（2026-11-29）：三层叠出海的纵深——
	# 1) 深海底色（z=-20）：铺满 ±10 万 px 的纯色，海图（z=-10）浮在它上面；
	# 2) 远海渐暗（z=3）：以祖海中心为圆心，2600px 内全亮 → 6400px 压到最暗，
	#    之外恒暗——越游越黑，鱼在 z=0 被压暗而技能特效（z>3）在暗中发光。
	# 批次 17（2026-12-02）：背景改单张无缝海图无限平铺——祖海 3×3 整图与四层视差包整个退役：
	# 不透明海图(-10)本来就把视差层(-19~-16)全盖住，纯烧 overdraw；改用 region_rect + 纹理
	# repeat 把 2048 无缝海图铺满 ±10 万 px（与底色盘同界），一张图既有祖海又有外海。
	# 远海仍受暗层压暗（z=3 在海图之上），「越游越黑」氛围不破。
	var hai_di := zhu_chang.get_node(^"Haodi") as Sprite2D
	hai_di.texture = load("res://assets/sucai/shenhai_beijing/haidi_wuxian_2048x2048.png")
	hai_di.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	hai_di.region_enabled = true
	hai_di.region_rect = Rect2(0, 0, WU_XIAN_DI_PAN_BAN_JING * 2.0, WU_XIAN_DI_PAN_BAN_JING * 2.0)
	hai_di.centered = false
	hai_di.position = HaiTu.DI_TU_CHI_CUN * 0.5 - Vector2.ONE * WU_XIAN_DI_PAN_BAN_JING
	var bai_tu := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	bai_tu.set_pixel(0, 0, Color.WHITE)
	var di_pan := Sprite2D.new()
	di_pan.name = "ShenHaiDiPan"
	di_pan.texture = ImageTexture.create_from_image(bai_tu)
	di_pan.modulate = WU_XIAN_DI_SE
	di_pan.centered = false
	di_pan.position = HaiTu.DI_TU_CHI_CUN * 0.5 - Vector2.ONE * WU_XIAN_DI_PAN_BAN_JING
	di_pan.scale = Vector2.ONE * (WU_XIAN_DI_PAN_BAN_JING * 2.0)
	di_pan.z_index = -20
	zhu_chang.add_child(di_pan)
	_shen_hai_di_pan = di_pan
	# 渐暗层：着色器按「点到祖海中心的距离」算透明度，一层搞定内亮外暗
	var an_ceng := Sprite2D.new()
	an_ceng.name = "YuanHaiAnCeng"
	an_ceng.texture = ImageTexture.create_from_image(bai_tu)
	an_ceng.centered = false
	an_ceng.position = HaiTu.DI_TU_CHI_CUN * 0.5 - Vector2.ONE * WU_XIAN_DI_PAN_BAN_JING
	an_ceng.scale = Vector2.ONE * (WU_XIAN_DI_PAN_BAN_JING * 2.0)
	an_ceng.z_index = 3
	var cai_zhi := ShaderMaterial.new()
	cai_zhi.shader = load("res://shaders/yuan_hai_an_ceng.gdshader")
	cai_zhi.set_shader_parameter("zhong_xin", HaiTu.DI_TU_CHI_CUN * 0.5)
	cai_zhi.set_shader_parameter("bian_jing", WU_XIAN_DI_PAN_BAN_JING * 2.0)
	cai_zhi.set_shader_parameter("nei_ban_jing", WU_XIAN_AN_NEI_BAN_JING)
	cai_zhi.set_shader_parameter("wai_ban_jing", WU_XIAN_AN_WAI_BAN_JING)
	cai_zhi.set_shader_parameter("an_se", Vector3(WU_XIAN_AN_SE.r, WU_XIAN_AN_SE.g, WU_XIAN_AN_SE.b))
	cai_zhi.set_shader_parameter("zui_da", WU_XIAN_AN_ZUI_DA)
	an_ceng.material = cai_zhi
	zhu_chang.add_child(an_ceng)
	_yuan_hai_an_ceng = an_ceng
	# 批次 3（2026-11-30）：外海装饰层（z=-15）——九宫外撒确定性排布的岩石/沙斑/海草，
	# 用户反馈「外面的无限世界是没有背景的」：纯色底盘太空，加点读得出轮廓的海底静物
	var wai_hai := VfxWaiHai.new()
	wai_hai.name = "WaiHaiZhuangShi"
	wai_hai.jiu_gong = Rect2(Vector2.ZERO, HaiTu.DI_TU_CHI_CUN)
	wai_hai.zui_da_ban_jing = WAI_HAI_ZHUANG_SHI_BAN_JING
	zhu_chang.add_child(wai_hai)
