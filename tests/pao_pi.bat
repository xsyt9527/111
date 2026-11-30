@echo off
chcp 65001 >nul
rem Test gate (lesson 9 step-04): run every test before delivery
rem Exit 0 = all green; 1 = something failed
rem   (1) any step exit code != 0 -> red (failed assertions)
rem   (2) output contains ERROR (includes SCRIPT ERROR) -> red
rem   (3) a test step printed no "Results:" line -> red (scene did not run)
rem [8/8] quit-after 960: 收卷闭包链要等结算音开播再掐，掐完还有 0.3 秒墙钟释放等待

set GODOT=D:\001\Godot_v4.7.2-stable_win64.exe
set XIANG_MU=D:\新游戏001
set RI_ZHI=%TEMP%\pao_pi.log

echo === [1/8] 导入 --import ===
"%GODOT%" --headless --path "%XIANG_MU%" --import > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
type "%RI_ZHI%"

echo === [2/8] 账本纯逻辑 ce_zhang_ben ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_zhang_ben.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [3/8] 边界 ce_bian_jie ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_bian_jie.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [4/8] 数据校验 ce_shu_ju ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_shu_ju.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [5/8] 摇杆纯逻辑 ce_yao_gan ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_yao_gan.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [6/8] 咬击纯逻辑 ce_zhan_dou ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_zhan_dou.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [7/8] 局外解锁 ce_jie_suo ===
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_jie_suo.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [8/9] 判定集成 ce_panding（场景模式）===
rem 1600 帧：进化演出用例新增两处 1.7s 墙钟等待（白闪换装落地），960 帧预算不够
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_panding_chang_jing.tscn --quit-after 2400 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [9/10] 脱手与位移冒烟 ce_tuo_shou（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_tuo_shou_chang_jing.tscn --quit-after 1200 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [10/11] 进化判定区跟随 ce_pan_ding_qu（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_pan_ding_qu_chang_jing.tscn --quit-after 600 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [11/12] 技能练习场 ce_lian_xi_chang（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_lian_xi_chang_chang_jing.tscn --quit-after 1200 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [12/12] 饵料鱼可吃 ce_er_liao（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_er_liao_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [13/13] 进化逼真演出 ce_jin_hua_bi_zhen（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_jin_hua_bi_zhen_chang_jing.tscn --quit-after 1800 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [14/14] 方向跟随 ce_fang_xiang（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_fang_xiang_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [15/15] 位移本体 ce_wei_yi（场景模式）===
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wei_yi_chang_jing.tscn --quit-after 2400 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

echo === [16/16] 脱手瞄准 + 专属技时停 + 大招演出时间线 ce_miao_zhun（场景模式）===
rem quit-after 3600: 大招时间线（1.2 + 0.3 + 1 + 0.5 + 0.6 秒）加两个用例后正文约 2170 帧，留足余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_miao_zhun_chang_jing.tscn --quit-after 3600 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [17/18] 特效升级：HDR 白芯 / 顿帧反色闪 / 破碎消散 / 残影 / 折射波 / 余韵微粒 ce_te_xiao_sheng_ji（场景模式）===
rem quit-after 9000: 127 条特效逐条播到尾段 + 微震按墙钟采样 + 退出前停音频等释放，留足余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_te_xiao_sheng_ji_chang_jing.tscn --quit-after 9000 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [18/18] 帮吃大招 ce_chi_huo_da_zhao（场景模式）===
rem quit-after 900: 6 条技能各开一场新玩家，靶鱼定住、计时手动驱动，余量充足
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_chi_huo_da_zhao_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [19/19] 真无限世界 ce_wu_xian_shi_jie（场景模式）===
rem quit-after 900: 五用例含多段 90 帧窗口等待（外海块生成/回收节拍），余量充足
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wu_xian_shi_jie_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [20/21] 机械船三次独立遭遇 ce_ji_xie_chuan_san_zao_yu（场景模式）===
rem quit-after 2400: 断言几百帧跑完；余帧留给测试结束时滞留的延迟释放对象
rem （900 截断会撞退出泄漏误报：ObjectDB 4-5 实例 + 2 资源仍在用）
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_ji_xie_chuan_san_zao_yu_chang_jing.tscn --quit-after 2400 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [21/21] 帮吃 12 条技能可成长 ce_bang_chi_cheng_zhang ===
rem quit-after 360: 纯逻辑账本测试（吞食升档/共享档位/数值表/读档恢复），秒级
"%GODOT%" --headless --path "%XIANG_MU%" --script tests/ce_bang_chi_cheng_zhang.gd --quit-after 360 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [22/22] 闪白节流 ce_shan_bai_jie_liu（场景模式）===
rem quit-after 900: 场景内自走断言 25 条（放电/极速窗口节流/普通吞照旧/重置口+鬼火接线）
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_shan_bai_jie_liu_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [23/23] 阶梯质变 ce_zhi_bian（场景模式）===
rem quit-after 1200: 数据表 18 条 + 连吞连锁 7 条 + 质变行为 9 条 + 源码接线 15 条；五场玩家切换留余量
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_zhi_bian_chang_jing.tscn --quit-after 1200 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [24/24] 大招三拍演出 ce_yan_chu（场景模式）===
rem quit-after 900: 纯函数采样 + 余韵随 ts 行为断言 + 源码回归，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_yan_chu_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [25/25] 批次3七条反馈 ce_wai_hai（场景模式）===
rem quit-after 900: 外海装饰确定性 + 闪白内置CD行为断言 + 六处源码钉死，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_wai_hai_chang_jing.tscn --quit-after 900 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
echo === [26/26] 位图增强层 ce_zeng_qiang（场景模式）===
rem quit-after 600: 8 键起层 + 生命周期等待（1.2s + 0.6s 墙钟）+ 源码接线钉死，秒级
"%GODOT%" --headless --path "%XIANG_MU%" res://tests/ce_zeng_qiang_chang_jing.tscn --quit-after 600 > "%RI_ZHI%" 2>&1
if %errorlevel% neq 0 goto shibai
findstr /i /c:"ERROR" "%RI_ZHI%" >nul && goto shibai
findstr /c:"Results:" "%RI_ZHI%" >nul || goto shibai
type "%RI_ZHI%"

del "%RI_ZHI%" >nul 2>&1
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
