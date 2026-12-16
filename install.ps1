# =============================================================================
#  Paseo 一键安装（Windows 版）：用手机远程指挥电脑上的 Claude Code / Codex
#
#  用法（在「Windows PowerShell」里粘贴运行，不需要管理员）：
#    [Net.ServicePointManager]::SecurityProtocol='Tls12'; & ([scriptblock]::Create((irm https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.ps1))) -Mirror
#
#  带参数运行：
#    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/AllenLi666/paseo-setup/main/install.ps1))) -Check
#
#  参数：
#    -Check     只检查环境，不安装、不修改任何东西
#    -Mirror    npm 使用国内镜像（registry.npmmirror.com）下载
#    -NoStart   装完不自动启动 Paseo
#
#  这个脚本不会读取、上传或保存任何密码、令牌或密钥。
# =============================================================================
param(
  [switch]$Check,
  [switch]$Mirror,
  [switch]$NoStart
)

$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
# 本次运行允许执行 npm 生成的 .ps1 命令（只影响当前窗口）
try { Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force -ErrorAction SilentlyContinue } catch {}
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

function Step($t) { Write-Host ""; Write-Host "▶ $t" -ForegroundColor Cyan }
function Ok($t)   { Write-Host "  ✔ $t" -ForegroundColor Green }
function Warn($t) { Write-Host "  ! $t" -ForegroundColor Yellow }
function Bad($t)  { Write-Host "  ✘ $t" -ForegroundColor Red }
function Info($t) { Write-Host "    $t" }
function AskYN($q, $def = 'y') {
  $hint = if ($def -eq 'y') { '[Y/n]' } else { '[y/N]' }
  $a = Read-Host "  ? $q $hint"
  if ([string]::IsNullOrWhiteSpace($a)) { $a = $def }
  return ($a -match '^(y|yes)$')
}
function Has($cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function RefreshPath {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
              [Environment]::GetEnvironmentVariable('Path', 'User')
}
function NpmInstall($pkg) {
  $args2 = @('install', '-g', $pkg)
  if ($Mirror) { $args2 += '--registry=https://registry.npmmirror.com' }
  $out = (& npm.cmd @args2 2>&1 | Out-String)
  $ok = ($LASTEXITCODE -eq 0)
  ($out -split "`n" | Where-Object { $_ -notmatch 'install-scripts' } | Select-Object -Last 4) | ForEach-Object { Write-Host $_ }
  # 新版 npm 默认拦截包自带的安装脚本：识别被拦的包，放行后重装
  $allow = ([regex]::Matches($out, 'install-scripts\s+(\S+)@\d\S*\s+\(') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique) -join ','
  if ($ok -and $allow) {
    Info "npm 拦下了安装脚本，放行这些包后重装：$allow"
    & npm.cmd @args2 --force "--allow-scripts=$allow"
    $ok = ($LASTEXITCODE -eq 0)
  }
  return $ok
}
# 带超时运行一条命令，返回输出文字；超时返回 $null
function RunWithTimeout($cmdline, $workdir, $seconds) {
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = 'cmd.exe'
  $psi.Arguments = "/d /c $cmdline"
  $psi.WorkingDirectory = $workdir
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.RedirectStandardInput = $true
  try { $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8 } catch {}
  $p = [Diagnostics.Process]::Start($psi)
  $p.StandardInput.Close()
  $outTask = $p.StandardOutput.ReadToEndAsync()
  $errTask = $p.StandardError.ReadToEndAsync()
  if (-not $p.WaitForExit($seconds * 1000)) {
    try { & taskkill.exe /PID $p.Id /T /F | Out-Null } catch {}
    return $null
  }
  return ($outTask.Result + $errTask.Result)
}

$Problems = 0
Write-Host "Paseo 一键安装（Windows）—— 手机远程指挥电脑上的 AI 编程助手" -ForegroundColor White
if ($Check) { Write-Host "（检查模式：只看不改）" -ForegroundColor Yellow }

# ---------- 0. 系统 ----------
Step "0/8 检查系统"
$os = [Environment]::OSVersion.Version
Ok ("Windows {0}.{1} build {2}，PowerShell {3}" -f $os.Major, $os.Minor, $os.Build, $PSVersionTable.PSVersion)
$hasWinget = Has 'winget'
if (-not $hasWinget) { Warn "没有 winget（Windows 10 旧版本常见）。缺少的软件需要手动下载安装。" }

# ---------- 1. Node.js ----------
Step "1/8 检查 Node.js（需要 18 以上）"
$nodeOk = $false
if (Has 'node') {
  $nv = (& node -v) -replace '^v', ''
  if ([int]($nv.Split('.')[0]) -ge 18) { Ok "Node v$nv"; $nodeOk = $true } else { Bad "Node v$nv 版本太低" }
} else { Bad "没有安装 Node.js" }
if (-not $nodeOk) {
  $Problems++
  if (-not $Check -and $hasWinget -and (AskYN "用 winget 安装 Node.js LTS？")) {
    winget install -e --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
    RefreshPath
    if (Has 'node') { Ok "已安装 Node $(& node -v)"; $nodeOk = $true; $Problems-- }
  }
  if (-not $nodeOk) {
    Info "请从 https://nodejs.org 下载 LTS 版安装，关掉并重新打开 PowerShell 后再运行本脚本。"
    if (-not $Check) { return }
  }
}

# ---------- 2. Git（Claude Code 在 Windows 上需要 Git Bash） ----------
Step "2/8 检查 Git for Windows（Claude Code 需要用到）"
if (Has 'git') { Ok (& git --version) }
else {
  Bad "没有安装 Git"
  $Problems++
  if (-not $Check -and $hasWinget -and (AskYN "用 winget 安装 Git？")) {
    winget install -e --id Git.Git --accept-source-agreements --accept-package-agreements
    RefreshPath
    if (Has 'git') { Ok "已安装 $(& git --version)"; $Problems-- }
  }
  if (-not (Has 'git')) { Info "请从 https://git-scm.com/download/win 下载安装（一路默认即可）。" }
}

# ---------- 3. 网络 ----------
Step "3/8 检查网络（Paseo 中继 + Claude 官方接口）"
function NetCheck($name, $url) {
  try {
    $r = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    Ok "$name 可以连上（HTTP $($r.StatusCode)）"; return $true
  } catch {
    $resp = $_.Exception.Response
    if ($resp) { Ok "$name 可以连上（HTTP $([int]$resp.StatusCode)，404 也算正常）"; return $true }
    Bad "$name 连不上：$url"; return $false
  }
}
$netOk = (NetCheck "Paseo 中继" "https://relay.paseo.sh") -and (NetCheck "Claude 接口" "https://api.anthropic.com")
if (-not $netOk) {
  $Problems++
  Warn "电脑网络不通。请把代理/专线切到「全局模式」或「TUN 模式」后重试。"
  Info "只开浏览器代理不够：命令行程序默认不走系统代理。"
}
Warn "手机也要能连上：用手机浏览器打开 https://relay.paseo.sh ，看到 `"not found`" 才算通。"

# ---------- 4. Claude Code ----------
Step "4/8 检查 Claude Code"
if (Has 'claude') { Ok ("已安装：" + (& claude --version 2>$null | Select-Object -First 1)) }
else {
  Bad "没有安装 Claude Code"
  $Problems++
  if (-not $Check -and (AskYN "现在安装 Claude Code？")) {
    if (NpmInstall '@anthropic-ai/claude-code') { RefreshPath; Ok "Claude Code 安装完成"; $Problems-- }
    else { Bad "安装失败，请把上面的报错截图给帮你安装的人。"; return }
  }
}

# ---------- 5. 第三方中转配置 ----------
Step "5/8 检查是否被改成了第三方中转地址"
function IsOfficial($u) { return ([string]::IsNullOrEmpty($u) -or $u -match '^https://api\.anthropic\.com/?$') }
$relayFound = $false
$userEnv = [Environment]::GetEnvironmentVariable('ANTHROPIC_BASE_URL', 'User')
if (-not (IsOfficial $userEnv)) {
  Bad "用户环境变量 ANTHROPIC_BASE_URL=$userEnv"
  $relayFound = $true
  if (-not $Check -and (AskYN "删除这个环境变量（以及同组的中转密钥变量）？")) {
    foreach ($k in 'ANTHROPIC_BASE_URL', 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_API_KEY') {
      [Environment]::SetEnvironmentVariable($k, $null, 'User')
      Remove-Item "Env:\$k" -ErrorAction SilentlyContinue
    }
    Ok "已删除。"; $relayFound = $false
  }
} elseif (-not (IsOfficial $env:ANTHROPIC_BASE_URL)) {
  Bad "当前窗口里有 ANTHROPIC_BASE_URL=$($env:ANTHROPIC_BASE_URL)（可能来自系统变量或启动脚本，需手动删除）"
  $relayFound = $true
}

$settings = Join-Path $env:USERPROFILE '.claude\settings.json'
if (Test-Path $settings) {
  $raw = Get-Content $settings -Raw -Encoding UTF8
  $j = $null
  try { $j = $raw | ConvertFrom-Json } catch { Warn "settings.json 格式有误，跳过自动检查。" }
  $url = if ($j -and $j.env) { $j.env.ANTHROPIC_BASE_URL } else { $null }
  if (-not (IsOfficial $url)) {
    Bad "$settings 里设置了中转地址：$url"
    $relayFound = $true
    if (-not $Check) {
      Info "如果你装了 CC Switch，最简单的做法是：打开它 → Claude Code → 「Claude Official」点「启用」。"
      if (AskYN "或者由脚本自动处理（先备份，再删掉中转地址和中转密钥）？") {
        $bak = "$settings.bak-$(Get-Date -Format yyyyMMddHHmmss)"
        Copy-Item $settings $bak
        $ok = $false
        try {
          # 旧版 PowerShell 给外部程序传带引号的参数会出错，所以先写成临时文件再运行
          $js = Join-Path $env:TEMP 'paseo-setup-clean.js'
          Set-Content -Path $js -Encoding ASCII -Value @'
const fs=require("fs"); const f=process.argv[1];
const j=JSON.parse(fs.readFileSync(f,"utf8").replace(/^﻿/,""));
if (j.env) { for (const k of ["ANTHROPIC_BASE_URL","ANTHROPIC_AUTH_TOKEN","ANTHROPIC_API_KEY","ANTHROPIC_MODEL","ANTHROPIC_SMALL_FAST_MODEL","ANTHROPIC_DEFAULT_OPUS_MODEL","ANTHROPIC_DEFAULT_SONNET_MODEL","ANTHROPIC_DEFAULT_HAIKU_MODEL"]) delete j.env[k];
  if (!Object.keys(j.env).length) delete j.env; }
fs.writeFileSync(f, JSON.stringify(j,null,2)+"\n");
'@
          & node $js $settings
          $ok = ($LASTEXITCODE -eq 0)
          Remove-Item $js -ErrorAction SilentlyContinue
        } catch {}
        if ($ok) { Ok "已切回官方。原配置备份在：$bak"; $relayFound = $false }
        else { Bad "自动处理失败，请用 CC Switch 或手动修改。" }
      }
    }
  }
}
if (-not $relayFound) { Ok "没有第三方中转，连接的是 Anthropic 官方" } else { $Problems++ }

# ---------- 6. 登录（订阅账号） ----------
Step "6/8 检查 Claude Code 能否正常调用（会消耗极少量额度）"
$testDir = Join-Path $env:USERPROFILE 'paseo-test'
New-Item -ItemType Directory -Force -Path $testDir | Out-Null
$readme = Join-Path $testDir 'readme.txt'
if (-not (Test-Path $readme)) { 'hello paseo' | Set-Content -Path $readme -Encoding ASCII }

$claudeOk = $false
function TestClaude {
  $out = RunWithTimeout 'claude -p "Reply with exactly: ok"' $testDir 90
  if ($null -eq $out) { Bad "90 秒没有响应：多半是网络问题（见第 3 步）。"; return $false }
  if ($out -match '(?i)\bok\b' -and $out -notmatch '(?i)error|invalid|login') { return $true }
  $first = ($out -split "`n" | Select-Object -First 2) -join ' '
  Bad "调用失败：$first"
  if ($out -match 'CERTIFICATE') { Info "证书错误：多半是第 5 步的中转地址，或代理开了 HTTPS 解密（MitM）。" }
  if ($out -match '(?i)git.?bash') { Info "缺 Git Bash：请先安装 Git for Windows（第 2 步）。" }
  return $false
}
if (Has 'claude') {
  if (TestClaude) { Ok "Claude Code 调用正常"; $claudeOk = $true }
}
if (-not $claudeOk) {
  $Problems++
  if (-not $Check -and (Has 'claude')) {
    Write-Host ""
    Write-Host "  现在需要登录 Claude 账号：" -ForegroundColor White
    Info "1) 马上会打开 Claude Code。看到主题选择时，按方向键选好后回车。"
    Info "2) 选择登录方式时，选「Claude account with subscription」（Pro/Max 订阅），"
    Info "   不要选 Anthropic Console（那是按 API 用量另外计费）。"
    Info "3) 浏览器里由账号本人登录并点授权。"
    Info "   浏览器没自动打开：在窗口里按 c 复制链接，粘贴到浏览器打开；"
    Info "   授权后网页给出一串授权码，复制回窗口粘贴、回车（授权码不要发给别人）。"
    Info "   出现「Use Claude Code's terminal setup?」时选 2（No）。"
    Info "4) 进入主界面后，左上角应显示「Claude Pro」或「Claude Max」。"
    Info "   如果显示「API Usage Billing」，输入 /logout，再输入 /login 重新选订阅账号。"
    Info "5) 确认无误后，按两次 Ctrl+C 退出，脚本会继续。"
    Read-Host "  按回车继续" | Out-Null
    Push-Location $testDir
    try { & claude } catch {}
    Pop-Location
    if (TestClaude) { Ok "登录成功，调用正常"; $claudeOk = $true; $Problems-- }
    else { Info "请把这段输出截图给帮你安装的人。" }
  }
}

