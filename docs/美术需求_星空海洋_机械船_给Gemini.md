# 美术需求 · 星空海洋 + 机械船三形态（给 Gemini 出图）

> 交接说明：本文件写给 Gemini（生图）出美术素材。每项资产 = 用途 / 落盘路径 / 可直接复制的 prompt / 负面提示 / 验收标准。
> 流程：Gemini 出大图 → 人工像素清理（对齐网格、删多余细节）→ 按路径落盘 → 程序导入（Godot 自动 .import）。
> 2026-11-30 由批次 3 交付后讨论引出：用户想「全部地图换成星空，无限出去更真」。

---

## 0. 项目美术基线（出图前必读）

- 引擎 Godot 4.x，**2D 侧视海底世界**：玩家是鱼，水平朝右为正向，程序用 flip_h 翻转朝左。所有船/大生物一律**朝右**画。
- 风格铁律：**像素艺术（pixel art），硬边，无模糊，无平滑渐变光晕**；色板受限（每张图 ≤ 24 色）；深色底 + 少量高亮发光色点睛（现有海图就是「蓝黑底 + 青绿发光」这套）。
- 鱼类基准：单帧画布约 240×112（内容约 181×108）；大型 Boss/船可放大到 2~3 倍画布。
- 现有机械船：`assets/sucai/ji_qi_chuan/ji_qi_chuan.png`（351×228，侧视拖网渔船改的机械船，深蓝船身 + 红底 + 黄色吊臂），4 帧动画拼 `ji_qi_chuan_4zhen.png`（1536×312，帧宽 384）。
- 现有九宫海图：`assets/sucai/shenhai_beijing/beijing_3x3.webp`（3×3 拼合，每格方形出图，程序压到 1376×768/格）：深海遗迹风——蓝黑底、青绿发光珊瑚/水晶/沉船/遗迹、顶部光柱。
- 出图尺寸：Gemini 出 1024×1024（背景/整图）或 1536×1024（横幅船体），程序再缩；**透明底**用 PNG，**整图**落 webp/png 均可。
- 命名规范：全小写拼音下划线，与现有目录一致。

---

## 1. 星空海洋

### 1.1 方案取舍（先定方向再出图）

| 方案 | 内容 | 优点 | 代价 |
|---|---|---|---|
| **A 全量星空** | 九宫背景整张重绘成「星空夜海」，外海同步星空化 | 视觉统一，「整片海 = 宇宙」的浪漫感最强 | 祖海新手区可读性下降（亮珊瑚/遗迹的导航参照没了），工作量 9 格全重绘 |
| **B 渐进星空（推荐）** | 祖海九宫**保留现图**；外海随环数渐暗层里混入星空（星点/星尘/发光浮游），越远越像深空 | 新手区亮度不变；「越游越深 → 像驶入太空」的层次感更贴「无限出去更真」的初衷；工作量只有外海件 | 需要 shader/代码把星空层挂进渐暗层（程序侧半天） |

两套 prompt 都给，选哪个方案出哪套。**推荐 B**：玩家在祖海学基础，游出去才见到星空，「深海的尽头是宇宙」才有递进感；且 A 方案九宫重绘要 9 张风格高度一致的图，Gemini 一次出齐容易跑色。

### 1.2 方案 A：九宫星空夜海背景（9 张）

落盘：`assets/sucai/shenhai_beijing/xingkong_3x3/`（ge_1.png ~ ge_9.png，对应左上→右下）

布局沿用现九宫的职能：1 沉船谷、2 珊瑚坡、3 遗迹塔、4 水晶洞、5 中央遗迹（出生点格）、6 沉柱林、7 宝藏沉船、8 水晶双洞、9 遗迹门。星空版 = 同布局职能，把「海水+光柱」换成「深海夜色 + 星点/星云」，发光物从青绿珊瑚换成星空色（青金/紫/暖白）。

prompt 模板（每格替换「主体描述」）：

```text
2D side-view underwater deep-sea background, pixel art, hard edges, limited palette of 20 colors, night-ocean starfield theme: near-black deep blue base (#050a14 to #0a1524), tiny glowing stars scattered like an underwater galaxy, faint dithered nebula clouds in teal (#1ec8b4) and violet (#7a4fd0), occasional warm-white star glints (4-point cross sparkles), silhouette rock formations and sunken ruins in dark navy, small glowing jellyfish drifting like distant galaxies, a few rising air bubbles, no sun rays, no bright daylight, moody, mysterious, high contrast between dark base and sparse glow points, clean pixel clusters, no anti-aliasing, no blur, no smooth gradients. 主体描述：{per-cell}
```

