#!/usr/bin/env bash
# =============================================================================
#  Paseo 一键安装：用手机远程指挥 Mac 上的 Claude Code / Codex
#
#  用法（在 Mac 的「终端」里粘贴运行）：
#    bash <(curl -fsSL https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.sh)
#
#  可选参数：
#    --check      只检查环境，不安装、不修改任何东西
#    --mirror     npm 使用国内镜像（registry.npmmirror.com）下载
#    --no-start   装完不自动启动 Paseo
#
#  这个脚本不会读取、上传或保存任何密码、令牌或密钥。
# =============================================================================
set -o pipefail

CHECK_ONLY=0
USE_MIRROR=0
AUTO_START=1
for arg in "$@"; do
  case "$arg" in
    --check)    CHECK_ONLY=1 ;;
    --mirror)   USE_MIRROR=1 ;;
    --no-start) AUTO_START=0 ;;
    -h|--help)  sed -n '2,15p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "未知参数：${arg}（可用 --check / --mirror / --no-start）"; exit 1 ;;
  esac
done

# ---------- 输出样式 ----------
if [ -t 1 ]; then
  B=$'\033[1m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; C=$'\033[36m'; N=$'\033[0m'
else
  B=""; G=""; Y=""; R=""; C=""; N=""
fi
step() { printf "\n${B}${C}▶ %s${N}\n" "$*"; }
ok()   { printf "  ${G}✔${N} %s\n" "$*"; }
warn() { printf "  ${Y}!${N} %s\n" "$*"; }
bad()  { printf "  ${R}✘${N} %s\n" "$*"; }
info() { printf "    %s\n" "$*"; }

# 从键盘读取（兼容 curl | bash 的情况）
ask_yn() {  # ask_yn "问题" 默认(y/n)
  local q="$1" def="${2:-y}" ans hint="[Y/n]"
  [ "$def" = "n" ] && hint="[y/N]"
  if [ -r /dev/tty ]; then
    read -r -p "  ? $q $hint " ans </dev/tty 2>/dev/null || ans=""
  else
    ans=""
  fi
  ans="${ans:-$def}"
  case "$ans" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}
pause() { [ -r /dev/tty ] && read -r -p "  按回车继续…" _ </dev/tty || true; }

# macOS 没有 timeout 命令，用 perl 代替
run_timeout() { local s="$1"; shift; perl -e 'alarm shift; exec @ARGV' "$s" "$@"; }

PROBLEMS=0
NPM_REG=()
[ "$USE_MIRROR" = 1 ] && NPM_REG=(--registry=https://registry.npmmirror.com)

# 全局安装 npm 包。新版 npm 默认拦截包自带的安装脚本（install-scripts 警告），
# 这里自动识别被拦的包，放行后重装一次，保证 Claude Code / Paseo 装完整。
npm_g() {
  local pkg="$1" out rc allow
  out="$(npm install -g "$pkg" ${NPM_REG[@]+"${NPM_REG[@]}"} 2>&1)"; rc=$?
  printf '%s\n' "$out" | grep -vE 'install-scripts' | tail -4
  allow="$(printf '%s\n' "$out" | grep -E 'install-scripts' | sed -E 's/.*install-scripts +//; s/ \(.*//' \
           | grep -E '@[0-9]' | sed -E 's/@[^@]*$//' | sort -u | paste -sd, -)"
  if [ "$rc" = 0 ] && [ -n "$allow" ]; then
    info "npm 拦下了安装脚本，放行这些包后重装：${allow}"
    npm install -g "$pkg" --force --allow-scripts="$allow" ${NPM_REG[@]+"${NPM_REG[@]}"} 2>&1 | tail -3
    rc=${PIPESTATUS[0]}
  fi
  return "$rc"
}

printf "${B}Paseo 一键安装${N}  —— 手机远程指挥 Mac 上的 AI 编程助手\n"
[ "$CHECK_ONLY" = 1 ] && printf "${Y}（检查模式：只看不改）${N}\n"

# ---------- 0. 系统 ----------
step "0/7 检查系统"
if [ "$(uname -s)" != "Darwin" ]; then
  bad "这个脚本只支持 macOS。Windows / Linux 请看 README 里的手动步骤。"
  exit 1
fi
ok "macOS $(sw_vers -productVersion 2>/dev/null)（$(uname -m)）"

# ---------- 1. Node.js ----------
step "1/7 检查 Node.js（需要 18 以上）"
node_ok=0
if command -v node >/dev/null 2>&1; then
  NV="$(node -v | sed 's/^v//')"; NMAJOR="${NV%%.*}"
  if [ "${NMAJOR:-0}" -ge 18 ] 2>/dev/null; then
    ok "Node v$NV"; node_ok=1
  else
    bad "Node v$NV 版本太低"
  fi
else
  bad "没有安装 Node.js"
fi
if [ "$node_ok" = 0 ]; then
  PROBLEMS=$((PROBLEMS+1))
  if [ "$CHECK_ONLY" = 0 ] && command -v brew >/dev/null 2>&1 && ask_yn "用 Homebrew 安装 Node.js？" y; then
    brew install node && node_ok=1 && ok "已安装 Node $(node -v)"
  fi
  # 没有 Homebrew：下载官方 .pkg 安装包并打开图形安装器（国内镜像优先）
  if [ "$node_ok" = 0 ] && [ "$CHECK_ONLY" = 0 ] && ask_yn "自动下载 Node.js 官方安装包并打开安装程序？" y; then
    NODE_VER=""
    for base in https://npmmirror.com/mirrors/node https://nodejs.org/dist; do
      NODE_VER="$(curl -fsSL --max-time 15 "$base/index.json" 2>/dev/null | tr '{' '\n' | grep '"lts":"' | head -1 \
                  | sed -n 's/.*"version":"\(v[0-9.]*\)".*/\1/p')"
      if [ -n "$NODE_VER" ]; then
        PKG="/tmp/node-$NODE_VER.pkg"
        info "下载 Node.js ${NODE_VER}（${base}）…"
        if curl -fL --progress-bar -o "$PKG" "$base/$NODE_VER/node-$NODE_VER.pkg"; then break; fi
      fi
      NODE_VER=""
    done
    if [ -n "$NODE_VER" ] && [ -s "$PKG" ]; then
      open "$PKG"
      info "已打开安装程序：一路点「继续」→「同意」→「安装」，需要输入开机密码时由机主本人输入。"
      info "安装完成后回到这里。"
      pause
      for d in /usr/local/bin /opt/homebrew/bin; do case ":$PATH:" in *":$d:"*) ;; *) PATH="$d:$PATH" ;; esac; done
      hash -r
      if command -v node >/dev/null 2>&1; then ok "已安装 Node $(node -v)"; node_ok=1; PROBLEMS=$((PROBLEMS-1)); fi
    else
      bad "下载失败（网络问题）。"
    fi
  fi
  if [ "$node_ok" = 0 ]; then
    info "请手动安装：浏览器打开 https://npmmirror.com/mirrors/node/latest-v24.x/ （或 https://nodejs.org ），"
    info "下载以 .pkg 结尾的文件，双击安装；然后关掉终端（⌘+Q）重新打开，再运行本脚本。"
    [ "$CHECK_ONLY" = 0 ] && exit 1
  fi
fi

# npm 全局目录没有写权限（官方 .pkg 安装的 Node 常见）→ 改装到用户目录，不需要 sudo
if [ "$node_ok" = 1 ]; then
  NPM_PREFIX="$(npm config get prefix 2>/dev/null)"
  NPM_LIB="${NPM_PREFIX}/lib/node_modules"
  [ -d "$NPM_LIB" ] || NPM_LIB="$NPM_PREFIX"
  if [ -n "$NPM_PREFIX" ] && [ ! -w "$NPM_LIB" ]; then
    warn "npm 全局安装目录 ${NPM_PREFIX} 没有写权限（直接安装会报 EACCES）"
    if [ "$CHECK_ONLY" = 1 ]; then
      PROBLEMS=$((PROBLEMS+1))
    else
      USER_PREFIX="$HOME/.npm-global"
      mkdir -p "$USER_PREFIX"
      npm config set prefix "$USER_PREFIX"
      PATH_LINE='export PATH="$HOME/.npm-global/bin:$PATH"'
      for rc in "$HOME/.zshrc" "$HOME/.bash_profile"; do
        touch "$rc"
        grep -qF '.npm-global/bin' "$rc" || printf '\n# npm 全局命令（paseo-setup 添加）\n%s\n' "$PATH_LINE" >> "$rc"
      done
      export PATH="$USER_PREFIX/bin:$PATH"
      ok "已改为安装到用户目录 ~/.npm-global（不需要 sudo），并加入了 PATH"
    fi
  fi
fi

# ---------- 2. 网络 ----------
step "2/7 检查网络（Paseo 中继 + Claude 官方接口）"
net_check() {  # net_check 名称 地址
  local code
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$2" 2>/dev/null)"
  if [ -n "$code" ] && [ "$code" != "000" ]; then
    ok "$1 可以连上（HTTP ${code}，404 也算正常）"; return 0
  else
    bad "$1 连不上：$2"; return 1
  fi
}
net_ok=1
net_check "Paseo 中继" "https://relay.paseo.sh" || net_ok=0
net_check "Claude 接口" "https://api.anthropic.com" || net_ok=0
if [ "$net_ok" = 0 ]; then
  PROBLEMS=$((PROBLEMS+1))
  warn "电脑网络不通。请把代理/专线切到「全局模式」或「TUN/增强模式」后重试。"
  info "只开浏览器代理不够：终端里的程序默认不走系统代理。"
fi
warn "手机也要能连上：用手机浏览器打开 https://relay.paseo.sh ，看到 \"not found\" 才算通。"

# ---------- 3. Claude Code ----------
step "3/7 检查 Claude Code"
CV=""
command -v claude >/dev/null 2>&1 && CV="$(run_timeout 20 claude --version 2>/dev/null | head -1)"
if [ -n "$CV" ]; then
  ok "已安装：$CV"
elif command -v claude >/dev/null 2>&1; then
  bad "Claude Code 装得不完整（运行 claude --version 没反应）"
  PROBLEMS=$((PROBLEMS+1))
  if [ "$CHECK_ONLY" = 0 ] && ask_yn "重新安装 Claude Code？" y; then
    npm_g @anthropic-ai/claude-code && ok "Claude Code 重装完成" && PROBLEMS=$((PROBLEMS-1))
  fi
else
  bad "没有安装 Claude Code"
  PROBLEMS=$((PROBLEMS+1))
  if [ "$CHECK_ONLY" = 0 ] && ask_yn "现在安装 Claude Code？" y; then
    npm_g @anthropic-ai/claude-code \
      && ok "Claude Code 安装完成" \
      || { bad "安装失败。若提示 EACCES 权限错误，请看 README「常见问题」"; exit 1; }
  fi
fi

# ---------- 4. 第三方中转配置（证书错误的元凶） ----------
step "4/7 检查是否被改成了第三方中转地址"
SETTINGS="$HOME/.claude/settings.json"
relay_found=0
is_official() { case "$1" in ""|https://api.anthropic.com|https://api.anthropic.com/) return 0 ;; *) return 1 ;; esac; }
env_relay=0
if ! is_official "${ANTHROPIC_BASE_URL:-}"; then
  bad "环境变量 ANTHROPIC_BASE_URL=${ANTHROPIC_BASE_URL}"
  env_relay=1
fi
# 启动配置文件里写死的中转变量
RC_HITS=""
for rc in "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.zshenv" "$HOME/.bash_profile" "$HOME/.bashrc" "$HOME/.profile"; do
  [ -f "$rc" ] && grep -qE '^[[:space:]]*(export[[:space:]]+)?ANTHROPIC_(BASE_URL|AUTH_TOKEN|API_KEY)=' "$rc" && RC_HITS="$RC_HITS $rc"
done
if [ -n "$RC_HITS" ]; then
  env_relay=1
  bad "这些启动配置文件里写了中转变量：${RC_HITS}"
fi
if [ "$env_relay" = 1 ] && [ "$CHECK_ONLY" = 0 ]; then
  if [ -n "$RC_HITS" ] && ask_yn "把这些文件里的 ANTHROPIC_ 中转变量注释掉（先备份）？" y; then
    for rc in $RC_HITS; do
      cp "$rc" "$rc.bak-$(date +%Y%m%d%H%M%S)"
      sed -i '' -E 's/^([[:space:]]*(export[[:space:]]+)?ANTHROPIC_(BASE_URL|AUTH_TOKEN|API_KEY)=)/# paseo-setup 已停用: \1/' "$rc"
      ok "已处理 ${rc}（备份在同目录 .bak- 文件）"
    done
  fi
  # 本次运行里也清掉，后面的测试才是连官方
  unset ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN ANTHROPIC_API_KEY
  ok "本次安装过程已不再使用中转变量"
  warn "装完后请关掉终端重新打开一个，新窗口才会彻底不带中转变量。"
  [ -z "$RC_HITS" ] && info "变量不在常见启动文件里，可能是 CC Switch 或其他工具设置的，请在那里切回官方。"
  env_relay=0
fi
[ "$env_relay" = 1 ] && relay_found=1
URL=""
if [ -f "$SETTINGS" ]; then
  URL="$(node -e 'try{const j=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));process.stdout.write((j.env&&j.env.ANTHROPIC_BASE_URL)||"")}catch(e){}' "$SETTINGS" 2>/dev/null)"
fi
if ! is_official "$URL"; then
  bad "$HOME/.claude/settings.json 里设置了中转地址：$URL"
  relay_found=1
  if [ "$CHECK_ONLY" = 0 ]; then
    info "如果你装了 CC Switch，最简单的做法是：打开它 → Claude Code → 「Claude Official」点「启用」。"
    if ask_yn "或者由脚本自动处理（先备份，再删掉中转地址和中转密钥）？" y; then
      BAK="$SETTINGS.bak-$(date +%Y%m%d%H%M%S)"
      cp "$SETTINGS" "$BAK"
      node -e '
        const fs=require("fs"); const f=process.argv[1];
        const j=JSON.parse(fs.readFileSync(f,"utf8"));
        if (j.env) { for (const k of ["ANTHROPIC_BASE_URL","ANTHROPIC_AUTH_TOKEN","ANTHROPIC_API_KEY","ANTHROPIC_MODEL","ANTHROPIC_SMALL_FAST_MODEL","ANTHROPIC_DEFAULT_OPUS_MODEL","ANTHROPIC_DEFAULT_SONNET_MODEL","ANTHROPIC_DEFAULT_HAIKU_MODEL"]) delete j.env[k];
          if (!Object.keys(j.env).length) delete j.env; }
        fs.writeFileSync(f, JSON.stringify(j,null,2)+"\n");
      ' "$SETTINGS" \
        && { ok "已切回官方。原配置备份在：$BAK"; relay_found=$env_relay; } \
        || bad "自动处理失败（配置文件格式可能有误），请用 CC Switch 或手动修改。"
    fi
  fi
fi
if [ "$relay_found" = 0 ]; then ok "没有第三方中转，连接的是 Anthropic 官方"; else PROBLEMS=$((PROBLEMS+1)); fi

# ---------- 5. 登录（订阅账号） ----------
step "5/7 检查 Claude Code 能否正常调用（会消耗极少量额度）"
mkdir -p "$HOME/paseo-test" 2>/dev/null
[ -f "$HOME/paseo-test/readme.txt" ] || echo "hello paseo" > "$HOME/paseo-test/readme.txt"
claude_ok=0
if command -v claude >/dev/null 2>&1; then
  OUT="$(cd "$HOME/paseo-test" && run_timeout 90 claude -p "只回复两个字母：ok" 2>&1)"
  if printf '%s' "$OUT" | grep -qi "ok" && ! printf '%s' "$OUT" | grep -qiE "error|invalid|login"; then
    ok "Claude Code 调用正常"; claude_ok=1
  else
    bad "调用失败：$(printf '%s' "$OUT" | head -2)"
    case "$OUT" in
      *CERTIFICATE*) info "证书错误：多半是第 4 步的中转地址，或代理开了 HTTPS 解密（MitM）。" ;;
      *"Not logged in"*|*login*|*"API key"*) info "还没登录。" ;;
      "") info "90 秒没有响应：多半是网络问题（见第 2 步）。" ;;
    esac
  fi
