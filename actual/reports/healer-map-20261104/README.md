# 治疗 MAP 接入 · 2026-11-04

正式渲染验收：[预览页面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/healer-map-20261104/integration.html)。

疗愈师（18）「愈护之环」：最远8格、单体，治疗A／A+3／A+6；济世术师（17）「济世·愈护之环」：最远10格、单体，治疗A+2／A+6／A+10。A为原始力量，不计装备法术威力。每场每名角色3次，消耗行动，代价0／最大HP15%／25%向上取整，保留至少1HP；第三次移动-2、最低1，至下个己方回合结束，不降低伤害或治疗。

目标获得「强身」物防+2，施放回合角标2，下回合角标1，再下一己方阶段开始清除。重复仅刷新、不叠加；满血可加防，满血且已有完整两回合强身时拒绝扣费。排除自身、敌人、死亡单位及非战斗NPC。地图详情卡与完整人物详情均显示护甲图标/角标和绿色加防说明。

代码分工：`healing_map_skills.gd`负责规则与原子结算；`strong_body.gd`负责临时物防和到期；`healing_map_animation.gd`负责已确认地图动作与特效，通过原MAP控制器播放只读回执。存档字段为`map_uses`、`map_move_penalty_until_turn`、`strong_body_until_turn`，缺省兼容旧存档，标准/战役/回溯存档均校验可选字段。

动画1.20／1.40秒，0.30秒触发已核验的恢复音效`rm_sfx_21`，0.58秒单次反馈，音效尾音不阻塞操作。

- [治疗专项检查](checks.json)：143项通过，包括边界、代价、物防、真实魔法、反噬、存读档、回溯、重试、演习与正常速度播放。
- [主角MAP回归](hero-regression.json)：228项通过。
- [音效回归](sound-regression.json)：264项通过。
- [正式界面截图检查](../../../art-review/healer-map-20261104/integration/capture.json)：后台视口与文字内容安全区。

未更新手机，未写入用户存档。详细素材、画面与环境限制见预览目录README。
