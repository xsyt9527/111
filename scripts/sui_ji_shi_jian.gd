extends Node
# 批次 36（2026-12-04）随机事件系统调度器：治「玩法直、探索无回报」
# 账本时钟驱动：活着才走表、进化时停不走表；45~90 秒随机触发一个事件，
# 船战/鲸鲨战进行中不触发、不结算时间（整段顺延）；同一事件不连续出现两次。
# 事件池 7 个（效果数值集中在下方常量区，可调）：
#   yu_qun_qian_xi    鱼群迁徙：全图生成密度 ×2（结束时多余鱼自然消化）
#   yang_liu_shun_feng 顺风洋流：玩家移速 +40% + 拖尾强化（复用现有效果层）
#   chen_chuan_bao_xiang 沉船宝箱：玩家附近刷宝箱，咬 3 口开箱随机三档掉落
#   tu_ran_lie_sha    突发猎杀：刷中型掠食鱼（玩家体型 ×1.5，优先追玩家），打死大经验 + 刷新次数 +1
#   wu_ran_shui_yu    污染水域：毒雾圈内每秒掉 1% 上限，圈内经验 ×2（风险换收益）
#   feng_bao_yu_chao  风暴鱼潮：25 秒小鱼横冲全屏，吃到 = 经验 ×3，被撞掉 5% 上限
#   qian_xi_da_jun    迁徙大军：35 秒温和食用鱼分 4 波慢速横穿，无伤害可追着吃（真鱼正常吃鱼规则）
# 结算纪律：效果全部走「标记 + 还原」（密度/移速/经验倍率），实体超时未吃/未杀则离场。

const BAO_XIANG_CHANGJING := preload("res://scripts/shi_jian_bao_xiang.gd")
const WU_RAN_CHANGJING := preload("res://scripts/shi_jian_wu_ran.gd")
const YU_CHAO_CHANGJING := preload("res://scripts/shi_jian_yu_chao.gd")
const QIAN_XI_CHANGJING := preload("res://scripts/shi_jian_qian_xi.gd")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const LIE_SHA_YU_ZHONG := preload("res://data/yuzhong/jian_yu.tres")  # 掠食者鱼种：剑鱼（攻击欲默认开、非首领）

# —— 事件池配置（键 → 显示名 / 一句话说明 / 自带时长秒；时长都在 20~40 区间）——
const SHI_JIAN_MING := {
	&"yu_qun_qian_xi": {"ming": "鱼群迁徙", "shuo": "鱼群疯狂涌来：全场生成密度 ×2！", "miao": 30.0},
	&"yang_liu_shun_feng": {"ming": "顺风洋流", "shuo": "顺水推舟：移动速度 +40%！", "miao": 25.0},
	&"chen_chuan_bao_xiang": {"ming": "沉船宝箱", "shuo": "附近漂来一只宝箱，咬 3 口开箱！", "miao": 40.0},
	&"tu_ran_lie_sha": {"ming": "突发猎杀", "shuo": "一条掠食者盯上你了！打死有大奖励", "miao": 30.0},
	&"wu_ran_shui_yu": {"ming": "污染水域", "shuo": "毒雾缠身持续掉血，但区内经验 ×2", "miao": 25.0},
	&"feng_bao_yu_chao": {"ming": "风暴鱼潮", "shuo": "小鱼潮横冲全屏：吃到经验 ×3，被撞掉 5% 血", "miao": 25.0},
	&"qian_xi_da_jun": {"ming": "迁徙大军", "shuo": "浩浩荡荡的迁徙鱼群路过：追上就有肉吃！", "miao": 35.0},
}
const SHI_JIAN_CHOU: Array[StringName] = [&"yu_qun_qian_xi", &"yang_liu_shun_feng",
		&"chen_chuan_bao_xiang", &"tu_ran_lie_sha", &"wu_ran_shui_yu", &"feng_bao_yu_chao",
		&"qian_xi_da_jun"]

