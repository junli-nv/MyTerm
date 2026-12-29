# MyTerm 历史更新日志


简体中文 · [English summaries](CHANGELOG.en.md)

保留仓库记录的各版本说明，按版本从新到旧排列。旧 Release 安装包清理后，本日志和各版本原始说明仍保留。历史说明中的安装路径、依赖及限制以对应版本为准。当前使用方法见 [README](README.md)，不要将历史版本的限制作为当前行为。英文入口提供各版本摘要，完整原始记录保留在本文件及各版本说明中。


<a id="version-4.0.2"></a>

# MyTerm 4.0.2

Codex 续授权时保留运行中、排队和待确认的 SSH 任务，返回具体取消原因。出厂默认每次授权 300 分钟、1000 条命令。[版本说明](packaging/RELEASE-NOTES-4.0.2.md)

<a id="version-4.0.1"></a>

# MyTerm 4.0.1

修复后台 Codex 会话丢失标签页 SSH 执行授权、点击继续授权仍未生效的问题。[版本说明](packaging/RELEASE-NOTES-4.0.1.md)

<a id="version-4.0"></a>

# MyTerm 4.0

新增 Agent 模板、顶部单行 SSH 控制栏、后台回传、结构化提问和远端日志留存。[版本说明](packaging/RELEASE-NOTES-4.0.md)

<a id="version-3.5.7"></a>

# MyTerm 3.5.7

新增 SSH 执行默认设置和启动时单独调整，区分软提醒与硬超时，允许在保留输出读完后继续独立查询。SSH 自动模式优先尝试密钥，失败后复用匹配的密码或提示输入。选择记住且登录成功后在原记录更新。 [版本说明](packaging/RELEASE-NOTES-3.5.7.md)

<a id="version-3.5.6"></a>

# MyTerm 3.5.6

新增可选的左键拖动优先划选设置，适用于 Vim、tmux 和 Codex 等启用鼠标报告的程序。 [版本说明](packaging/RELEASE-NOTES-3.5.6.md)

<a id="version-3.5.5"></a>

# MyTerm 3.5.5

恢复先选 SSH 的简化流程，按 SSH 配置记录对话使用关系，提供独立对话管理和跨集群目标提示，保留旧分类与目录，修复终端重挂焦点并扩展回归。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.5.5.md)

<a id="version-3.5.4"></a>

# MyTerm 3.5.4

对话优先与可选文件夹，安全移除分类并处理 Codex 历史失效；保留旧目录及迁移备份，扩展原生交互回归并补偿 PTY 退出通知丢失。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.5.4.md)

<a id="version-3.5.3"></a>

# MyTerm 3.5.3

固定 Codex 执行状态区尺寸，保护完整同步帧并扩展真实 CLI 重绘回归，保留原有 SSH、传输与选择回归。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.5.3.md)

<a id="version-3.5.2"></a>

# MyTerm 3.5.2

修复 Codex 取消后的管道收尾与执行通道占用，新增当前任务强制结束和真实 SSH 取消回归。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.5.2.md)

<a id="version-3.5.1"></a>

# MyTerm 3.5.1

紧凑化文本选择方式选单，新增复制公钥操作，覆盖中英文布局和实际剪贴板结果。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.5.1.md)

<a id="version-3.5"></a>

# MyTerm 3.5

可在终端行为设置选择两套文本选择手势，保留当前默认方式及已有选择修复，扩展双模式统一回归。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.5.md)

<a id="version-3.4.12"></a>

# MyTerm 3.4.12

简化为单击选词、双击直接选完整逻辑行，保留拖选与既有复制／鼠标路由。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.4.12.md)

<a id="version-3.4.11"></a>

# MyTerm 3.4.11

支持单击选词并保留双击行为，修复字符拖选起点，扩展共用交互回归。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.4.11.md)

<a id="version-3.4.10"></a>

# MyTerm 3.4.10

修复 tmux 复制模式逻辑行选择，完善空白分隔及 Debug／Release／DMG 共用回归覆盖。 [Release notes / 发布说明](packaging/RELEASE-NOTES-3.4.10.md)

<a id="version-3.4.9"></a>

# MyTerm 3.4.9

修正 Codex 传输提示词边界，并针对诊断确认的 CSI 3J 重绘跳顶增加短时阅读保护。 [Release notes](packaging/RELEASE-NOTES-3.4.9.md)

<a id="version-3.4.8"></a>

# MyTerm 3.4.8

新增 Codex 文件/目录双向传输、进度、取消与校验后续传，修正右键粘贴的窗口激活，并补充滚动诊断；持续输出跳顶仍待定位。 [Release notes](packaging/RELEASE-NOTES-3.4.8.md)

<a id="version-3.4.7"></a>

# MyTerm 3.4.7

启用右键粘贴时接收从其他应用切回的首次右键，并检查未激活窗口的粘贴字节与焦点。 [Release notes](packaging/RELEASE-NOTES-3.4.7.md)

<a id="version-3.4.5"></a>

# MyTerm 3.4.5

新增会话端口转发状态与启停，隔离 Codex 滚轮与全屏加速/按页偏好。 [Release notes](packaging/RELEASE-NOTES-3.4.5.md)

<a id="version-3.4.4"></a>

# MyTerm 3.4.4

新增集群分组元数据刷新、状态提示及改名，明确与 Codex 原生项目的边界。 [Release notes](packaging/RELEASE-NOTES-3.4.4.md)

<a id="version-3.4.3"></a>

# MyTerm 3.4.3

修复 SFTP 面板拉宽后出现透明区域，背景铺满分配区域，修正终端裁剪留白，保持 1 pt 分隔线，并增加扩大与缩小的跨边界回归检查。 [Release notes](packaging/RELEASE-NOTES-3.4.3.md)

<a id="version-3.4.2"></a>

# MyTerm 3.4.2

修复标签栏下方分隔线透出底层窗口，保留终端透明度。 [Release notes](packaging/RELEASE-NOTES-3.4.2.md)

<a id="version-3.4.1"></a>

# MyTerm 3.4.1

SSH 编辑器移除重复的整套跳板配置选择入口，保留逐级选择、更换与管理；已有路径、代理及凭据保留。 [Release notes](packaging/RELEASE-NOTES-3.4.1.md)

<a id="version-3.4"></a>

# MyTerm 3.4

增加中英文可读诊断摘要，解释观察结果、影响、建议及证据边界；界面将数字错误码收起，诊断包保留原始元数据。 [Release notes](packaging/RELEASE-NOTES-3.4.md)

<a id="version-3.3.12"></a>

# MyTerm 3.3.12

精简 Codex 设置：MCP 页面仅显示实际接口状态，安全评估保留在诊断包；SSH 接入页移除重复依赖说明，仅在配置异常时提示。 标签菜单统一使用“编辑标签…”修改名称、颜色与环境标识。 [Release notes](packaging/RELEASE-NOTES-3.3.12.md)

<a id="version-3.3.11"></a>

# MyTerm 3.3.11

补齐可选 MCP 生命周期诊断，纳入诊断包；记录初始化、工具发现和通信退出原因，不采集协议正文。Codex 配置新增实际接口检查，SSH 接入提供默认项目。 [Release notes](packaging/RELEASE-NOTES-3.3.11.md)

<a id="version-3.3.10"></a>

# MyTerm 3.3.10

增加终端历史搜索，以及可保存的标签颜色和环境标识。 [Release notes](packaging/RELEASE-NOTES-3.3.10.md)

<a id="version-3.3.9"></a>

# MyTerm 3.3.9

支持移除 MyTerm 集群和对话记录，自定义新集群存储目录；保留原有路径、Codex 历史和项目文件。 [Release notes](packaging/RELEASE-NOTES-3.3.9.md)

<a id="version-3.3.8"></a>

# MyTerm 3.3.8

按集群创建、命名和恢复 Codex 对话，使用正式接口和稳定项目目录。 [Release notes](packaging/RELEASE-NOTES-3.3.8.md)

<a id="version-3.3.7"></a>

