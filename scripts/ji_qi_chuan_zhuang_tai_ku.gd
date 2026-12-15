class_name JiQiChuanZhuangTaiKu
extends RefCounted
# 船体状态库（批次 82，2026-12-14 从 ji_qi_chuan.gd 分权）：技能/被动的机械船兼容管线——
# 三种技能伤害入口、电麻/毒晕/定身/六状态/酸蚀的施加与独立时钟、失控抗性、状态图标、
# 高亮/等级牌标记，以及 YuNpc 鸭子兼容桩（掉肉/击退/吞噬）。
# 行为在组件、状态在船：控制条/失控/抗性等运行时状态仍是船的成员（AI 出招与 _draw 每帧读），
# 组件经反向引用 `chuan` 读写——与批次 80/81 同一套「状态板 + 管家」模式。

var chuan: Node2D = null  # 反向引用机械船（ji_qi_chuan.gd 在 _init 注入；门面 _jie 幂等补注）


func shou_dao_ji_neng(liang: float, lai_yuan = null) -> void:
	# 主动/被动技能的统一等级伤害入口：liang=「掉几级体型」，1 级 ≈ JI_NENG_MEI_JI_HP HP
	if chuan.si_le or liang <= 0.0:
		return
	_kou_xue_ji_neng(liang * chuan.JI_NENG_MEI_JI_HP, lai_yuan)


func shou_dao_ji_neng_bai_fen(bai_fen: float, lai_yuan = null) -> void:
	# 百分比直伤入口：按当前最大血量换算；船是首领，固定减半，绝不使用 tixing*百分比
	if chuan.si_le or bai_fen <= 0.0:
		return
	_kou_xue_ji_neng(maxf(chuan.zui_da_xue, 1.0) * bai_fen / 100.0 * 0.5, lai_yuan)


func shou_dao_ji_neng_hp(shang_hai: float, lai_yuan = null) -> void:
	# 已换算成船体 HP 的入口：咬击联动（撕裂齿/腐肉诱饵）按实际 HP 再折算少量伤害
	if chuan.si_le or shang_hai <= 0.0:
		return
	_kou_xue_ji_neng(shang_hai, lai_yuan)


func _kou_xue_ji_neng(shang_hai: float, _lai_yuan) -> void:
	# 技能伤害不触发「1.5 秒 3 次」连击保护：否则多个 DoT 会逼船一直出控制招
	if chuan.si_le or shang_hai <= 0.0:
		return
	chuan.xue = maxf(0.0, chuan.xue - shang_hai)
	chuan._shan_guang()
	if chuan.xue <= 0.0:
		chuan._chen_mo()


func shou_zhi_jie_shang(liang: float, lai_yuan = null) -> void:
	# 兼容 YuNpc 的「无视防御直伤」：调用方给的是「级」，这里换 HP；不经过护甲/反甲/记仇
	if chuan.si_le or liang <= 0.0:
		return
	_kou_xue_ji_neng(liang * chuan.JI_NENG_MEI_JI_HP, lai_yuan)


func jia_dian_ma(liang: float, _wan_jia_shi_jia := false) -> void:
	# 兼容 YuNpc：电麻条 0~100；满条进入短失控（不是永久麻痹）
	# 第二参与 YuNpc.jia_dian_ma 签名对齐（批次42 玩家施加控制走双参 call）；机械船不吃「冰渊之握」时长加成，忽略
	if chuan.si_le or not chuan.is_inside_tree() or liang <= 0.0 or chuan._yun_xuan_sheng_yu > 0.0:
		return
	chuan.dian_ma = minf(100.0, chuan.dian_ma + liang)
	if chuan.dian_ma >= 100.0:
		# 满条被控制：头顶电麻状态图标（替代旧光环爆闪）；不显形也不影响判定
		_bo_kong_zhi_tu_biao(&"dian_ma")
		_chu_fa_yun_xuan()