# —— 数值常量区（集中可调）——
const CHU_FA_JIAN_GE_MIN := 45.0   # 触发间隔下限（秒）
const CHU_FA_JIAN_GE_MAX := 90.0   # 触发间隔上限（秒）
const MI_DU_BEI := 2.0             # 鱼群迁徙：生成密度倍率
const SU_DU_BEI := 1.4             # 顺风洋流：移速倍率（+40%）
const JING_YAN_BEI := 2.0          # 污染水域：圈内经验倍率
const LIE_SHA_TI_XING_BEI := 1.5   # 突发猎杀：掠食鱼体型 = 玩家当前 ×1.5
const LIE_SHA_JIANG_DANG := 2.0    # 猎杀奖励：大经验 ≈ 2 级
const DU_SHANG_BI := 0.01          # 污染水域：每秒掉 1% 上限
const TUO_WEI_JIAN_GE := 0.7       # 顺风洋流：拖尾特效重播间隔（秒）

enum ZhuangTai { KONG_XIAN, JIN_XING }
var zhuang_tai: int = ZhuangTai.KONG_XIAN  # 调度状态：空闲 / 事件进行中
var dang_qian_shi_jian: StringName = &""   # 进行中的事件 id
var _shi_yu_miao := 0.0                    # 当前事件剩余秒
var _ji_shi_miao := 0.0                    # 空闲累计秒
var _xia_ci_jian_ge := CHU_FA_JIAN_GE_MAX  # 距下次触发的间隔
var _shang_yi_shi_jian: StringName = &""   # 上一次的事件 id（不连续重复用）
var shou_dong_mo_shi := false              # 测试钩子：true 时 _process 不自动走表，全靠手动 tui_jin
var rng := RandomNumberGenerator.new()     # 调度专用随机源（测试可定种子）
# —— 注入引用（Main._ready 装配；测试直接赋值）——
var wan_jia: Yu = null            # 玩家（速度/经验标记挂它，实体定位）
var yu_qun_guan: YuQun = null     # 鱼群管理（密度倍率挂它）
var zhu_chang: Node = null        # 主场景（横幅/弹窗/鲸鲨战判定）
# —— 事件实体引用（结束时离场）——
var _lie_sha_yu: YuNpc = null     # 突发猎杀的掠食鱼
var _lie_sha_yi_shua := false     # 掠食鱼是否刷出来过（没刷出来就没有「打死」可言）
var _lie_sha_yi_jiang := false    # 猎杀奖励只发一次
var _bao_xiang: Node2D = null     # 沉船宝箱
var _wu_ran_qu: Node2D = null     # 污染水域
var _yu_chao: Node2D = null       # 风暴鱼潮
var _qian_xi: Node2D = null       # 迁徙大军（批次 67：无伤害，控制器自治）
var _tuo_wei_ji_shi := 0.0        # 拖尾特效节拍


func _ready() -> void:
	rng.randomize()
	_xia_ci_jian_ge = sui_ji_jian_ge()


func _process(delta: float) -> void:
	# 自动走表：与 ZhangBen._process 同门槛（活着才走、进化时停不走、死亡停表）
	if shou_dong_mo_shi:
		return
	if not ZhangBen.sheng_cun_zhong or ZhangBen.jin_hua_dong_jie \
			or ZhangBen.jie_ju == ZhangBen.JieJu.SI_WANG:
		return
	tui_jin(minf(delta, 0.25))


func tui_jin(miao: float) -> void:
	# 纯时间推进（测试可手动喂时间）：战斗期整段顺延，一毫秒都不结算
	if zai_zhan_dou_zhong():
		return
	if zhuang_tai == ZhuangTai.JIN_XING:
		_shi_yu_miao -= miao
		_geng_xin_shi_jian(miao)
		if _shi_yu_miao <= 0.0:
			jie_shu_shi_jian()
		return
	_ji_shi_miao += miao
	if _ji_shi_miao >= _xia_ci_jian_ge:
		_ji_shi_miao = 0.0
		_xia_ci_jian_ge = sui_ji_jian_ge()
		chu_fa_sui_ji()


func sui_ji_jian_ge() -> float:
	# 触发间隔 [45, 90] 均匀摇；事件结束后重新摇——相邻两次事件起点间隔 =
	# 事件时长（20~40）+ 间隔（45~90）≥ 65 秒 → 任意 60 秒窗口最多 1 次事件
	return rng.randf_range(CHU_FA_JIAN_GE_MIN, CHU_FA_JIAN_GE_MAX)


