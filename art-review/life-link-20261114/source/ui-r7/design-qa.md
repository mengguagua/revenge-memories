# 生命链接预览 · 第六版验收

final result: passed

范围为本轮两项战斗显示调整；其他已确认内容保持不变。未修改游戏代码、伤害算法、设置、角色详情或存档，接入仍等待确认。

- 主角色与链接者共用原生外框，消除原来两块位图透明边缘叠出的黑色空隙。中间仅1px黑线；实际像素抽查该线前后均为原蓝色，只有中间一行纯黑。
- 链接者姓名在上方，HP格在下方，使用与主角色相同的原始4×8素材及4px间距；不再半尺寸缩小。每格对应1HP，每行26格，31HP自动换成两行，完整落在原生框的内容安全区。
- 仅重排链接区域；主角色文字的字号和位置、敌方框、详情完整状态及无阴影、已确认的大世界交互不变。伤害动画仍共用原来的命中时钟。

视觉依据：source/ui-r6/battle-gap-annotation.png为用户批注；checks/revision-6/before-after.webp在相同426×240画幅与26/18HP状态对比上版和本版。字体仍是原生12px/8px字形；材质、红蓝色、框角与原图保持一致。原生及整数放大核对：没有文字贴边、HP格连成实线、缺格、串图或拉伸。

检查证据：pc-ready/impact/end、wide-end、compact-end、compact-partner-31-cells、compact-partner-1hp。三种尺寸文字安全区0错误，31HP换行完整，1HP保留1格，正常结算26/18。pixel-checks.json验证分隔线1px、格内3px实色加1px间隙。checks.json记录各状态及0条浏览器错误/警告。

本轮为局部排版与显示修复，只做相应语法、素材引用及运行截图检查，没有重复游戏回归。当前静态放大图为assets/design-r6/battle-after.webp（852×480），原生截图与上版保留在checks及source目录。

最终页面已加载新852×480放大图（v=6a）；分隔线1px、HP格4×8，正常HP26/18，运行字形错误及浏览器错误均为0。见final-browser-checks.json和final-browser.png。
