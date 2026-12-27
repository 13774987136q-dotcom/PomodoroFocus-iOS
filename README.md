# 番茄专注 (PomodoroFocus) · iPhone & iPad 原生 SwiftUI App

一款专为 **iPhone 与 iPad** 打造的原生 SwiftUI 番茄钟应用（支持 iOS / iPadOS 17.0+），零第三方依赖，内含 **GitHub Actions 自动编译无签名 `.ipa`** 配置，无需 Mac 也可通过自签工具安装到自己的苹果设备。

## 功能亮点
- **iPhone / iPad 双端原生适配**：iPhone 底部三标签（专注 / 任务 / 统计），iPad 横屏与分屏自动切换为左右双栏工作台，支持妙控键盘快捷键（`⌘P` 开始/暂停、`⌘R` 重置、`⌘S` 跳过、`⌘F` 全屏）。
- **锁屏本地推送提醒**：使用 `UNUserNotificationCenter` 按结束时间戳预约系统级通知，彻底锁屏或切到其他 App 也能准时收到提醒。
- **后台精准同步**：基于 `Date` 结束时间戳与 `scenePhase` 同步，锁屏再久也不会倒计时漂移。
- **纯离线音频引擎**：基于 `AVAudioEngine` 实时合成，内置 3 种提示音（柔和风铃 / 清脆木琴 / 极简铜钵）和 4 种白噪音（雨声 / 柔风 / 暖噪 / 滴答），支持后台混音播放。
- **桌面摆件全屏模式**：一键进入 OLED 纯黑全屏时钟，配合原生防息屏开关，适合放在桌面支架上使用。
- **任务清单与近 7 天专注统计**：数据持久化存储在本地 `UserDefaults`，自动统计今日番茄、专注分钟数与连续打卡天数。

---

## 零 Mac 编译并安装到 iPhone / iPad（GitHub Actions + 自签）

### 第 1 步：推送代码到你的 GitHub 仓库
将本目录（`PomodoroFocus-iOS`）作为一个 GitHub 仓库推送到 `main` 分支（私有或公开仓库均可）：

```bash
cd PomodoroFocus-iOS
git init
git add .
git commit -m "Initial commit: PomodoroFocus iOS/iPadOS App"
git branch -M main
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

### 第 2 步：下载自动编译好的 `.ipa`
1. 打开你的 GitHub 仓库页面，点击顶部 **Actions** 标签。
2. 等待 **Build Unsigned iOS IPA** 工作流运行完成（约 2～3 分钟，显示绿色对勾）。
3. 点进该次运行记录，在底部 **Artifacts** 区域下载 **`PomodoroFocus-unsigned-ipa`** 并解压，得到 `PomodoroFocus-unsigned.ipa`。
   - 如果你推送了版本号标签（例如 `git tag v1.0.0 && git push origin v1.0.0`），还会自动在 **Releases** 页面生成可直接下载的 `.ipa`。

### 第 3 步：自签安装到 iPhone / iPad（任选一种）
- **Windows / Mac 电脑（最简单）**：使用免费工具 **Sideloadly**，数据线连接 iPhone/iPad，把 `PomodoroFocus-unsigned.ipa` 拖进去，输入普通免费 Apple ID 点击 Start 即可安装。
- **手机端续签免电脑**：使用 **SideStore** 或 **AltStore** 导入 `.ipa` 安装，之后在 Wi-Fi 下可直接点一下续签。
- **巨魔商店设备**：如果设备支持 **TrollStore**，直接把 `.ipa` 分享给 TrollStore 永久安装，无需 7 天续签。

> 安装后首次打开如果提示「未受信任的开发者」，前往 iPhone/iPad 的 **设置 → 通用 → VPN 与设备管理**，点击你的 Apple ID 并选择「信任」即可。

---

## 如果你有 Mac（本地 Xcode 直接运行）
```bash
brew install xcodegen
xcodegen generate
open PomodoroFocus.xcodeproj
```
在 Xcode 中选择你的 Apple ID 作为 Signing Team，连上 iPhone/iPad 点击 Run（`⌘R`）即可真机安装。
