# TASK-032 验证报告

- 验证日期：2026-11-26

## 一、pixelfx 侧（库）

- `node tools/check.mjs`：18 个新写特效 **18 pass / 0 fail**（4 个仅剩 1~6px 画面边缘 gl 警告，可接受）
- 全部新写特效走「参考库内同类 → 渲染 → 判 → 改」循环，至少两轮（画布/尺寸/颜色问题均已修）
- 复用 id 均实测 `--no-actor` 渲染成功（arcane-missiles、force-field、shield-block 等）

## 二、烘焙

- `hong_bei_texiao_v2.py`：114/114 套成功，8.06MB
- manifest 与 `te_xiao_ku_zi_yuan.gd` 条目数一致（114 = 114）
- 孤儿键 `tao_tie/lie_kou/she_hun` 在 scripts/、manifest、资源目录、资源表均无残留

## 三、Godot 测试（八步门禁）

| 测试 | 结果 |
|---|---|
| ce_shu_ju（含新增 BEI_DONG_KU/图鉴键断言） | 2204 passed, 0 failed |
| ce_panding（场景模式） | 1563 passed, 0 failed |
| ce_zhang_ben | 249 passed, 0 failed |
| ce_jie_suo | 140 passed, 0 failed |
| ce_ying_yang | 55 passed, 0 failed |
| ce_bian_jie | 25 passed, 0 failed |
| ce_zhan_dou | 20 passed, 0 failed |
| ce_ying_yang_yun_xing（场景） | 11 passed, 0 failed |
| ce_yao_gan | 8 passed, 0 failed |
| **合计** | **4275 passed, 0 failed** |

## 四、验收截图

- 窗口模式运行 `tools/texiao/yan_shou_jietu_032.gd`：38 张（6 主动 + 32 被动），全部非空白
- 汇总：`tools/texiao/jietu_032_huizong.png`（4 列 × 10 行，含键名标注）
- 备注：本轮视觉模型不可用，截图供用户人工验收；结构性问题（空白/错位/资源缺失）已用脚本断言排除
