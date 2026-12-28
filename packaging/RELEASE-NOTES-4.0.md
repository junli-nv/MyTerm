# MyTerm 4.0

简体中文 · [English](#english)

- 在 SSH 会话接入中选择 Agent 模板。可以按服务器设定默认模板或仅对本次启动选择模板。只读分析模板禁止执行和传输。
- 顶部执行栏集中显示 SSH 目标、授权、任务和待回答问题。任务列表可查看输出分页并单独停止任务。
- 支持后台任务完成回传。兼容的 Codex CLI 可通过本机 App Server 接收已完成的结果，连接初始化失败时沿用状态查询。
- 上传和下载保留任务编号与审批状态。后台可回传完成或失败摘要。回执丢失时可找回近期任务，重复提交相同的进行中请求不会重复扣额度。
- 大型输出可以保留在服务器，只返回路径或统计。可明确跳过已结束命令的不需要的分页。远端日志需自行管理磁盘占用。
- 命令超时后先核实远端状态再重试写操作。停止本地 SSH 客户端不代表远端作业已经停止。

## English

- Choose an Agent profile for a server or a single SSH launch. Read-only analysis blocks command execution and transfers.
- The top bar groups the SSH target, authorization, jobs and questions. Inspect output pages and stop individual jobs in the task list.
- Compatible Codex CLIs can receive completed jobs from a local App Server. If initialization fails, MyTerm falls back to status queries.
- Uploads and downloads retain job IDs and approval state. Background delivery reports outcomes. Recover recent transfers after a lost receipt. Matching active requests reuse the same job and allowance.
- Keep large logs on the remote host and return just a path or counts. Explicitly skip unwanted pages of a finished job. Manage remote log disk usage on the host.
- Verify remote state before retrying writes after timeouts. Stopping a local SSH client does not establish that the remote job stopped.
