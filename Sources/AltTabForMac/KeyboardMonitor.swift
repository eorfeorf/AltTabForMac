import AppKit
import SwitcherCore

@MainActor
final class KeyboardMonitor {
    typealias TapFactory = (CGEventTapCallBack, UnsafeMutableRawPointer) -> KeyboardTapBackend?
    private var tap: KeyboardTapBackend?
    private let makeTap: TapFactory
    private var router = ShortcutRouter()
    private(set) var lastError: String?
    private(set) var recoveryCount = 0
    private(set) var receivedShortcutCount = 0
    var enabled = true
    var replaceCommandTab: Bool {
        get { router.replaceCommandTab }
        set {
            guard newValue != router.replaceCommandTab else { return }
            router.cancel()
            router.replaceCommandTab = newValue
        }
    }
    var onCommand: ((SwitcherCommand) -> Void)?
    var onInterruption: (() -> Void)?
    var eventMask: CGEventMask? { tap?.eventMask }
    var isRunning: Bool {
        guard let tap, tap.isValid, tap.isEnabled else { return false }
        return tap.eventMask.map { $0 & NativeKeyboardTap.requiredMask == NativeKeyboardTap.requiredMask } ?? true
    }

    init(makeTap: TapFactory? = nil) {
        self.makeTap = makeTap ?? { NativeKeyboardTap(callback: $0, context: $1) }
    }

    func start() -> Bool {
        if let tap, tap.isValid {
            tap.enable()
            if isRunning { lastError = nil; return true }
        }
        // A non-nil handle can still be dead, disabled, or missing keyboard
        // events. Reusing it forever previously left shortcuts unresponsive.
        if tap != nil { recoveryCount += 1 }
        router.cancel()
        tap?.stop()
        tap = nil
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(context).takeUnretainedValue()
            return monitor.process(type: type, event: event)
        }
        guard let tap = makeTap(callback, Unmanaged.passUnretained(self).toOpaque()) else {
            lastError = "eventTapCreationDenied"
            return false
        }
        self.tap = tap
        guard isRunning else {
            lastError = tap.eventMask.map { $0 & NativeKeyboardTap.requiredMask != NativeKeyboardTap.requiredMask } == true
                ? "keyboardEventsNotGranted" : "eventTapNotEnabled"
            tap.stop()
            self.tap = nil
            return false
        }
        lastError = nil
        return true
    }

    func cancelSession() { router.cancel() }

    func stop() {
        router = ShortcutRouter(replaceCommandTab: router.replaceCommandTab)
        tap?.stop()
        tap = nil
    }

    @discardableResult
    func reconnect() -> Bool {
        recoveryCount += 1
        stop()
        return start()
    }

    func openManually() {
        router.cancel()
        let action = router.keyDown(code: 48, alt: true, shift: false, control: true, command: false, enabled: true).action
        if let action { onCommand?(action) }
    }

    // Kept separate from tap installation so tests can exercise filtering with
    // in-memory events, without posting keystrokes to the user's desktop.
    func process(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            tap?.enable()
            router.cancel()
            DispatchQueue.main.async {
                self.onInterruption?()
                if !self.isRunning { _ = self.reconnect() }
            }
            return Unmanaged.passUnretained(event)
        }
        let code = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        var action: SwitcherCommand?
        var consume = false
        switch type {
        case .keyDown:
            let result = router.keyDown(code: code, alt: event.flags.contains(.maskAlternate),
                                        shift: event.flags.contains(.maskShift), control: event.flags.contains(.maskControl),
                                        command: event.flags.contains(.maskCommand), enabled: enabled)
            action = result.action
            consume = result.consume
        case .keyUp: consume = router.keyUp(code: code)
        case .flagsChanged:
            action = router.flagsChanged(alt: event.flags.contains(.maskAlternate), command: event.flags.contains(.maskCommand))
        default: break
        }
        // Return from the event tap promptly. AX queries, screen capture and view
        // construction must never block the OS keyboard callback.
        if let action {
            if case .begin = action { receivedShortcutCount += 1 }
            DispatchQueue.main.async { self.onCommand?(action) }
        }
        return consume ? nil : Unmanaged.passUnretained(event)
    }
}
