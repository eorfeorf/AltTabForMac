# AltTabForMac

**Windows 11 の Alt+Tab の操作と見た目を、macOSへ。**

アプリ単位ではなく、**ウィンドウ単位**で切り替えるメニューバー常駐アプリです。同じアプリの複数ウィンドウも、それぞれ選択できます。Swift / AppKitによる独立実装で、自動更新にはSparkle 2を使用しています。

[ダウンロード / Releases](https://github.com/eorfeorf/AltTabForMac/releases/latest) · [インストール手順](docs/INSTALL-ja.md) · [English installation](docs/INSTALL.md)

![Windows 11 style switcher with deterministic demo windows](docs/preview.png)

*画像はデモ用ウィンドウによるUIプレビューです。実際の使用時は各Macのウィンドウを表示します。*

## インストール

**macOS 14 Sonoma以降 / Apple Silicon・Intel対応（Universal）**

1. Releasesの `.dmg` を開き、アプリを `Applications` にドラッグします。
2. アプリを起動し、設定画面から **アクセシビリティ** を許可します。
3. サムネイルを表示する場合は **画面収録** も許可します。未許可でもアイコンで切り替えできます。
4. 権限が反映されない場合は「アプリを再起動」を押します。

**v0.2.1はアドホック署名で、AppleのDeveloper ID署名・公証はありません。** 初回起動をブロックされた場合は、一度起動を試した後「システム設定 → プライバシーとセキュリティ → このまま開く」を選んでください。詳細は[インストール手順](docs/INSTALL-ja.md)を参照してください。

## 自動アップデート

**v0.2.0から自動更新に対応しています。v0.1.xからは一度だけ手動で更新してください。**

- 起動時と、通常は1日ごとにGitHubの最新版を確認します。
- 更新をバックグラウンドでダウンロードし、アプリ終了時に適用します。確認や再起動が必要な場合はSparkleの画面で案内します。
- メニューバー → **アップデートを確認…** で、その場で更新することもできます。
- 設定画面で自動確認・自動ダウンロードを個別に変更できます。
- 更新ファイルと配信情報はEd25519で署名し、検証してから適用します。アプリのDeveloper ID署名とは別の仕組みです。

**更新後にショートカットが反応しない場合は、アクセシビリティの一覧からアプリを削除して再追加し、アプリを再起動してください。** アドホック署名はビルドごとに変わるため、macOSの権限の再付与が必要になることがあります。設定画面には未許可の状態と手順を表示します。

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

## ショートカットが反応しない場合

1. メニューバー → 設定で「キー監視を再接続」を押します。必要なアクセスが不足している場合はmacOSの許可確認が表示されます。
2. 「一覧を開く（動作確認）」で、キー操作を使わずに一覧を表示できるか確認します。
3. 状態欄のウィンドウ数とショートカット受信回数を確認します。0.2.1では監視ハンドルだけで「待機中」と表示せず、実際の登録内容も調べます。セキュア入力中・一時停止中・ウィンドウ取得失敗も区別します。
4. キーを押しても受信回数が0のままの場合は、入力監視の設定を確認します。解消しない場合は「診断情報をコピー」の内容で調査できます。

診断情報にはOS・アプリのバージョン、アプリの場所（ホームは `~` に置換）、権限、キー監視の状態、取得ウィンドウ数、同時起動数を含みます。入力した文字、ウィンドウ名、画像は含みません。コピーするだけで自動送信は行いません。

## Windowsとの相違点

Windows 11を基準とする再現アプリであり、Windowsのシステムコンポーネントを移植したものではありません。**全機能・全ピクセルの完全一致は保証しません。**

- macOSの権限ダイアログとアプリウィンドウの内容・アイコン・フォントはMacのものです。
- Microsoft Edgeの個別タブをAlt+Tabに追加するWindows固有の機能は含みません。
- Spaces / フルスクリーンをまたぐフォーカス移動はmacOSと対象アプリの挙動に依存します。非表示・最小化ウィンドウの所属Spaceは公開APIで厳密に判別できないため、「現在のSpaceのみ」でもこれらを含みます。
- 最小化 / 非表示ウィンドウのプレビューはキャッシュがあれば使用し、なければアイコンを表示します。保護された映像やキャプチャを拒否するウィンドウの内容は表示できない場合があります。
- アクセシビリティAPIを実装していないアプリのウィンドウは対象外です。セキュア入力中はOSによりキー監視が停止される場合があります。
- 一覧内でウィンドウを閉じると一覧を終了します。保存確認ダイアログへの回答は対象アプリで行います。

## プライバシー

画面のサムネイルは表示中だけ取得し、メモリ内に保持します。サムネイルのディスク保存・外部送信や分析は行いません。自動更新が有効な場合は起動時と定期的な更新確認でGitHubへ接続し、更新ファイルをダウンロードします。Sparkleのシステムプロファイル送信は無効です。設定から自動確認をオフにできます。ヘルプを選ぶとブラウザでGitHubを開きます。`--demo --preview` は明示的にデモ画像をファイルへ書き出す開発用コマンドです。

## 開発

Xcode 16以降（Swift 5.9以降を扱えるツールチェーン）とmacOS 14以降が必要です。

```sh
swift test
scripts/build.sh              # Universal .app
open build/AltTabForMac.app
scripts/package.sh            # dist/ に署名付きZIP / DMG / appcast.xml / SHA256SUMS.txt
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

`v*` タグのpushでGitHub ActionsがテストとUniversalビルドを実行し、ZIP / DMG / 署名付き `appcast.xml` / SHA256をGitHub Releasesへ公開します。タグは `Info.plist` のバージョンと一致させてください。手動実行の場合はビルド成果物のみ作成します。

Sparkleは `Package.resolved` でバージョンを固定しています。署名鍵はローカルのキーチェーン（アカウント名 `io.github.eorfeorf.AltTabForMac`）とGitHub ActionsのSecret `SPARKLE_ED25519_PRIVATE_KEY` で管理します。公開鍵だけを `Info.plist` の `SUPublicEDKey` に保存します。署名・配布する際は、同じ鍵を継続して使用してください。

初めて署名鍵を設定する別のプロジェクトでは、Sparkle付属の `generate_keys --account <your-account>` を使います。このアプリの鍵を再生成すると既存ユーザーが更新を検証できなくなるため、再生成せず既存の鍵を引き継いでください。ローカルのパッケージ作成ではキーチェーンを使います。保護された鍵ファイルを明示的に使用する場合は `SPARKLE_PRIVATE_KEY_FILE`、CIでは `SPARKLE_PRIVATE_KEY` を利用できます。秘密鍵をリポジトリやログへ保存しないでください。

ローカルでDeveloper ID署名・公証を行う場合は、キーチェーンにある証明書名を `SIGNING_IDENTITY`、`notarytool store-credentials` で作成したプロファイル名を `NOTARY_PROFILE` に指定できます。証明書や認証情報はリポジトリへ保存しないでください。

## English

A native macOS window switcher inspired by Windows 11 Alt+Tab. Hold Command or Option (Alt), press Tab to cycle individual windows in recent-use order, then release the starting modifier to focus the selection. Shift reverses; adding Control keeps the grid open for arrow-key navigation. Command+Tab replacement is enabled by default from v0.1.1. Turn off "Replace macOS Command+Tab" in Settings to restore the native switcher; Option+Tab remains available. Includes live previews, minimized-window restoration, light/dark appearance, multiple displays, and optional launch at login.

Version 0.2.0 adds Sparkle automatic updates, with signed feeds and archives verified using Ed25519 before extraction. Checks run at launch and on a daily schedule, with background downloads and installation on quit. Settings can disable automatic checks or downloads; the menu also provides "Check for Updates…". Version 0.1.x users must update manually once. Updates contact GitHub; screen previews are never uploaded.

Version 0.2.1 improves keyboard monitor recovery and adds Reconnect Shortcuts, Open Window List, and Copy Diagnostics in Settings. The status distinguishes monitoring, actual received shortcut presses, Secure Input, and missing windows. If shortcuts remain unresponsive, use these controls to isolate the issue; diagnostics contain no typed text, window titles or images and are not uploaded automatically.

Requires macOS 14+. Downloads are Universal for Intel and Apple Silicon. v0.2.1 is **ad-hoc signed and not notarized**; see the [installation guide](docs/INSTALL.md) for first launch and permissions. Accessibility permissions may need to be removed and re-added after an update. This is an independent implementation; macOS permissions, Spaces, protected previews and browser tab integrations differ from Windows. See the Japanese section above for the full limitations.

## 参考 / References

- [Microsoft: Windows keyboard shortcuts](https://support.microsoft.com/en-us/accessibility/windows/keyboard-shortcuts-in-windows)
- [Apple: Core Graphics event taps](https://developer.apple.com/documentation/coregraphics/cgevent)
- [Apple: ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit)
- [Apple: Accessibility window attributes](https://developer.apple.com/documentation/applicationservices/axuielement)
- [Apple: Service Management](https://developer.apple.com/documentation/servicemanagement/smappservice)
- [Sparkle: Documentation](https://sparkle-project.org/documentation/)

MIT License. Windows / Microsoft names belong to their respective owners. This project is not affiliated with Microsoft or Apple.
