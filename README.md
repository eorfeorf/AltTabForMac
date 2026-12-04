# AltTabForMac

**Windows 11 の Alt+Tab の操作と見た目を、macOSへ。**

アプリ単位ではなく、**ウィンドウ単位**で切り替えるメニューバー常駐アプリです。同じアプリの複数ウィンドウも、それぞれ選択できます。Swift / AppKitによる独立実装で、外部パッケージへの依存はありません。

[ダウンロード / Releases](https://github.com/eorfeorf/AltTabForMac/releases/latest) · [インストール手順](docs/INSTALL-ja.md) · [English installation](docs/INSTALL.md)

![Windows 11 style switcher with deterministic demo windows](docs/preview.png)

*画像はデモ用ウィンドウによるUIプレビューです。実際の使用時は各Macのウィンドウを表示します。*

## インストール

**macOS 14 Sonoma以降 / Apple Silicon・Intel対応（Universal）**

1. Releasesの `.dmg` を開き、アプリを `Applications` にドラッグします。
2. アプリを起動し、設定画面から **アクセシビリティ** を許可します。
3. サムネイルを表示する場合は **画面収録** も許可します。未許可でもアイコンで切り替えできます。
4. 権限が反映されない場合は「アプリを再起動」を押します。

**v0.1.1はアドホック署名で、AppleのDeveloper ID署名・公証はありません。** 初回起動をブロックされた場合は、一度起動を試した後「システム設定 → プライバシーとセキュリティ → このまま開く」を選んでください。詳細は[インストール手順](docs/INSTALL-ja.md)を参照してください。

## 操作

| キー / 操作 | 動作 |
| --- | --- |
| **Command+Tab** | 最近使った順に次のウィンドウを選択（標準で有効） |
| **Option（Alt）+Tab** | 最近使った順に次のウィンドウを選択 |
| **押し始めたCommand / Optionを離す** | 選択したウィンドウへ切り替え |
| **Command / Option + Shift+Tab** | 逆順に選択 |
| **Control + Command / Option + Tab** | 修飾キーを離しても一覧を表示し続ける |
| **← → / ↑ ↓** | 一覧内を移動 |
| **Home / End** | 最初 / 最後を選択 |
| **Enter** | 確定 |
| **Esc** | 切り替えをキャンセル |
| **F4 / ×** | 一覧内で選択したウィンドウを閉じる（MacによってはFn+F4） |
| **サムネイルをクリック** | 指定ウィンドウへ切り替え |

素早くCommand+TabまたはOption+Tabを押して離した場合は、一覧を点滅させず直前のウィンドウへ切り替えます。最小化したウィンドウも復元できます。

**v0.1.1からCommand+Tabの置き換えが標準で有効です。** 設定の「Command+Tab をこのアプリに置き換える」をオフにすると、Command+TabはmacOS標準に戻ります。Option+Tabは引き続き使用できます。アプリの終了中・切り替えを無効化中・アクセシビリティ未許可の場合も、Command+TabはmacOS標準になります。v0.1.0でCommand+Tabを押すとmacOS標準が表示される場合は、最新版へ更新してください。

一覧はマウスポインタのあるディスプレイに表示します。ウィンドウが多い場合はスクロールできます。メニューバーの設定からライト / ダーク / 自動、現在のSpaceのみの表示、ログイン時の起動を選べます。日本語と英語のUIをシステム言語に合わせて表示します。

## Windowsとの相違点

Windows 11を基準とする再現アプリであり、Windowsのシステムコンポーネントを移植したものではありません。**全機能・全ピクセルの完全一致は保証しません。**

- macOSの権限ダイアログとアプリウィンドウの内容・アイコン・フォントはMacのものです。
- Microsoft Edgeの個別タブをAlt+Tabに追加するWindows固有の機能は含みません。
- Spaces / フルスクリーンをまたぐフォーカス移動はmacOSと対象アプリの挙動に依存します。非表示・最小化ウィンドウの所属Spaceは公開APIで厳密に判別できないため、「現在のSpaceのみ」でもこれらを含みます。
- 最小化 / 非表示ウィンドウのプレビューはキャッシュがあれば使用し、なければアイコンを表示します。保護された映像やキャプチャを拒否するウィンドウの内容は表示できない場合があります。
- アクセシビリティAPIを実装していないアプリのウィンドウは対象外です。セキュア入力中はOSによりキー監視が停止される場合があります。
- 一覧内でウィンドウを閉じると一覧を終了します。保存確認ダイアログへの回答は対象アプリで行います。

## プライバシー

画面のサムネイルは表示中だけ取得し、メモリ内に保持します。ディスク保存・外部送信・分析・アップデートの自動通信はありません。ヘルプを選んだ場合のみブラウザでGitHubを開きます。`--demo --preview` は明示的にデモ画像をファイルへ書き出す開発用コマンドです。

## 開発

Xcode 16以降（Swift 5.9以降を扱えるツールチェーン）とmacOS 14以降が必要です。

```sh
swift test
scripts/build.sh              # Universal .app
open build/AltTabForMac.app
scripts/package.sh            # dist/ に ZIP / DMG / SHA256SUMS.txt
```

`scripts/build.sh --native` は開発用に現在のCPUのみビルドします。Releaseの配布にはオプションなしでUniversal版をビルドしてください。

```sh
build/AltTabForMac.app/Contents/MacOS/AltTabForMac --diagnose
build/AltTabForMac.app/Contents/MacOS/AltTabForMac --demo --preview /tmp/alttab-preview.png
```

`--diagnose` は権限とOSバージョンを出力して終了します。ウィンドウのタイトルや画像は出力しません。デモモードは他アプリのウィンドウ操作や実画面キャプチャを行いません。

`SwitcherCore` のテストはキー入力の消費、Command / Optionそれぞれの解放、Command+Tab置き換えの有効・無効、固定表示、逆順、選択の循環、グリッド移動、ウィンドウ削除、大量ウィンドウのレイアウトを検証します。`KeyboardMonitorTests` では実際のイベントフィルタ処理へメモリ内のCGEventを渡し、Tabの押下・解放の抑止と修飾キー解放時の確定を検証します。テスト用キーをデスクトップへ送信することはありません。実際の権限・他アプリへのフォーカス・Spacesは実機での検証が別途必要です。

ログイン中のMacで `scripts/test-native.sh` を実行すると、使い捨てのテストウィンドウを2つ作成し、実際の列挙・フォーカス・最小化からの復元・サムネイル取得・ウィンドウを閉じる操作・使用順を検証します。テストランナーにアクセシビリティと画面収録の権限が必要です。通常の `swift test` とCIではこの実機テストをスキップします。

## リリース

`v*` タグのpushでGitHub ActionsがテストとUniversalビルドを実行し、ZIP / DMG / SHA256をGitHub Releasesへ公開します。タグは `Info.plist` のバージョンと一致させてください。手動実行の場合はビルド成果物のみ作成します。

ローカルでDeveloper ID署名・公証を行う場合は、キーチェーンにある証明書名を `SIGNING_IDENTITY`、`notarytool store-credentials` で作成したプロファイル名を `NOTARY_PROFILE` に指定できます。証明書や認証情報はリポジトリへ保存しないでください。

## English

A native, dependency-free macOS window switcher inspired by Windows 11 Alt+Tab. Hold Command or Option (Alt), press Tab to cycle individual windows in recent-use order, then release the starting modifier to focus the selection. Shift reverses; adding Control keeps the grid open for arrow-key navigation. Command+Tab replacement is enabled by default from v0.1.1. Turn off "Replace macOS Command+Tab" in Settings to restore the native switcher; Option+Tab remains available. Includes live previews, minimized-window restoration, light/dark appearance, multiple displays, and optional launch at login.

Requires macOS 14+. Downloads are Universal for Intel and Apple Silicon. v0.1.1 is **ad-hoc signed and not notarized**; see the [installation guide](docs/INSTALL.md) for first launch and permissions. This is an independent implementation; macOS permissions, Spaces, protected previews and browser tab integrations differ from Windows. See the Japanese section above for the full limitations.

## 参考 / References

- [Microsoft: Windows keyboard shortcuts](https://support.microsoft.com/en-us/accessibility/windows/keyboard-shortcuts-in-windows)
- [Apple: Core Graphics event taps](https://developer.apple.com/documentation/coregraphics/cgevent)
- [Apple: ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit)
- [Apple: Accessibility window attributes](https://developer.apple.com/documentation/applicationservices/axuielement)
- [Apple: Service Management](https://developer.apple.com/documentation/servicemanagement/smappservice)

MIT License. Windows / Microsoft names belong to their respective owners. This project is not affiliated with Microsoft or Apple.
