import Foundation

/// Shared ISO 8601 date formatting used by the GPX typed API.
enum GPXDateFormatter {

    private nonisolated(unsafe) static let internetFormatter = isoFormatter(withOptions: [.withInternetDateTime])
    private nonisolated(unsafe) static let fractionalFormatter = isoFormatter(withOptions: [.withInternetDateTime, .withFractionalSeconds])

    static func parse(_ string: String) -> Date? {
        if #available(watchOS 8, *) {
            styledParse(string)
        } else {
            cachedFormattersParse(string)
        }
    }

    static func format(_ date: Date) -> String {
        if #available(watchOS 8, *) {
            Date.ISO8601FormatStyle(includingFractionalSeconds: true).format(date)
        } else {
            fractionalFormatter.string(from: date)
        }
    }

    @available(watchOS 8, *)
    private static func styledParse(_ string: String) -> Date? {
        if let standard = try? Date.ISO8601FormatStyle().parse(string) {
            standard
        } else {
            try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(string)
        }
    }

    private static func cachedFormattersParse(_ string: String) -> Date? {
        internetFormatter.date(from: string) ?? fractionalFormatter.date(from: string)
    }

    private static func isoFormatter(
        withOptions options: ISO8601DateFormatter.Options,
    ) -> ISO8601DateFormatter {
        let f = ISO8601DateFormatter()
        f.formatOptions = options
        return f
    }

}
