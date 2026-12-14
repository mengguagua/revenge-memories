# 佣兵眼睛修正 · 2026-10-19

本轮仅修正脸部：待机和向下行走露出两只分开的眼睛；左右行走的侧眼位于肤色之内，并与头发分离。友方、敌方和首关村民复用形象同步。

[修改前后及地图对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/character-expansion-20261018/mercenary-eyes-v2-20261019/index.html) · [完整动作演示](overview.mp4) · [全动作对照](../index.html)

## 制作

使用内置 ImageGen，仅编辑四个朝向的脸部与刘海内侧。[完整提示词](source/eyes-prompt.txt)，原始生成图保留在 `source/eyes-generated.png`。通过 ImageMagick 将新脸部局部合成回原帧，原头发外轮廓、身体、四肢、武器和阴影保持。

四个局部修改区域记录于 [face-regions.json](source/face-regions.json)。每个方向仅制作一次面部补片，再用于该方向全部相位；正面两个深色眼睛、侧面一个深色眼睛，均用肤色与头发隔开。保持原有四色和二值透明度。Pillow 用于读取和像素验证，没有程序绘制眼睛或人物。

## 验证

- [脸部验证](eye-verification.json)：三种配色共 36 个受影响帧槽，逐像素确认所有差异都在指定脸部区域内，透明轮廓完全一致；每只眼睛是与头发分离的竖向深色像素块。待机／向下两只，左右一只。
- 背面两帧的文件哈希保持一致。原动作时序、持剑侧、身体和落脚位置保持。
- [画廊及素材验证](verification.json)、[尺寸与体积记录](image-inventory.json)。18 条佣兵对照重新导出，其他 529 条动作摘要保持一致。
- 使用不激活窗口保护，在实际地图后台进行 6 张代表性截图：首关村民复用、并排待机以及左右／向下行走。未改运行资源、游戏代码或测试包。
- [上稿服饰与运动识别记录](../mercenary-map-review-20261019/README.md)继续适用。浏览器回放未执行，采用离线导出与实际 Godot 渲染检查。

状态：待用户验收，尚未接入测试包。


## 2026-10-19 接入状态

用户已验收，最新眼睛及向左头颈修正随佣兵和首关村民复用形象接入 0.8.8 测试包。[接入与打包检查记录](../../../actual/reports/mercenary-map-test-20261019/README.md)。
