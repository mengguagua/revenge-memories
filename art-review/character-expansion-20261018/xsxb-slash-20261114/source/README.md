# 普通剑斩 · XSXB 两段刀光 V2

这是独立美术对照，不是运行资源，也未安装 Godot 三维插件。

- 当前侧：本次从当前 `actual/` 工程后台运行 `battle_animation.play` 录制的胡纳普未进阶、铜剑普通近距攻击。
- 候选侧：同一次录制的同一帧；预览底片暂去掉外置 `slash` 层和帧8中的粉色刀弧，再在V2中逐像素还原第一段原刀弧及其遮挡顺序，仅重做第二段。保留原受击特效、人物残影、一次命中和扣血。
- 方案：将 XSXB 的条带采样、年龄UV、纹理填满、宽度收尖和溶解公式移植为二维离线三角形光栅化。V2实际复用上游分股、碎羽和双层纹理生成器，在128×32逻辑网格制作纹理；直接在256×128战斗区渲染，有限色阶，不从高分辨率插画缩小。普通铜剑不使用烟雾、火焰、折射或额外命中。
- 动作映射：`hunapu` → 铜剑普通攻击 → `reviewed/hunapu-battle/original_class_21_normal` → 源程序90帧一次结算。第一段沿用原帧8的刀弧；第二段按原接续时段展开分股主体、高光、侵蚀及少量切向碎光。两段是一次命中的视觉阶段，不是两次攻击。
- 后台保护：从引擎启动前加载 `actual/tools/background_guard.m`，禁止显示窗口、置前和获取焦点，所有画面来自SubViewport。
- 手机画面为当前Godot手机布局后台渲染，非iPhone录屏。未安装或更新iPhone。预览无声。

## 重现

在项目根目录执行：

```sh
CAMPAIGN_CAPTURE_LOG=/private/tmp/xsxb-slash-capture.log bash actual/tools/capture_campaign.sh "$PWD/art-review/character-expansion-20261018/xsxb-slash-20261114/source/capture.gd"
node art-review/character-expansion-20261018/xsxb-slash-20261114/source/bake-xsxb.mjs
python3 art-review/character-expansion-20261018/xsxb-slash-20261114/source/build-v2.py
node art-review/character-expansion-20261018/xsxb-slash-20261114/source/browser.mjs
```

`source/capture/`保留本次原始录制，`media-v2/`保存V2无损播放图集、透明刀光图集和完整手机对照视频。`source/recipe-v2.json`保存配方、逻辑像素规格、时间与锚点；不能直接作为现有游戏配置导入。

`qa/assets.json`逐图记录尺寸与字节数；`qa/verification.json`核对一次结算、战斗区边界及当前463个core/data文件摘要；`qa/browser.json`记录实际网页检查。只检查此次样板，不执行玩法全量回归。

## 上游

[XSXB-Slash](https://github.com/sparklecatta-lang/XSXB-Slash)，MIT，Copyright (c) 2026 sparklecatta-lang。使用的参考文件与许可完整保存在`source/upstream/`，blob SHA见`ORIGIN.json`。这里借鉴和移植算法，未把网页演示宣称为已移植的游戏插件。当前侧已有PixelFX效果属于游戏现有资源，本次未重新分发其库。

## V1否决与V2修正

用户反馈V1比现有效果更基础，且删掉现有两段结构。V1仅为过度简化的单条细弧，不能代表完整XSXB工具的视觉上限。V1资源、配方和播放器保存在`../v1/`；V2保留首段，只重做第二段，等待用户视觉判断。


## V3：原工程完整效果直接烘焙

用户要求完整效果，V3不再使用Python刀弧渲染器，也不量化色阶或减少粒子。`upstream-full/index.original.html`是保存的原网页源码；`upstream-full/index.html`只将CDN改成本地固定Three.js 0.160.0依赖，并追加`full-capture-bridge.inc.js`，不改原几何、GLSL、粒子系统和后处理。原材质与贴图来自作者`examples/fable`，烟雾使用作者原始2048图集的内嵌脚本。

三层材质、HDR 0.85泛光、每段170火星／30液滴／44烟雾保持作者配方。两段各自按原程序时刻触发，镜头投影、位置与时间采样记录在`full-config.json`。完整WebGL输出直接画在当前Godot底片上，再只替换战斗区域。全局光雾会影响人物颜色，这是保留原效果的结果；人物动作和一次结算仍来自同一录制。该版本有意保留平滑光雾与像素角色的混合风格，不视为已完成最终游戏风格适配。

复现：

```sh
node art-review/character-expansion-20261018/xsxb-slash-20261114/source/render-complete.mjs
python3 art-review/character-expansion-20261018/xsxb-slash-20261114/source/build-complete.py
node art-review/character-expansion-20261018/xsxb-slash-20261114/source/browser-complete.mjs
```

`media-v3/`为无损播放图集、完整手机对照和原工程参考动画；`qa-v3/full-render.json`记录真实WebGL版本、三层样本及三种粒子的逐帧存活数量。下载源与摘要见`upstream-full/downloads.json`，XSXB MIT许可位于`source/upstream/LICENSE`，Three.js许可位于`source/upstream-full/vendor/three/LICENSE`。所有这些资源仅在美术对照目录，未接入游戏，也未安装或更新iPhone。
