# MyTerm 4.0.2

简体中文 · [English](#english)

有效授权期间，点击“继续授权”或“应用并继续授权”会重置时长和额度，保留正在执行、排队和待确认的任务。软超时只提醒。提高硬超时会延长当前任务时限，仍从原启动时间计算。降低上限只影响新任务。授权到期仍会停止执行。取消时可通过 `cancel_reason` 区分原因。

出厂默认每次授权 300 分钟、1000 条，软提醒 300 秒，命令硬超时 1800 秒，传输超时 600 秒。保留已保存的设置。逐条审批仍为默认，文件传输仍须单独确认。

## English

Renew and Apply & Renew reset the duration and budget of a live grant while keeping active, queued and pending tasks. A soft timeout only reminds you. A higher hard cap extends current work from its original start time. A lower cap affects new tasks only. Expiration still stops execution. Cancellation results include `cancel_reason`.

Factory defaults are 300 minutes, 1000 commands, a 300-second reminder, an 1800-second command cap and a 600-second transfer cap. Saved preferences are preserved. Per-command approval remains the default and transfers require separate approval.
