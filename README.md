# paseo-setup：用手机远程指挥电脑上的 Claude Code

用 [Paseo](https://github.com/getpaseo/paseo) 把手机变成遥控器：agent（Claude Code / Codex）在你的电脑上运行，你在手机上下任务、看进度、追加要求。

这个仓库把安装流程，以及实际安装中踩过的 **25 个坑**，整理成了**一键脚本**，支持 **macOS** 和 **Windows**。自己装、帮朋友装都适用。

| 文档 | 内容 |
|---|---|
| 本页 | 一键安装 + 完整安装教程（每一步会看到什么、怎么选） |
| [docs/usage.md](docs/usage.md) | 装好以后怎么用 |
| [docs/troubleshooting.md](docs/troubleshooting.md) | 问题汇总（25 个实际遇到的问题和解决办法） |

---

## 开始前准备好

- [ ] **Claude 付费订阅**（Pro、Max 等）。用订阅账号登录 Claude Code，不用另外买 API 额度。
- [ ] 想用 GPT 模型的话，还要 **ChatGPT 付费订阅**（可选）。
- [ ] **电脑和手机都能访问境外网络**，代理/专线开**全局模式或 TUN 模式**。只开浏览器代理不够。
- [ ] 手机上安装 **Paseo** App（App Store / 应用商店搜索 Paseo）。
- [ ] 电脑的**开机密码**和 **Claude 账号**由机主本人在场输入（帮别人装时尤其注意）。

---

## 一键安装

### macOS

按 **⌘+空格**，输入「终端」，回车打开终端，粘贴运行：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh) --mirror
```

### Windows 10 / 11

按 **Win** 键搜索 **PowerShell**，打开「Windows PowerShell」（**不需要**管理员），粘贴运行：

```powershell
[Net.ServicePointManager]::SecurityProtocol='Tls12'; & ([scriptblock]::Create((irm https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.ps1))) -Mirror
```

> 不要把 `install.ps1` 下载后双击打开；旧版 PowerShell 直接打开文件时中文会乱码。

### 参数

| macOS | Windows | 作用 |
|---|---|---|
| `--mirror` | `-Mirror` | npm 用国内镜像下载（推荐，上面的命令已带） |
| `--check` | `-Check` | 只检查环境，**不安装、不修改**任何东西。出问题时先跑这个 |
| `--no-start` | `-NoStart` | 装完不自动启动 Paseo |

> 刚更新脚本后的几分钟内，GitHub 可能还给出旧版本（有缓存）。急用的话，把地址里的 `main` 换成最新的提交号。

---

## 完整安装教程

脚本按下面的顺序执行。遇到提问**直接按回车就是推荐选项**，下面只列出需要注意的地方。

### 第 0 步：检查系统

显示 macOS 版本和芯片类型，Intel 和 M 系列芯片都支持。

### 第 1 步：Node.js

- 已安装：显示 `✔ Node v…`。
- 没安装：有 Homebrew 就用它装；没有的话，脚本会**自动下载官方安装包并打开安装程序**。一路点「继续 → 同意 → 安装」，需要开机密码时由机主输入，装完回到终端按回车。
- 如果看到 `! npm 全局安装目录 /usr/local 没有写权限`，接着出现 `✔ 已改为安装到用户目录 ~/.npm-global`，这是正常的，脚本已经自动处理（[问题 7](docs/troubleshooting.md#7-npm-报-eacces-permission-denied)）。

### 第 2 步：检查网络

两行都要是 ✔，显示 HTTP 404 也算正常。出现 ✘ 就把**电脑**的代理切到全局或 TUN 模式，再重新运行（[问题 9](docs/troubleshooting.md#9-电脑连不上-relaypaseosh--apianthropiccom)）。

### 第 3 步：Claude Code

没装或装得不完整，会自动安装。中间如果出现 `npm 拦下了安装脚本，放行这些包后重装`，属于正常情况（[问题 8](docs/troubleshooting.md#8-npm-黄色警告-install-scripts)）。

### 第 4 步：第三方中转检查

用过 CC Switch、中转站（如 aiapis、tokenrouter）的电脑会在这里出现 ✘。按回车让脚本处理：**先备份**，再切回官方。配置文件和 `~/.zshrc` 里的中转变量都会处理（[问题 10](docs/troubleshooting.md#10-unknown_certificate_verification_error-证书错误)、[问题 11](docs/troubleshooting.md#11-环境变量里也有中转地址如-tokenrouter)）。

> 切回官方后，就要用 Claude 订阅账号登录。没有订阅的话，先开通再继续。

### 第 5 步：登录 Claude（最关键）

脚本会实际调用一次 Claude Code。没登录就会自动打开 Claude Code，按下面操作：

1. 主题随便选，回车。
2. 登录方式选 **Claude account with subscription**。**不要**选 Anthropic Console（那是按 API 用量另外计费）。如果没有自动弹出选项，就在 `>` 输入框里输入 `/login` 回车。
3. 浏览器打开后，**机主本人**登录 Claude 账号，点授权。
   - 浏览器没打开：在终端按 **c** 复制链接，粘贴到浏览器打开；授权后把网页上的**授权码**复制回终端，回车。授权码不要发给别人。
4. 出现 `Use Claude Code's terminal setup?` 时选 **2（No）**。
5. 看到 `Login successful` 后按回车。左上角应显示 **Claude Pro / Max / Ultra** 等订阅名称。如果显示的是 `API Usage Billing`，输入 `/logout`，再输入 `/login` 重新登录。
6. 按 **两次 Ctrl+C** 退出 Claude Code，脚本会继续。

