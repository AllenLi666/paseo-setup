# paseo-setup：用手机远程指挥电脑上的 Claude Code

用 [Paseo](https://github.com/getpaseo/paseo) 把手机变成遥控器：agent（Claude Code / Codex）在你的电脑上运行，你在手机上下任务、看进度、追加要求。

这个仓库把安装流程和常见的坑整理成了**一键脚本**，支持 **macOS** 和 **Windows**，方便自己装，也方便帮朋友装。

**目录**
- [一键安装：macOS](#一键安装macos)
- [一键安装：Windows](#一键安装windows)
- [手机配对](#手机配对)
- [使用方法](#使用方法)
- [常见问题](#常见问题)
- [帮朋友远程安装](#帮朋友远程安装)
- [安全提醒](#安全提醒)

---

## 前提条件

- **Claude Pro 或 Max 订阅**：用订阅账号登录 Claude Code，不用另外买 API 额度
- 电脑和手机都能访问境外网络（代理/专线建议开**全局模式或 TUN 模式**）
- 一部手机，安装 **Paseo** App（iOS / Android）

---

## 一键安装：macOS

打开「终端」（启动台搜索"终端"），粘贴运行：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh)
```

可选参数（加在命令末尾）：

| 参数 | 作用 |
|---|---|
| `--check` | 只检查环境，不安装、不修改任何东西 |
| `--mirror` | npm 使用国内镜像下载，网络慢时用 |
| `--no-start` | 装完不自动启动 Paseo |

例如只检查：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh) --check
```

---

## 一键安装：Windows

适用于 Windows 10 / 11。按 `Win` 键搜索 **PowerShell**，打开「Windows PowerShell」（**不需要**管理员），粘贴运行：

```powershell
[Net.ServicePointManager]::SecurityProtocol='Tls12'; irm https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.ps1 | iex
```

带参数运行（`-Check` 只检查，`-Mirror` 国内镜像，`-NoStart` 不自动启动）：

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.ps1))) -Check
```

Windows 版比 Mac 版多做几件事：

- 用 winget 安装缺少的 **Node.js** 和 **Git for Windows**（Claude Code 在 Windows 上需要 Git Bash）；
- 检查并清理用户环境变量里的中转地址；
- 询问是否把 PowerShell 执行策略改为 `RemoteSigned`，否则以后直接输入 `claude` / `paseo` 会报"禁止运行脚本"；
- Paseo 运行期间自动阻止电脑睡眠，退出后恢复。

> 请用上面的一行命令运行，不要把 `install.ps1` 下载后双击打开；旧版 PowerShell 直接打开文件时中文会乱码。

---

## 安装脚本做了什么

| 步骤 | 内容 | 会不会改东西 |
|---|---|---|
| 1 | 检查 Node.js ≥ 18（Windows 另查 Git） | 询问后安装 |
| 2 | 检查电脑能否连上 `relay.paseo.sh` 和 `api.anthropic.com` | 只检查 |
| 3 | 检查 Claude Code，没有就安装 | 询问后安装 |
| 4 | 检查 Claude Code 是否被改成**第三方中转地址**（证书报错的常见原因） | 询问后**先备份**再切回官方 |
| 5 | 实际调用一次 Claude Code；没登录就引导用**订阅账号**登录 | 打开登录流程 |
| 6 | 安装 / 升级 Paseo | 安装 |
| 7 | 建测试目录 `paseo-test`，防休眠启动 Paseo，显示配对二维码 | 启动 |

脚本**不会**读取、上传或保存任何密码、令牌、密钥。

---

## 手机配对

1. 手机安装 **Paseo** App。
2. 用手机浏览器打开 <https://relay.paseo.sh>，看到 `not found` 才说明手机网络通。打不开就把手机代理切到**全局模式**。
3. 电脑上启动 Paseo 后，问是否启用 relay 时选 `yes`，窗口里会出现二维码。
4. 用 App 扫码 → 点「连接」。
5. 「添加 project」→ 选 `paseo-test` → 选模型 → 发一句测试：
   > 读一下 readme.txt，新建 hello.md 写一句"来自手机的问候"

   看到 agent 回复、电脑上的 `paseo-test` 文件夹里多了 `hello.md`，就说明整条链路通了。

---

## 使用方法

### 每天怎么开

电脑上打开终端（Mac）或 PowerShell（Windows），运行：

| 系统 | 命令 |
|---|---|
| macOS | `caffeinate -dims paseo` |
| Windows | `paseo` |

窗口保持打开，手机 App 会自动连上。不用了按 `Ctrl+C` 停止。

> 已经配对过的手机不需要重新扫码。如果一直显示「正在重新连接」，看下面的常见问题。

### 在手机上干活

1. **添加项目**：首页「添加 project」，选电脑上的一个文件夹。agent 只在这个文件夹里读写文件。建议每个项目一个文件夹，处理重要数据时用副本。
2. **新建会话**：进入项目后新建会话，**一个任务一个会话**，上下文更干净。
3. **选模型**：输入框左下角选择。
   - 复杂分析、写代码：**Opus**（效果最好，订阅额度消耗快）
   - 简单整理、查文件：**Sonnet**（省额度）
   - 想要第二意见：切到 **Codex**（需电脑上装了 Codex 并登录）
4. **下任务**：用大白话说清楚目标、输入、输出，例如：
   > 把 data 文件夹里的门店销售 Excel 按门店汇总营业额，生成一个汇总表 summary.xlsx，金额保留两位小数
5. **跟进**：
   - 实时看 agent 运行了哪些命令、改了哪些文件；
   - 中途直接发消息追加要求（"再加一列环比"）；
   - 点麦克风可以**语音输入**，路上很方便；
   - 跑偏了可以点停止，再给新的指示。
6. **看结果**：让 agent 把结果总结出来，或者回到电脑上打开生成的文件。

### 使用 GPT 模型（Codex）

Paseo 里的 GPT 模型是通过 OpenAI 的 **Codex** 命令行工具调用的。需要 **ChatGPT Plus / Pro 等付费订阅**。

安装脚本会询问"也要在手机上用 GPT 模型吗？"，回答 `y` 就会自动安装并引导登录。也可以手动：

```bash
npm install -g @openai/codex
codex            # 选「Sign in with ChatGPT」，浏览器里授权后按 Ctrl+C 退出
```

装好后**重启 Paseo**，手机上选模型时就能看到 **Codex** 分组（GPT 系列模型）。

> 注意：OpenAI 同样限制访问地区，电脑的代理/专线出口要在 OpenAI 支持的国家或地区。

### 接着电脑上的会话继续

在终端里用 `claude` 做到一半要出门：

1. 在终端里按两次 `Ctrl+C` 退出那个会话（避免两边同时操作）；
2. 手机 App 首页点「导入会话」，选那个会话，就能接着聊。

回到电脑上想继续：进入同一个项目目录，运行 `claude --resume` 选择会话。

> Claude App（网页 / 桌面 / 手机版）里的聊天**不能**导入 Paseo。要交接的话，让 Claude 把背景和待办整理成一份 `交接.md` 放进项目目录，再在 Paseo 里让 agent 先读它。

### 权限模式

agent 默认可能是自动执行（auto mode），不逐条征求确认。处理真实业务数据、财务数据、服务器配置时，建议：

- 在 App 里把权限模式切换为**需要确认**；
- 或者让 agent 在数据副本 / git 分支（worktree）里工作，确认没问题再合并。

### 更新

重新运行一键安装命令即可，脚本会询问是否升级 Paseo。也可以手动：

```bash
npm install -g @getpaseo/cli@latest   # 升级 Paseo
claude update                          # 升级 Claude Code
```

### 卸载

```bash
npm uninstall -g @getpaseo/cli
```

并在手机 App 设置里移除这台电脑。

---

## 常见问题

（都是实际踩过的坑）

### 手机扫码后点「连接」没反应
手机连不上 `relay.paseo.sh`。用手机浏览器打开它测试；打不开就把手机代理切到全局模式，或在规则里让 `paseo.sh` 走代理。

### `API Error: Unable to connect to API (UNKNOWN_CERTIFICATE_VERIFICATION_ERROR)`
Claude Code 被配置成连第三方中转（例如用 CC Switch 设置过）。

- Mac 检查：`grep -i "ANTHROPIC_BASE" ~/.claude/settings.json`
- Windows 检查：`Select-String ANTHROPIC_BASE $env:USERPROFILE\.claude\settings.json`

有输出就说明在用中转。处理：CC Switch → Claude Code → 「Claude Official」点「启用」，或重新运行安装脚本让它自动处理。
如果没有中转地址仍报证书错误，可能是代理开了 HTTPS 解密（MitM），在代理客户端里关掉，或把 `anthropic.com` 排除。

### Claude Code 左上角显示 `API Usage Billing`
登录的是 API（Console）组织，按用量另外计费。在 Claude Code 里输入 `/logout`，再输入 `/login`，选 **Claude account with subscription**。成功后显示 `Claude Pro` / `Claude Max`。

### `/login` 提示 `no such file or directory` 或"无法识别"
`/login` 要在 Claude Code **里面**输入，不是在普通终端里。先运行 `claude` 进入，再输入。

### Paseo 模型列表里没有最新模型
先升级 Paseo（见「更新」），重启 `paseo`。还没有就在模型列表底部搜索，或点 Claude 旁边的铅笔图标手动添加模型 ID（例如 `claude-opus-5-5`）。

### 手机显示「正在重新连接」
电脑上的 Paseo 停了：窗口被关、电脑睡眠或断网。在电脑上重新运行 Paseo，必要时重新扫码。

### Mac：npm 安装报 `EACCES` 权限错误
不要直接加 `sudo`。改用用户目录：

```bash
mkdir -p ~/.npm-global && npm config set prefix ~/.npm-global
echo 'export PATH="$HOME/.npm-global/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

然后重新运行安装脚本。

### Windows：提示"无法加载文件 …ps1，因为在此系统上禁止运行脚本"
运行一次（只影响当前用户）：

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

或者改用 `paseo.cmd`、`claude.cmd` 运行。

### Windows：Claude Code 提示需要 Git Bash
安装 [Git for Windows](https://git-scm.com/download/win)（一路默认），关掉并重新打开 PowerShell。

### Windows：装完提示找不到 `node` / `paseo` 命令
关掉 PowerShell 窗口，重新打开一个再试。新装的软件要在新窗口里才生效。

### Windows：笔记本合盖后手机连不上
控制面板 → 电源选项 → 「选择关闭笔记本计算机盖的功能」→ 接通电源时改为「不采取任何操作」。

---

## 帮朋友远程安装

1. 用向日葵等远程桌面软件连上朋友的电脑。
2. 在他的终端 / PowerShell 里运行对应系统的一键安装命令。
3. **账号登录和浏览器授权由朋友本人操作**，密码不要发给你。
4. 用**朋友自己的手机**扫码配对。配对谁的手机，谁就能控制那台电脑。
5. 装完断开远程桌面，并让朋友关掉远程软件的无人值守访问。

---

## 安全提醒

- 二维码等于电脑控制权，不要截图外传。
- 处理真实业务数据、财务、生产服务器时，把权限模式调成「需要确认」，或在副本 / git worktree 里工作。
- 不要让 agent 在税务、银行、生产系统上执行提交、删除等不可逆操作，除非你明确确认过。
- 手机丢失时，在 Paseo 设置里移除该设备的配对。

---

本仓库只是安装辅助脚本，与 Paseo 及 Anthropic 官方无关。Paseo 本身的问题请到 [getpaseo/paseo](https://github.com/getpaseo/paseo) 反馈。
