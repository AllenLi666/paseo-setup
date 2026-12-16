# 问题汇总

这里收录了实际安装中遇到过的所有问题（两台 Mac 实测），按安装顺序排列。
每个问题都写了**现象 → 原因 → 脚本是否已自动处理 → 手动处理办法**。

> 遇到问题时，先运行一次检查模式，看哪一步是红色 ✘：
> ```bash
> bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh) --check
> ```

**目录**

| # | 问题 | 脚本已自动处理 |
|---|---|---|
| 1 | [不知道怎么打开 Mac 终端](#1-不知道怎么打开-mac-终端) | — |
| 2 | [远程桌面里快捷键、粘贴不好用](#2-远程桌面里快捷键粘贴不好用) | — |
| 3 | [没有安装 Node.js / 没有 Homebrew](#3-没有安装-nodejs--没有-homebrew) | ✅ 自动下载安装包 |
| 4 | [在 nodejs.org 找不到下载按钮](#4-在-nodejsorg-找不到下载按钮) | ✅ |
| 5 | [`code?: unbound variable`](#5-code-unbound-variable) | ✅ 已修复 |
| 6 | [修复后再运行还是旧报错（GitHub 缓存）](#6-修复后再运行还是旧报错github-缓存) | — |
| 7 | [npm 报 `EACCES: permission denied`](#7-npm-报-eacces-permission-denied) | ✅ |
| 8 | [npm 黄色警告 `install-scripts`](#8-npm-黄色警告-install-scripts) | ✅ |
| 9 | [电脑连不上 relay.paseo.sh / api.anthropic.com](#9-电脑连不上-relaypaseosh--apianthropiccom) | 只检查 |
| 10 | [`UNKNOWN_CERTIFICATE_VERIFICATION_ERROR` 证书错误](#10-unknown_certificate_verification_error-证书错误) | ✅ |
| 11 | [环境变量里也有中转地址（如 tokenrouter）](#11-环境变量里也有中转地址如-tokenrouter) | ✅ |
| 12 | [调用测试 90 秒没响应](#12-调用测试-90-秒没响应) | 部分 |
| 13 | [左上角显示 `API Usage Billing`](#13-左上角显示-api-usage-billing) | 提示 |
| 14 | [没有 Claude 订阅](#14-没有-claude-订阅) | — |
| 15 | [`/login` 提示 `no such file or directory`](#15-login-提示-no-such-file-or-directory) | — |
| 16 | [登录时浏览器没有自动打开](#16-登录时浏览器没有自动打开) | 提示 |
| 17 | [登录时 Claude Code 崩溃：`EINVAL: invalid argument, kqueue`](#17-登录时-claude-code-崩溃einval-invalid-argument-kqueue) | ✅ 已修复 |
| 18 | [终端设置提示 `Use Claude Code's terminal setup?`](#18-终端设置提示-use-claude-codes-terminal-setup) | 提示 |
| 19 | [想用 GPT 模型（Codex）](#19-想用-gpt-模型codex) | ✅ 可选步骤 |
| 20 | [`Enable voice features?` 选什么](#20-enable-voice-features-选什么) | 提示 |
| 21 | [手机扫码后点「连接」没反应](#21-手机扫码后点连接没反应) | 提示 |
| 22 | [手机模型列表里没有最新模型](#22-手机模型列表里没有最新模型) | — |
| 23 | [手机一直显示「正在重新连接」](#23-手机一直显示正在重新连接) | — |
| 24 | [Codex 提示 `unrecognized configuration setting`](#24-codex-提示-unrecognized-configuration-setting) | — |
| 25 | [Windows 专属问题](#25-windows-专属问题) | ✅ 大部分 |

---

## 1. 不知道怎么打开 Mac 终端

- 按 **⌘（Command）+ 空格**，输入 `终端`（英文系统输入 `Terminal`），回车。
- 或者：访达 → 应用程序 → 实用工具 → 终端。
- 或者：启动台 → 其他 → 终端。

## 2. 远程桌面里快捷键、粘贴不好用

**原因**：向日葵等远程软件会把 ⌘ 映射成你这边的 Win 或 Ctrl 键。

**处理**：⌘+空格 不管用就用访达打开终端；⌘+V 粘贴不了就在终端窗口里**右键 → 粘贴**。

## 3. 没有安装 Node.js / 没有 Homebrew

**现象**：`✘ 没有安装 Node.js`，脚本退出。

**脚本处理**：有 Homebrew 时用 `brew install node`；没有 Homebrew 时会**自动下载官方 .pkg 安装包并打开安装程序**（国内镜像优先）。安装过程中需要输入开机密码，由机主本人输入。

**手动处理**：浏览器打开 <https://npmmirror.com/mirrors/node/latest-v24.x/>，下载以 `.pkg` 结尾的文件，双击安装。装完**关掉终端（⌘+Q）重新打开**，运行 `node -v` 能看到版本号即可。

## 4. 在 nodejs.org 找不到下载按钮

**现象**：打开的是版本更新日志页（地址里有 `/blog/release/`），满屏 commit 列表。

**处理**：直接用下载地址，例如：
`https://npmmirror.com/mirrors/node/latest-v24.x/`，找 `.pkg` 文件下载。

## 5. `code?: unbound variable`

**现象**：脚本在「2/7 检查网络」处报 `line 104: code?: unbound variable` 退出。

**原因**：macOS 自带的 bash 是 3.2 版，变量后面紧跟中文标点时，会把标点的字节当成变量名的一部分。

**状态**：已修复（变量都加了 `${}`，并去掉了 `set -u`）。还遇到就看下一条。

## 6. 修复后再运行还是旧报错（GitHub 缓存）

**原因**：`raw.githubusercontent.com` 有约 5 分钟缓存，刚更新后可能还拿到旧版本。加 `?v=2` 之类的参数**不一定**有用。

**处理**：等几分钟；急用就把地址里的 `main` 换成最新的提交号（在仓库首页点 commits 复制），例如：
```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/<提交号>/install.sh) --mirror
```

## 7. npm 报 `EACCES: permission denied`

**现象**：安装 Claude Code 时报 `EACCES: permission denied, mkdir '/usr/local/lib/node_modules/...'`。

**原因**：用官方 .pkg 装的 Node，npm 全局目录在 `/usr/local`，普通用户没有写权限。

**脚本处理**：自动把 npm 全局目录改到用户自己的 `~/.npm-global`，并加进 PATH（写入 `~/.zshrc`、`~/.bash_profile`）。不需要 sudo。

**手动处理**（不要直接加 sudo）：
```bash
mkdir -p ~/.npm-global && npm config set prefix ~/.npm-global
echo 'export PATH="$HOME/.npm-global/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

## 8. npm 黄色警告 `install-scripts`

**现象**：
```
npm warn install-scripts 1 package has install scripts not yet covered by allowScripts:
npm warn install-scripts   @anthropic-ai/claude-code@2.1.347 (postinstall: node install.cjs)
```

**原因**：新版 npm 默认**不运行**包自带的安装脚本。Claude Code 的 postinstall、Paseo 依赖的 `node-pty`、`esbuild`、`msgpackr-extract` 都需要运行安装脚本，被拦下就会装得不完整（表现为命令没反应或运行出错）。

**脚本处理**：自动识别被拦的包名，用 `--allow-scripts=包名` 重新安装。已装但不完整的 Claude Code 也会被检测出来并重装。

**手动处理**：
```bash
npm install -g @anthropic-ai/claude-code --force --allow-scripts=@anthropic-ai/claude-code
npm install -g @getpaseo/cli --force --allow-scripts=esbuild,msgpackr-extract,node-pty
```

## 9. 电脑连不上 relay.paseo.sh / api.anthropic.com

**原因**：代理/专线只开了「系统代理」或「规则模式」，终端里的程序默认**不走**系统代理。

**处理**：电脑上的代理客户端切到**全局模式**或 **TUN / 增强模式**。检查：
```bash
curl -sI --max-time 10 https://relay.paseo.sh | head -1
curl -sI --max-time 10 https://api.anthropic.com | head -1
```
两行都出现 `HTTP/...` 就通了（404 也算正常）。

另外，代理出口所在的国家或地区必须在 Claude 支持的范围内，否则登录会失败或账号受限。

## 10. `UNKNOWN_CERTIFICATE_VERIFICATION_ERROR` 证书错误

**现象**：`API Error: Unable to connect to API (UNKNOWN_CERTIFICATE_VERIFICATION_ERROR)`，或 `claude -p` 卡住不动。

**原因**：Claude Code 被配置成连**第三方中转**（如 `aiapis.help`、`api.tokenrouter.com`），通常是用 CC Switch 设置的。配置写在 `~/.claude/settings.json` 的 `env.ANTHROPIC_BASE_URL` 里。

**检查**：
```bash
grep -i "ANTHROPIC_BASE" ~/.claude/settings.json
```

**脚本处理**：先备份为 `settings.json.bak-时间`，再删掉中转地址和中转密钥。

**手动处理**：CC Switch → Claude Code 标签 → 「Claude Official」那行点**启用**。
想换回中转：把 `.bak-` 备份文件拷回去即可。

如果没有中转地址仍报证书错误：代理客户端开了 HTTPS 解密（MitM），关掉它或把 `anthropic.com` 排除。

## 11. 环境变量里也有中转地址（如 tokenrouter）

**现象**：`✘ 环境变量 ANTHROPIC_BASE_URL=https://api.tokenrouter.com`。改完 settings.json 之后，实际还是连中转。

**原因**：中转地址和密钥还写在 `~/.zshrc` 等启动文件里（`export ANTHROPIC_BASE_URL=...`、`export ANTHROPIC_AUTH_TOKEN=...`）。

**脚本处理**：在 `~/.zshrc`、`~/.zprofile`、`~/.zshenv`、`~/.bash_profile`、`~/.bashrc`、`~/.profile` 里找到这些行，先备份再注释掉；本次安装过程也不再使用这些变量。

**装完后务必关掉终端重新打开一个**，新窗口才不带旧变量。

## 12. 调用测试 90 秒没响应

**原因**（按可能性）：
1. 还连着中转（见第 10、11 条）；
2. 电脑网络不通（见第 9 条）；
3. Claude Code 装得不完整（见第 8 条）。

脚本会按顺序处理这些，处理完会进入登录流程。

## 13. 左上角显示 `API Usage Billing`

**原因**：登录的是 API（Console）组织，按用量另外计费，不是订阅。

**处理**：在 Claude Code 里输入 `/logout`，再输入 `/login`，选 **Claude account with subscription**。成功后左上角显示 `Claude Pro` / `Claude Max` / `Claude Ultra` 之类的订阅名称。

## 14. 没有 Claude 订阅

用订阅账号登录 Claude Code 需要 **Pro、Max 等付费订阅**。之前一直用中转的用户往往没有订阅，需要先在 claude.ai 开通，再回到终端 `/login`。

## 15. `/login` 提示 `no such file or directory`

**原因**：`/login` 输到了普通终端（zsh）里。它要在 Claude Code **里面**输入。

**处理**：先运行 `claude` 进入（底部出现 `>` 输入框），再输入 `/login`。

## 16. 登录时浏览器没有自动打开

**现象**：显示 `Browser didn't open? Use the URL below to sign in (c to copy)` 和 `Paste code here if prompted >`。

**处理**：
1. 在终端按 **c** 复制链接，粘贴到浏览器打开；
2. 由账号本人登录并点授权；
3. 网页显示一串授权码，复制回终端，粘贴后回车。

授权码等于登录凭证，**不要发给别人或截图外传**。

## 17. 登录时 Claude Code 崩溃：`EINVAL: invalid argument, kqueue`

**原因**：旧版脚本用 `</dev/tty` 给 Claude Code 接键盘，macOS 上的 Bun 运行时不支持。

**状态**：已修复。仍遇到说明拿到了旧版脚本，见第 6 条。

## 18. 终端设置提示 `Use Claude Code's terminal setup?`

选 **2（No）**。选 Yes 需要重启终端（会把正在跑的脚本关掉），还会改变 Option 键行为。以后需要可以在 Claude Code 里输入 `/terminal-setup`。

## 19. 想用 GPT 模型（Codex）

Paseo 里的 GPT 模型是通过 OpenAI 的 **Codex** 命令行工具调用的，需要 **ChatGPT Plus / Pro 等付费订阅**。

**脚本处理**：登录完 Claude 后会问「也要在手机上用 GPT 模型吗？」，回答 `y` 自动安装并引导登录（默认跳过）。

**手动处理**（最好在**启动 Paseo 之前**装，否则装完要重启 Paseo）：
```bash
npm install -g @openai/codex
codex     # 选「Sign in with ChatGPT」，浏览器授权；进入主界面后 Ctrl+C 退出
```
如果直接进入 Codex 主界面（底部显示 GPT 模型名），说明之前已经登录过，不用再登录。

OpenAI 同样限制访问地区，代理出口要在支持的国家或地区。

## 20. `Enable voice features?` 选什么

这是 Paseo 的语音模式：手机 App 输入框右边的**声波按钮**，可以直接跟 agent 对话，它会用语音回复。语音识别和语音合成模型装在**电脑上**（几百 MB），录音不经过第三方云端。

- 只打字，或用手机键盘自带的语音输入：选 **No**（推荐，默认）；
- 想全程开口说话、解放双手：选 **Yes**。

以后可以在 Paseo 设置里再开。

## 21. 手机扫码后点「连接」没反应

**原因**：**手机**连不上 `relay.paseo.sh`（电脑能连不代表手机能连）。

**检查**：手机浏览器打开 <https://relay.paseo.sh>，看到 `not found` 才算通。

**处理**：手机上的代理/专线打开并切到**全局模式**（iPhone 状态栏应出现 VPN 图标），或在规则里让 `paseo.sh` 走代理。然后重新扫码。

## 22. 手机模型列表里没有最新模型

**原因**：Paseo 版本旧，或 Claude Code 没用订阅账号登录。

**处理**：
1. 确认 `claude --model claude-opus-5-5 -p "回复 ok"` 能正常返回；
2. 升级 Paseo：`npm install -g @getpaseo/cli@latest`，然后重启 Paseo；
3. 还没有就在模型列表底部搜索（如 `opus`），或点 Claude 旁边的铅笔图标手动添加模型 ID（如 `claude-opus-5-5`）。

## 23. 手机一直显示「正在重新连接」

**原因**：电脑上的 Paseo 停了：终端窗口被关、Mac 睡眠或合盖、电脑断网，或者代理断了。

**处理**：在电脑上重新运行 `caffeinate -dims paseo`。一般会自动重连，不行就重新扫码。

## 24. Codex 提示 `unrecognized configuration setting`

例如：`mcp_servers.node_repl.type is ignored`。这是 `~/.codex/config.toml` 里有过时的配置项，**不影响使用**。想消除提示的话，删掉 config.toml 里对应那一行。

## 25. Windows 专属问题

| 现象 | 处理 |
|---|---|
| 「无法加载文件 …ps1，因为在此系统上禁止运行脚本」 | `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`（脚本会询问并代为设置），或改用 `paseo.cmd`、`claude.cmd` |
| Claude Code 提示需要 Git Bash | 安装 [Git for Windows](https://git-scm.com/download/win)（脚本可用 winget 安装），然后重开 PowerShell |
| 装完提示找不到 `node` / `paseo` | 关掉 PowerShell 重新打开 |
| 笔记本合盖后手机连不上 | 控制面板 → 电源选项 → 「选择关闭笔记本计算机盖的功能」→ 接通电源时改为「不采取任何操作」 |
| 中文乱码 | 用 README 里的 `irm ... \| iex` 一行命令运行，不要下载 .ps1 后双击 |
