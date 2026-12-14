2026-11-04 全敌军经验统一：24个已定义职业B与40关首领80～100表已接入，执令术师按最终要求B50。V随敌人等级增长，不再按章节固定35／36／38；40张关卡仅更新经验值字段，运行时在数值平衡后、增援／召唤、旧档／重试／回溯及交锋结算前校正。保留水猴最终×1.5、补练和受限召唤物不发战斗经验、角色系数与固定奖励。阶段生成器共用同一张表。[全部职业、首领与实际敌军值](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/enemy-experience-20261104/index.html)。未安装或更新iPhone。

2026-11-05 伪泰坦傀儡与180经验：F25新部署增加1只精英机械傀儡；防护核心16耐久，本体双防＋10、被直接攻击后固定反伤2HP，破坏立即停用。完整／破损已确认V2动作、部位选择、撤离、存档与重试均接入。全敌军战斗经验最终封顶180，机械傀儡倍率在封顶前计算，连续升级逐级成长并保留余数。逻辑88项、经验回归1745项、实际控制器／界面106项、像素与静态114项、HTML经验5项通过；水猴既有59项、濒死流程256项检查通过。[运行画面、数值与验证范围](reports/pseudo-titan-20261105/index.html)。未安装或更新iPhone。

2026-11-04 F21战术反馈：艾琳、莉莎／诺娅、洛德、希雅的职业经验系数适量提高，东队其余成员保持；受伤乘客初始80%生命，仅在己方甲板谨慎助战，低于半血后退，存活通关全队额外20经验（含预备／濒死、满级除外，持久化防重复）。跳板取消检查、全区域回避＋20；恢复／传送提示动态避让角色和箭头；战前补给位指向药车右侧；水猴详情补充原有撤离5→8及穿水规则。[运行对照与检查](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/f21-feedback-20261104/index.html)。未安装或更新iPhone。

2026-11-04 水猴傀儡：F21新部署增加1只机械傀儡。接入本体／背炮独立目标、10耐久背炮破坏禁用水炮、命中减速不叠加、1.5倍经验及同阵营仅剩机械傀儡时移动＋3并沿合法路径撤离。完整／破损状态复用已确认V2动作与士兵受伤闪烁。删除20项被否决的演示素材并重建图集。59项逻辑、66项运行界面、927项既有敌军兼容检查及51项浏览器检查通过；17张后台截图已核对。旧的进行中F21保留原编成，新部署／重试使用10名敌军。[运行画面、规则与清理记录](reports/mechanical-puppets-20261104/index.html)。未安装或更新iPhone。

2026-11-04 友方濒死头像与留言：18名正式队员各有一句不超过12字符的短句，按既有人设编写；普通受击在生命归零、退场淡出前显示本人当前故事阶段头像，随后保留照护提示。地图伤害沿事件队列显示；重复处理与读档不增发，演出中不保存未结算的攻击。文案与头像覆盖、主角失败、反噬、掩护者及宽窄屏定向检查通过。[全部文案与运行对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/casualty-messages-20261104/index.html)。未安装或更新iPhone。

2026-11-03 方向键尺寸更正：此前按含透明边的绘制矩形防重叠，把可见按钮缩至约25×23。现按原材质实测透明边恢复43×45绘制区域、33×33可见按钮，触控35×35，四键可见外围103×103；箭头与按下光晕按可见面居中，保留约10屏幕像素左调。[前后运行对照与定向验证](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/direction-size-fix-20261103/index.html)。未安装或更新iPhone。

2026-11-03 追加武器与救援调整：钢剑基础命中85；铜弓／铁弓／钢弓基础命中90／85／75，运行覆盖保留原始来源表。方向键改为35逻辑像素方形按钮，横纵等距，外围105×105并避免触控重叠，保留此前约10屏幕像素左调。M15两队劳工均解救且存活时，本队正式成员额外20经验，包含后备与濒死成员、满级除外；升级及法术提示沿用现有流程，奖励随结算保存，历史已结算不补发。[实际运行对照与定向验证](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/weapon-rescue-square-20261103/index.html)。未安装或更新iPhone。

2026-11-03 海峡城与第二章反馈：补充劳工开门、阶段末自动行动与危险路线等待的提示，说明全救无额外奖励；攻击预览改我方蓝、敌方红，整备菜单删除重复保存，旧塔内院增加可交互女医者、推车改场景物，风灯岛三人按职业显示。方向键中心按屏幕约10px左调并保证安全区，状态/任务日记正文不再点击关闭。第二至五章26个主线任务补背景与实际目的地，世界“海上拦截”节点改为“风灯岛外海”。命中与钢武器只分析，公式和参数不变。[规则分析、实际截图与定向验证](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter-feedback-20261103/index.html)。未安装或更新iPhone。

2026-11-02 武器与升级法术反馈：战斗武器行按实际攻击配置显示铜/铁/专属武器及法术名称，远反保留本次投枪或引霆剑名称；字号由8提高为12逻辑像素。升级学会法术时增加醒目的“学会：名称”，统一覆盖战斗、治疗、通关、补练及MAP经验的现有升级回执；支持一次多项，普通未学会新法术的升级保持原页面。赫维入队后累计升级3次、通常6级学雷电，学习门槛与结算保持。[原因、运行对照与定向验证](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/weapon-spell-feedback-20261102/index.html)。未安装或更新iPhone。

2026-11-01 M15对白与演出：按手工定稿接入海峡城旧塔堡的开场、战中质问、低声撤离、临终与战后对白。补入粮车北撤、科兰转身、撑地起身失败、倒地身亡及胡纳普停顿回应；致命一击后立即演出，救援与胜利奖励仍按实际条件结算。演出可中途读档接续，旧待播对白与旧开战重试同步更新。[运行画面、演出预览与验证范围](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/m15-story-20261101/index.html)。

2026-11-01 补练引导：M13战后对白结束追加一次系统解锁提示，说明整备入口、每人60经验与每章每队两次。已通关M13的旧记录在世界地图或据点空闲时补看一次，正在战斗、移动或播放剧情时等待；中途退出可续读。补练菜单首项新增可反复查看的“收益与次数”，次数用完后仍可查看。[提示、规则与验证画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/training-guide-20261101/index.html)。未安装或更新iPhone。

2026-11-01 战斗菜单新增“回溯到上回合”：返回上回合我方尚未行动的起点，每次开战至多两次，次数与回合快照随存档保留。修正旧塔外营战后任务指向海峡城内旧塔堡，调整M15科兰、重装兵、骑士及士兵/弓手数值；旧战斗保留伤势和进度。正式战役仍无世界随机占图敌军，现有刷级入口是部队整备中的战术补练（M13后开放，每章每队最多成功两次，每位参训者60经验）。[修改说明、运行画面及验证范围](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/m15-rewind-20261101/index.html)。未导出或更新iPhone。

