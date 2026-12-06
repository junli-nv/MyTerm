# MyTerm 3.5.3

## 简体中文

- 修复 Codex 执行栏随运行、完成、排队和审批状态改变高度，导致终端反复缩放和历史重绘的问题；状态区保持固定高度，审批和取消仍在当前标签。
- “查看详情”按需打开目标、原因和完整命令，支持滚动、选择与复制，不改变终端尺寸，不自动弹出。
- 修复 AppKit 强制绘制绕过同步输出调度、暴露半帧的问题；CoreGraphics 保留有限的已完成视口图像，Metal 在同步提交前保持上一帧，解析和输入继续。
- 历史阅读保护等待完整同步帧和目标滚动位置；补充窗口/终端尺寸诊断元数据。
- 新增旧实现失败的几何/像素回归，以及真实 Codex CLI、隔离长对话和多次 resize 的重绘回放检查；保留原有选择、SSH、传输和取消回归。
- 真实用户长会话、实体触摸板、Intel/最低 macOS 和大型高分屏仍需现场验收。

## English

- Keep the Codex execution status area at a stable height across running, completed, queued and approval states, preventing repeated terminal resizes and history replays. Approval/cancellation stay in the current tab.
- Open target, reason and the complete scrollable/selectable command on demand with Details, without changing terminal dimensions or opening automatically.
- Prevent forced AppKit drawing from exposing incomplete synchronized-output frames. CoreGraphics retains a bounded completed viewport image; Metal waits for commit while parsing and input continue.
- Restore history reading only after synchronized commit and availability of the requested scroll destination; add window/view dimension diagnostic metadata.
- Add geometry/pixel regressions that fail on the prior implementation and real Codex CLI long-history resize/replay checks, retaining selection, SSH, transfer and cancellation coverage.
- Real user long sessions, physical trackpads, Intel/minimum macOS and very large high-DPI displays remain field checks.
