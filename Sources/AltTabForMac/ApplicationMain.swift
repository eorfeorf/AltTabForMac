import AppKit

@main
@MainActor
enum ApplicationMain {
    static func main() {
        let app = NSApplication.shared
        let controller = AppController()
        app.delegate = controller
        app.run()
        withExtendedLifetime(controller) {}
    }
}
