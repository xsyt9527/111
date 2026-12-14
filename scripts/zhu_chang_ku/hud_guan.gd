class_name HudGuan
extends RefCounted
# HUD 管家（批次 80，2026-12-14 从 main.gd 分权）：每帧读数刷新、电麻/毒晕状态卡、
# 终局 HUD（遭遇进度 + Boss 血条）、大事件横幅、演出期间的 HUD 藏显、头顶体型血条。
# RefCounted 组件：main 声明成员即实例化，_init 注入 zhu_chang。
# 节点引用一律读 zhu_chang.<同名 var>（ti_xing_label/xiao_hua_label/…），不在组件里另存一份——
# 测试夹具给 main 实例直接赋值的字段（set_script 装配口径）在组件里同样生效。

var zhu_chang: Node2D = null  # 反向引用主场景（main.gd 在 _init 注入）
var tou_ding_xue_tiao: Node2D = null  # 玩家头顶体型血条（演出时一起藏；组件持有，main 门面透传）
var _xiao_xi_bu_jian: Tween = null  # 横幅补间（批次20）：连续弹时先杀旧补间，防旧淡出段抢走新横幅
var _yi_ti_shi_boos := false  # 第 6 分钟的巨影位置提示只弹一次（终局 HUD 逻辑用）

const HUD_CENG_MING := [
	"JingYanTiao", "TiXingUI", "XiaoHuaUI", "KongZhiUI",
	"ShiJianUI", "BossUI", "XiaoXiUI", "UI", "NengLiUI",
]  # 演出期间要藏的 HUD 层：名字固定，漏一个就会在超级视角里露出读数
const BOOS_TI_SHI_SHI_JIAN := 360.0  # 第 6 分钟起提示巨影位置：给玩家留 2 分钟去挑战（首领四处游荡，位置现查）

# 批次60：状态卡底部居中挂点参数——避让左下摇杆（底板圆心 180,屏底-180 半径 120）与右下技能钮带，
# 只占画面正下方中央地带；边距 10px 落在用户要求的 8~12px 区间
const ZHUANG_TAI_KA_BIAN_JU := 10.0  # 贴屏底边距
const ZHUANG_TAI_KA_JIAN_JU := 16.0  # 横/竖排卡片间距
const ZHUANG_TAI_HENG_PAI_XIAN := 2  # 横排张数上限：超过转竖排（当前电麻/毒晕 2 张恒横排）


func gua_tou_ding_xue_tiao() -> void:
	# 玩家头顶体型血条：top_level 脱离鱼的体型缩放，屏幕恒定大小；随体型（血量）掉红条
	var yu: Yu = zhu_chang.yu
	var tiao = Node2D.new()
	tiao.set_script(load("res://scripts/tou_ding_xue_tiao.gd"))
	tiao.mu_biao = yu
	tiao.top_level = true
	tiao.z_index = 100
	zhu_chang.add_child(tiao)
	tou_ding_xue_tiao = tiao


func geng_xin() -> void:
	# 每帧读数（main._process 编排进来）：体型读数 + 消化槽 + 电麻/毒晕状态卡
	var ti_xing_label: Label = zhu_chang.ti_xing_label
	var yu: Yu = zhu_chang.yu
	if ti_xing_label == null:
		return  # 裸测试实例没有 HUD 节点：安静跳过（正常局 _ready 已注入，不会走到这）
	# 等级由经验条的 DengJiLabel 显示；这里只报当前体型（血量）/上限，受伤回血一眼可见
	ti_xing_label.text = "体型 %.1f/%.1f" % [ZhangBen.dang_qian_ti_xing, ZhangBen.ti_xing_shang_xian()]
	# 消化槽：第一口的进度；肚子里没东西就不显示百分比
	var xiao_hua_tiao: ProgressBar = zhu_chang.xiao_hua_tiao
	var xiao_hua_label: Label = zhu_chang.xiao_hua_label
	if yu.xiao_hua_jin_du > 0.0:
		xiao_hua_tiao.value = yu.xiao_hua_jin_du * 100.0
		xiao_hua_label.text = "消化 %d%%" % int(yu.xiao_hua_jin_du * 100.0)
	else:
		xiao_hua_tiao.value = 0.0
		xiao_hua_label.text = "消化 —"
	# 电麻/毒晕：状态图标显示（条在涨 → 渐亮；被控制 → 高亮脉动），不再用进度条/读数
	geng_xin_kong_zhi_tu_biao()


