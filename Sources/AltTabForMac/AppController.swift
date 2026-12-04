import AppKit
import ApplicationServices
import SwitcherCore

@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSMenuDelegate, NSMenuItemValidation {
    private let catalog = WindowCatalog()
    private let thumbnails = ThumbnailService()
    private let keyboard = KeyboardMonitor()
    private let overlay = SwitcherOverlay()
    private var settings: SettingsWindow?
    private var statusItem: NSStatusItem?
    private var session = SwitcherSession()
    private var sessionWindows: [WindowRecord] = []
    private var displayWork: DispatchWorkItem?
    private var permissionTimer: Timer?
    private var closeInFlight = false
    private var sessionToken = UUID()
    private var demo = false
    private var demoImages: [String: NSImage] = [:]
    private var updates: UpdateService?

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: ["replaceCommandTab": true])
        keyboard.replaceCommandTab = UserDefaults.standard.bool(forKey: "replaceCommandTab")
        NSApp.setActivationPolicy(.accessory)
        let arguments = ProcessInfo.processInfo.arguments
        demo = arguments.contains("--demo")
        if arguments.contains("--diagnose") {
            let data: [String: Any] = ["version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] ?? "dev",
                                       "accessibility": AXIsProcessTrusted(), "screenRecording": CGPreflightScreenCaptureAccess(),
                                       "os": ProcessInfo.processInfo.operatingSystemVersionString,
                                       "replaceCommandTab": keyboard.replaceCommandTab]
            if let json = try? JSONSerialization.data(withJSONObject: data, options: [.prettyPrinted, .sortedKeys]) {
                print(String(decoding: json, as: UTF8.self))
            }
            NSApp.terminate(nil)
            return
        }
        makeMenu()
        keyboard.onCommand = { [weak self] in self?.handle($0) }
        keyboard.onInterruption = { [weak self] in self?.cancel() }
        overlay.onActivate = { [weak self] index in self?.session.select(index); self?.commit() }
        overlay.onClose = { [weak self] index in self?.closeWindow(at: index) }
        overlay.onCancel = { [weak self] in self?.cancel() }
        thumbnails.onImage = { [weak self] id, image in self?.overlay.setImage(id: id, image: image) }
        catalog.onChange = { [weak self] in self?.catalogChanged() }
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(workspaceInterrupted), name: NSWorkspace.screensDidSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(workspaceInterrupted), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        if demo {
            let fixtures = DemoWindows.make()
            sessionWindows = fixtures.windows
            demoImages = fixtures.images
            session.begin(count: sessionWindows.count, sticky: true)
            showOverlay()
            if let index = arguments.firstIndex(of: "--preview"), arguments.indices.contains(index + 1) {
                let path = arguments[index + 1]
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    do { try self.overlay.writePreview(to: path); print("Preview written: \(path)") }
                    catch { fputs("Preview failed: \(error)\n", stderr) }
                    NSApp.terminate(nil)
                }
            } else {
                // Demo is an explicit preview mode and never manipulates other apps.
                _ = keyboard.start()
            }
        } else {
            let updates = UpdateService()
            self.updates = updates
            updates.start(checkOnLaunch: !arguments.contains("--check-for-updates"))
            catalog.start()
            checkPermissions()
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.checkPermissions() }
            }
            if !UserDefaults.standard.bool(forKey: "hasLaunched") || !AXIsProcessTrusted() {
                showSettings()
                UserDefaults.standard.set(true, forKey: "hasLaunched")
            }
            if arguments.contains("--check-for-updates") { checkForUpdates() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        keyboard.stop()
        catalog.stop()
        thumbnails.stop()
        overlay.hide()
    }

    private func checkPermissions() {
        if AXIsProcessTrusted() {
            if !keyboard.isRunning { _ = keyboard.start(); catalog.refresh() }
        } else if keyboard.isRunning {
            cancel()
            keyboard.stop()
        }
    }

    private func handle(_ command: SwitcherCommand) {
        switch command {
        case let .begin(backwards, sticky):
            sessionToken = UUID()
            displayWork?.cancel()
            sessionWindows = demo ? DemoWindows.make().windows : catalog.windows
            session.begin(count: sessionWindows.count, backwards: backwards, sticky: sticky)
            guard session.isActive else { keyboard.cancelSession(); return }
            // A quick tap switches immediately without a distracting overlay flash.
            let work = DispatchWorkItem { [weak self] in self?.showOverlay() }
            displayWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
        case let .step(delta): session.step(delta); overlay.select(session.selectedIndex)
        case let .row(delta): session.moveRow(delta, columns: overlay.columns); overlay.select(session.selectedIndex)
        case .first: session.select(0); overlay.select(session.selectedIndex)
        case .last: session.select(session.count - 1); overlay.select(session.selectedIndex)
        case .commit: commit()
        case .releaseModifier:
            if let index = session.releaseModifier() { activate(index: index) }
        case .cancel: cancel()
        case .close: closeWindow(at: session.selectedIndex)
        }
    }

    private func showOverlay() {
        guard session.isActive else { return }
        overlay.show(windows: sessionWindows, selected: session.selectedIndex, images: demo ? demoImages : thumbnails.images)
        if !demo { thumbnails.start(windows: sessionWindows) }
    }

    private func commit() {
        if let index = session.commit() { activate(index: index) }
    }

    private func activate(index: Int) {
        guard sessionWindows.indices.contains(index) else { cancel(); return }
        let window = sessionWindows[index]
        cancel()
        guard !demo else { return }
        catalog.activate(window) { success in if !success { NSSound.beep() } }
    }

    private func cancel() {
        sessionToken = UUID()
        displayWork?.cancel()
        displayWork = nil
        session.cancel()
        keyboard.cancelSession()
        thumbnails.stop()
        overlay.hide()
    }

    private func closeWindow(at index: Int) {
        guard session.isActive, sessionWindows.indices.contains(index), !closeInFlight else { return }
        if demo { removeWindow(id: sessionWindows[index].id); return }
        closeInFlight = true
        let record = sessionWindows[index]
        let token = sessionToken
        catalog.close(record) { [weak self] success in
            guard let self else { return }
            self.closeInFlight = false
            if success && token == self.sessionToken {
                // Closing can raise an unsaved-document dialog. Dismiss the switcher
                // and let the app handle that dialog; never answer it automatically.
                self.cancel()
            } else if !success { NSSound.beep() }
        }
    }

    private func removeWindow(id: String) {
        guard let index = sessionWindows.firstIndex(where: { $0.id == id }) else { return }
        let selectedID = sessionWindows[session.selectedIndex].id
        session.select(index)
        sessionWindows.remove(at: index)
        session.removeSelected()
        if session.isActive {
            session.select(sessionWindows.firstIndex { $0.id == selectedID } ?? min(index, session.count - 1))
            showOverlay()
        }
        else { cancel() }
    }

    private func catalogChanged() {
        guard session.isActive, !demo else { return }
        let ids = Set(catalog.windows.map(\.id))
        let removed = sessionWindows.filter { !ids.contains($0.id) }.map(\.id)
        for id in removed { removeWindow(id: id) }
    }

    @objc private func screenChanged() { cancel() }
    @objc private func workspaceInterrupted() { cancel() }

    private func makeMenu() {
        let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "rectangle.on.rectangle", accessibilityDescription: "AltTabForMac")
        let menu = NSMenu()
        menu.delegate = self
        let settingsItem = NSMenuItem(title: L("設定…", "Settings…"), action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        let enabled = NSMenuItem(title: L("ウィンドウ切り替えを有効にする", "Enable Window Switching"), action: #selector(toggleEnabled), keyEquivalent: "")
        enabled.target = self
        enabled.tag = 1
        menu.addItem(enabled)
        let update = NSMenuItem(title: L("アップデートを確認…", "Check for Updates…"), action: #selector(checkForUpdates), keyEquivalent: "")
        update.target = self
        update.tag = 2
        menu.addItem(update)
        menu.addItem(.separator())
        let help = NSMenuItem(title: L("使い方・ダウンロード", "Help & Downloads"), action: #selector(openHelp), keyEquivalent: "")
        help.target = self
        menu.addItem(help)
        let version = NSMenuItem(title: "AltTabForMac \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev")", action: nil, keyEquivalent: "")
        menu.addItem(version)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: L("AltTabForMac を終了", "Quit AltTabForMac"), action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        status.menu = menu
        statusItem = status
    }

    func menuWillOpen(_ menu: NSMenu) {
        menu.item(withTag: 1)?.state = keyboard.enabled ? .on : .off
        menu.item(withTag: 2)?.isEnabled = updates?.canCheckForUpdates == true
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        menuItem.tag == 2 ? updates?.canCheckForUpdates == true : true
    }

    @objc private func checkForUpdates() {
        cancel()
        updates?.checkForUpdates()
    }

    @objc private func toggleEnabled() {
        keyboard.enabled.toggle()
        if !keyboard.enabled { cancel() }
    }

    @objc private func showSettings() {
        cancel()
        if settings == nil {
            let settings = SettingsWindow(updates: updates)
            settings.onPermissionsChanged = { [weak self] in self?.checkPermissions() }
            settings.onPreferencesChanged = { [weak self] in
                guard let self else { return }
                self.cancel()
                self.keyboard.replaceCommandTab = UserDefaults.standard.bool(forKey: "replaceCommandTab")
                self.catalog.refresh()
            }
            settings.keyboardIsRunning = { [weak self] in self?.keyboard.isRunning == true && self?.keyboard.enabled == true }
            self.settings = settings
        }
        settings?.show()
    }

    @objc private func openHelp() { NSWorkspace.shared.open(URL(string: "https://github.com/eorfeorf/AltTabForMac#readme")!) }
    @objc private func quit() { NSApp.terminate(nil) }
}
