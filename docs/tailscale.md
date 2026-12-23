[返回首页](../README.md)　·　[四页 PDF](guide.pdf)　·　[排查连接问题](#troubleshooting)

# 方案二｜Tailscale 与 Windows SSH 跳板

[回到方案一（UU 远程免费版）](guide.md)　·　[跳板排障](#troubleshooting)

**什么时候选这条路？** 如果已有获准的 Tailscale 网络，或者需要管理员严格限制哪台电脑能转发到哪个目标，可按这份教程配置。日常无需打开 UU。初次设置需要校内电脑的管理员配合。

**为什么列为备选？** 我们在一次对照中测得 Tailscale 经中继的 SSH 首次响应中位数为 1,004 毫秒，UU 为 42 毫秒，各 5 次。这里测的是转发通道就绪后收到 SSH 开头 4 个字节所需的时间。Tailscale 能直连时可能快得多。可以在 A 上运行 `tailscale ping B_TS`（先替换地址），看后续输出是 `direct`、对端地址还是 `via DERP(...)` 等中继标记。最初几次可能先中继后直连。诊断输出包含设备与网络信息，不要公开粘贴。[连接类型说明](https://tailscale.com/docs/reference/connection-types)

完成后，你可以在校外电脑 **A** 上运行 `ssh demo-away` 或在 VS Code 中选择 `demo-away`，直接打开 **C** 上的开发环境。**B** 留在校内，负责接通 C 的 SSH 端口。初次配置时可以到 B 跟前操作，也可以用获准的远程桌面工具。

[1. 准备网络和账号](#prepare)　→　[2. 设置校内跳板](#gateway)　→　[3. 设置本机](#client)　→　[4. 验证连接](#verify)

<a name="prepare"></a>

## 1. 准备网络和账号

> 本文适用于允许使用 Tailscale 和个人 SSH 跳板的环境。请先确认学校的网络规定、服务器授权范围和设备管理要求。如果学校提供能直连目标的 VPN，优先使用学校的方案。

| 设备 | 需要准备什么 | 在示例里替换哪些值 |
| --- | --- | --- |
| **A**　校外 Windows 电脑 | VS Code、Remote - SSH 扩展、OpenSSH 客户端、Tailscale | `A_TS` → A 的 Tailscale IPv4 地址 |
| **B**　校内 Windows 电脑 | 校园网、Tailscale、OpenSSH 服务端、管理员协助 | `B_TS` → B 的 Tailscale IPv4 地址，`B_USER` → B 上获准使用的小写 Windows 本地用户名 |
| **C**　Linux 服务器 | 已有 SSH 服务和可用的登录账号 | `C_LAN` → C 的校园网 IPv4 地址，`C_USER` → Linux 登录名 |

示例用 `22440` 作为 B 的 SSH 端口，用 `22` 作为 C 的 SSH 端口。请在所有配置和检查命令中使用各自获准的端口。不要把填好真实值的文件上传到公开仓库。

### 先确认 B 能访问 C

在 B 的 PowerShell 中替换 `C_LAN` 后执行。

```powershell
Test-NetConnection C_LAN -Port 22
```

看到 `TcpTestSucceeded : True` 表示 TCP 端口可达，账号能否登录要在最后验证。如果这里就失败，先检查 B 的校园网、C 的服务状态和端口。Tailscale 无法解决 B 本身到不了 C 的问题。

### 让 A 和 B 加入同一个 Tailscale 网络

在两台电脑上[安装 Tailscale](https://tailscale.com/docs/install/windows)，登录各自获准的账号。确认设备出现在同一个私有网络中，记下 `A_TS` 和 `B_TS`。由管理员确认访问规则允许 A 连接 B 的跳板端口。

B 可以锁屏，但要保持开机、联网且不休眠。如果希望 B 重启后无人登录也能连接，在 B 的 Tailscale 首选项中启用 `Run unattended`，由管理员确认。这个设置无法唤醒睡眠中的电脑。

### 在 A 上为跳板生成专用密钥

先检查 `$HOME\.ssh` 中是否已有 `id_ed25519_relay` 或同名的 `.pub` 文件。若存在，请另选新文件名，同时更新第 3 步的 `IdentityFile`。在 A 的 PowerShell 中运行以下命令，按提示设置密钥口令。

```powershell
New-Item -ItemType Directory -Force -Path "$HOME\.ssh" | Out-Null
ssh-keygen -t ed25519 -f "$HOME\.ssh\id_ed25519_relay"
```

| 材料 | 放在哪里 |
| --- | --- |
| `id_ed25519_relay.pub` | 把这份公钥交给 B 的管理员，用于识别 A。 |
| `id_ed25519_relay` | 私钥只留在 A。 |
| C 的登录凭据 | 仍在 A 上按 C 的原有方式使用，无需交给 B。 |

官方参考　[Tailscale 安装](https://tailscale.com/docs/install/windows) · [ProxyJump](https://man.openbsd.org/ssh_config.5#ProxyJump) · [VS Code Remote-SSH](https://code.visualstudio.com/docs/remote/ssh)

<a name="gateway"></a>

## 2. 设置校内跳板 B

> **以下完整配置只适用于新建的专用 SSH 服务。** 它会限制整个服务的登录账号，禁止终端和 SFTP 会话。如果 B 已经提供 SSH 服务，请先备份，由管理员评估怎样合并规则，切勿直接覆盖或重启现有服务。

### 安装 Windows OpenSSH Server

在 B 的管理员 PowerShell 中安装。若系统提示需要重启，请先完成重启。

```powershell
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
```

在 B 上准备好 `C:\ProgramData\ssh` 目录。将 A 的公钥完整一行保存到 `C:\ProgramData\ssh\relay_keys`，用纯文本保存，不加 `.txt` 后缀。只允许 `SYSTEM` 和内置 `Administrators` 组访问此文件。

### 限制谁能连接、能转到哪里

在 B 上编辑 `C:\ProgramData\ssh\sshd_config`。文件没有扩展名。替换 `B_TS`、`B_USER`、`A_TS` 和 `C_LAN`，请原样保留 `__PROGRAMDATA__`。

```
Port 22440
ListenAddress B_TS
HostKey __PROGRAMDATA__/ssh/ssh_host_ed25519_key
AllowUsers B_USER@A_TS
AuthorizedKeysFile __PROGRAMDATA__/ssh/relay_keys
PubkeyAuthentication yes
AuthenticationMethods publickey
PasswordAuthentication no
AllowAgentForwarding no
AllowTcpForwarding local
PermitOpen C_LAN:22
GatewayPorts no
PermitTTY no
MaxSessions 0
```

- `ListenAddress` 与 `AllowUsers` 限定监听地址、来源设备地址和账号。跳板只接受公钥认证。
- `AllowTcpForwarding local` 与 `PermitOpen` 把转发限制到指定目标。每个地址和端口都要与第 3 步的 `HostName`、`Port` 一致。若另有获准的服务器，可在同一行用空格分隔，如 `PermitOpen C_LAN:22 D_LAN:22`。
- `MaxSessions 0` 保留 TCP 转发，禁止在 B 上打开命令行或 SFTP 会话。直接运行 `ssh demo-gate` 无法打开终端是预期行为。

### 核对 B 的身份和权限

在 B 的管理员 PowerShell 中生成缺少的主机密钥，并记下 B 的 Ed25519 主机公钥指纹。首次连接时需要在 A 上比对它。

```powershell
ssh-keygen -A
ssh-keygen -lf "$env:ProgramData\ssh\ssh_host_ed25519_key.pub"
```

在新主机私钥文件的“属性 → 安全 → 高级”中检查所有者和访问权限。所有者应为 `SYSTEM` 或内置 `Administrators` 组，访问权限仅授予这两者。个人管理员账号与内置管理员组有区别。无需复制主机私钥。

### 收紧入站规则，检查配置后启动

在 B 的 Windows 防火墙中为 `sshd.exe` 建立入站允许规则。协议选 TCP，本地地址只填 `B_TS`，本地端口填 `22440`，远程地址只填 `A_TS`。检查自动创建的端口 `22` 规则，仅在管理员确认没有其他用途后禁用多余规则。路由器上无需设置公网端口映射。

确认 B 的 Tailscale 地址已就绪，再在管理员 PowerShell 中执行。

```powershell
sshd.exe -t
if ($LASTEXITCODE -eq 0) {
    sc.exe config sshd start= delayed-auto
    Start-Service sshd
    Get-NetTCPConnection -State Listen -LocalPort 22440
}
```

预期仅有 `B_TS` 在该端口监听。若语法检查报错，先修正配置。以后修改配置，也要先检查再安排重启服务并复测。

官方参考　[无人值守模式](https://tailscale.com/docs/how-to/run-unattended) · [安装 OpenSSH](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_install_firstuse) · [Windows 密钥管理](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_keymanagement) · [主机密钥权限](https://github.com/PowerShell/Win32-OpenSSH/wiki/Security-protection-of-various-files-in-win32-openssh)

官方参考　[Windows 服务端配置](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_server_configuration) · [转发与会话限制](https://man.openbsd.org/sshd_config.5#PermitOpen) · [防火墙规则](https://learn.microsoft.com/en-us/powershell/module/netsecurity/new-netfirewallrule) · [SSH 配置检查](https://man.openbsd.org/sshd.8#t)

<a name="client"></a>

## 3. 设置校外电脑 A

安装 [VS Code](https://code.visualstudio.com/) 和 [Remote - SSH 扩展](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-ssh)。B 只负责转发时，无需在 B 上运行 VS Code。

在 A 打开 `%USERPROFILE%\.ssh\config`，保留原来的校内直连配置，新增下面两段。若 VS Code 的 `remote.SSH.configFile` 指向另一份文件，需在那份文件中也添加相同的条目。如果已有 `Host *`，请把专用条目放在它前面。替换 `B_TS`、`B_USER`、`C_LAN`、`C_USER` 和相应端口。

```
Host demo-gate
    HostName B_TS
    User B_USER
    Port 22440
    IdentityFile ~/.ssh/id_ed25519_relay
    IdentitiesOnly yes
    HostKeyAlgorithms ssh-ed25519
    ForwardAgent no
    StrictHostKeyChecking ask

Host demo-away
    HostName C_LAN
    User C_USER
    Port 22
    ProxyJump demo-gate
    ForwardAgent no
    StrictHostKeyChecking ask
```

这里最关键的一行是 `ProxyJump demo-gate`。你选择 `demo-away` 时，本机的 SSH 客户端会先用专用密钥通过 B 的验证，请 B 连接 C，再在这条通道中与 C 完成独立的 SSH 认证。

**如果 C 使用指定密钥**，请在 `Host demo-away` 中沿用 C 原有的 `IdentityFile` 等认证选项。只写在旧别名下的设置不会自动套用到新别名。不要把跳板专用密钥误当成 C 的登录密钥。

如果需要连接多台获准的服务器，复制第二段，调整别名和目标参数，保留 `ProxyJump demo-gate`。同时请 B 的管理员把对应目标加入 `PermitOpen`。

<a name="verify"></a>

## 4. 验证连接，在 VS Code 中打开项目

### 先用终端逐段验证

先在 A 的 PowerShell 运行第一行，确认 `TcpTestSucceeded` 为 `True` 后再运行第二行。

```powershell
Test-NetConnection B_TS -Port 22440
ssh demo-away
```

1. 第一次连接 B 时，与在 B 上记录的同类主机公钥指纹核对。第一次连接 C 时，通过独立可信渠道向服务器管理员核对 C 的同类指纹。只接受已确认匹配的指纹。
2. 按提示输入专用密钥口令，或完成 C 要求的身份验证。登录后运行 `hostname` 和 `whoami`，确认机器和用户都属于 C。输入 `exit` 退出。
3. 验证两台主机后，将两处 `StrictHostKeyChecking ask` 改成 `StrictHostKeyChecking yes`。若将来主机密钥变化，请先找管理员核实。
4. 如果 B 将无人值守，在管理员同意且方便维护时做一次重启复测，确认 Tailscale 和 `sshd` 在无人登录时也能正常启动。延迟启动无法保证每次都能赶上网络就绪。

### 日常只选目标服务器

在 A 的 VS Code 中按 <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd>，运行 `Remote-SSH: Connect to Host...`，选择 **`demo-away`**。如遇系统类型提示，选择 Linux。按提示登录后，在远程窗口打开 C 上的项目目录。

左下角应显示目标别名。新建集成终端，确认 `hostname` 与刚才在 C 上看到的一致。现在可以打开文件、运行代码和调试。Remote - SSH 可能建立多条连接并多次提示认证，无需手动打开 B 的远程桌面。

<a name="troubleshooting"></a>

## 连接失败时怎么查

| 现象 | 建议按这个顺序排查 |
| --- | --- |
| B 到 C 的端口测试失败 | 先查 B 的校园网、C 的服务和访问授权。 |
| A 到 B 超时 | 检查 B 是否休眠、两端 Tailscale 是否在线，再检查 B 的监听地址、防火墙与网络访问规则。 |
| B 的 `sshd` 启动时报错 1067 | 先查 `sshd.exe -t` 和 OpenSSH 事件日志。检查地址是否就绪、主机私钥的所有者与权限，以及 `ssh` 和 `logs` 目录是否允许普通用户写入。不要递归放开权限。 |
| B 提示 `Permission denied (publickey)` | 核对 B 的登录名、来源地址、`relay_keys` 文件内容和权限，以及 A 的 `IdentityFile` 是否指向配对私钥。 |
| 连接 C 时跳板拒绝转发 | 核对 B 的 `PermitOpen` 与 A 中目标的 `HostName`、`Port` 是否逐字匹配，包括使用地址还是主机名。 |
| VS Code 没有新别名 | 确认 `remote.SSH.configFile` 指向所编辑的配置，默认文件名为 `config`，不要误存为 `config.txt`。 |
| 终端能登录 C，VS Code 连接失败 | 查看 VS Code 的 Remote - SSH 输出，请 C 的管理员核查所需的转发权限及 VS Code Server 运行条件。不要先放宽 B 的限制。 |
| 主机密钥变化 | 停止登录，向管理员核实。不要直接删除旧记录或关闭指纹校验。 |

官方参考　[VS Code Remote-SSH](https://code.visualstudio.com/docs/remote/ssh) · [ProxyJump](https://man.openbsd.org/ssh_config.5#ProxyJump) · [主机指纹校验](https://man.openbsd.org/ssh_config.5#StrictHostKeyChecking) · [Remote - SSH 故障排查](https://code.visualstudio.com/docs/remote/troubleshooting)

**分享前请检查**　只转发原始模板。不要公开填过地址和用户名的配置、私钥、设备列表、登录截图或原始日志。

[返回首页](../README.md)　·　[查看四页 PDF](guide.pdf)
