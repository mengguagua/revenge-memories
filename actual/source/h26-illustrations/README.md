# H26 像素过场

内置 ImageGen 生成 `source-sheet.png`。游戏使用等比切出的六张 280 × 124 图，在对白框上方居中显示。保留生成原稿，运行图用最近邻缩放并做无损压缩。

| 运行图 | 用途 | 字节 |
| --- | --- | ---: |
| warehouse.png | 南岸仓院、文书箱 | 65,089 |
| chart.png | 航海图及军港文书 | 67,055 |
| gangway.png | 登船清点 | 59,841 |
| reef.png | 礁岛安置伤者 | 68,264 |
| dockyard.png | 数月后的海灯岛船坞 | 70,314 |
| stone_gate.png | 小船勘查石门 | 72,033 |

## 生成提示词

An original 2-column by 3-row sprite sheet of SIX independent cinematic background illustrations for a medieval coastal JRPG, NO text, NO lettering, NO UI, NO gutters, NO page frame. Overall canvas 1536x1024 landscape, 6 perfectly equal rectangular panels, strict grid divisions at 50% width and 1/3 and 2/3 height; fill each entire panel. Each cell is designed as a native 280x124 pixel art scene, 16-bit 1990s strategy-RPG limited palette and deliberately chunky coherent square-pixel clusters, very little texture noise, no soft shading, no painterly filter, giant clear silhouettes and good contrast at 240x110 phone logical rendering. Focus all key objects near center so the image also fits narrow viewport. Upper left: twilight old stone harbor warehouse, moored wooden rowboat visible beside a dock through open entry, rough plank table in foreground with simple closed dark wooden document chest, lantern. Upper right: high angled close-up on a wooden table, open document chest at right and big unfolded yellowed sea chart with two simple tiny islands and stone arch route pictograms, bound paper at left bearing small red wax mark with bird feather impression, quill, NO legible writing. Middle left: coastal wooden gangplank on dark blue water under a lantern, a small leather medicine chest beside the plank and two very small anonymous distant worker silhouettes carrying a single occupied stretcher with a blanket, no detail on faces. Middle right: on a different rocky island pebble shore the two anonymous coastal workers carry a stretcher away from a moored wooden cargo boat. Lower left: medieval island dockyard, open-sided dark timber roof under daytime gloomy slate sky, lit iron lamps in a line, a table with a few folded paper records and a little empty medicine chest in foreground, weathered wooden boat in shallow water. Lower right: an ancient pale granite arch with clear open seawater through it, one small wooden scouting rowboat toward the arch, a simple rope sounding line in seawater, partially visible large plank ruins and coastal rocks. Match the six panels in restrained cool deep blue/gray and parchment ochre highlights. Authentic high legibility pixel-game background stills; no named characters and no recognizable faces; no lettering. Strict geometry: no inset panels and no bleeding across cells.