func geng_xin_kong_zhi_tu_biao() -> void:
	# 电麻/毒晕：不再用进度条——条在涨时图标渐亮；被控制（失控）时高亮脉动
	var kong_zhi_dian: TextureRect = zhu_chang.kong_zhi_dian
	var kong_zhi_du: TextureRect = zhu_chang.kong_zhi_du
	if kong_zhi_dian == null:
		return
	var man := maxf(ZhangBen.KONG_ZHI_SHANG_XIAN, 1.0)
	var dian := clampf(ZhangBen.dian_ma / man, 0.0, 1.0)
	var du := clampf(ZhangBen.du_yun / man, 0.0, 1.0)
	var shou_kong := ZhangBen.zai_kong_zhi()
	var mai := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.02)  # 被控制脉动亮度
	geng_xin_zhuang_tai_ka(kong_zhi_dian, dian,
			shou_kong and ZhangBen.kong_zhi_lei_xing == &"dian_ma", mai)
	geng_xin_zhuang_tai_ka(kong_zhi_du, du,
			shou_kong and ZhangBen.kong_zhi_lei_xing == &"du_yun", mai)
	bu_ju_zhuang_tai_ka()  # 批次60：可见张数/视口变化时把状态卡铺到画面底部中央（横竖排自适应）


func bu_ju_zhuang_tai_ka() -> void:
	# 批次60：电麻/毒晕状态卡从屏左上（消化条旁）改挂「游戏画面居中正下方」——
	# 场景里锚点已定 (0.5,1.0) 底边居中；这里按可见张数铺排：1 张居中、2 张横排、
	# 更多转竖排（横竖排随图标数自适应），窗口尺寸变化下一帧自动跟手。
	var kong_zhi_dian: TextureRect = zhu_chang.kong_zhi_dian
	var kong_zhi_du: TextureRect = zhu_chang.kong_zhi_du
	var ka_lie: Array[TextureRect] = []
	if kong_zhi_dian != null and kong_zhi_dian.visible:
		ka_lie.append(kong_zhi_dian)
	if kong_zhi_du != null and kong_zhi_du.visible:
		ka_lie.append(kong_zhi_du)
	if ka_lie.is_empty():
		return
	var ka_gao := ka_lie[0].size.y
	var ka_kuan := ka_lie[0].size.x
	var shu := ka_lie.size()
	var shu_pai := shu > ZHUANG_TAI_HENG_PAI_XIAN
	var zong_chang := float(shu) * (ka_gao if shu_pai else ka_kuan) \
			+ float(shu - 1) * ZHUANG_TAI_KA_JIAN_JU
	for i in shu:
		var ka := ka_lie[i]
		if shu_pai:
			var ding: float = -(ZHUANG_TAI_KA_BIAN_JU + zong_chang) \
					+ float(i) * (ka_gao + ZHUANG_TAI_KA_JIAN_JU)
			ka.offset_left = -ka_kuan * 0.5
			ka.offset_right = ka_kuan * 0.5
			ka.offset_top = ding
			ka.offset_bottom = ding + ka_gao
		else:
			var zuo: float = -zong_chang * 0.5 + float(i) * (ka_kuan + ZHUANG_TAI_KA_JIAN_JU)
			ka.offset_left = zuo
			ka.offset_right = zuo + ka_kuan
			ka.offset_top = -(ZHUANG_TAI_KA_BIAN_JU + ka_gao)
			ka.offset_bottom = -ZHUANG_TAI_KA_BIAN_JU


