# MyTerm 3.5.1

## 简体中文

- 文本选择方式改为紧凑的 200pt 选单，使用“单击选词”／“双击选词”短标题，下方保留完整手势说明。
- SSH 密钥设置新增“复制公钥”：直接复制当前同名 `.pub` 文件的完整内容并显示结果；文件无法读取时保留剪贴板。
- 回归覆盖中英文最小／较大窗口的选单宽度和标题，以及公钥的注释／换行、最新内容、读取失败和实际按钮操作。
- 既有双模式选择与密钥引用／删除检查保留。此前 PTY／SSH 退出通知间歇问题仍未确认根因；实体设备、用户 tmux 配置、Intel 与最低 macOS 仍需现场验收。

## English

- Use a compact 200pt text-selection popup with short “Single-click words”/“Double-click words” labels and full gesture rules below.
- Add Copy Public Key in SSH Key settings: copy the complete current matching `.pub` file and report the result; read failures preserve the clipboard.
- Check popup width and title fit in both locales at minimum/larger sizes, plus public-key comments/newlines, latest contents, read failures and actual button actions.
- Preserve two-preset selection and key-reference/deletion checks. Earlier intermittent PTY/SSH exit-notification failures remain unexplained; physical devices, user tmux configurations, Intel and minimum macOS still need field acceptance.
