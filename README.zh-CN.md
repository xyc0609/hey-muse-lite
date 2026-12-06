<div align="center">

<h1>Hey Muse Lite</h1>
<p><strong>说一句“Hey Muse”，在 Mac 上开始 Muse 语音通话。</strong></p>
<p>本机离线唤醒 · Apple Silicon 原生应用 · 无需额外硬件</p>

<p><img src="docs/images/platform-badges.svg" alt="macOS 15+、Apple Silicon、原创代码 MIT、本机离线唤醒" width="530" /></p>

<a href="https://github.com/xyc0609/hey-muse-lite/releases/download/v1.0.1-dev/Hey-Muse-Lite-v1.0.1-dev-arm64.dmg"><img src="docs/images/download-macos.svg" alt="下载 macOS ARM64 安装包" width="360" height="64" /></a>

<p><strong>v1.0.1-dev 预发布版</strong> · Apple Silicon · macOS 15+</p>

[English](README.md) · [版本与校验值](https://github.com/xyc0609/hey-muse-lite/releases/tag/v1.0.1-dev) · [安装说明](#安装和首次使用) · [问题反馈](https://github.com/xyc0609/hey-muse-lite/issues)

<p>🎙️ 免手动点击唤醒 &nbsp; · &nbsp; 📴 离线关键词识别 &nbsp; · &nbsp; 🔋 可配置智能节能</p>

<img src="docs/images/app.png" alt="软件真实界面：语音唤醒、灵敏度、节能设置及权限状态" width="680" />
<p><sub>软件实际截图；仅唤醒识别离线，Muse 通话使用 Muse 自身服务。</sub></p>

</div>

本机识别 **Hey Muse** 后打开官方 Muse 并请求语音通话。内置关键词识别引擎，无需 Apple 快捷指令、人声快捷指令、云端语音 Key、声音训练或额外硬件。

> **下载前请注意：**这是 Ad-hoc 签名、未经 Apple 公证的预发布版。最终构建已实测“开启只监听、不启动 Muse”；前一开发构建已确认自动冷启动接通。当前安装包完整语音回归、跨设备及实际耗电测试仍待补充。详见[验证范围](docs/VALIDATION.md)和下方首次启动说明。

## 功能

- 原生 SwiftUI、系统深浅色和中英文自动切换。
- 后台离线唤醒、灵敏度调节、重复触发保护、菜单栏及可选开机启动。
- 开启开关只开始监听；**识别到 Hey Muse 后**才按应用标识定位并启动 Muse，无需提前手动打开。
- 自动检测 Muse 页面加载及输入可用状态；信号不完整时保留保守等待。退出 Muse 后按电量设置恢复监听。
- 将输入音频转换为 16 kHz 单声道；呼叫前停止采集、释放识别资源并检查麦克风释放。
- 检测 Muse 原生通话和小窗；状态不确定时暂停监听。
- 智能节能默认电量 ≤20% 停听、≥40% 恢复，两个阈值之间保留此前状态；支持自定义阈值及接电恢复。不会替用户结束通话。

## 系统要求

Apple Silicon（M 系列）Mac、macOS **15 及以上**；已安装并登录官方 Muse。当前不支持 Intel，尚未实测全部 M 系列及系统版本。

安装包内置识别引擎、INT8 模型和运行依赖。普通用户无需开发环境、终端操作、Python 或额外安装引擎。只有唤醒识别离线，Muse 通话仍使用 Muse 自身服务。

## 安装和首次使用

1. 在 [Releases](https://github.com/xyc0609/hey-muse-lite/releases) 下载 ARM64 DMG 和 SHA256SUMS.txt。
2. 打开 DMG，将 HeyMuse Lite 拖到“应用程序”，推出安装盘。
3. 从应用程序打开，在系统提示中允许麦克风和辅助功能。
4. 开启“语音唤醒”只会开始本机监听；说 Hey Muse 后才打开 Muse，并在就绪后请求通话。通过 Muse 自己的控件结束通话。

### 未经苹果公证的首次启动

使用免费的 **Ad-hoc 本地签名**，没有 Developer ID，**未经过 Apple 公证**。本地签名完整性通过不等于 Gatekeeper 信任。

如果被系统阻止，关闭提示后进入 **系统设置 → 隐私与安全 → 仍要打开**（系统提供该选项时），再确认打开。参照 [Apple 官方说明](https://support.apple.com/zh-cn/102445)。受管理的电脑可能限制此选项。若提示恶意软件或文件损坏，请停止并反馈原文。不要关闭 Gatekeeper/SIP，也不要删除 quarantine 属性。

### 权限与隐私

麦克风用于本机关键词识别；辅助功能用于启动及观察 Muse 通话。HeyMuse Lite 不请求摄像头权限。每台 Mac 都需独立走正常授权流程，不能同步或复制权限数据库。请保留一个固定安装位置；Ad-hoc 更新可能要求重新授权。旧辅助功能条目开启而应用仍被拒绝时，可在正常系统界面移除旧条目，重新添加当前安装。

本应用不保存、不上传监听音频，不使用遥测或语音 API Key。仅保存有限的本机运行事件代码，不含音频、聊天内容或识别全文。不安装额外后台守护进程。Muse 通话遵循 Muse 自身隐私与网络规则。

## 源码编译

需要 Apple Silicon Mac、Xcode Command Line Tools、Swift 5.9+ 及对应 SDK；首次获取固定版本依赖时需要联网。

```sh
xcode-select --install
bash Scripts/bootstrap-dependencies.sh
bash Scripts/build.sh
```

产物位于 dist/。脚本从上游官方发布资产获取依赖并核对 SHA-256，打包时内置；不会安装全局语音环境。详见 [构建说明](docs/BUILD.md)。

## 开源许可与致谢

本项目原创代码采用 [MIT](LICENSE)。sherpa-onnx、模型、Kaldi/OpenFST 等保留 Apache-2.0，ONNX Runtime 保留 MIT 及其第三方声明，KissFFT 为 BSD-3-Clause，utf8proc 保留 MIT/Unicode 声明，Eigen 保留 MPL-2.0 等适用条款；不能将所有依赖统称为 MIT。[完整声明与源码链接](THIRD_PARTY_NOTICES.md)

## 已知限制

灵敏度不是准确率百分比。尚未量化误唤醒、实际耗电和长时稳定性；休眠恢复、设备切换、开机启动、英文 Muse 控件和其他 Mac 仍需扩大测试。Muse 界面更新可能影响辅助功能控制。历史上出现过 Muse 收音失败与卡顿；前一开发构建的自动冷启动通话之后获本机确认，不能直接当作最终安装包的完整验收。就绪检测读取界面状态，不代表读取了 Muse 内部服务健康状态。

如遇音频问题，先关闭本应用监听，测试 Muse 手动通话。请在 [Issues](https://github.com/xyc0609/hey-muse-lite/issues) 提供硬件、系统/Muse 版本及复现步骤，不要上传凭据、录音或私人聊天。

**本项目并非 Muse 官方产品，与 Muse 或其提供方无隶属、背书或维护关系。**