每格主体描述：
1. `a sunken wooden shipwreck silhouette on the seabed, ribs broken, faint violet glow inside the hull`
2. `a sloping reef of dark coral silhouettes with tiny star-like glowing polyps`
3. `a tall ruined stone tower half-covered in glowing teal star-moss`
4. `a crystal cave with starlight-blue crystals instead of green`
5. `a grand submerged temple gate at center, faint constellation patterns carved and glowing on the stone`
6. `rows of broken stone columns receding into darkness, star dust drifting between them`
7. `a treasure shipwreck, gold glinting like tiny stars, purple crystals nearby`
8. `two cave openings side by side framed by starlight crystals`
9. `an ancient sealed metal-wood gate with glowing star constellation runes`

负面提示（每张都加）：`no daylight, no sunbeams, no blur, no smooth gradient, no anti-aliasing, no text, no watermark, no character, no fish, no UI`

验收：每格四边内容能和相邻格自然衔接（拼成 3×3 不出硬缝）；主色不偏紫红（保持蓝黑基调，紫只做点缀）；发光点密度稀疏（每格 30~80 个亮点），别做成纯星空照片。

### 1.3 方案 B：外海星空件（4 张 + 1 组）

B 方案不动九宫，只做外海。程序侧已有一层 `vfx_wai_hai.gd`（岩石/沙斑/海草装饰，z=-15）和渐暗层 shader（z=3，到 6400px 全暗 0.5）——星空件就是给这两层换皮/加料。

**B-1 无缝星空底盘平铺图**
落盘：`assets/sucai/shenhai_beijing/waihai_xingkong_dipan.png`（512×512，四边无缝）

```text
seamless tileable texture, 2D pixel art, deep-space night ocean floor, near-black blue base (#060b16), very sparse tiny star specks (1-2px, cool white and pale teal #9fe8ff, about 15 per tile), extremely subtle dithered dark nebula patches, no large objects, no outline, uniform density on all four edges so the tile repeats seamlessly, hard pixel edges, no blur, no gradient
```

负面：`no visible seams, no large rocks, no creatures, no blur, no smooth gradient, no text`
验收：四边 2px 内密度连续；程序平铺 4×4 检查无重复感。

**B-2 星骸岩（替换现岩石装饰，3 张一套）**
落盘：`assets/sucai/shenhai_zhuangshi/xinghai_yan_1/2/3.png`（透明底，内容约 220×140）

```text
2D side-view pixel art sprite, transparent background, a dark sunken rock formation shaped like a broken meteorite fragment, deep navy body (#0d1626) with hard-edged rim light of pale starlight (#bfe8ff) on top edges, small glowing star crystals (teal #1ec8b4 and violet #7a4fd0) embedded in cracks, a few tiny star specks floating around it, hard pixel clusters, limited palette, no anti-aliasing, no blur, no gradient
```

验收：轮廓剪影读得出「陨石/星骸」而不是普通礁石；发光晶 ≤ 5 处；透明底干净无半透明噪边。

**B-3 星尘斑（替换沙斑）**
落盘：`assets/sucai/shenhai_zhuangshi/xingchen_ban.png`（透明底，约 200×80）

```text
2D pixel art sprite, transparent background, an elongated patch of glowing star dust resting on the seabed, sparse 1-2px specks in pale gold (#ffe9a8) and pale teal, density fading toward both ends, hard pixel edges, extremely sparse and subtle, no outline shape, no blur
```

验收：整体亮度低于海图发光珊瑚，只是「地上落了层星尘」的暗示。

**B-4 星草（替换海草）**
落盘：`assets/sucai/shenhai_zhuangshi/xingcao.png`（透明底，约 90×120）

```text
2D side-view pixel art sprite, transparent background, a small cluster of dark deep-sea whip corals swaying upward, near-black navy stems with tiny glowing star tips (cool white, 2px cross sparkle at each tip, 5-7 tips total), hard pixel clusters, limited palette, no blur, no gradient
```

