# 全部战斗地图 · 场景与行动说明

打开本目录 `index.html`。页面参照「角色重绘 · 全动作对照」的深色分组、筛选与双栏展示方式，整理当前五章全部40张独立战斗地图：31场主线、9场支线。第一至五章分别为7、8、8、10、7张；序章无战斗，不另计。

## 使用

- 按章节、队伍、主支线筛选，或搜索编号、地点、任务。左右方向键切换当前筛选内的地图。
- 左栏显示无人物遮挡的初始场景全景，右栏可切换部署、交互、首领／敌军、剧情友军、预定援军、坐标和步兵通行。
- 点击地块固定说明；选择交互卡片定位可操作格。G切换网格，Esc清除选点。原生1×与放大2×保留完整图像，可在视图内滚动。
- 展开下方说明查看胜负条件、道路与建筑、初始兵力、剧情、战后去向和固定补给。目录卡片可直接切换地图。
- 页面使用本地脚本与图片，无需服务器或网络。下载压缩包解压后打开 `index.html`；“角色动作对照页”和“本轮前后对照与实机复查”是项目内的参考链接，需要原项目目录，地图展示自身不依赖它。

## 图像与规则口径

场景由当前Godot地图绘制方法导出，调用现行图块、自然物和完整建筑素材，包括第五章低饱和修订；这是初始场景全景，不是逐关实际出阵的试玩截图。人物由可关闭的战术标记表示，未改动人物待机、移动或战斗动画。

每格原生16像素，外围各留32像素背景。坐标从地图左上角(0,0)开始，外围不属于地图。图像保留原生完整尺寸，PNG无损压缩，WebP目录缩略图使用无损编码。

地形名、回避、三类移动费用、初始任务提示与出口来自引擎读取结果。步兵／骑兵／飞行采用士兵、骑士、飞马三类规则进行对照，通行图不包含当前人物移动力、占位或敌方威胁，不代表可达范围。建筑操作优先采用配置的指定门前格，无指定时才按站格／邻接规则。守井按站位守护解释。

部署标注为候选格，不承诺实际出阵人数或名册。剧情友军独立列出。援军口是预定位置，实际触发与落点受回合、空位与剧情状态影响。召唤、开门、船车移动、撤离、记录损失与战后分支等动态状态，以游戏实际流程为准；此页不模拟战斗。标记重叠时合并显示，点击可查看同格的全部对象。

## 文件与更新

- `images/`：40张完整场景PNG。
- `thumbnails/`：40张目录缩略图。
- `maps-data.js`：离线说明、网格和标注。
- `sources/`：40份关卡配置快照与逐关说明文本。
- `manifest.json`：地图数量、原图尺寸、体积与SHA-256。
- `runtime-info.json`：后台引擎导出的地形原始记录，不进入下载包。
- `verification.json`：数据、资源与页面验证结果。

本次资源与配置检查通过，并用本地DOM替身执行了40图切换及全部对象定位等脚本抽查。自动浏览器被工具的 `file://` 协议策略拦截，未绕过限制；桌面与手机宽度的浏览器渲染、文字间距和实际下载行为尚未自动验收，`verification.json` 单独记录此限制。

说明来源为 `docs2/完整游戏流程.md` 的当前40关章节，不使用历史布局蓝图。页面及下载包均为2026-10-23快照，后续修改地图须重新生成。生成步骤（在项目根目录执行）：

```sh
CAMPAIGN_CAPTURE_LOG=/private/tmp/map-catalog-render.log bash actual/tools/capture_campaign.sh res://tools/capture_map_catalog.gd
/usr/bin/python3 art-review/battle-maps-20261021/tools/build_catalog.py
/usr/bin/python3 art-review/battle-maps-20261021/tools/package_catalog.py
```

图形导出必须沿用已验证的后台防激活流程，不能直接前台运行Godot。专用导出脚本不加载用户存档，不执行游戏流程，不写入存档；本次验证范围为目录展示、当前配置一致性与代表性页面布局，不另声称完成40关试玩。

2026-10-22：以M11为参照优化第一章另外六图和第二章八图，已刷新当前场景与标注。前后对照、真实输入试玩和战后接续记录位于项目内 `actual/reports/map-polish-20261022/`；M11地图保持原样。

2026-10-22后续修订：第3—5章25图已全部优化，当前目录已更新全部40图场景与操作格。M11及已完成的前两章保持。两轮实际输入检查、25场定稿通关和55张真实视口见 `actual/reports/map-polish-late-20261022/`；首轮F43失败与保护居民优先的正常重试保留。地图目录的811项交互检查使用DOM替身，不宣称完成浏览器布局验收。

2026-10-22 M41单图样板：当前M41已单独重设计，场景与坐标标注同步更新；其他39图保持。前后对照、两种实际输入通关和样板确认入口在 `actual/reports/m41-redesign-20261022/index.html`。未推广到其他地图。

2026-10-22：M41样板已确认，第一章M12—M15、S11/S12六图完成构图与战术重设计，M11保持。当前目录已同步六图原生全景、尺寸、部署与交互坐标；详见[前后对照与实机复查](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter1-redesign-20261022/index.html)。

2026-10-22：第二章F21—F26、S21/S22八图按已确认方法重设计，目录同步新地形、部署、任务点与居民船水路。见[前后对照与实机复查](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter2-redesign-20261022/index.html)。第一章及其他章节保持。


2026-10-23 · 当前修订0.10.11：第一章M12—M15与S12完成寒地一致性修正，目录同步7张第一章当前原生图与同版地形记录。M11原图、S11地下矿道和其余章节保持；雪只用于室外，清扫土路、室内石地、木桥及开放流水仍清楚区分。五图说明优先采用本轮气候复查，另外35图继续采用此前材质复查结论。见[第一章寒地一致性对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter1-climate-20261022/index.html)与[据点实机前后对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter1-climate-20261022/side/hubs/index.html)。世界与据点冬景只在第一章日返前启用。


2026-10-23 · 当前修订0.10.13：第二章F21/F22/S21船舱与木甲板、F25室内牢室及门槛、S22海洞裸岩地面完成修正；F23与F25按剧情延续黑昼冷暗环境。F24和F26材质检查后保持。目录同步8张第二章最终原生场景与同版地形记录，第一章寒地说明继续有效。见[第二章环境前后对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter2-environment-20261023/index.html)与[据点室内外材质对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter2-environment-20261023/hubs/index.html)。第二章最新独立应用为[Chapter2-Environment](../../actual/dist/RevengeMemories-Chapter2-Environment-20261023.app)。

2026-10-23：第三章环境与室内外材质修订已合入当前40图；第一、二章环境修订保留。第三章前后对照见 ../../actual/reports/chapter3-environment-20261023/index.html 。世界冬景按故事时间保留到第二章日返事件前，第三章西部转暖、东部延续黑昼。

2026-10-23：第四章环境与室内外材质修订0.10.14已合入当前40图；第一至第三章修订保留。当前对照见 ../../actual/reports/chapter4-environment-20261023/index.html 。

2026-10-23：第五章环境复核0.10.15已合入当前40图。M52/F51材质细化，其余五图保持；当前对照页 ../../actual/reports/chapter5-environment-20261023/index.html 。
