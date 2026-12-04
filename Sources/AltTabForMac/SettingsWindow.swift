import AppKit
import ApplicationServices
import ServiceManagement

func L(_ japanese: String, _ english: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("ja") == true ? japanese : english
}

final class ActionButton: NSButton {
    var actionBlock: (() -> Void)?
    convenience init(_ title: String, action: @escaping () -> Void) {
        self.init(title: title, target: nil, action: nil)
        target = self
        self.action = #selector(invoke)
        bezelStyle = .rounded
        actionBlock = action
    }
    @objc private func invoke() { actionBlock?() }
}

@MainActor
final class SettingsWindow: NSWindowController {
    private let accessibilityStatus = NSTextField(labelWithString: "")
    private let screenStatus = NSTextField(labelWithString: "")
    private let engineStatus = NSTextField(labelWithString: "")
    private var refreshTimer: Timer?
    var onPermissionsChanged: (() -> Void)?
    var onPreferencesChanged: (() -> Void)?
    var keyboardIsRunning: (() -> Bool)?
    var runtimeStatus: (() -> (text: String, healthy: Bool))?
    var onReconnect: (() -> Void)?
    var onShowSwitcher: (() -> Void)?
    var diagnosticReport: (() -> String)?
    private let updates: UpdateService?
    private var updateButton: ActionButton?

