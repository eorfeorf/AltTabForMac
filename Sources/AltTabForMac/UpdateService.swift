import AppKit
import Sparkle

@MainActor
final class UpdateService {
    private let controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)

    func start(checkOnLaunch: Bool = true) {
        controller.startUpdater()
        // Check on launch as well as on Sparkle's daily schedule. Sparkle decides
        // when to install and relaunch; we never replace a running bundle ourselves.
        if checkOnLaunch && controller.updater.automaticallyChecksForUpdates {
            controller.updater.checkForUpdatesInBackground()
        }
    }

    var canCheckForUpdates: Bool { controller.updater.canCheckForUpdates }
    var automaticallyChecksForUpdates: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }
    var automaticallyDownloadsUpdates: Bool {
        get { controller.updater.automaticallyDownloadsUpdates }
        set { controller.updater.automaticallyDownloadsUpdates = newValue }
    }
    func checkForUpdates() { controller.checkForUpdates(nil) }
}
