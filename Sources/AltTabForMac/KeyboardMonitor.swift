import AppKit
import SwitcherCore

@MainActor
final class KeyboardMonitor {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var router = ShortcutRouter()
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
    var isRunning: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    func start() -> Bool {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true); return isRunning }
        let mask = [CGEventType.keyDown, .keyUp, .flagsChanged].reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(context).takeUnretainedValue()
            return monitor.process(type: type, event: event)
        }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                         options: .defaultTap, eventsOfInterest: mask, callback: callback,
                                         userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.tap = tap
        self.source = source
        return true
    }

    func cancelSession() { router.cancel() }

    func stop() {
        router.cancel()
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
    }

    // Kept separate from tap installation so tests can exercise filtering with
    // in-memory events, without posting keystrokes to the user's desktop.
    func process(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            router.cancel()
            DispatchQueue.main.async { self.onInterruption?() }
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
        if let action { DispatchQueue.main.async { self.onCommand?(action) } }
        return consume ? nil : Unmanaged.passUnretained(event)
    }
}
