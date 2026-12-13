# 从断航古道到神座 · 剧情配图

[游戏截图与关卡对照](../../../art-review/late-story-20261212/index.html)　·　[完整台本](../../../docs2/完整台词汇总.md#F26)　·　[对白切图时机](../../core/late_illustrations.gd)　·　[头像对应关系](../../core/portrait_library.gd)

## 使用方式

68 幅剧情插画采用 280 × 124 的画幅。426 × 240 视口按原大显示，256 × 240 视口按比例缩到 236 × 104。结局另留出正文所需高度。四张头像都是 48 × 48。在 H31 追问两岛日照时，沿用 H26 的母亲航图。

剧情控制器先选出当前分支的台词，再按地点、段落和句子配图。图片编号随对白页保存。海峡城告示用游戏字库排字，窄屏也要避开图钉和蜡印。黑钟村问话、居民船遇袭、焚毁兵到门前和神宫前庭开门都用当时的战场位置。翻完对白，镜头回到原处。

- 海峡城庆典沿用序章的伸手动作，神开口才出现显影。两岛的光照差异和广场分开取景。
- 萨弥下令时书还在。焚毁兵第一次到门前只给预警。黑钟村若只问到老人，不能切到两份名单。
- 检修门前只拍工匠和钥匙。即使普罗米修斯已被击毁，也能用这幅图。检修与击毁各用一组画面，结局也读取当次结果。
- 雷蒙同意签字后才出现三份盖印的军令。等到岗哨回信，才提到外海那条带方补丁的船。
- 结局把码头换粮、南口送鱼分成两页。墓前谈话与医舍换景分开，旧档已存的结局页沿用原来的页码。

## 源图与制作记录

下表每组都保留了本次内置 ImageGen 使用的完整提示词与生成原图。源图保存在受 `.gdignore` 隔离的制作目录。场景源图为 1536 × 1024，每组两列三行，按从左至右、从上至下编号。头像单列为一组，两列两行。空格是弃用的版本，避免提前画出火场、同伴乘船离开或不符合剧情的印章数量。

在仓库根目录运行 `bash actual/tools/cut_late_story.sh` 可按 [取图清单](panels.json) 重新裁出游戏文件。单独处理一组时在命令末尾追加组名。裁切后使用 oxipng 压缩并在 Godot 里重新导入。台本改动后运行 `python3 actual/tools/sync_late_dialogue.py --check`，调整段落结构时还需核对配图起句，运行 `res://tests/late_illustrations.gd`。

| 图组与完整提示词 | 制作原图 | 尺寸 | 原图字节 |
|---|---|---:|---:|
| [tide](tide.txt) | [原图](tide.png) | 1536 × 1024 | 2,790,844 |
| [quay](quay.txt) | [原图](quay.png) | 1536 × 1024 | 2,567,920 |
| [inquiry](inquiry.txt) | [原图](inquiry.png) | 1536 × 1024 | 2,333,180 |
| [tower](tower.txt) | [原图](tower.png) | 1536 × 1024 | 2,412,976 |
| [lights](lights.txt) | [原图](lights.png) | 1536 × 1024 | 2,907,978 |
| [crown](crown.txt) | [原图](crown.png) | 1536 × 1024 | 2,817,831 |
| [sunrise](sunrise.txt) | [原图](sunrise.png) | 1536 × 1024 | 2,696,886 |
| [cast](cast.txt) | [原图](cast.png) | 1536 × 1024 | 3,211,166 |
| [oath](oath.txt) | [原图](oath.png) | 1536 × 1024 | 3,014,413 |
| [choice](choice.txt) | [原图](choice.png) | 1536 × 1024 | 2,756,123 |
| [machine](machine.txt) | [原图](machine.png) | 1536 × 1024 | 2,897,601 |
| [letters](letters.txt) | [原图](letters.png) | 1536 × 1024 | 3,124,422 |
| [portraits](portraits.txt) | [原图](portraits.png) | 1254 × 1254 | 1,612,328 |


## 游戏文件

| 原图格位 | 用途 | 文件 | 尺寸 | 字节 |
|---|---|---|---:|---:|
| tide · 1 | 船主的鱼干 | [fish](../../assets/late-story/fish.png) | 280 × 124 | 77,184 |
| tide · 2 | 断航古道的两条船 | [channel](../../assets/late-story/channel.png) | 280 × 124 | 73,014 |
| tide · 3 | 收起跳板 | [gangplank](../../assets/late-story/gangplank.png) | 280 × 124 | 74,181 |
| tide · 4 | 海峡城码头 | [port](../../assets/late-story/port.png) | 280 × 124 | 79,464 |
| tide · 5 | 拖船收紧缆绳 | [tow](../../assets/late-story/tow.png) | 280 × 124 | 73,387 |
| tide · 6 | 广场封印碎裂 | [seal](../../assets/late-story/seal.png) | 280 × 124 | 74,225 |
| quay · 1 | 西街粮车 | [carts](../../assets/late-story/carts.png) | 280 × 124 | 78,941 |
| quay · 2 | 被拆下的舵柄 | [tiller](../../assets/late-story/tiller.png) | 280 × 124 | 67,563 |
| quay · 3 | 旧街过秤 | [scales](../../assets/late-story/scales.png) | 280 × 124 | 72,429 |
| quay · 4 | 装量具的车 | [tools](../../assets/late-story/tools.png) | 280 × 124 | 76,473 |
| quay · 5 | 冒用军印 | [forgery](../../assets/late-story/forgery.png) | 280 × 124 | 66,490 |
| quay · 6 | 量尺与交货凭据 | [ruler](../../assets/late-story/ruler.png) | 280 × 124 | 70,654 |
| inquiry · 1 | 盐路的商人 | [market](../../assets/late-story/market.png) | 280 × 124 | 71,986 |
| inquiry · 2 | 诺娅的信 | [prison](../../assets/late-story/prison.png) | 280 × 124 | 58,464 |
| inquiry · 3 | 研究院的仪表 | [meter](../../assets/late-story/meter.png) | 280 × 124 | 62,051 |
| inquiry · 4 | 医舍里的缇可 | [tico](../../assets/late-story/tico.png) | 280 × 124 | 60,235 |
| inquiry · 5 | 四十七号铁扣 | [clasp](../../assets/late-story/clasp.png) | 280 × 124 | 68,157 |
| inquiry · 6 | 两队核对图纸 | [plans](../../assets/late-story/plans.png) | 280 × 124 | 70,018 |
| tower · 1 | 缝了三针的麦种袋 | [seed](../../assets/late-story/seed.png) | 280 × 124 | 73,879 |
| tower · 2 | 黑钟村两份名单 | [register](../../assets/late-story/register.png) | 280 × 124 | 63,242 |
| tower · 3 | 铁骑关的投送站 | [transit](../../assets/late-story/transit.png) | 280 × 124 | 71,889 |
| tower · 4 | 引光的北境日塔 | [tower](../../assets/late-story/tower.png) | 280 × 124 | 62,800 |
| tower · 5 | 日塔停下后的水井 | [well](../../assets/late-story/well.png) | 280 × 124 | 69,798 |
| tower · 6 | 王都门楼 | [rampart](../../assets/late-story/rampart.png) | 280 × 124 | 70,823 |
| lights · 1 | 守军拦住水井 | [cistern](../../assets/late-story/cistern.png) | 280 × 124 | 80,027 |
| lights · 2 | 东楼的观测仪器 | [observatory](../../assets/late-story/observatory.png) | 280 × 124 | 76,243 |
| lights · 3 | 船尾的回信 | [lamp](../../assets/late-story/lamp.png) | 280 × 124 | 70,503 |
| lights · 4 | 烙了水井记号的货箱 | [pipes](../../assets/late-story/pipes.png) | 280 × 124 | 80,238 |
| lights · 5 | 航海图上的暗礁 | [reef](../../assets/late-story/reef.png) | 280 × 124 | 81,432 |
| lights · 6 | 沉没祭所 | [temple](../../assets/late-story/temple.png) | 280 × 124 | 77,961 |
| crown · 2 | 帆角的方补丁 | [sail](../../assets/late-story/sail.png) | 280 × 124 | 70,477 |
| crown · 3 | 登天桥的锁 | [bridge](../../assets/late-story/bridge.png) | 280 × 124 | 77,370 |
| crown · 4 | 祭所的水泵 | [pump](../../assets/late-story/pump.png) | 280 × 124 | 80,685 |
| crown · 5 | 日宫下层的法阵 | [lines](../../assets/late-story/lines.png) | 280 × 124 | 73,267 |
| crown · 6 | 旧书库与账册 | [archive](../../assets/late-story/archive.png) | 280 × 124 | 77,065 |
| sunrise · 1 | 神宫前庭 | [court](../../assets/late-story/court.png) | 280 × 124 | 75,929 |
| sunrise · 2 | 神座 | [throne](../../assets/late-story/throne.png) | 280 × 124 | 67,743 |
| sunrise · 3 | 收窄的神幕 | [closing](../../assets/late-story/closing.png) | 280 × 124 | 61,284 |
| sunrise · 4 | 过船的水道 | [passage](../../assets/late-story/passage.png) | 280 × 124 | 74,359 |
| sunrise · 5 | 岛民卸鱼干装麦子 | [trade](../../assets/late-story/trade.png) | 280 × 124 | 80,775 |
| sunrise · 6 | 胡纳普回到墓前 | [grave](../../assets/late-story/grave.png) | 280 × 124 | 78,839 |
| cast · 1 | 马丁和艾琳看航图 | [chart](../../assets/late-story/chart.png) | 280 × 124 | 84,196 |
| cast · 2 | 艾琳向赫兰请求过夜 | [appeal](../../assets/late-story/appeal.png) | 280 × 124 | 85,240 |
| cast · 3 | 旧街重逢 | [reunion](../../assets/late-story/reunion.png) | 280 × 124 | 81,398 |
| cast · 4 | 老工匠讲起凯尔 | [artisan](../../assets/late-story/artisan.png) | 280 × 124 | 82,069 |
| cast · 5 | 会合营站的两队 | [council](../../assets/late-story/council.png) | 280 × 124 | 84,395 |
| cast · 6 | 并肩走上台阶 | [together](../../assets/late-story/together.png) | 280 × 124 | 83,092 |
| oath · 1 | 海峡城告示的纸面 | [notice](../../assets/late-story/notice.png) | 280 × 124 | 80,457 |
| oath · 2 | 艾琳腕上的绳结 | [knot](../../assets/late-story/knot.png) | 280 × 124 | 74,762 |
| oath · 3 | 传光台上方的神影 | [vision](../../assets/late-story/vision.png) | 280 × 124 | 82,093 |
| oath · 5 | 神宫里的乌库布·卡基 | [wings](../../assets/late-story/wings.png) | 280 × 124 | 82,806 |
| oath · 6 | 落在台阶上的日冠 | [fallen](../../assets/late-story/fallen.png) | 280 × 124 | 80,864 |
| choice · 1 | 玛尔塔接到回报 | [marta](../../assets/late-story/marta.png) | 280 × 124 | 75,769 |
| choice · 3 | 回乡车上的老人 | [witness](../../assets/late-story/witness.png) | 280 × 124 | 79,695 |
| choice · 4 | 搬下阁楼里的麦种 | [relocation](../../assets/late-story/relocation.png) | 280 × 124 | 80,187 |
| choice · 5 | 赫兰开南门 | [bar](../../assets/late-story/bar.png) | 280 × 124 | 70,335 |
| choice · 6 | 雷蒙亲自签字 | [raymond](../../assets/late-story/raymond.png) | 280 × 124 | 72,155 |
| machine · 1 | 撑住房梁 | [beam](../../assets/late-story/beam.png) | 280 × 124 | 78,788 |
| machine · 2 | 挡在门口 | [blocked](../../assets/late-story/blocked.png) | 280 × 124 | 76,915 |
| machine · 4 | 让出通路 | [release](../../assets/late-story/release.png) | 280 × 124 | 80,175 |
| machine · 5 | 自愿检修 | [repair](../../assets/late-story/repair.png) | 280 × 124 | 79,934 |
| machine · 6 | 击毁后的残骸 | [remains](../../assets/late-story/remains.png) | 280 × 124 | 78,294 |
| letters · 1 | 萨弥在完好的书架旁下令 | [sami](../../assets/late-story/sami.png) | 280 × 124 | 78,603 |
| letters · 2 | 一暗一明的两座岛 | [daylight](../../assets/late-story/daylight.png) | 280 × 124 | 78,430 |
| letters · 3 | 盖印的三份军令 | [orders](../../assets/late-story/orders.png) | 280 × 124 | 80,759 |
| letters · 4 | 车夫在南口送鱼干 | [winter](../../assets/late-story/winter.png) | 280 × 124 | 86,959 |
| letters · 5 | 寄往眠谷的信 | [valley](../../assets/late-story/valley.png) | 280 × 124 | 83,367 |
| letters · 6 | 检修门前拿钥匙的工匠 | [key](../../assets/late-story/key.png) | 280 × 124 | 80,119 |
| portraits · 1 | 换麦子的船主 | [faces/island_shipowner](../../assets/late-story/faces/island_shipowner.png) | 48 × 48 | 1,156 |
| portraits · 2 | 沿海石堡的老工匠 | [faces/fort_artisan](../../assets/late-story/faces/fort_artisan.png) | 48 × 48 | 1,099 |
| portraits · 3 | 黑钟村登记姓名的老人 | [faces/bell_clerk](../../assets/late-story/faces/bell_clerk.png) | 48 × 48 | 1,090 |
| portraits · 4 | 维瑟院长 | [faces/viser](../../assets/late-story/faces/viser.png) | 48 × 48 | 1,116 |
