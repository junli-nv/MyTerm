# MyTerm 3.5

## 简体中文

- 在“设置 → 终端行为 → 文本选择方式”选择“单击选词，双击整行”（默认）或“双击选词，再次双击整行”；后者使用 3.4.10 的普通单击清除手势。
- 设置在现有／新终端下一次鼠标操作生效，重启后保留，支持偏好备份。模式切换重置连续双击状态，保留字符拖选起点、折行与空白分隔修复。
- 两种模式共用选区、剪贴板与真实 tmux 翻页回放检查；中英文最小尺寸设置检查覆盖本机选单动作及实际终端行为。
- 既有 PTY／SSH 退出通知间歇问题仍未确认根因；实体设备、用户 tmux 配置、Intel 与最低 macOS 仍需现场验收。

## English

- Choose “Single-click word, double-click line” (default) or “Double-click word, double-click again for line” in Settings → Terminal Behavior → Text selection. The latter uses the 3.4.10 ordinary single-click clear gesture.
- Apply the preset on the next mouse gesture in existing/new terminals, persist it across restarts and include it in preference backups. Policy changes reset double-click progression while preserving fixed character-drag anchors, wraps and blank delimiters.
- Both presets share selection/clipboard checks and real tmux paging replays. Bilingual minimum-size settings checks cover native popup actions and actual terminal behavior.
- Earlier intermittent PTY/SSH exit-notification failures remain unexplained. Physical devices, user tmux configurations, Intel and minimum macOS still need field acceptance.