# MyTerm 3.3.7

默认直接拆分当前本地或 SSH 区域，保留显式选择会话入口。 [Release notes](packaging/RELEASE-NOTES-3.3.7.md)

<a id="version-3.3.6"></a>

# MyTerm 3.3.6

Codex SSH 执行工具默认精简返回，支持显式详细元数据，保留完整输出和审批状态。 [Release notes](packaging/RELEASE-NOTES-3.3.6.md)

<a id="version-3.3.5"></a>

# MyTerm 3.3.5

[更新说明](packaging/RELEASE-NOTES-3.3.5.md)：尊重 Codex 显示配置；SFTP 和 ZMODEM 同名文件处理保留续传能力。

<a id="version-3.3.4"></a>

# MyTerm 3.3.4

- 撤回 3.3.3 对内置 Codex 普通缓冲区的强制滚动接管，恢复按终端鼠标报告模式路由滚动；保留设置窗口跟随当前桌面的行为。
- 修复 SFTP 批量拖拽下载文件/目录时，先前任务失败关闭连接后，后续排队任务访问已关闭管道导致应用崩溃。关闭操作可重复调用，关闭后的请求返回错误；新增队列失败及重连回归测试。
- Codex 持续输出时的历史随机跳转仍为已知问题，本次回退不代表该问题已解决。

[Release notes](packaging/RELEASE-NOTES-3.3.4.md).

<a id="version-3.3.3"></a>

# MyTerm 3.3.3

- 设置、Codex 接入和 SSH 配置窗口打开时移动到当前桌面，避免激活旧窗口时跳转到其他桌面。
- 内置 Codex 标签在普通终端缓冲区中的滚轮/触摸板滚动由 MyTerm 处理，不再因程序开启鼠标上报而交给 Codex。上翻阅读时输出继续，回到底部后恢复跟随；全屏程序仍使用原有鼠标路由。历史仍受行数和内存预算限制。
- 已知问题：Codex 持续输出时，上翻历史仍可能突然跳到更早内容，用户复测确认本次调整未解决该问题，后续继续排查。

[Release notes](packaging/RELEASE-NOTES-3.3.3.md).

<a id="version-3.3.2"></a>

# MyTerm 3.3.2

- 同地址会话的 OpenSSH 导出别名改为 myterm-session-名称-短编号，便于区分直接登录入口与公共跳板；保留别名冲突保护，纯中文名称回退使用主机地址，完整名称保留在注释中。

[Release notes](packaging/RELEASE-NOTES-3.3.2.md).

<a id="version-3.3.1"></a>

# MyTerm 3.3.1

- 跳板机管理增加密码输入和显示/隐藏，留空不清除，支持使用草稿密码测试而不保存。

- OpenSSH 导出按有效连接参数合并重复跳板，使用包含名称和简短标识的可读别名，并列出引用会话。多级跳转顺序保持；代理、认证、压缩或调试设置不同的配置不会错误合并。

[Release notes](packaging/RELEASE-NOTES-3.3.1.md).

<a id="version-3.3"></a>

# MyTerm 3.3

- SFTP 上传同名项目支持覆盖、跳过、全部覆盖和全部跳过；递归目录共用批次选择。修复文件冲突或可恢复操作错误导致 SFTP 断开的问题，覆盖前保留原文件直到上传完成。

[Release notes](packaging/RELEASE-NOTES-3.3.md).

<a id="version-3.2.13"></a>

# MyTerm 3.2.13

- 跳板机支持自定义名称，可在设置的跳板机管理或 SSH 编辑器中填写；留空显示主机地址。列表和选择菜单显示名称，支持按名称搜索；名称随公共引用、会话导入导出和备份保留，改名不改变连接和密码索引。

[Release notes](packaging/RELEASE-NOTES-3.2.13.md).

<a id="version-3.2.12"></a>

# MyTerm 3.2.12

- 跳板机管理移入设置左侧分类，SSH 编辑器快捷入口打开同一设置页。
- 跳板测试改为无远端命令的 SSH 连接与认证验证，修复 Windows 和禁止远端执行命令的跳板误报失败；复用已保存密码，并将测试区域放在引用会话列表上方。

[Release notes](packaging/RELEASE-NOTES-3.2.12.md).

<a id="version-3.2.11"></a>

# MyTerm 3.2.11

- 新增独立跳板机管理，支持全部配置的增删改查、引用保护、会话选择、导入导出及备份；支持真实 SSH 直连或前级路径测试、失败提示和取消。
- 合并 SSH 配置检查与 OpenSSH 导出入口，在同一窗口检查依赖并导出；取消文件选择后保留检查报告。

[Release notes](packaging/RELEASE-NOTES-3.2.11.md).

<a id="version-3.2.10"></a>

# MyTerm 3.2.10

- 新增 SSH 配置检查，关联当前会话、跳板、快照和打开的标签，检查密码元数据、显式密钥文件及未关联凭据；OpenSSH 导出前显示依赖预览，不读取秘密或自动删除记录。

[Release notes](packaging/RELEASE-NOTES-3.2.10.md).

<a id="version-3.2.9"></a>

# MyTerm 3.2.9

- 新增公共跳板机配置及已有配置的备份迁移，引用会话同步更新；新增独立副本与影响确认。SSH 目标和跳板机密码输入支持显示／隐藏。

[Release notes](packaging/RELEASE-NOTES-3.2.9.md).

<a id="version-3.2.8"></a>

# MyTerm 3.2.8

- 修复多个 SSH 会话使用同一主机时无法导出 OpenSSH 配置的问题；为冲突会话生成独立、稳定的别名，保留显式连接参数，不修改已保存会话。

[Release notes](packaging/RELEASE-NOTES-3.2.8.md).

<a id="version-3.2.7"></a>

# MyTerm 3.2.7

- 修复 SSH 断线后底部状态栏只占部分宽度的问题；背景铺满当前窗格，宽窗口控件靠两侧排列，窄分屏可横向滚动。

[Release notes](packaging/RELEASE-NOTES-3.2.7.md).

<a id="version-3.2.6"></a>

# MyTerm 3.2.6

- Codex 执行控制栏铺满可用宽度并统一背景，状态在左、授权居中、设置在右，窄分屏保持横向滚动。
- 新增恢复 Codex 历史对话入口：使用原生列表，绑定当前 SSH UUID 与新授权，拒绝旧 UUID 并提示重新获取。

[Release notes](packaging/RELEASE-NOTES-3.2.6.md).

<a id="version-3.2.5"></a>

# MyTerm 3.2.5

- Codex SSH 执行配置统一保留在启动标签的会话选择页，沿用已保存值；移除接入首页重复表单。
- 扩大启动表单，内容可滚动，取消和确认启动按钮固定在底部。

[Release notes](packaging/RELEASE-NOTES-3.2.5.md).

<a id="version-3.2.4"></a>

# MyTerm 3.2.4

- 新增默认关闭的终端诊断：限时、限量的内存事件记录、问题时间标记及元数据 ZIP 导出；不采集终端正文或凭据。
- 修复选中后恢复输入时输出跟随可能仍暂停的问题。
- 修复组合输入结束后残留状态影响后续增强键盘 Enter 编码的问题；普通英文“双回车”反馈尚未确认根因。

[Release notes](packaging/RELEASE-NOTES-3.2.4.md).

<a id="version-3.2.3"></a>

# MyTerm 3.2.3

- Codex SSH 命令长度、执行超时、输出容量和默认审批模式可配置；保持原有初始默认值。
- 默认配置自动保存；当前标签可修改执行设置并继续授权，续期沿用本标签选择。
- 执行控制栏合并为一行，移除展开记录和常驻停止按钮；保留运行／排队时的取消入口。
- MCP 输出提供不完整原因；较大命令的传输和超过 1 MiB 的输出分页同步支持。


[Release notes](packaging/RELEASE-NOTES-3.2.3.md).

<a id="version-3.2.2"></a>

# MyTerm 3.2.2