func geng_xin_zhuang_tai_ka(ka: TextureRect, liang: float, bei_kong: bool, mai: float) -> void:
	if ka == null:
		return
	ka.visible = bei_kong or liang > 0.0
	if not ka.visible:
		return
	ka.modulate.a = mai if bei_kong else (0.3 + 0.45 * liang)


func geng_xin_zhong_ju_hud() -> void:
	# 终局 HUD：遭遇进度 + Boss 血条——只读账本与船节点，不反写状态
	# 三次遭遇（2026-11-29）：不再有倒计时（无超时判负），时间位改报沉船进度
	# 批次 38：无尽期时间位改报「层号 + 无尽击沉数」（沉船进度 n/5 读数对无尽无意义）
	# 批次 46：每日挑战短局——时间位改报挑战倒计时，最后 10 秒染红
	var shi_jian_label: Label = zhu_chang.shi_jian_label
	var boss_label: Label = zhu_chang.boss_label
	var boss_tiao: TextureProgressBar = zhu_chang.boss_tiao
	if shi_jian_label == null:
		return  # 裸测试实例无 HUD 节点：安静跳过
	if MeiRiTiaoZhan.zhan_zhong:
		shi_jian_label.text = "每日挑战 剩余 %s" % ZhangBen.ge_shi_shi_jian(MeiRiTiaoZhan.sheng_yu_miao)
		shi_jian_label.modulate = Color(1.0, 0.55, 0.45) if MeiRiTiaoZhan.sheng_yu_miao <= 10.0 \
				else Color.WHITE
	elif ZhangBen.wu_jin_zhong:
		shi_jian_label.text = "无尽 %s · 第 %d 层 · 击沉 %d" % [
				ZhangBen.ge_shi_shi_jian(ZhangBen.ju_nei_shi_jian),
				ZhangBen.wu_jin_ceng, ZhangBen.wu_jin_ji_sha_chuan]
	else:
		var qian_zhui := "人类战 " if ZhangBen.jie_duan == ZhangBen.JieDuan.REN_LEI_ZHAN else "遨游 "
		shi_jian_label.text = "%s%s · 机械船 %d/%d" % [qian_zhui,
				ZhangBen.ge_shi_shi_jian(ZhangBen.ju_nei_shi_jian),
				ZhangBen.yi_chen_chuan, JiQiChuan.CHUAN_XING_MING.size()]
	if not MeiRiTiaoZhan.zhan_zhong:
		shi_jian_label.modulate = Color.WHITE
	var chuan = zhu_chang.ji_qi_chuan  # 无类型接：船被 queue_free 后引用还在，类型化赋值会报 freed 错（原实现直接 is_instance_valid 成员）
	var boss_ceng = zhu_chang._wu_jin_boss_ceng  # 同上：boss 层收口后引用残留，无类型 + 守卫
	var you_chuan: bool = chuan != null and is_instance_valid(chuan) and not chuan.si_le
	# 批次 48：无尽 boss 层——船不在场时血条让给 boss 层遭遇（复用现成 boss 血条，读体型血池口径）
	var you_boss_ceng: bool = boss_ceng != null and is_instance_valid(boss_ceng) \
			and not boss_ceng.si_le
	boss_label.visible = you_chuan or you_boss_ceng
	boss_tiao.visible = you_chuan or you_boss_ceng
	if you_chuan:
		boss_tiao.max_value = chuan.zui_da_xue
		boss_tiao.value = chuan.xue
		boss_label.text = "%s %d/%d" % [chuan.chuan_ming(),
				int(chuan.xue), int(chuan.zui_da_xue)]
	elif you_boss_ceng:
		boss_tiao.max_value = maxf(boss_ceng.tixing_chu_shi, 1.0)
		boss_tiao.value = maxf(boss_ceng.tixing, 0.0)
		var boss_ming := "深海巨兽"
		if boss_ceng.yu_zhong != null:
			boss_ming = str(boss_ceng.yu_zhong.ming_zi)
		boss_label.text = "%s %d/%d" % [boss_ming,
				int(boss_ceng.tixing), int(boss_ceng.tixing_chu_shi)]
	# 首次逼近 Lv.5 门槛前给一次指引：鲸鲨还活着就告诉玩家东南有硬仗（顺便攒等级）
	var jing_sha = zhu_chang._jing_sha  # 无类型接：同 freed 守卫口径
	if not _yi_ti_shi_boos and jing_sha != null and is_instance_valid(jing_sha) and not jing_sha.si_le \
			and ZhangBen.ju_nei_shi_jian >= BOOS_TI_SHI_SHI_JIAN:
		_yi_ti_shi_boos = true
		# 首领已固定盘踞东南房间：提示用“盘踞”，不再说它到处游荡
		xian_shi_xiao_xi("巨影盘踞在 %s" % HaiTu.qu_yu_ming(jing_sha.global_position))