2026-10-31 进阶与战术地图显示优化：放大进阶说明与底部提示，增加下边距；双方待行动/待机按我方右、敌方左显示，按实际脚底对齐。疗愈师重绘为15逻辑像素高的四帧待机。选敌人保留红色移动范围，悬浮框避让或收起，状态键仍可查详情。见 [运行对照与验证](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/tactical-readability-20261031/index.html)。

2026-10-30 M14优化：教堂南墙与出口落点修复；普通进阶按补图调整；行囊同种装备合并数量；拒阵枪重量2、命中90；敌军详情显示职业。M14指挥官改为1级骑士，其余敌军4级并固定分配5点成长，一名士兵改魔道士。全战役15个访问建筑统一入口与名称。详见 [M14优化与外传对比](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/m14-optimization-20261030/index.html)。

2026-10-30 界面二次优化：旅程日记改为皮革纸页与较大正文；救治泉右侧开放入口；祭台使用紧凑选人弹框，进阶预览展示前后战斗兵种与八项数值变化。完成53项无窗口检查、165项后台运行/布局检查，覆盖最窄256逻辑像素视口及18条普通进阶路线。截图与验证见 [本轮HTML报告](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/field-notes-20261030/index.html)。

2026-10-30 任务日记与旧教堂：世界菜单新增当前任务；蕾娜/兰斯显示天马/骑兵职业，赫兰复用序章修长形象；H04重做教堂室内与通路、旧位置迁移。普通进阶统一条件说明、八项数值预览、二次确认与保存失败回滚。完整18条普通路线、2种主角剧情进阶及563个敌军/预设援军数值说明见 reports/chapel-journal-20261030/index.html。

2026-10-29 序言迈步与远程反击：P00短按与D00移动段播放真实交替步行帧，重新开始时使用当前步行时钟。守卫在远处反击时按职业选择投枪或引霆剑（雷电剑），预览、事件、物理／魔法结算、动画及状态页一致；保留已有远程装备、主动射程和携带物。补齐敌方枪兵4帧投枪动作。当前无剑斧枪武器三角，但保留特定装备对骑兵、飞行或魔物的特效。验收：reports/walk-counter-20261029/index.html。

2026-10-26 序章体型与动作优化：P00/D00/D31三位角色统一约16逻辑像素的小地图身高，各补绘8帧姿势；胡纳普以小体型上前挡击。赫兰按追加要求重新生成修长版（站立轮廓由45缩至35原生像素，保持64像素身高）。三名士兵复用蓝紫色敌方壁垒卫士的待机／步行素材，演出中保留第三名卫士。后台引擎预览与逐帧检查见 reports/d00-prologue-20261026/index.html；本轮未安装或更新iPhone。

# 复仇与回忆 · 序章至第五章

2026-10-26 21:49批次已按用户明确要求把最新代码覆盖安装到 iPhone 16：[本次最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261026-214918.ipa)。版本仍为0.10.4，图标已确认；包含最新对白、M12数值与画像以及当前动画资源。844项成品与手机记录副本检查通过，2360条动画逐值核对通过。手机3个存档、3个恢复副本及全部Documents文件安装前后逐字节一致，完整备份保存在工程根目录 dist/iphone-save-backups/20261026-214918/。未卸载或启动手机游戏，未做真机触摸试玩；签名有效至北京时间2026-10-29 00:28:36。[安装记录](reports/iphone-install-20261026-214918/delivery.json) · [存档保留校验](reports/iphone-install-20261026-214918/save-preservation.json)。

2026-10-26 雷电改为复用全动作对照里现成的落地版本：保留原灰蓝配色、单股闪电和地面冲击／分叉素材，停止使用上一批新画的细线雷电。雷电剑72种演出的504处保底引用统一复用，法术60条身体与命中时间线保持；现成16张法术特效在普通战斗窗口中等比适配，完整显示落雷与地面效果。未更新iPhone。[当前雷电运行效果与复用记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/thunder-reuse-20261026/index.html)。下方细线重绘记录为已停用历史版本。

2026-10-26 雷电素材细化：重绘八阶段细线雷电，主干、分支与落点火花收细，改用低饱和灰蓝／淡银白，减少对人物的遮挡。72种演出、504处纹理引用统一更新；只改雷电图片路径，命中时机、伤害与音频保持。五张后台运行画面及深浅背景检查通过，未更新iPhone。[雷电前后对照与检查记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/lightning-refine-20261026/index.html)。

2026-10-26 新素材保底与导出隔离：地图人物、战斗身体、头像、窗口、光标、血条与特效缺图时均使用现有新素材；补绘电击与投枪，排除原图目录及557张同像素副本。诺娅、赛琳暂用同职业新头像保底，既有身体动作编排与音频保持。缺图故障、886条攻击选择、后台画面和隔离导出包检查通过；未更新iPhone。本轮为素材路径修复，不代表完成法律清权。[替换范围、运行画面与验证记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/new-art-fallback-20261026/index.html)。

2026-10-26 序章画面小修：移除后续广场对白、伸手停点与D31右上角的东群岛小图，保留前面的独立撤离切镜。31项定向后台检查通过，更新验收短片；页面明确标为Godot手机布局渲染，非iPhone真机录屏。未更新iPhone。[最新演出预览](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/d00-prologue-20261026/index.html)。

2026-10-26 D00序章按新稿重新开发：12句三人对白，绳结与认脸特写、挣脱施法与胡纳普阻挡、实时船只／登船及两岸明暗切换、伸手回望停点与独立黑场字幕均已接入；开场末段及D31同步接续。304项逻辑、389项后台呈现检查通过，包含镜头／对白续读、旧版D00记录兼容、异常字段拒绝和两种手机布局。未导出或更新iPhone。[约46秒演出短片、逐镜画面、原文核对与验证范围](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/d00-prologue-20261026/index.html)。

2026-10-26 开场与粮站反馈六项已接入：新建旅程先播放四幅黑边渐隐插画与台本原文，确认逐行、逐字音效及中途续读；确认／返回按钮增加上下内边距。默认守卫仅实际受我方攻击后追击，交锋反击至少覆盖1—3格；丘堡指挥官物防4→6、魔防0→2，旧值一次迁移并保留伤势。分粮前的东行与据点出口改由胡纳普提醒，芙拉使用疗愈师形象并亲口指引粮车。846项定向规则／后台呈现检查通过，四张运行配图均小于200KB。未导出或更新iPhone。[六项说明、前后对照及运行画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/opening-feedback-20261026/index.html)。

