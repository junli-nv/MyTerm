# MyTerm 3.4.11

## 简体中文

- 活动终端内单击松开即可选择整个空白分隔词或字符串，沿用现有空格、制表符、Unicode 空白和宽字符规则；选中复制仍由原有开关控制。
- 保留首次双击选词、再次双击扩展完整逻辑行；先单击选词不会提前触发双击整行行为。
- 按住左键拖动仍按字符选择，从按下位置开始，修复第一条拖动事件漏掉开头字符或沿用词／行模式的问题。保留 Shift 扩展、远端鼠标所有权及 Shift 本地选择、Command 点击链接和原生活动窗口策略。
- 新增完整按下／移动／松开、剪贴板与新旧手势并存检查，并覆盖 tmux 翻页重绘后单击及跨折行字符串。接入 Debug、Release、实际 DMG 和安装版共用检查。
- 已知的坐标重绘行关系歧义及实体设备／用户 tmux 配置验收边界继续保留；不宣称修复此前未确认根因的 SSH 正常退出回调间歇超时。

## English

- Releasing a single click in the active terminal selects an entire whitespace-delimited token, using the existing space, tab, Unicode blank and wide-character rules. Automatic copying remains controlled by its existing option.
- Preserve first-double-click token selection and repeated-double-click logical-line expansion; a single-click token does not prematurely arm whole-line expansion.
- Press-and-drag continues to select characters from the press position, fixing lost initial cells or stale word/row selection mode on the first motion. Preserve Shift extension, remote mouse ownership/Shift local selection, Command links and native inactive-window activation.
- Add complete press/motion/release and clipboard checks, gesture coexistence, single clicks after real tmux paging redraws and wrapped tokens. Run these in shared Debug, Release, actual-DMG and installed checks.
- Coordinate-redraw ambiguity and physical-device/user-tmux acceptance boundaries remain documented. The previously unconfirmed intermittent SSH normal-exit callback timeout is not claimed fixed.