新增当前标签内的分屏命令广播：明确选择目标、确认 Shell 就绪、单行发送、连接状态复核及广播标记；不向 Codex 标签广播，不在重连后补发。 新增“检查更新”：用户确认后从 GitHub 下载、校验、替换并重新启动，安装错误保留或恢复旧应用。 [Release notes](packaging/RELEASE-NOTES-3.2.2.md).

<a id="version-3.2.1"></a>

# MyTerm 3.2.1

修复混合分屏时尺寸重新分配：新分屏等分当前区域，保留其他分隔线比例，包括手动调整后的比例。 [Release notes](packaging/RELEASE-NOTES-3.2.1.md).

<a id="version-3.2"></a>

# MyTerm 3.2

新增标签内上下/左右分屏、分隔线调整、已有会话移入与移为独立标签。默认快捷键为 ⌘⇧H / ⌘⇧V，可在终端行为设置中自定义。分屏保留独立会话、SFTP 和 Codex 授权；会话保存恢复支持分屏结构和选中区域，分隔比例不保存。历史入口保留在菜单和侧栏。 [Release notes](packaging/RELEASE-NOTES-3.2.md).

<a id="version-3.1.14"></a>

# MyTerm 3.1.14

SSH 编辑器先选择认证方式：密码与私钥输入互斥显示；自动模式沿用已有配置。切换模式保留原有凭据，密码模式不再传递私钥文件。 [Release notes](packaging/RELEASE-NOTES-3.1.14.md).

<a id="version-3.1.13"></a>

# MyTerm 3.1.13

SSH 配置新增可选目标服务器密码，留空保留已有密码；使用应用本地加密数据库，不写入会话配置。统一普通密码提示的凭据关联，保留旧记录迁移及密码拒绝后的更新流程。 [Release notes](packaging/RELEASE-NOTES-3.1.13.md).

<a id="version-3.1.12"></a>

# MyTerm 3.1.12

Codex 默认路径改为 `/opt/homebrew/bin/codex`，保留已有自定义路径。修复 SSH 命令审批及执行控制按钮切换语言后仍显示中文的问题；关于窗口链接改为 MyTerm 项目主页。 [Release notes](packaging/RELEASE-NOTES-3.1.12.md).

<a id="version-3.1.11"></a>

# MyTerm 3.1.11

端口转发每条规则提供独立的“删除转发”文字按钮，替代类型选择框旁的小减号；补充删除、清空、保存后重新加载与再次添加检查。 [Release notes](packaging/RELEASE-NOTES-3.1.11.md).

<a id="version-3.1.10"></a>

# MyTerm 3.1.10

修复更改标签名称后标题未立即刷新的问题，名称与标签宽度同步更新。右键或 Control+单击会先选中目标标签再打开菜单，移除多余的“选中会话”菜单项。 [Release notes](packaging/RELEASE-NOTES-3.1.10.md).

<a id="version-3.1.9"></a>

# MyTerm 3.1.9

修复触摸板双指按下被传递为左键类型、右键按钮编号时标签菜单不响应的问题；同一次按下的重复事件不再重复弹出菜单。保留单击切换与终端输入焦点、标签拖拽和双击标题栏空白处最大化。 [Release notes](packaging/RELEASE-NOTES-3.1.9.md).

<a id="version-3.1.8"></a>

# MyTerm 3.1.8

标签改用统一原生点击、拖拽与菜单响应，覆盖整条标签高度，并增加完整按下/松开与边缘命中检查。 [Release notes](packaging/RELEASE-NOTES-3.1.8.md).

<a id="version-3.1.7"></a>

# MyTerm 3.1.7

多个 Codex 标签可独立授权并关联同一 SSH，会话命令串行执行；同步更新使用与测试文档。

修复标签选中后右键菜单需要双击才能打开的问题。 [Release notes](packaging/RELEASE-NOTES-3.1.7.md).

<a id="version-3.1.6"></a>

# MyTerm 3.1.6

修复英文输入法长按字母弹出重音菜单，恢复 Vim 导航连发。 [Release notes](packaging/RELEASE-NOTES-3.1.6.md).

<a id="version-3.1.5"></a>

# MyTerm 3.1.5

全屏终端触摸板增加标准、快速与按页模式。 [Release notes](packaging/RELEASE-NOTES-3.1.5.md).

<a id="version-3.1.4"></a>

# MyTerm 3.1.4

跳板密码可提前保存、跨会话复用，并可选择已有多级跳转配置。 [Release notes](packaging/RELEASE-NOTES-3.1.4.md).

<a id="version-3.1.3"></a>

# MyTerm 3.1.3

本地 Codex 改为选择目录后直接启动，无需关联 Bash 或启用 MyTerm MCP。 [Release notes](packaging/RELEASE-NOTES-3.1.3.md).

<a id="version-3.1.2"></a>

# MyTerm 3.1.2

增加本地 Bash 与 Codex 接入，复用 Codex 代理，保留独立的 SSH 执行授权。 [Release notes](packaging/RELEASE-NOTES-3.1.2.md).

<a id="version-3.1.1"></a>

# MyTerm 3.1.1

Codex SSH 执行支持多行脚本，保留整段审批和输出读取限制。 [Release notes](packaging/RELEASE-NOTES-3.1.1.md).

<a id="version-3.1"></a>

# MyTerm 3.1

设置与 Codex 接入的纵向导航、可缩放窗口、深浅配色预览与简化字体选择。 [Release notes](packaging/RELEASE-NOTES-3.1.md).

<a id="version-3.0.3"></a>

# MyTerm 3.0.3

修复编辑 SSH 配置后密码关联丢失；兼容迁移旧凭据并检查密钥配置保留。 [Release notes](packaging/RELEASE-NOTES-3.0.3.md).

<a id="version-3.0.2"></a>

# MyTerm 3.0.2

修复编辑和窗口菜单中系统项目的即时语言切换，无需重启。详见[发布说明](packaging/RELEASE-NOTES-3.0.2.md)。

<a id="version-3.0.1"></a>

# MyTerm 3.0.1

修复 Codex 会话选择弹窗语言；默认勾选命令执行并保留逐条审批；移除重复接入开关、计划捕获和复制会话 ID 入口。关闭最后一个关联标签时撤销访问，启动失败回滚读取授权。详见 [发布说明](packaging/RELEASE-NOTES-3.0.1.md)。

<a id="version-3.0"></a>

# MyTerm 3.0

Build 145 · Apple Silicon (arm64) · macOS 14 or later

## 3.4.6

SSH 密码支持直接复制和原生文本选择；保留失焦隐藏。 [Release notes](packaging/RELEASE-NOTES-3.4.6.md)

## 中文

- “关于 MyTerm”和中英文 README 增加作者 Junli Zhang 与 GitHub 主页。
- 修复保留退出画面的标签继续占用 PTY 的问题。退出通知在末尾输出交付与子进程回收之后发送；隔离重连的旧回调，并防止向已回收 PID 发送信号。
- 关闭标签后按队列顺序清理日志权限、去重缓存和删除标记，保留已保存日志。
- 增加全局历史内存估算预算，默认 256 MiB，所有标签均分；可设为 0 仅按行数限制。预算不包含当前屏幕、图片和界面，不是进程总内存上限。打开标签、加宽窗口和降低预算可能淘汰最旧回看内容。
- 移除 Codex 持续监控入口和自动轮询工具；旧客户端收到已停止响应。
- Codex 接入默认等待任务，不主动分析已有 SSH 历史；增加默认关闭的“接入时读取已有输出”选项。后续命令仍要求读取完整输出。
- 中英文文档补充 Codex Scrollback 模式与无需 Shift 的终端选择说明。

## English

