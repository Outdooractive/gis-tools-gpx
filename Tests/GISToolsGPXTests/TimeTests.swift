import Foundation
@testable import GISTools
@testable import GISToolsGPX
import XCTest

final class TimeTests: XCTestCase {

    func testReadTimedTrack() throws {
        // timed_track.gpx: one track, 200 points, each with a <time>.
        let url = try XCTUnwrap(TestData.url(name: "timed_track.gpx"))
        let data = try Data(contentsOf: url)

        measure {
            do {
                _ = try GPXCoder.read(from: data)
            }
            catch {
                XCTFail("Reading failed: \(error)")
            }
        }
    }

}
