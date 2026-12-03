import AppKit
import SwiftUI

struct BarTabView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var repositioner: NotificationRepositioner

    private var screens: [NSScreen] { NSScreen.screens }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingsCard {
                SettingsToggleRow("Show a notification bar above the Dock", isOn: $settings.notificationBar)
                SettingsNote("Banners you receive stay in the bar until you close them. Closing one here doesn't clear it from macOS Notification Center. Notifications that show no banner aren't listed, and the bar empties when NotificationNanny quits.")
            }
            if settings.notificationBar {
                SettingsCard {
                    SettingsCardHeader(titleKey: "Position") {
                        DisplayPicker(selection: display, resolved: chosenScreen, zeroLabelKey: "Main display")
                            .controlSize(.small).fixedSize()
                    }
                    NannySegmentedPicker(selection: $settings.notificationBarSide, options: [
                        .init(value: .left, titleKey: "Left"),
                        .init(value: .center, titleKey: "Center"),
                        .init(value: .right, titleKey: "Right")
                    ])
                }
                Button { repositioner.sendTestNotification(groupID: nil) } label: {
                    LocalizedText("Send Test Notification").frame(maxWidth: .infinity)
                }
                .buttonStyle(.nannyProminent).controlSize(.regular)
            }
        }
    }

    private var chosenScreen: NSScreen? {
        screens.first { $0.stableDisplayKey == settings.notificationBarDisplayKey }
    }

    /// The picker works with display numbers; what is saved is the key that outlives them.
    private var display: Binding<CGDirectDisplayID> {
        Binding(
            get: {
                if settings.notificationBarDisplayKey.isEmpty { return 0 }
                return chosenScreen?.displayID ?? .max
            },
            set: { id in
                settings.notificationBarDisplayKey = screens.first { $0.displayID == id }?.stableDisplayKey ?? ""
            })
    }
}
