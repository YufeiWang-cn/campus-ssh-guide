# Windows PowerShell 5.1 / PowerShell 7
# 仅预览示例：.\Setup-UU.ps1 -Preview -UserName demo_user
[CmdletBinding()]
param(
    [string]$UserName,
    [ValidateRange(1, 65535)][int]$Port = 22022,
    [switch]$Preview
)
$ErrorActionPreference = 'Stop'

function Confirm-UuListener {
    $listeners = @(Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue)
    if ($listeners.Count -ne 1 -or $listeners[0].LocalAddress -ne '127.0.0.1') {
        throw "未确认端口 $Port 仅在 127.0.0.1 监听。请检查 UU 的映射状态和端口。若监听了其他地址，请停用映射。"
    }
    $app = Get-Process -Id $listeners[0].OwningProcess
    if ($app.ProcessName -ne 'GameViewer' -or !$app.Path) {
        throw "无法确认端口 $Port 归 UU 远程使用。请检查端口是否被其他软件占用。"
    }
    $signature = Get-AuthenticodeSignature -LiteralPath $app.Path
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'NetEase|网易') {
        throw '无法核实 UU 远程的发行商签名。请检查是否使用官方 Windows 客户端。'
    }
}

function Confirm-SshConfig([string]$File) {
    # -G 只解析配置，不发起登录。已有的 Host * 等规则也会参与解析。
    $values = @(& ssh.exe -G -T -F $File demo-uu)
    $expect = @('hostname 127.0.0.1', "port $Port", "user $UserName", 'hostkeyalias demo-uu-server',
        'stricthostkeychecking ask', 'updatehostkeys false', 'forwardagent no')
    if ($LASTEXITCODE -ne 0 -or ($values -match '^(proxyjump|proxycommand) ') -or
        ($expect | Where-Object { $values -cnotcontains $_ })) {
        throw 'SSH 配置检查失败。请检查原有规则是否冲突，尤其是 Host *。'
    }
}

Write-Host "仅用于获准访问和转发的设备。请先打开 UU 端口映射，本地端口为 $Port。"
if (!$UserName) { $UserName = Read-Host '请输入服务器用户名（不要输入密码）' }
if ($UserName -cnotmatch '\A[A-Za-z0-9_][A-Za-z0-9_.-]{0,63}\z') {
    throw '用户名只支持英文字母、数字、下划线、点和短横线。特殊账号请按教程手动配置。'
}

$block = @"
Host demo-uu
    HostName 127.0.0.1
    Port $Port
    User $UserName
    HostKeyAlias demo-uu-server
    StrictHostKeyChecking ask
    UpdateHostKeys no
    ForwardAgent no
"@
Write-Output $block
if ($Preview) { return }

if (!(Get-Command ssh.exe -CommandType Application -ErrorAction SilentlyContinue)) {
    throw '找不到 ssh.exe。请在 Windows 的“可选功能”中安装 OpenSSH 客户端。'
}
Confirm-UuListener
$folder = Join-Path $env:USERPROFILE '.ssh'
$config = Join-Path $folder 'config'
foreach ($path in @($folder, $config)) {
    if ((Test-Path -LiteralPath $path) -and
        ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw '检测到链接或重定向，请按教程手动检查 SSH 配置。'
    }
}
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$exists = [IO.File]::Exists($config)
$old = ''
if ($exists) {
    try { $old = $utf8.GetString([IO.File]::ReadAllBytes($config)) }
    catch { throw '无法用 UTF-8 读取原配置，请手动检查文件和编码。' }
    if ($old -match '[\x00\uFEFF]|(?im)^[ \t]*(Include|Match)[ \t=]') {
        throw '原配置含特殊编码、Include 或 Match，请按教程手动配置。'
    }
    if ($old -match '(?im)^[ \t]*Host[ \t=][^#\r\n]*(?<![\w.-])demo-uu(?=["#\s]|$)') {
        throw '已存在 demo-uu，不会重复添加。请核对已有入口。'
    }
}

Write-Host "将添加到 $config，已有文件会在同目录备份。"
if ((Read-Host '确认已获授权并写入？输入 Y 确认，按回车取消') -ne 'Y') { return }
Confirm-UuListener
[IO.Directory]::CreateDirectory($folder) | Out-Null
$pending = Join-Path $folder ([IO.Path]::GetRandomFileName())
$backup = "$config.uu-$(Get-Date -Format yyyyMMdd-HHmmss-fff).bak"
try {
    $next = if ($old) { $old + "`r`n`r`n" } else { '' }
    [IO.File]::WriteAllText($pending, $next + $block + "`r`n", $utf8)
    Confirm-SshConfig $pending
    if ($exists) {
        if ($utf8.GetString([IO.File]::ReadAllBytes($config)) -cne $old) {
            throw '原文件在操作期间发生变化，请重新检查。'
        }
        [IO.File]::Replace($pending, $config, $backup)
        Write-Host "已保存备份 $backup"
    } else {
        [IO.File]::Move($pending, $config)
    }
} finally {
    if ([IO.File]::Exists($pending)) { [IO.File]::Delete($pending) }
}
Write-Host '已添加 demo-uu。请保留映射窗口，在 VS Code 中选择此入口。'
Write-Host '首次连接时请与管理员核对 SHA256 主机指纹，完全一致才接受。'