fi
if [ "$claude_ok" = 0 ]; then
  PROBLEMS=$((PROBLEMS+1))
  if [ "$CHECK_ONLY" = 0 ] && command -v claude >/dev/null 2>&1; then
    printf "\n  ${B}现在需要登录 Claude 账号：${N}\n"
    info "1) 马上会打开 Claude Code。看到主题选择时选 Light mode 或 Auto，回车。"
    info "2) 选择登录方式时，选 ${B}Claude account with subscription${N}（Pro/Max 订阅），"
    info "   ${R}不要${N}选 Anthropic Console（那是按 API 用量另外计费）。"
    info "3) 浏览器里由账号本人登录并点授权。"
    info "   浏览器没自动打开：在终端按 c 复制链接，粘贴到浏览器打开；"
    info "   授权后网页给出一串授权码，复制回终端粘贴、回车（授权码不要发给别人）。"
    info "4) 「Use Claude Code's terminal setup?」选 2（No），否则要重启终端。"
    info "5) 进入主界面后，左上角应显示「Claude Pro」或「Claude Max」。"
    info "   如果显示「API Usage Billing」，输入 /logout，再输入 /login 重新选订阅账号。"
    info "6) 确认无误后，按两次 Ctrl+C 退出，脚本会继续。"
    pause
    # 用 bash <(curl ...) 运行时键盘输入本来就是终端，直接运行；
    # 只有在 curl | bash 这种情况下才改接 /dev/tty（否则 Claude Code 在 Mac 上会报 kqueue 错误崩溃）
    if [ -t 0 ]; then (cd "$HOME/paseo-test" && claude) || true
    else (cd "$HOME/paseo-test" && claude </dev/tty) || true; fi
    OUT="$(cd "$HOME/paseo-test" && run_timeout 90 claude -p "只回复两个字母：ok" 2>&1)"
    if printf '%s' "$OUT" | grep -qi "ok"; then ok "登录成功，调用正常"; claude_ok=1; PROBLEMS=$((PROBLEMS-1))
    else bad "仍然失败：$(printf '%s' "$OUT" | head -2)"; info "请把这段输出截图给帮你安装的人。"; fi
  fi
