# MyTerm 3.4.12

## 简体中文

- 简化终端选择：单击松开选中空白分隔词／字符串，双击直接选中完整逻辑行，包括自动折行部分；不再需要连续双击两次。
- 保留按住拖动按字符选择、Shift 扩展选区、远端鼠标所有权与 Shift 本地选择、Command 点击链接及原有自动复制开关。
- 共用回归检查覆盖首次双击、重复双击／快速四击、普通／备用屏幕、真实 tmux 翻页重绘、折行文字和精确剪贴板；保留硬换行与独立窗格边界检查。
- 坐标重绘关系仍可能存在视觉歧义，实体设备时序／用户 tmux 配置仍需现场确认；本次首次 Debug 完整检查复现了已知的 SSH 正常退出回调间歇超时，根因尚未确认，本版本不宣称修复。另一次完整窗口检查出现标签菜单提前关闭；新旧版各两次专项均通过，根因仍未确认，失败记录保留。菜单夹具现于每次事件前等待应用激活和窗口键盘焦点，仍要求松手后菜单保持打开。

## English

- Simplify terminal selection: release a single click to select a whitespace token; double-click directly selects the complete logical line, including soft-wrapped rows. A second double-click is no longer required.
- Preserve character dragging, Shift extension, remote mouse ownership/Shift local selection, Command links and the existing automatic-copy setting.
- Shared regression checks cover first/repeated double-clicks and rapid quadruple clicks, normal/alternate buffers, real tmux paging redraws, wrapped text and exact clipboard contents, while retaining hard-line and independent-pane boundary checks.
- Coordinate redraws can remain visually ambiguous. Physical timing/user tmux configurations still need field acceptance; the first full Debug run reproduced the known intermittent SSH normal-exit callback timeout. Its cause remains unexplained and this version does not claim a fix. A separate full window run closed a tab menu prematurely; two focused runs on each of the old and new versions passed. The cause remains unconfirmed and the failure log is retained. The menu fixture now waits for application activation and key-window focus before each context gesture, still requiring the menu to survive release.
