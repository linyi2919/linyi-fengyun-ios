# 林逸風雲 iOS App（SwiftUI）

同 Android 版功能一致：

- **首頁**：台徽 Logo、頻道名「林逸風雲」@linyi_portfolio、頻道介紹、
  「訂閱頻道」／「去頻道」掣、最新影片清單（縮圖＋標題，撳入開 YouTube）
- **文章**：App 內 WebView 開作品集網站 https://sites.google.com/view/linyi-portfolio/
- 紅金武俠風、繁體中文；網絡失敗／清單空白有提示同「再試一次」，唔會閃退
- 最新影片唔使 API key：抓頻道影片頁解析，後備 m.youtube.com、頻道ID頁、RSS

最低系統：iOS 16。Bundle ID：`com.linyi.fengyun`

---

## 方法一：GitHub 雲端 Mac 編譯（唔使自己有 Mac）

項目已包 `.github/workflows/build-ios.yml`，用 GitHub 免費 macos runner
行 `xcodebuild` 編譯未簽名版，產出 `.app` 同未簽名 IPA 做 artifact。

步驟：

1. 喺 GitHub 開一個新 repository（private 都得）。
2. 將呢個資料夾**入面嘅內容**（`LinyiFengyun.xcodeproj`、`LinyiFengyun/`、
   `.github/`、呢份 README）推上 repo 根目錄。
   注意：`.github/workflows/build-ios.yml` 要喺 repo 根目錄，
   唔好多包一層資料夾，否則 GitHub 搵唔到 workflow。
3. 推上之後去 repo 嘅 **Actions** 分頁，會見到「Build iOS (unsigned)」自動行；
   亦可以撳 **Run workflow** 手動行。
4. 行完撳入該次 run，喺 **Artifacts** 下載：
   - `LinyiFengyun-unsigned-ipa`（未簽名 IPA）
   - `LinyiFengyun-app`（未簽名 .app）

### 未簽名限制（重要）

- 未簽名 IPA **唔可以直接裝落 iPhone**，iOS 唔接受冇簽名嘅 App。
- 想裝落自己部 iPhone，要用自己 Apple ID 簽名，常見免費方法：
  用 Mac 嘅 Xcode 直接連 iPhone 運行（方法二，免費 Apple ID 就得，
  但簽名 7 日到期要再簽），或者用 AltStore／SideStore 等工具
  以自己 Apple ID 幫未簽名 IPA 簽名安裝（同樣 7 日到期）。
- 想派畀其他人裝／上 TestFlight／上 App Store，
  要加入 Apple Developer Program（每年 US$99），
  之後喺 Xcode 揀好 Team 再 Archive 上載。
- GitHub 免費帳號 private repo 每月有免費 Actions 分鐘，
  macOS runner 分鐘消耗係 Linux 嘅 10 倍，唔好無限咁行。

---

## 方法二：自己 Mac + Xcode

1. 解壓 zip，雙擊開 `LinyiFengyun.xcodeproj`（要 Xcode 15 或以上）。
2. 左邊揀項目 → TARGETS「LinyiFengyun」→ **Signing & Capabilities**：
   - 勾 **Automatically manage signing**
   - **Team** 揀你自己 Apple ID（冇開發者帳號都揀到 Personal Team）
   - 如 Bundle ID 撞名，改做例如 `com.linyi.fengyun2`
3. iPhone 用 USB 連 Mac，iPhone 上撳「信任此電腦」，
   Xcode 頂部裝置揀你部 iPhone。
4. 撳左上角 ▶ Run，App 會裝落 iPhone。
   第一次開可能要去 iPhone「設定 → 一般 → VPN 與裝置管理」信任開發者。
5. 免費 Apple ID 簽名 7 日到期，到期再連 Mac Run 一次就得。

### TestFlight／App Store

要 Apple Developer Program（每年 US$99）：
Xcode 揀好付費 Team → Product → Archive → Distribute App →
App Store Connect，上載後喺 App Store Connect 開 TestFlight 或送審。

---

## 項目結構

```
LinyiFengyun.xcodeproj/        Xcode 項目（連共享 scheme，CI 直接行）
LinyiFengyun/
  LinyiFengyunApp.swift        App 入口
  ContentView.swift            首頁＋文章分頁、紅金主題
  VideoService.swift           最新影片抓取（頻道頁解析＋RSS後備）
  Info.plist                   顯示名「林逸風雲」、YouTube scheme 查詢
  Assets.xcassets/
    AppIcon.appiconset/        台徽 App icon（20–1024 各尺寸）
    Logo.imageset/             首頁台徽 Logo
.github/workflows/build-ios.yml  GitHub 雲端 Mac 未簽名編譯
```

台徽原圖冇改樣，只等比例縮放；icon 深紅底、台徽置中。