fi

# ---------- 5b. Codex（可选，用 GPT 模型） ----------
step "可选：Codex（在 Paseo 里使用 GPT 模型）"
CODEX_V=""
command -v codex >/dev/null 2>&1 && CODEX_V="$(run_timeout 20 codex --version 2>/dev/null | head -1)"
if [ -n "$CODEX_V" ]; then
  ok "已安装：$CODEX_V"
  info "如未登录，在终端运行 codex ，选「Sign in with ChatGPT」登录。"
elif [ "$CHECK_ONLY" = 1 ]; then
  info "没有安装 Codex（不影响使用 Claude，需要 GPT 模型时再装）"
elif ask_yn "也要在手机上用 GPT 模型吗？（需要 ChatGPT Plus/Pro 等付费订阅）" n; then
  if npm_g @openai/codex; then
    ok "Codex 安装完成"
    printf "\n  ${B}现在登录 ChatGPT 账号：${N}\n"
    info "1) 马上会打开 Codex，选「Sign in with ChatGPT」。"
    info "2) 浏览器里由账号本人登录并授权。"
    info "3) 进入 Codex 主界面后，按 Ctrl+C 退出，脚本会继续。"
    pause
    hash -r
    if ! command -v codex >/dev/null 2>&1; then
      warn "找不到 codex 命令。请关掉终端重新打开，运行 codex 完成登录。"
    elif [ -t 0 ]; then (cd "$HOME/paseo-test" && codex) || true
    else (cd "$HOME/paseo-test" && codex </dev/tty) || true; fi
  else
    bad "Codex 安装失败，可以之后手动运行：npm install -g @openai/codex"
  fi
