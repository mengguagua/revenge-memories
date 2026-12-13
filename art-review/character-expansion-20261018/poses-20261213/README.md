# 角色动作复核 · 2026-12-13

验收入口为 [角色重绘 · 全动作对照](../index.html)。[两轮复核明细](audit/index.html) 可以按完整回退、局部调整和原样保留筛选，点击动作回到主页面。原改动已撤销的帧在主播放器上以灰色标出。两侧均取 12 月 12 日版的姿势与位置，也可以在左侧切回原作。

- [盟军弓箭手向右行走](../index.html?action=professions-class-12-ally-maps-tactical-walk--walk-right#motion-player) 默认第 46 帧，恢复原来的双靴。双方地图侧行与方向静止一并恢复，敌军紫衣弓箭手的战斗去帽保留。
- [胡纳普普通攻击](../index.html?action=hunapu-battle--original_class_21_normal#motion-player) 默认第 140 帧，撤销第 137–140、195–198 帧的背影。两段单独的[弓必杀](critical/index.html)仍保留飞行画面。

## 两轮核查

第一轮以 continuity-20261212 保存的游戏图集、选帧、朝向与位移为准，结合角色原动作检查遮挡和姿势。恢复步兵转向、坐骑掉头、重甲回跑、艾琳起落、狙击手战斗持弓和地图脚部等。保留原工程已有的自定义动作、服饰配色和脚底定位。

第二轮看动作切换处及施法与命中画面。撤下提前收手、与弧光脱节及改变衣袖细节的姿势。大骑士回程直接衔接原步态，飞行单位地图只改投影。对照页的战斗特效使用原页面演示层，游戏控制器另行处理效果贴图。核查覆盖本轮修改，未逐场录制所有游戏组合。

[初稿 537 条记录的处理结果](checks/rollback.json) 中 224 条完整回退，150 条局部调整，163 条保留初稿。计数包括距离、先手、重甲目标等变体。复核后 [修改清单](changes.html) 和 [CSV](changes.csv) 剩下 313 条，合并同类变体后 88 项。涉及 28 组形象，含 278 条战斗攻击与法术、4 条战斗待机与反应、18 个地图行走方向、11 个地图静止方向和 2 段弓必杀。战斗修补 21 个原有图格，补用 2 个空格。地图保留 29 格修改，其中 16 格只改脚下投影。

## 数据与检查

游戏使用 actual/data/character_poses_20261213.json。复核版使用 23 张图集，移出的 34 张图集与初稿备份在 audit/initial 中，游戏和播放器均不引用这些图像。source、caster-source、mounted-source、map-source 下的源稿和过程检查图用于存档。当前结果以 [图集记录](checks/atlases.json) 和 [动作记录](checks/library.json) 为准，内含尺寸、字节数、修改格与保留大图的原因。内部帧号从 0 开始，主页面、清单和复核页从 1 开始。

在工程根目录用 Node.js、pngjs 和 oxipng 运行 actual/tools 下的 build_infantry_poses_20261213.cjs、build_caster_poses_20261213.cjs、build_mounted_poses_20261213.cjs、build_map_poses_20261213.cjs。然后运行 check_pose_baseline_20261213.cjs、build_pose_review_20261213.cjs。最后在主预览目录执行 node tools/build-change-list-20261213.cjs，自动核对初稿、生成明细与清单。运行时和页面都不依赖本地服务器。

[游戏与局部预览验证](checks/verification.json) 包含 Godot 无窗口选帧、战斗定位、步态、弓必杀和 1,080 个战斗播放选项、420 个地图播放选项的离线打开检查。[主站验证](checks/gallery.json) 使用无窗口浏览器检查保留项与回退项的加载、选帧、跳转、控件和窄屏排版。针对两条反馈动作，逐帧对比两侧绘制指令。其他回退项核对原差异段首尾，并逐格比对共用图集的像素。未在手机上安装或更新。