2026-10-26 全台词文档重整：以当前完整五章代码的实际触发路径为准，按序章、31场主线、9场支线、战后据点、招募、关系、主角进阶、兵装交付及18人后日谈重新编排；移除旧“待实现设计”状态，条件分支就近列出。通过无保存的后台事件提取及原文覆盖核对，旧文档另存备份。本轮只改文档与引用，未改游戏行为或更新手机。[现行完整台本](../docs2/完整台词汇总.md) · [收录核对](reports/dialogue-complete-20261026/coverage.json)。

2026-10-26 第一章剧情反馈：七关补齐主角团来意、遭遇与后续计划，保持“外传”的短句口吻；芙拉因照护刚包扎腿伤的老人而留守，医者接手后再接受邀请。M12增加指挥官独立画像，焚粮失败条件采用用户指定句；仅M12敌军调整为士兵生命+2、弓手生命-2且力量+2、佣兵等级+1并增加对应属性。故事、台词及设定文档同步。178项规则／分支／存档、385项后台呈现检查通过，覆盖99页对白；M12普通输入7回合通关，分粮与邀请接续通过。本轮未导出或更新iPhone游戏。[逐句前后对照、运行画面与完整验证范围](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/ch1-story-20261026/index.html)。

2026-10-25 21:32批次已按用户明确要求覆盖安装当前代码到 iPhone 16：[本次最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261025-213231.ipa)。软件仍为0.10.4，包含敌军速览、按钮顺序、入队音乐、战后人物与对白更新；826项成品、新资源加载及现有记录副本保存／续读检查通过。手机三个存档及三个恢复副本更新前后逐字节一致，完整备份位于工程根目录 `dist/iphone-save-backups/20261025-213231/`。图标已确认，未卸载或启动手机游戏，未执行真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[交付记录](reports/iphone-install-20261025-213231/delivery.json)及[存档保留校验](reports/iphone-install-20261025-213231/save-preservation.json)。

2026-10-25 战后人物与入队反馈：攻击排在掩护上方，战斗右侧按钮依次为菜单、切换我方、确认、返回、状态。成功入队播放新作两秒纯音乐，结束后续播场景BGM；贝克入队后由获救老矿工接替战后场景位置，加入年轻矿工及两名村民的独立正面待机图和配套头像，改为个人经历式对白。仅接入和平据点，不改战场角色与护送AI。未更新iPhone。[修改依据、运行画面与试听](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/recruit-npcs-20261025/index.html)。

2026-10-25 战斗菜单将“集合队伍”替换为“敌军速览”：直接打开当前存活敌军详情，支持左右方向键及顶部箭头循环切换，显示敌军序号与数量；阵亡／隐藏单位不进入列表。24项定向操作检查与后台手机布局检查通过，未重跑关卡，未更新iPhone。[操作与画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/enemy-overview-20261025/index.html)。

2026-10-25 18:02批次已按用户明确要求覆盖安装当前代码到 iPhone 16：[本次最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261025-180211.ipa)。软件仍为0.10.4，包含最新掩护目标限制、简短确认及S11新增弓手；822项成品、现有记录读取与临时副本保存／续读检查通过。手机三个存档及三个恢复副本更新前后逐字节一致，完整备份位于工程根目录 `dist/iphone-save-backups/20261025-180211/`。进行中旧战斗保持原兵力，新增弓手在重试或新开本关后生效。图标已确认，未卸载或启动手机游戏，未执行真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[交付记录](reports/iphone-install-20261025-180211/delivery.json)及[存档保留校验](reports/iphone-install-20261025-180211/save-preservation.json)。

2026-10-25 掩护与矿道反馈：只能掩护相邻且本回合已行动的队友，选人后直接二次确认，完整规则仍可主动查看。S11东北主巷增加一名普通弓手，初始敌军共8名；旧进行中战斗保持原兵力，新开或重试采用新增部署。31项定向检查、14项后台呈现检查、29项掩护回归与89项战场机制回归通过；S11正常输入15回合通关，达恩、奥托濒死。未更新iPhone。[修改依据与验证](reports/cover-archer-20261025/README.md) · [两张运行画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/cover-archer-20261025/index.html)。

2026-10-25 15:42批次已按用户明确要求覆盖安装当前代码到 iPhone 16：[本次最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261025-154225.ipa)。软件仍为0.10.4，包含本轮掩护、击退、特殊AI、可破坏障碍与营地补练更新；816项成品、现有记录读取及临时副本保存／续读检查通过。手机三个存档及三个恢复副本更新前后逐字节一致，完整备份位于工程根目录 `dist/iphone-save-backups/20261025-154225/`。图标已确认，未卸载或启动手机游戏，未执行真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[交付记录](reports/iphone-install-20261025-154225/delivery.json)及[存档保留校验](reports/iphone-install-20261025-154225/save-preservation.json)。

2026-10-25 战术机制扩展已接入本地源码：近战友方掩护、拒阵枪与少数精英击退、F22/M42/J54特殊AI、F22/M42可破坏障碍及有限营地补练。拒阵枪威力3、命中85、重量3，M13/F24战后各队一支；补练每章每队最多成功两次、参训者每次60经验。完成两轮涉及关卡抽查：六个主线抽查关与四种补练各有两轮胜利，F22首轮重试后通关、第二轮及重试战败，全部保留；不将自动操作回合数当作真人难度。修复奖励页覆盖、取消菜单卡住、说明页保存未提交移动、飞行击退穿入实体障碍等问题，存档与后台手机布局检查通过。没有安装或更新iPhone。[完整规则、两轮结果与画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/tactical-expansion-20261025/index.html)。

2026-10-25 13:08批次已按用户明确要求覆盖安装当前代码到 iPhone 16：[本次最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261025-130827.ipa)。软件仍为0.10.4，包含魔法／矿道反馈及全流程评估后的存档、AI、护送与性能修复；导出前重建动画索引，2360个动作值与源码一致，814项成品、现有记录读取及临时副本保存／再读取检查通过。手机三个存档及三个恢复副本更新前后逐字节一致，完整备份位于工程根目录 `dist/iphone-save-backups/20261025-130827/`。图标已确认，未卸载或启动手机游戏，未执行真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[交付记录](reports/iphone-install-20261025-130827/delivery.json)及[存档保留校验](reports/iphone-install-20261025-130827/save-preservation.json)。

