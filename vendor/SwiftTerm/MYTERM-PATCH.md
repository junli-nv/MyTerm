# MyTerm renderer extension

Source: https://github.com/migueldeicaza/SwiftTerm
Pinned revision: 5d14406844143538cd8f8851d2d8a67c1fe443e5 (previously resolved as 1.20.0).
MIT license is retained in LICENSE. Library sources and its build-info plugin are vendored; the manifest includes only targets needed by MyTerm.

The macOS renderer exposes an optional row foreground provider. The shared attributed-string builder applies its colors to temporary render attributes, preserving cell contents, the parser, selection, cursor, background, and raw attributes. The provider defaults to nil. No incoming/output bytes or buffer cells are rewritten. This narrow hook is shared by CoreGraphics and Metal text rendering.

The ANSI bright-bold mapping promotes only indices 0–7 for bold text. Explicit bright (8–15) and extended (16–255) palette indices remain unchanged when bright-bold is disabled.

- `Terminal.getHostSnapshot(screen:maximumRows:)` exports at most 1,000 rows on demand for the read-only Codex bridge. Uses existing logical-wrap text extraction, normal history or the visible buffer, without changing terminal state or scanning all scrollback.

- Codex 大范围历史分页：主程序快照接口允许最多 10,000 个显示行，按调用方上限冻结后分页传出；不改变渲染、PTY 或终端滚动历史设置。

- Expose macOS `keyDown(with:)` and `resignFirstResponder()` as open so MyTerm can translate the single command key following the default tmux Ctrl+B prefix through the ASCII-capable keyboard layout, without changing normal IME composition.

- PTY 生命周期：每次启动使用独立 generation；串行交付已读取数据后才继续读取，最多一个 128 KiB 读取任务；EOF 关闭 DispatchIO，等待数据交付和 waitpid 后才通知退出。显式停止丢弃旧回调，清除 PID 所有权，保留退出画面不再持有 PTY。后台后代仍持有 slave 时，shell 退出后最多额外排空 1 秒再关闭通道。
- PTY lifecycle: launch generations isolate late callbacks; one bounded 128 KiB read is rearmed only after delivery. EOF closes DispatchIO; exit notification follows output delivery and reaping. Explicit stop invalidates callbacks and PID ownership. Retained output no longer retains PTYs. Descendants retaining the slave get a one-second drain window after shell exit before channel cancellation.

- Expose the read-only `Terminal.isDisplayBufferAlternate` state and macOS `scrollWheel(with:)` as open for MyTerm’s full-screen trackpad speed and opt-in page navigation. The upstream default scroll algorithm remains unchanged.
- 公开只读 `Terminal.isDisplayBufferAlternate` 状态和 macOS `scrollWheel(with:)` 覆盖入口，供 MyTerm 全屏触摸板加速及可选按页导航使用；上游默认滚动算法不变。

- Sending input resumes normal-buffer output following even when selection paused scrolling with the caret still visible. Completed or empty IME preedit clears Kitty composition state before later keyboard-protocol negotiation. Expose macOS `keyUp` and `becomeFirstResponder` for opt-in metadata diagnostics; no key contents are recorded.
- 输入时即使光标仍在视口内，也解除选中文本造成的滚动暂停；组合输入提交或清空时重置 Kitty 组合状态。开放 macOS `keyUp` 和 `becomeFirstResponder` 供可选的元数据诊断使用，不记录按键正文。

- macOS fractional wheel accumulation resets on buffer activation, routing changes, a new gesture or a gap over 300 ms. Motion belonging to an application must not leak into terminal history. MyTerm's built-in Codex tabs bypass its fast/page override; native mouse reporting and alternate-scroll protocol remain intact.
- macOS 在缓冲区激活、滚动路由改变、新手势或间隔超过 300 ms 时清除小数滚动量，防止程序滚动残留影响终端历史。MyTerm 内置 Codex 标签跳过快速/按页覆盖，保留鼠标报告及备用屏幕协议。

- Expose read-only active scrollback row count and a monotonic CSI 3J clear counter for host diagnostics; no terminal text is extracted and scrolling/protocol behavior is unchanged.
- 向主程序诊断公开只读的活动历史行数与单调递增的 CSI 3J 清空计数，不提取终端正文，不改变滚动或协议行为。

- Expose a default no-op pre-CSI-3J-clear delegate hook and a macOS native-history wheel-row hook. They do not suppress clears or change ordinary scrolling; MyTerm uses them only for its Codex replay reading protection.
- 增加默认无动作的 CSI 3J 清空前委托，以及 macOS 原生历史滚动行数入口；不忽略清空、不改变普通滚动，主程序仅用于 Codex 重绘阅读保护。

