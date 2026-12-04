Command+TabでmacOS標準の切り替え画面が表示される問題に対応しました。

**対応: macOS 14以降 / Apple Silicon・Intel共通（Universal）**

- **Command+Tabに対応し、標準で有効化**。ウィンドウ単位で選択し、Commandを離すと確定します。
- Command+Shift+Tabの逆順、Control+Command+Tabの固定表示にも対応しました。
- Option（Alt）+Tabも引き続き使用できます。押し始めた修飾キーを追跡し、別のキーを離しただけで確定しないようにしました。
- 設定に「Command+Tab をこのアプリに置き換える」を追加しました。オフにするとmacOS標準に戻せます。
- ショートカットの説明と日本語・英語のインストール手順を更新しました。

### 更新方法

旧版を終了し、`.dmg` を開いてApplications内のアプリを新しい版に置き換え、起動してください。ZIPも利用できます。アドホック署名はビルドごとに変わるため、権限が反映されない場合はアクセシビリティの一覧からアプリを削除して再追加し、再起動してください。

メニューバー → 設定で「Command+Tab をこのアプリに置き換える」がオンになっていることと、待機状態を確認してください。アプリが終了中・切り替えが無効・アクセシビリティ未許可の場合はmacOS標準のCommand+Tabになります。

**この版はアドホック署名で、Developer ID署名・Apple公証はありません。** 初回起動がブロックされたら、一度起動を試した後「システム設定 → プライバシーとセキュリティ → このまま開く」を選択してください。

アクセシビリティ権限が必要です。サムネイルを使用する場合は画面収録も許可してください。許可後に反映されなければアプリを再起動します。

Windows 11を参考にした独立実装です。Windowsと全機能・全ピクセルが一致するものではありません。Spaces・フルスクリーンへの切り替えにはmacOS側の制限があります。Edgeの個別タブ表示は含みません。

[日本語の手順](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL-ja.md) · [English instructions](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL.md)

### English

Command+Tab now opens AltTabForMac by default. Release Command to switch windows; Shift reverses and adding Control keeps the grid open. Option+Tab is still supported. Turn off "Replace macOS Command+Tab" in Settings to restore the native macOS switcher.

Quit the previous version, replace the app in Applications, launch it, and check Accessibility permission and the ready status in Settings. Universal for Apple Silicon and Intel; requires macOS 14+. **Ad-hoc signed; not notarized.** See the installation guide for first-launch and permission steps.

Verify downloads using `shasum -a 256 -c SHA256SUMS.txt` in the directory containing the downloaded ZIP and DMG.
