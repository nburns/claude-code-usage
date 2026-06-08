import SwiftUI
import AppKit
import Combine
import UsageCore

@main
struct UsageApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let model = UsageModel()
    private var cancellables = Set<AnyCancellable>()

    private lazy var popover: NSPopover = {
        let p = NSPopover()
        p.contentViewController = NSHostingController(
            rootView: UsageView().environmentObject(model)
        )
        p.behavior = .transient
        return p
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.imageScaling = .scaleProportionallyDown
            button.target = self
            button.action = #selector(togglePopover)
        }

        model.objectWillChange
            .sink { [weak self] in
                DispatchQueue.main.async { self?.redraw() }
            }
            .store(in: &cancellables)

        redraw()
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func redraw() {
        let d = model.todayTokens.cost / max(model.dailyBudget, 0.01)
        let w = model.weekTokens.cost / max(model.weeklyBudget, 0.01)
        statusItem.button?.image = ringsImage(daily: d, weekly: w)
    }

    private func ringsImage(daily: Double, weekly: Double) -> NSImage {
        let r: CGFloat = 7
        let lw: CGFloat = 2.0
        let gap: CGFloat = 5
        let pad: CGFloat = 2
        let diam = r * 2
        let imgW = diam * 2 + gap + pad * 2
        let imgH = diam + pad * 2

        let image = NSImage(size: NSSize(width: imgW, height: imgH))
        image.lockFocus()
        drawRing(cx: pad + r, cy: imgH / 2, r: r - lw / 2, lw: lw, fraction: daily)
        drawRing(cx: pad + diam + gap + r, cy: imgH / 2, r: r - lw / 2, lw: lw, fraction: weekly)
        image.unlockFocus()
        return image
    }

    private func drawRing(cx: CGFloat, cy: CGFloat, r: CGFloat, lw: CGFloat, fraction: Double) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let center = CGPoint(x: cx, y: cy)

        ctx.setLineWidth(lw)
        ctx.setLineCap(.round)

        // Track
        ctx.setStrokeColor(NSColor.secondaryLabelColor.withAlphaComponent(0.45).cgColor)
        ctx.beginPath()
        ctx.addArc(center: center, radius: r, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()

        // Fill arc clockwise from 12 o'clock
        let f = min(max(fraction, 0), 1.0)
        guard f > 0.005 else { return }
        let color: NSColor = fraction < 0.5 ? .systemGreen : fraction < 0.8 ? .systemYellow : .systemRed
        ctx.setStrokeColor(color.cgColor)
        ctx.beginPath()
        ctx.addArc(center: center, radius: r,
                   startAngle: .pi / 2,
                   endAngle: .pi / 2 - 2 * .pi * f,
                   clockwise: true)
        ctx.strokePath()
    }
}
