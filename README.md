# 在校外用 VS Code 连接实验室服务器

以前在家写代码，要先远程控制实验室电脑，再从那台电脑登录服务器。把校内 Windows 电脑配置成 **SSH 跳板**，用 **Tailscale** 连上它，就能在本机 VS Code 里选择目标服务器、打开项目。编辑器在本机，代码仍在实验室服务器上运行。

**[跟着图文教程配置](docs/guide.md)**　·　[查看四页 PDF](docs/guide.pdf)　·　[连接失败时怎么查](docs/guide.md#troubleshooting)

## 为什么以前要远程两次？

假设你在家改一个训练脚本。服务器只允许从校园网访问，家里的电脑连不上它，实验室里的电脑却能连上。于是你得分两步走。

1. **先连桌面**。从家里远程控制实验室的 Windows 电脑，拿到一个能访问校园网的操作环境。
2. **再连服务器**。在那台电脑上打开 VS Code，用 Remote - SSH 登录 Linux 服务器，打开项目、运行训练。

这样一来，改一行代码也得等远程桌面传回画面。既然本机就能运行 VS Code，能不能让校内电脑只负责接通服务器？

## 怎样省掉远程桌面这一步？

```mermaid
flowchart LR
    A["A · 校外 Windows<br/>本机 VS Code"] -->|"SSH 经 Tailscale"| B["B · 校内 Windows<br/>只转发获准的连接"]
    B -->|"校园网内转发"| C["C · Linux 服务器<br/>存放项目、运行代码"]
```

**Tailscale** 让校外电脑 A 能连到校内电脑 B。**OpenSSH 的 [`ProxyJump`](https://man.openbsd.org/ssh_config.5#ProxyJump)** 让 A 自动请求 B 接通服务器 C 的 SSH 端口。之后，A 通过这条通道直接与 C 完成 SSH 认证。B 不需要保存 C 的密码或私钥，C 也无需安装 Tailscale。

连接仍然经过两段网络。你省去的是手动控制 B 的步骤，服务器依然可以要求输入密码或完成其他验证。

## 配好以后，平时怎么用？

在 **A** 上打开 VS Code，按 <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd>，运行 `Remote-SSH: Connect to Host...`，选择 **`demo-away`**，按提示登录 C。在远程窗口打开项目目录，就能继续工作。

也可以直接在本机终端运行 `ssh demo-away`。这里的 `demo-away` 是目标服务器的示例别名，`demo-gate` 是 SSH 自动使用的跳板。

## 你需要这套方案吗？

| 你的情况 | 建议 |
| --- | --- |
| 学校提供官方 VPN，接入后能直接 SSH 到服务器 | 优先用官方方式，在本机直接连接即可。 |
| 只有校内电脑能访问服务器，学校允许把它用作跳板 | [从准备工作开始](docs/guide.md#prepare)，再依次[设置跳板](docs/guide.md#gateway)、[配置本机](docs/guide.md#client)。 |
| 校内电脑经常关机、休眠，或学校不允许自行转发 | 请管理员提供获准的 VPN 或统一跳板。 |

> **使用边界**
>
> 仅用于获准访问的设备和服务器。校内电脑需要开机、联网且不休眠，可以锁屏。教程只放行指定来源和目标端口，无需开放公网入口，也不会让本机自动访问整个校园网。分享时请用本仓库的模板，切勿上传真实配置和密钥。