func zai_zhan_dou_zhong() -> bool:
	# 大战进行中：机器船阶段/实体在场，或鲸鲨正在追击玩家——事件让路
	if ZhangBen.jie_duan == ZhangBen.JieDuan.REN_LEI_ZHAN:
		return true
	if zhu_chang == null:
		return false
	var chuan = zhu_chang.get("ji_qi_chuan")
	if chuan != null and is_instance_valid(chuan) and chuan.get("si_le") != true:
		return true
	var sha = zhu_chang.get("_jing_sha")
	if sha != null and is_instance_valid(sha) and sha.get("si_le") != true \
			and sha.get("zhuang_tai") == YuNpc.ZhuangTai.ZHUI_ZHU:
		return true
	# 批次 37：大王乌贼战进行中——事件让路（互斥双向：乌贼战也不触发随机事件）
	var zei = zhu_chang.get("_da_wang_wu_zei")
	if zei != null and is_instance_valid(zei) and zei.get("si_le") != true:
		return true
	# 批次 47：深渊利维坦战进行中——事件让路（互斥双向：利维坦战也不触发随机事件）
	var li_wei = zhu_chang.get("_shen_yuan_li_wei_tan")
	if li_wei != null and is_instance_valid(li_wei) and li_wei.get("si_le") != true:
		return true
	# 批次 48：无尽 boss 层遭遇进行中——事件让路（boss 层口径，互斥双向扩展）
	var boss_ceng = zhu_chang.get("_wu_jin_boss_ceng")
	if boss_ceng != null and is_instance_valid(boss_ceng) and boss_ceng.get("si_le") != true:
		return true
	return false


func chu_fa_sui_ji() -> void:
	# 随机挑事件：同一事件不连续出现两次（排除上一次）
	var chi: Array[StringName] = []
	for ming in SHI_JIAN_CHOU:
		if ming != _shang_yi_shi_jian:
			chi.append(ming)
	if chi.is_empty():
		return
	chu_fa(chi[rng.randi_range(0, chi.size() - 1)])


func chu_fa(ming: StringName) -> bool:
	# 点名触发入口（调度/测试/调试共用）：进行中不叠加，未登记的 id 不认
	if zhuang_tai != ZhuangTai.KONG_XIAN or not SHI_JIAN_MING.has(ming):
		return false
	_shang_yi_shi_jian = ming
	zhuang_tai = ZhuangTai.JIN_XING
	dang_qian_shi_jian = ming
	_shi_yu_miao = float(SHI_JIAN_MING[ming]["miao"])
	match ming:
		&"yu_qun_qian_xi":
			if yu_qun_guan != null:
				yu_qun_guan.shi_jian_mi_du_bei = MI_DU_BEI
		&"yang_liu_shun_feng":
			if wan_jia != null:
				wan_jia.shi_jian_su_du_bei = SU_DU_BEI
		&"chen_chuan_bao_xiang":
			_shua_bao_xiang()
		&"tu_ran_lie_sha":
			_shua_lie_sha_yu()
		&"wu_ran_shui_yu":
			_shua_wu_ran_qu()
		&"feng_bao_yu_chao":
			_shua_yu_chao()
		&"qian_xi_da_jun":
			_shua_qian_xi()
	_heng_fu("【%s】%s" % [SHI_JIAN_MING[ming]["ming"], SHI_JIAN_MING[ming]["shuo"]])
	return true


