import AppKit
import Testing
@testable import NotificationNannyCore

@Suite("Notification bar") @MainActor
struct NotificationBarTests {
    private func content(_ title: String, body: String = "body") -> BannerContent {
        BannerContent(appName: "Mail", title: title, body: body, appIcon: nil)
    }

    @Test func listsNewestFirst_andABannerStillUpOnlyOnce() {
        let store = NotificationBarStore()
        store.receive(bannerID: "a", content: content("first"), isCollapsedStack: false)
        store.receive(bannerID: "b", content: content("second"), isCollapsedStack: false)
        store.receive(bannerID: "a", content: content("first"), isCollapsedStack: false)
        #expect(store.items.map(\.content.title) == ["second", "first"])
    }

    @Test func aClearedBannerDoesNotComeBack() {
        let store = NotificationBarStore()
        store.receive(bannerID: "a", content: content("first"), isCollapsedStack: false)
        store.dismiss("a")
        store.receive(bannerID: "a", content: content("first"), isCollapsedStack: false)
        #expect(store.items.isEmpty)
    }

    @Test func aFullerReadingReplacesThePartialOne() {
        let store = NotificationBarStore()
        store.receive(bannerID: "a", content: content("first", body: ""), isCollapsedStack: false)
        store.receive(bannerID: "a", content: content("first", body: "whole text"), isCollapsedStack: false)
        #expect(store.items.map(\.content.body) == ["whole text"])
    }

    @Test func aStackAddsEachNewTopCard_butNotOneAlreadyListed() {
        let store = NotificationBarStore()
        store.receive(bannerID: "a", content: content("first"), isCollapsedStack: false)
        store.receive(bannerID: "stack", content: content("first"), isCollapsedStack: true)
        store.receive(bannerID: "stack", content: content("second"), isCollapsedStack: true)
        #expect(store.items.map(\.content.title) == ["second", "first"])
    }

    @Test func keepsNoMoreThanItsCapacity() {
        let store = NotificationBarStore()
        for i in 0...NotificationBarStore.capacity {
            store.receive(bannerID: "\(i)", content: content("\(i)"), isCollapsedStack: false)
        }
        #expect(store.items.count == NotificationBarStore.capacity)
        #expect(store.items.last?.content.title == "1")
    }

    @Test(arguments: [NCPanelSide.left, .center, .right])
    func staysInsideTheVisibleFrame(side: NCPanelSide) {
        // A second display left of the main one, with the Dock taking the bottom 70 points.
        let visible = NSRect(x: -1440, y: 70, width: 1440, height: 800)
        for count in [1, 3, 40] {
            let frame = NotificationBarLayout.frame(itemCount: count, in: visible, side: side)
            #expect(visible.contains(frame))
            #expect(frame.minY == visible.minY + NotificationBarLayout.margin)
        }
    }
}

@Suite("Notification bar privacy") @MainActor
struct NotificationBarPrivacyTests {
    /// The bar asks this per app, so a group's Blur Text setting applies to its cards.
    @Test func aGroupCanBlurItsAppWhileOthersStayReadable() {
        let name = "NotificationNannyTests_\(UUID().uuidString)"
        let settings = AppSettings(defaults: UserDefaults(suiteName: name)!,
                                   knownAppsFileURL: FileManager.default.temporaryDirectory.appendingPathComponent("\(name).json"))
        let group = settings.addGroup(name: "Private")
        settings.addApp("Mail", toGroup: group)
        settings.appGroups[0].bannerRedaction = .blur
        #expect(settings.effectiveBannerRedaction(for: "Mail"))
        #expect(!settings.effectiveBannerRedaction(for: "Slack"))
    }
}
