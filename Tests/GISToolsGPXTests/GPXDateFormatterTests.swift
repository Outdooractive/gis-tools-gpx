import Foundation
@testable import GISTools
@testable import GISToolsGPX
import Testing

struct GPXDateFormatterTests {

    enum Parser: String, CaseIterable {
        case cachedFormatters
        case formatStyle

        func parse(_ string: String) -> Date? {
            switch self {
            case .cachedFormatters:
                GPXDateFormatter.cachedFormattersParse(string)
            case .formatStyle:
                if #available(watchOS 8, *) {
                    GPXDateFormatter.styledParse(string)
                }
                else {
                    nil
                }
            }
        }
    }

    private static let tolerance: TimeInterval = 1e-6

    // MARK: - Parse

    @Test(arguments: Parser.allCases, [
        ("2024-01-15T07:00:00Z", 1_705_302_000.0),
        ("2024-01-15T07:00:05.000Z", 1_705_302_005.0),
        ("2024-01-15T07:00:10.123Z", 1_705_302_010.123),
        ("2024-01-15T07:00:15+02:00", 1_705_294_815.0),
        ("2024-01-15T07:00:15.5-05:30", 1_705_321_815.5),
    ])
    func parsesValidTimes(parser: Parser, tuple: (string: String, secondsSince1970: TimeInterval)) throws {
        let parsedDate = try #require(parser.parse(tuple.string))
        let accuracy = parsedDate.timeIntervalSince1970 - tuple.secondsSince1970
        #expect(abs(accuracy) < Self.tolerance)
    }

    /// Not included: ISO8601FormatStyle accepts an hour of 25 and rolls it
    /// into the next day, while ISO8601DateFormatter rejects it.
    @Test(arguments: Parser.allCases, [
        "",
        "garbage",
        "2024-01-15",
        "2024-01-15T07:00:00",
        "2024-01-15t07:00:00z",
        "2024-13-01T07:00:00Z",
    ])
    func rejectsInvalidTimes(parser: Parser, string: String) {
        #expect(parser.parse(string) == nil)
    }

    @Test
    func parsersAgreeOnMilliseconds() throws {
        for millisecond in 0 ..< 1000 {
            let string = String(format: "2024-01-15T07:00:10.%03dZ", millisecond)
            let styled = try #require(Parser.formatStyle.parse(string))
            let cached = try #require(Parser.cachedFormatters.parse(string))
            let accuracy = styled.timeIntervalSince(cached)
            #expect(abs(accuracy) < Self.tolerance, "\(string)")
        }
    }

    /// The parsers differ past milliseconds: `ISO8601FormatStyle` keeps
    /// microseconds, and `ISO8601DateFormatter` truncates to milliseconds.
    @Test
    func parsersDifferBeyondMilliseconds() throws {
        let string = "2024-01-15T07:00:10.123456Z"
        let styled = try #require(Parser.formatStyle.parse(string))
        let styledAccuracy = styled.timeIntervalSince1970 - 1_705_302_010.123456
        let cached = try #require(Parser.cachedFormatters.parse(string))
        let cachedAccuracy = cached.timeIntervalSince1970 - 1_705_302_010.123
        #expect(abs(styledAccuracy) < Self.tolerance)
        #expect(abs(cachedAccuracy) < Self.tolerance)
    }

    // MARK: - Format

    @Test(arguments: [
        (1_705_302_000.0, "2024-01-15T07:00:00.000Z"),
        (1_705_302_010.123, "2024-01-15T07:00:10.123Z"),
        // Rounds to the nearest millisecond; ISO8601FormatStyle would truncate.
        (1_705_302_010.9996, "2024-01-15T07:00:11.000Z"),
    ])
    func formatsWithMilliseconds(secondsSince1970: TimeInterval, expected: String) {
        let date = Date(timeIntervalSince1970: secondsSince1970)
        let formatted = GPXDateFormatter.format(date)
        #expect(formatted == expected)
    }

    @Test(arguments: Parser.allCases)
    func roundTripsWithMillisecond(parser: Parser) throws {
        for millisecond in 0 ..< 1000 {
            let dateString = String(format: "2024-01-15T07:00:10.%03dZ", millisecond)
            let parsedDate = try #require(parser.parse(dateString))
            let formatted = GPXDateFormatter.format(parsedDate)
            #expect(formatted == dateString)
        }
    }

    @Test(arguments: Parser.allCases, [
        ("2024-01-15T07:00:00Z", "2024-01-15T07:00:00.000Z"),
        ("2024-01-15T07:00:15+02:00", "2024-01-15T05:00:15.000Z"),
    ])
    func formatWritesMillisecondsInUTC(parser: Parser, tuple: (input: String, output: String)) throws {
        let date = try #require(parser.parse(tuple.input))
        let formatted = GPXDateFormatter.format(date)
        #expect(formatted == tuple.output)
    }

    // MARK: - Reading GPX

    @Test
    func readsMixedTimeFormats() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx xmlns="http://www.topografix.com/GPX/1/1" version="1.1" creator="GISToolsGPX test">
          <wpt lat="52.5186" lon="13.3761"><time>2024-01-15T07:00:10.123Z</time></wpt>
          <trk>
            <trkseg>
              <trkpt lat="52.5186" lon="13.3761"><time>2024-01-15T07:00:00Z</time></trkpt>
              <trkpt lat="52.5190" lon="13.3770"><time>2024-01-15T07:00:05.000Z</time></trkpt>
              <trkpt lat="52.5195" lon="13.3780"><time>2024-01-15T07:00:10.123Z</time></trkpt>
              <trkpt lat="52.5200" lon="13.3790"><time>2024-01-15T07:00:15+02:00</time></trkpt>
              <trkpt lat="52.5205" lon="13.3800"><time>abcdefg</time></trkpt>
            </trkseg>
          </trk>
        </gpx>
        """

        let gpx = try GPXCoder.read(from: Data(xml.utf8))

        let waypoint = try #require(gpx.gpxWaypoints.first)
        #expect(waypoint.properties["time"] as? String == "2024-01-15T07:00:10.123Z")

        let track = try #require(gpx.gpxTracks.first)
        let times = try #require(track.gpxTimes)
        let expected: [TimeInterval?] = [
            1_705_302_000,
            1_705_302_005,
            1_705_302_010.123,
            1_705_294_815,
            nil,
        ]

        try #require(times.count == expected.count)
        for (time, expected) in zip(times, expected) {
            if let expected {
                let time = try #require(time)
                let expectedDate = Date(timeIntervalSince1970: expected)
                #expect(abs(expectedDate.timeIntervalSince(time)) < Self.tolerance)
            }
            else {
                #expect(time == nil)
            }
        }
    }

}
