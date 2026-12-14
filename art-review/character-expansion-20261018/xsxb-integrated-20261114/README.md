# 三职业 XSXB 完整剑光 · 剑轨校准版

入口：[接入前后实机对照](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/character-expansion-20261018/xsxb-integrated-20261114/index.html)。[优化前 XSXB 实录](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/character-expansion-20261018/xsxb-integrated-20261114/index-before-softening.html) 与已确认的 [V3 完整离线样板](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/character-expansion-20261018/xsxb-slash-20261114/index-v3.html) 均保留。

## 角色、动作与结算

| 角色身份 | 动作 | 剑光 | 触发与结算 |
| --- | --- | --- | --- |
| `hunapu` / 角色 1 / 已转职破晓勇士 | 普通剑击 | 蓝 | 下斩姿势 39 在 tick 91；上挑姿势 6 在 tick 112；原 contact tick 95 一次结算 |
| `eileen` / 角色 2 / 已转职引光剑使 | 普通剑击 | 红 | 原挥剑两段；原 contact 一次结算 |
| `class_id=10` 剑豪，敌我双方 | 普通剑击 | 银白主线／暗橙余光 | 原挥剑两段；原 contact 一次结算 |

只替换普通物理剑击的表现。按用户追加要求，所有必杀事件（含主角演出及剑豪 source critical）均排除 XSXB，`critical_cinema.gd` 已恢复接入前的原配方调用；对照页两组必杀已重新录制并标注恢复。主角身份继续由 `HeroProfessions.advanced` 核实；弓、法术、远程雷剑和未转职形态维持各自表现。没有额外出牌、连击、伤害或觉醒能力。剧情、存档和结算规则没有改动。

用户确认其它效果后，仅进一步调整剑豪：银白主线保留，加入少量暗铜橙余光，泛光增益由 0.56 降至 0.44，提升高光压缩，并轻微降低材质亮度。每职业参数独立覆盖，破晓、引光、剑轨、持续时间与必杀均保持确认状态。剑豪敌我两组已单独重录；`qa/silver-orange.json` 记录范围与保留项核对。

## 播放方式修正

原页面默认勾选“循环攻击片段”，在命中附近跳回，容易误解成游戏在反复攻击。现已取消默认循环，首次点击“播放一次”从实录开头播到结束即停；只有主动勾选“循环整段实录”才会循环。破晓普通攻击的 4.20 秒是整段实录，包含准备、挥剑、扣血、收势及录制留白，并非多次攻击。完整手机画面自动适应画框，避免横向裁切血条和角色。

## 亮度、可见时间与破晓上挑

原始烘焙完整保留。运行阶段以柔和的高光压缩降低刺眼白块，保留各自的蓝、红、银白层次。剑光本体的取样放慢，粒子尾段继续较快消散，避免把烟雾整体拖成数秒。`source/presentation.json` 是参数源，由 `source/tune-presentation.py` 安装到运行配置。

破晓第二道原先错误地安排在命中前，未对应真正的上挑。现由实际姿势 6 推导，在命中后约 0.283 秒触发，朝上挥出，强度为第一道的 0.72、尺寸略小。上下两道分别有清楚的本体和尾迹，仍只有原来的一次伤害结算。主剑光的密集采样区间实录可见约 0.15–0.20 秒，见 `qa/softening.json`；这不是整段攻击时长。

宽泛光使用额外 32×16 的低频采样延续边缘，完整材质与火星继续使用原 512×256 烘焙，防止缩放和上下镜像时出现矩形接缝或边缘火星被拉成直线。没有重画成基础刀弧。

## 剑柄、剑尖与走向校准

已核对五段实际斩击：破晓下斩／上挑、引光下劈、我方与敌方剑豪下劈。之前统一以受击者为位置基准，导致光效偏高、偏离剑身，尺寸与各自剑长也不一致。现在以原角色图集量取的护手中心和钢刃尖端为基准，逐帧注册到原 XSXB 对应的武器发射边。原三层材质、纹理与粒子均保留，调整的是其空间变换。

`source/weapon-anchors.json` 保存各姿势的原图坐标；`source/source-sword.json` 是原 WebGL 场景在实际烘焙镜头下的剑柄／剑尖投影，由 `node source/bake-runtime.mjs --anchors` 提取。运行时使用真实动作的位移、密度和 OAM 镜像补偿，按每帧武器轴线计算变换。下斩与上挑采用相反的曲率方向，敌方再同步镜像。动作结束后的余辉留在最后扫过的位置淡出，不随回位姿势挪动。

