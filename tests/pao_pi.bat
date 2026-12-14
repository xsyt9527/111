@echo off
chcp 65001 >nul
rem Test gate (lesson 9 step-04): run every test before delivery
rem Exit 0 = all green; 1 = something failed
rem   (1) any step exit code != 0 -> red (failed assertions)
rem   (2) output contains ERROR (includes SCRIPT ERROR) -> red
rem   (3) a test step printed no "Results:" line -> red (scene did not run)
rem [8/8] quit-after 960: 收卷闭包链要等结算音开播再掐，掐完还有 0.3 秒墙钟释放等待
rem 2026-12-06：机器带载时墙钟等待吃帧预算，场景步 6000 会在中途截断缺 Results
rem （当日实测 ce_tuo_shou / ce_lian_xi_chang 先后两轮各红一次，单跑均绿），
rem 按 ce_panding/ce_yin_cang_ji 同款处置把场景步统一提到 12000；测试均自带退出，预算只影响截断保险。

set GODOT=D:\001\Godot_v4.7.2-stable_win64.exe
set XIANG_MU=D:\新游戏001
set RI_ZHI=%TEMP%\pao_pi.log

echo === [1/8] 导入 --import ===
"%GODOT%" --headless --path "%XIANG_MU%" --import > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
rem 批次26 门禁加固：--import 以编辑器模式收摊，退出时序竞态会偶发刷
rem 「ERROR: N RID allocations ... leaked at exit」/「N resources still in use at exit」
rem （2026-12-03 同命令 2 绿 2 红、泄漏恒为 31 份，gate24/25 时代均绿——纯引擎收摊噪声，
rem 与工程内容无关）。过滤这两类退出泄漏行，其余 ERROR（真实导入失败）照旧判红。
findstr /i /c:"ERROR" "%RI_ZHI%" | findstr /i /v /c:"leaked at exit" /c:"still in use at exit" >nul && goto shibai
type "%RI_ZHI%"

echo === [2/8] 账本纯逻辑 ce_zhang_ben ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_zhang_ben.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [3/8] 边界 ce_bian_jie ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_bian_jie.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [4/8] 数据校验 ce_shu_ju ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_shu_ju.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [5/8] 摇杆纯逻辑 ce_yao_gan ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_yao_gan.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [6/8] 咬击纯逻辑 ce_zhan_dou ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_zhan_dou.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [7/8] 局外解锁 ce_jie_suo ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_jie_suo.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [8/9] 判定集成 ce_panding（场景模式）===
rem 1600 帧：进化演出用例新增两处 1.7s 墙钟等待（白闪换装落地），960 帧预算不够
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_panding_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [9/10] 脱手与位移冒烟 ce_tuo_shou（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_tuo_shou_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [10/11] 进化判定区跟随 ce_pan_ding_qu（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pan_ding_qu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [11/12] 技能练习场 ce_lian_xi_chang（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_lian_xi_chang_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

rem 批次 22：ce_er_liao（饵料鱼可吃）步骤整删——饵料鱼层已整链移除，无可测对象。

