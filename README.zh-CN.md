# Switch Panel

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

Switch Panel 把番茄钟和七项常用系统操作放进了原生 macOS 菜单栏面板。你可以让桌面图标只在专注时隐藏，时间一到，就能收获一颗像素番茄。

![Switch Panel 的专注面板与系统开关、番茄收获和休息画面](docs/images/zh-Hans.png)

## 给桌面放 25 分钟的假

在「设置 → 番茄钟」勾选**专注时保持唤醒**和**专注时隐藏桌面图标**。下次点按 ▶，桌面图标会暂时消失，屏幕也不会自动休眠。暂停或结束时，番茄钟会解除防休眠，并恢复它隐藏的图标。隐藏和恢复图标都会重启访达。

七项系统操作也可以单独使用：深色模式、隐藏桌面图标、保持唤醒、低电量模式、屏幕清洁、清空废纸篓和锁定屏幕。手动打开的「保持唤醒」不受计时结束影响，重启应用后仍然生效。

## 开始第一轮专注

1. 点按菜单栏里的叠卡图标。应用不在程序坞显示。点按**开始专注**，默认一轮 **25 分钟**，菜单栏会显示倒计时。可以随时暂停，重启应用后也能继续。
2. 完成一轮收获一颗番茄，偶尔还能收获金番茄。接下来可以**休息 5 分钟**，也可以再来一轮。当天每完成四轮，休息时间就延长到 **15 分钟**。
3. 在面板查看今天的专注总时长。打开**设置**，可查看收获记录、调整下一轮的专注和休息时长，或关闭菜单栏倒计时。计时状态和记录都保存在本机。

在设置中拖动开关即可排序，取消勾选只会隐藏该项，不改变系统状态。「登录时打开」固定在面板底部。

**语言**默认跟随系统。在 Switch Panel「设置」窗口底部的「语言」菜单中，可以选择 English、简体中文、繁體中文、日本語 或 한국어。应用会自动记住你的选择，切换后立即生效。macOS 系统对话框的语言仍由系统决定。

## 权限与安全

- **清空废纸篓**会让访达永久删除废纸篓中的内容，请先确认。开关自动复位**不代表撤销删除**。需要在「自动化」中允许控制访达。
- **屏幕清洁**会用黑色遮罩覆盖所有显示器，点按任意位置或按 Esc 退出。它**不会锁屏**。离开座位请用**锁定屏幕**，需「辅助功能」权限才能发送 ⌃⌘Q。
- **深色模式**可能关闭系统的自动外观。优先使用非公开的 SkyLight API，回退到 AppleScript 时可能需要在「自动化」中允许控制「系统事件」。如需 Chrome 同步切换，请将其外观设为跟随系统。
- **低电量模式**仅在 `pmset -g` 包含 `lowpowermode` 时可用。通过 `pmset -a` 修改所有供电方式的设置，可能需要管理员授权，授权缓存至应用退出。

## 构建与测试

需要 macOS 13 及以上、Xcode 15 及以上（Swift 5.9）和 [XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```sh
brew install xcodegen
git clone https://github.com/sakuraity/switchpanel.git
cd switchpanel
make generate
open SwitchPanel.xcodeproj
```

在 Xcode 中按 ⌘R 运行。命令行下用 `make build` 构建 Debug 版，`make test` 运行单元测试。两者都会先重新生成工程。

本地构建（`dev.kangyuan.switchpanel`）未启用 App Sandbox。上架 Mac App Store 前需评估私有 API 的使用。建议使用固定的开发签名身份，以免已有的系统权限（TCC）失效。测试「登录时打开」（`SMAppService`）时，请从 `/Applications` 或 `~/Applications` 运行，不要从 DerivedData 启动。

## 许可证

[MIT](LICENSE) © 2026 Kangyuan Chan (Sakuraity)