2026-10-25 全流程评估与修复：同一新档存档链40关、合流、终战与结局完成，保留真实成长/战损及4次正常重试；修复守卫远程白打、护送避险、存档恢复和第四章转职入口，护途盾改为双防各+5并保留阶段恢复5。动画改为按需加载、旧图集可释放，470张PNG逐像素无损压缩。完整证据、独立对照与实机测量边界见[本轮总览](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/full-assessment-20261025/index.html)和[范围说明](reports/full-assessment-20261025/README.md)。没有安装或更新iPhone。

2026-10-25 魔法与矿道反馈：切换魔法显示效果、消耗、实际射程与目标数量，所选攻击法术同步绿色范围。风刃基础1～2格，已验证直线2格、斜向1+1可选敌并实际施放；两人中间空2格为距离3，超出基础范围。S11盗掠首领力量9→13、速度5→9，五名断路匪力量9→10、速度3→4；旧存档按顺序升级，不重复叠加。26项规则／输入检查、39项后台布局与显示检查、33项既有回归通过；S11正常输入13回合通关，达恩、奥托濒死。未更新iPhone。见[修改依据与结果](reports/spell-bandits-20261025/README.md)、[两张运行画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/spell-bandits-20261025/index.html)。

2026-10-25 11:25批次已按用户明确要求重新构建并覆盖安装到 iPhone 16：[本次最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261025-112522.ipa)。软件仍为0.10.4，已包含第一章恢复建筑与战斗平衡更新；805项成品与现有记录副本检查通过。手机三个存档及三个恢复副本更新前后逐字节一致，完整备份位于工程根目录 `dist/iphone-save-backups/20261025-112522/`，安装前另一次只读备份也一致。矿道进行中记录已验证职责提示与已批准数值迁移，队员进度、回合、位置和随机状态保留。图标已确认，未卸载或启动手机游戏，未做真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[交付记录](reports/iphone-install-20261025-112522/delivery.json)与[存档保留校验](reports/iphone-install-20261025-112522/save-preservation.json)。

2026-10-25 第一章恢复建筑补齐：M11、M12、S11、S12各新增一处前期救护点，原有5格恢复岗堡保留。开场说明与空格／人物悬停信息明确“下次己方阶段开始恢复5生命”；修正M12开场焚毁兵出发回合文案。48项定向检查、8项后台画面检查通过，4关真实输入均通关（S11达恩濒死，详见记录）；未更改敌军数值，未更新iPhone。见[位置表与修改依据](reports/ch1-recovery-20261025/README.md)、[画面对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/ch1-recovery-20261025/index.html)。

2026-10-25 战斗反馈已处理：S12指挥官力量9→11、物防4→6；战场状态显示装备后的数值并明确物防／魔防；S11贝克改为自动随矿工推进与安全弓援，三名错用重装的盗匪修正为新版断路匪。分析40关同期队伍，调整第一章六关50名敌军；六关正常操作均胜利，M15新增奥托／赫维濒死已记录，未更新iPhone。见[修改依据](reports/combat-balance-20261025/README.md)、[40关MD表](reports/combat-balance-20261025/40关强度与修改表.md)与[后台画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/combat-balance-20261025/index.html)。

2026-10-25 按用户明确要求重新导出并覆盖安装当前源码到 iPhone 16：[10月25日最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261025.ipa)，软件版本仍为0.10.4，包含下方手机反馈与诊所送药更新。492项成品与存档副本检查通过；手机原有两个存档及两个恢复副本更新前后逐字节一致，完整备份位于工程根目录 `dist/iphone-save-backups/20261025-001430/`。现有送药关副本已验证新版赫维岗位迁移和一次性说明，回合、药车、队员与随机进度保留。未卸载或启动手机游戏，未做真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[本次交付记录](reports/iphone-install-20261025/delivery.json)与[存档保留校验](reports/iphone-install-20261025/save-preservation.json)。

2026-10-24 第6项已进一步改为实际诊所职责、可见运药员与医疗交接：赫维在北岸诊所留守，药车使用新版职业图显示护送人员；送药获胜、管理员交接后再由玩家邀请。S12正常操作第10回合通关并完成入队接续，旧档迁移与后台呈现检查通过。旧村民三张运行图及导入缓存已清理，未更新iPhone。见[修改依据](reports/clinic-medicine-20261024/README.md)和[三张最终画面](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/clinic-medicine-20261024/index.html)。

2026-10-24 iPhone 16真机反馈9项已在本地处理：地图脚步、攻击切曲与地图续播、有记录默认继续、建筑交互提示、移动外圈绿色攻击范围、紧凑菜单、新版术法师NPC与约20%方向键放大。S12初版只补规则说明；后续诊所职责、可见运药员和交接流程见上方新记录。未更新iPhone。见[逐项依据与范围](reports/iphone16-feedback-20261024/README.md)及[后台画面／声音试听](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/iphone16-feedback-20261024/index.html)。

2026-10-24 按用户本次明确要求，已将当前源码重新构建为 **0.10.4 最新 iPhone 包**并覆盖安装到 iPhone 16，实际桌面图标已确认：[最新 IPA](dist/RevengeMemories-0.10.4-iPhone-Latest-20261024.ipa)。包内资源与本次导出一致，394 项成品及原手机存档副本读取检查通过；两个存档与两个恢复副本更新前后逐字节一致，完整 Documents 备份保存在工程根目录 `dist/iphone-save-backups/20261024-210050/`。沿用原应用标识，未卸载、未启动手机游戏或执行真机触摸试玩。签名有效至北京时间2026-10-29 00:28:36。见[交付记录](reports/iphone-install-20261024/delivery.json)和[存档保留校验](reports/iphone-install-20261024/save-preservation.json)。后续设备更新仍须用户明确提出。

2026-10-24 最新音频审查：在原音频模型目录安装 Qwen3-Omni，完成28首整曲、41个音效新旧对照、24个接头及69个最终场景混音的实际音频输入；本轮重制／修整14首配乐、32个音效，其余保留。原声／新声对照使用运行OGG解码WAV，逐项依据、模型原文和限制见[审查报告](reports/audio-content-review-20261024/README.md)与[69项Markdown表](reports/audio-content-review-20261024/tracks.md)。这是本地模型审查，不声称人耳验收；没有访问或更新iPhone。下方音频批次为历史接入记录。

2026-10-24 配乐与音效已在本地工程完成替换：28 首原创配乐与 41 个原创音效覆盖原 35 个音乐文件、42 个音效文件以及全部 96 条声音／控制请求；修正恢复、风刃和箭雨具体请求误静音、箭雨底音未结束的问题。478 项音效检查、547 项配乐回归及独立导出包检查通过，导出不再携带 77 个旧录音。仅完成结构与信号验证，尚未逐条听觉验收；没有操作 iPhone。见[修改依据与完整对照](reports/sfx-20261024/README.md)、[音效试听](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/sfx-20261024/index.html)及[配乐试听](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/soundtrack-20261024/index.html)。

