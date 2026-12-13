import AppKit
import Combine
import SwiftUI

/// Where and how the bar shows, read from Settings at each refresh.
struct NotificationBarOptions: Equatable {
    /// Stable key of the chosen display; empty for the main one.
    var displayKey: String
    var side: NCPanelSide
}

enum NotificationBarLayout {
    static let cardWidth: CGFloat = 280
    static let cardHeight: CGFloat = 76
    static let spacing: CGFloat = 8
    static let padding: CGFloat = 8
    static let clearWidth: CGFloat = 76
    /// Gap to the Dock and the screen edges.
    static let margin: CGFloat = 8

    /// `visible` is the screen's visible frame, which already leaves out the Dock.
    static func frame(itemCount: Int, in visible: NSRect, side: NCPanelSide) -> NSRect {
        let count = CGFloat(max(itemCount, 1))
        let wanted = padding * 2 + count * (cardWidth + spacing) + clearWidth
        let width = min(wanted, visible.width - margin * 2)
        let x: CGFloat
        switch side {
        case .left: x = visible.minX + margin
        case .center: x = visible.midX - width / 2
        case .right: x = visible.maxX - margin - width
        }
        return NSRect(x: x.rounded(), y: visible.minY + margin, width: width, height: cardHeight + padding * 2)
    }
}

/// A floating panel above the Dock listing the notifications in `store`.
@MainActor
final class NotificationBarController {
    let store = NotificationBarStore()
    /// Nil hides the bar: turned off, or paused.
    var options: () -> NotificationBarOptions? = { nil }
    /// Whether to blur the text of an app's notifications; asked as each card is drawn.
    var redacts: (String) -> Bool = { _ in false }
    var onClose: (NotificationBarItem) -> Void = { _ in }
    /// False when there was nothing to open, so the notification stays listed.
    var onOpen: (NotificationBarItem) -> Bool = { _ in false }

    private var panel: NSPanel?
    private var hosting: BarHostingView<NotificationBarView>?
    private var cancellables = Set<AnyCancellable>()

    init() {
        store.$items
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refresh() }
            .store(in: &cancellables)
    }

    func refresh() {
        guard !store.items.isEmpty, let options = options(),
              let screen = NSScreen.screens.first(where: { $0.stableDisplayKey == options.displayKey })
                ?? NSScreen.screens.first else {
            panel?.orderOut(nil)
            return
        }
        let panel = self.panel ?? makePanel()
        // Set on every refresh so a changed Blur Text setting is drawn; the scroll position stays.
        let view = NotificationBarView(
            store: store, redacts: redacts,
            close: { [weak self] item in self?.close(item) },
            open: { [weak self] item in self?.open(item) },
            clearAll: { [weak self] in self?.clearAll() })
        if let hosting {
            hosting.rootView = view
        } else {
            let hosting = BarHostingView(rootView: view)
            panel.contentView = hosting
            self.hosting = hosting
        }
        let frame = NotificationBarLayout.frame(itemCount: store.items.count, in: screen.visibleFrame,
                                                side: options.side)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private func close(_ item: NotificationBarItem) {
        store.dismiss(item.id)
        onClose(item)
    }

    private func open(_ item: NotificationBarItem) {
        if onOpen(item) { store.dismiss(item.id) }
    }

    private func clearAll() {
        let items = store.items
        store.dismissAll()
        items.forEach(onClose)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        self.panel = panel
        return panel
    }
}

/// The app is never the active one, so the first click has to count.
private final class BarHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
