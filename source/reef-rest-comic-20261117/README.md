# F23 米蕾与艾琳连环画

2026-11-17。使用内置 `image_gen.imagegen` 制作。四幅原图与完整生成提示词保留在本目录；运行图片位于 `actual/assets/reef-rest-comic-20261117/`。原图不打入游戏包。

人物直接参照现行战斗地图的 `professions-class-18-ally-maps-tactical-idle.png` 与 `eileen-maps-tactical-idle.png`：米蕾保留白兜帽、深色头发、蓝白衣装及水晶杖；艾琳保留红发、浅色披肩和红色衣装。

四格为递水、捧杯停顿、喝水、并坐陪伴。运行逻辑尺寸为256×128，最近邻显示；验收包含原生尺寸、手机320×240逻辑画幅与宽屏426×240逻辑画幅，实机截图为3倍整数放大。喝水一格留白，按确认继续，支持同一格读档。不修改确认对白、奖励或角色战斗状态。

完整提示词见 [prompts.json](prompts.json)，尺寸与字节数见 [assets.json](assets.json)，实机对照见 [预览页面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/f23-h24-20261117/index.html)。采用无损运行PNG；64色压缩未达到预设视觉质量门槛，保留完整颜色。单幅约55–57KB，为剧情场景图，低于200KB背景优化参考。