# ---------- 6b. Codex（可选，用 GPT 模型） ----------
Step "可选：Codex（在 Paseo 里使用 GPT 模型）"
if (Has 'codex') {
  Ok "已安装 Codex"
  Info "如未登录，在 PowerShell 运行 codex ，选「Sign in with ChatGPT」登录。"
} elseif ($Check) {
  Info "没有安装 Codex（不影响使用 Claude，需要 GPT 模型时再装）"
} elseif (AskYN "也要在手机上用 GPT 模型吗？（需要 ChatGPT Plus/Pro 等付费订阅）" 'n') {
  if (NpmInstall '@openai/codex') {
    RefreshPath
    Ok "Codex 安装完成"
    Info "马上会打开 Codex：选「Sign in with ChatGPT」，浏览器里由账号本人授权；进入主界面后按 Ctrl+C 退出。"
    Read-Host "  按回车继续" | Out-Null
    Push-Location $testDir; try { & codex } catch {}; Pop-Location
  } else { Bad "Codex 安装失败，可以之后手动运行：npm install -g @openai/codex" }
} else { Info "跳过。以后需要时重新运行本脚本即可。" }

# ---------- 7. Paseo ----------
Step "7/8 安装 Paseo"
if (Has 'paseo') {
  Ok "已安装 Paseo"
  if (-not $Check -and (AskYN "升级到最新版？（新版模型列表更全）")) {
    if (NpmInstall '@getpaseo/cli@latest') { Ok "已升级" }
  }
} elseif ($Check) {
  Bad "没有安装 Paseo"; $Problems++
} else {
  if (NpmInstall '@getpaseo/cli') { RefreshPath; Ok "Paseo 安装完成" }
  else { Bad "安装失败。网络慢可加 -Mirror 参数重试。"; return }
}

