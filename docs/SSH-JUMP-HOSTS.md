# SSH 跳板机条件与排查

简体中文 · [English](SSH-JUMP-HOSTS.en.md) · [返回用户指南](../README.md#ssh-连接)

MyTerm 使用 OpenSSH 的跳板链。对于“本机 → 跳板 A → 跳板 B → 目标机”，**每一台承担中转的跳板**都需要满足以下条件，目标机则需允许所需的终端或 SFTP 服务。

## 必要条件

| 检查项 | 要求 |
| --- | --- |
| SSH 服务与入口 | sshd 正常监听配置端口；本机或前一跳能访问该端口。端口不一定是 22。 |
| 下一跳网络 | 当前跳板能访问下一跳／目标机的 SSH 端口；使用域名时，承担该段连接的跳板能正确解析它。检查路由、出站防火墙及目标侧入站规则。 |
| 每一跳认证 | 用户名、端口和认证方式分别正确；账号未锁定或过期，且允许该来源登录。密钥认证需允许对应公钥，密码／键盘交互／MFA 需符合服务端策略并能完成提示。目标机也要单独认证。 |
| TCP 转发 | 跳板服务端允许 TCP 转发。常见配置为 `AllowTcpForwarding yes`；支持该取值的 OpenSSH 也可用 `local` 满足此类跳转，`remote` 单独开启不够。默认值可能已允许，不要求必须新增一行。 |
| 转发禁令 | `DisableForwarding yes` 会阻止跳转，即使同时配置了 `AllowTcpForwarding yes`。 |
| 目的地限制 | 若设置 `PermitOpen`，需允许当前跳板连接的下一跳地址和端口。受限名称应匹配实际请求的名称，不要假设域名与其 IP 可以互换。 |
| 账号与密钥策略 | 检查 `Include`、`Match`、用户／组访问规则，以及 `authorized_keys` 的 `no-port-forwarding`、`restrict`、`permitopen` 等限制；证书登录还需检查证书转发权限。需核对该账号及所用密钥／证书的最终有效限制。 |
| 算法与主机身份 | 本机 OpenSSH 与每一跳、目标机需有兼容的密钥交换、主机密钥及认证算法。核对主机身份提示／密钥变化；不要把关闭校验或启用过时算法当作通用修复。 |

TCP 转发相关选项见 [OpenSSH sshd_config 手册](https://man.openbsd.org/sshd_config.5#AllowTcpForwarding)，密钥限制见 [sshd 的 authorized_keys 说明](https://man.openbsd.org/sshd.8#AUTHORIZED_KEYS_FILE_FORMAT)。

## 在哪里配置与核对

以下是**跳板机服务端**的常见允许配置，不是本机 `~/.ssh/config` 中的客户端选项：

```text
AllowTcpForwarding yes
```

Unix/Linux 通常使用 `/etc/ssh/sshd_config`；Windows OpenSSH 通常使用 `%ProgramData%\ssh\sshd_config`，以服务实际启动参数和包含文件为准。Windows 路径及服务生效方式见 [Microsoft 文档](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh-server-configuration)。

由跳板管理员核对最终生效配置：`sshd -t` 检查语法，`sshd -T` 查看有效值；存在 `Match` 时，结合 `-C` 提供真实用户和来源等连接条件。使用自定义配置文件时带上对应 `-f`。确认后按该系统的服务管理方式重载或重启 sshd，再建立新连接验证。不要仅在文件末尾重复追加选项：已有设置、包含文件和条件块可能影响结果。命令含义见 [sshd 手册](https://man.openbsd.org/sshd.8#SYNOPSIS)。

可仅对中转账号及必要目的地放行，无需把整台机器的所有转发都开放。密钥上的 `restrict` 默认禁用转发；管理员可按策略用 `port-forwarding` 恢复该能力，并用 `permitopen` 限定目的地，无需直接去掉整组限制。

Windows 管理员账号还需核对实际使用的公钥文件及 ACL；默认可能使用 `%ProgramData%\ssh\administrators_authorized_keys`，而非用户目录中的 `.ssh/authorized_keys`，详见上面的 Microsoft 文档。

## 不必额外开启的功能

纯中转不要求在跳板上开放 Shell、PTY、SFTP、X11、agent 转发或 root 登录，也不要求把目标私钥复制到跳板。MyTerm 详细跳板配置默认关闭 agent 和 X11 转发；认证由本机 OpenSSH 分别处理。

`MaxSessions 0` 可禁止 Shell／SFTP 会话而保留转发，因此不能仅凭它判断跳板不可用；最终目标机若需要终端或 SFTP，则必须允许相应会话。[OpenSSH MaxSessions 说明](https://man.openbsd.org/sshd_config.5#MaxSessions)

## 测试通过仍连不上时

MyTerm 的“测试连接”只验证所测节点的 SSH 连通与认证，经路径测试时会经过它之前的跳板，**不验证所测节点向下一跳的转发能力**。还需实际连接最终目标。

| 现象 | 优先检查 |
| --- | --- |
| 跳板能登录，随后出现 `administratively prohibited` | 当前中转节点的转发、目的地和密钥限制；也可能是后续跳板，不能只检查第一台。 |
| `Connection refused` | 报错所指节点的地址、端口、服务监听及防火墙拒绝。 |
| 超时、无路由、域名解析失败 | 对应连接段的路由、DNS、防火墙及地址。 |
| `Permission denied` | 失败节点的用户名、密钥／密码、账号状态与认证策略。 |
| 认证期间断开或间歇性拒绝新连接 | 认证等待时间、连接速率／并发限制及服务端日志。 |

这些现象是排查线索，不是唯一原因。可在 MyTerm 开启 SSH 调试输出定位失败节点，并请管理员结合服务端日志核对；修改 MyTerm 的代理或密码不能绕过服务端转发策略。
