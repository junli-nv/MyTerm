# Codex 显示兼容性

简体中文 · [English](CODEX-DISPLAY.en.md) · [Codex 接入](CODEX-INTEGRATION.md) · [测试](TESTING.md)

## 核对依据

本次对照 Codex 0.174.0 的 Rust/Ratatui 实现与终端项目的公开资料，未修改 Codex 配置或启动参数，也未在其他终端实际运行用户私人会话。

- [Codex #63196](https://github.com/openai/codex/pull/63196) 将历史清空和重绘放入同一次同步更新，保留流式合并期间的上一帧。本机检查确认 0.174.0 已包含此合并；不能仅以 [旧版 #25622](https://github.com/openai/codex/issues/25622) 报告归因。
- [Codex 0.174.0 终端实现](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/tui/src/custom_terminal.rs) 和 [TUI 调度](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/tui/src/tui.rs) 展示 resize、历史重放和同步提交的关系。
- [Ghostty 渲染入口](https://github.com/ghostty-org/ghostty/blob/main/src/renderer/generic.zig) 在真正绘制前检查同步状态；[官方说明](https://ghostty.org/docs/help/synchronized-output) 强调应用与终端共同遵守完整帧边界。
- [SwiftTerm 渲染架构说明](https://github.com/migueldeicaza/SwiftTerm/blob/main/io-next-steps.md) 采用已完成快照隔离模型修改和显示。本次保留现有终端引擎，仅修复当前 macOS 绘制入口，没有整体升级渲染架构。
- [iTerm2 的 CSI 3J 许可讨论](https://gitlab.com/gnachman/iterm2/-/issues/9275) 说明其历史清空策略有版本／设置差异；没有读取用户的 iTerm2 偏好，也不以此解释某个具体会话。MyTerm 继续执行 CSI 3J，避免完整历史重放累积重复文本。
- [WezTerm 输入跟随说明](https://wezterm.org/config/lua/config/scroll_to_bottom_on_input.html) 区分输入回到底部的策略；本次保留输入跟随、普通历史滚动和应用鼠标协议。

## MyTerm 的行为约束

执行栏位于终端顶部，保持单行固定高度。命令运行、结束、排队、审批、额度耗尽及撤销不改变终端网格；用户主动改变窗口、字体或分屏仍正常触发 resize。“查看详情”是用户触发的只读面板，包含目标／原因和完整可滚动、可选择的脚本，保留 LF、Tab、引号、Unicode 和尾部换行。审批、拒绝、取消仍在原标签，不自动弹出详情，不变更授权含义。

同步输出期间解析、输入和模式查询继续进行。CoreGraphics 仅保留一个已完成的可见前景图像，禁止平台强制绘制暴露半帧；不复制整份历史，不持久化图像，不把主题背景重复合成。图像最多 16M 像素，特别大的高分屏可降低临时保留图像的分辨率；正常文本保持原生分辨率。没有中间实际绘制的连续帧复用保留图像；显示请求在后续安全帧边界推进到最新已完成画面，连续同步帧无需空闲间隙，也不会永久停在旧图像。提交后及时释放，协议看门狗和真实 resize 解除等待。Metal 在获取新帧前检查同步状态。

CSI 3J 仍清空真实历史。已有的阅读保护在同步提交且目标行可用后恢复，不提前把滚动意图夹到部分重放的末尾；明确滚到底部时跟随新末尾。普通终端清空与备用屏幕切换保持原义。

诊断元数据增加终端视图／窗口的点尺寸和 live-resize 状态，以区分宿主布局和用户拖动。仍不记录输入／输出正文、凭据、主机名或配置。诊断包没有原始 PTY 数据，不能逐字节重放私人会话；自动检查使用独立生成的合成数据。

## 验证与边界

`CodexDisplayCheck` 和 `CodexReplayCheck` 已接入 Debug／Release／DMG 共用窗口入口。旧实现的任务状态两行尺寸变化与强制绘制半帧均有失败记录；修复后检查真实终端行列、像素、完整脚本复制、长文滚动、输入、透明度、120 个合并帧、超时与真实 Metal 提交。性能记录是特定环境测量，不代表跨设备帧率保证。

`python3 scripts/codex-resume-check.py /path/to/MyTerm.app --display-check` 使用真实 CLI、隔离 CODEX_HOME、临时合成长对话和回环假服务，执行多次高度变化；把实际字节拆在同步边界和普通 PTY 分片处交给 MyTerm，逐 RGBA 字节检查未完成帧保持不变，确认全部 160 条历史标记各出现一次。该检查已接入共用窗口脚本。测试仅在隔离进程使用 `--no-alt-screen` 覆盖内联历史路径，不改变生产启动参数；不请求模型、不读取私人历史或连接用户服务器。

真实用户长会话、嵌套 tmux/screen 内的 Codex、实体触摸板／输入法组合、Intel、最低 macOS 和特别大的高分屏仍需现场验收。既有 PTY／SSH 正常退出通知间歇问题未认定为本次显示问题的根因。