# ---------- 8. 收尾 ----------
Step "8/8 收尾"
Ok "测试目录：${testDir}（手机上先添加这个目录做测试）"

$policy = Get-ExecutionPolicy -Scope CurrentUser
if (-not $Check -and $policy -in 'Undefined', 'Restricted', 'AllSigned') {
  Warn "PowerShell 当前不允许运行 npm 安装的命令（以后直接输入 claude / paseo 会报“禁止运行脚本”）。"
  if (AskYN "把当前用户的执行策略改为 RemoteSigned（常用设置，只影响你这个用户）？") {
    Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    Ok "已修改。"
  } else { Info "不改也行：以后用 paseo.cmd、claude.cmd 来运行。" }
}

if ($Check) {
  Write-Host ""
  if ($Problems -eq 0) { Write-Host "检查通过，没有发现问题。" -ForegroundColor Green }
  else { Write-Host "发现 $Problems 处问题，见上面红色 ✘ 的条目。去掉 -Check 重新运行即可自动处理大部分问题。" -ForegroundColor Yellow }
  return
}
if ($Problems -gt 0) { Warn "还有 $Problems 处问题没解决（见上面红色 ✘），Paseo 可能连不上或用不了 Claude。" }

Write-Host @"

接下来：手机配对
  1. 手机安装 Paseo App（App Store / 应用商店搜索 Paseo）。
  2. 下面启动 Paseo 后：
     • 问「Enable voice features?」（语音功能，会下载几百 MB 模型）→ 一般选 No，以后可再开；
     • 问是否启用 relay → 选 yes，窗口里会出现二维码。
     扫码前先用手机浏览器打开 https://relay.paseo.sh ，看到 not found 才算手机网络通。
  3. 用本人的手机 App 扫码 → 点「连接」。
     点了没反应 = 手机连不上 relay.paseo.sh，把手机代理切到全局模式再扫。
  4. App 首页「添加 project」→ 选 paseo-test → 选模型（如 Opus 5.5）→ 发一句：
     读一下 readme.txt，新建 hello.md 写一句"来自手机的问候"

注意
  • 运行 Paseo 的 PowerShell 窗口不要关；电脑不能睡眠（脚本启动的 Paseo 运行期间会自动阻止睡眠）。
  • 二维码 = 电脑控制权，不要截图发给别人。
  • 笔记本合盖默认会睡眠：控制面板 → 电源选项 → 「选择关闭笔记本计算机盖的功能」改成「不采取任何操作」。
"@

if (-not $NoStart) {
  Read-Host "  按回车启动 Paseo" | Out-Null
  # 运行期间阻止系统睡眠（Paseo 退出后自动恢复）
  try {
    Add-Type -Namespace Win32 -Name Power -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);' -ErrorAction Stop
    [Win32.Power]::SetThreadExecutionState([uint32]'0x80000001') | Out-Null
  } catch {}
  & paseo.cmd
  try { [Win32.Power]::SetThreadExecutionState([uint32]'0x80000000') | Out-Null } catch {}
} else {
  Info "准备好后运行：paseo"
}
