# KEF Control for macOS

**简体中文** · [English](README.en.md)

从 Mac 菜单栏直接调节 KEF 音箱的音量、静音和切换输入音源。应用使用 SwiftUI 和 AppKit 编写，通过局域网连接音箱，无需登录或安装第三方运行库。

<p align="center">
  <img src="docs/panel.png" width="344" alt="KEF Control 中文控制面板，已连接书房的 LSX II，音量 32，当前选择 USB-C">
</p>

## 下载安装

**[下载 v1.1 通用版 ZIP](https://github.com/Sioxas/KEF-Control-for-macOS/releases/download/v1.1/KEF-Control-v1.1-macOS-universal.zip)** · [发布说明与 SHA-256 校验文件](https://github.com/Sioxas/KEF-Control-for-macOS/releases/tag/v1.1)

适用于 macOS 14 或更高版本。下载包同时包含 Apple 芯片和 Intel 版本，已在 Apple 芯片 Mac 上实机验证。解压后将 `KEF Control.app` 拖入「应用程序」文件夹并打开。

应用采用本地临时签名，未经 Apple 公证，macOS 可能阻止首次打开。你也可以按下方步骤从源码构建。

## 语言设置

应用默认跟随 macOS 的语言偏好。点菜单栏的双音箱图标，再点右上角齿轮，在底部选择「跟随系统」「English」或「简体中文」。切换立即生效，退出后会保留选择。没有连接音箱时，也可以直接在连接页切换语言。

音箱名称保留设备上的原始设置。系统权限弹窗的语言由 macOS 决定。

## 从源码构建

需要 macOS 14 或更高版本，以及带有 Swift 编译器的 Xcode 或 Command Line Tools。已在 Apple 芯片 Mac、macOS 26.1 和 Swift 6.2.1 上验证构建。若尚未安装开发工具，先运行 `xcode-select --install`。

```sh
git clone https://github.com/Sioxas/KEF-Control-for-macOS.git
cd KEF-Control-for-macOS
./build.sh
open "build/KEF Control.app"
```

默认构建当前 Mac 架构的应用。如需同时支持 Apple 芯片和 Intel，请改用 `UNIVERSAL=1 ./build.sh`。构建结果保存在 `build/KEF Control.app`。

## 连接与操作

1. 让 Mac 和音箱接入同一局域网。首次启动时，如果 macOS 询问是否允许访问本地网络，请选择「允许」。
2. 应用会自动连接发现的第一台音箱，并记住上次连接成功的地址。若有多台音箱，点右上角齿轮选择设备，也可以手动输入 IPv4 地址或以 `.local` 结尾的主机名。
3. 点菜单栏的双音箱图标打开面板。拖动滑杆调节音量，点喇叭图标切换静音，点音源按钮选择输入。当前音源以铜色高亮显示。

| 操作 | 面板打开时的快捷键 |
| --- | --- |
| 音量增加一格 | ↑ 或 → |
| 音量降低一格 | ↓ 或 ← |
| 静音或取消静音 | M |
| 收起面板 | Esc |
| 退出应用 | ⌘ Q |

**音源切换控制的是音箱的输入端。** 例如，Mac 通过 USB-C 连接音箱、电视通过 HDMI ARC 连接音箱时，可在面板中切换这两路输入。Mac 的默认声音输出设备保持不变。选择蓝牙或 Wi-Fi 后，仍需在播放设备上建立连接或投送音频。

## 兼容性

| 音箱 | 面板提供的音源 | 验证情况 |
| --- | --- | --- |
| LSX II | USB-C、Wi-Fi、蓝牙、HDMI ARC、光纤、AUX | 实机验证了自动发现、状态读取和同值音量写入。六路音源切换通过模拟测试 |
| LSX II LT | USB-C、Wi-Fi、蓝牙、HDMI ARC、光纤 | 未经实机验证 |
| LS50 Wireless II、LS60 Wireless、LS LUXE | Wi-Fi、蓝牙、HDMI ARC、光纤、同轴、AUX | 未经实机验证 |
| XIO | Wi-Fi、蓝牙、HDMI ARC、光纤 | 未经实机验证 |

第一代 LSX、第一代 LS50 Wireless 和只接受加密控制请求的固件不在支持范围内。

## 常见问题

**已经用 USB-C 接上音箱，为什么还要联网？**

USB-C 用于传输音频。应用通过 Bonjour 的 `_kef-info._tcp` 服务发现音箱，使用 HTTP 在局域网内读取状态和发送控制指令。请在可信网络中使用，控制请求没有加密。

**没有发现音箱怎么办？**

检查「系统设置 → 隐私与安全性 → 本地网络」中的 KEF Control 权限，确认网络允许设备互访，再点刷新。若路由器限制 Bonjour 广播，可在齿轮菜单中直接输入音箱 IP 地址。

**用遥控器调节音量后，面板多久会更新？**

控制面板打开时约每两秒同步一次。收起面板后暂停轮询，再次打开时重新读取。应用会合并快速拖动时尚未发送的音量指令，并在操作后回读音箱状态。

## 开发与测试

运行测试需要 Python 3。测试脚本会启动仅监听 `127.0.0.1` 的模拟音箱，并使用独立的临时偏好设置。测试不会向真实音箱发送命令。

```sh
./test.sh
```

测试在英文和简体中文环境下分别运行，检查翻译资源、权限提示、即时切换和语言偏好保存。音箱测试覆盖设备识别、连续音量调节、音量上下限、静音、六路音源切换、写入被拒后的状态恢复，以及外部更改同步。

| 文件 | 用途 |
| --- | --- |
| [App.swift](Sources/App.swift) | 菜单栏入口、弹窗和快捷键 |
| [Panel.swift](Sources/Panel.swift) | 控制面板与音箱选择界面 |
| [Control.swift](Sources/Control.swift) | Bonjour 发现、连接、指令队列和状态同步 |
| [KEF.swift](Sources/KEF.swift) | 机型与音源映射、HTTP 请求与响应解析 |
| [Language.swift](Sources/Language.swift) | 界面语言选择与本地化资源加载 |
| [英文资源](Resources/en.lproj) · [中文资源](Resources/zh-Hans.lproj) | 界面文本与本地网络权限说明 |
| [Artwork.swift](Resources/Artwork.swift) | 构建时绘制应用图标和音箱插图 |
| [Tests](Tests) | 本地模拟服务与集成测试 |

本项目为独立开发的非官方工具，与 KEF 无隶属关系。通信接口参考 [pykefcontrol 文档](https://github.com/N0ciple/pykefcontrol/blob/main/docs/documentation.md)。