else
  info "跳过。以后需要时重新运行本脚本即可。"
fi

# ---------- 6. Paseo ----------
step "6/7 安装 Paseo"
if command -v paseo >/dev/null 2>&1; then
  ok "已安装 Paseo"
  if [ "$CHECK_ONLY" = 0 ] && ask_yn "升级到最新版？（新版模型列表更全）" y; then
    npm_g @getpaseo/cli@latest && ok "已升级"
  fi
elif [ "$CHECK_ONLY" = 1 ]; then
  bad "没有安装 Paseo"; PROBLEMS=$((PROBLEMS+1))
else
  if npm_g @getpaseo/cli; then
    ok "Paseo 安装完成"
  else
    bad "安装失败"
    info "网络慢可加 --mirror 重试；EACCES 权限错误见 README「常见问题」（不要直接加 sudo）。"
    exit 1
  fi
fi

# ---------- 7. 收尾 ----------
step "7/7 收尾"
ok "测试目录：~/paseo-test（手机上先添加这个目录做测试）"

if [ "$CHECK_ONLY" = 1 ]; then
  echo
  if [ "$PROBLEMS" = 0 ]; then printf "${G}${B}检查通过，没有发现问题。${N}\n"
  else printf "${Y}${B}发现 $PROBLEMS 处问题，见上面红色 ✘ 的条目。${N}去掉 --check 重新运行即可自动处理大部分问题。\n"; fi
  exit 0
