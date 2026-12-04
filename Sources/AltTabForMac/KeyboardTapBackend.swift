import AppKit

@MainActor
protocol KeyboardTapBackend: AnyObject {
    var isValid: Bool { get }
    var isEnabled: Bool { get }
    var eventMask: CGEventMask? { get }
    func enable()
    func stop()
}

@MainActor
final class NativeKeyboardTap: KeyboardTapBackend {
    static let requiredMask = [CGEventType.keyDown, .keyUp, .flagsChanged].reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
    private let port: CFMachPort
    private let source: CFRunLoopSource
    private let tapID: UInt32?
    var isValid: Bool { CFMachPortIsValid(port) }
    var isEnabled: Bool { isValid && CGEvent.tapIsEnabled(tap: port) }
    var eventMask: CGEventMask? {
        guard let tapID else { return nil }
        return Self.ownTaps().first { $0.eventTapID == tapID }?.eventsOfInterest
    }

    init?(callback: CGEventTapCallBack, context: UnsafeMutableRawPointer) {
        let previous = Set(Self.ownTaps().map(\.eventTapID))
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                          options: .defaultTap, eventsOfInterest: Self.requiredMask,
                                          callback: callback, userInfo: context) else { return nil }
        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0) else {
            CFMachPortInvalidate(port)
            return nil
        }
        self.port = port
        self.source = source
        tapID = Self.ownTaps().first { !previous.contains($0.eventTapID) && $0.tapPoint == .cgSessionEventTap }?.eventTapID
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        enable()
    }

    func enable() { if isValid { CGEvent.tapEnable(tap: port, enable: true) } }
    func stop() {
        // Invalidate the port before removing its run-loop source.
        CFMachPortInvalidate(port)
        CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
    }

    private static func ownTaps() -> [CGEventTapInformation] {
        var count: UInt32 = 0
        guard CGGetEventTapList(0, nil, &count) == .success, count > 0 else { return [] }
        var entries = Array(repeating: CGEventTapInformation(), count: Int(count))
        guard CGGetEventTapList(count, &entries, &count) == .success else { return [] }
        return entries.prefix(Int(count)).filter { $0.tappingProcess == ProcessInfo.processInfo.processIdentifier }
    }
}