2026-10-24 五章实玩与难度统计完成：当前40关各获本轮胜利，四次跨章、合流、终战与结局续读通过；43次完整尝试含2次正常战败和1次测试策略停滞，均只补对应关卡。修正40关战术提示、F22接应说明、M32运车回合、R05与F26剧情时序及进阶措辞；数值与规则保持。仅3张新后台截图，60页渲染安全区无错误。测试采用历史真实检查点逐关重入，不是单一新档连续五章。见[实玩与修正报告](reports/full-playtest-20261023/README.md)及[难度与外传数值对照](reports/full-playtest-20261023/difficulty/1-5章难度与外传数值对照.xlsx)，未更新安装包。

2026-10-23 新职业、兵装、饰品与新增敌军联动审查：修复不相容定潮枪使法术必中、不相容武器提供阶段回血，以及普通敌军选敌漏算护途盾防御三处问题。合法装备数值、职业基底与部署保持。新增125项定向断言及六套既有回归通过；五场历史队伍的受控公式分析保留护途盾终战强组合风险，不冒充自然通关。详见[修改依据与验证范围](reports/balance-audit-20261023/README.md)。未更新安装包。

2026-10-23 敌军职业与身体攻击已接入源码：按剧情替换既有单位，补齐此前缺失的11种有效职业，40场地图覆盖敌方1—22号；23／24保留。同步10种新名、受限移形／召唤／分裂、石翼兽／骸翼兽／神躯独立攻击及S21／S22回收物。石翼兽、骸翼兽与神躯各8个新关键姿态及地图小像已接入，骸翼兽采用灰骨身体，三类独立编排；按追加要求降低饱和度、精简配色。部署、AI、身体攻击、集成四套检查分别通过133／99／150／921项断言；S11真实输入14回合、455次按键通关，45张后台画面供验收。检查计数不是独立场景数，未完成五章全自然通关，未更新安装包。见[统一验收](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/enemy-deployment-20261023/index.html)与[范围说明](reports/enemy-deployment-20261023/README.md)。

2026-10-23 护途盾与续愿戒已接入源码：M51双组伤兵存活撤离后在H51军械官处领取护途盾；S41保住完整名册并确认避难院后在H49保管人处领取续愿戒。保留原53／55号效果，各一件入西队行囊，单独保存战场事实与交付标记，满包不丢失，重复交谈不复制；原主线胜利与六件守途兵装独立。258项定向检查及26张后台界面检查通过，docs2相关文档已同步，未更新安装包。见[接入记录](reports/story-accessories-20261023/README.md)及[界面验收](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/story-accessories-20261023/index.html)。

2026-10-23 守途兵装已接入源码：引霆剑、守约剑、定潮枪、引光剑、曜锋枪、镇关枪按第三至第五章六个固定事件取得；每件一份，既有补给保留。引光剑改为艾琳专用，守约剑仍为胡纳普专用。docs2已补齐新名、能力与来源。319项定向检查和36张后台界面检查通过，未更新安装包。见[接入记录](reports/story-armaments-20261023/README.md)与[界面对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/story-armaments-20261023/index.html)。

2026-10-23 主角专属职业已接入源码：胡纳普在H43安全停塔后进阶为破晓勇士，基础移动6、剑弓兼用并补足属性；艾琳在H48验证后进阶为引光剑使，基础移动5、补足属性与抗性，并以术法精熟降低已学攻击法术费用。等级、经验、训练和当前HP保留。155项定向检查与28张宽窄屏后台截图通过，第一章现有记录正常读取。见[接入记录](reports/hero-professions-20261023/README.md)及[界面对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/hero-professions-20261023/index.html)。本轮未重新导出应用。

2026-10-23 第五章环境再次复核：七图与六处据点逐一检查，只修正M52露天桥面、F51室内石地及必要据点空间，五张战场原图保持。室内石地／神宫大理石／木地与露天砌石明确区分，记录室改同占地书架，水渠与蓄水池名称同步。世界地理保留前章修订，终战恢复日照时不回退旧地表。人物动画和战斗规则保持。两轮逐关14场通关，并从本轮第四章真实完成记录连续完成七战、合流和22页结局。见[第五章环境前后对照与实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter5-environment-20261023/index.html)，[最新独立桌面包](dist/RevengeMemories-Chapter5-Environment-20261023.app)。材质0.10.15，软件仍0.10.3；流程文档1.20，未更新手机包。

2026-10-23 第四章环境一致性修订：十图、世界图与十个战后据点及H10营站逐一核对。寒区与日照带分开，沙城／盐原／湿沼各用对应地表，黑昼与祭所局部修复按剧情标记衔接；日塔控制室、观测台东楼改室内石地、连续墙体与设备。九图必要修正、M42原样保持；人物动画、部署、数值和交互规则保留。十图两轮逐关通关，另验证第四章收束与第五章入口；进入第五章继续沿用已确认的高地雪地与局部保护。见[第四章环境前后对照与实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter4-environment-20261023/index.html)，[第四章独立桌面包](dist/RevengeMemories-Chapter4-Environment-20261023.app)。软件仍0.10.3，材质0.10.14；流程文档1.19，本轮未更新手机包。

2026-10-23 第三章环境一致性修订：八张战斗地图、大地图与九处据点按剧情核对，六图修正、M31/M32保持。西大陆延续日返后自然光，东线盐原继续黑昼，盐原营地与会合营站的世界/据点材质对应；工房剖面用室内工作台与石地替代整栋营房屋顶。人物动画、战斗规则、部署和交互坐标保持。八图两轮逐关通关，并从本轮真实战后记录确认双军会谈与第四章入口；额外连续尝试的驾驶停滞如实保留。详见[第三章环境前后对照与实机记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter3-environment-20261023/index.html)。[第三章独立桌面包](dist/RevengeMemories-Chapter3-Environment-20261023.app)采用0.10.13环境素材，软件仍0.10.3，本轮未更新手机包。

