# 两处装备宝箱 · 2026-11-17

适用：H24礁岛圣剑箱、H26军港圣弓箱。领取条件与奖励不变；以原有领取标记决定闭合或打开，读档无需迁移物品。物品领取成功后先一起保存物品与开箱标记，再播放两秒开启反馈；行囊满或已领取时不播放。

原生宝箱16×24像素，脚下占一格16×16，抬起的箱盖向上延伸；开启光点40×40、20fps、2秒，来自PixelFX本地工具链，已保留源码、LICENSE与NOTICE。两个新效果位于 `pixelfx-work/src/fx/pickups/map-chest.js` 和 `map-treasure.js`；render目录保留原生逐帧图集、元数据和联系表。运行副本位于 `actual/assets/treasure-chest-20261117/`。

获宝乐曲由工程自有 `rm_jingle_award` 调整节奏至2秒，保留音高，末尾0.15秒淡出。没有调用付费音乐服务。尺寸、体积与音乐信息见 [assets.json](assets.json)。

验收采用原生1倍与整数放大查看，并在Godot中捕获320×240、426×240逻辑画幅的实际画面，截图为3倍整数尺寸。预览视频由实际引擎画面与同一份两秒音乐合成，非iPhone录屏。见 [预览页面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/reef-chest-20261117/index.html)。

相关对白位置：F23罗恩谈话结束后进入连环画；H24首次进入自动播放长者赠剑提示，完成回调记录为已播放。已取走圣剑的旧存档不补播“箱子里有剑”。