验收：整体剪影和现海草一致（程序只换贴图不改代码）；发光只在顶端 2px。

**B-5 发光浮游星尘粒子（程序用小贴图，1 组 4 帧）**
落盘：`assets/sucai/texiao/fuyou_xingchen_4zhen.png`（4 帧横排，每帧 16×16）

```text
4-frame horizontal sprite sheet, each frame 16x16, transparent background, pixel art tiny glowing plankton like a miniature star, frames show a 2px bright core with a 4-point cross sparkle twinkling (frames differ only in sparkle arm length and brightness), cool white core with pale teal fringe, hard pixels, no blur, no glow gradient
```

验收：四帧仅微差（程序做闪烁循环）；单帧独占 16×16，帧间留白不串。

### 1.4 程序接入（不归 Gemini，记录口径）

- 渐暗层 shader 加星点层：按到祖海中心距离淡入（2600px 起显，6400px 全显），星点用 B-5 帧循环 + 确定性 hash 排布（沿用 `vfx_yan_chu` 的 hash01 口径，禁 randi/randf）。
- `vfx_wai_hai.gd` 装饰类型映射：岩石→B-2、沙斑→B-3、海草→B-4；同一套生成逻辑，只换绘制调用。
- A 方案若选中：九宫背景整体替换 webp，格子路径表更新，代码零改动（背景图是贴图引用）。

---

## 2. 机械船三形态

### 2.1 通用规格（三艘统一）

- 视角/朝向：2D 侧视，**朝右**（程序 flip_h 转向），风格对齐现有 `ji_qi_chuan.png`（351×228）。
- 单帧画布：**约 512×320**（内容 ≥ 420×260，透明底 PNG）——三艘都要比现船大一号（Boss 感）。
- 动画帧：每艘交付
  1. 单帧待机图（`xxx.png`）；
  2. 4 帧横排拼图（`xxx_4zhen.png`，总画布 2048×512，帧宽 512）：呼吸/待机微动 2 帧 + 开火前摇 1 帧 + 受击缩 1 帧（受击白闪程序用 shader 做，帧只画「挤压」姿态）；
  3. 武器模块**分层 PNG**（船体不含武器，武器单独一张，便于程序挂点开火）。
- 部件分层：`xxx_chuanti.png`（船体）、`xxx_wuqi.png`（武器模块，注明枪口/发射口在图内的像素坐标）。
- 沉没：程序做下沉 + 气泡 + 倾斜旋转，不需要沉没帧。
- 主题色（程序 `ti_se()` 会染色特效，船体本色也按此走）：
  - 鱼叉船 = 钢青 `#3e6e8e`
  - 渔网机械船 = 琥珀 `#d08a2e`
  - 导弹战舰 = 猩红 `#b03a3a`

### 2.2 一号 · 鱼叉船（钢青，血 400，Lv.5 遭遇）

定位：最小的船，捕鲸/拖网渔船改装，廉价、锈蚀、补丁感；招式 = 探照灯扫描 + 鱼叉齐射。

部件清单：船首**鱼叉炮**（挂点 = 炮口，发射鱼叉）、桅杆瞭望斗、**探照灯**（挂点 = 灯罩，扫描光锥程序画）、烟囱、船尾绞盘。

prompt（船体）：

```text
2D side-view pixel art sprite, transparent background, facing right, a rusted whaling trawler converted into a small mechanized gunboat, steel-blue hull (#3e6e8e) with rust patches and welded repair plates, red-brown lower hull, a short smokestack with faint smoke, a crow's nest mast, a winch at the stern, riveted metal plating, hard pixel clusters, limited palette of 18 colors, industrial dieselpunk, moody deep-sea lighting, no blur, no anti-aliasing, no gradient
```

prompt（武器模块：鱼叉炮）：

```text
2D side-view pixel art sprite, transparent background, a front-mounted harpoon cannon for a ship, steel-blue metal (#3e6e8e) with brass fittings, a long harpoon loaded and pointing right, visible bolt mechanism and rope feed, hard pixel clusters, limited palette, no blur
```

负面（通用）：`no background, no water, no blur, no anti-aliasing, no smooth gradient, no text, no watermark, no fish, no human`
验收：整体剪影与现船同族（渔船轮廓）；锈蚀补丁 ≤ 4 处；鱼叉炮可独立抠出且炮口朝右水平线。

