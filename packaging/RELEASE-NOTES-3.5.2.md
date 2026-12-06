# MyTerm 3.5.2

## 简体中文

- 修复 Codex 命令超时或取消后，SSH 主连接持有输出管道导致任务长期显示运行中、后续执行通道被占用的问题。
- 普通取消后可“强制结束当前命令”，Codex 的 `cancel_command` 同时支持 `force=true`；保留主 SSH 连接与其他标签。
- 取消明确返回远端进程状态未知；保留输出不完整及继续授权要求，不将通道恢复当作远端进程已停止。
- 新增真实桥接与回环 SSH 回归，覆盖重复取消、强制结束、排队推进、输出隔离、重新授权恢复和主连接可用性，纳入 Debug／Release／DMG 共用窗口检查。
- 真实 Windows SSH 服务、实体设备操作及此前 PTY／SSH 正常退出通知间歇问题仍需现场验收或排查。

## English

- Fix Codex execution staying running after timeout/cancellation when the shared SSH master retains its output pipe, blocking subsequent work.
- Add Force Stop Current Command after ordinary cancellation and `cancel_command(force=true)` while preserving the shared SSH connection and other tabs.
- Report remote process state as unknown after cancellation; retain incomplete-output and authorization-renewal requirements. Channel recovery does not establish remote termination.
- Add real bridge/loopback SSH regressions for repeated cancellation, forced termination, queued work, output isolation, renewal recovery and master usability in the shared Debug/Release/DMG window suite.
- Actual Windows SSH servers, physical-device interaction and the earlier intermittent PTY/SSH normal-exit notification issue remain field checks or investigations.