### 可选步骤：Codex（GPT 模型）

问「也要在手机上用 GPT 模型吗？」：有 ChatGPT 付费订阅就输入 `y` 回车，脚本会安装 Codex 并打开登录，选 **Sign in with ChatGPT**；没有就直接回车跳过。

### 第 6 步：安装 Paseo

自动安装。出现 `放行这些包后重装：esbuild,msgpackr-extract,node-pty` 属于正常情况。

### 第 7 步：启动 Paseo

1. 「开启防休眠？」→ 回车（推荐）。
2. 按回车启动 Paseo。
3. `Enable voice features?`（语音功能）→ 一般选 **No**，直接回车。这个功能会在电脑上下载几百 MB 的语音模型，以后需要可以再开（[问题 20](docs/troubleshooting.md#20-enable-voice-features-选什么)）。
4. 问是否启用 relay → 选 **yes**。
5. 终端出现**二维码**。这个窗口**不要关**。

### 第 8 步：手机配对

1. 手机浏览器打开 <https://relay.paseo.sh>，看到 **not found** 才说明手机网络通。打不开就把**手机**的代理切到全局模式（[问题 21](docs/troubleshooting.md#21-手机扫码后点连接没反应)）。
2. 打开 Paseo App，扫描终端里的二维码，点「**连接**」。
3. 首页「添加 project」→ 选 `paseo-test` → 左下角选模型（如 Opus 5.5）→ 发送：
   > 读一下 readme.txt，新建 hello.md 写一句"来自手机的问候"
4. agent 回复了，电脑上的 `paseo-test` 文件夹里也多了 `hello.md`，就说明全部完成了。

🎉 装好后怎么日常使用，看 [docs/usage.md](docs/usage.md)。

---

## 最常见的 5 个问题

| 现象 | 原因 | 处理 |
|---|---|---|
| 手机扫码后点「连接」没反应 | 手机连不上 relay.paseo.sh | 手机代理开全局模式 |
| `UNKNOWN_CERTIFICATE_VERIFICATION_ERROR` | Claude Code 连着第三方中转 | 重跑脚本，或在 CC Switch 里启用 Claude Official |
| npm 报 `EACCES` | 全局目录没有写权限 | 重跑脚本（自动处理），不要用 sudo |
| 左上角显示 `API Usage Billing` | 登录的不是订阅账号 | `/logout` 后 `/login`，选 subscription |
| 手机一直「正在重新连接」 | 电脑上的 Paseo 停了或电脑睡眠了 | 电脑上运行 `caffeinate -dims paseo` |

其余问题看 [docs/troubleshooting.md](docs/troubleshooting.md)。

---

## 帮朋友远程安装

1. 用向日葵等远程桌面软件连上朋友的电脑。远程时 ⌘ 键可能被映射，粘贴不了就**右键 → 粘贴**。
2. 先跑一次检查模式，看缺什么：
   ```bash
   bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh) --check
   ```
3. 再运行一键安装命令，按上面的教程一步步来。
4. **开机密码、Claude / ChatGPT 账号登录和授权，都由朋友本人操作**，不要让对方把密码发给你。
5. 用**朋友自己的手机**扫码配对。配对谁的手机，谁就能控制那台电脑。
6. 装完断开远程桌面，并让朋友关掉远程软件的无人值守访问。

---

## 脚本做了什么、没做什么

- 会修改的地方都会**先询问**，改配置前**先备份**（`*.bak-时间` 文件），包括 `~/.claude/settings.json`、`~/.zshrc` 等。
- 会安装：Node.js（询问后）、Claude Code、Paseo、Codex（可选）。
- **不会**读取、上传或保存任何密码、令牌、密钥。
- 本仓库只是安装辅助脚本，与 Paseo、Anthropic、OpenAI 官方无关。Paseo 本身的问题请到 [getpaseo/paseo](https://github.com/getpaseo/paseo) 反馈。

## 安全提醒

- 二维码等于电脑控制权，不要截图外传。
- 处理真实业务数据、财务、生产服务器时，把权限模式调成「需要确认」，或在副本 / git worktree 里工作。
- 不要让 agent 在税务、银行、生产系统上执行提交、删除等不可逆操作，除非你明确确认过。
- 手机丢失时，在 Paseo 设置里移除该设备的配对。
