# Dual Claude · Claude 桌面版：在 Windows 上同时使用两个或更多账号

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · **中文** · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

*本文由 AI 翻译，欢迎通过 pull request 提交修正。*

在 Windows 上，与主应用同时运行**第二个（或第三个……）使用其他账号的 Claude 桌面应用**。每个额外的应用都有自己的数据文件夹、自己的任务栏按钮和自己颜色的图标。无需虚拟机，也无需第二个 Windows 用户。

> 非官方的社区解决方案，与 Anthropic 无关，也未获得 Anthropic 认可。它依赖应用未公开的行为，Claude 更新后可能失效。

![一台电脑， 两个 Claude。](docs/images/overview.zh-CN.webp)

## 版本 2.5 的新功能

- **账号窗口**。快捷方式 *Dual Claude* 会显示这台电脑上的所有账号：可以打开、登录、更改选项或移除。
- **看板窗口**。快捷方式 *Claude Board* 分三栏显示便签。你可以写便签、搜索全部便签，或把任务退回待办。
- **Claude Code 会提醒你有新便签**：勾选后，会话开始时就会提醒。做到一半停下的任务两小时后重新开放，还可以让另一个 AI 检查已完成的任务。
- **看板可以供多台电脑使用**，放在它们都能访问的文件夹里即可。
- **第二个 ChatGPT 应用**，使用自己的账号：`-App ChatGPT`。
- Claude **更新后重新打开**，以及把主账号的 **Claude Code 聊天复制**到另一个账号。
- 可选插件 **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)**：在 Claude Code 中用一行显示后台任务。电脑上有 Git 时，wrong-once 现在以插件形式安装，因此也能让 Claude 停下。
- **macOS 和 Linux**（实验性）。参见 [macOS 和 Linux](#mac-linux)。

## 版本 2.4 的新功能

- **安装窗口**：双击 `Setup.cmd`，勾选需要的功能，然后点击“安装”。再次打开即可启用或关闭某项功能。支持本指南的九种语言。
- **其他 AI 也能使用看板**：经你允许后，电脑上的 ChatGPT (Codex)、Cursor 等 AI 也可以读写便签。参见[共享看板](#board)。
- **两个可选技能**，由你的所有账号共用：[wrong-once](https://github.com/MarcoDeliaBot/wrong-once) 记录项目中已经犯过的错误，[reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page) 用页面回答。默认关闭。

## 版本 2.3 的新功能

- **可选的共享看板**：电脑上的各个 Claude 账号可以互相留下想法和任务。使用 `-Board` 启用。参见[共享看板](#board)。
- **脚本现在位于 `%USERPROFILE%\ClaudeProfiles\app`**，在 AppData 之外。以前，从 Claude 内部启动安装时，快捷方式可能仍指向旧脚本。

## 版本 2.2 的新功能

- **可选的彩色边框**：显示在配置文件的窗口四周，并用小标签标出名称，让你一眼看出正在哪个账号中输入。使用 `-Frame` 启用。

## 版本 2.1 的新功能

- **支持含重音字母或中日韩文字的用户名。** 以前在这类电脑上，快捷方式没有任何反应。
- **配置文件 2 不再与配置文件 20 至 29 混淆。**
- **登录更安全。** 同一时间只有一个转发器在监听，旧链接会被忽略。
- **可选：为某个配置文件单独保存 Claude Code 的设置、记忆和历史记录**，使用 `-SeparateCode`。
- **Claude 无法启动时会显示错误信息**，而不是毫无反应。如果 Windows 拒绝直接启动应用，则使用其别名 `claude-desktop.exe`。

更新方法：下载新版本，用相同的选项重新运行 `Install.ps1`。账号保持登录。

## 版本 2 的新功能

- **扩展可以在额外的应用中使用。** 它的数据文件夹现在是 `%USERPROFILE%\ClaudeProfiles\claude-2`，位于 AppData 之外。版本 1 的文件夹位于 AppData 中，Windows-MCP 或 Filesystem 等扩展无法安装。
- **编号配置文件。** `-Number 3` 设置第三个账号，`-Number 4` 设置第四个，以此类推。
- **每个配置文件都有自己的任务栏按钮和图标颜色**：2 蓝色，3 绿色，4 紫色，5 及以上灰色。主应用保留橙色图标。
- **`Move-ClaudeProfile.ps1`** 会把版本 1 的配置文件复制到新文件夹，账号保持登录。参见[从版本 1 升级](#upgrade)。

## 问题所在

打开第二个实例很简单，很多地方都有介绍：

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

如果 Claude 桌面版是以 MSIX 包形式安装的（来自 Microsoft Store 或 MSIX 安装程序），接下来会出现三个问题。

### 1. 无法登录

使用 Google 登录时，浏览器会通过 `claude://login/...` 链接把结果交还给应用。

1. Windows 会通过**该包的协议注册**打开这个链接。这条路径会忽略 `HKCU\Software\Classes\claude`，所以修改注册表没有任何作用，而且 Claude 每次启动时都会重写这个键。
2. 因此，这个链接启动 Claude 时**不会**带上你的 `--user-data-dir`，于是它到达的是**主**实例，而主实例会直接丢弃它。
3. 此外，如果浏览器已经登录了 claude.ai，登录页面不会把任何内容交还给应用。

结果：第二个窗口永远停留在登录界面。

### 2. 扩展无法安装

打包应用写入 AppData 的文件会被 Windows 重定向到一个私有副本中，位于 `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`。数据文件夹位于 AppData 时，Windows-MCP 或 Filesystem 等扩展无法在第二个应用中安装。可能的原因：Claude 的扩展安装程序会检查其工作文件夹的实际位置，如果位置不符就拒绝使用。AppData 之外的数据文件夹不会被重定向，扩展可以在那里安装。

### 3. 两个应用共用一个任务栏按钮

Windows 按应用 ID 对任务栏按钮分组，而两个实例的 ID 相同。两个窗口都位于同一个橙色图标下。

## 解决方法

- `Watch-ClaudeLogin.ps1` 会在几分钟内监听 Windows 发起的 `claude://login/...` 启动，并用**同一个链接**启动额外的实例。Electron 的单实例锁会把链接交给正在运行的窗口，由它完成登录。只有 `claude://login/` 链接会被转发，其中的一次性代码绝不会写入日志。只有首次登录（或退出登录后）才需要它。
- 配置文件 N 的数据文件夹是 `%USERPROFILE%\ClaudeProfiles\claude-N`，位于 AppData 之外。
- `Start-ClaudeSecondary.ps1` 启动实例，然后为它的窗口设置自己的应用 ID（`ClaudeProfiles.ClaudeN`）和自己的图标。窗口关闭后 Windows 会忘记这些设置，所以快捷方式在每次启动时都会重新设置。图标文件也位于 AppData 之外：对于打包应用的窗口，如果图标文件位于 AppData 中，任务栏会显示空白图标。

## 系统要求

- Windows 10/11
- 以 **MSIX 包**形式安装的 Claude 桌面版，来自 Microsoft Store 或 MSIX 安装程序。应用位于 `C:\Program Files\WindowsApps\Claude_...`。检查方法：

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  如果输出了版本号，就没问题。`SignatureKind` 为 `Store` 表示来自 Microsoft Store，为 `Developer` 表示来自 MSIX 安装程序：两者都可以。如果什么都没有输出，则本工具不适用。
- Windows PowerShell 5.1（系统自带）

## 安装

1. 下载或克隆本仓库。如果下载的是 ZIP，文件会位于名为 `dual-claude-main` 的文件夹中。
2. 在 PowerShell 中，从包含 `scripts` 的文件夹运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

最简单的方法：双击主文件夹中的 `Setup.cmd`，勾选需要的功能，然后点击“安装”。带选项运行时，`Setup.cmd` 会跳过窗口。

这会设置配置文件 2，并在开始菜单和桌面上创建两个快捷方式：

| 快捷方式 | 作用 |
|---|---|
| **Claude 2** | 打开第二个 Claude 应用。日常使用这个。 |
| **Claude 2 - Login** | 打开第二个应用，并运行登录转发器 10 分钟。仅在登录时使用。 |

如需第三个账号，用 `-Number 3` 再运行一次：会得到 **Claude 3** 和 **Claude 3 - Login**。

| 配置文件 | 数据文件夹 | 图标 |
|---|---|---|
| 1（你的主应用） | 不变 | 橙色 |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | 蓝色 |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | 绿色 |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | 紫色 |
| 5 及以上 | `%USERPROFILE%\ClaudeProfiles\claude-N` | 灰色 |

选项：`-Number 3` 用于其他配置文件，`-Name "Claude Work"` 用于更改快捷方式名称，`-DataDir "D:\Claude\work"` 用于使用其他数据文件夹（请放在 AppData 之外），`-NoDesktop` 只在开始菜单中创建快捷方式。版本 1 的 `-ProfileName` 选项仍然可用，但会把数据文件夹重新放回 AppData：不推荐。`-SeparateCode` 为该配置文件的 Claude Code 会话使用单独的文件夹 `%USERPROFILE%\.claude-N`（初始为空；不加此选项时，所有配置文件共用 `%USERPROFILE%\.claude`）。`-Frame` 在窗口四周绘制配置文件颜色的边框并显示其名称。配置文件打开期间，会有一个隐藏的 PowerShell 进程保持运行。`-Board`、`-OtherAIs`、`-WrongOnce` 和 `-ReplyAsPage` 会为你的所有账号启用看板、供其他 AI 使用的看板以及这两个技能。省略某个选项则保持原样；`-WrongOnce:$false` 将其关闭。你自行安装的技能绝不会被替换或删除。`-BoardNews` 让 Claude Code 告诉你有哪些便签在等待，`-BoardDir "Z:\board"` 把看板放到其他文件夹，`-KeepOpen` 在应用更新后重新打开该配置文件，`-BackgroundPills` 添加该插件，`-App ChatGPT` 则设置第二个 ChatGPT 应用而不是 Claude。wrong-once 需要 Python 3.9 或更高版本。电脑上有 Git 时，它以插件形式安装，也能让 Claude 停下；没有 Git 时只复制它的说明。

<a id="board"></a>

## 共享看板

![“把这个任务交给 Claude 2” “读一下看板” Claude 1, Claude 2, ChatGPT](docs/images/board.zh-CN.webp)

- 使用 `-Board` 安装后，会创建文件夹 `%USERPROFILE%\ClaudeProfiles\board`。每条便签是一个文件，依次从 `todo`（待办）移到 `taken`（已领取）再到 `done`（完成），避免两个 Claude 做同一件事。
- **Claude Code** 在主应用和额外配置文件中都会自动识别看板。在一个里说“把这个任务交给 Claude 1”，在另一个里说“读一下看板”。
- **聊天**需要 Filesystem 扩展，并允许它访问该文件夹。然后说：“阅读 board 文件夹中的 README 并照做”。
- **ChatGPT、Cursor 等其他 AI** 也可以使用看板，只需加上 `-OtherAIs`。它会把说明放到这些应用读取的文件夹 `%USERPROFILE%\.agents\skills` 中。在 ChatGPT 桌面应用左上角选择 **Codex**，然后说“使用 dual-claude-board：读一下看板”。它的普通聊天可以读取看板，但不能写入。它可能会请求写入该文件夹的权限。AI 读取的内容会发送给其运营公司。浏览器中的 ChatGPT 无法读取你电脑上的文件夹。
- 启用“Claude Code 会提醒你有新便签”（`-BoardNews`）后，会话开始时 Claude Code 会说明有哪些便签在等待。否则不会有任何通知：只有在你要求时，AI 才会读取看板。
- 快捷方式 *Claude Board* 会在窗口中打开看板，无需询问任何 AI。
- 已领取的任务如果两小时没有进展，就会重新开放。便签会保留已完成的内容。
- 如果想让人检查某个任务，请在便签中写明由谁检查。第二个 AI 会查看实际成果，并写下发现的情况。
- **多台电脑**：把看板放在它们都能访问的文件夹（网络、OneDrive、Dropbox），并在每台电脑上选择同一个文件夹。如果是同步文件夹，请等同步完成后，再让另一台电脑领取同一张便签。如果那台电脑关机，看板要等它开机后才能使用。
- 便签不是命令。Claude 收到的指示是：只有在你要求时才开始任务，并在删除、付款、发送或发布之前先征求你的同意。
- 所有配置文件都能读取看板，因此默认关闭。请勿在上面写密码。
- 卸载时绝不会删除便签。

<a id="upgrade"></a>
<a id="mac-linux"></a>

## macOS 和 Linux（实验性）

在主文件夹中运行：

```bash
bash mac-linux/dual-claude.sh add 2
```

它会用 `~/ClaudeProfiles` 中单独的数据文件夹打开 Claude，并创建启动图标。看板在这里也能使用。这里没有窗口、彩色边框和登录辅助：如果登录打开了错误的窗口，请完全退出主 Claude，登录另一个账号，然后再打开主 Claude。

## 从版本 1 升级

版本 1 把数据文件夹放在 `%LOCALAPPDATA%\Claude-Second`。要移动它并保持登录：

1. 关闭第二个 Claude 窗口。如果它的图标仍在通知区域中，右键单击并退出。
2. 下载版本 2，然后从包含 `scripts` 的文件夹复制配置文件：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   如果安装时使用了 `-ProfileName`，请改用你的文件夹名称。脚本从实际位置复制（如果包的 `LocalCache` 副本中的文件更多，就从那里复制），并且绝不会删除旧文件夹。
3. 安装版本 2。它会替换快捷方式：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   如果之前使用过 `-Name`，请加上同样的值。
4. 打开 **Claude 2**。它仍然处于登录状态。
5. 正常使用几天后，删除旧文件夹 `%LOCALAPPDATA%\Claude-Second` 及其副本 `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`。

## 首次登录

![Windows 送错了窗口。 Dual Claude 来纠正。](docs/images/sign-in.zh-CN.webp)

1. 在默认浏览器中**退出 claude.ai 的登录**（之后可以再登录回来）。
2. 打开 **Claude 2 - Login**。一个最小化的 PowerShell 窗口开始监听，同时第二个 Claude 窗口打开。
3. 在**第二个 Claude 窗口**中，点击**使用 Google 继续**（Continue with Google）（或 Apple）。停留在登录界面、并且在任务栏上有自己的蓝色按钮的那个就是它。
4. 在浏览器中，选择要用于第二个应用的账号。
5. 当浏览器询问“**要打开 Claude 吗？**”（Open Claude?）时，确认即可。
6. 几秒钟内第二个窗口就会完成登录。监听器会在 10 分钟后自动停止。

此后只需打开 **Claude 2**。

## 如果登录失败

查看这两个日志：

- `%TEMP%\claude-secondary-login.log` 中应包含 `Forwarded to the secondary instance: claude://login/google-auth`。
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` 中紧接着应包含 `[oauth] obtained new token`。

常见原因：

- **没有“Forwarded”行**：浏览器仍登录着 claude.ai（退出后重试），或者 10 分钟的监听时间已过（重新打开 **Claude 2 - Login**）。
- **有“Forwarded”但没有 token**：链接已过期。登录链接的有效期约为 30 分钟，并且只有最新的那个有效：在第二个窗口中再次点击**使用 Google 继续**，重新登录。

登录后，`main.log` 中可能马上出现 `AbortError` 行，这些都无害。

## 小贴士

- 请始终通过快捷方式打开额外的配置文件。快捷方式会为其窗口设置自己的任务栏按钮。如果用其他方式打开，它会与主应用共用按钮，直到你再次通过快捷方式打开它。
- 如果用 X 关闭第二个窗口，Claude 会继续在通知区域中运行。再次打开 **Claude 2** 即可让它重新出现。
- 固定到任务栏：开始 → 输入 `Claude 2` → 右键 → *固定到任务栏*（*Pin to taskbar*）。Windows 不允许脚本固定项目。
- 转发器日志位于 `%TEMP%\claude-secondary-login.log`。

## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

添加 `-RemoveProfile` 可同时删除该账号的本地数据（请先关闭其窗口）。请使用与安装时相同的 `-Number`、`-Name` 和 `-DataDir`。

## 局限性

- 版本 1 已在两台 Windows 11 电脑上测试（其中一台为 Insider Preview 版本），使用 Google 登录，两台都通过 MSIX 安装程序安装了 Claude 桌面版（`SignatureKind` 为 `Developer`，第一台上的版本为 18.35363）。在第二台电脑上，仅按照本 README 全新安装即可正常使用。
- 版本 2 已在一台 Windows 11 电脑上测试，Claude 桌面版 19.9903.1 来自 MSIX 安装程序：配置文件 2 到 11 及其任务栏按钮和图标、配置文件 2 中的 Windows-MCP，以及一个复制到新文件夹后仍保持登录的已登录配置文件。登录转发器未在版本 2 中重新测试：只有它的数据文件夹发生了变化。
- 版本 2.1 在 GitHub 的 Windows 机器上使用 Claude 应用的替身自动测试：快捷方式、任务栏 ID、登录转发、复制和卸载。尚未用真实登录测试。
- 版本 2.2 的边框以同样方式测试，并已在真实应用上检查：Windows 11、Claude desktop 20.10192.1、配置文件 2。
- 版本 2.3 的看板：安装过程以同样方式测试。两个真实账号已在使用 Windows-MCP 扩展的聊天中交接了一项任务并返回结果（Windows 11、Claude desktop 20.10192.1）。尚未在 Claude Code 会话中测试。
- 版本 2.4：窗口及其选项以同样方式测试，并在 Windows 11 上目视检查过窗口。ChatGPT 桌面应用（26.1215，切换到 Codex）和 Codex CLI 0.160.1 各自领取了 Claude 的一条便签，完成任务并留下了答复。Cursor 和其他 AI 尚未测试。
- 版本 2.5：每项新功能都以同样方式测试。在真实电脑（Windows 11）上检查过：Claude Code 2.1.358 的新便签提醒、第二个 AI 的检查（Codex CLI 0.180 找出了故意留下的错误）、background-pills 的安装和移除、两个窗口、与第一个 ChatGPT 并排打开第二个 ChatGPT 应用（仅到打开为止）、两台电脑之间双向传递便签，以及另一个账号已加载的 199 个复制的聊天。尚未用真实数据测试：在第二个 ChatGPT 中登录、真实更新后的重新打开，以及在另一个账号中继续复制的聊天。macOS 和 Linux 脚本只用应用的替代程序测试过。
- 尚未测试额外配置文件中的 Cowork。类似项目反映，它要求数据文件夹直接位于 `%APPDATA%` 中，并且同一时间只能在一个配置文件中运行。
- Microsoft Store 包的表现应该相同，但尚未测试。Apple 登录应该走相同的流程，但尚未测试。
- 不支持非 MSIX 包的安装方式。
- 主实例和额外实例的登录、应用设置、扩展和 MCP 服务器相互独立。Claude Code 的设置、记忆和历史记录是共享的，除非安装时使用 `-SeparateCode`。
- 如果 Anthropic 推出了内置的账号切换功能，请改用它。

## 支持本项目

如果它为你节省了时间，可以[请我喝杯咖啡 ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)。

## 许可证

[MIT](LICENSE)

边框改编自 skippzz 的 [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account)（MIT）。
