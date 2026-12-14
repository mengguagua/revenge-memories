# 战斗特效与音效接入对照

打开上级目录的 index.html 即可离线比较。点击「新版音效」或「原版音效」可从头试听同一段动画。示例来自 [PixelFX](https://patch-gg.github.io/pixelfx/) 的[本地技能工具包](https://github.com/patch-gg/pixelfx#the-skill) 0.3.0，保留 LICENSE 与 NOTICE.md。网页中的 PixelFX 画面由对应原模块在本地渲染，没有录制网站或直接嵌入外部脚本。

## 正式游戏

网页默认播放游戏接入前后的后台实录。场景下拉提供 9 组输入，另可选「此前确认稿」。每组对照按命中和逐格扣血对齐，左右均为游戏画面。新旧音轨分别取自各自的 Godot 混音，按命中波形修正后台录音延迟，整轨移动，保留原音量和声部间隔。切到 PixelFX 时仅替换左侧画面。

游戏从 actual/data/battle_fx.json 读取 16 条普通攻击配置。艾琳转职前后的风刃共 12 条，依原来的动作时钟在第 78 拍出手，第 92 至 97 拍命中。石翼兽和神躯各有近、远两条。近距日冠聚光按两种站位分别绘制。每招有蓄力、出手、命中三段声音，未命中或未扣血时不播放冲击音。仅这三招的逐格扣血提示降低 10 dB。游戏不依赖对照目录。

接入素材使用 effects 和 sfx 中的确认稿。在下文设置 R、T、G 并创建 PixelFX 工作目录后，运行 `PIXELFX_ROOT="$T/pixelfx-work" node "$R/source/bake.mjs" --short-beams "$T/short"`，再执行 `python3 "$R/source/install.py" "$T/short"` 以及 Godot 无窗口导入。若重新生成全量战斗资源，请在原导出程序完成后执行这两步。

复录正式游戏时，使用 `python3 "$R/source/prepare_game.py" "$T"` 生成只采样的录制脚本和 all.json。分别对接入前后工程执行下文启用后台保护的录制命令，输入改为 all.json，输出为 before 和 final，无需 TRIAL_DIR 或 TRIAL_SFX。以 `python3 "$R/source/pack.py" "$T" --game` 核验并打包画面，用 `"$DSP" "$R/source/game_audio.py" "$T"` 生成两版音轨。qa/game.json、game-audio.tsv、game.tsv、runtime-atlas.tsv 分别记录结算和站位、音轨对齐、对照画面和游戏图集信息。

## 此前确认稿的演出与结算

| 战斗角色 ID | 武器或法术编号 | 施放与命中 | 目标生命 | 参考 |
|---|---|---|---|---|
| eileen | 27 风刃 | 举手聚风，第 78 帧释放，第 92 帧斜切 | 40 → 27 | Leaf storm、Scythe reap |
| preview_3_enemy | 1002 碎岩喷吐（远距） | 石翼兽张口，第 20 帧吐出岩块，第 34 帧碎裂 | 40 → 29 | Boulder |
| preview_21_enemy | 1006 日冠聚光（远距） | 神躯抬头，第 20 帧释放光束，第 34 帧展开背光 | 40 → 29 | Arcane beam、Sunburst |

帧号按游戏动作 tick 计。碎石回弹、刃尾分解和散射光均无伤害回调。每招只录制一个指定站位、职业和距离的输入。原版直接录制当前 Godot 手机场景，试作版只在录制进程内替换三条演出配置的前后景。独立试作未加入正式包。图集定位只适用于表中站位。

游戏回放采用 60 Hz 时间轴，取最接近的实录帧。以重制版为主，对齐命中和每格生命变化，保留一条游戏实录音轨。参考使用各自的原速和默认配色。Boulder、Scythe reap 与 Arcane beam 按第一次命中对齐，两端时间不足时停留在首尾帧。Leaf storm 与 Sunburst 是循环效果，按原速展示，不比较命中时刻。各示例用途不同，文字评价是对部分视觉特征的主观判断。

## 音效试听

原版保留此前的 Godot 录音。新版将每招拆成蓄力、出手、命中三段，位置由 sfx/cues.json 绑定到游戏命中时钟，命中声仅在造成伤害时响起。音色由本地 Stable Audio 3 Small-SFX 生成的素材与合成声分层混制。风刃随角色朝向从右向左移动，碎岩的六个大石块按原动画的落地时刻发声，日冠聚光从收拢的泛音过渡到光束和星点。

九段音效已经过独立 Godot 战斗验证。为排除后台录音延迟，网页使用同一批 WAV 按原实录画面的命中帧和每格生命变化重新混音。新版沿用游戏的扣血采样，仅将提示音降低 10 dB。浏览器不自动播放，点击音效按钮即可听到选择的音轨。左侧切换 PixelFX 时仍播放游戏音效。试作不改正式包或全局音量。

## 在接入前的工程中复现此前确认稿

从工程根目录执行以下命令。使用全新的临时目录，防止沿用之前的录制。需要本机的 Godot、Clang、PixelFX 技能、Node、Python 3 与 Pillow、FFmpeg。保留项目现有的 20261107 对照采样工具及输入。录制前必须启用项目的后台窗口保护。

```sh
set -e
R="$PWD/art-review/character-expansion-20261018/pixelfx-three-20261214"
T="$(mktemp -d /private/tmp/triad.XXXXXXXX)"
G=/Applications/Godot.app/Contents/MacOS/Godot
python3 "$HOME/.codex/skills/pixelfx/scripts/pixelfx.py" workspace "$T/pixelfx-work"
PIXELFX_ROOT="$T/pixelfx-work" node "$R/source/bake.mjs" --refs "$T"
python3 "$R/source/prepare.py" "$T"
xcrun clang -dynamiclib -framework Cocoa actual/tools/background_guard.m -o "$T/guard.dylib"
"$G" --headless --path actual --check-only --script "$T/capture.gd" --log-file "$T/check.log"
for PASS in before final
do
  FX=""
  if [ "$PASS" = final ]; then FX="$R/effects"; fi
  env DYLD_INSERT_LIBRARIES="$T/guard.dylib" REVIEW_CAPTURE_JOBS="$T/jobs.json" REVIEW_CAPTURE_OUT="$T/$PASS" TRIAL_DIR="$FX" "$G" --path actual --audio-driver Dummy --rendering-method gl_compatibility --log-file "$T/$PASS.log" --script "$T/capture.gd"
done
python3 "$R/source/pack.py" "$T"

# prepare.py 已从游戏目录补齐共用的图集和音效。独立母带保存在 sfx 目录。
DSP="$HOME/gaocc/project/Qwen3-TTS-12Hz-1.7B-CustomVoice-bf16/.venv/bin/python"
env DYLD_INSERT_LIBRARIES="$T/guard.dylib" REVIEW_CAPTURE_JOBS="$T/jobs.json" REVIEW_CAPTURE_OUT="$T/sound" TRIAL_DIR="$R/effects" TRIAL_SFX="$R/sfx" "$G" --path actual --audio-driver Dummy --rendering-method gl_compatibility --log-file "$T/sound.log" --script "$T/capture.gd"
python3 "$R/source/mix.py" "$T/sound" "$DSP"
```

如需重新生成音色，在音效验证前依次执行 `"$DSP" "$R/source/sound.py" "$T" --generate` 和 `"$DSP" "$R/source/sound.py" "$T"`。DSP 解释器只提供 NumPy、SciPy 和 SoundFile。生成素材使用独立的本地 Stable Audio 3 MLX 环境。qa/sound.json 记录声部触发、游戏录音匹配、血格、声道和真峰值检查。

qa/verified.json 记录两版共用的战斗输入、角色生命变化和声音顺序等校验结果。qa/atlas.tsv 及 qa/media.tsv 记录运行图集、切换图标和回放帧的尺寸与文件大小。