func xian_shi_xiao_xi(wen_ben: String, tu: Texture2D = null) -> void:
	# 横幅：亮 2 秒 + 0.8 秒淡出；连续触发时杀掉前一条的补间再起新的——
	# 旧代码不杀补间，前一条的淡出段会把新横幅提前按灭/藏掉，文案显示不全
	# 批次59：可选配图横幅（套装激活图标）——tu 传 null 保持纯文字，老调用点零改动
	var xiao_xi_label: Label = zhu_chang.xiao_xi_label
	if xiao_xi_label == null:
		return  # 裸测试实例无横幅节点：安静跳过（原实现此处会空引用，守卫只更稳不改变绿路径）
	if _xiao_xi_bu_jian != null and _xiao_xi_bu_jian.is_valid():
		_xiao_xi_bu_jian.kill()
	xiao_xi_label.text = wen_ben
	xiao_xi_label.visible = true
	xiao_xi_label.modulate.a = 1.0
	var tu_kuang := xiao_xi_label.get_parent().get_node_or_null(^"XiaoXiTu") as TextureRect
	if tu_kuang == null:
		tu_kuang = TextureRect.new()
		tu_kuang.name = "XiaoXiTu"
		tu_kuang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tu_kuang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tu_kuang.position = Vector2(178, 287)
		tu_kuang.size = Vector2(100, 100)
		xiao_xi_label.get_parent().add_child(tu_kuang)
	tu_kuang.texture = tu
	tu_kuang.visible = tu != null
	_xiao_xi_bu_jian = zhu_chang.create_tween()
	_xiao_xi_bu_jian.tween_interval(2.0)
	_xiao_xi_bu_jian.tween_property(xiao_xi_label, "modulate:a", 0.0, 0.8)
	if tu != null:
		_xiao_xi_bu_jian.parallel().tween_property(tu_kuang, "modulate:a", 0.0, 0.8)
	_xiao_xi_bu_jian.tween_callback(func() -> void: xiao_xi_label.visible = false)


func qie_huan_hud(ke_jian: bool) -> void:
	# 演出期间藏所有读数与摇杆；头顶血条是 top_level 节点，单独藏
	var zhu := zhu_chang
	for ming in HUD_CENG_MING:
		var ceng := zhu.get_node_or_null(ming) as CanvasLayer
		if ceng != null:
			ceng.visible = ke_jian
	if is_instance_valid(tou_ding_xue_tiao):
		tou_ding_xue_tiao.visible = ke_jian
	# 批次 40：任务板/连击 HUD 是 autoload 层（不在 HUD_CENG_MING 里），一起藏
	var ren_wu_ceng := zhu.get_node_or_null("/root/RenWuBan")
	if ren_wu_ceng != null and ren_wu_ceng.has_method("she_ke_jian"):
		ren_wu_ceng.call("she_ke_jian", ke_jian)
	var lian_ceng := zhu.get_node_or_null("/root/LianJi")
	if lian_ceng != null and lian_ceng.has_method("she_ke_jian"):
		lian_ceng.call("she_ke_jian", ke_jian)


