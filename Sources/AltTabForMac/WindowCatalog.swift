import AppKit
@preconcurrency import ApplicationServices

// Immutable snapshots cross the serial AX queue. Icons are only drawn on main.
struct WindowRecord: @unchecked Sendable {
    let id: String
    let pid: pid_t
    let element: AXUIElement?
    let title: String
    let appName: String
    let icon: NSImage?
    let bounds: CGRect
    let windowID: CGWindowID?
    let isMinimized: Bool
    let isHidden: Bool
}

func axValue(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
    return value
}

func axFrame(_ element: AXUIElement) -> CGRect {
    var point = CGPoint.zero
    var size = CGSize.zero
    if let value = axValue(element, kAXPositionAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
        AXValueGetValue(value as! AXValue, .cgPoint, &point)
    }
    if let value = axValue(element, kAXSizeAttribute), CFGetTypeID(value) == AXValueGetTypeID() {
        AXValueGetValue(value as! AXValue, .cgSize, &size)
    }
    return CGRect(origin: point, size: size)
}

private struct AppSnapshot: @unchecked Sendable {
    let pid: pid_t
    let name: String
    let icon: NSImage?
    let isHidden: Bool
}

@MainActor
final class WindowCatalog {
    private(set) var windows: [WindowRecord] = []
    private var recency: [String: UInt64] = [:]
    private var clock: UInt64 = 0
    private var refreshing = false
    var isRefreshing: Bool { refreshing }
    private var pendingRefresh = false
    private var observers: [pid_t: AXObserver] = [:]
    private var workspaceTokens: [NSObjectProtocol] = []
    private var timer: Timer?
    private let queue = DispatchQueue(label: "AltTabForMac.window-catalog", qos: .userInitiated)
    var onChange: (() -> Void)?

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification,
                     NSWorkspace.didLaunchApplicationNotification,
                     NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.activeSpaceDidChangeNotification] {
            workspaceTokens.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if name == NSWorkspace.didActivateApplicationNotification,
                       let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                        self.markFocused(pid: app.processIdentifier)
                    }
                    self.refresh()
                }
            })
        }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        refresh()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        for token in workspaceTokens { NSWorkspace.shared.notificationCenter.removeObserver(token) }
        workspaceTokens.removeAll()
        for observer in observers.values {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observers.removeAll()
    }

    func refresh() {
        guard AXIsProcessTrusted() else { return }
        guard !refreshing else { pendingRefresh = true; return }
        refreshing = true
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated
        }.map { AppSnapshot(pid: $0.processIdentifier, name: $0.localizedName ?? "Application", icon: $0.icon, isHidden: $0.isHidden) }
        updateObservers(pids: Set(apps.map(\.pid)))
        let currentSpaceOnly = UserDefaults.standard.bool(forKey: "currentSpaceOnly")
        queue.async { [weak self] in
            let result = Self.enumerate(apps: apps, currentSpaceOnly: currentSpaceOnly)
            DispatchQueue.main.async {
                guard let self else { return }
                let liveIDs = Set(result.map(\.id))
                self.recency = self.recency.filter { liveIDs.contains($0.key) }
                self.windows = result.sorted {
                    (self.recency[$0.id] ?? 0) > (self.recency[$1.id] ?? 0)
                }
                // Stable fallback order is the Window Server's front-to-back order.
                if let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier {
                    self.markFocused(pid: pid)
                }
                self.refreshing = false
                self.onChange?()
                if self.pendingRefresh { self.pendingRefresh = false; self.refresh() }
            }
        }
    }

    private nonisolated static func enumerate(apps: [AppSnapshot], currentSpaceOnly: Bool) -> [WindowRecord] {
        let raw = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let cgWindows = raw.filter { ($0[kCGWindowLayer as String] as? Int) == 0 }
        var records: [WindowRecord] = []
        for app in apps {
            let element = AXUIElementCreateApplication(app.pid)
            AXUIElementSetMessagingTimeout(element, 0.12)
            guard let elements = axValue(element, kAXWindowsAttribute) as? [AXUIElement] else { continue }
            var candidates = cgWindows.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == app.pid }
            for window in elements {
                let subrole = axValue(window, kAXSubroleAttribute) as? String ?? ""
                guard ["", kAXStandardWindowSubrole, kAXDialogSubrole, kAXSystemDialogSubrole].contains(subrole) else { continue }
                let bounds = axFrame(window)
                guard bounds.width > 80, bounds.height > 50 else { continue }
                let title = axValue(window, kAXTitleAttribute) as? String ?? ""
                let minimized = axValue(window, kAXMinimizedAttribute) as? Bool ?? false
                // AX intentionally has no public window-number API. Match using pid,
                // title and bounds, consuming each CG window once (including duplicate titles).
                let match = candidates.enumerated().map { index, info -> (Int, Double) in
                    let rect = (info[kCGWindowBounds as String] as? [String: Any]).flatMap { CGRect(dictionaryRepresentation: $0 as CFDictionary) } ?? .zero
                    let delta = abs(rect.minX - bounds.minX) + abs(rect.minY - bounds.minY)
                        + abs(rect.width - bounds.width) + abs(rect.height - bounds.height)
                    let sameTitle = (info[kCGWindowName as String] as? String) == title
                    return (index, delta + (sameTitle ? 0 : 1000))
                }.min { $0.1 < $1.1 }
                let info: [String: Any]? = match.flatMap { $0.1 < 1200 ? candidates.remove(at: $0.0) : nil }
                let number = info?[kCGWindowNumber as String] as? UInt32
                let onScreen = info?[kCGWindowIsOnscreen as String] as? Bool ?? false
                if currentSpaceOnly && !onScreen && !minimized && !app.isHidden { continue }
                records.append(WindowRecord(
                    id: "\(app.pid):\(CFHash(window))", pid: app.pid, element: window,
                    title: title.isEmpty ? app.name : title, appName: app.name, icon: app.icon,
                    bounds: bounds, windowID: number, isMinimized: minimized, isHidden: app.isHidden
                ))
            }
        }
        let ranks = Dictionary(uniqueKeysWithValues: cgWindows.enumerated().compactMap { index, item -> (UInt32, Int)? in
            guard let number = item[kCGWindowNumber as String] as? UInt32 else { return nil }
            return (number, index)
        })
        return records.sorted {
            let a = $0.windowID.flatMap { ranks[$0] } ?? Int.max
            let b = $1.windowID.flatMap { ranks[$0] } ?? Int.max
            if a == b { return $0.id < $1.id }
            return a < b
        }
    }

    func markUsed(_ window: WindowRecord) {
        clock += 1
        recency[window.id] = clock
        windows.sort { (recency[$0.id] ?? 0) > (recency[$1.id] ?? 0) }
    }

    private func markFocused(pid: pid_t) {
        guard pid != ProcessInfo.processInfo.processIdentifier else { return }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.08)
        guard let value = axValue(app, kAXFocusedWindowAttribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return }
        let focused = value as! AXUIElement
        if let window = windows.first(where: { $0.pid == pid && $0.element.map { CFEqual($0, focused) } == true }),
           windows.first?.id != window.id { markUsed(window) }
    }

    private func updateObservers(pids: Set<pid_t>) {
        for pid in Array(observers.keys) where !pids.contains(pid) {
            if let observer = observers.removeValue(forKey: pid) {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
            }
        }
        for pid in pids where observers[pid] == nil {
            var observer: AXObserver?
            let callback: AXObserverCallback = { _, element, _, context in
                guard let context else { return }
                let catalog = Unmanaged<WindowCatalog>.fromOpaque(context).takeUnretainedValue()
                var pid: pid_t = 0
                AXUIElementGetPid(element, &pid)
                catalog.markFocused(pid: pid)
                catalog.refresh()
            }
            guard AXObserverCreate(pid, callback, &observer) == .success, let observer else { continue }
            let app = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(app, 0.08)
            for notification in [kAXFocusedWindowChangedNotification, kAXWindowCreatedNotification,
                                 kAXUIElementDestroyedNotification, kAXWindowMiniaturizedNotification,
                                 kAXWindowDeminiaturizedNotification] {
                AXObserverAddNotification(observer, app, notification as CFString, Unmanaged.passUnretained(self).toOpaque())
            }
            CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
            observers[pid] = observer
        }
    }

    func activate(_ window: WindowRecord, completion: @escaping (Bool) -> Void) {
        guard let element = window.element,
              let app = NSRunningApplication(processIdentifier: window.pid) else { completion(false); return }
        markUsed(window)
        queue.async {
            // Do not activate first: that can raise a different window in the same app.
            AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            let raised = AXUIElementPerformAction(element, kAXRaiseAction as CFString)
            DispatchQueue.main.async {
                app.unhide()
                let activated = app.activate(options: [])
                self.queue.async {
                    let application = AXUIElementCreateApplication(window.pid)
                    AXUIElementSetMessagingTimeout(application, 0.15)
                    AXUIElementSetAttributeValue(application, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
                    AXUIElementSetAttributeValue(application, kAXFocusedWindowAttribute as CFString, element)
                    let finalRaise = AXUIElementPerformAction(element, kAXRaiseAction as CFString)
                    DispatchQueue.main.async { completion(activated && (raised == .success || finalRaise == .success)) }
                }
            }
        }
    }

    func close(_ window: WindowRecord, completion: @escaping (Bool) -> Void) {
        guard let element = window.element else { completion(false); return }
        queue.async {
            var success = false
            if let button = axValue(element, kAXCloseButtonAttribute), CFGetTypeID(button) == AXUIElementGetTypeID() {
                success = AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString) == .success
            }
            DispatchQueue.main.async { completion(success); self.refresh() }
        }
    }
}
