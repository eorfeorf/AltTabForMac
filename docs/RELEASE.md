キー監視の復旧処理と診断機能を改善しました。

**対応: macOS 14以降 / Apple Silicon・Intel共通（Universal）**

- 無効・停止したキー監視ハンドルを再利用し続ける処理を修正し、再開できない場合は新しく作り直します。
- OSに登録されたイベントにキーの押下・解放が含まれていない場合は、稼働中として扱わないようにしました。
- 設定に「キー監視を再接続」「一覧を開く（動作確認）」「診断情報をコピー」を追加しました。
- 従来の「待機中」を、ウィンドウ数・ショートカット受信回数・セキュア入力・一時停止・取得失敗を区別する表示に変更しました。
- 診断情報には入力した文字、ウィンドウ名、画像は含みません。自動送信も行いません。

「許可済み」「待機中」なのに反応しない場合は、更新後に「キー監視を再接続」を試してください。解消しなければ「診断情報をコピー」の内容で、受信とウィンドウ取得のどちらで止まっているか調査できます。

### 更新方法

v0.2.0からはメニューバーの「アップデートを確認…」で更新できます。v0.1.xからは手動で更新してください。旧版を終了し、`.dmg` を開いてApplications内のアプリを新しい版に置き換え、起動する方法も利用できます。アドホック署名のため、権限が反映されない場合はアクセシビリティの一覧からアプリを削除して再追加し、再起動してください。

Option+TabとCommand+Tabにはアクセシビリティ権限が必要です。未許可の場合は設定画面で案内します。自動更新の確認はGitHubへ接続します。サムネイルの外部送信やシステムプロファイルの送信は行いません。

**この版はアドホック署名で、Developer ID署名・Apple公証はありません。** 初回起動がブロックされたら、一度起動を試した後「システム設定 → プライバシーとセキュリティ → このまま開く」を選択してください。

アクセシビリティ権限が必要です。サムネイルを使用する場合は画面収録も許可してください。許可後に反映されなければアプリを再起動します。

Windows 11を参考にした独立実装です。Windowsと全機能・全ピクセルが一致するものではありません。Spaces・フルスクリーンへの切り替えにはmacOS側の制限があります。Edgeの個別タブ表示は含みません。

[日本語の手順](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL-ja.md) · [English instructions](https://github.com/eorfeorf/AltTabForMac/blob/main/docs/INSTALL.md)

### English

Improves keyboard-monitor recovery: invalid or unrecoverable taps are recreated, and a tap without the required keyboard events is not reported as running. Settings adds Reconnect Shortcuts, Open Window List, and Copy Diagnostics, with actual window and received-shortcut counts and distinct Secure Input/paused states.

Update in-app from 0.2.0, or manually from 0.1.x. If shortcuts remain unresponsive, use Reconnect Shortcuts and copy diagnostics for investigation. Typed text, window titles and images are excluded; diagnostics are never automatically uploaded. Universal for Apple Silicon and Intel; requires macOS 14+. **Ad-hoc signed; not notarized.** Updates may require removing and re-adding Accessibility access.

Verify downloads using `shasum -a 256 -c SHA256SUMS.txt` in the directory containing the downloaded ZIP and DMG.
