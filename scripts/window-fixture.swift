// Disposable windows for the opt-in native integration test. No user documents.
import AppKit

final class FixtureDelegate: NSObject, NSApplicationDelegate {
    var windows: [NSWindow] = []
    func applicationDidFinishLaunching(_ notification: Notification) {
        for (index, name) in ["AltTabForMac QA A", "AltTabForMac QA B"].enumerated() {
            let window = NSWindow(contentRect: NSRect(x: 160 + index * 70, y: 160 + index * 60, width: 420, height: 280),
                                  styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = name
            window.isReleasedWhenClosed = false
            let label = NSTextField(labelWithString: name)
            label.frame = NSRect(x: 30, y: 120, width: 360, height: 30)
            window.contentView?.addSubview(label)
            window.makeKeyAndOrderFront(nil)
            windows.append(window)
        }
        NSApp.activate(ignoringOtherApps: true)
    }
}
let fixtureApp = NSApplication.shared
fixtureApp.setActivationPolicy(.regular)
let fixtureDelegate = FixtureDelegate()
fixtureApp.delegate = fixtureDelegate
fixtureApp.run()
