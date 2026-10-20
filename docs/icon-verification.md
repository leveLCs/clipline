# Clipline 0.4.3 圖示驗證

2026-10-20。將使用者選定的霧面掛圖卡片套用為 App 圖示，選單列使用相同卡片、翹角與夾子的單色輪廓。剪貼簿監看開啟時填滿，關閉時顯示空心。

## 驗證結果

| 檢查 | 結果 |
|---|---|
| Release 建置 | arm64、x86_64 均成功；原生圖示編譯成功 |
| App 圖示 | 透過 NSWorkspace 讀取建置好的 App，原生視窗實際檢視 256、128、64、32、16 pt，圖案與霧面樣式正常 |
| 選單列圖案 | 使用正式 `StatusIcon.swift`，原生 NSImageView 實際檢視深／淺色背景、空心／實心、18／36 pt |
| 圖案自我檢查 | template 標記、18 pt 尺寸、非空繪製與透明區域斷言通過 |
| 固定簽章 | `Tests/SigningTests.py` 8 項通過、0 skip；更新前後 `verify-update` 通過 |
| 正式安裝 | 已備份 0.4.2，透過 NSRunningApplication 正常退出，安裝 0.4.3 並啟動 |
| 安裝後核對 | 執行檔、Info.plist、OCR worker、AppIcon.icns、Assets.car 與建置產物逐位元相同；正式路徑只有一個執行中程序 |

正式安裝位置：`/Applications/Clipline.app`。Bundle ID、憑證與 designated requirement 保持不變；未修改隱私權限或登入項目。

執行檔 SHA256：`e4f612903ae9de530bdf9d84c38cc44d8cbb9ad5ddffed94804b46bacbae4fe8`。

本機輸出位於忽略版控的 `build/icon-verification/`：`release-build.log`、`signing-tests.log`、`render-checks.txt`、`install-result.json`、`IconQA.swift`、兩張選單圖案 PNG，以及可回復的 `Clipline-0.4.2.app`。

## 範圍與限制

本次未重跑未修改的 OCR／標記功能，也未在 Intel 實機驗收。選單圖案已在原生預覽中驗收；桌面操作工具讀不到正式 App 的選單列入口，因此未聲稱完成系統選單列的點擊驗收。建置現在需要 Xcode 26 或更新版本編譯 `.icon` 資源。