2026-10-23 第二章环境一致性修订：核对全部八图、大地图与七处据点；修正船医补给格、低矮船舱、囚舱木地、军港牢室石地、海洞灰岩主巷及黑昼光照。F24、F26战斗地图保持原文件，第一章及其他章节地图保持。世界按故事时间选择底图：第二章前段西大陆保留第一章冬景，押送舰战后确认后才显示西大陆日返转暖与东部黑昼，西岸神幕附近的古道仍有自然光；据点的接岸船只、甲板边缘、灯庭和仓库按用途修正。部署、数值、交互规则与人物动画沿用。见[第二章环境前后对照与验证记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter2-environment-20261023/index.html)，流程文档v1.17、材质修订0.10.12-environment；本轮未更新手机包。

八图两轮共16场最终普通输入通关，覆盖救援、守灯、引航者与居民船接应；另从本轮第一章完成记录接续全部八战并进入第三章，包含一次正常重试，保留真实伤情；早期失败与分段续行范围在报告中说明。规则、材质、章节显示与独立包检查通过，24张战斗、21张世界与7张据点实机视口用于验收。[第二章独立桌面包](dist/RevengeMemories-Chapter2-Environment-20261023.app)已签名，全部40张地图及新资源与当前源码一致。

2026-10-23 第一章气候一致性修订：M12—M15、S12五处外景使用雪地、雪林、冬岩和积雪建筑，保留泥道、石坪、木桥及牢室石地；M11雪原与S11室内矿道保持。世界行走与全图概览在第一章日返前显示寒季，日返完成后恢复原世界外观；H02/H03/H05/H06/H07/H09室外据点同步冬季，H04/H08室内保持。地图尺寸、逻辑图格、部署、交互、目标、数值与现有动画保持，仅调整气候美术和显示分支。见[第一章气候前后对照与验证记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter1-climate-20261022/index.html)。流程文档v1.16、五图材质修订0.10.11-climate，战术修订仍沿用各图原值；第二至五章保持，未更新手机包。

六图两轮共12场普通输入复测通过；另从真实M11通关记录连续完成后续主线与两支线、日返及第二章入口。首次三人先入矿道的失败记录保留，最终路线先完成粮站和押送所招募，再返回支线；没有调整游戏规则。规则、素材范围、季节切换及独立包检查通过，后台截图覆盖战斗、世界与据点。[第一章独立桌面包](dist/RevengeMemories-Chapter1-Climate-20261022.app)已签名，验证细节见上方报告。

2026-10-22 室内外空间修正与40图材质复查：旧书库按原剧情重做为去顶室内；同时修正第五章病房门内救援、桥头接岸、下层控制厅、层间阶梯和高台边界。全部40图逐张核对地面用途，前四章另有9图仅修正材质/开门后贴图，24图完整保留，含M11/M41。第五章7图两轮逐关通关，另从章首一次完成七战及23页后日谈，无重试；真实伤情保留。见[最新前后对照、40图材质记录与23张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter5-spatial-20261022/index.html)、[独立桌面包](dist/RevengeMemories-Chapter5-Spatial-20261022.app)。流程文档v1.15，空间/材质修订0.10.10-spatial/material，43个核心文件及人物动画与本轮前逐字一致，软件仍0.10.3，未更新手机包。

2026-10-22 第五章构图与战术重设计：M51/M52、F51/F52、S51、J53/J54七图完成内廷双病房、三段桥、地下修复院、日宫水庭、旧书库、两军前庭和神座重构。七图两轮实际按键复测通过；另从第四章真实记录连续推进至完整后日谈，合流11人终战全存活。旧书库驾驶顺序停滞从同一T91状态续行，无重试或重开。见[前后对照、战术说明与23张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter5-redesign-20261022/index.html)、[独立桌面包](dist/RevengeMemories-Chapter5-Redesign-20261022.app)。流程文档v1.14，地图0.10.9-ch5，程序版本仍0.10.3；其余33图、剧情、数值和动画保持，附带修复失效目标导致的战斗预览报错，未更新手机包。

2026-10-22 第四章构图与战术重设计：保留已确认M41雪峡样板，重构其余9图的铁骑营地、日塔院墙、王都门楼与护院、沙城双井、观测台、沼泽干岛、沉没祭所和两条支线。全部10图完成两轮实际按键复测，另从第三章真实完成记录推进至第五章；王都自动策略停滞后从同一T91状态续行，无重试或重开。见[前后对照、战术说明与30张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter4-redesign-20261022/index.html)、[独立桌面包](dist/RevengeMemories-Chapter4-Redesign-20261022.app)。流程文档同步至1.13；九图标记0.10.8-ch4，M41保留0.10.4-m41，程序仍0.10.3；剧情、数值、规则和动画沿用，未更新手机包。

2026-10-22 第三章构图与战术重设计：M31—M33、F31—F33、S31/S32八图完成街区救援、军需截运、沿海石堡、码头盐路、提炼水庭和双院支线重构。八图两轮实际按键复测通过；从第二章真实完成记录接续，在盐路一次正常重试后完成D33并进入第四章，既有伤情保留。剧情、数值、规则和现有动画沿用，其余32图保持。见[前后对照、战术说明与24张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter3-redesign-20261022/index.html)、[独立桌面包](dist/RevengeMemories-Chapter3-Redesign-20261022.app)。流程文档同步至1.12；地图标记0.10.7-ch3、程序仍0.10.3，未更新手机包。

2026-10-22 第二章构图与战术重设计：F21—F26、S21/S22八图完成双舰接舷、囚舱、礁岛渔村、灯庭、军港、海洞与居民船水道重构；第一章和其他章节保持。八图两轮实际输入复测通过，另从上一章真实完成记录连续推进第二章并接入第三章，军港测试策略停滞保留原进度续行后完成。见[八图前后对照与24张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter2-redesign-20261022/index.html)、[独立桌面包](dist/RevengeMemories-Chapter2-Redesign-20261022.app)。地图标记0.10.6-ch2、程序仍0.10.3；剧情、数值规则与动画沿用，未更新手机包。

2026-10-22 第一章构图与战术重设计：按已确认的M41方法完成M12—M15、S11/S12，M11保持原样。重排粮台、两岸囚院、营帐庭院、海崖塔堡、矿厅及诊所村，并同步部署、敌军、救援对象和交互坐标。六图两轮实际输入复测与从M11通关记录到第二章入口的主线接续完成，剧情、规则和现有动画保留。见[六图前后对照与18张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter1-redesign-20261022/index.html)、[独立桌面包](dist/RevengeMemories-Chapter1-Redesign-20261022.app)。地图标记0.10.5-ch1，程序仍0.10.3；未更新手机包。