- Allow the macOS host to override drawing for a temporary reading image on the existing surface, preserving alpha instead of compositing translucent overlays over live text.
- 允许 macOS 主程序覆盖绘制，在原表面呈现临时阅读图像并保持透明度，避免透明叠层与实时文字透叠。

- Progressive logical-row selection has a host opt-in for alternate-screen coordinate repaint (including stale wrap flags). It infers continuation from full-width nonblank boundaries, matching styles and absence of aligned pane/table separators; ordinary drag selection and buffer flags remain unchanged. Only explicit token/logical-row selection passes selection-only wrap overrides to text extraction, rejecting stale hard-boundary flags as well as restoring joins. Exact-width hard breaks are inherently ambiguous; screen-line copy remains available. Blank delimiters also include Braille blank and Hangul fillers, without splitting emoji joiners. MyTerm 的备用屏幕逻辑行选择增加坐标重绘兜底，普通拖选与缓冲区折行标记不变；保留屏幕分行复制及满行硬换行的歧义说明。空白分隔增加盲文空白和韩文填充字符，不拆分 emoji 连接符。

- Native autowrap and explicit LF record a weak predecessor identity, its existing mutation generation and the boundary kind. Opted-in selection trusts current soft and hard boundaries, preserving exact-width hard breaks, whitespace and wide-character wraps; coordinate repaint uses visual evidence when the record has become stale. This metadata does not alter normal copying, rendering or wrap flags. 原生自动折行及显式 LF 记录前行弱引用、已有修改代数和软／硬边界类型；兜底选择优先信任仍有效的原生关系，保留恰好满行的硬换行、空白和宽字符折行。该元数据不改变普通复制、渲染或折行标记。

- macOS host opt-in `singleClickSelectsWhitespaceWord` selects on a completed local press/release, after link and mouse-report routing. The paired double-click gesture directly selects a logical row. Character selection anchors at press and clears an empty undragged press on release; Shift extensions and semantic modifier routes retain their policies. MyTerm enables this path; default SwiftTerm hosts do not. macOS 宿主可启用单击松开选词，位于链接／鼠标报告路由之后；配套双击直接选逻辑整行。字符拖选锚定按下位置，空按松开清除空选区，保留 Shift 扩展及带修饰键的语义路由；默认 SwiftTerm 宿主不启用。

- The single-click-token host policy pairs its token gesture with direct logical-row selection on the first double click, independent of earlier ranges. Generic hosts retain progressive double-click behavior when this policy is off. 单击选词宿主策略配套首次双击直接选逻辑整行，不依赖之前选区；未启用该策略的宿主保留原有连续双击行为。

- Changing the single-click-token host policy resets pending double-click progression at the next press while preserving the visible selection until a gesture changes it. This prevents a word selected in another policy from arming legacy row expansion. 更改单击选词宿主策略时重置下一次按下的连续双击状态，保留当前可见选区直至后续手势改变它，避免上一模式的词提前触发旧式整行扩展。

- macOS CoreGraphics retains one bounded foreground viewport image during DECSET 2026, including platform-forced draw calls; coalesced frames reuse it, and commit/timeout/resize release it. It excludes caret subviews and the theme layer background. Metal checks the flag before acquiring a new frame. A default no-op `synchronizedOutputDidCommit` hook lets the host restore reading only after commit; terminal parsing and real history deletion remain unchanged.
- macOS CoreGraphics 在 DECSET 2026 期间保留有限的视口前景图像，覆盖平台强制绘制；合并帧复用图像，提交／超时／resize 解除等待，不包含光标子视图或主题背景。Metal 在获取帧前检查同步标记。默认无动作的 `synchronizedOutputDidCommit` 钩子供宿主在提交后恢复阅读；不改变终端解析或真实历史清空。

- PTY 退出通知补偿：EOF 主动执行非阻塞 waitpid；EOF 或退出事件尚不可回收时，仅保留一个绑定 launch/PID 的短重试，普通活动 PTY 不轮询。回收、显式终止和析构取消重试；保持数据先于单次退出回调、原始退出状态及 PID/FD 所有权。
- PTY exit recovery: EOF also performs nonblocking waitpid. Only EOF/an exit event which is not waitable yet arms one launch/PID-bound retry; ordinary active PTYs are not polled. Reaping, explicit termination and deinit cancel retries, preserving output-before-single-exit callback, status and PID/FD ownership.

- macOS hosts can opt into local character selection on an unmodified left drag during mouse reporting. Defer the press until click release or the drag threshold. A local drag emits no button reports. Buffer activation cancels the pending gesture, and the host can query whether the release allows local copying. macOS 宿主可选择在鼠标报告开启时优先处理普通左键拖选。等松开或越过拖动阈值后再决定是否发送按键报告，换屏取消手势，宿主可查询松开事件是否允许本地复制。
