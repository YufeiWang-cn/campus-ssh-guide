[返回首页](../README.md)　·　[四页图解 PDF](guide.pdf)　·　[方案二 Tailscale](tailscale.md)　·　[连接排查](#troubleshooting)

# 方案一｜用 UU 远程免费版连接实验室服务器

**目标是在自己的电脑上打开 VS Code，直接编辑服务器里的项目。** 学校电脑只转发 SSH 连接，日常无需看它的桌面。学校电脑和服务器可以是两台不同的机器。

[准备资料](#prepare) → [开映射](#uu) → [手动填配置](#manual) 或 [用脚本](#script) → [首次登录](#verify) → [日常使用](#daily)

> **不用买会员。** 免费版提供基础端口映射。即使看到“开通会员”或“高速中转”，也可以先用普通通道。本文无需购买云服务器、安装 Tailscale、在校内电脑上安装 SSH 服务端或在路由器上开公网端口。免费权益可能调整，请以客户端为准。[UU 官方操作说明](https://uuyc.163.com/help/20260423/40220_1297526.html) · [免费和付费权益对照](https://www.ithome.com/1/043/477.htm)

<a id="prepare"></a>

## 1. 第一次准备，先分清三台机器

如果学校提供能直接登录实验室服务器的 VPN 或统一跳板，优先使用。否则，**先向管理员确认允许通过学校电脑和第三方工具转发到这台服务器**。登录服务器的权限和转发权限需要分别确认。

| 设备 | 在哪里 | 要做的事 |
| --- | --- | --- |
| **A　本机** | 你现在使用的 Windows 电脑 | 打开 [UU 远程](https://uuyc.163.com/)，安装 [VS Code](https://code.visualstudio.com/) 和微软的 [Remote - SSH 扩展](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-ssh)。 |
| **B　学校电脑** | 校内的一台 Windows 电脑 | 连上校园网，让 UU 在线，保持开机、不休眠。确认 A 能在 UU“我的设备”里看到这台获准使用的设备。 |
| **C　目标服务器** | 实验室的 Linux 服务器 | 已有 SSH 服务、可用的登录账号和你能访问的项目目录。无需安装 UU。 |

两台电脑都使用 Windows 版 UU 远程 4.21.0 或更高版本。以下用到的 SSH 是登录服务器的工具，它使用 TCP，适合这里的端口映射。

### 向管理员问清四件事

| 要问什么 | 本文示例 | 在哪里用 |
| --- | --- | --- |
| 服务器在校园网里的地址 | `C_LAN` | UU 的“目标地址”。请换成真实地址，不能照抄这几个字母。 |
| 服务器 SSH 端口 | `22` | UU 的“目标端口”。若管理员给了其他数字，就用那个数字。 |
| 服务器登录名 | `demo_user` | 本机 SSH 配置里的 `User`。它可能和 Windows 用户名不同。 |
| 服务器主机密钥的类型和完整 SHA256 指纹 | 由管理员通过可信渠道提供 | 第一次登录时用来核对服务器身份。无人能确认就先不要登录。 |

**先在 B 确认能到 C。** 如果你在学校电脑上已经能正常登录这台服务器，就可以继续。否则，在 B 的开始菜单搜索“PowerShell”并打开，把下面的 `C_LAN` 和端口换成管理员给的值再运行。

```powershell
Test-NetConnection C_LAN -Port 22
```

看到 `TcpTestSucceeded : True` 表示该端口可达。若为 `False`，先请管理员检查校园网和访问权限。只有 B 能连接 C，A 的映射才有用。

**在 A 检查 SSH 客户端。** 打开 PowerShell，运行 `ssh -V`。看到 OpenSSH 版本号即可。若提示找不到命令，在 Windows 设置中搜索“可选功能”，添加 [OpenSSH 客户端](https://learn.microsoft.com/zh-cn/windows-server/administration/openssh/openssh_install_firstuse)，再重新打开 PowerShell。

<a id="uu"></a>

## 2. 在 A 上打开 UU 的端口映射

1. 打开 **UU 远程 → 我的设备 → 学校电脑 B**。选择 **更多 → 端口映射**，部分版本直接显示“端口映射”。无需点击“进入桌面”。
2. 点击 **添加** 或 **新建映射**。按下表填好四项，点击 **保存后立即启用**。
3. 同时确认窗口顶部显示 **已连接**，这条规则显示 **成功**。把映射窗口最小化，使用期间请保持打开。

| UU 输入框 | 填什么 | 怎么理解 |
| --- | --- | --- |
| 名称 | `Lab-SSH` | 自己看得懂的备注即可。 |
| 本地端口 | `22022` | 给 A 上的 VS Code 使用。若已占用，换一个空闲端口，后面的配置也要跟着改。 |
| 目标地址 | 把 `C_LAN` 换成 **服务器 C 的校内地址** | 这里填 B 能访问到的服务器地址。填 `127.0.0.1` 会指向 B 自己。 |
| 目标端口 | `22` 或管理员提供的 SSH 端口 | 服务器 C 的入口。 |

**记住两个位置。** 在 UU 里填的是“学校电脑要去哪里”，所以用 **C 的地址**。稍后 VS Code 连接的是“本机上的入口”，所以写 **`127.0.0.1`**。这个数字代表正在使用的这台电脑。

![UU 映射填表示意图，标出本地端口、目标地址和目标端口](preview/page-2.png)

<a id="listener"></a>

### 只让本机连接这个端口

用下一节的脚本时，它会先检查本地监听。手动配置时，请在 **A 的 PowerShell** 运行以下两行。如果改过本地端口，请替换 `22022`。

```powershell
Get-NetTCPConnection -State Listen -LocalPort 22022 |
    Select-Object LocalAddress, LocalPort, @{Name='App'; Expression={(Get-Process -Id $_.OwningProcess).ProcessName}}
```

本教程验证过的 Windows 客户端只应出现一行，地址为 `127.0.0.1`，端口为 `22022`，程序为 `GameViewer`。没有结果就回到 UU 检查规则。如果看到 `0.0.0.0`、`::`、其他地址、多个监听或不认识的程序，**先停用映射，确认原因后再继续**。请勿为了连通而关闭防火墙。

<a id="client"></a>

## 3. 在 A 给 VS Code 添加一个入口

以下两种方式选一种即可。`demo-uu` 是稍后在 VS Code 列表里看到的名字。`demo-uu-server` 让 SSH 单独记住这台服务器的指纹，请勿把它用于其他服务器。

<a id="manual"></a>

### 方法 A　复制模板，不运行脚本

1. 打开 VS Code。在左侧“扩展”搜索并安装 Microsoft 的 **Remote - SSH**。按 <kbd>F1</kbd>，输入并选择 `Remote-SSH: Open SSH Configuration File...`。
2. 选择自己用户目录下的 `.ssh\config`。首次使用可按提示创建。可以按 <kbd>Ctrl</kbd> + <kbd>,</kbd> 打开设置，搜索 `remote.SSH.configFile`。此项为空时用默认文件，已填写路径时打开它指向的文件。
3. 保留已有内容，将下面这段加在其他 `Host` 之前，替换 `demo_user`。如果原来已经有 `Host demo-uu`，先核对它，避免重复添加。按 <kbd>Ctrl</kbd> + <kbd>S</kbd> 保存。

```sshconfig
Host demo-uu
    HostName 127.0.0.1
    Port 22022
    User demo_user
    HostKeyAlias demo-uu-server
    StrictHostKeyChecking ask
    UpdateHostKeys no
    ForwardAgent no
```

上面的 `Port` 要和 UU 的**本地端口**一致。若原文件开头有不属于任何 `Host` 的全局设置或 `Include`，请保留它们的作用范围，让熟悉配置的人帮你合并。若 C 使用指定的密钥，在这段中补上你原来登录 C 的 `IdentityFile` 设置。私钥只保留在 A，切勿写入密码或把私钥内容粘进配置。

保存后直接去[第 4 步](#verify)。

<a id="script"></a>

### 方法 B　让 PowerShell 检查端口并添加配置

如果已经手动添加，跳过本节。只在本机 A 运行，使用普通用户权限。脚本适用于 Windows PowerShell 5.1 和 PowerShell 7，写入默认的 `%USERPROFILE%\.ssh\config`。VS Code 指定了其他配置文件时，请用[方法 A](#manual)。

1. [查看脚本内容](../scripts/Setup-UU.ps1)，确认后点击代码区右上角的 **Download raw file** 下载。文件名应为 `Setup-UU.ps1`。
2. 打开保存文件的文件夹，点击文件资源管理器顶部的地址栏，输入 `powershell`，按回车。这样打开的窗口已经位于脚本所在文件夹。
3. 可先运行下方第一条命令预览模板。预览不检查端口，也不读写 SSH 配置。准备好后，使用默认端口 `22022` 时运行第二条命令。如果本地端口改成了 `22023`，请把第二条换成 `.\Setup-UU.ps1 -Port 22023`。

```powershell
.\Setup-UU.ps1 -Preview -UserName demo_user
```

```powershell
.\Setup-UU.ps1
```

4. 输入 **C 的登录名**。确认屏幕上的内容和写入位置后，输入 `Y` 并按回车。直接回车会取消。
5. 看到“已添加 demo-uu”就可以继续。若系统禁止运行脚本，请使用[方法 A](#manual)，无需改变系统执行策略。

**脚本会做什么？** 检查端口是否只在本机监听，核对 UU 程序与发行商签名，检查 SSH 配置冲突。写入前会用 `ssh -G` 解析待写入的配置。原文件已存在时在同目录保留 `config.uu-日期时间.bak` 备份。已有同名入口、特殊配置或检查失败时会停止。脚本不操作 UU、不修改防火墙、不登录服务器，也不收集密码、私钥或指纹。

**如何撤销？** 在 VS Code 断开连接后停用 UU 规则，在配置文件中仅删除本次添加的 `Host demo-uu` 这一段。可对照备份，保留后来做的其他修改。备份包含你原来的配置，请勿上传。

<a id="verify"></a>

## 4. 第一次登录，确认连到了正确的服务器

1. 在 A 的 VS Code 按 <kbd>F1</kbd>，运行 `Remote-SSH: Connect to Host...`，选择 **`demo-uu`**。如果问远程系统类型，本教程选 **Linux**。
2. **先核对身份，再输入密码。** 第一次连接可能显示 `SHA256` 开头的指纹。将密钥类型和完整指纹与管理员提供的 **C 的指纹**逐字比较，完全一致才确认。看不到完整指纹时先取消，用下方命令检查。指纹变化、缺失可信依据或不一致时都请停止，联系管理员。
3. 按服务器原来的方式登录。密码只输入本机可信登录提示框。命令行输入密码时没有星号也很正常。若使用密钥，请按提示输入本机密钥口令。
4. VS Code 左下角显示 `SSH: demo-uu` 后，选择 **文件 → 打开文件夹**，打开服务器上的项目目录。在 **终端 → 新建终端** 里分别运行 `hostname` 和 `whoami`，确认机器和用户都符合预期。

**也可先用本机 PowerShell 登录。** 默认 SSH 配置可直接运行下面的命令。核对指纹后登录，输入 `exit` 退出。VS Code 如使用单独的配置文件，请通过 `ssh -F "配置文件完整路径" demo-uu` 指定同一文件。

```powershell
ssh demo-uu
```

首次成功验证并保存了正确的指纹后，可以将这一段的 `StrictHostKeyChecking ask` 改成 `StrictHostKeyChecking yes`。需要换服务器时，为新目标另取别名、指纹别名和本地端口，重新核对。

<a id="daily"></a>

## 5. 以后怎么用？

- **开始工作**　打开 UU 的学校电脑卡片 → 端口映射。已保存并启用的规则会自动检测。等到“已连接”和“成功”，将窗口最小化，打开 VS Code 选择 `demo-uu`。本地映射一直运行时，可以直接重新连接。
- **结束工作**　先保存文件，在 VS Code 左下角选择“关闭远程连接”，再关掉 UU 映射窗口。窗口关闭或连接中断会停止转发，已保存的规则仍在。需要长时间运行的实验请按实验室要求提交到任务系统。
- **不需要做的事**　不用进入 B 的桌面，不用在 B 上打开 VS Code，不用再次运行脚本，也不用启动 Tailscale。B 仍需保持在线且能访问 C。

<a id="troubleshooting"></a>

## 连不上怎么办？

| 你看到的情况 | 先做什么 |
| --- | --- |
| 找不到“端口映射” | 检查两台 Windows 电脑的 UU 版本和设备授权。在 B 的设备详情卡片中找“更多”。 |
| 已连接，但规则没有成功 | 检查 B 到 C 是否可达。确认目标写的是 C 的地址和 SSH 端口。端口占用则同时调整本地端口和 SSH 配置里的 `Port`。 |
| 提示 `Connection refused` 或刚才能用，关窗后断了 | 重新打开映射面板，确认规则已启用，重新检查 A 的监听，再连接。 |
| 脚本提示无法验证 UU 程序或发行商签名 | 停用映射，核实程序来源和签名。必要时从官方更新 UU，确认无误再继续。 |
| 已有同名入口或系统禁止脚本 | 核对此前的配置，避免重复添加。若系统禁止脚本，可用[手动步骤](#manual)。遵守设备管理要求。 |
| VS Code 找不到 `demo-uu` | 确认安装了微软的 Remote - SSH，检查 `remote.SSH.configFile` 指向哪个文件。默认文件名为 `config`，不带 `.txt`。自定义文件名可能不同。 |
| `Permission denied` | 检查 `User` 是否为 C 的登录名，以及 C 是否要求专用密钥或额外认证。联系管理员确认，不要反复猜密码。 |
| 出现主机密钥变化警告 | 停止登录。检查是否映射到了别的服务器，向管理员核实新指纹。不要直接删除旧记录或关闭校验。 |
| 终端能连，VS Code 不能 | 打开“查看 → 输出 → Remote - SSH”，查看[微软排障指南](https://code.visualstudio.com/docs/remote/troubleshooting)，请管理员检查服务器要求。 |
| UU 不适用或想用学校统一管理的网络 | 若学校允许 Tailscale 和个人跳板，可用[方案二](tailscale.md)。它独立工作，延迟取决于两端能否直连。 |

<a id="gateway"></a>

## 原来的 Tailscale 教程在哪里？

[准备网络与密钥](tailscale.md#prepare) → [设置校内跳板](tailscale.md#gateway) → [设置校外电脑](tailscale.md#client) → [验证连接](tailscale.md#verify) → [排查故障](tailscale.md#troubleshooting)。已经配置好的 `demo-away` 可以继续使用。

**参考资料**　[网易 UU 端口映射使用说明](https://uuyc.163.com/help/20260423/40220_1297526.html) · [VS Code Remote - SSH](https://code.visualstudio.com/docs/remote/ssh) · [OpenSSH 主机别名](https://man.openbsd.org/ssh_config.5#HostKeyAlias) · [主机指纹校验](https://man.openbsd.org/ssh_config.5#StrictHostKeyChecking)

分享时只转发原始模板。用户名、内网地址、设备名、配置备份、密钥、指纹和日志请留在自己的设备上。

[返回首页](../README.md)　·　[四页图解](guide.pdf)　·　[查看方案二](tailscale.md)
