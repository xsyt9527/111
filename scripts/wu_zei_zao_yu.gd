extends Node
# 批次 37（2026-12-04）大王乌贼遭遇调度器：中档自然 boss（鲸鲨之下、小鱼之上）。
# 解锁：玩家 Lv.15 起；探索期每 2~3 分钟判定一次，25% 概率屏外附近生成；
# 生成前 2 秒预警横幅「水声异动，Something 大……」→ 正式横幅「大王乌贼现身！」；
# 与船战/鲸鲨战/随机事件互斥（被占用整段顺延，一毫秒都不结算）；
# 乌贼败退 → 大经验（≈3 级）+ 免费三选一 + 首杀成就（含图鉴登记），之后 5 分钟冷却防连刷；
# 乌贼 20 秒不见自行游走脱战 → 无奖励无冷却，回到空闲重新判定（下次再遇）。
# 手动模式（shou_dong_mo_shi）与 tui_jin(miao) 收口同 sui_ji_shi_jian.gd 的测试口径。

const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const WU_ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const WU_ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")

const JIE_SUO_DENG_JI := 15        # 玩家 Lv.15 起解锁乌贼战
const PAN_DING_MIN := 120.0        # 判定间隔下限（2 分钟）
const PAN_DING_MAX := 180.0        # 判定间隔上限（3 分钟）
const CHU_FA_GAI_LV := 0.25        # 每次判定 25% 概率遭遇
const YU_JING_MIAO := 2.0          # 生成前预警时长（秒）
const LENG_QUE_MIAO := 300.0       # 败退后 5 分钟冷却防连刷
const JIANG_LI_JI := 3.0           # 死亡奖励：大经验 ≈ 3 级（3 × 当前升级阈值）
const SHENG_CHENG_JU_LI := 0.75    # 屏外生成距离 = 屏宽 ×0.75（屏外附近）
const WEN_BAO_YU_JING := "水声异动，Something 大……"
const WEN_BAO_XIAN_SHEN := "大王乌贼现身！"
const WEN_BAO_JI_BAI := "大王乌贼被击退！大经验 + 免费三选一"
const WEN_BAO_SHOU_SHA := "！首杀成就 +15！"
const WEN_BAO_YOU_ZOU := "大王乌贼游向了深海……"

enum ZhuangTai { KONG_XIAN, YU_JING, JIN_XING }

var zhuang_tai: int = ZhuangTai.KONG_XIAN
var shou_dong_mo_shi := false      # 手动模式：_process 不跑，测试用 tui_jin 一格一格推
var shou_dong_zhao_huan := false   # 测试钩子：判定必命中（25% 概率区间另行断言）
var rng := RandomNumberGenerator.new()
var wan_jia: Yu = null             # 玩家（Main._ready 注入）
var zhu_chang: Node = null         # 主场景（Main._ready 注入；互斥标志挂在这）
var sui_ji_guan: Node = null       # 随机事件调度器（互斥判定用；Main._ready 注入）
var wu_zei: Node2D = null          # 当前乌贼（进行中的乌贼战）
var _ji_shi_miao := 0.0            # 空闲期累计
var _xia_ci_jian_ge := PAN_DING_MAX
var _yu_jing_sheng_yu := 0.0       # 预警剩余
var _leng_que_sheng_yu := 0.0      # 冷却剩余


func _ready() -> void:
	rng.randomize()
	_xia_ci_jian_ge = sui_ji_jian_ge()


func _process(delta: float) -> void:
	# 与 sui_ji_shi_jian.gd 同一条门：游戏未开局 / 冻结 / 结局态都不跑；手动模式全靠 tui_jin
	if not ZhangBen.sheng_cun_zhong or ZhangBen.jin_hua_dong_jie:
		return
	# 批次 38：结局态默认停跑（胜利后自由游不刷乌贼）；无尽模式豁免——乌贼判定无尽期沿用，
	# 与无尽船战的互斥仍走 zai_zhan_dou_zhong() 的实体占用顺延
	if ZhangBen.jie_ju and ZhangBen.jie_ju != ZhangBen.JieJu.SI_WANG and not ZhangBen.wu_jin_zhong:
		return
	if shou_dong_mo_shi:
		return
	tui_jin(minf(delta, 0.25))


