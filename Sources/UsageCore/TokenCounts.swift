import Foundation

public struct TokenCounts {
    public var input: Int
    public var output: Int
    public var cacheCreate: Int
    public var cacheRead: Int

    public static let zero = TokenCounts()

    public init(input: Int = 0, output: Int = 0, cacheCreate: Int = 0, cacheRead: Int = 0) {
        self.input = input
        self.output = output
        self.cacheCreate = cacheCreate
        self.cacheRead = cacheRead
    }

    // Sonnet pricing per MTok
    public var cost: Double {
        Double(input) * 3.0 / 1_000_000
        + Double(output) * 15.0 / 1_000_000
        + Double(cacheCreate) * 3.75 / 1_000_000
        + Double(cacheRead) * 0.30 / 1_000_000
    }
}

extension Double {
    func nonZeroOrDefault(_ fallback: Double) -> Double {
        self == 0 ? fallback : self
    }
}
