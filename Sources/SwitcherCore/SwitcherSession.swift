/// The switcher's keyboard state is independent of AppKit and OS permissions.
public struct SwitcherSession {
    public private(set) var count = 0
    public private(set) var selectedIndex = 0
    public private(set) var isActive = false
    public private(set) var isSticky = false

    public init() {}

    public mutating func begin(count: Int, backwards: Bool = false, sticky: Bool = false) {
        self.count = max(0, count)
        isActive = self.count > 0
        isSticky = sticky
        selectedIndex = self.count > 1 ? (backwards ? self.count - 1 : 1) : 0
    }

    public mutating func step(_ delta: Int) {
        guard isActive, count > 0 else { return }
        selectedIndex = ((selectedIndex + delta) % count + count) % count
    }

    public mutating func select(_ index: Int) {
        guard isActive, (0..<count).contains(index) else { return }
        selectedIndex = index
    }

    public mutating func moveRow(_ delta: Int, columns: Int) {
        guard isActive, columns > 0 else { return }
        let rows = (count + columns - 1) / columns
        let row = selectedIndex / columns
        let col = selectedIndex % columns
        let nextRow = ((row + delta) % rows + rows) % rows
        selectedIndex = min(nextRow * columns + col, count - 1)
    }

    public mutating func removeSelected() {
        guard isActive else { return }
        count -= 1
        selectedIndex = max(0, min(selectedIndex, count - 1))
        if count == 0 { cancel() }
    }

    public mutating func makeSticky() { isSticky = true }

    /// Returns the committed index only for a non-sticky session.
    public mutating func releaseModifier() -> Int? {
        guard isActive, !isSticky else { return nil }
        return commit()
    }

    public mutating func commit() -> Int? {
        guard isActive else { return nil }
        let index = selectedIndex
        cancel()
        return index
    }

    public mutating func cancel() {
        isActive = false
        isSticky = false
    }
}

public struct SwitcherLayout {
    public let columns: Int
    public let tileWidth: Double
    public let tileHeight: Double
    public let visibleRows: Int
    public let totalRows: Int
    public let width: Double
    public let height: Double

    public init(count: Int, screenWidth: Double, screenHeight: Double) {
        let availableWidth = max(160, screenWidth - 96)
        let availableHeight = max(120, screenHeight - 120)
        columns = max(1, min(max(1, count), Int((availableWidth - 36) / 272)))
        tileWidth = min(296, (availableWidth - 36 - Double(columns - 1) * 12) / Double(columns))
        tileHeight = tileWidth * 0.625 + 42
        totalRows = max(1, (max(1, count) + columns - 1) / columns)
        visibleRows = min(totalRows, max(1, Int((availableHeight - 36) / (tileHeight + 12))))
        width = Double(columns) * tileWidth + Double(columns - 1) * 12 + 36
        height = min(availableHeight, Double(visibleRows) * tileHeight + Double(visibleRows - 1) * 12 + 36)
    }
}