[五段实机轴线核对图](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/art-review/character-expansion-20261018/xsxb-integrated-20261114/qa/direction-actual-anchors.png) 中青线连接实际剑柄和剑尖，金圈标示钢刃端点。`qa/direction.json` 逐帧检查原效果发射边的几何注册；误差指标不代表余辉／烟雾亮度中心应贴在剑尖上。完整特效是挥过的路径，因此在收势后仍会短暂停留。

## 完整效果来源

使用 [XSXB-Slash](https://github.com/sparklecatta-lang/XSXB-Slash) 原 `examples/fable`。继承 V3 的原始 Three.js 渲染器、原始 recipe、贴图和噪声算法。保留三层材质、HDR 泛光、170 火星、30 液滴、44 烟雾；运行时调整配色、强度、方向与取样时钟。

`source/runtime-bridge.inc.js` 是配色及分层导出桥；`source/bake-runtime.mjs` 运行原 WebGL 工程。以黑／白背景采样分离普通透明层与发光层，在线性光空间复合到游戏的实时背景。不会把离线截图当作运行背景。每种配色 100 帧、120 fps，原始采样速度 2.8 倍；运行时分开重排剑光本体与粒子尾段的时钟。每帧 512×256，逻辑尺寸 256×128。

运行资源在 `actual/assets/xsxb-slash-20261114/`，配置在 `actual/data/xsxb_slash.json`，播放控制在 `actual/core/xsxb_slash.gd`。MIT 许可与归属随资源保留。完整网页依赖继续隔离在离线对照目录，不进入运行包。

每次播放先解码本配色图集，并在准备动作中提前绑定贴图、预热着色器，避免第一段短剑光被首次上传卡顿吞掉。准备期间仅做单像素背景直通，不显示额外光效；命中与动作时钟仍由原控制器推进。

旧剑弧从原 recipe 删除。引光和剑豪使用已验证的相同身体、无旧弧姿势；破晓分别清除姿势 39 的 664 个独立旧弧像素和姿势 6 的 1114 个独立旧弧像素，包含边缘色，保留身体和武器。源角色大图与原动作时序保持不变。

## 实机录制与检查

- `source/capture-production.gd`：实际手机场景、`battle_animation.play`、音频总线、真实 `commit_strike`；所有存档与日志使用临时目录。前后各独立录制六组，网页只按命中时刻对齐播放，没有给视频补画特效。
- `qa/production.json`：六组 source program、事件、命中、结算、最终血量及手机布局一致。四组普通攻击与两组主角必杀，包含敌方镜像。
- `qa/logic.json`：326 项定向检查，含实际剑柄／剑尖位置、敌方 OAM 镜像、两端注册、曲率方向、上挑姿势与相对强度、剑光持续和结束、必杀完全排除、身体／音频／受击保留、弓／法术排除及资源可加载。
- `qa/direction.json`：五段实际斩击的逐帧空间注册与镜像检查。
- `qa/softening.json`：优化前后实际引擎亮白像素峰值，以及两道剑光的实际取样跨度；`qa/softened-final-frames.png` 为检查图。
- `qa/critical-regression.json`：320 项原有必杀检查，含 14 个必杀程序、实际扣血、死亡、反击、加速与清理。
- `qa/browser.json`：六组切换、同一视频同步、逐帧、慢放；1440 / 390 宽度的文字与控件安全区。按钮选中和键盘焦点使用材质底色与柔和阴影。
- `qa/assets.json`：用途、尺寸、实际字节数和体积说明。运行图集经 `oxipng` 无损压缩；保留原始导出帧。完整烟雾、透明轮廓和泛光优先于压缩到固定字节数。

录制环境为 Apple M1 Max / Godot 4.7.1 Compatibility，后台防抢焦点启动。本轮未安装或更新 iPhone，未做 iPhone GPU 性能测试；三种颜色的贴图按播放需要加载，完整系列的 GPU 常驻开销仍需以后在设备上测量。

复现：先运行 `source/bake-runtime.mjs`，再执行 `python3 source/export-runtime.py`，导入 Godot；录制通过 `actual/tools/capture_campaign.sh` 的后台保护脚本完成。原始 `.rgb` 与 `.wav` 留在 `/private/tmp/xsxb-integration-20261114/{before,after}`，交付 MP4 与记录保存在此目录。`source/build-comparison.py` 生成六组配对视频。