### 2.3 二号 · 渔网机械船（琥珀，血 550，Lv.10 遭遇）

定位：工业母舰，横向更宽、更笨重；招式 = 船锚横扫 + 渔网（预判落网 → 收网）。

部件清单：**船首液压吊臂**（挂锚，横扫动画程序转）、船腹**网筒/绞盘**（挂点 = 网口，收网特效程序画）、加强撞角、双烟囱、货舱口。

prompt（船体）：

```text
2D side-view pixel art sprite, transparent background, facing right, a wide industrial factory trawler turned heavy mechanized ship, amber-orange hull (#d08a2e) with dark steel plating and hazard stripes, bulky rounded bow with a reinforced ram, twin smokestacks, cargo hold hatch amidships, heavy rivets and pipes, diesel-punk fishing industry look, hard pixel clusters, limited palette of 20 colors, no blur, no anti-aliasing, no gradient
```

prompt（武器模块：锚吊臂 + 网筒）：

```text
2D side-view pixel art sprite, transparent background, two separate ship modules on one sheet with clear spacing: (1) a forward hydraulic crane arm holding a heavy ship anchor, amber metal with dark joints; (2) a cylindrical net drum winch with netting wound around it, rope details, both in amber-orange (#d08a2e) steel style, hard pixel clusters, no blur
```

验收：船宽明显大于一号（1.2 倍以上）；网筒能单独抠出；锚在吊臂末端便于程序旋转横扫。

### 2.4 三号 · 导弹战舰（猩红，血 700，Lv.15 遭遇）

定位：最终 Boss 船，军用驱逐舰拉长 silhouette，压迫感最强；招式 = 深水炸弹 + 追踪导弹（逐枚 3 发）。

部件清单：**VLS 导弹舱**（甲板方格阵，挂点 = 每个舱口）、深水炸弹投放轨（船尾，挂点 = 投放口）、雷达桅杆、舰桥、鱼雷管装饰。

prompt（船体）：

```text
2D side-view pixel art sprite, transparent background, facing right, a long military destroyer converted for deep-sea hunting, crimson hull (#b03a3a) with dark grey superstructure, sharp angular bow cutting right, boxy vertical missile launch cells on the deck, tall radar mast, enclosed bridge, depth-charge release rails at the stern, naval warship silhouette, menacing, hard pixel clusters, limited palette of 20 colors, no blur, no anti-aliasing, no gradient
```

prompt（武器模块：导弹舱 + 深弹轨）：

```text
2D side-view pixel art sprite, transparent background, two separate warship weapon modules on one sheet with clear spacing: (1) a vertical launch system block of 4 missile cells, one cell open with a missile tip visible, crimson and dark grey metal; (2) a stern depth-charge release rail with two cylindrical charges loaded, both matching crimson warship style, hard pixel clusters, no blur
```

验收：船长明显大于二号（1.15 倍以上）；导弹舱 4 格等距（程序逐格发射）；整体不出现现代写实细节（保持像素概括）。

### 2.5 命名与落盘汇总

```
assets/sucai/ji_qi_chuan/
  yu_cha_chuan.png            # 一号单帧
  yu_cha_chuan_4zhen.png      # 一号 4 帧（2048×512）
  yu_cha_chuan_chuanti.png    # 一号船体（分层）
  yu_cha_chuan_wuqi.png       # 一号鱼叉炮（分层）
  wang_ji_xie_chuan.png / _4zhen / _chuanti / _wuqi     # 二号（锚吊臂+网筒）
  dao_dan_zhan_jian.png / _4zhen / _chuanti / _wuqi     # 三号（VLS+深弹轨）
```

（现 `ji_qi_chuan.png` 保留：可改用作背景杂兵船 / 教学演出，不删。）

---

## 3. 交付验收通用 Checklist

1. 透明底无杂边（放大 8 倍检查边缘无半透明噪点）。
2. 像素对齐：所有横竖线落在 1px 网格上，无 0.5px 半像素。
3. 色板 ≤ 24 色；高光色只用于发光点/棱线，不整片铺。
4. 侧视构图、朝右；重心稳（船体水线在画布下 1/3）。
5. 三艘船同放一屏风格统一（同描边粗细、同铆钉密度、同窗户形状语言）。
6. 文件按 §2.5 命名落盘，程序零重命名接入。
