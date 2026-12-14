# 双方弓箭手与枪兵：体量动画与 0.8.7 测试包

2026-10-18。用户验收身体增厚＋少量放大的静态样板后，授权扩展对应动画并打包。

## 本轮范围

- 双方弓箭手、双方枪兵：战斗地图待机和四向行走，共 56 个帧槽。
- 友军剧情地图：复用本兵种待机首帧，保持单张静态图。
- 统一放大 6.25%，增厚肩部、胸腰、裙甲、四肢与靴子，保留四色及既有姿势。
- 待机首帧与已验收的[静态样板](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/character-expansion-20261018/body-volume-static-20261018/index.html)逐像素一致。
- 男主、其他职业、战斗特写动作、玩法、存档、移动控制器速度均未在本轮改动。脚下阴影沿用此前连续投影。

## 部位运动

弓箭手：待机固定头身和腿脚，双臂与整张弓箭整体移动；行走固定上身及武器，只替换腿脚。向下拉弦手覆盖弓弦交点。左右同相位镜像，站直与跨腿清楚区分。

枪兵：待机保留侧身、前后跨腿，完整单根长枪与持枪臂一起移动，另一手臂固定。左右行走继续使用用户确认的“站直＋跨腿”简化步态；上下行走固定头部，保留四肢和武器相位。

待机沿用原作 0、1、2、1 顺序及 14、8、14、8 tick 时长。演示页沿用源动作时间轴；游戏移动控制器保持现行速度。

## 制作来源与复现

使用内置 ImageGen 编辑已验收素材，原始生成图保存在 `source/`，未作为运行资源打包。精确提示词：

- [弓箭手行走](source/archer-walk-prompt.txt)
- [枪兵行走](source/spearman-walk-prompt.txt)
- [弓箭手固定身体补全](source/archer-idle-plate-prompt.txt)
- [枪兵固定身体补全](source/spearman-idle-plate-prompt.txt)

`tools/assemble.py`：参考帧对齐、恢复原有固定头部、活动部位遮罩合成、最近邻统一缩放、阵营换色。`tools/publish.py`：RGBA／四色／镜像／固定上身检查、画廊映射及视频导出。美术形体来自 ImageGen，技术处理使用 ImageMagick；Pillow 用于检查与选择遮罩。

## 演示及验证

- [完整动作演示](overview.mp4)：双方各待机与四向行走，以及友军剧情静态形象。
- [全动作对照页](../index.html)：38 个相关动作条目已更新，其他 509 条动作摘要保持不变。
- [素材检查](verification.json)、[尺寸及字节记录](image-inventory.json)、[部位合成记录](assembly.json)。
- 运行资源仅定向导入 class 12、class 6 的十份图集；导入逐帧比对演示素材，并校验其余图集及地图／战斗数据保持不变。
- 源工程：弓箭手 74 项、枪兵 77 项检查通过，涵盖实际选择器、阵营配色、动作帧、落脚锚点、影子、剧情静态、拉弦遮挡与旁支角色保留。
- 包内验证与后台地图截图见 `actual/reports/body-volume-map-test-20261018/`，最终结果见 `delivery.json`。
- 本次未执行浏览器回放；使用离线演示导出和 Godot 实际渲染检查，遵守已有本地文件浏览限制。

## 测试包

`actual/dist/RevengeMemories-BodyVolumeTest-20261018.app`

`actual/dist/RevengeMemories-0.8.7-BodyVolumeTest-20261018-macOS.zip`

优先在首关检查双方体量与男主的协调、四向切换、行走腿部姿势和脚下阴影。友军剧情形象仍为静态。此前 0.8.6 包保留。