- Add author Junli Zhang and GitHub profile to About MyTerm and both README languages.
- Release PTYs for retained exited tabs after draining output; notify exit after output delivery and child reaping. Isolate stale reconnect callbacks and avoid signalling reaped PIDs.
- Release per-session logging permissions, deduplication caches and deletion markers after queued work completes, preserving saved logs.
- Add a global estimated scrollback memory budget, defaulting to 256 MiB shared across tabs; 0 uses only line limits. Visible screens, images and UI are excluded. This is not a process memory cap; opening tabs, widening windows and lowering the budget may discard oldest scrollback.
- Remove continuous monitoring and its polling tool; older clients receive a stopped response.
- Codex startup waits for a task by default. Initial SSH history analysis is opt-in; subsequent executed commands still require complete output delivery.
- Document Codex Scrollback mode and native selection without Shift in both README languages.

<a id="version-2.0"></a>

## MyTerm 2.0

Build 143 · Apple Silicon (arm64) · macOS 14 or later

## 中文

- 汇总现有 SSH、本地终端、树形分组、标签拖动、SFTP 递归与批量传输、trzsz/ZMODEM、主题、凭据、历史及 Codex 接入功能，完成一次跨模块回归审查。
- 修复 Codex 命令输出包含连续非法 UTF-8 字节时分页游标不前进、后续命令被输出完整性检查阻塞的问题；正常中文跨页和分批到达保持完整。
- 命令输出按已到达的数据及时读取，避免小段输出等待读取缓冲区填满或进程退出后才更新。
- SFTP 内容比对及续传拒绝 FIFO 等特殊文件，避免阻塞读取或误判为已完成文件。
- 将命令输出分页边界处理拆成独立模块，增加非法字节、跨页中文和分批中文回归检查。
- 新增统一完整回归入口 `scripts/check-all.py`，保存逐项日志及 JSON 结果；修正集成测试硬编码 Debug、旧应用路径和架构的问题。
- 增加真实 XQuartz 窗口测试，验证默认关闭、不可信/可信 X11 转发和关闭通道后的窗口清理。
- README、Codex 接入指南及项目规范同步支持中英文，历史说明保留原文并增加英文摘要和导航。

默认仍为只读 Codex 接入，SSH 执行需单独授权。保留已有配置与凭据。完整回归范围与未验证环境见仓库 `docs/TESTING.md` 及 `docs/REVIEW-2.0.md`；不宣称所有环境或所有代码路径均已覆盖。

## English

- Consolidates existing SSH/local terminals, tree groups, tab reordering, recursive/batch SFTP, trzsz/ZMODEM, themes, credentials, history and Codex integration with a cross-module regression review.
- Fixes stalled Codex output pagination on consecutive malformed UTF-8 bytes, which could block subsequent commands at the complete-output gate. Chinese text remains intact across pages and incoming chunks.
- Reads arriving command output promptly instead of waiting for a buffer to fill or the process to exit.
- Rejects special files such as FIFOs during SFTP content comparison and resume, avoiding blocked reads or false completion.
- Separates output-page boundary handling into a focused module, with regressions for malformed bytes and split Chinese characters.
- Adds `scripts/check-all.py` for serial full-suite execution with individual logs and JSON results; fixes hardcoded Debug, application-path and architecture choices in integration checks.
- Adds real XQuartz window checks for disabled, untrusted and trusted X11 forwarding and channel-exit cleanup.
- Updates the user guide, Codex guide and contributor workflow in Chinese and English; preserves historical notes with English summaries and navigation.

Codex access remains read-only by default; SSH execution requires separate authorization. Existing configuration and credentials are preserved. See `docs/TESTING.en.md` and `docs/REVIEW-2.0.md` in the repository for scope and unverified environments; this is not a claim of complete code-path or environment coverage.

## 安装 / Installation

打开 DMG，将 MyTerm 拖入“应用程序”并替换旧版。升级前可导出加密偏好设置备份。
Open the DMG and replace MyTerm in Applications. You can export an encrypted preferences backup before upgrading.

临时签名，未使用 Developer ID 签名或 Apple 公证。本包不包含用户凭据或个人配置。
Ad-hoc signed, without Developer ID signing or Apple notarization. No user credentials or personal configuration are included.

<a id="version-1.6.17"></a>

## MyTerm 1.6.17（Build 142）

- 修复 SSH 异步初始化时右上角 SFTP 入口未及时显示的问题；SSH 标签从准备连接阶段起即提供入口，无需打开底栏。
- SFTP 已弹出独立窗口时，点击右上角入口将该窗口置前；内嵌状态仍可直接展开、收起。
- 本地标签不显示 SFTP 按钮，保持右上角固定位置，增加初始化前入口及不依赖底栏的回归检查。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.16"></a>

## MyTerm 1.6.16（Build 141）

- 安装脚本区分 GUI 和外部 Codex/IDE 持有的 MCP 辅助进程，修复辅助进程导致的“应用未退出”误报；不再要求结束外部适配器。

- SFTP 增加断开，保留 SSH 终端连接；取消传输保留续传文件，可重新连接继续。
- 文件列表改为原生 macOS 表格，支持单击、Command/Shift 多选、右键批量下载；避免双击手势干扰选择。
- 支持批量选择上传、下载，以及 Finder 拖入上传和多文件拖出下载。传输按顺序执行，显示当前文件、进度和速度；遇错停止。
- 支持弹出可调整大小的独立 SFTP 窗口，关闭或收回后回到内嵌面板，共用连接及选择状态。
- 移除 SCP 入口、实现及专用初始传输路径，统一使用 SFTP，并保留中断续传校验。
- 新增真实 SFTP 服务、鼠标多选、文件承诺拖出、批量传输及窗口生命周期检查。

支持递归上传下载目录（包括空目录、隐藏文件），批量及 Finder 拖放同样支持目录。目录重试合并已有目录并核对内容后跳过相同文件；上传拒绝覆盖不同内容，下载合并/覆盖需确认。符号链接及特殊文件报错停止，不跟随链接；重连后旧拖放请求失效。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.15"></a>

## MyTerm 1.6.15（Build 140）

- SSH 侧栏采用文件夹树展示，子会话缩进并显示层级引导线；分组及未分组可展开、折叠，搜索时自动展示匹配子项。
- 将一个未分组会话拖到另一个未分组会话上，可输入名称新建分组，一次保存两个成员；取消不改动数据。
- 保留拖入已有分组功能；拖到未分组标题或底部提示区可退出分组。拒绝自身、无效会话和已分组会话间的新建分组操作。
- 复用分组名称校验及原子保存，兼容原有分组文件；本次为分组与会话两层树，不新增嵌套子分组。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.14"></a>

## MyTerm 1.6.14（Build 139）

- 支持拖动 SSH、本地 Shell 和 Codex 标签的标题调整顺序；向左拖到目标标签前，向右拖到目标标签后，松开鼠标时完成移动。
- 拖放目标显示高亮边框；取消或移出标签栏不改变排序，关闭按钮不作为拖动起点。
- 保持原有会话对象、连接、输出和当前选中标签；快捷键轮换跟随新顺序。
- 拖放处理与排序逻辑独立封装，增加双向移动、会话身份保持、失效目标和非法载荷回归检查。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.13"></a>

## MyTerm 1.6.13（Build 138）

- MCP 计划、命令提交及状态查询返回当前 UI 授权模式，明确本会话始终允许可替代旧启动提示中的默认逐条确认；保留用户独立提出的限制。

- SSH 标签右键菜单增加“复制会话 ID（Codex）”，复制当前运行标签的 UUID，可直接提供给 Codex 的 MyTerm MCP 工具。
- 会话 ID 区分同一服务器的不同连接；关闭标签后新建连接会产生新的 ID。复制 ID 不改变共享或执行授权。
- 内置 Codex 启动时已自动携带所选 SSH 会话 ID，无需手动复制。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.12"></a>

## MyTerm 1.6.12（Build 137）

- Codex SSH 执行支持“每条命令确认”和“本会话始终允许”，可在当前标签或执行控制窗口随时切换；默认仍为逐条确认。
- 待审批命令提供“单次允许”和“始终允许”。后者同时批准当前命令，并允许当前 SSH 授权下后续命令自动执行。
- 持续允许仍受授权时长、命令额度、断线及输出完整性检查约束；取消计划、撤销、授权到期后清除，续期恢复逐条确认。不保存此权限到磁盘。
- 切回逐条确认立即作用于后续命令，不中断已经开始的命令；需要中断可使用停止。
- 同步 MCP 工具说明及启动提示，增加模式切换、授权隔离和清除回归检查。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.11"></a>