fi

if [ "$PROBLEMS" -gt 0 ]; then
  warn "还有 $PROBLEMS 处问题没解决（见上面红色 ✘），Paseo 可能连不上或用不了 Claude。"
fi

cat <<EOF

${B}接下来：手机配对${N}
  1. 手机安装 ${B}Paseo${N} App（App Store / 应用商店搜索 Paseo）。
  2. 下面启动 Paseo 后：
     • 问「Enable voice features?」（语音功能，会下载几百 MB 模型）→ 一般选 ${B}No${N}，以后可再开；
     • 问是否启用 relay → 选 ${B}yes${N}，终端会出现二维码。
     扫码前先用手机浏览器打开 https://relay.paseo.sh ，看到 not found 才算手机网络通。
  3. 用 ${B}本人${N} 的手机 App 扫码 → 点「连接」。
     点了没反应 = 手机连不上 relay.paseo.sh，把手机代理切到全局模式再扫。
  4. App 首页「添加 project」→ 选 paseo-test → 选模型（如 Opus 5.5）→ 发一句：
     ${C}读一下 readme.txt，新建 hello.md 写一句"来自手机的问候"${N}

${B}注意${N}
  • 运行 Paseo 的终端窗口不要关；Mac 不能休眠（下面会帮你开防休眠）。
  • 二维码 = 电脑控制权，不要截图发给别人。
EOF

if [ "$AUTO_START" = 1 ]; then
  if ask_yn "开启防休眠（Paseo 运行期间 Mac 不睡眠）？" y; then
    START_CMD=(caffeinate -dims paseo)
  else
    START_CMD=(paseo)
  fi
  echo
  pause
  if [ -t 0 ]; then exec "${START_CMD[@]}"; else exec "${START_CMD[@]}" </dev/tty; fi
else
  echo; info "准备好后运行：caffeinate -dims paseo"
fi