echo === [13/13] 进化逼真演出 ce_jin_hua_bi_zhen（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_jin_hua_bi_zhen_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [14/14] 方向跟随 ce_fang_xiang（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_fang_xiang_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [15/15] 位移本体 ce_wei_yi（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wei_yi_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [16/16] 脱手瞄准 + 专属技时停 + 大招演出时间线 ce_miao_zhun（场景模式）===
rem quit-after 3600: 大招时间线（1.2 + 0.3 + 1 + 0.5 + 0.6 秒）加两个用例后正文约 2170 帧，留足余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_miao_zhun_chang_jing.tscn --quit-after 7200 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [17/18] 特效升级：HDR 白芯 / 顿帧反色闪 / 破碎消散 / 残影 / 折射波 / 余韵微粒 ce_te_xiao_sheng_ji（场景模式）===
rem quit-after 9000: 127 条特效逐条播到尾段 + 微震按墙钟采样 + 退出前停音频等释放，留足余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_te_xiao_sheng_ji_chang_jing.tscn --quit-after 120000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [18/18] 帮吃大招 ce_chi_huo_da_zhao（场景模式）===
rem quit-after 900: 6 条技能各开一场新玩家，靶鱼定住、计时手动驱动，余量充足
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_chi_huo_da_zhao_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [19/19] 真无限世界 ce_wu_xian_shi_jie（场景模式）===
rem quit-after 900: 五用例含多段 90 帧窗口等待（外海块生成/回收节拍），余量充足
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wu_xian_shi_jie_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [20/21] 机械船三次独立遭遇 ce_ji_xie_chuan_san_zao_yu（场景模式）===
rem quit-after 2400: 断言几百帧跑完；余帧留给测试结束时滞留的延迟释放对象
rem （900 截断会撞退出泄漏误报：ObjectDB 4-5 实例 + 2 资源仍在用）
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_ji_xie_chuan_san_zao_yu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [21/21] 帮吃 12 条技能可成长 ce_bang_chi_cheng_zhang ===
rem quit-after 360: 纯逻辑账本测试（吞食升档/共享档位/数值表/读档恢复），秒级
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_bang_chi_cheng_zhang.gd --quit-after 720 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [22/22] 闪白节流 ce_shan_bai_jie_liu（场景模式）===
rem quit-after 1800: 场景内自走断言 25 条（放电/极速窗口节流/普通吞照旧/重置口+鬼火接线）；批次 9 闪白 CD 1.5s 后四处 1.6s 墙钟等待共多占约 300 帧，900 不够收卷
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_shan_bai_jie_liu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [23/23] 阶梯质变 ce_zhi_bian（场景模式）===
rem quit-after 1200: 数据表 18 条 + 连吞连锁 7 条 + 质变行为 9 条 + 源码接线 15 条；五场玩家切换留余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_zhi_bian_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [24/24] 大招三拍演出 ce_yan_chu（场景模式）===
rem quit-after 900: 纯函数采样 + 余韵随 ts 行为断言 + 源码回归，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_yan_chu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [25/25] 批次3七条反馈 ce_wai_hai（场景模式）===
rem quit-after 900: 外海装饰确定性 + 闪白内置CD行为断言 + 六处源码钉死，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wai_hai_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [26/26] 位图增强层 ce_zeng_qiang（场景模式）===
rem quit-after 600: 8 键起层 + 生命周期等待（1.2s + 0.6s 墙钟）+ 源码接线钉死，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_zeng_qiang_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [27/27] 三选一刷新按钮 ce_shua_xin_an_niu（场景模式，批次 30）===
rem quit-after 900: 纯函数 + CunDang 两态推算 + 弹窗三实例实战断言，秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_shua_xin_an_niu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [28/28] 批次31 技能系统 ce_ji_neng_31（场景模式）===
rem quit-after 1200: 固定伤害/五类强化/池优先/卡面命名/充能顶满，6 场玩家切换留余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_ji_neng_31_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [29/29] 批次34 隐藏技与随机进化 ce_yin_cang_ji（场景模式）===
rem quit-after 6000: 40 轮抽卡统计 + 按钮实战多段 timer 等待；headless 不锁 60fps 但计时器按墙钟走，
rem 3600 在门禁连跑（机器热）时会中途截断于 E 组尾段缺 Results（2026-12-05 实测），提到 6000 留足余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_yin_cang_ji_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [30/30] 批次36 随机事件系统 ce_shi_jian（场景模式）===
rem quit-after 900: 调度纪律（600 秒快进模拟）+ 六事件效果/还原 + 宝箱/猎杀/毒雾/鱼潮断言；全程手动喂时间，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_shi_jian_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [31/31] 批次37 大王乌贼遭遇 ce_wu_zei（场景模式）===
rem quit-after 1200: 遭遇/互斥/三招含多段 0.6~0.8 秒墙钟等待（横扫预警+缠握节拍），余量充足
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wu_zei_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [32/32] 批次38 无尽模式 ce_wu_jin_chang_jing（场景模式）===
rem quit-after 2400: A~I 九组断言，D 组层间四段 2.15 秒 + F 组 1.4 秒墙钟等待（沉没/收口演出），
rem 引擎启动占帧后 1200 会中途掐断（2026-12-04 实测止于 D14 无 Results），2400 留足余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wu_jin_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [33/33] 批次39 珍珠经济与局外商店 ce_shang_dian（场景模式）===
rem quit-after 900: 纯函数/存档读写/掉落种子/购买封顶/开局加成/源码接线/页面UI，全程秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_shang_dian_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [34/34] 批次40 动态任务板+连击 ce_ren_wu_lian_ji（场景模式）===
rem quit-after 900: 连击窗口手动喂时/档位表/乘算组合/任务钩子推进/完成换新珍珠对平/源码接线，全程秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_ren_wu_lian_ji_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [35/35] 批次41 区域专属内容 ce_qu_yu_zhuan_shu（场景模式）===
rem quit-after 1200: A~G 七组 10156 条断言（数据表/抽鱼区域过滤/九房预置/特性抽测/珍珠矿/物件管理器/图鉴同步），
rem 纯逻辑夹具为主仅少量 process_frame 等待，秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_qu_yu_zhuan_shu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [36/36] 批次42 技能套装流派 ce_tao_zhuang（场景模式）===
rem quit-after 900: 分类映射完整/0~3件判定/控制时长+伤害+辅助+回血真实生效/换技能重算/卡面角标/源码接线，全程秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_tao_zhuang_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [37/37] 批次44 成就与图鉴长线闭环 ce_cheng_jiu（场景模式）===
rem quit-after 6000: A~F 六组 144 条断言（奖励表齐全/发放防重发/新成就可达成/海区集齐判定/矿+1与刷鱼×3统计/源码接线），
rem 吞噬 500 次与 8000 次抽样纯逻辑秒级，物管/抽鱼夹具少量节点搭建；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_cheng_jiu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [38/38] 批次45 珍珠商店扩品 ce_shang_dian_kuo_pin（场景模式）===
rem quit-after 6000: A~I 九组断言（扩品表/皮肤解锁切换/渲染自挂/囤票消耗/倾向统计/跳层起步/UI/源码接线），
rem 皮肤渲染玩家夹具实例化 Yu 两次 + 弹窗实战 _kai_shi，少量帧等待；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_shang_dian_kuo_pin_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [39/39] 批次46 每日挑战 ce_mei_ri_tiao_zhan_chang_jing（场景模式）===
rem quit-after 6000: A~H 八组断言（种子同日恒定跨日变化/词缀确定性抽取/11 条词缀数值与行为断言/
rem 倒计时结算/首通+重复+最高分+落盘重读/结算页挑战 UI/源码接线）；珍珠雨行为级搜索上限 500 种子，秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_mei_ri_tiao_zhan_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [40/40] 批次47 深渊利维坦 ce_li_wei_tan_chang_jing（场景模式）===
rem quit-after 900: A~I 九组断言（遭遇条件 Lv.25/无尽≥8 层+每日挑战隔离/巡猎激活时序/互斥双向/
rem 本体数值/三阶段战 P1 冲撞 P2 召唤+尾扫 P3 狂暴+涡流/控制韧性 0.5/击杀奖励+无伤加成+成就防重发/
rem 脱战 3 秒+玩家死亡消退口径/源码钉死）；存档走临时路径
rem batch47: leak-exit under chcp 65001 after back-to-back godot runs in one console
rem flips the exit code to 1 (output byte-identical, console artifact). A fresh console
rem via start /wait restores exit 0; verified by the case grid on 2026-12-09.
rem Strict checks kept below (non-leak ERROR lines / missing Results still red).
start "" /wait /min cmd /c ""%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_li_wei_tan_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1"
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" | findstr /i /v /c:"leaked at exit" /c:"still in use at exit" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [41/41] 批次48 无尽 boss 层 ce_wu_jin_boss_ceng_chang_jing（场景模式）===
rem quit-after 6000: A~I 九组 83 条断言（映射表/强制触发无视等级门槛/血量缩放/猎杀舰层并存/
rem 调度挂起恢复/击杀奖励×1.5/脱战与死亡同层重触发/普通局隔离/源码钉死）；沉船链两段 2.15 秒 + 死亡收口 1.4 秒墙钟等待；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wu_jin_boss_ceng_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [42/42] 批次50 主界面分件拼装 ce_zhu_jie_mian_chang_jing（场景模式）===
rem quit-after 6000: 背景替换/氛围层 15 件（4 鱼+4 NPC+6 小件+主角）/标题 Logo/按钮三态帧切分/
rem 每日弹层九宫格/设置面板结构复刻/旧门禁源码钉死，含 0.7 秒墙钟动画采样，秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_zhu_jie_mian_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [43/43] 批次53 商店经济复盘 jing_ji_fu_pan_test（场景模式）===
rem quit-after 900: 产出常数/价格表不变式/回本曲线纯算断言，秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/jing_ji_fu_pan_test.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [44/45] 批次54 区域精英巢 jing_ying_chao_test（场景模式）===
rem quit-after 3600: A~G 七组 505 条断言（巢配置/强化参数区间/掉落冷却/同区唯一/旧档兼容/
rem 成就发放/成就页+图鉴渲染徽标），纯逻辑夹具为主，图鉴实例化少量帧等待；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/jing_ying_chao_test.tscn --quit-after 3600 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [45/46] 批次56 UI 文案生物名一致性 wen_an_yi_zhi_test（场景模式）===
rem quit-after 12000: A~D 四组（实体表动态对账/任务与词缀文案生物名全名一致/boss 门槛对齐+抽取过滤行为/
rem 主界面氛围层贴图全存在），纯逻辑秒级；存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/wen_an_yi_zhi_test.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [46/46] 批次64 Boss 韧性通道 ce_ren_xing_tong_dao（场景模式）===
rem quit-after 900: A~H 八组 60 条断言（接入口径/积攒与三态循环/通道只认玩家伤害/
rem 击杀路径与珍珠/模拟战 TTK 45~95s（批次 68 霸体无减伤，区间放宽）/无尽层接线/源码钉死），模拟战手动喂拍秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_ren_xing_tong_dao.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [47/47] 批次66 图鉴珍珠奖励 ce_tu_jian_jiang_li（场景模式）===
rem quit-after 12000: A~H 八组 79 条断言（奖励表齐全与档位递增/首收录按档发奖/重复收录不重发/
rem 旧档兼容不回溯/清档重领/珍珠计数联动+跨局不重发/UI 可领已领文案/源码接线），存档走临时路径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_tu_jian_jiang_li.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [48/48] 批次68 玩家实测反馈修复包 ce_pi_ci68（场景模式）===
rem quit-after 12000: A~E 五组（击杀者记录+结算页实战/边界放宽行为断言/视野体型口径/开局发育保护抽样/源码钉死），
rem JieSuan 场景实例化两帧等待；存档不走盘（账本用独立实例）。12000 对齐批次66 口径（1200 帧不够强杀会 RID 泄漏判红）
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci68_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [49/49] 批次69 玩家实测反馈修复包 ce_pi_ci69（场景模式）===
rem quit-after 12000: A 任务可达性（在场过滤行为断言+调度接线钉死）/ B 图鉴深海异物页渲染 / C 随机进化面板入口
rem （双弹窗共享计数结算，含 5.4 秒演出收口等待）；RenWuBan 为 autoload 真实例，张本 chong_zhi 隔离，图鉴还原不落档。
rem 12000 对齐批次 68 口径（帧数不够强杀会 RID 泄漏判红）
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci69_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [50/50] 批次71A 放电对机械船链路 ce_dian_ji_qi_chuan（场景模式）===
rem quit-after 12000: 玩家+机械船夹具帧等待 + 收卷音频等待；对齐邻近场景步口径（12000 截断保险）
rem 断言：船端满条失控触发（jia_dian_ma 双参签名兼容，批次 71A 热修①）
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_dian_ji_qi_chuan_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [51/51] 批次71 玩家自产序列帧美术接入 ce_pi_ci71_meishu（场景模式）===
rem quit-after 12000: A 14 鱼种 SpriteFrames（帧数/尺寸/10fps 循环/AtlasTexture 切帧落位/yuzhong 接线）/
rem B boss 换自有 8 帧（不借旗鱼帧，运行断言+源码钉死）+ 5 特效注册可播（切帧首帧渲染无错，只注册不接线）/
rem C 图鉴 14 卡 dong_hua 首帧口径 + 鱼页 23 卡实例化渲染；12000 对齐邻近场景步口径
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci71_meishu.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [52/52] 批次73 全技能×全目标释放矩阵 ce_ji_neng_ju_zhen（场景模式）===
rem quit-after 90000: 44 skills x 3 target classes (yu/boss/ji_qi_chuan) = 132 cells + se_ceng section.
rem per cell: 0.15s pre + 0.15~2.8s cast wait + cleanup; wall clock ~150 seconds total + se_ceng
rem holds now track skill durations (batch 74: qi_dian 3s / wan_yu 8s / shi_zhi 4s), +~10s wall.
rem run9 lesson: 12000 frames truncated mid-matrix (no Results line); 60000 was sized for the old
rem fixed 0.9s hold; 90000 covers the extended color section with margin.
rem ASCII-only comment: cmd reads bat in fixed-size byte blocks under chcp 65001, a multi-byte
rem UTF-8 char straddling the block boundary garbles the line and cmd runs the leftover fragment
rem (2026-12-08 observed: 'boss' is not recognized). Old Chinese rem lines survive by byte luck.
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_ji_neng_ju_zhen.tscn --quit-after 90000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [53/53] Batch75 live-run regression ce_pi_ci75_hui_gui (scene mode) ===
rem quit-after 12000: Z real-run section boots Main.tscn and simulates swim/swallow/cast,
rem camera follow, then A~L chains: killer record, map bounds, boss stamina, camera zoom,
rem first-60s spawn gating, task-board arrows, shared random-evolve counter, tu_jian pages,
rem discharge vs machine ship, practice snapshot, migration 4 waves, economy roundtrip.
rem Wall clock ~40s total, fits 12000 frames with margin; matches nearby scene steps.
rem ASCII-only rem per the [52/52] lesson (cmd block boundary garbles multi-byte UTF-8).
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci75_hui_gui.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [54/54] Batch76 fish-cull regression ce_pi_ci76_cai_yu (scene mode) ===
rem quit-after 12000: A culled-fish removed from spawn pool / tu_jian / region tables /
rem B old-save compat (stale ids tolerated), C kept-fish behaviors (qun_you squad, du_ci
rem reflect, ability mounts), D tide/migration/boss refs intact, E elite-nest alignment.
rem Pure-logic fixtures + 2 short process_frame waits, seconds only; temp save path.
rem ASCII-only rem per the [52/52] lesson (cmd block boundary garbles multi-byte UTF-8).
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci76_cai_yu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [55/55] Batch77 machine-ship feedback ce_pi_ci77_ji_qi_chuan (scene mode) ===
rem quit-after 12000: A section builds a ship fixture and feeds _process manually with
rem fixed delta (deterministic): after-cast and close-approach feeds must keep the gap
rem within cruise standoff, no 620 retreat. B section boots Main.tscn, injects a ship,
rem parks it at strafe extremes, bites it, and asserts camera zoom stays at the
rem player-size-only value with the midpoint focus intact. Wall clock ~15s, temp save path.
rem ASCII-only rem per the [52/52] lesson (cmd block boundary garbles multi-byte UTF-8).
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci77_ji_qi_chuan_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo === [56/56] Batch78 light-fish cull ce_pi_ci78_cai_yu (scene mode) ===
rem quit-after 12000: A six light regional fish removed from spawn pool / tu_jian /
rem region tables / reward table (tres kept on disk, no dangling card refs).
rem B old-save compat: stale ids tolerated, empty zones never grant, stale kill
rem records not counted, grant port silently rejects culled ids.
rem C elite nests only for table zones (4 nests, spawnable, killable, cooldown,
rem respawn, position drift-free). D migration / boss / ability refs intact.
rem E kept-fish behaviors (du_ci reflect, mang_yan awareness). F counts pinned
rem (pool 12 / cards 16 / rewards 15 / region fish 5 / nests 4).
rem ASCII-only rem per the [52/52] lesson (cmd block boundary garbles multi-byte UTF-8).
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pi_ci78_cai_yu_chang_jing.tscn --quit-after 12000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo.
echo ========== 全绿：可以交付 ==========
exit /b 0
:shibai
echo.
echo ===== 这一步红了（退出码非 0 / 输出含 ERROR / 缺 Results），完整输出： =====
type "%RI_ZHI%"
echo.
echo ========== 有红：禁止交付 ==========
exit /b 1
