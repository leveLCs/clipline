# Tendedero 同步候選驗證

## v2.3.0 候選（2026-12-23，Clipline 0.6.0）

從 `codex/upstream-v1.8.1`（`2d53a96`）合併官方 tag v2.3.0（`e22a63f`），取代未完成的 v2.0.0 合併。2026-12-23 已安裝到 `/Applications/Clipline.app`，安裝檔與測試產物逐檔相同。

### 相容性決定

- **取下不碰外部檔案。** 上游 `30dcee2` 讓取下、全部取下把自選截圖資料夾中自動掛上的檔案移到垃圾桶。監看程式分不出那是截圖還是使用者自己的圖片，因此 Clipline 只對自己的資料夾這樣做（`Line.trashesWhenTakenDown`）。要刪除外部檔案，仍可用「移至垃圾桶」或拖到 Dock 的垃圾桶。
- **搜尋索引**：辨識完成後重新確認圖片還掛著、檔案沒有改過，否則丟棄結果或重讀；文字辨識改用 `TextRecognition`，避免中英混排漏掉中文。索引存在本機 `SearchIndex.json`，權限 0600，圖片取下後移除對應文字。
- **分享**：交出獨立副本並移除標記識別碼，不用硬連結；無法建立副本時不分享，也不退回原檔。
- **借用按鍵**：方向鍵、Return、Esc、⌘1–9、⌘C 與既有的 Space、Delete、⌘Z 共用 `canBorrowLineKeys`。搜尋與全部取下快捷鍵在擷取或標記中不動作，三個可調快捷鍵都不能佔用 ⌘⇧2。
- **密碼**：維持預設關閉。拖曳時若無法判斷目的地，不交出密碼。
- **圖片監看**：解碼期間關閉「圖片」後不再落盤。
- 上游啟動時詢問截圖、複製內容與登入開啟的視窗均未帶入，功能仍可從選單開啟。
- HEIC 轉檔失敗時交出掛圖列上的檔案，與 0.4.3 複製行為相同；該檔案已是渲染後的平面圖片，未另行修改。
- 桌面備援監看依上游 `e8dd265` 移除；開啟「掛起複製的文字」時，框選 OCR 的文字也會掛成便條，視為複製的文字。
- 掛圖列已滿時，最舊的圖片預設只取下、檔案留在原資料夾；0.4.3 會丟垃圾桶。可在「保留掛圖數量」選單改回。

### 同批加入

- 標記編輯器新增「儲存」按鈕與 ⌘S，存回原圖後不關閉視窗；沒有變更時不重寫檔案。
- 中英文 OCR：純英文行改取自動判斷語言的結果，含中文的行維持原結果。

### 驗證

- `scripts/test.sh` 各組分開執行全部通過：11 項擷取／OCR（含真實 Vision、ddddocr）、53 項標記、編輯器 assertions、上游回歸、16 項資料夾設定、12 項觸發區域、111 項選取。`check-strings` 275 字串；`SigningTests.py` 8 項。
- 把取下規則還原成上游寫法時，新的回歸測試會失敗。
- arm64／x86_64 正式建置與對 0.4.3 的 `verify-update` 通過。
- 獨立審查確認取下只會影響 Clipline 自己的資料夾；其餘發現已修正或列於上方。
- 隔離副本（另一個 bundle ID 與家目錄）啟動、自動掛上自選資料夾的一般圖片、正常結束。
- 使用者在正式 App 實際操作後，確認框選 OCR、取下與編輯器「儲存」都正常。
- **尚未驗收**：鍵盤選取、搜尋、分享、密碼暫存的原生操作，以及 Intel 實機。

2026-11-09 最新狀態：固定簽署的 8 項測試、完整功能回歸、12 語系、arm64／x86_64 正式建置與 verify-update 全數通過。原生操作仍因 CUA 無法取得 Clipline 而未驗收；候選 App 已保留，未整合、推送或安裝，正式版維持 0.4.3。以下保留 11 月 2 日的歷史紀錄，最新證據見文末。

2026-11-02：Clipline 0.5.0 僅保存於隔離候選分支，**尚未整合至維護分支、推送或安裝**。目前正式安裝版仍為 0.4.3。

## 上游與合併範圍

