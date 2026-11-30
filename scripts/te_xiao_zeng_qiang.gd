extends RefCounted
class_name TeXiaoZengQiang
# 位图增强层库（2026-11-30 拍板走 B：程序特效打底，位图叠上面）
# 口径：VfxManager 程序特效（z_index=5）照常播；本库在同一位置再叠一层 50 帧级
# 像素位图序列帧（z_index=6），只做「增色」，不参与判定、不回退旧特效。
# 素材缺失 / 主开关关闭 → 返回 null，调用方零负担（与 bo_ming 同约定）。
# 所有增强层节点进组 zeng_qiang_ceng（测试基线）与 te_xiao_v2（排查/清场复用）。

const SHI_YONG_ZENG_QIANG := true  # 总开关：false = 全部回退纯程序特效（不删代码）

# 增强层注册表：mu = 帧目录（f01.png…fNN.png），shu = 帧数，fps = 播放速率，
# xun_huan = 循环层（循环层必须显式传 chi_xu 指定存活秒数，到点自毁）
const KU := {
	&"zq_tai_sui_bao": {"mu": "res://assets/texiao_zeng_qiang/tai_sui_bao/", "shu": 10, "fps": 12.0, "xun_huan": false},  # 岁星绽爆主体：金橙爆焰
	&"zq_tai_sui_halo": {"mu": "res://assets/texiao_zeng_qiang/tai_sui_halo/", "shu": 4, "fps": 8.0, "xun_huan": true},   # 诱饵肉星晕：金点循环
	&"zq_liu_xing_wei": {"mu": "res://assets/texiao_zeng_qiang/liu_xing_wei/", "shu": 8, "fps": 12.0, "xun_huan": false}, # 流星跃落地环：青白冲击
	&"zq_feng_juan_er": {"mu": "res://assets/texiao_zeng_qiang/feng_juan_er/", "shu": 6, "fps": 10.0, "xun_huan": true},  # 唤风二段小风涡：青白气旋
	&"zq_qian_yan_sao": {"mu": "res://assets/texiao_zeng_qiang/qian_yan_sao/", "shu": 6, "fps": 12.0, "xun_huan": false}, # 千眼扇形扫描弧：电蓝
	&"zq_tun_xing_yun": {"mu": "res://assets/texiao_zeng_qiang/tun_xing_yun/", "shu": 4, "fps": 8.0, "xun_huan": true},   # 吞星暗场星云：紫黑
	&"zq_shi_hua_bo": {"mu": "res://assets/texiao_zeng_qiang/shi_hua_bo/", "shu": 8, "fps": 12.0, "xun_huan": false},     # 石化扇面波纹：灰白裂纹
	&"zq_qiang_suan_pao": {"mu": "res://assets/texiao_zeng_qiang/qiang_suan_pao/", "shu": 4, "fps": 8.0, "xun_huan": true}, # 强酸冒泡：酸绿气泡
}

static var _huan_chong := {}  # SpriteFrames 缓存：同一套帧全项目只 load 一次


static func bo(bian_hao: StringName, gen: Node, wei: Vector2, kuan_px: float,
		can_shu: Dictionary = {}) -> Node2D:
	# 播一层位图增强：wei = 世界坐标中心，kuan_px = 目标可见宽（像素）。
	# can_shu：jiao = 弧度朝向（顺时针）；chi_xu = 循环层存活秒数（必填于循环层）；
	# tint = modulate 染色；gen_sui = 挂到该节点身上跟着走（默认挂 gen.get_parent() 世界层）。
	if not SHI_YONG_ZENG_QIANG:
		return null
	if gen == null or not is_instance_valid(gen) or not gen.is_inside_tree():
		return null
	var pei: Dictionary = KU.get(bian_hao, {})
	if pei.is_empty():
		return null  # 未注册的键：安静放弃（调用方按 null 处理）
	var huan: SpriteFrames = _huan_chong.get(bian_hao)
	if huan == null:
		huan = SpriteFrames.new()
		huan.set_animation_loop(&"default", bool(pei.xun_huan))
		huan.set_animation_speed(&"default", float(pei.fps))
		for i in range(1, int(pei.shu) + 1):
			var tu := load("%sf%02d.png" % [String(pei.mu), i])
			if tu == null:
				return null  # 任一帧缺失：整层放弃，保持纯程序特效打底
			huan.add_frame(&"default", tu)
		_huan_chong[bian_hao] = huan
	var jie := AnimatedSprite2D.new()
	jie.sprite_frames = huan
	var zhen: Texture2D = huan.get_frame_texture(&"default", 0)
	var suo := maxf(kuan_px, 1.0) / maxf(float(zhen.get_width()), 1.0)
	jie.scale = Vector2(suo, suo)
	if can_shu.has("jiao"):
		jie.rotation = float(can_shu["jiao"])  # 顺时针弧度，与 bo_ming 的 jiao 同口径
	if can_shu.has("tint"):
		jie.modulate = can_shu["tint"]
	jie.z_index = 6  # 程序特效 z=5：增强层永远盖在上面
	jie.add_to_group(&"zeng_qiang_ceng")
	jie.add_to_group(TeXiaoKu.ZU_V2)
	jie.set_meta(&"zeng_qiang_key", bian_hao)
	var gua: Node = gen.get_parent()
	if can_shu.has("gen_sui"):
		gua = gen  # 挂到宿主身上：跟着宿主位移（诱饵肉星晕用）
	gua.add_child(jie)
	if can_shu.has("gen_sui"):
		jie.position = gua.to_local(wei)
	else:
		jie.global_position = wei
	jie.play(&"default")
	if bool(pei.xun_huan):
		# 循环层：chi_xu 秒后自毁（缺省按一帧序列的时长兜底，避免永久残留）。
		# 用 Tween 不用 create_timer + lambda：tween 绑在节点上，节点被外部清场时
		# tween 自动跟着死，不会留「lambda 捕获已释放节点」的 ERROR（门禁按输出含 ERROR 判红）。
		var chi_xu := float(can_shu.get("chi_xu", float(pei.shu) / float(pei.fps)))
		var tui := jie.create_tween()
		tui.tween_interval(maxf(chi_xu, 0.05))
		tui.tween_callback(jie.queue_free)
	else:
		# 一次性层：播完即散（animation_finished 在循环关闭时才会发）
		jie.animation_finished.connect(jie.queue_free)
	return jie


static func qing_ku_huan_chong() -> void:
	# 清帧缓存：仅测试用（换素材热重载场景）
	_huan_chong.clear()