2026-10-22 M41单图重设计样板：允许坐标协同调整后，重构为西北村落—斜向雪峡—主桥／林桥—东南南口。仅M41变化，其他39图保持；剧情、数值与动画沿用。两种实际输入走法分别14、16回合通关，三组居民全部存活、出阵8人无人濒死，战后接续正常。见[前后对照与8张实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/m41-redesign-20261022/index.html)。独立[桌面样板](dist/RevengeMemories-M41-Sample-20261022.app)已导出，已获用户确认；第一章推广见上方新报告；手机安装包未更新。

2026-10-22 后续地图优化：第3—5章剩余25张地图完成街区、道路、林地、雪峡河桥、沼泽干岛与神宫院落调整；M11及前两章14张已审地图保持原样。经过两轮实际输入检查，最终25图逐关通关、战后接续与终局后日谈完成。见[前后对照及55张实机视口](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/map-polish-late-20261022/index.html)、[全部40图展示](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/battle-maps-20261021/index.html)。独立桌面包：[RevengeMemories-LateMaps-20261022.app](dist/RevengeMemories-LateMaps-20261022.app)。本轮未更新iPhone安装包，手机0.10.3不含这次后续25图的修订。

2026-10-22 iPhone操作细化 **0.10.3** 已安装到连接的iPhone 16：[安装包](dist/RevengeMemories-0.10.3-iPhone-Controls-20261022.ipa) · [画面与检查记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/iphone-refine-20261022/index.html)。方向键改为四向等距的十字布局，按键36×36，左侧加宽、画面右移；菜单按钮显示回合，战斗中移除独立保存、保留“保存并返回主菜单”；世界全图支持1／2／3倍缩放、拖动、长按方向移动与复位。触控、后台画面、保存续玩和成品包检查通过。2026-10-22 11:06完成覆盖安装；已备份并确认手机两个存档及各自恢复副本安装前后逐字节一致，未做真机触摸试玩。等距十字外接区域为108×108，中央区域不触发；未进行真机误触率比较。

2026-10-22 iPhone横屏修复 **0.10.2** 已安装到连接的iPhone 16：[IPA](dist/RevengeMemories-0.10.2-iPhone-UI-20261022.ipa) · [画面对照与测试记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/iphone-layout-20261022/index.html)。按真机截图的安全区，中间区域从326扩至406逻辑像素、保持4倍整数显示；两侧按键重排，增加“切换我方”和战斗动画“按住加速”。据点提示避开人物与交互标记，战前HP格统一尺寸、中文与数字使用清楚的12像素字形，战斗菜单增加“保存并返回主菜单”。新版包含下述地图修订；已核对手机两个记录及恢复副本安装前后逐字节一致。交互与画面完成后台等比例检查，手机锁屏时不激活的启动尝试超时，未声称完成真机触摸试玩。

2026-10-22 前两章地图优化：M11保持原样，M12—M15、S11/S12以及第二章八图共14张完成道路、建筑、树林、河桥、甲板和海岸调整。全部逐关实际输入通关，并检查结果返回与世界道路接续；F22保留长回合续玩证据链。见[前后对照与实机复查](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/map-polish-20261022/index.html)、[全部地图展示](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/battle-maps-20261021/index.html)。独立桌面包为[RevengeMemories-MapPolish-20261022.app](dist/RevengeMemories-MapPolish-20261022.app)，程序沿用0.10.1、地图标记0.10.2。该地图专项当时未重新导出iPhone版；上方0.10.2横屏修复包已包含这些地图修订。

当前开发入口：`scenes/main.tscn`。当前源码与已确认安装的iPhone版本均为 **0.10.3**；最新地图专项桌面应用为上方Chapter3-Environment包；iPhone操作细化任务本身未重新导出桌面应用。

此前的2026-10-22 iPhone 0.10.1本地安装版：[RevengeMemories-0.10.1-iPhone-20261022.ipa](dist/RevengeMemories-0.10.1-iPhone-20261022.ipa)。包含导出当时的40张战场数据，使用男主头像图标。iOS 入口为 `scenes/phone.tscn`，在独立视口外放置方向、确认、返回、菜单和状态按钮；桌面入口保持原场景。横屏按整数像素缩放，避开设备安全区；手机存档位于本应用沙盒内。已对已连接的 iPhone 16 完成开发签名安装，签名有效至2026-10-29 00:28（北京时间）。触控、后台布局及成品数据一致性记录见 `reports/ios-20261022/`；未代替用户进行真机流程试玩。

0.10.1接入最近已确认的骑兵、骑士、术法师、咒法师、大骑士和乡勇修订，共16组地图及6组战斗身体、148条攻击程序。骑士左右行走采用四阶段循环，乡勇侧向空手屈肘，双方骑兵投枪配色、法师帽檐与法术蓄力／收尾同步。史莱姆直接包覆实际对战目标，验收示例角色不进入游戏；原结算时刻与一次结算保持。包含下述战后回血、整备字体和五槽保存修复，见[接入与测试记录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/recent-art-20261021/index.html)。

2026-10-21整备UI修订：行囊领取、职业／武器列表、适配提示、属性比较、装备特性和按钮改用原生12像素中文；窄屏名单分两行、长说明分页，保留完整增减和条件。部队整备的“保存进度”统一进入五槽选择，已有记录须确认覆盖，取消不写入；删除该菜单的“返回标题”。已包含在0.10.1测试应用。见[字体与保存入口对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/equipment-clarity-20261021/index.html)。

2026-10-21战后HP修复：正常正式成员在胜利结算、升级成长后即恢复至当前最大生命，“部队状态”同步显示真实满血；旧的战后或整备存档读取时自动补齐。战斗中途与失败读档保留伤势，濒死成员仍为0HP并沿用专门救治规则。已包含在0.10.1测试应用。见[定向检查与画面对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/postbattle-hp-20261021/index.html)。

2026-10-20源码命名修订：完整已确认方案的11个己方新名与3个敌方新名已全部接入，包括乡勇、壁垒卫士、术法师→博学术师、疗愈师→济世术师和三条修订确认路线；敌方使用咒法师、移形术师、召魔师。统一配置为 data/class_names.json，职业显示与转职使用同一表，旧存档无需迁移。普通村民、宗教身份、剧情神官称号与原版资料保留，数值和转职条件保持现状。原0.9.0安装包保留；0.10.0新包包含当前职业显示名。

0.10.0接入第五章七战、六个据点、两军名单与独立归属、普通攻击有效的终战及可继续的结局。新增神宫建筑、铺地与结局海岸图。2026-10-21已按反馈降低八个建筑／装置的饱和度，当前包与预览同步为灰青、旧黄铜色调。两轮真实输入试玩、定向状态和后台画面检查详见[第五章交付与两轮验收](docs/第五章交付与两轮验收.md)及[实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter5/index.html)。沿用现有角色待机、移动和战斗代码。

