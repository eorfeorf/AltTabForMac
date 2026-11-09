import AppKit

/// Deterministic, non-personal fixtures used only with the explicit --demo flag.
enum DemoWindows {
    static func make() -> (windows: [WindowRecord], images: [String: NSImage]) {
        let specs: [(String, String, String, NSColor)] = [
            ("Safari", "Explore the world — Safari", "safari", .systemBlue),
            ("Finder", "Projects", "folder", .systemCyan),
            ("Visual Studio Code", "WindowSwitcher.swift — AltTabForMac", "chevron.left.forwardslash.chevron.right", .systemBlue),
            ("Terminal", "alttab — zsh", "terminal", .systemGreen),
            ("Notes", "A little more focus", "note.text", .systemYellow)
        ]
        var windows: [WindowRecord] = []
        var images: [String: NSImage] = [:]
        for (index, spec) in specs.enumerated() {
            let id = "demo-\(index)"
            let icon = NSImage(systemSymbolName: spec.2, accessibilityDescription: spec.0)
            windows.append(WindowRecord(id: id, pid: 0, element: nil, title: spec.1, appName: spec.0,
                                        icon: icon, bounds: CGRect(x: 0, y: 0, width: 800, height: 500), windowID: nil,
                                        isMinimized: false, isHidden: false))
            images[id] = preview(index: index, color: spec.3)
        }
        return (windows, images)
    }

    private static func preview(index: Int, color: NSColor) -> NSImage {
        NSImage(size: NSSize(width: 800, height: 500), flipped: true) { rect in
            let dark = index == 2 || index == 3
            (dark ? NSColor(srgbRed: 0.10, green: 0.12, blue: 0.16, alpha: 1) : NSColor(srgbRed: 0.97, green: 0.97, blue: 0.98, alpha: 1)).setFill()
            rect.fill()
            (dark ? NSColor.white : NSColor.black).withAlphaComponent(0.06).setFill()
            NSRect(x: 0, y: 0, width: 800, height: 42).fill()
            for (i, color) in [NSColor.systemRed, .systemYellow, .systemGreen].enumerated() {
                color.setFill()
                NSBezierPath(ovalIn: NSRect(x: 14 + i * 20, y: 16, width: 11, height: 11)).fill()
            }
            func text(_ string: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ tint: NSColor) {
                (string as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: size, weight: .regular), .foregroundColor: tint])
            }
            switch index {
            case 0:
                NSColor(srgbRed: 0.10, green: 0.32, blue: 0.40, alpha: 1).setFill()
                NSRect(x: 0, y: 42, width: 800, height: 458).fill()
                NSColor(srgbRed: 0.22, green: 0.50, blue: 0.49, alpha: 1).setFill()
                let hill = NSBezierPath()
                hill.move(to: NSPoint(x: 0, y: 500)); hill.line(to: NSPoint(x: 0, y: 350))
                hill.curve(to: NSPoint(x: 800, y: 230), controlPoint1: NSPoint(x: 230, y: 120), controlPoint2: NSPoint(x: 500, y: 420))
                hill.line(to: NSPoint(x: 800, y: 500)); hill.close(); hill.fill()
                text("Find your next adventure.", 62, 164, 34, .white)
                text("A new perspective is a window away.", 64, 222, 17, .white.withAlphaComponent(0.8))
            case 1:
                NSColor(srgbRed: 0.89, green: 0.91, blue: 0.94, alpha: 1).setFill()
                NSRect(x: 0, y: 42, width: 170, height: 458).fill()
                for (i, title) in ["Favorites", "Recents", "Desktop", "Documents", "Downloads"].enumerated() {
                    text(title, 25, CGFloat(76 + i * 42), 15, .darkGray)
                }
                for i in 0..<6 {
                    let x = CGFloat(210 + (i % 3) * 190)
                    let y = CGFloat(100 + (i / 3) * 180)
                    NSColor.systemBlue.withAlphaComponent(0.7).setFill()
                    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: 100, height: 76), xRadius: 8, yRadius: 8).fill()
                    text(["AltTabForMac", "Design", "Documents", "Projects", "Resources", "Archive"][i], x - 2, y + 92, 12, .darkGray)
                }
            case 2:
                let lines = ["import AppKit", "import SwitcherCore", "", "final class WindowSwitcher {", "    let shortcut = \"Alt + Tab\"", "", "    func selectNextWindow() {", "        session.step(1)", "        overlay.select(session.index)", "    }", "}"]
                for (i, line) in lines.enumerated() {
                    text(String(i + 1), 20, CGFloat(74 + i * 30), 17, .gray)
                    text(line, 72, CGFloat(74 + i * 30), 17, i == 0 || i == 1 ? .systemPurple : .systemCyan)
                }
            case 3:
                text("~/Projects/AltTabForMac", 26, 74, 20, .white)
                text("❯ swift test", 26, 122, 20, .systemGreen)
                text("Build complete!", 26, 172, 18, .lightGray)
                text("All tests passed.", 26, 220, 18, .systemGreen)
                text("❯ _", 26, 284, 20, .white)
            default:
                NSColor(srgbRed: 0.98, green: 0.96, blue: 0.88, alpha: 1).setFill()
                NSRect(x: 0, y: 42, width: 800, height: 458).fill()
                text("A little more focus", 52, 94, 29, .darkGray)
                for (i, line) in ["One window at a time.", "", "✓ Keep the keyboard close", "✓ Make space for good ideas", "○ Build something useful"].enumerated() {
                    text(line, 55, CGFloat(162 + i * 43), 19, .darkGray)
                }
            }
            return true
        }
    }
}