    init(updates: UpdateService? = nil) {
        self.updates = updates
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 704),
                              styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = L("AltTabForMac の設定", "AltTabForMac Settings")
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        buildContent()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show() {
        updateStatus()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.window?.isVisible == true else { return }
                self.onPermissionsChanged?()
                self.updateStatus()
            }
        }
    }

    private func label(_ text: String, size: CGFloat = 13, color: NSColor = .labelColor, bold: Bool = false) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = bold ? .systemFont(ofSize: size, weight: .semibold) : .systemFont(ofSize: size)
        field.textColor = color
        return field
    }

    private func line() -> NSBox {
        let box = NSBox()
        box.boxType = .separator
        return box
    }

    private func permissionRow(title: String, detail: String, status: NSTextField, action: @escaping () -> Void) -> NSStackView {
        let heading = label(title, bold: true)
        status.font = .systemFont(ofSize: 11, weight: .medium)
        let titleRow = NSStackView(views: [heading, status])
        titleRow.orientation = .horizontal
        titleRow.spacing = 12
        let text = NSStackView(views: [titleRow, label(detail, size: 12, color: .secondaryLabelColor)])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = 5
        let button = ActionButton(L("設定を開く", "Open Settings"), action: action)
        button.setContentHuggingPriority(.required, for: .horizontal)
        let row = NSStackView(views: [text, button])
        row.orientation = .horizontal
        row.spacing = 16
        return row
    }

    private func buildContent() {
        guard let root = window?.contentView else { return }
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([icon.widthAnchor.constraint(equalToConstant: 52), icon.heightAnchor.constraint(equalToConstant: 52)])
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
        let intro = NSStackView(views: [label("AltTabForMac \(version)", size: 25, bold: true),
                                     label(L("Windows 11 の Alt+Tab を、Macにも。", "Windows 11 style window switching, on your Mac."), size: 13, color: .secondaryLabelColor)])
        intro.orientation = .vertical
        intro.alignment = .leading
        intro.spacing = 5
        let header = NSStackView(views: [icon, intro])
        header.spacing = 14
        let axRow = permissionRow(title: L("1. アクセシビリティ", "1. Accessibility"),
                                  detail: L("ショートカットの検出と、各ウィンドウの切り替えに必要です。", "Required for the global shortcut and focusing individual windows."),
                                  status: accessibilityStatus) {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
            if !CGPreflightPostEventAccess() { _ = CGRequestPostEventAccess() }
            Self.openPrivacy("Privacy_Accessibility")
        }
        let screenRow = permissionRow(title: L("2. 画面収録", "2. Screen Recording"),
                                      detail: L("サムネイルに使用します。未許可でもアイコンで切り替えできます。", "Enables window previews. Switching still works with app icons without it."),
                                      status: screenStatus) {
            _ = CGRequestScreenCaptureAccess()
            Self.openPrivacy("Privacy_ScreenCapture")
        }
        let keys: [(String, String)] = [
            ("⌘ / ⌥ + Tab", L("押すたびに次へ。押し始めた⌘ / ⌥を離して確定", "Cycle windows. Release the starting modifier to switch")),
            ("⌘ / ⌥ + Shift + Tab", L("逆順に切り替え", "Cycle backwards")),
            ("Control + ⌘ / ⌥ + Tab", L("一覧を固定。矢印で選び、Enterで確定", "Keep open. Select with arrows, press Enter")),
            ("Esc  /  F4", L("キャンセル  /  選択中のウィンドウを閉じる", "Cancel  /  Close the selected window"))
        ]
        let keyboard = NSStackView()
        keyboard.orientation = .vertical
        keyboard.alignment = .leading
        keyboard.spacing = 9
        for (key, description) in keys {
            let shortcut = label(key, size: 12, bold: true)
            shortcut.widthAnchor.constraint(equalToConstant: 178).isActive = true
            let row = NSStackView(views: [shortcut, label(description, size: 12, color: .secondaryLabelColor)])
            row.spacing = 10
            keyboard.addArrangedSubview(row)
        }
        let theme = NSSegmentedControl(labels: [L("自動", "System"), L("ライト", "Light"), L("ダーク", "Dark")],
                                       trackingMode: .selectOne, target: self, action: #selector(themeChanged(_:)))
        theme.selectedSegment = ["system", "light", "dark"].firstIndex(of: UserDefaults.standard.string(forKey: "theme") ?? "system") ?? 0
        let themeRow = NSStackView(views: [label(L("外観", "Appearance"), bold: true), theme])
        themeRow.spacing = 22
        let commandTab = ActionButton(L("Command+Tab をこのアプリに置き換える", "Replace macOS Command+Tab")) {}
        commandTab.setButtonType(.switch)
        commandTab.state = UserDefaults.standard.bool(forKey: "replaceCommandTab") ? .on : .off
        commandTab.actionBlock = { [weak self, weak commandTab] in
            UserDefaults.standard.set(commandTab?.state == .on, forKey: "replaceCommandTab")
            self?.onPreferencesChanged?()
        }
        let space = ActionButton(L("現在のSpaceのウィンドウのみ表示", "Show windows on the current Space only")) { [weak self] in
            self?.onPreferencesChanged?()
        }
        space.setButtonType(.switch)
        space.state = UserDefaults.standard.bool(forKey: "currentSpaceOnly") ? .on : .off
        space.actionBlock = { [weak self, weak space] in
            UserDefaults.standard.set(space?.state == .on, forKey: "currentSpaceOnly")
            self?.onPreferencesChanged?()
        }
        let login = ActionButton(L("ログイン時に起動", "Launch at login")) {}
        login.setButtonType(.switch)
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        login.actionBlock = { [weak login] in
            do {
                if login?.state == .on { try SMAppService.mainApp.register() }
                else { try SMAppService.mainApp.unregister() }
                if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } catch {
                login?.state = SMAppService.mainApp.status == .enabled ? .on : .off
                let alert = NSAlert()
                alert.messageText = L("ログイン項目を変更できませんでした", "Could not update the login item")
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
        let autoCheck = ActionButton(L("アップデートを自動的に確認", "Automatically check for updates")) {}
        autoCheck.setButtonType(.switch)
        autoCheck.state = updates?.automaticallyChecksForUpdates == true ? .on : .off
        autoCheck.isEnabled = updates != nil
        autoCheck.actionBlock = { [weak self, weak autoCheck] in
            self?.updates?.automaticallyChecksForUpdates = autoCheck?.state == .on
        }
        let autoInstall = ActionButton(L("更新を自動ダウンロードし、終了時に適用", "Download updates automatically and install on quit")) {}
        autoInstall.setButtonType(.switch)
        autoInstall.state = updates?.automaticallyDownloadsUpdates == true ? .on : .off
        autoInstall.isEnabled = updates != nil
        autoInstall.actionBlock = { [weak self, weak autoInstall] in
            self?.updates?.automaticallyDownloadsUpdates = autoInstall?.state == .on
        }
        let updateButton = ActionButton(L("アップデートを確認…", "Check for Updates…")) { [weak self] in self?.updates?.checkForUpdates() }
        updateButton.isEnabled = updates?.canCheckForUpdates == true
        self.updateButton = updateButton
        engineStatus.font = .systemFont(ofSize: 12, weight: .medium)
        engineStatus.lineBreakMode = .byWordWrapping
        engineStatus.maximumNumberOfLines = 3
        engineStatus.usesSingleLineMode = false
        let reconnect = ActionButton(L("キー監視を再接続", "Reconnect Shortcuts")) { [weak self] in
            self?.onReconnect?(); self?.updateStatus()
        }
        let showSwitcher = ActionButton(L("一覧を開く（動作確認）", "Open Window List")) { [weak self] in self?.onShowSwitcher?() }
        let copyDiagnostics = ActionButton(L("診断情報をコピー", "Copy Diagnostics")) { [weak self] in
            guard let report = self?.diagnosticReport?() else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(report, forType: .string)
        }
        let repairs = NSStackView(views: [reconnect, showSwitcher, copyDiagnostics])
        repairs.orientation = .horizontal
        repairs.spacing = 8
        let inputSettings = ActionButton(L("入力監視の設定を開く", "Open Input Monitoring Settings")) {
            _ = CGRequestListenEventAccess()
            Self.openPrivacy("Privacy_ListenEvent")
        }
        let restart = ActionButton(L("アプリを再起動", "Restart App")) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            process.arguments = ["-n", Bundle.main.bundlePath]
            do { try process.run(); NSApp.terminate(nil) }
            catch { NSSound.beep() }
        }
        let footer = NSStackView(views: [NSView(), restart])
        footer.orientation = .horizontal
        let content = NSStackView(views: [
            header, line(), axRow, screenRow,
            label(L("更新後にキー操作が反応しない場合は、アクセシビリティの一覧からアプリを削除して再追加し、再起動してください。", "If shortcuts stop after an update, remove and re-add the app in Accessibility, then restart it."), size: 11, color: .secondaryLabelColor),
            line(), keyboard, line(), commandTab,
            label(L("オフにするとCommand+TabはmacOS標準に戻ります。Option+Tabは常に使えます。", "Turn off to restore macOS Command+Tab. Option+Tab remains available."), size: 11, color: .secondaryLabelColor),
            themeRow, space, login, line(), autoCheck, autoInstall, updateButton,
            label(L("サムネイルはメモリ内で処理します。更新確認はGitHubに接続します。", "Previews stay in memory. Update checks connect to GitHub."), size: 11, color: .secondaryLabelColor),
            line(), engineStatus, repairs, inputSettings,
            label(L("許可済みでも受信回数が増えない場合は入力監視を確認してください。診断情報にはウィンドウ名や画像は含みません。", "If received presses stay at zero, check Input Monitoring. Diagnostics contain no window titles or images."), size: 11, color: .secondaryLabelColor),
            footer
        ])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 16
        content.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 28),
            content.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -28),
            content.topAnchor.constraint(equalTo: root.topAnchor, constant: 26)
        ])
        for view in [axRow, screenRow, engineStatus, footer] { view.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true }
        for view in content.arrangedSubviews where view is NSBox { view.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true }
        root.layoutSubtreeIfNeeded()
        let fittingHeight = content.fittingSize.height + 52
        let availableHeight = (NSScreen.main?.visibleFrame.height ?? 900) - 80
        window?.setContentSize(NSSize(width: 640, height: min(availableHeight, max(680, fittingHeight))))
        // Keep permission and update controls reachable on smaller displays.
        content.removeFromSuperview()
        let scroll = NSScrollView(frame: root.bounds)
        scroll.autoresizingMask = [.width, .height]
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        let document = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: fittingHeight))
        document.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 28),
            content.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -28),
            content.topAnchor.constraint(equalTo: document.topAnchor, constant: 26)
        ])
        scroll.documentView = document
        root.addSubview(scroll)
        document.scroll(NSPoint(x: 0, y: max(0, fittingHeight - scroll.contentSize.height)))
        window?.center()
    }

    @objc private func themeChanged(_ control: NSSegmentedControl) {
        UserDefaults.standard.set(["system", "light", "dark"][control.selectedSegment], forKey: "theme")
        onPreferencesChanged?()
    }

    func updateStatus() {
        updateButton?.isEnabled = updates?.canCheckForUpdates == true
        for (label, granted) in [(accessibilityStatus, AXIsProcessTrusted()), (screenStatus, CGPreflightScreenCaptureAccess())] {
            label.stringValue = granted ? L("許可済み", "Allowed") : L("未許可", "Not allowed")
            label.textColor = granted ? .systemGreen : .secondaryLabelColor
        }
        if let status = runtimeStatus?() {
            engineStatus.stringValue = "● " + status.text
            engineStatus.textColor = status.healthy ? .systemGreen : .systemOrange
            return
        }
        let running = keyboardIsRunning?() == true
        let shortcut = UserDefaults.standard.bool(forKey: "replaceCommandTab") ? "Command / Option + Tab" : "Option + Tab"
        engineStatus.stringValue = running ? "● \(shortcut) " + L("を待機中", "is ready") : L("● 権限を確認してください", "● Check permissions to enable window switching")
        engineStatus.textColor = running ? .systemGreen : .secondaryLabelColor
    }

    private static func openPrivacy(_ anchor: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") { NSWorkspace.shared.open(url) }
    }
}
