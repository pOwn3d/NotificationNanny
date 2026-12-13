import SwiftUI

struct NotificationBarView: View {
    @ObservedObject var store: NotificationBarStore
    let redacts: (String) -> Bool
    let close: (NotificationBarItem) -> Void
    let open: (NotificationBarItem) -> Void
    let clearAll: () -> Void

    var body: some View {
        HStack(spacing: NotificationBarLayout.spacing) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: NotificationBarLayout.spacing) {
                    ForEach(store.items) { item in
                        NotificationBarCard(item: item, redact: redacts(item.content.appName),
                                            close: { close(item) }, open: { open(item) })
                    }
                }
            }
            Button(action: clearAll) {
                LocalizedText("Clear All")
                    .font(.caption.weight(.medium))
                    .multilineTextAlignment(.center)
                    .frame(width: NotificationBarLayout.clearWidth - NotificationBarLayout.spacing,
                           height: NotificationBarLayout.cardHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(NotificationBarLayout.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}

private struct NotificationBarCard: View {
    let item: NotificationBarItem
    let redact: Bool
    let close: () -> Void
    let open: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: open) {
                HStack(alignment: .top, spacing: 8) {
                    if let icon = item.content.appIcon {
                        Image(nsImage: icon).resizable().frame(width: 28, height: 28)
                    } else {
                        Image(systemName: "app.badge").font(.title2).frame(width: 28, height: 28)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(item.content.appName) · \(item.receivedAt.formatted(date: .omitted, time: .shortened))")
                            .font(.caption2).foregroundStyle(.secondary)
                        Text(item.content.title)
                            .font(.caption.weight(.semibold))
                            .blur(radius: redact ? 5 : 0)
                        Text([item.content.subtitle, item.content.body].filter { !$0.isEmpty }.joined(separator: " — "))
                            .font(.caption)
                            .lineLimit(2)
                            .blur(radius: redact ? 5 : 0)
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Leaves room for the close button.
                    .padding(.trailing, 14)
                }
                .padding(8)
                .frame(width: NotificationBarLayout.cardWidth, height: NotificationBarLayout.cardHeight,
                       alignment: .topLeading)
                .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: close) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .padding(5)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(LocalizationManager.shared.string("Close")))
        }
    }
}