0.9.0接入第四章8场主线、2场支线及10个战后据点。地图按连续道路、实际门前交互、取水台、干地与修复环廊制作；支持先夺塔后等东岸步骤、投送援军快照、赛琳招募与D42后最后一份共享救治。完成两轮输入试玩与后台画面检查，详见[第四章交付与两轮验收](docs/第四章交付与两轮验收.md)和[实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter4/index.html)。现有动画不变，保留五槽记录和装备预览。

0.8.15为行囊领取增加职业、当前装备、适配条件与换装前后属性比较；增加与降低分别显示带符号的数值，确认后旧装备退回本队行囊。盾、戒指和法器的条件特性可单独查看，不适配时禁止换装。见[行囊换装预览](reports/equipment-preview-20261020/README.md)。

0.8.14修复护送单位遇险截短路径后停在友军格内、两组流民重叠而看似少一人的问题。读入旧战斗记录时自动将重叠的护送单位移至就近可达空格，保留血量、行动状态、回合与任务进度；同样修正第二章护送分支。说明与针对性检查见[流民重叠修复](reports/m11-overlap-20261020/README.md)。

0.8.13新增雪海首页、开始／继续游戏和五个独立记录槽，显示记录时间；S菜单可选槽保存，旧单文件原件保留。对白与敌方回合续接、覆盖取消、写入失败和旧档兼容已完成两轮针对性检查。设计、动画、实机截图与测试包供本轮确认，详见[首页与五槽记录交付](reports/journey-home-20261019/README.md)及[角色重绘确认页](../art-review/character-expansion-20261018/index.html#journey-home)。

以下为此前的开发记录。

当前接入状态以 `data/reviewed_animations.json`、`data/party_visuals.json` 和 `data/portraits.json` 为准。人物视觉验收以用户最近反馈为准；旧版“预览认可”、旧演示和自动检查计数不代表所有角色均已验收。

2026-10-19 清理覆盖当天五次提交和当前工作区，保留正在修改、新增的美术资源及原稿、帧图、交付文件，只删除确认过期且与提交一致的演示、对照图和导入前备份。没有回退玩法或美术改动，没有重写 Git 历史；记录见 `reports/cleanup-20261019-evening/summary.json`。

## 当前内容

正式世界图 39 据点、40 路线；可操作序章、第一章7场、第二章8场、第三章8场、第四章10场战斗，加第五章7场，共40场。第三章包括两队各3场主线、2条救援支线、两路独立切换、重逢与营站会谈、共享救治及当面物资交接。第四章完成页可开始第五章。第五章两队各两场主线、旧书库支线、两军前庭、神座与实际人物后日谈均可玩。剧情设定以 `../docs2/` 为准。独立存档保留成长、经验、装备及濒死救治规则，不覆盖根目录参考复刻工程。

当前角色运行资源由 `data/reviewed_animations.json`、`data/party_visuals.json`、`data/m11_party_motion.json`、`data/portraits.json` 管理。主角大世界使用同一套剧情地图资源；职业战斗身体共享。此处只说明当前接入状态，不认定画面已获验收。

第二章完成菜单可选择“开始第三章”。西街脱围后按S切换队伍；两队完成调查并分别抵达营站后进行会谈。原第二章存档可直接接续，两队成长、装备和伤情保留。第三章完成菜单可开始第四章，两队从会合营站独立出发；安全停塔、王都胜利和祭所验证齐备后，由营站信使确认收束。

[第三章两轮验收](docs/第三章交付与两轮验收.md) · [第三章实机截图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/chapter3/index.html)。本章沿用既有移动与战斗动画；诺娅静态画像复用现有参考资源。

## 可复用输入与工具

- `source/characters/original-motion/`：保留原始战斗程序和职业身体帧。战术行走采用 `../art-review/character-expansion-20261018/source-input/corrected-tactical-walk/overlay.json`；早期混用 CHR26 的 original-walk 不可作为真实战术动作依据。战斗提取的修正见同级 `corrected-ally-motion/overlay.json`。
- `source/characters/portrait-bases.json`、`portrait-bases/`、`portraits-generated/`：可复用画像输入、生成原图与记录。
- `source/characters/map-bases.json`、`map-bases/`：仅用于重建当前未验收的发色绑定，不作为新的动作参考。
- `tools/extract_character_motion.py`：原始战斗程序提取；修正参考见上述 source-input。
- `tools/build_map_identities.py`：现有地图角色发色绑定；不改四肢或动作时序。
- `tests/map_identities.gd`、`tests/map_identity_play.gd`、`tools/capture_map_identities.gd`：当前资源检查与后台复核。

运行：双击本地测试包或 `运行游戏.command`。逻辑检查优先 headless；图形检查仅使用 `bash tools/capture_campaign.sh`，必须保留防抢焦点保护。`tools/package_local.sh` 导出本地测试包。

横屏按实际窗口扩展逻辑视口，像素等比整数缩放；移动端仍为画幅模拟，未交付移动端安装包或真机验收。

## 当前规则与保留说明

- [前两章武器与投放设定](docs/前两章武器与投放设定.md)
- [第一章升级属性规则](docs/第一章升级属性规则.md)
- [濒死与前两章泉水救治](docs/濒死与前两章泉水救治.md)
- [第二章交付与验收](docs/第二章交付与验收.md)
- [仓库文件保留说明](../docs/仓库文件保留说明.md)
- [本次清理范围和数量](reports/cleanup-20261018/summary.json)

废弃人物试验、旧接入脚本、旧连续截图和重复应用备份已清理。已提交内容仍可从 Git 历史恢复；不重写历史，也不把旧画面的自动检查结果当作当前视觉验收。

## 治疗MAP（2026-11-04）

疗愈师与济世术师增加8／10格单体MAP治疗，三档HP与移动代价、每人每场三次、强身物防+2及2／1回合图标已接入。地图详情与完整人物详情同步显示绿色加防文案；支持存读档、回溯、重试与演习。动画1.20／1.40秒，配套已核验恢复音效。[接入记录与143项专项检查](reports/healer-map-20261104/README.md)，[正式渲染预览](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/healer-map-20261104/integration.html)。

## 主角MAP（2026-10-29）

胡纳普、艾琳的MAP已接入战斗菜单；五组地图演出约1.10～1.45秒，配套本地生成音效。每场分别免费1次、付代价2次，进阶形态与装备弓自动对应。规则与验收见[MAP接入记录](reports/map-skills-20261029/README.md)，有声预览见[正式接入页](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/map-20261029/runtime.html)。
