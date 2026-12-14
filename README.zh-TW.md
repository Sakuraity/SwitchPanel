# Switch Panel

[English](README.md) · [简体中文](README.zh-CN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

Switch Panel 是一款原生 macOS App，把番茄鐘和七項常用的系統功能放在選單列的同一個面板裡。你可以讓桌面圖像只在專注時隱藏，時間一到，就能收成一顆像素風的小番茄。

![Switch Panel 的專注計時器與系統開關、番茄收成和休息畫面](docs/images/zh-Hant.png)

## 讓桌面清爽 25 分鐘

在「設定 → 番茄鐘」勾選**專注時保持喚醒**和**專注時隱藏桌面圖像**。下次按一下 ▶，桌面圖像就會暫時隱藏，螢幕也會保持亮著。暫停或結束專注時，番茄鐘會讓 Mac 恢復原本的睡眠設定，並重新顯示先前隱藏的圖像。隱藏或顯示桌面圖像都會重新啟動 Finder。

七項系統功能也能單獨使用：深色模式、隱藏桌面圖像、保持喚醒、低耗電模式、螢幕清潔、清空垃圾桶和鎖定螢幕。手動開啟的「保持喚醒」不會隨著計時結束而關閉，重新開啟 App 後也會保留原本的設定。

## 開始第一次專注

1. 按一下選單列中兩張卡片重疊的圖像。Switch Panel 不會顯示在 Dock 中。按一下**開始專注**，選單列就會顯示倒數計時。每次專注預設為 **25 分鐘**，你可以隨時暫停，重新開啟 App 後也能繼續計時。
2. 每完成一次專注，就能收成一顆番茄，偶爾還會碰上金番茄。接著可以**休息 5 分鐘**，或直接開始下一次專注。當天每完成四次專注，就能**休息 15 分鐘**。
3. 面板會顯示今天累計的專注時間。打開**設定**，就能查看收穫紀錄、調整下次專注和休息的時間，或關閉選單列的倒數顯示。計時狀態和紀錄都儲存在這台 Mac 上。

在「設定」中拖移開關即可調整順序。取消勾選只會隱藏該項目，不會變更系統設定。「登入時開啟」固定在面板底部。

**語言**預設跟隨系統。你可以在 Switch Panel「設定」視窗底部的「語言」選單中選擇 English、简体中文、繁體中文、日本語 或 한국어。App 會自動記住你的選擇，切換後立即生效。macOS 系統對話框的語言仍由系統決定。

## 權限與安全性

- **清空垃圾桶**會請 Finder 永久刪除垃圾桶裡的所有項目，請先確認內容。即使開關自動復位，**也無法復原已刪除的項目**。需在「自動化」中允許 App 控制 Finder。
- **螢幕清潔**會讓所有顯示器呈現全黑畫面。按一下任意位置或按 Esc 即可結束。這項功能**不會鎖定螢幕**。離開座位時請改用**鎖定螢幕**，這項功能需要「輔助使用」權限才能送出 ⌃⌘Q 快速鍵。
- **深色模式**可能會關閉系統自動切換外觀的功能。App 會優先使用非公開的 SkyLight API，若改用 AppleScript，可能需要在「自動化」中允許 App 控制「系統事件」。若要讓 Chrome 一起切換，請將外觀設為跟隨系統。
- **低耗電模式**僅在 `pmset -g` 的輸出包含 `lowpowermode` 時可用。App 會透過 `pmset -a` 同時變更電池和電源轉接器的設定，可能需要管理者授權。App 會保留授權直到結束執行。

## 建置與測試

需要 macOS 13 或以上版本、Xcode 15 或以上版本（Swift 5.9），以及 [XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```sh
brew install xcodegen
git clone https://github.com/sakuraity/switchpanel.git
cd switchpanel
make generate
open SwitchPanel.xcodeproj
```

在 Xcode 中按 ⌘R 即可執行。也可以在終端機用 `make build` 建置 Debug 版本，或用 `make test` 執行單元測試。這兩個指令都會先重新產生專案。

在本機建置的版本（`dev.kangyuan.switchpanel`）未啟用 App Sandbox。上架 Mac App Store 前，請先評估使用非公開 API 的影響。建議固定使用同一個開發簽署身分，以保留 macOS 已授予的權限（TCC）。測試「登入時開啟」（`SMAppService`）時，請從 `/Applications` 或 `~/Applications` 啟動 App，不要從 DerivedData 啟動。

## 授權條款

[MIT](LICENSE) © 2026 Kangyuan Chan (Sakuraity)
