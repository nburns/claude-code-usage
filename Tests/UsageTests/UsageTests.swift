import XCTest
@testable import UsageCore

final class UsageTests: XCTestCase {

    func testTokenCostCalculation() {
        let tokens = TokenCounts(
            input: 1_000_000,
            output: 1_000_000,
            cacheCreate: 1_000_000,
            cacheRead: 1_000_000
        )
        // $3 + $15 + $3.75 + $0.30 = $22.05
        XCTAssertEqual(tokens.cost, 22.05, accuracy: 0.001)
    }

    func testZeroCost() {
        XCTAssertEqual(TokenCounts.zero.cost, 0.0)
    }

    func testLoadUsageFiltersToday() throws {
        let dir = try makeTempDir()
        defer { cleanup(dir) }

        let recent = makeEntry(timestamp: Date(), input: 100, output: 50)
        let old = makeEntry(timestamp: Date().addingTimeInterval(-10 * 86400), input: 999, output: 999)
        try (recent + "\n" + old + "\n")
            .write(to: dir.appendingPathComponent("test.jsonl"), atomically: true, encoding: .utf8)

        let result = UsageModel.loadUsage(from: dir)

        XCTAssertEqual(result.today.input, 100)
        XCTAssertEqual(result.today.output, 50)
        // 10-day-old entry is outside the current week
        XCTAssertEqual(result.week.input, 100)
        XCTAssertEqual(result.week.output, 50)
    }

    func testLoadUsageSkipsMalformedEntries() throws {
        let dir = try makeTempDir()
        defer { cleanup(dir) }

        let content = """
        not json at all
        {"type":"user","timestamp":"2026-06-08T10:00:00.000Z","message":{"usage":{"input_tokens":999}}}
        \(makeEntry(timestamp: Date(), input: 42, output: 7))
        """
        try content.write(to: dir.appendingPathComponent("test.jsonl"), atomically: true, encoding: .utf8)

        let result = UsageModel.loadUsage(from: dir)
        XCTAssertEqual(result.today.input, 42)
        XCTAssertEqual(result.today.output, 7)
    }

    func testLoadUsageAggregatesMultipleFiles() throws {
        let dir = try makeTempDir()
        defer { cleanup(dir) }

        try makeEntry(timestamp: Date(), input: 100, output: 50)
            .write(to: dir.appendingPathComponent("a.jsonl"), atomically: true, encoding: .utf8)
        try makeEntry(timestamp: Date(), input: 200, output: 100)
            .write(to: dir.appendingPathComponent("b.jsonl"), atomically: true, encoding: .utf8)

        let result = UsageModel.loadUsage(from: dir)
        XCTAssertEqual(result.today.input, 300)
        XCTAssertEqual(result.today.output, 150)
    }

    func testLoadUsageEmptyDirectory() throws {
        let dir = try makeTempDir()
        defer { cleanup(dir) }

        let result = UsageModel.loadUsage(from: dir)
        XCTAssertEqual(result.today.input, 0)
        XCTAssertEqual(result.week.input, 0)
    }

    func testLoadUsageMissingDirectory() {
        let nonexistent = URL(fileURLWithPath: "/tmp/does-not-exist-\(UUID().uuidString)")
        let result = UsageModel.loadUsage(from: nonexistent)
        XCTAssertEqual(result.today.input, 0)
        XCTAssertEqual(result.week.input, 0)
    }

    // MARK: - Helpers

    private func makeTempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func cleanup(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }

    private func makeEntry(
        timestamp: Date,
        input: Int,
        output: Int,
        cacheCreate: Int = 0,
        cacheRead: Int = 0
    ) -> String {
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let ts = fmt.string(from: timestamp)
        return #"{"type":"assistant","timestamp":"\#(ts)","message":{"usage":{"input_tokens":\#(input),"output_tokens":\#(output),"cache_creation_input_tokens":\#(cacheCreate),"cache_read_input_tokens":\#(cacheRead)}}}"#
    }
}
