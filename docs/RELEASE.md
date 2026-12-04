自動アップデート機能を追加しました。

**対応: macOS 14以降 / Apple Silicon・Intel共通（Universal）**

- **Sparkle 2による自動更新**。起動時と通常1日ごとに更新を確認し、バックグラウンドで取得してアプリ終了時に適用します。
- メニューバーに「アップデートを確認…」を追加しました。
- 設定画面から自動確認と自動ダウンロードを切り替えられます。
- 更新ファイルと配信情報をEd25519で署名し、検証してから適用します。
- 権限付与や更新後の再許可について設定画面の案内を改善しました。小さい画面では設定をスクロールできます。

### 更新方法

**v0.1.xには自動更新がないため、今回だけ手動で更新してください。** 旧版を終了し、`.dmg` を開いてApplications内のアプリを新しい版に置き換え、起動します。ZIPも利用できます。アドホック署名はビルドごとに変わるため、権限が反映されない場合はアクセシビリティの一覧からアプリを削除して再追加し、再起動してください。

Option+TabとCommand+Tabにはアクセシビリティ権限が必要です。未許可の場合は設定画面で案内します。自動更新の確認はGitHubへ接続します。サムネイルの外部送信やシステムプロファイルの送信は行いません。

**この版はアドホック署名で、Developer ID署名・Apple公証はありません。** 初回起動がブロックされたら、一度起動を試した後「システム設定 → プライバシーとセキュリティ → このまま開く」を選択してください。

アクセシビリティ権限が必要です。サムネイルを使用する場合は画面収録も許可してください。許可後に反映されなければアプリを再起動します。

Windows 11を参考にした独立実装です。Windowsと全機能・全ピクセルが一致するものではありません。Spaces・フルスクリーンへの切り替えにはmacOS側の制限があります。Edgeの個別タブ表示は含みません。

[日本語の手順](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL-ja.md) · [English instructions](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL.md)

### English

Adds automatic updates using Sparkle 2: signed feeds and archives, checks at launch and on a daily schedule, background downloading, and installation on quit. A "Check for Updates…" menu item and update preferences are included.

**Update manually once from 0.1.x**, then future releases can update in the app. Quit the previous version, replace the app in Applications, launch it, and check Accessibility permission. Ad-hoc updates may require removing and re-adding Accessibility access. Universal for Apple Silicon and Intel; requires macOS 14+. **Ad-hoc signed; not notarized.** Update checks contact GitHub; previews and system profiles are not uploaded.

Verify downloads using `shasum -a 256 -c SHA256SUMS.txt` in the directory containing the downloaded ZIP and DMG.