func jie_shu_shi_jian() -> void:
	# 收口唯一入口：标记全部还原 + 实体全部离场，然后重新摇间隔
	if zhuang_tai != ZhuangTai.JIN_XING:
		return
	var ming := dang_qian_shi_jian
	match ming:
		&"yu_qun_qian_xi":
			if yu_qun_guan != null:
				yu_qun_guan.shi_jian_mi_du_bei = 1.0  # 多余鱼自然消化，不回收存量
		&"yang_liu_shun_feng":
			if wan_jia != null:
				wan_jia.shi_jian_su_du_bei = 1.0
		&"chen_chuan_bao_xiang":
			if _bao_xiang != null and is_instance_valid(_bao_xiang):
				_bao_xiang.queue_free()  # 超时没咬开：宝箱沉走
			_bao_xiang = null
			# 批次69：宝箱沉走撤回「开宝箱」依赖（下个宝箱事件再放行）
			var ren_wu69 := get_node_or_null("/root/RenWuBan")
			if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
				ren_wu69.zai_chang_bian(&"bao_xiang", false)
		&"tu_ran_lie_sha":
			_jie_suan_lie_sha_jiang()  # 打死了（或被吞）当场发奖；没刷出来/还活着不发
			if _lie_sha_yu != null and is_instance_valid(_lie_sha_yu):
				_lie_sha_yu.queue_free()  # 30 秒没打死：掠食者自行游走离场
			_lie_sha_yu = null
			_lie_sha_yi_shua = false
			_lie_sha_yi_jiang = false
		&"wu_ran_shui_yu":
			if _wu_ran_qu != null and is_instance_valid(_wu_ran_qu):
				_wu_ran_qu.queue_free()
			_wu_ran_qu = null
			if wan_jia != null:
				wan_jia.shi_jian_jing_yan_bei = 1.0  # 无论玩家在不在圈内，倍率必须还原
		&"feng_bao_yu_chao":
			if _yu_chao != null and is_instance_valid(_yu_chao):
				_yu_chao.queue_free()
			_yu_chao = null
		&"qian_xi_da_jun":
			if _qian_xi != null and is_instance_valid(_qian_xi):
				_qian_xi.queue_free()  # 剩余鱼随控制器子节点一起离场（无标记需还原）
			_qian_xi = null
	dang_qian_shi_jian = &""
	zhuang_tai = ZhuangTai.KONG_XIAN
	_ji_shi_miao = 0.0
	_xia_ci_jian_ge = sui_ji_jian_ge()
	_heng_fu("【%s】结束，深海恢复平静" % SHI_JIAN_MING[ming]["ming"])


func _geng_xin_shi_jian(miao: float) -> void:
	# 进行中事件的逐帧行为：纯标记类不用管；拖尾节拍与猎杀发奖在这里
	match dang_qian_shi_jian:
		&"yang_liu_shun_feng":
			_tuo_wei_ji_shi -= miao
			if _tuo_wei_ji_shi <= 0.0:
				_tuo_wei_ji_shi = TUO_WEI_JIAN_GE
				_bo_tuo_wei()
		&"tu_ran_lie_sha":
			_jie_suan_lie_sha_jiang()  # 掠食鱼被打死/被吞：当场发奖（没刷出来过不发）


func _exit_tree() -> void:
	# 场景重开兜底：标记全部还原，防倍率泄漏到下一局
	if yu_qun_guan != null and is_instance_valid(yu_qun_guan):
		yu_qun_guan.shi_jian_mi_du_bei = 1.0
	if wan_jia != null and is_instance_valid(wan_jia):
		wan_jia.shi_jian_su_du_bei = 1.0
		wan_jia.shi_jian_jing_yan_bei = 1.0


# —— 实体生成 ——

func _shua_bao_xiang() -> void:
	if wan_jia == null:
		return
	_bao_xiang = BAO_XIANG_CHANGJING.new()
	_bao_xiang.wan_jia = wan_jia
	_bao_xiang.zhu_chang = zhu_chang
	add_child(_bao_xiang)
	_bao_xiang.global_position = wan_jia.global_position \
			+ Vector2(240.0, 0.0).rotated(rng.randf_range(0.0, TAU))
	# 批次69：宝箱刷出 → 任务板放行「开宝箱」依赖（实体在场才上板）
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"bao_xiang", true, _bao_xiang)  # 批次72：携带实体引用供追踪箭头


func _shua_lie_sha_yu() -> void:
	if wan_jia == null:
		return
	_lie_sha_yu = YU_NPC_CHANGJING.instantiate()
	_lie_sha_yu.yu_zhong = LIE_SHA_YU_ZHONG
	# 体型 = 玩家当前 ×1.5（换房载荷必须在 add_child 前注入，_ready 末尾统一应用）
	_lie_sha_yu.zai_ru_ti_xing(maxf(wan_jia.tixing, 1.0) * LIE_SHA_TI_XING_BEI,
			maxi(ZhangBen.deng_ji, 1), 0)
	add_child(_lie_sha_yu)
	_lie_sha_yu.global_position = wan_jia.global_position \
			+ Vector2(420.0, 0.0).rotated(rng.randf_range(0.0, TAU))
	_lie_sha_yu._chou_hen = wan_jia  # 优先追玩家：复仇链在索敌第一顺位（它比玩家大，判定走追击）
	_lie_sha_yi_shua = true
	_lie_sha_yi_jiang = false