# ---- 横幅事件处理器（信号接线留在 main._ready，展示逻辑归这里）----

func bang_chi_cheng_zhang_heng_fu(neng: NengLi, xin_dang: int) -> void:
	# 帮吃成长到档（2026-11-29）：横幅 + 升档音效；效果与按钮档位已由老信号刷新
	YinXiang.fang(&"sheng_ji")
	xian_shi_xiao_xi("%s 吃出感觉了：Lv.%d" % [neng.ming_zi, xin_dang])


func tao_zhuang_ji_huo_heng_fu(xin_xi: Dictionary) -> void:
	# 批次 42：套装新激活/升档横幅（xiang = {"ming_zi": "冰渊之握", "dang": 2}）——
	# HUD 展示口径：激活瞬间全屏横幅一次，套装状态由技能栏与后续效果持续可感
	# 批次59：横幅配套装图标（B4 128px，按套装名反查系→图标路径）；缺图回退纯文字横幅
	var xi := TaoZhuang.xi_of_ming(String(xin_xi.get("ming_zi", "")))
	var tu: Texture2D = null
	var tu_lu := TaoZhuang.tu_biao_lu(xi)
	if tu_lu != "" and ResourceLoader.exists(tu_lu):
		tu = load(tu_lu) as Texture2D
	xian_shi_xiao_xi("套装激活：%s %d件" % [xin_xi.get("ming_zi", "?"), int(xin_xi.get("dang", 0))], tu)
	# 批次58：C3 套装激活专属演出（8 帧美术图集屏中播放；you() 守卫，缺图回退纯文字横幅）。
	if TeXiaoKu.you(&"bian_tao_zhuang_ji_huo"):
		TeXiaoKu.bo_jie_mian(&"tao_zhuang_ji_huo")


func lian_dang_wei_sheng_ji_heng_fu(dang: int, bei_lv: float) -> void:
	# 批次 40 高连击珍珠小奖励：每达成一个新档位 +2 珍珠（入账在 lian_ji.gd，这里只播横幅）
	xian_shi_xiao_xi("连击 %d 达成！经验 ×%.1f，+%d 珍珠" % [dang, bei_lv, LianJi.MEI_DANG_ZHEN_ZHU])


func ren_wu_wan_cheng_heng_fu(ming: String, jiang_li: int) -> void:
	# 任务板完成横幅：奖励已由 RenWuBan 走 ZhenZhu 入账
	xian_shi_xiao_xi("任务完成：%s +%d珍珠" % [ming, jiang_li])


func cheng_jiu_da_cheng_heng_fu(ming: String, jiang: int) -> void:
	# 批次 44：成就达成横幅「成就达成：xxx +N珍珠」
	xian_shi_xiao_xi("成就达成：%s +%d珍珠" % [ming, jiang])


func tu_jian_shou_lu_heng_fu(ming: String, jiang: int) -> void:
	# 批次 66：图鉴首次收录横幅「图鉴新收录：xxx +N珍珠」——同一横幅组件，不改 UI
	xian_shi_xiao_xi("图鉴新收录：%s +%d珍珠" % [ming, jiang])


func hai_qu_ji_qi_heng_fu(pian: int, kuang_jia: int) -> void:
	# 批次 44：图鉴集齐海区横幅「图鉴集齐：XXX海区 +矿产量」
	var ming := ""
	if pian >= 0 and pian < HaiTu.DI_TU_MING.size():
		ming = HaiTu.DI_TU_MING[pian]
	xian_shi_xiao_xi("图鉴集齐：%s海区 矿产量+%d、专属鱼更常见" % [ming, kuang_jia])