func jia_du_yun(liang: float, _wan_jia_shi_jia := false) -> void:
	# 兼容 YuNpc：毒晕条 0~100；满条进入短失控
	# 第二参与 YuNpc.jia_du_yun 签名对齐（批次73 矩阵盘点：批次42 玩家施加控制走双参 call
	# ——毒系技能/被动打机械船时旧 1 参签名脚本报错中断链路）；机械船不吃时长加成，忽略
	if chuan.si_le or not chuan.is_inside_tree() or liang <= 0.0 or chuan._yun_xuan_sheng_yu > 0.0:
		return
	chuan.du_yun = minf(100.0, chuan.du_yun + liang)
	if chuan.du_yun >= 100.0:
		# 满条被控制：头顶毒晕状态图标
		_bo_kong_zhi_tu_biao(&"du_yun")
		_chu_fa_yun_xuan()


func _chu_fa_yun_xuan() -> void:
	# 电麻/毒晕统一失控：清零两条、单次限时、并写入内部抗性
	var shi := _suan_kong_zhi_shi_chang(chuan.YUN_XUAN_SHI_CHANG)
	chuan._yun_xuan_sheng_yu = maxf(chuan._yun_xuan_sheng_yu, shi)
	chuan.dian_ma = 0.0
	chuan.du_yun = 0.0
	chuan._kong_zhi_kang_xing_sheng_yu = chuan.KONG_ZHI_KANG_XING_SHI_CHANG


func _suan_kong_zhi_shi_chang(shi_chang: float) -> float:
	# 硬控单次上限 + 抗性窗口折扣：防止电麻流/定身流无限锁船
	var shi := minf(shi_chang, chuan.KONG_ZHI_DAN_CI_SHANG_XIAN)
	if chuan._kong_zhi_kang_xing_sheng_yu > 0.0:
		shi *= chuan.KONG_ZHI_KANG_XING_XI_SHU
	return maxf(0.0, shi)


func _bo_kong_zhi_tu_biao(ming: StringName) -> void:
	# 被控制（电麻/毒晕）状态图标：船头顶一枚，寿命=失控时长；替代旧的光环爆闪
	var zi := ZhuangTaiTuBiao.new()
	zi.texture = load("res://assets/sucai/zhuang_tai/%s.png" % String(ming))
	zi.mu_biao = chuan
	zi.gao_pian = chuan.chuan_ti_ban_jing() * 0.62 + 40.0
	zi.sheng_yu = chuan.YUN_XUAN_SHI_CHANG
	chuan.get_parent().add_child(zi)


func ding_zhu(shi_chang: float) -> void:
	# 兼容 YuNpc 的定身：只拉长出招反应，不阻止玩家拉开距离；同样受单次上限/抗性约束
	if chuan.si_le or not chuan.is_inside_tree() or shi_chang <= 0.0:
		return
	var shi := _suan_kong_zhi_shi_chang(shi_chang)
	if shi <= 0.0:
		return
	chuan._ding_zhu_sheng_yu = maxf(chuan._ding_zhu_sheng_yu, shi)
	chuan._kong_zhi_kang_xing_sheng_yu = chuan.KONG_ZHI_KANG_XING_SHI_CHANG


func jia_zhuang_tai(ming: StringName, shi_chang: float, mu_dian := Vector2.ZERO) -> bool:
	# 兼容 YuNpc 的六状态白名单；船不免疫状态，但每个状态都限时，并共享硬控抗性
	if chuan.si_le or not chuan.is_inside_tree() or shi_chang <= 0.0 or not chuan.ZHUANG_TAI_MING.has(ming):
		return false
	var shi := _suan_kong_zhi_shi_chang(shi_chang)
	if shi <= 0.0:
		return false
	chuan._zhuang_tai_sheng_yu[ming] = maxf(float(chuan._zhuang_tai_sheng_yu.get(ming, 0.0)), shi)
	# v2 状态光环：和 YuNpc 同一套六色头顶标记（石化/魅惑/恐惧/疯狂等）；船无 ti_chang 按默认尺度
	TeXiaoKu.gua_zhuang_tai(ming, chuan, 1.2, {"chi_xu": shi})
	if ming == &"mei_huo":
		chuan._mei_huo_dian = mu_dian  # 鬼火引路要记录魅惑点（与 YuNpc 契约一致）
	chuan._kong_zhi_kang_xing_sheng_yu = chuan.KONG_ZHI_KANG_XING_SHI_CHANG
	return true