func _shua_wu_ran_qu() -> void:
	if wan_jia == null:
		return
	_wu_ran_qu = WU_RAN_CHANGJING.new()
	_wu_ran_qu.wan_jia = wan_jia
	add_child(_wu_ran_qu)
	_wu_ran_qu.global_position = wan_jia.global_position  # 以玩家为中心刷一片，生成后固定


func _shua_yu_chao() -> void:
	if wan_jia == null:
		return
	_yu_chao = YU_CHAO_CHANGJING.new()
	_yu_chao.wan_jia = wan_jia
	_yu_chao.cong_zuo = rng.randf() < 0.5
	add_child(_yu_chao)


func _shua_qian_xi() -> void:
	if wan_jia == null:
		return
	_qian_xi = QIAN_XI_CHANGJING.new()
	_qian_xi.wan_jia = wan_jia
	_qian_xi.cong_zuo = rng.randf() < 0.5
	_qian_xi.rng.seed = rng.randi()  # 潮内随机从调度源播种：调度定种子 → 全程可复现
	add_child(_qian_xi)


func _jie_suan_lie_sha_jiang() -> void:
	# 猎杀奖励只发一次，且只在「真刷出来 + 已被打死/被吞」时发：
	# 没刷出来过（无玩家/测试夹具）或还活着 → 不发（活着的走自行游走离场）
	if _lie_sha_yi_jiang or not _lie_sha_yi_shua:
		return
	var sha_wang := _lie_sha_yu == null or not is_instance_valid(_lie_sha_yu) \
			or _lie_sha_yu.si_le
	if not sha_wang:
		return
	_lie_sha_yi_jiang = true
	ZhangBen.jia_jing_yan(int(LIE_SHA_JIANG_DANG * float(ZhangBen.dangqian_yuzhi())))
	_jia_shua_xin_ci()
	# 批次 39：猎杀奖励必掉珍珠（随机事件奖励线；珍珠系统不在树时静默跳过）
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen != null:
		zhen.bi_diao(zhen.LIE_SHA_DI_DIAO)
		_heng_fu("掠食者倒下了：大经验 + 刷新次数 +1，外加 %d 颗珍珠！" % zhen.LIE_SHA_DI_DIAO)
	else:
		_heng_fu("掠食者倒下了：大经验 + 刷新次数 +1！")


func _jia_shua_xin_ci() -> void:
	# 刷新次数 +1：直接加在能力弹窗的本局剩余计数上（测试/无弹窗场景静默跳过）
	if zhu_chang == null:
		return
	var dan = zhu_chang.get_node_or_null(^"NengLiDanChuang")
	if dan != null and "_ben_ju_sheng_yu" in dan:
		dan._ben_ju_sheng_yu += 1
		if dan.has_method("_geng_xin_shua_xin_an_niu"):
			dan._geng_xin_shua_xin_an_niu()


func _bo_tuo_wei() -> void:
	# 拖尾强化：复用现有效果层——极速突进的流线贴玩家朝向重播（mian_cd 绕全局 1.5s 拦截）
	if wan_jia == null or not is_instance_valid(wan_jia):
		return
	TeXiaoKu.bo_ming(&"jn_ji_su_tu_jin", wan_jia.get_parent(),
			wan_jia.global_position, wan_jia.ti_chang(),
			{"jiao": wan_jia.dang_qian_jiao, &"mian_cd": true})


func _heng_fu(wen_ben: String) -> void:
	# 复用现有横幅组件：Main._xian_shi_xiao_xi（测试场景没有 Main 就静默跳过）
	if zhu_chang != null and zhu_chang.has_method("_xian_shi_xiao_xi"):
		zhu_chang.call("_xian_shi_xiao_xi", wen_ben)
