# MyTerm 3.5.7

简体中文 · English below

- SSH 自动模式优先尝试密钥，失败后复用匹配的密码或提示输入。选择记住且登录成功后在原记录更新。
- 在「Codex 接入 → SSH 会话接入」管理 SSH 执行默认设置，无需连接。启动时可单独调整，本地工作不受影响。
- 新默认值为 16 KiB 命令、4 MiB 输出、60 秒软提醒、600 秒硬超时。保留旧配置，原执行超时沿用为硬上限和独立的文件传输上限。
- 超时或输出截断后，读完保留内容即可在有效授权内继续独立查询。远端进程可能仍在运行，重试前应核实状态。

## English

- Automatic SSH tries the key first, then reuses the saved password or prompts. Successful remembered changes update the same entry.
- Configure SSH execution defaults under Codex Integration → SSH Session Access even when disconnected. Launch overrides leave defaults and local work unchanged.
- New defaults allow 16 KiB commands and 4 MiB output with a 60-second reminder and 600-second hard limit. Saved timeouts remain the hard limit and initialize a separate transfer limit.
- After timeout or truncation, read retained pages before continuing independent queries under a valid grant. Remote work may still be running. Verify its state before retrying.