func tui_jin(miao: float) -> void:
	# 时间推进的唯一收口（批次 36 口径）：冷却优先，互斥占用整段顺延
	if _leng_que_sheng_yu > 0.0:
		_leng_que_sheng_yu = maxf(_leng_que_sheng_yu - miao, 0.0)
		return
	if zai_zhan_dou_zhong():
		return  # 船战/鲸鲨战/随机事件占用：顺延（判定时长不累计，占用结束后重新起算）
	match zhuang_tai:
		ZhuangTai.JIN_XING:
			_geng_xin_jin_xing()
		ZhuangTai.YU_JING:
			_yu_jing_sheng_yu -= miao
			if _yu_jing_sheng_yu <= 0.0:
				_chu_sheng_wu_zei()
		_:
			_ji_shi_miao += miao
			if _ji_shi_miao >= _xia_ci_jian_ge:
				_ji_shi_miao = 0.0
				_xia_ci_jian_ge = sui_ji_jian_ge()
				_pan_ding()


func sui_ji_jian_ge() -> float:
	# 2~3 分钟随机窗口（探索状态每 2~3 分钟判定一次）
	# 批次 46：每日挑战「乌贼窥海」判定间隔减半（非挑战局恒 1.0，行为不变）
	return rng.randf_range(PAN_DING_MIN, PAN_DING_MAX) * MeiRiTiaoZhan.zei_jian_ge_bei()


func _pan_ding() -> void:
	# 一次判定：等级没到直接作废（下个窗口再判）；到了掷 25%
	if ZhangBen.deng_ji < JIE_SUO_DENG_JI:
		return
	var ming_zhong := shou_dong_zhao_huan or rng.randf() < CHU_FA_GAI_LV
	if not ming_zhong:
		return
	zhuang_tai = ZhuangTai.YU_JING
	_yu_jing_sheng_yu = YU_JING_MIAO
	_xian_shi(WEN_BAO_YU_JING)


func _chu_sheng_wu_zei() -> void:
	# 预警到点：若这 2 秒里被船战/鲸鲨战插队 → 保留预警态顺延（占用一结束再生成）
	if zai_zhan_dou_zhong():
		return
	zhuang_tai = ZhuangTai.JIN_XING
	var zei := YU_NPC_CHANGJING.instantiate()
	zei.set_script(WU_ZEI_JIAO_BEN)
	zei.yu_zhong = WU_ZEI_YU_ZHONG
	zei.wan_jia = wan_jia
	zei.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(ZhangBen.ti_xing_shang_xian()), maxi(ZhangBen.deng_ji, 1), 0)
	add_child(zei)
	# 屏外附近生成：屏宽 0.75 倍距离随机方向（预警期玩家看不见它，转角遇到爱）
	var ping_kuan := 1152.0
	if get_viewport() != null:
		ping_kuan = get_viewport().get_visible_rect().size.x
	if wan_jia != null:
		zei.global_position = wan_jia.global_position \
				+ Vector2(ping_kuan * SHENG_CHENG_JU_LI, 0.0).rotated(rng.randf_range(0.0, TAU))
	zei.ji_bai_xin_hao.connect(_on_wu_zei_ji_bai)
	zei.you_zou_xin_hao.connect(_on_wu_zei_you_zou)
	wu_zei = zei
	if zhu_chang != null:
		zhu_chang.set("_da_wang_wu_zei", zei)  # 互斥标志：随机事件调度器读这个让路
	# 批次69：乌贼现身 → 任务板放行「击杀/无伤乌贼」依赖（实体在场才上板）
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"wu_zei", true, zei)  # 批次72：携带实体引用供追踪箭头
	_xian_shi(WEN_BAO_XIAN_SHEN)


func _geng_xin_jin_xing() -> void:
	# 乌贼战进行中：死讯走信号；这里是乌贼被外力删掉（场景重开）的静默兜底
	if wu_zei == null or not is_instance_valid(wu_zei):
		_shou_wei(0.0)
		return
	if bool(wu_zei.get("si_le")):
		_shou_wei(0.0)  # 信号没接住时兜底收口（无冷却防双发）