- GitHub 官方 releases 全頁查詢排除 draft／prerelease，最新正式版為 [v1.8.1](https://github.com/alejandrobujan/tendedero/releases/tag/v1.8.1)，發布時間 2026-11-01T02:17:17Z。
- 已核對 tag 對應 `6df2cfe6455b39c0356c606992361b08ae6b8941`；維護分支 `fa713c013d9b5a1efefafc5e203ca4a82e45d37e` 尚未包含該 commit。差異以已包含的 v1.6.0 為起點，並閱讀中間正式版說明。
- 納入完整圖片寫入檢查、固定圖片、暫放視窗、Hang on Clipline 系統服務、指向圖片時的 Space／Delete、掛圖列 CmdZ 放回、垃圾桶復原、剪貼簿追隨搬移、掛圖空位與 Space 切換修正。
- 保留 Clipline 品牌、圖示、資料位置、自製標記、固定簽章流程與既有 OCR；未引入上游系統 Markup 或品牌素材。服務字串補齊 12 語系。
- CaptureController／CaptureSelection／CaptureMode／DdddOCR、AnnotationArchive／AnnotationDocument／AnnotationRenderer、StatusIcon 及簽章程式均未變更。

## 相容性修正

- HEIC box 長度先用 UInt64 解析並限制於剩餘 bytes，避免惡意或損毀長度造成整數溢位。原始行為的崩潰及修正後通過均已記錄。
- 放回圖片時不得淘汰暫放中的圖片；手動固定的新圖必須在容量判斷前標為固定，避免固定區已滿時把新圖自己移除。兩項均有修正前失敗、修正後通過的回歸案例。
- 暫放視窗建立成功才將圖片標為暫放；從暫放圖片開啟標記前掛回，避免回存後仍顯示舊圖。
- 擷取中、標記中、App 有鍵盤焦點視窗、選單或拖曳期間，不借用掛圖列的 Space／Delete／CmdZ；焦點切換立即釋放，callback 再檢查當前條件。
- 原生框選掛圖仍採原選取位置與即時展開；只有系統已播放快門聲的截圖省略重複音效。

## 已完成檢查

使用安裝中的獨立 ddddocr 環境與 macOS 26.5 SDK，未使用假引擎輸出。

| 檢查 | 實際結果 |
| --- | --- |
| 合併前 scripts/test.sh | 11 capture、53 annotation、editor assertions 通過 |
| 最終 scripts/test.sh | 11 capture、53 annotation、editor assertions 與新增 4 組檢查通過 |
| 真實引擎 | Vision 正體中文／英文、ddddocr、Vision QR 通過 |
| 新增回歸 | HEIC 邊界、完整／未完整圖片、固定／暫放／放回、真實資料夾監看與停止後不送達通過 |
| swift scripts/check-strings.swift | 215 字串、12 語系通過 |
| 獨立程式審查 | upstream_v181_review 最終複審無額外程式阻擋；git diff --check 通過 |
| 固定簽章 preflight | 預設配置的憑證可找到 |
| Tests/SigningTests.py | 8 項實際執行，4 通過、4 失敗、0 skipped；正向簽署回傳 errSecInternalComponent |
| 已安裝 App | 固定簽章驗證通過，二進位與本次開始前的 0.4.3 雜湊相同 |

監看測試曾因 macOS 回傳 `/private/var`、測試預期 `/var` 而誤判；最終比較兩端既存檔案的 canonical path，仍驗證只有一次事件，以及停止後不再送達。這不是 production watcher 的額外修改。

忽略版控的證據保存在本候選 worktree 的 `build/upstream-sync/`：`baseline-tests.log`、`candidate-tests.log`、`strings.log`、`signing-tests.log`、HEIC／Held／manual-pin 修正前失敗紀錄及 `validation-result.json`。自動流程狀態保存於主專案同名目錄的 `state.json`。

## 阻擋與續驗

1. 固定憑證實際簽署失敗：preflight 成功不代表私鑰可完成簽署。尚未確認 errSecInternalComponent 的根本原因；沒有重建憑證、變更鑰匙圈存取設定或退回 ad-hoc。簽章測試未通過，因此 release build、arm64／x86_64 最終 bundle 與 verify-update 尚未執行。
2. CUA 使用 `/Applications/Clipline.app` 取得 App 持續回傳 `timeoutReached`；bundle ID 又因多份備份而不唯一。未能完成原生掛圖、借鍵、暫放／掛回、長按／右鍵標記與擷取互動驗收。單元測試不能取代這些驗收。

解除阻擋後，先核對此候選、最新維護分支／遠端與安裝版，再重跑固定簽章測試與最終建置，確認雙架構、資源、Info.plist、DR 與 verify-update。必須原生驗證：Control／Option 模式與取消；指向掛圖時 Space／Delete／CmdZ，離開掛圖或進入擷取／標記時回到原鍵盤行為；暫放縮放、掛回、標記後縮圖更新；固定圖片與服務；Space 切換及既有掛圖互動。保存模型未變更，仍依 annotation-verification.md 的既有契約回歸。

所有必要驗證通過前，不快轉維護分支、不推送、不更新正式 App。正式版 0.4.3 的二進位 SHA256 為 `e4f612903ae9de530bdf9d84c38cc44d8cbb9ad5ddffed94804b46bacbae4fe8`。

## 2026-11-09 續驗

- GitHub 官方 releases 重新查詢共 11 個正式版，最新仍為 v1.8.1；tag commit 未變。新增的同內容 DMG 資產不作為新來源版本。維護分支、origin 分支及本機候選程式均未變更，11 月 2 日的獨立程式審查仍適用。
- 固定配置 preflight 及 8 項 SigningTests 全通過，0 skipped；先前 errSecInternalComponent 本次未再出現。沒有更改憑證、鑰匙圈設定或 DR。
- 完整 scripts/test.sh 通過 11 項 capture、53 項 annotation、editor assertions 及新增 4 組上游回歸；包含真實 Vision／ddddocr／QR。check-strings 通過 215 字串、12 語系。
- scripts/build-app.sh 完成 Clipline 0.5.0 的 arm64／x86_64 正式建置；Info.plist、12 語系服務字串、圖示與 OCR helper 資源已檢查。signing.py verify-update 同時驗證候選與 /Applications/Clipline.app 的固定憑證、資源及各架構 DR 通過。
- CUA getApp 的完整安裝路徑仍回傳 timeoutReached，listApps 也沒有 Clipline；必要原生互動未驗收，因此沒有啟動候選、退出正式版、快轉維護分支、推送或安裝。沒有把簽章相容宣稱為螢幕錄製授權延續的實測。
- 本次產物與證據位於候選 worktree 的 build/Clipline.app 及 build/upstream-sync/2026-11-09/。validation-result.json 記錄完整 bundle 檔案雜湊、測試來源 commit 與 log 雜湊。續驗時先核對來源、產物、固定憑證及安裝版，原生驗收通過前不得安裝。
