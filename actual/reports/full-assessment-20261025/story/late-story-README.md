# 第三至第五章目标与剧情分支复核 · 2026-10-25

检查25张第三至第五章地图的目标、战术提示与对应规则，并针对投降、生死分支、名册、修复等待和交付条件执行定向验证。没有改变胜败、招募、装备奖励或伤害数值。

[运行画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/full-assessment-20261025/story/late-story-review.html) · [75项定向分支检查](late-story-checks.json) · [修前8项失败](baseline/late-story-checks.json) · [逐条修改](late-story-changes.json) · [后台文字检查](visual-checks.json)

## 修复

| 场景 | 修前问题 | 当前行为 |
| --- | --- | --- |
| M33 沿海石堡 | 目标未明确工房记录和格曼存活时的交涉；格曼宣称带部下投降，但实际仅本人转中立 | 目标明确码头、记录、堡主与交涉；台词只承诺格曼本人投降，其他未投降守军仍是敌人。接纳／只解除武装两种选择保持。 |
| S41 黑钟村名册 | “尽力保护”容易被理解为随时可忽略，但现行规则在名册尚存时要求保护 | 目标明确保护尚存名册；已焚毁仍可击败队长通关，不补回资料或饰品资格。避难院仍是续愿戒的额外条件。 |
| S32 盐原营地 | 诺娅遇难仍出现“诺娅，你要…”的战后指令 | 存活时保留对话与招募资格；遇难改为登记路线册及责任。弟弟的生死独立保留。 |
| S42 沼泽孤岛 | 赛琳遇难仍提示与她交谈并决定同行 | 存活才提示赛琳交谈；遇难由留守医者确认病人交接。两组病人存活撤离的胜利条件不变。 |
| 跨队提示 | 第三至第五章6处共用文本仅提示键盘S | 统一指向实际菜单切队，手机与键盘路径都可用。 |

运行数据、控制器和 `docs2/规划索引.json`、完整流程／台词补记同步。这里只调整明确矛盾，没有因一次夹具结果改写角色动机或任务规则。

## 验证

- 75项定向分支检查通过：M33投降对象与必需记录；S32/S42存活及遇难；S41名册未确认、完整保护、烧毁及奖励区分；M44活体投降并停止敌军／援兵；F44下一回合条件；F51两工班分别计时且任一遇难失败；S51记录、守卫、南门交付与固定兵装。
- 这些是历史部署副本上的**受控规则夹具**，有意设置生死与目标状态来检验分支，不作为自然通关或难度证据。所有来源存档SHA-256保持不变。
- 后台渲染256与364逻辑像素：14组目标／对白、共68页，164项检查通过，文字与背景安全区无错误。保留7张代表截图并人工逐张查看，不重复截取每页。包含主任务修改的M15、F31、F32，以及本专项的M33、S41和两条遇难分支。
- 图片均保留原尺寸，以oxipng无损压缩，原始/优化副本的RGBA逐像素一致。见[像素与字节记录](image-manifest.json)。
- 本次没有真机触控试玩或更新设备。后台渲染启动前禁止窗口显示／激活；退出时既有资源清理告警与页面安全区结论分开记录。

## 复现

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path actual --script res://tests/assessment_late_story.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path actual --script res://tests/assessment_story_visual.gd
bash tools/background_capture/run.sh res://tests/assessment_story_visual.gd --path actual
```