func you_zhuang_tai(ming: StringName) -> bool:
	return float(chuan._zhuang_tai_sheng_yu.get(ming, 0.0)) > 0.0


func zhuang_tai_sheng_yu(ming: StringName) -> float:
	if ming == &"ding_zhu":
		return chuan._ding_zhu_sheng_yu
	return float(chuan._zhuang_tai_sheng_yu.get(ming, 0.0))


func zai_kong_zhi() -> bool:
	# 硬控口径：失控/定身/石化/疯狂/恐惧/麻痹视觉；魅惑/致盲只停攻击，不拦跟随
	return chuan._yun_xuan_sheng_yu > 0.0 or chuan._ding_zhu_sheng_yu > 0.0 \
		or you_zhuang_tai(&"shi_hua") or you_zhuang_tai(&"feng_kuang") \
		or you_zhuang_tai(&"kong_ju") or you_zhuang_tai(&"shu_fu")


func jia_qiang_suan(shi_chang: float, mei_miao: float, bei_yao := true) -> bool:
	# 兼容 YuNpc：酸蚀不掉「级」，按每秒折算船体 HP；总时长仍受调用方控制
	if chuan.si_le or not chuan.is_inside_tree() or shi_chang <= 0.0 or mei_miao <= 0.0:
		return false
	chuan._qiang_suan_sheng_yu = maxf(chuan._qiang_suan_sheng_yu, shi_chang)
	chuan._qiang_suan_mei_miao = maxf(chuan._qiang_suan_mei_miao, mei_miao)
	chuan._qiang_suan_bei_yao = bool(chuan._qiang_suan_bei_yao) or bei_yao
	return true


func diao_rou(shu: int, mei_kuai_ti_xing := 0.3, _fu_rou_sheng_yu := 0.0, _xi_yin_ban_jing := 0.0) -> void:
	# 兼容 YuNpc 掉肉：船不掉肉块，把「块数 × 每块等级」折算成少量 HP，保证被动有实际输出
	if chuan.si_le or shu <= 0 or mei_kuai_ti_xing <= 0.0:
		return
	shou_dao_ji_neng(float(shu) * mei_kuai_ti_xing, null)


func tui_kai(fang: Vector2, ju_li: float) -> void:
	# 兼容 YuNpc 击退：机械船太大，只吃「极轻位移」（每次最多 3px，约等于漩涡 10px/秒），
	# 不会被单次技能推飞/推出战场；方向由调用方给，零向量忽略。
	if chuan.si_le or ju_li <= 0.0 or fang.length_squared() < 0.0001:
		return
	chuan.position += fang.normalized() * minf(ju_li * 0.1, 3.0)


func bei_chi(_ji_yu_jiang_li := true, _chi_zhe = null) -> void:
	# 兼容 YuNpc 吞噬：船体不可整吞；留空实现让模块鸭子调用不报错
	pass


func shi_fang_gao_liang(shi_chang: float) -> void:
	# 兼容 YuNpc 标记：本体画一圈黄环，告诉玩家技能已选中船
	if chuan.si_le or shi_chang <= 0.0:
		return
	chuan._gao_liang_sheng_yu = maxf(chuan._gao_liang_sheng_yu, shi_chang)
	chuan.queue_redraw()