## MyTerm 1.6.11（Build 136）

- SSH 启动依赖有效的 Codex 路径与代理格式；错误时给出返回配置入口。登录自动检查并可完成后继续分析，代理测试不作为硬性前提。配置修改使相关旧检查结果失效，已运行标签保持不变。
- Codex 接入页面拆分为两个固定标签：Codex 配置（CLI、代理、账号登录及外部 MCP 注册）和 SSH 会话接入（启动分析、访问授权和执行控制）。
- 登录检查与代理测试分别显示独立的进度和结果，位于对应按钮旁；两种结果不会互相覆盖，切换标签后保留。
- 登录状态明确区分尚未检查、已检测到本地凭据、未登录及检查失败；登录标签结束后更新状态。
- 小窗口内容可滚动、长说明自动换行，中英文切换保留所选标签；新增状态隔离、代理失败及两页布局检查。

登录检查针对本地凭据；代理 HTTPS 测试不代表模型请求一定可用。SSH 与 Codex 代理保持独立。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.10"></a>

## MyTerm 1.6.10（Build 135）

- 终端字体下限从 9pt 降为 5pt，设置、Ctrl＋触摸板缩放及保存恢复保持一致，缩放步长仍为 0.5pt。
- 默认 tmux Ctrl+B 前缀后的一个普通按键使用 ASCII 键盘布局，中文输入法下也可用同一物理按键输入 [、% 等快捷键；不切换系统输入法，后续普通中文输入保持原样。
- 保留 Shift 修饰、方向键及系统快捷键处理；双 Ctrl+B 发送字面前缀，失去焦点时清除等待状态。
- 增加 5pt 保存与应用、中文标点、前缀复位及快捷键回归检查。

本次仅处理默认 Ctrl+B 前缀后的一个按键，不识别自定义 tmux 前缀或持续复制模式。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.9"></a>

## MyTerm 1.6.9（Build 134）

- 修复 Codex 执行控制每半秒无条件刷新整个界面的问题：只有命令状态或输出变化时才更新，降低历史记录积累后的布局开销。
- 没有有效授权且没有运行命令时停止执行轮询，重新授权后恢复；清理已关闭 SSH 会话的额度配置。
- 执行历史采用惰性布局；轮询只读取轻量状态，不复制或解码命令输出。
- 增加连续 1000 次无变化轮询不刷新界面、空闲停表和续期恢复检查，保留 SSH 审批、输出完整性及授权撤销验证。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.8"></a>

## MyTerm 1.6.8（Build 133）

- 重排 SSH 接入入口：登录独立于会话权限，启动时统一选择目标与权限并开启接入；外部 MCP 注册单独列为可选。
- 启动 Codex 标签时可手工设置执行授权时长（1–1440 分钟）和命令额度（1–10000 条），默认 60 分钟、300 条。
- 当前 Codex 标签显示到期状态与剩余命令额度，可点击继续授权，沿用当前会话配置重新计时并重置额度，无需新建标签。
- 默认只读、逐条命令批准和输出完整性检查保持生效。重新授权会拒绝旧待确认命令，需重新提交审批。

Apple Silicon 版本，临时签名，未进行 Apple 公证。

<a id="version-1.6.7"></a>

## MyTerm 1.6.7（Build 132）

- 修复只读状态无法提交排查计划的问题；可在当前 Codex 标签重新授权，无需重新创建标签。
- 修复旧 Codex 标签退出撤销其他标签新授权的问题；每条 SSH 命令仍需明确批准。
- SSH 执行及命令审批按钮采用单行布局；计划默认展开，支持收起和再次展开，保留取消入口。
- SSH/SFTP 连接显式设置 StrictHostKeyChecking=no。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6.6"></a>

## MyTerm 1.6.6（Build 131）

- 排查计划直接展示，不再要求确认计划。可在同一 Codex 标签点击“取消计划并停止执行”，拒绝待执行命令并撤销执行授权。
- 每条 SSH 命令均需通过按钮明确确认，包括诊断命令。标签标题和内容区显示待确认提示、目标、完整命令及理由；不使用 Y/y 快捷确认。
- 移除 Codex 接入页的重复 SSH 选择，仅在“启动 Codex 标签”时从会话列表选择目标。
- 创建 Codex 标签后自动关闭接入和选择窗口；需要另开标签时可重新打开接入入口。
- 保留默认只读、输出完整性、取消、超时及断线撤权检查。增加计划取消、诊断命令确认和启动窗口关闭检查。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6.5"></a>

## MyTerm 1.6.5（Build 130）

- Codex SSH 执行计划和命令确认移至对应 Codex 标签页，授权及提交计划时不再自动弹出独立执行窗口。
- 计划、命令理由和结果由 Codex 在终端中展示；同标签下方提供可滚动的内容、确认和拒绝按钮。
- 执行记录可在标签内展开查看，停止按钮仅撤销当前关联 SSH 会话的执行授权。外部 Codex 可继续从接入设置手动打开执行控制窗口。
- 保持默认只读、显式执行授权、默认开启且可关闭的计划确认，以及输出完整性、超时和撤权检查。
- 增加无自动弹窗和中英文同标签确认界面检查，执行 Debug、Release、实际 DMG 副本及安装版完整验证。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6.4"></a>

## MyTerm 1.6.4（Build 129）

- 新增按 SSH 标签明确授权的 Codex 命令执行，默认仍为只读。复用已认证 SSH 连接上的独立非交互通道，与 Codex 代理隔离，不共享终端目录、环境变量或 tmux 状态。
- 执行前确认计划默认开启，可在启动选项中关闭。授权后固定诊断清单内的命令自动执行，其他命令显示完整内容和理由，须逐条确认。
- 命令输出按任务 ID 和偏移分页读取；未读完上一条输出或跳过分页时不允许继续执行。输出超限、取消或超时明确标记不完整并停止自动推进。
- 每次授权最多 10 分钟、30 条命令；单条最多 60 秒和 1 MB 输出。支持停止和撤权，断线、重连或关闭拥有执行权限的 Codex 标签后撤权。停止通道不能保证终止远端已脱离会话的后台进程。
- 新增中英文可滚动执行控制窗口，保留命令、状态及输出预览；记录仅在内存中保留。
- 增加真实本地 SSH 连接复用执行、默认权限、计划确认开关、输出完整性和撤权检查，并纳入发布验证。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6.3"></a>

## MyTerm 1.6.3（Build 128）

- 修复 Codex MCP 启动路径错误：Foundation 的 JSON 编码将路径斜杠转义为 TOML 不接受的形式，导致 required MCP 初始化报 No such file or directory，Codex 随后以 exit=1 退出。
- 保留路径中的普通斜杠，同时正确处理空格、引号和 Unicode。
- 外部 MCP 注册状态、实际路径和最近检查时间直接可见，配置后自动回读验证。
- Codex 退出时针对 MCP 路径、服务初始化、登录凭据、网络和配置错误给出具体处理提示，保留原始报错。
- 安装包验证新增真实 Codex CLI 解析生产启动参数，并使用解析结果启动 MCP、验证初始化和五个只读工具。Debug、Release、DMG 副本和安装版均执行此检查，无需调用模型。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6.2"></a>

## MyTerm 1.6.2（Build 127）

- 启动 Codex 分析前检查已有登录；需要认证时，登录成功后自动继续原先选定的 SSH 分析任务。
- 普通登录按钮复用已有凭据，增加检查登录状态与主动重新登录入口。状态检查、登录和分析统一使用 Codex 文件凭据存储，不修改全局配置。
- Codex 退出后保留标签、输出和退出码，不再沿用本地 Bash 的自动关闭逻辑。分析界面使用普通屏幕保留诊断信息。
- 增加真实 PTY 登录到分析的衔接检查，以及默认不监控、退出诊断和中英文界面回归检查。

本地登录状态不代表服务端凭据一定有效，撤销或切换账号时可主动重新登录。SSH 与普通本地 shell 的退出行为保持不变。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6.1"></a>

## MyTerm 1.6.1（Build 126）

- 新增 Codex 只读 MCP 接入：按 SSH 标签授权读取输出，无需保存或下载日志。共享每次启动默认关闭。
- Codex 支持独立的 HTTP／SOCKS5 代理及认证，与 SSH 的配置、密码存储和进程环境隔离。
- 启动 Codex 前选择 SSH 标签，自动分析所选历史。持续监控默认关闭，每次需主动勾选，可停止监控或撤销共享。
- 历史范围可设置为 500–10000 行、64 KB–1 MB，默认 2000 行／256 KB。冻结快照并分页读取，避免只取末尾 8 KB 或刷屏造成分页漏行；达到总上限明确提示截断。
- MyTerm 启动的 Codex 对五个只读 MCP 工具配置免重复审批，并要求直接调用 MCP；不修改全局本地命令审批。
- 完善中英文可滚动的会话选择与接入设置界面，保留原有六个设置标签。

需要另行安装 Codex CLI。持续监控会使用模型额度，任务停止后需重新启动，不是无人值守告警服务。无法恢复已从终端缓冲区移出的历史。外部 IDE／浏览器代理需单独配置；独立 Codex 代理密码库暂不包含在偏好备份中。

验证包括 Debug、Release、实际 DMG 副本及安装后完整界面检查、核心检查与应用内容一致性校验。完整历史说明见随 Release 提供的 CHANGELOG.md。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.6"></a>

## MyTerm 1.6（Build 125）

- 新增 Codex 只读 MCP 接入，可读取授权 SSH 标签的近期输出、当前屏幕和选中文本，无需保存或下载日志。共享默认关闭，每次启动需重新授权。
- 新增独立的 Codex HTTP／SOCKS5 代理设置，支持代理认证。配置、密码存储及进程环境与 SSH 代理隔离；修改设置仅影响之后启动的 Codex 进程。
- 支持启动本地 Codex 标签、设备码登录，以及配置外部 Codex 的 MyTerm MCP。外部 IDE 和浏览器的代理需要单独配置。
- 提供有大小限制的增量读取、授权撤销和中英文可滚动设置窗口；保留原有六个设置标签。

需要另行安装 Codex CLI。Codex 代理密码保存在独立的应用本地加密存储中，第一版偏好备份不包含此密码库。详见仓库 docs/CODEX-INTEGRATION.md。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.5.2"></a>

## MyTerm 1.5.2（Build 124）

- 修复 SSH 中输入星号后需等待下一个字符才显示的问题：立即显示可打印的星号，同时保留副本识别 ZMODEM 握手，避免重复输出。
- 保持跨数据包、逐字节到达的 ZMODEM 握手识别，覆盖普通文本和无效握手的回归检查。
- Debug 和 Release 均支持真实 ZMODEM 上传、下载及拖拽上传自检，校验文件内容一致。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.5.1"></a>

## MyTerm 1.5.1（Build 123）

- SSH 密钥管理显示关联服务器、保存会话、已打开标签和各级跳板机，支持展开用户目录和符号链接路径匹配。
- 删除被引用的密钥时列出受影响会话，并要求额外确认；取消任意一次确认都会保留密钥。
- 删除前重新检查关联信息，确认期间出现新引用时停止删除，避免误删。
- 完善中英文关联提示和长会话名称的换行、滚动显示。

关联统计覆盖应用内显式设置的密钥路径，不包含外部程序或 SSH 配置文件的隐式引用。删除应用内密钥副本不会修改会话配置或原始导入文件。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.5"></a>

## MyTerm 1.5（Build 122）

- SSH 密码管理支持自定义名称，更新密码后保留名称，偏好设置备份包含密码名称。
- 显示密码关联的服务器、已保存会话及已打开标签；无法匹配的旧记录明确标注。
- 支持按需查看、隐藏当前保存的密码，默认隐藏，离开页面或窗口失去焦点时自动隐藏。
- 完善密码管理页面的中英文文案和可滚动布局。

继续使用应用本地加密密码库，无需系统钥匙串。仅修改本地保存的密码不会修改服务器密码。

Apple Silicon 版本，临时签名，未进行 Apple 公证。


<a id="version-1.4.13"></a>

## MyTerm 1.4.13

- 修正持续输出时选区被每批新数据清除的问题。
- 选择普通终端历史时暂停画面自动跟随，输出继续写入回滚记录；取消选择并滚回底部后恢复跟随。
- 保留全屏程序中本地选择的文本，继续遵守远端鼠标报告和 Shift 本地选择规则。
- 回归验证输出与鼠标拖动交错、复制、持续接收数据及恢复跟随。


<a id="version-1.4.12"></a>

## MyTerm 1.4.12

- SSH 断开后保留普通历史及全屏程序最后画面，恢复显示模式并显示 R/r 重连提示。
- 修正焦点停留在控件上时 R/r 不能重连；隐藏会话及输入框不会截获按键。
- 固定终端视图结构，避免 SFTP 对象在断线时移除导致终端重建。
- 包含两级双击文本/整行选择改进。


<a id="version-1.4.11"></a>

## MyTerm 1.4.11

- 首次双击选择以空白分隔的文本，包括路径、URL、标点和跨自动折行的内容。
- 在选中文本上再次双击，扩展为完整逻辑行；支持快速连续四击及两次独立双击。
- 点击其他文本重新开始选择；保留远端鼠标报告及 Shift 本地选择。
- 回归验证中文、字体缩放、真实换行边界和两级鼠标选择。


<a id="version-1.4.10"></a>

## MyTerm 1.4.10

- 默认复制合并自动折行，保留真实换行；修正重绘后残留的折行标记，避免独立短行被误拼接。
- 字体缩放后按逻辑行复制；Shift+右键菜单可选择「复制（保留屏幕换行）」。
- 双击选中完整逻辑行，向前、向后包含自动折行的内容，保留真实换行边界。
- 行选择覆盖最后一列，拖动扩选沿逻辑行边界扩展。
- 验证普通及全屏终端、中文、字体缩放，以及远端鼠标报告和 Shift 本地选择。
- 仍依赖远端传递的折行关系；未携带关系的逐行重绘无法可靠还原原文边界。

验证：21 项核心检查，Debug、Release、实际 DMG 副本和安装版的复制及窗口回归检查；安装版与 dist/MyTerm.app 文件一致。

安装包面向 Apple Silicon。当前使用临时签名，尚未进行 Developer ID 签名与 Apple 公证。


<a id="version-1.4.9"></a>

## MyTerm 1.4.9

- 修正 1.4.8 在全屏终端复制时强制插入屏幕换行的行为，默认恢复自动折行合并。
- 显式换行和行尾擦除会修正旧折行关系，避免短行重绘后被误合并。
- 增加字体缩放前后、中英文长行及恰好占满一行后换行的回归检查。
- 需要保留视觉排版时，可使用 Shift+右键 → 复制（保留屏幕换行）。

已知限制：tmux/less 使用光标定位逐行重画且未传递折行关系时，仍可能按屏幕分行复制；本次修复不会猜测合并这些边界，以免破坏真实换行。


<a id="version-1.4.8"></a>

## MyTerm 1.4.8

- 全屏程序（含 tmux/less）复制默认保留屏幕行，避免重绘造成的折行标记将多行合并。
- 选中自动复制、⌘C 和右键复制使用同一规则；普通 shell 的自动折行仍按原规则合并。
- 新增「复制（合并自动折行）」菜单，可通过 Shift+右键访问，适用于需要拼接全屏程序长行的场景。
- 加入真实 tmux/less 翻页、回翻、搜索和缩放输出回放，以及空行、中文和反向选区回归检查。


<a id="version-1.4.7"></a>

## MyTerm 1.4.7

- 修复端口转发配置文字截断，监听与目标端口标签改为输入框上方显示。
- SSH 配置改为可调整大小的独立窗口，支持最大化/还原与系统全屏。
- 长配置区域显示固定滚动栏，底部取消、保存及保存并连接按钮保持可见。
- 加入多级跳板机、代理、三种端口转发同时展开时的中英文、小/大窗口及最大化回归检查。


<a id="version-1.4.6"></a>

## MyTerm 1.4.6

- 日志全局开关作为默认值，每个会话支持跟随全局、始终保存、不保存三个选项。
- SSH 编辑窗口可保存会话日志选项；标签右键菜单可即时控制当前 SSH 或本地会话。
- 复制、保存、恢复及 MyTerm 配置导入导出保留覆盖选项；旧配置默认跟随全局。
- 保留后台 gzip 快速压缩及全局行数、文件大小和容量限制。


<a id="version-1.4.5"></a>

## MyTerm 1.4.5

- 默认关闭自动会话日志，需在设置 → 终端行为明确开启；保留已有历史及手动导出。
- 支持配置单会话回滚/保存行数、单历史文件大小和历史总容量。
- 超出行数或文件上限时保留最新文本；总容量超限清理最久未更新记录。
- 历史窗口支持清理 30 天前记录、清空全部历史；删除前确认。
- 新设置支持中英文及偏好设置备份。
- 包含 1.4.4 的 SSH 转义修复，使 ~. 可以传递给远端 ipmitool。

- 默认使用后台 gzip 快速压缩，按压缩后的实际字节计量；兼容旧 JSON 历史，查看和导出自动解压。


<a id="version-1.4.4"></a>

## MyTerm 1.4.4

Build 112 · Apple Silicon (arm64) · macOS 14 or later

### 远端控制台转义键 / Remote console escape keys

- MyTerm 启动的交互式 SSH 增加 `-e none`，禁用外层 OpenSSH 的本地转义键处理。
- 行首 `~.` 等按键原样传给远端，避免退出 ipmitool console 时意外断开外层 SSH。
- 本地 shell、SFTP 和认证配置保持原有行为。SSH 可通过远端 `exit` 或关闭标签页退出。
- 使用真实本机 SSH 服务与 PTY，验证直接 SSH 和 trzsz 包装两种路径均收到原始 `~.\r`，且外层连接继续存活。

Disables local escape processing in the outer interactive SSH client, so remote console escape sequences such as `~.` are delivered unchanged. Verified with real SSH/PTys both directly and through trzsz.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.4.3"></a>

## MyTerm 1.4.3

Build 111 · Apple Silicon (arm64) · macOS 14 or later

### SFTP 开关位置 / SFTP toggle placement

- SFTP 面板开关移到标签栏右侧、加号旁边，仅 SSH 会话显示。
- 本地会话保留相同的布局空间，避免切换本地与 SSH 标签时标签栏位置和宽度变化。
- 窗口回归检查验证右侧按钮位置、本地会话不显示 SFTP 开关，以及切换前后标签栏几何尺寸稳定。

Moves the SFTP toggle beside the right-hand plus button and reserves its space for local shells, keeping the tab strip stable across session switches.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.4.2"></a>

## MyTerm 1.4.2

Build 110 · Apple Silicon (arm64) · macOS 14 or later

### 设置标签与排版 / Settings tabs and alignment

- 设置使用六个固定显示、等宽且支持两行标题的标签，不再使用会折叠到溢出菜单的自适应 TabView。
- 切换语言保留当前页，标签标题即时更新；直接点击标签即可访问所有设置。
- 主题与字体采用统一的左标签、右控件布局，对齐预设、外观、字体、搜索、自定义字体及字号。
- 增加完整设置窗口回归：反复切换中英文，真实点击全部六个标签，检查尺寸、翻译、选中状态及内容。开发版、正式版、DMG 复制版与安装版均执行该检查。

Replaces adaptive settings tabs with six explicit tabs that stay visible during language changes. Aligns theme/font form labels and controls. Release validation repeatedly changes the language and clicks every tab in the complete settings window.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.4.1"></a>

## MyTerm 1.4.1

Build 109 · Apple Silicon (arm64) · macOS 14 or later

### 设置布局修复 / Settings layout

- 主题与字体使用完整可用宽度，移除表单列对复杂配色区域的宽度压缩。
- 预设按钮自动分行；字体与外观标签独立显示，长字体名称和说明文字换行。
- 颜色名称位于色块和 HEX 框上方，基础颜色和 ANSI 颜色按两列对齐；透明度标签独立显示。
- 在实际设置页 736×550 可用区域检查中文和英文布局与纵向滚动，并将检查纳入 Debug、Release 和安装包验证。

Uses the full settings width, wraps preset buttons and explanatory text, and separates labels from color controls to avoid truncation. Validates Chinese and English at the actual tab size in development and installed builds.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.4"></a>

## MyTerm 1.4

Build 108 · Apple Silicon (arm64) · macOS 14 or later

### 配色和透明度 / Colors and opacity

- 主题与字体新增标准/明亮 ANSI 16 色、光标文字、选区文字和 HEX 输入。
- 新增午夜蓝、柔和纸白预设，补齐 Solarized ANSI 调色板。
- 支持 .itermcolors 基础颜色及 ANSI 颜色导入导出；支持 sRGB、Calibrated 和 P3 输入，导出 sRGB。不会改变字体、字号或当前透明度。
- 新增背景不透明度 0–100%，默认 100%。只影响默认终端背景和左右留白，文字、光标、选区以及程序指定的背景颜色保持不透明。
- 颜色即时应用，旧主题自动补全新增字段，完整配置随偏好设置备份保存。
- 发布检查覆盖主题迁移、导入导出、异常输入、持久化、颜色/透明度应用，以及开发版和安装版的窗口交互。

Adds configurable ANSI palettes, cursor/selection text colors, HEX entry, new presets, iTerm color file import/export, and default-background opacity without dimming text. Existing themes migrate with compatible defaults.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.3"></a>

## MyTerm 1.3

Build 107 · Apple Silicon (arm64) · macOS 14 or later

### Changes / 更新

- 终端左右各增加 8 点留白，背景跟随主题，终端列数按可用宽度计算。
- 新增输出着色设置：负面关键词红色、正面关键词绿色、警告黄色；支持自定义关键词、颜色、优先级、完整词和大小写匹配。
- 着色立即生效，默认保留已有 ANSI 颜色。本地终端和 tmux/vim 全屏程序可单独启用；复制、历史导出和传输内容保持原样。
- 着色规则随加密偏好设置备份导入导出。
- 发布流程检查 Debug、Release 和 DMG 复制出的应用，核对安装包与构建产物的文件内容和权限一致。

Adds theme-aware horizontal terminal padding and configurable display-only keyword colors. Packaging validates the same UI behavior in Debug, Release and the application copied from the DMG, and compares all bundle files and permissions.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.2.1"></a>

## MyTerm 1.2.1

Build 106 · Apple Silicon (arm64) · macOS 14 or later

### 面板与窗口交互修复 / Panel and window interaction fixes

- 修复紧凑标签栏处于原生分栏宿主安全区域时，图标可见但点击无法传给控件的问题。标签栏移至分栏外层，保留单行紧凑高度。
- 侧栏与底栏按钮采用明确的完整点击区域；SSH 会话增加独立 SFTP 面板按钮，不再依赖先展开底栏。
- 空白处实际发生鼠标移动后才进入窗口拖动，避免第一次按下立即进入拖动处理而干扰双击最大化/还原。
- 发布脚本强制在 Debug 和最终 Release 应用中运行相同的窗口交互检查，包含实际鼠标事件、面板布局变化、双击最大化/还原和切换标签后的状态。任一失败都会阻止生成发布归档。

Moves interactive tabs outside the native split-view safe-area host, fixes panel button hit regions, adds a direct SFTP panel toggle, and starts window dragging only after mouse movement. Packaging requires the same real-window interaction checks to pass in Debug and Release.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.2"></a>

## MyTerm 1.2

Build 105 · Apple Silicon (arm64) · macOS 14 or later

### 窗口与标签页 / Window and tabs

- 移除独立标题栏和分栏内部额外留白，顶部合并为单行标签栏。实测终端顶部占用由 63 点降至 31 点，保留系统窗口控制按钮。
- 新会话的底部状态栏默认隐藏；点击标签栏左侧底栏图标可展开 SFTP、编码和尺寸锁定选项。连接退出或断线时仍显示状态。
- Ctrl+Tab 切换到下一个标签页，Ctrl+Shift+Tab 切换到上一个，支持首尾循环；“窗口”菜单提供对应操作。
- 双击标签栏空白处最大化 / 还原窗口，拖动空白处移动窗口；右键空白处仍可打开新会话菜单。

Combines the title area and tab strip into one compact row, hides the bottom status bar by default, adds Ctrl+Tab / Ctrl+Shift+Tab cycling, and supports double-click zoom/restore and window dragging in unused tab-strip space.

保留 1.1 的 trzsz/tmux 文件传输及现有 SSH、SFTP、SCP、ZMODEM、分组和凭据管理功能。trzsz 的远端仍需安装 trz/tsz。

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.1"></a>

## MyTerm 1.1

Build 104 · Apple Silicon (arm64) · macOS 14 or later

### trzsz 与 tmux 文件传输 / trzsz and tmux transfers

- 内置 trzsz-go 1.2.0 客户端，SSH 会话默认启用，可在编辑会话时关闭。
- 远端安装 trz/tsz 后，执行 `trz` 上传、`tsz 文件名` 下载；支持文件和目录、进度与速度显示，以及 Ctrl+C 后选择停止传输。
- 拖拽协议可选自动、trzsz 或 ZMODEM。自动模式在普通 shell 使用 ZMODEM，在 tmux 等备用屏幕中使用 trzsz；请仅在 shell 提示符下拖拽，不要在编辑器中使用。
- 设置保存后重新打开 SSH 连接生效。保留原有 OpenSSH 密码/密钥认证、代理、多级跳转、端口转发及 SFTP 功能。

Bundles the official trzsz-go 1.2.0 client for SSH transfers, including tmux, file/directory drag uploads, downloads, progress, speed and cancellation. Remote hosts need trz/tsz installed. The per-session switch and drag protocol selection take effect on a new connection. OpenSSH authentication and connection options are preserved.

如果在中间服务器的 tmux 中手工 SSH 到下一台机器，需在中间机安装客户端并使用 `trzsz --relay ssh 目标`。应用配置的 ProxyJump 无需这种手工中继。

### 验证 / Validation

Debug 和 Release 核心检查通过；实际 PTY/tmux 上传、下载、目录拖拽、中文及带引号路径、文件内容一致性、取消与尺寸同步通过。另已验证 11 组 SSH 代理/跳转组合、端口转发、SFTP、密码保存与变更、R/r 重连，以及原有 ZMODEM 的实际窗口传输。

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.

trzsz-go 的 MIT 许可和第三方许可随应用附带于 `Contents/Resources/trzsz-LICENSE.txt` 及 `trzsz-THIRD-PARTY-NOTICES.txt`。上游项目：https://github.com/trzsz/trzsz-go 。


<a id="version-1.0"></a>

## MyTerm 1.0

Build 103 · Apple Silicon (arm64) · macOS 14 or later

MyTerm is a native macOS terminal and SSH workspace.

### Group validation fix / 分组校验修复

Fixed a Release-only group validation failure caused by a bound Foundation character-set method reference. Ordinary group names now pass the same validation in Debug and Release builds. Release checks are mandatory before packaging.

修复仅在 Release 安装版出现的正常分组名被误判为控制字符的问题。分组名称输入会清理不可见控制字符并提交输入法组合文本。实际损坏的分组文件显示“修复分组”和“移除分组”入口；两种操作均保留备份，服务器配置不会被删除。有效的原有分组直接使用。

### Group startup fix / 分组启动修复

Missing or invalid group data no longer blocks startup or causes repeated alerts. Valid records are recovered where possible; unavailable groups fall back to Ungrouped. Invalid originals are retained and backed up before the next group edit. Explicit configuration imports still validate their contents.

分组为可选数据：正常分组照常加载，缺失或异常时不再重复弹窗。尽量恢复有效记录，其余会话仍可从“未分组”使用。异常原文件保留，并在下次修改分组前备份。

### Updated 1.0 package / 本次 1.0 更新

- New terminal-style application icon, including the About window.
- Improved group-name editing and drag-and-drop movement into, between and out of session groups.
- Optional SSH connection debugging (`-vvv`), off by default.
- Up to 10 ordered jump hosts, with separate address, port, user and password/key authentication settings for each hop. Passwords are requested during connection and may be saved in the encrypted local database after successful login.
- Fixed clipped Chinese custom-font hints and font refresh/apply buttons.
- Updated OpenSSH export for multi-hop configurations and managed jump-key paths during backup restore.

新版图标与“关于”图标、分组输入及拖拽修复、默认关闭的 SSH 调试、多级跳板机独立认证设置，以及中英文字体设置布局修复。

### Highlights / 主要功能

- Local Bash and SSH tabs, session groups, duplication, editing, saved sessions and configuration import/export.
- Password and key authentication, app-managed encrypted password storage, and OpenSSH/PEM key management.
- SSH jump hosts, HTTP/SOCKS5 proxies, compression, keepalive, port forwarding and optional X11 forwarding (off by default).
- SFTP and SCP uploads/downloads, interrupted-transfer resume via SFTP, and real-time/average transfer speeds.
- ZMODEM uploads/downloads and drag-and-drop uploads, with speed display.
- UTF-8, GB2312, GBK, GB18030 and other terminal encodings.
- Themes, custom installed fonts, Ctrl + trackpad font zoom, terminal history/export and locked dimensions for screen sharing.
- Instant Chinese/English interface switching and passphrase-encrypted preferences backups.

### Install / 安装

Open the DMG (or unzip the ZIP archive) and drag `MyTerm.app` into Applications. Quit any previous copy before replacing it. Existing preferences remain in `~/Library/Application Support/MyTerm` and the app's preferences domain. Export an encrypted preferences backup before upgrading.

打开 DMG（或解压 ZIP）后将 `MyTerm.app` 拖入“应用程序”。替换前退出旧版；已有配置继续使用。建议升级前通过“文件 → 导出偏好设置备份…”备份数据。

### Distribution status / 分发状态

This package is ad-hoc signed, not Developer ID signed or notarized. macOS may block downloaded copies. It is intended for local/manual distribution; Developer ID signing and Apple notarization are still needed for a conventional public macOS release. No user credentials, private keys or personal configuration are included in this package.

当前包为临时签名，未使用 Developer ID 签名，也未经过 Apple 公证。下载后 macOS 可能阻止打开；用于本地或手动分发。面向公众的常规 macOS 发布仍需完成正式签名与公证。发布包不包含用户密码、私钥或个人配置。

### Dependencies and limits / 依赖与限制

- ZMODEM requires separately installed `lrzsz` on the Mac and remote host; it is not bundled.
- X11 requires a running local XQuartz server and remote X11 support. Actual X11 window rendering has not been tested in the build environment.
- SCP resume uses SFTP; the remote server must support SFTP. SCP speed is sampled from staging-file sizes.
- HTTP/SOCKS5 proxies without authentication are supported.
- Backups include app-managed keys, not external private keys, external SSH configuration or installed fonts. Keep backup passphrases safe.
- OpenSSH exports reference SSH configuration, key paths and the MyTerm proxy helper where applicable.
- This build targets Apple Silicon only. Intel Macs and the macOS 14 minimum have not been independently tested.

SwiftTerm's MIT license is included in `MyTerm.app/Contents/Resources/SwiftTerm-LICENSE.txt`.
