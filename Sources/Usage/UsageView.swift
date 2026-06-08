import SwiftUI
import AppKit
import UsageCore

struct UsageView: View {
    @EnvironmentObject private var model: UsageModel
    @AppStorage("dailyBudget") private var dailyBudget: Double = 10.0
    @AppStorage("weeklyBudget") private var weeklyBudget: Double = 50.0
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 28) {
                RingView(
                    label: "Today",
                    fraction: model.todayTokens.cost / max(dailyBudget, 0.01),
                    cost: model.todayTokens.cost
                )
                RingView(
                    label: "Week",
                    fraction: model.weekTokens.cost / max(weeklyBudget, 0.01),
                    cost: model.weekTokens.cost
                )
            }
            .padding(.top, 16)
            .padding(.bottom, 12)

            if showSettings {
                Divider()
                VStack(spacing: 8) {
                    budgetField(label: "Daily", value: $dailyBudget)
                    budgetField(label: "Weekly", value: $weeklyBudget)
                }
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            Divider()

            HStack(spacing: 8) {
                if let updated = model.lastUpdated {
                    Text(updated, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { showSettings.toggle() } label: {
                    Image(systemName: showSettings ? "gear.fill" : "gear")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                if model.isLoading {
                    ProgressView().scaleEffect(0.6)
                } else {
                    Button("Refresh") { Task { await model.refresh() } }
                        .buttonStyle(.plain)
                        .font(.caption)
                }
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 210)
    }

    private func budgetField(label: String, value: Binding<Double>) -> some View {
        HStack {
            Text(label).frame(width: 55, alignment: .leading)
            TextField("0", value: value, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 70)
        }
    }
}

struct RingView: View {
    let label: String
    let fraction: Double
    let cost: Double

    private var clamped: Double { min(max(fraction, 0), 1.0) }
    private var color: Color { fraction < 0.5 ? .green : fraction < 0.8 ? .yellow : .red }

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.4), value: clamped)
                VStack(spacing: 1) {
                    Text(String(format: "$%.2f", cost))
                        .font(.system(.caption, design: .monospaced).weight(.semibold))
                    Text(String(format: "%.0f%%", min(fraction * 100, 100)))
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 76, height: 76)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
        }
    }
}
