# paseo-setup：手机远程指挥 Mac 上的 Claude Code

用 [Paseo](https://github.com/getpaseo/paseo) 把手机变成遥控器：agent（Claude Code / Codex）在你的 Mac 上运行，你在手机上下任务、看进度、追加要求。

这个仓库把安装流程和常见的坑整理成了**一键脚本**，方便自己装，也方便帮朋友装。

---

## 一键安装（macOS）

在 Mac 的「终端」里粘贴运行：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh)
```

国内网络下载 npm 包很慢时，加 `--mirror`：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh) --mirror
```

只想**检查环境、不改任何东西**，加 `--check`：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh) --check
```

### 脚本会做什么

| 步骤 | 内容 | 会不会改东西 |
|---|---|---|
| 1 | 检查 Node.js ≥ 18，没有的话可用 Homebrew 安装 | 询问后安装 |
| 2 | 检查电脑能否连上 `relay.paseo.sh` 和 `api.anthropic.com` | 只检查 |
| 3 | 检查 Claude Code，没有的话安装 | 询问后安装 |
| 4 | 检查 Claude Code 是否被改成了**第三方中转地址**（证书报错的常见原因） | 询问后**先备份**再切回官方 |
| 5 | 实际调用一次 Claude Code；没登录就引导用**订阅账号**登录 | 打开登录流程 |
| 6 | 安装 / 升级 Paseo | 安装 |
| 7 | 建测试目录 `~/paseo-test`，开防休眠，启动 Paseo 显示配对二维码 | 启动 |

脚本**不会**读取、上传或保存任何密码、令牌、密钥。

### 安装后：手机配对

1. 手机安装 **Paseo** App。
2. 用手机浏览器打开 <https://relay.paseo.sh>，看到 `not found` 才说明手机网络通。打不开就把手机代理切到**全局模式**。
3. 用 App 扫终端里的二维码 → 点「连接」。
4. 「添加 project」→ 选 `paseo-test` → 选模型 → 发一句测试：
   > 读一下 readme.txt，新建 hello.md 写一句"来自手机的问候"

---

## 前提条件

- macOS（Intel 和 Apple 芯片都可以）
- **Claude Pro 或 Max 订阅**（用订阅账号登录 Claude Code，不用另外买 API 额度）
- 电脑和手机都能访问境外网络（代理/专线建议开**全局或 TUN 模式**）

---

## 常见问题（都是实际踩过的坑）

### 手机扫码后点「连接」没反应
手机连不上 `relay.paseo.sh`。用手机浏览器打开它测试；打不开就把手机代理切到全局模式，或在规则里让 `paseo.sh` 走代理。

### `API Error: Unable to connect to API (UNKNOWN_CERTIFICATE_VERIFICATION_ERROR)`
Claude Code 被配置成连第三方中转（例如用 CC Switch 设置过）。检查：

```bash
grep -i "ANTHROPIC_BASE" ~/.claude/settings.json
```

有输出就说明在用中转。处理：CC Switch → Claude Code → 「Claude Official」点「启用」，或重新运行安装脚本让它自动处理。
如果没有中转地址仍报证书错误，可能是代理开了 HTTPS 解密（MitM），在代理客户端里关掉，或把 `anthropic.com` 排除。

### Claude Code 左上角显示 `API Usage Billing`
登录的是 API（Console）组织，按用量另外计费。在 Claude Code 里输入 `/logout`，再输入 `/login`，选 **Claude account with subscription**。成功后显示 `Claude Pro` / `Claude Max`。

### Paseo 模型列表里没有最新模型
先升级 Paseo：`npm install -g @getpaseo/cli@latest`，重启 `paseo`。还没有就在模型列表底部搜索，或点 Claude 旁边的铅笔图标手动添加模型 ID（例如 `claude-opus-5-5`）。

### `/login` 提示 `zsh: no such file or directory`
`/login` 要在 Claude Code **里面**输入，不是在普通终端里。先运行 `claude` 进入，再输入。

### npm 安装报 `EACCES` 权限错误
不要直接加 `sudo`。改用用户目录：

```bash
mkdir -p ~/.npm-global && npm config set prefix ~/.npm-global
echo 'export PATH="$HOME/.npm-global/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

然后重新运行安装脚本。

### 手机显示「正在重新连接」
电脑上的 `paseo` 停了（终端窗口被关、Mac 睡眠或断网）。重新运行 `caffeinate -dims paseo`，必要时重新扫码。

---

## 帮朋友远程安装

1. 用向日葵等远程桌面软件连上朋友的 Mac。
2. 在他的终端里运行上面的一键安装命令。
3. **账号登录和浏览器授权由朋友本人操作**，密码不要发给你。
4. 用**朋友自己的手机**扫码配对。配对谁的手机，谁就能控制那台电脑。
5. 装完断开远程桌面，并让朋友关掉远程软件的无人值守访问。

---

## 日常使用

- 一个任务开一个会话；复杂任务用 Opus，简单整理用 Sonnet 省额度。
- 「导入会话」可以把终端里用过的 Claude Code 会话接到手机上继续（导入前先在终端退出该会话）。
- Claude App 网页/桌面版里的聊天**不能**导入 Paseo；要交接就让 Claude 写一份交接文档放进项目目录，再让 agent 读。
- 防休眠启动：`caffeinate -dims paseo`

## 安全提醒

- 二维码等于电脑控制权，不要截图外传。
- 处理真实业务数据、财务、生产服务器时，把 agent 权限模式调成「需要确认」，或在副本 / git worktree 里工作。
- 手机丢失时，在 Paseo 设置里移除该设备的配对。

---

本仓库只是安装辅助脚本，与 Paseo 及 Anthropic 官方无关。Paseo 本身的问题请到 [getpaseo/paseo](https://github.com/getpaseo/paseo) 反馈。
