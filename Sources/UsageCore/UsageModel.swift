import Foundation
import Combine

@MainActor
public class UsageModel: ObservableObject {
    @Published public var todayTokens = TokenCounts.zero
    @Published public var weekTokens = TokenCounts.zero
    @Published public var lastUpdated: Date?
    @Published public var isLoading = false

    public var dailyBudget: Double {
        get { UserDefaults.standard.double(forKey: "dailyBudget").nonZeroOrDefault(10.0) }
        set { UserDefaults.standard.set(newValue, forKey: "dailyBudget") }
    }

    public var weeklyBudget: Double {
        get { UserDefaults.standard.double(forKey: "weeklyBudget").nonZeroOrDefault(50.0) }
        set { UserDefaults.standard.set(newValue, forKey: "weeklyBudget") }
    }

    private var timer: Timer?

    public init() {
        Task { await refresh() }
        let t = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
            Task { await self?.refresh() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    public func refresh() async {
        isLoading = true
        let result = await Task.detached(priority: .utility) {
            UsageModel.loadUsage()
        }.value
        todayTokens = result.today
        weekTokens = result.week
        lastUpdated = Date()
        isLoading = false
    }

    public nonisolated static func loadUsage() -> (today: TokenCounts, week: TokenCounts) {
        loadUsage(from: FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude/projects"))
    }

    public nonisolated static func loadUsage(from claudeDir: URL) -> (today: TokenCounts, week: TokenCounts) {
        let calendar = Calendar.current
        let now = Date()
        let todayStart = calendar.startOfDay(for: now)
        let weekStart = calendar.date(
            from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
        ) ?? todayStart

        var today = TokenCounts()
        var week = TokenCounts()

        guard let enumerator = FileManager.default.enumerator(
            at: claudeDir,
            includingPropertiesForKeys: nil
        ) else { return (today, week) }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension == "jsonl",
                  let content = try? String(contentsOf: fileURL, encoding: .utf8) else { continue }

            for line in content.split(separator: "\n", omittingEmptySubsequences: true) {
                guard
                    let data = String(line).data(using: .utf8),
                    let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                    json["type"] as? String == "assistant",
                    let message = json["message"] as? [String: Any],
                    let usage = message["usage"] as? [String: Any],
                    let tsStr = json["timestamp"] as? String,
                    let ts = iso.date(from: tsStr)
                else { continue }

                let inp = usage["input_tokens"] as? Int ?? 0
                let out = usage["output_tokens"] as? Int ?? 0
                let cc = usage["cache_creation_input_tokens"] as? Int ?? 0
                let cr = usage["cache_read_input_tokens"] as? Int ?? 0

                if ts >= weekStart {
                    week.input += inp; week.output += out
                    week.cacheCreate += cc; week.cacheRead += cr
                }
                if ts >= todayStart {
                    today.input += inp; today.output += out
                    today.cacheCreate += cc; today.cacheRead += cr
                }
            }
        }

        return (today, week)
    }
}
