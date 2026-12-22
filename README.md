<p align="center">
  <a href="docs/guide.pdf">
    <picture>
      <source media="(max-width: 600px)" srcset="docs/preview/cover-mobile.png">
      <img src="docs/preview/cover.png" width="100%" alt="在校外用 VS Code 连接实验室服务器 · 点击阅读四页 PDF">
    </picture>
  </a>
</p>

<p align="center">
  <strong><a href="docs/guide.pdf">在线阅读 PDF</a></strong>　·　<a href="https://github.com/YufeiWang-cn/campus-ssh-guide/raw/refs/heads/main/docs/guide.pdf">下载 PDF</a>　·　<a href="docs/guide.md">复制命令</a>　·　<a href="docs/guide.md#troubleshooting">连接排查</a>
</p>

## 为什么以前要远程两次？

实验室服务器只允许从校园网访问。在家改一行代码，也得先**远程控制校内电脑**，再从那台电脑**用 SSH 登录服务器**，连滚动文件都要等远程桌面传回画面。

现在，**Tailscale** 把本机和校内电脑连起来，**SSH 跳板**负责接通服务器。在本机 VS Code 里选一次目标就能打开项目，代码仍在服务器上运行。校内电脑可以锁屏，只要保持开机、联网且不休眠。

## 逐页阅读

四页讲义已全部展开，向下滚动即可连续阅读。需要复制命令时，请打开[网页版教程](docs/guide.md)。

<details open>
<summary><strong>第 1 页　连接原理与准备条件</strong></summary>

![校外电脑、校内跳板和目标服务器之间的连接图，以及使用条件和参数说明](docs/preview/page-1.png)

</details>

<details open>
<summary><strong>第 2 页　安装 Tailscale，准备 SSH 密钥</strong></summary>

![两台 Windows 电脑的联网检查、密钥生成和 OpenSSH 安装步骤](docs/preview/page-2.png)

</details>

<details open>
<summary><strong>第 3 页　设置校内跳板，限制转发范围</strong></summary>

![校内电脑的 OpenSSH 服务配置、主机密钥权限和防火墙设置](docs/preview/page-3.png)

</details>

<details open>
<summary><strong>第 4 页　在 VS Code 登录并验证连接</strong></summary>

![本机 SSH 配置、首次连接验证和常见问题排查](docs/preview/page-4.png)

</details>

## 配好以后，平时怎么用？

在本机 VS Code 按 <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd>，运行 `Remote-SSH: Connect to Host...`，选择 **`demo-away`**，按提示登录服务器。也可以直接在本机终端运行 `ssh demo-away`。

这里的 `demo-away` 是目标服务器的示例别名。OpenSSH 的 [`ProxyJump`](https://man.openbsd.org/ssh_config.5#ProxyJump) 会自动经过跳板 `demo-gate`。本机通过这条通道直接与服务器完成 SSH 认证。跳板无需保存服务器密码或私钥，服务器也无需安装 Tailscale。

## 你需要这套方案吗？

| 你的情况 | 建议 |
| --- | --- |
| 学校提供官方 VPN，接入后能直接 SSH 到服务器 | 优先用官方方式，在本机直接连接即可。 |
| 只有校内电脑能访问服务器，学校允许把它用作跳板 | [从准备工作开始](docs/guide.md#prepare)，再依次[设置跳板](docs/guide.md#gateway)、[配置本机](docs/guide.md#client)。 |
| 校内电脑经常关机、休眠，或学校不允许自行转发 | 请管理员提供获准的 VPN 或统一跳板。 |

> **使用边界**
>
> 仅用于获准访问的设备和服务器。教程只放行指定来源和目标端口，无需开放公网入口，也不会让本机自动访问整个校园网。分享时请用本仓库的模板，切勿上传真实配置和密钥。