func xian_shi_deng_ji(shi_chang: float) -> void:
	# 兼容 YuNpc：头顶显示 Lv.99，配合弱点洞察/声呐的「选最大体型」反馈
	if chuan.si_le or shi_chang <= 0.0:
		return
	chuan._deng_ji_sheng_yu = maxf(chuan._deng_ji_sheng_yu, shi_chang)
	if chuan._deng_ji_biao == null or not is_instance_valid(chuan._deng_ji_biao):
		chuan._deng_ji_biao = Label.new()
		chuan._deng_ji_biao.position = Vector2(-26.0, -180.0)
		chuan._deng_ji_biao.z_index = 5
		chuan.add_child(chuan._deng_ji_biao)
	chuan._deng_ji_biao.text = "Lv.%d" % int(round(chuan.tixing))
	chuan._deng_ji_biao.visible = true


func _geng_xin_zhuang_tai(delta: float) -> void:
	# 所有技能状态与 DoT 的独立时钟：抗性先减，再减各控制/标记
	chuan._kong_zhi_kang_xing_sheng_yu = maxf(0.0, chuan._kong_zhi_kang_xing_sheng_yu - delta)
	chuan._yun_xuan_sheng_yu = maxf(0.0, chuan._yun_xuan_sheng_yu - delta)
	chuan._ding_zhu_sheng_yu = maxf(0.0, chuan._ding_zhu_sheng_yu - delta)
	var guo_qi: Array = []
	for ming in chuan._zhuang_tai_sheng_yu.keys():
		var sheng := float(chuan._zhuang_tai_sheng_yu[ming]) - delta
		if sheng <= 0.0:
			guo_qi.append(ming)
		else:
			chuan._zhuang_tai_sheng_yu[ming] = sheng
	for ming in guo_qi:
		chuan._zhuang_tai_sheng_yu.erase(ming)
		TeXiaoKu.xia_zhuang_tai(ming, chuan)  # 状态到期：同名光环同步释放
	# 电麻/毒晕条缓慢回落：不让一次没打满的积累永久挂账
	if chuan._yun_xuan_sheng_yu <= 0.0:
		chuan.dian_ma = maxf(0.0, chuan.dian_ma - 15.0 * delta)
		chuan.du_yun = maxf(0.0, chuan.du_yun - 15.0 * delta)
	if chuan._qiang_suan_sheng_yu > 0.0 and not chuan.si_le:
		chuan._qiang_suan_sheng_yu = maxf(0.0, chuan._qiang_suan_sheng_yu - delta)
		chuan._qiang_suan_ji_shi += delta
		while chuan._qiang_suan_ji_shi >= 1.0 and not chuan.si_le:
			chuan._qiang_suan_ji_shi -= 1.0
			# 批次 88：酸蚀对船按船血池口径放大——mei_miao 数值按「鱼的体型池」调的
			# （0.25 级/秒 = 鱼 5% 血池/秒），直换 8HP 只有 2HP/秒（对 1500 血船 0.13%/秒，
			# 用户实测「持续伤害打到了没有掉血」）。口径：×10 再按血池/600 归一，各船档
			# 体感一致（0.25 级 ≈ 3.3% 血池/秒，贴近鱼的 5%/秒）。
			_kou_xue_ji_neng(chuan._qiang_suan_mei_miao * chuan.JI_NENG_MEI_JI_HP * 10.0
					* (chuan.zui_da_xue / 600.0), null)
		if chuan._qiang_suan_sheng_yu <= 0.0:
			chuan._qiang_suan_mei_miao = 0.0
			chuan._qiang_suan_ji_shi = 0.0
			chuan._qiang_suan_bei_yao = false
	if chuan._gao_liang_sheng_yu > 0.0:
		chuan._gao_liang_sheng_yu = maxf(0.0, chuan._gao_liang_sheng_yu - delta)
		chuan.queue_redraw()
	if chuan._deng_ji_sheng_yu > 0.0:
		chuan._deng_ji_sheng_yu = maxf(0.0, chuan._deng_ji_sheng_yu - delta)
		if chuan._deng_ji_sheng_yu <= 0.0 and chuan._deng_ji_biao != null and is_instance_valid(chuan._deng_ji_biao):
			chuan._deng_ji_biao.visible = false
