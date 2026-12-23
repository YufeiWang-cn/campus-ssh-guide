<p align="center">
  <a href="docs/guide.pdf">
    <picture>
      <source media="(max-width: 600px)" srcset="docs/preview/cover-mobile.png">
      <img src="docs/preview/cover.png" width="100%" alt="在校外用 VS Code 连接实验室服务器，首选 UU 远程免费端口映射，备选 Tailscale 跳板。点击阅读四页 PDF">
    </picture>
  </a>
</p>

<p align="center">
  <strong><a href="docs/guide.pdf">在线阅读 PDF</a></strong>　·　<a href="https://github.com/YufeiWang-cn/campus-ssh-guide/raw/refs/heads/main/docs/guide.pdf">下载 PDF</a>　·　<a href="docs/guide.md">新手图文步骤</a>　·　<a href="docs/guide.md#script">自动配置脚本</a>　·　<a href="docs/guide.md#troubleshooting">连不上怎么办</a>
</p>

## 为什么以前要远程两次？

实验室服务器只允许从校园网登录。以前在家改一行代码，得先**远程控制学校电脑**，再在那台电脑上**登录实验室服务器**。打字、滚动和切换窗口都要等画面传回来。

现在，学校电脑只负责转发连接。你在自己的电脑上打开 VS Code、编辑文件，代码和数据仍在服务器上。**日常不用进入远程桌面。**

| 选哪条路 | 适合谁 | 在 VS Code 里选 |
| --- | --- | --- |
| **[方案一　UU 远程免费版](docs/guide.md#uu)** | 第一次配置，学校允许用 UU。只开端口映射，无需购买会员，也不用装 Tailscale。 | `demo-uu` |
| [方案二　Tailscale + SSH 跳板](docs/tailscale.md) | 已有 Tailscale 网络，或管理员希望限定跳板的来源和目标。无需 UU。 | `demo-away` |

**为什么这样排序？** 在同一组校外网络测试中，UU 的 SSH 首次响应中位数为 **42 毫秒**，Tailscale 经中继为 **1,004 毫秒**，所以这里优先介绍 UU。两条路径各测 5 次，计时到收到 SSH 开头的 4 个字节为止，不含登录时间。换个网络，尤其在 [Tailscale 可以直连](https://tailscale.com/docs/reference/connection-types)时，结果可能不同。

> **先确认学校允许。** 能用学校提供的 VPN 或统一跳板直达服务器时，优先使用学校方案。以下教程适用于两台获准使用的 Windows 电脑和一台 Linux 服务器。学校电脑需要开机、联网、不休眠，并能访问服务器。
>
> [UU 远程的基础端口映射包含在免费版](https://www.ithome.com/1/043/477.htm)，付费高速中转可选。实际权益以当前客户端为准，两种方案都不保证一定直连。

## 四页图解

### 01　先认清三台设备，准备好登录资料

![电脑 A 用来写代码，校内电脑 B 转发连接，服务器 C 运行程序。先确认授权和登录资料。](docs/preview/page-1.png)

### 02　只打开 UU 端口映射，照表填四项

![从学校电脑设备卡片进入端口映射，区分本地端口、目标地址和目标端口，核对连接和规则状态。](docs/preview/page-2.png)

### 03　把服务器加入 VS Code，第一次登录

![手动添加 demo-uu 或使用配置脚本，核对服务器指纹并打开项目。](docs/preview/page-3.png)

### 04　下次怎么连，什么时候用方案二

![每日连接顺序、常见故障和备用的 Tailscale 跳板方案。](docs/preview/page-4.png)

## 已经配过了，下次只做两步

1. 打开 UU 远程 → 学校电脑 → **端口映射**。确认顶部“已连接”、规则“成功”，把映射窗口最小化。[关闭窗口会停止转发。](https://uuyc.163.com/help/20260423/40220_1297526.html)
2. 在本机 VS Code 按 <kbd>F1</kbd>，运行 `Remote-SSH: Connect to Host...`，选择 **`demo-uu`**，按提示登录。

首次配置可用[手动模板](docs/guide.md#manual)或[可选的 PowerShell 脚本](docs/guide.md#script)。脚本只帮你设置本机 SSH 入口，UU 映射和首次指纹核对由你完成。

[方案一完整步骤](docs/guide.md)　·　[方案二完整步骤](docs/tailscale.md)　·　[故障排查](docs/guide.md#troubleshooting)

请只分享原始模板。提交问题时隐去真实地址、账号、设备名和指纹，切勿上传密钥、登录截图或配置备份。
