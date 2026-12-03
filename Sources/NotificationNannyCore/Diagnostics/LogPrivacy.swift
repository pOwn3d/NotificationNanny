import Foundation

/// Logs text lengths for privacy; lab runs of debug builds retain text for their checks.
enum LogPrivacy {
    #if DEBUG
    static let showsText = ProcessInfo.processInfo.environment["NN_LAB"] == "1"
    #else
    // No environment variable may make an installed build log notification text.
    static let showsText = false
    #endif

    /// `"the text"` in a lab run, `<42 chars>` otherwise.
    static func describe(_ text: String) -> String {
        guard showsText else { return "<\(text.count) chars>" }
        return "\"\(text.prefix(50).replacingOccurrences(of: "\n", with: "⏎"))\""
    }
}
