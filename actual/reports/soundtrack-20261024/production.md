# 本地原创配乐制作记录

2026-10-24 完成 28 首：24 首循环 BGM、4 个单次短提示。最终运行 OGG 合计 **16,088,463 字节**，总时长 **1,099.94 秒（18 分 19.94 秒）**。实际曲长记录在 [指标表](tracks.md)，可在 [试听页](https://github.com/mengguagua/revenge-memories/blob/b098c30e5830c92d05b9f7b1548bb4c294f60cb3/actual/reports/soundtrack-20261024/index.html)逐首播放及检查循环接头。

## 生成与素材

- 本地 Stable Audio 3 Small-Music，MLX `sm-music/same-s`；8 steps，CFG 1.5，逐曲固定种子。精确 prompt、seed、生成时间和源文件 SHA-256 见 [generation-report.json](generation-report.json)及 `tracks/`。
- 全程复用已安装模型；开启 `HF_HUB_OFFLINE=1`、`TRANSFORMERS_OFFLINE=1`，不下载权重、不访问收费 API、不改模型环境，不通过 `--play`占用扬声器。
- 原始生成、编辑版及母带 WAV 位于工程根的 `source/audio-20261024/`；该目录有 `.gdignore`，也不在 `actual/`游戏工程中。运行文件仅为 `actual/assets/music/20261024/*.ogg`。
- 生成器原生 PCM16 导出会直接裁去超过 ±1 的音频。本次在工程包装器中保留 FLOAT WAV；全批共有 35,423 个原始越过 ±1 的采样得以保留，再以整体增益处理，避免生成后不可逆削顶。
- 本地 FFmpeg 未启用 libvorbis 编码器，因此复用既有 soundfile/libsndfile 的 Vorbis 编码器，采用 8,192 帧分块写入。没有安装新依赖；运行 OGG 为 44.1 kHz 双声道，Vorbis 压缩级别 0.6。

## 循环与短提示

循环选择按谱通量估计脉冲、四小节倍数周期和两拍窗口的和声/音色/能量相似度搜索接点，使用余弦等增益交叠。源跨度为完整周期加交叠，最终保留完整周期，不因交叠丢掉半小节。不改音高或拉速。

短提示直接生成 6–8 秒源，保留完整起音并搜寻自然低能量尾部，不采用 16 秒持续乐段。最终胜利 6.23 秒、升级 3.75 秒、奖励 5.67 秒、濒死 5.57 秒；四条均检测到自然衰减位置，末尾只加 0.25 秒平滑。

母带以 BGM −18 LUFS、短提示 −19 LUFS 为目标，恒定增益同时保留 −2 dBTP 编码前峰值余量，避免动态限幅器在首尾产生不同包络。瞬态较强的音乐允许略低响度，未为追平数字压扁动态。运行 OGG 经重新解码测得最接近满幅的真峰值为 −1.28 dBTP；无满幅采样、NaN/Inf 或异常内部长静音。

## 验证与限制

逐曲检查实际解码时长、采样率、声道、RMS、LUFS、真峰值、满幅采样、内部静音及循环采样连续性。最终文件大小与 SHA-256、完整循环周期、四个短提示时长、试听页全部 111 个本地链接均检查通过，见 [production-validation.json](production-validation.json)。

**没有可用的本地听觉分析工具，本轮未进行听觉验收。** 算法通过不代表旋律、音色、是否混入人声纹理或乐句接头听感已通过；记录中的 `auditory_review` 全部为 `false`。试听页提供每首完整 MP3 及循环“末尾 6 秒→开头 6 秒”片段，接头没有额外处理，便于直接复核。MP3 只供浏览器试听，游戏使用 OGG。

制作脚本为 `actual/tools/generate_original_soundtrack.py`，按已验证文件哈希续跑，保留已有生成源；修正接点时只重做母带，不重复占用模型推理。游戏音乐路由与 manifest 由接入环节单独维护。
