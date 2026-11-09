import AppKit
import ScreenCaptureKit

@MainActor
final class ThumbnailService {
    private(set) var images: [String: NSImage] = [:]
    private var task: Task<Void, Never>?
    var onImage: ((String, NSImage) -> Void)?

    func start(windows: [WindowRecord]) {
        stop()
        let ids = Set(windows.map(\.id))
        images = images.filter { ids.contains($0.key) }
        guard CGPreflightScreenCaptureAccess() else { images.removeAll(); return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                do {
                    let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false)
                    for record in windows {
                        try Task.checkCancellation()
                        guard !record.isMinimized, !record.isHidden,
                              let windowID = record.windowID,
                              let window = content.windows.first(where: { $0.windowID == windowID }) else { continue }
                        let config = SCStreamConfiguration()
                        let ratio = max(0.1, window.frame.width / max(1, window.frame.height))
                        config.width = max(1, Int(640 * min(1, ratio)))
                        config.height = max(1, Int(640 * min(1, 1 / ratio)))
                        config.showsCursor = false
                        config.ignoreShadowsSingleWindow = true
                        config.scalesToFit = true
                        let filter = SCContentFilter(desktopIndependentWindow: window)
                        do {
                            let cgImage = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
                            try Task.checkCancellation()
                            let image = NSImage(cgImage: cgImage, size: window.frame.size)
                            self.images[record.id] = image
                            self.onImage?(record.id, image)
                        } catch is CancellationError { return }
                        catch { /* A window may close or opt out of capture between frames. */ }
                    }
                } catch is CancellationError { return }
                catch { /* Permission may be revoked while the switcher is visible. */ }
                try? await Task.sleep(for: .milliseconds(900))
            }
        }
    }

    func stop() { task?.cancel(); task = nil }
}