func _on_wu_zei_ji_bai() -> void:
	# 死亡奖励三件套：大经验（≈3 级）+ 免费三选一 + 首杀成就（含图鉴登记），随后 5 分钟冷却
	# 批次 40：任务板「击杀乌贼」事件（无伤任务由受伤信号清零；不在树时静默跳过）
	var ren_wu := get_node_or_null("/root/RenWuBan")
	if ren_wu != null:
		ren_wu.ji_sha_zei()
	var shou_sha := false
	var cun := get_node_or_null("/root/CunDang")
	if cun != null and cun.has_method("ji_wu_zei_shou_sha"):
		shou_sha = bool(cun.call("ji_wu_zei_shou_sha"))
	ZhangBen.jia_jing_yan(int(JIANG_LI_JI * float(ZhangBen.dangqian_yuzhi())))
	var dan := zhu_chang.get_node_or_null(^"NengLiDanChuang") if zhu_chang != null else null
	if dan != null and dan.has_method("mian_fei_san_xuan_yi"):
		dan.call("mian_fei_san_xuan_yi")  # 批次 36 的免费口：掉落一次免费 3 选 1
	# 批次 39：乌贼击杀必掉大额珍珠（boss 掉落线；珍珠系统不在树时静默跳过）
	var zhen := get_node_or_null("/root/ZhenZhu")
	var zhen_wen := ""
	if zhen != null:
		zhen.bi_diao(zhen.WU_ZEI_DI_DIAO)
		zhen_wen = "，+%d 珍珠" % zhen.WU_ZEI_DI_DIAO
	_xian_shi(WEN_BAO_JI_BAI + (WEN_BAO_SHOU_SHA if shou_sha else "") + zhen_wen)
	_shou_wei(LENG_QUE_MIAO)


func _on_wu_zei_you_zou() -> void:
	# 游走脱战：无奖励无冷却，回到空闲重新判定（下次再遇）
	_xian_shi(WEN_BAO_YOU_ZOU)
	_shou_wei(0.0)


func _shou_wei(leng_que: float) -> void:
	wu_zei = null
	if zhu_chang != null:
		zhu_chang.set("_da_wang_wu_zei", null)
	# 批次69：乌贼离场（击杀/游走）撤回任务板依赖——重抽期间不再出乌贼任务
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"wu_zei", false)
	zhuang_tai = ZhuangTai.KONG_XIAN
	_ji_shi_miao = 0.0
	_yu_jing_sheng_yu = 0.0
	_xia_ci_jian_ge = sui_ji_jian_ge()
	if leng_que > 0.0:
		_leng_que_sheng_yu = leng_que


func zai_zhan_dou_zhong() -> bool:
	# 乌贼战的互斥判据：船战/鲸鲨战/随机事件任一占用即让路（顺延）；乌贼战本身也算占用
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
	var zei = zhu_chang.get("_da_wang_wu_zei")
	if zei != null and is_instance_valid(zei) and zei.get("si_le") != true:
		return true
	# 批次 48：无尽 boss 层遭遇进行中——普通判定挂起（boss 层口径，互斥双向扩展）
	var boss_ceng = zhu_chang.get("_wu_jin_boss_ceng")
	if boss_ceng != null and is_instance_valid(boss_ceng) and boss_ceng.get("si_le") != true:
		return true
	if sui_ji_guan != null and is_instance_valid(sui_ji_guan) \
			and int(sui_ji_guan.get("zhuang_tai")) == 1:  # SuiJiShiJian.ZhuangTai.JIN_XING
		return true
	return false


func _xian_shi(wen: String) -> void:
	# 横幅：真场景走 zhu_chang._xian_shi_xiao_xi（测试假场自己收口）
	if zhu_chang != null and zhu_chang.has_method("_xian_shi_xiao_xi"):
		zhu_chang.call("_xian_shi_xiao_xi", wen)


func _exit_tree() -> void:
	# 场景重开兜底：互斥标志清掉，玩家身上的乌贼状态由乌贼自己的 _exit_tree 还原
	if zhu_chang != null:
		zhu_chang.set("_da_wang_wu_zei", null)
	# 批次69：控制器销毁兜底撤回任务板乌贼依赖
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"wu_zei", false)
	if wan_jia != null and is_instance_valid(wan_jia):
		wan_jia.mo_wu_jian_su_bei = 1.0
		wan_jia.chan_wo_sheng_yu = 0.0
