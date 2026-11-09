Windows 11風のAlt+Tabウィンドウ切り替えをmacOSへ。

**対応: macOS 14以降 / Apple Silicon・Intel共通（Universal）**

- Option（Alt）+Tabでウィンドウ単位に切り替え、Altを離して確定
- Alt+Shift+Tabで逆順、Control+Alt+Tabで固定表示、矢印・Enter・Escに対応
- ウィンドウのサムネイル、最小化の復元、最近使った順での表示
- ライト / ダーク / 自動、複数ディスプレイ、ログイン時起動
- 日本語 / 英語の設定画面、MITライセンス

### インストール

`.dmg` を開き、アプリをApplicationsへドラッグします。ZIPも利用できます。

**この版はアドホック署名で、Developer ID署名・Apple公証はありません。** 初回起動がブロックされたら、一度起動を試した後「システム設定 → プライバシーとセキュリティ → このまま開く」を選択してください。

アクセシビリティ権限が必要です。サムネイルを使用する場合は画面収録も許可してください。許可後に反映されなければアプリを再起動します。

Windows 11を参考にした独立実装です。Windowsと全機能・全ピクセルが一致するものではありません。Spaces・フルスクリーンへの切り替えにはmacOS側の制限があります。Edgeの個別タブ表示は含みません。

[日本語の手順](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL-ja.md) · [English instructions](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL.md)

### English

Native Windows 11 style Alt+Tab for macOS 14+, with a Universal binary for Apple Silicon and Intel. Download the DMG, drag the app to Applications, and grant Accessibility permission. Screen Recording enables previews. **Ad-hoc signed; not notarized.** See the linked installation guide for the first-launch steps and OS-specific limitations.

Verify downloads using `shasum -a 256 -c SHA256SUMS.txt` in the directory containing the downloaded ZIP and DMG.
