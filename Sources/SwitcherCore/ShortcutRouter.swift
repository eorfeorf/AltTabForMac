public enum SwitcherCommand: Equatable {
    case begin(backwards: Bool, sticky: Bool)
    case step(Int)
    case row(Int)
    case first, last, commit, cancel, releaseAlt, close
}

/// Tracks captured key-downs so their matching key-ups never leak to the active app.
public struct ShortcutRouter {
    public private(set) var active = false
    private var sticky = false
    private var swallowed: Set<UInt16> = []

    public init() {}

    public mutating func keyDown(code: UInt16, alt: Bool, shift: Bool, control: Bool, command: Bool,
                                 enabled: Bool) -> (consume: Bool, action: SwitcherCommand?) {
        if code == 48, !command, enabled, alt || active {
            swallowed.insert(code)
            if active { return (true, .step(shift ? -1 : 1)) }
            active = true
            sticky = control
            return (true, .begin(backwards: shift, sticky: control))
        }
        guard active else { return (false, nil) }
        if command && code == 48 {
            active = false
            return (false, .cancel) // Hand Command+Tab back to macOS.
        }
        let action: SwitcherCommand?
        switch code {
        case 53: action = .cancel; active = false
        case 36, 76: action = .commit; active = false
        case 123: action = .step(-1)
        case 124: action = .step(1)
        case 125: action = .row(1)
        case 126: action = .row(-1)
        case 115: action = .first
        case 119: action = .last
        case 118: action = .close // F4, only while the switcher is open.
        default: action = nil
        }
        if let action { swallowed.insert(code); return (true, action) }
        // A fixed-open switcher must not type into the window underneath it.
        swallowed.insert(code)
        return (true, nil)
    }

    public mutating func keyUp(code: UInt16) -> Bool { swallowed.remove(code) != nil }

    public mutating func flagsChanged(alt: Bool) -> SwitcherCommand? {
        guard active, !alt, !sticky else { return nil }
        active = false
        return .releaseAlt
    }

    public mutating func cancel() { active = false; sticky = false }
}
