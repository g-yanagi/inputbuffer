# QuickMemo

macOS メニューバー常駐のテキスト入力バッファ。**Ctrl を素早く2回押す**とフローティングウィンドウが開き、テキストを入力して**閉じると自動でクリップボードにコピー**されます。

## なぜ必要か

- **日本語入力の補助** — ターミナルや一部の CLI ツールは日本語 IME との相性が悪く、変換中の表示が崩れたり未確定文字列が正しく扱えないことがあります。QuickMemo で事前にテキストを組み立ててからペーストすれば、こうした問題を回避できます。
- **AI プロンプトの推敲** — Claude Code などの CLI 系 AI エージェントにプロンプトを送る前に、QuickMemo 上で内容を確認・編集できます。書き捨てのワンライナーではなく、練り上げたプロンプトを送れます。
- **過去の入力の再利用** — すべての入力履歴が自動保存されます。次回入力時に fzf ライクなあいまい検索でゴーストテキストとして候補が表示され、Tab で即座に確定できます。

## 主な機能

| 操作 | 動作 |
|---|---|
| **Ctrl×2** | バッファを開く / 閉じる（クリップボードにコピー、次回復元） |
| **Escape** | バッファを閉じる（クリップボードにコピー、次回は空） |
| **Tab** | ゴーストテキスト（補完候補）を確定 |
| **Up / Ctrl-P** | 前の候補に切り替え |
| **Down / Ctrl-N** | 次の候補に切り替え |
| **Cmd+V/C/X/A/Z** | ペースト / コピー / カット / 全選択 / アンドゥ |

- IME の状態に応じてカーソル色が変化（英数: シアン、日本語: オレンジ）
- 入力履歴は `~/quickmemo/` にタイムスタンプ付きテキストファイルとして平文保存されます（設定で変更可）。ディレクトリは `0700`、ファイルは `0600` で作成されますが、**パスワードや機密情報を入力しないでください**。保持件数を超えた古い履歴は自動削除されます。

## インストール

### DMG からインストール（推奨）

[Releases](https://github.com/g-yanagi/quickmemo/releases) から最新の `QuickMemo.dmg` をダウンロードし、`QuickMemo.app` を `/Applications` にドラッグ&ドロップしてください。

配布 DMG は **ad-hoc 署名**のみで、Apple Developer 証明書での署名・公証（notarization）はされていません。そのため初回起動時に Gatekeeper の警告が出ます:

1. Finder で `/Applications/QuickMemo.app` を**右クリック → 開く**
2. 「開発元を確認できません」ダイアログで **開く** を選択

もし「"QuickMemo" は壊れているため開けません」と表示される場合は、quarantine 属性を剥がしてください:

```bash
xattr -cr /Applications/QuickMemo.app
```

### ソースからビルド

```bash
swift build
.build/debug/QuickMemo
```

#### .app バンドルの作成

```bash
./scripts/build-app.sh
open .build/QuickMemo.app
```

Release ビルドした実行ファイルを `.app` バンドルとして `.build/QuickMemo.app` に配置します。`/Applications` にコピーすれば Spotlight やランチャーから起動できます。

#### DMG の作成

```bash
./scripts/build-dmg.sh
```

`.build/QuickMemo.dmg`（ad-hoc 署名済み）を生成します。

**動作要件**: macOS 13 (Ventura) 以降、Swift 5.9+

**フォント**: [UDEV Gothic NF](https://github.com/yuru7/udev-gothic) をインストールすると最適な表示になります（未インストール時はシステム等幅フォントにフォールバック）。

## 設定

`~/.config/quickmemo/config.json` にファイルを置くことで動作をカスタマイズできます。ファイルが存在しない場合はデフォルト値が使われます。

```json
{
  "historyDirectory": "~/quickmemo",
  "fontName": "UDEV Gothic NF",
  "fontSize": 20,
  "backgroundOpacity": 0.7,
  "doubleCtrlInterval": 0.3,
  "maxHistoryCount": 1000
}
```

| キー | 説明 | デフォルト |
|---|---|---|
| `historyDirectory` | 履歴ファイルの保存先（`~` 展開可） | `~/quickmemo` |
| `fontName` | テキストバッファのフォント名 | `UDEV Gothic NF` |
| `fontSize` | フォントサイズ（pt） | `20` |
| `backgroundOpacity` | 背景の不透明度（`0.0`〜`1.0`） | `0.7` |
| `doubleCtrlInterval` | Ctrl ダブルタップの検出間隔（秒、最小 `0.05`） | `0.3` |
| `maxHistoryCount` | 履歴ファイルの保持件数上限（`0` で無制限） | `1000` |

フォント名が無効な場合はシステム等幅フォントにフォールバックします。JSON が不正な場合はすべてデフォルト値で起動します。

## 権限設定

初回起動時に **入力監視** の許可が必要です。

**システム設定 → プライバシーとセキュリティ → 入力監視** から QuickMemo（またはターミナルアプリ）を許可してください。この権限がないとグローバルホットキー（Ctrl×2）が動作しません。

## アーキテクチャ

AppKit ベースのメニューバーアプリ（`LSUIElement=true`）。SwiftUI `@main App` ではなく `NSApplication` を直接制御しています。

```
main.swift → AppDelegate → KeyMonitor (CGEventTap)
                          → WindowManager → FloatingPanel (NSPanel)
                                          → ContentView (SwiftUI)
                                              → BufferTextView (NSTextView)
                          → HistoryStore → FuzzyMatcher
```

## ライセンス

MIT
