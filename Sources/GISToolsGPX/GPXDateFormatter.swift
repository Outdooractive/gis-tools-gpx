import Foundation

/// Shared ISO 8601 date formatting used by the GPX typed API.
enum GPXDateFormatter {

    // Apple documents ISO8601DateFormatter as thread-safe.
    private nonisolated(unsafe) static let internetFormatter = isoFormatter(withOptions: [.withInternetDateTime])
    private nonisolated(unsafe) static let fractionalFormatter = isoFormatter(withOptions: [.withInternetDateTime, .withFractionalSeconds])

    static func parse(_ string: String) -> Date? {
        if #available(watchOS 8, *) {
            styledParse(string)
        }
        else {
            cachedFormattersParse(string)
        }
    }

    /// Formats with milliseconds, rounded to nearest.
    ///
    /// Uses `ISO8601DateFormatter` on every platform because `Date.ISO8601FormatStyle`
    /// truncates to milliseconds instead of rounding.
    static func format(_ date: Date) -> String {
        fractionalFormatter.string(from: date)
    }

    // MARK: - Parse implementations (internal for testing)

    /// Parses with `Date.ISO8601FormatStyle`, keeping fractional seconds
    /// beyond milliseconds.
    @available(watchOS 8, *)
    static func styledParse(_ string: String) -> Date? {
        if let standard = try? Styles.standard.parse(string) {
            standard
        }
        else {
            try? Styles.fractional.parse(string)
        }
    }

    /// Parses with `ISO8601DateFormatter`, for watchOS 7.
    static func cachedFormattersParse(_ string: String) -> Date? {
        internetFormatter.date(from: string) ?? fractionalFormatter.date(from: string)
    }

    @available(watchOS 8, *)
    private enum Styles {
        static let standard = Date.ISO8601FormatStyle()
        static let fractional = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    }

    private static func isoFormatter(
        withOptions options: ISO8601DateFormatter.Options,
    ) -> ISO8601DateFormatter {
        let f = ISO8601DateFormatter()
        f.formatOptions = options
        return f
    }

}
