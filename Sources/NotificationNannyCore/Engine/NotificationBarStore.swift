import Foundation

/// A notification kept in the bar after its banner has gone.
struct NotificationBarItem: Identifiable, Equatable {
    /// The banner's identifier; a collapsed stack adds its text, as new cards reuse its identifier.
    let id: String
    let bannerID: String
    let isCollapsedStack: Bool
    var content: BannerContent
    let receivedAt: Date
}

/// Notifications seen as banners and not yet cleared from the bar, newest first.
/// Held in memory only, so notification text is never written to disk.
@MainActor
final class NotificationBarStore: ObservableObject {
    static let capacity = 50
    private static let rememberedLimit = 500

    @Published private(set) var items: [NotificationBarItem] = []

    /// Keys already taken, so a banner still up doesn't come back after being cleared.
    private var remembered: [String] = []
    private var rememberedKeys: Set<String> = []

    func receive(bannerID: String, content: BannerContent, isCollapsedStack: Bool, at date: Date = Date()) {
        let key = isCollapsedStack
            ? "\(bannerID)|\(content.title)|\(content.subtitle)|\(content.body)"
            : bannerID
        if let index = items.firstIndex(where: { $0.id == key }) {
            // A first reading can come before the whole text is there.
            if items[index].content != content { items[index].content = content }
            return
        }
        guard !rememberedKeys.contains(key) else { return }
        // The top card of a stack is a notification the bar may hold under its own identifier.
        if isCollapsedStack, items.contains(where: { Self.sameText($0.content, content) }) { return }
        remember(key)
        items.insert(NotificationBarItem(id: key, bannerID: bannerID, isCollapsedStack: isCollapsedStack,
                                         content: content, receivedAt: date), at: 0)
        if items.count > Self.capacity { items.removeLast(items.count - Self.capacity) }
    }

    func dismiss(_ id: String) {
        items.removeAll { $0.id == id }
    }

    func dismissAll() {
        guard !items.isEmpty else { return }
        items.removeAll()
    }

    private func remember(_ key: String) {
        remembered.append(key)
        rememberedKeys.insert(key)
        if remembered.count > Self.rememberedLimit {
            rememberedKeys.remove(remembered.removeFirst())
        }
    }

    private static func sameText(_ a: BannerContent, _ b: BannerContent) -> Bool {
        a.appName == b.appName && a.title == b.title && a.subtitle == b.subtitle && a.body == b.body
    }
}
