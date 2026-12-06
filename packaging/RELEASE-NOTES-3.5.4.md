# MyTerm 3.5.4

## 简体中文

- Codex 启动页以对话为主，默认显示全部对话；新建无需集群，文件夹仅作为可选分类。新建和继续分别操作，切换 SSH 不覆盖所选对话。
- 移除旧版全部历史恢复入口。已有集群转为文件夹，保留对话和工作目录；未改名的自动 Default 转为未分组，改名默认分组保留。
- 移除对话与移除文件夹分开，确认框默认取消；移除文件夹只将对话归入未分组，不清除对话索引、Codex 历史或文件。
- 已删除的 Codex 对话在启动时标记未找到，提供重试、移除记录和新建独立对话；临时错误保持无法验证，不自动创建替代历史。
- 索引读写上限统一为 32 MiB，兼顾迁移增长；超限写入保留原文件和备份。
- 旧索引迁移保留原工作目录，首次升级写入保留原始备份；新对话独立目录，移动分类不搬迁文件。
- 补偿 PTY 丢失退出通知后的收尾，保留准确退出码、输出排空和单次回调，并验证取消后重启隔离。
- 新增旧实现失败复现、索引迁移和中英文原生操作回归，保留现有 TUI、tmux、选词、SSH 与传输检查。
- 真实用户历史、跨机器迁移、其他 CLI 错误格式及实体设备组合仍需现场验证。

## English

- Make Codex setup conversation-first, initially showing all conversations. New chats require no cluster; folders are optional organization. New/continue are explicit, and changing SSH preserves chat selection.
- Remove the legacy all-history picker. Existing clusters become folders with conversations/cwd retained; untouched automatic Default becomes Ungrouped, while renamed defaults remain folders.
- Separate conversation and folder removal, with confirmation defaulting to Cancel. Folder removal only ungroups conversations, retaining their indexes, Codex history and files.
- Mark explicitly missing Codex history on launch, offering retry, entry removal and a separate new conversation. Temporary errors stay unverified without automatic replacement.
- Match index read/write limits at 32 MiB with migration headroom; oversized writes preserve the original and backup.
- Preserve original cwd during migration and exact legacy backup bytes before the first upgraded write. New chats have independent directories; changing organization never moves files.
- Recover PTY finalization after lost exit notifications, retaining exact status, output draining and a single callback, with cancel/restart isolation checks.
- Add prior-implementation failures, migration and bilingual native-action regressions while retaining TUI, tmux, selection, SSH and transfer checks.
- Real user histories, cross-computer migration, other CLI error formats and physical-device combinations remain field checks.
