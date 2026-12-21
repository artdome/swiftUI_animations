//
//  ResolutionPickerView.swift
//  Can't choose a New Year's resolution? Let the app pick one. Tap to reroll.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • A fan of resolution cards on a warm orange background with floating dice.
//  • Tap: a highlight runs across the cards, ticking on each one, slows down and stops.
//    The picked card flies to the centre and grows, with a burst of confetti.
//  • Tap again to reroll. Put your own ideas in `ResolutionPickerView.items`.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { ResolutionPickerView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct ResolutionPickerView: View {
    static let items = ["go to the gym", "learn swift", "drink more water", "sleep before 1am", "read 12 books", "touch grass", "less screen time"]

    @State private var scanStart = Date.distantPast
    @State private var from = 0.0, to = 0.0
    @State private var duration = 3.2
    @State private var ticks = 0
    @State private var lastIndex = 0

    private var n: Int { Self.items.count }
    private let accent = Color(red: 0.92, green: 0.28, blue: 0.16)

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                var c = context
                c.scaleBy(x: size.width / 393, y: size.width / 393)
                draw(c, now: timeline.date, height: size.height * 393 / size.width)
            }
            .onChange(of: timeline.date) { _, now in
                let i = index(at: now)
                if i != lastIndex { lastIndex = i; ticks += 1 }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture {
            let now = Date()
            guard now.timeIntervalSince(scanStart) > duration + 0.3 || scanStart == .distantPast else { return }
            from = position(at: now)
            let current = Int(from.rounded()) % n
            var pick = Int.random(in: 0..<n)
            if pick == current { pick = (pick + 1) % n }
            let ahead = Double((pick - current + n) % n)
            to = from.rounded() + Double(3 * n) + ahead
            duration = Double.random(in: 3.0...3.8)
            scanStart = now
        }
        .sensoryFeedback(.selection, trigger: ticks)
    }

    private func position(at now: Date) -> Double {
        let u = min(1, max(0, now.timeIntervalSince(scanStart) / duration))
        return from + (to - from) * (1 - pow(1 - u, 3))
    }
    private func index(at now: Date) -> Int { ((Int(position(at: now).rounded()) % n) + n) % n }
    private func back(_ u: Double) -> Double { let x = min(1, max(0, u)); let q = x - 1; return 1 + 2.7 * q * q * q + 1.7 * q * q }

    private func draw(_ c: GraphicsContext, now: Date, height: Double) {
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: height)),
               with: .radialGradient(Gradient(colors: [Color(red: 0.86, green: 0.52, blue: 0.24), Color(red: 0.66, green: 0.36, blue: 0.16)]),
                                     center: CGPoint(x: 196, y: 400), startRadius: 40, endRadius: 520))
        for (k, d) in Self.dice.enumerated() { drawDie(c, x: d.x, y: d.y + 8 * sin(t * 0.6 + d.a), angle: d.a + t * 0.05, pips: k % 6 + 1) }

        let current = index(at: now)
        let since = now.timeIntervalSince(scanStart) - duration
        let picked = scanStart != .distantPast && since >= 0
        let zoom = picked ? back(since / 0.45) : 0

        for i in 0..<n {
            if picked && i == current { continue }
            let ang = (-27 + 54 * Double(i) / Double(n - 1)) * .pi / 180
            let lit = i == current && !picked && scanStart != .distantPast
            var g = c
            g.translateBy(x: 196, y: 750); g.rotate(by: .radians(ang)); g.translateBy(x: 0, y: lit ? -344 : -330)
            drawCard(g, text: Self.items[i], lit: lit, size: 10.5, centered: false)
        }
        if picked {
            let ang = (-27 + 54 * Double(current) / Double(n - 1)) * .pi / 180
            let fx = 196 + sin(ang) * 344, fy = 750 - cos(ang) * 344
            let k = min(1, zoom)
            var g = c
            g.translateBy(x: fx + (196 - fx) * k, y: fy + (300 - fy) * k)
            g.rotate(by: .radians(ang * (1 - k)))
            g.scaleBy(x: 1 + 1.35 * zoom, y: 1 + 1.35 * zoom)
            g.fill(Path(ellipseIn: CGRect(x: -110, y: -110, width: 220, height: 220)),
                   with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.95, blue: 0.7).opacity(0.5 * k), .clear]), center: .zero, startRadius: 0, endRadius: 110))
            drawCard(g, text: Self.items[current], lit: true, size: 11.5, centered: true)
            let b = since / 1.2
            if b < 1 {
                let colors: [Color] = [Color(red: 1, green: 0.9, blue: 0.3), .white, Color(red: 0.95, green: 0.3, blue: 0.2)]
                for j in 0..<22 {
                    let an = Double(j) / 22 * 2 * .pi + Double(j), d = 60 + 160 * (1 - pow(1 - b, 3))
                    var p = c
                    p.translateBy(x: 196 + cos(an) * d, y: 300 + sin(an) * d + 80 * b * b); p.rotate(by: .radians(an * 3 + b * 8))
                    p.fill(Path(CGRect(x: -4, y: -2.5, width: 8, height: 5)), with: .color(colors[j % 3].opacity(1 - b)))
                }
            }
        }
        if scanStart == .distantPast {
            c.draw(Text("tap to pick").font(.system(size: 16, weight: .semibold)).foregroundStyle(.white.opacity(0.85)), at: CGPoint(x: 196, y: 300))
        }
    }

    private func drawCard(_ c: GraphicsContext, text: String, lit: Bool, size: Double, centered: Bool) {
        let w = 80.0, h = 116.0
        let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
        c.fill(Path(roundedRect: rect.offsetBy(dx: 3, dy: 5), cornerRadius: 12), with: .color(.black.opacity(0.25)))
        c.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(lit ? .white : Color(red: 1, green: 0.97, blue: 0.88)))
        if lit { c.stroke(Path(roundedRect: rect, cornerRadius: 12), with: .color(accent), lineWidth: 4) }
        c.draw(Text("2027").font(.system(size: size * 0.9, weight: .bold)).foregroundStyle(accent), at: CGPoint(x: -w / 2 + 10, y: -h / 2 + 14), anchor: .leading)
        c.draw(Text(text).font(.system(size: size, weight: .bold)).foregroundStyle(Color(red: 0.18, green: 0.12, blue: 0.1)),
               in: centered ? rect.insetBy(dx: 10, dy: 30) : CGRect(x: -w / 2 + 8, y: -24, width: 50, height: 60))
    }

    private func drawDie(_ c: GraphicsContext, x: Double, y: Double, angle: Double, pips: Int) {
        var g = c
        g.translateBy(x: x, y: y); g.rotate(by: .radians(angle))
        let col = Color(red: 0.55, green: 0.25, blue: 0.1).opacity(0.22)
        g.stroke(Path(roundedRect: CGRect(x: -14, y: -14, width: 28, height: 28), cornerRadius: 6), with: .color(col), lineWidth: 2)
        let layout: [Int: [(Double, Double)]] = [1: [(0, 0)], 2: [(-6, -6), (6, 6)], 3: [(-6, -6), (0, 0), (6, 6)], 4: [(-6, -6), (6, -6), (-6, 6), (6, 6)],
                                                 5: [(-6, -6), (6, -6), (0, 0), (-6, 6), (6, 6)], 6: [(-6, -6), (6, -6), (-6, 0), (6, 0), (-6, 6), (6, 6)]]
        var dots = Path()
        for (px, py) in layout[pips] ?? [] { dots.addEllipse(in: CGRect(x: px - 2.2, y: py - 2.2, width: 4.4, height: 4.4)) }
        g.fill(dots, with: .color(col))
    }

    private struct Die { let x, y, a: Double }
    private static let dice: [Die] = (0..<22).map { i in
        Die(x: Double((i * 7919) % 393), y: Double((i * 104_729) % 698), a: Double(i) * 0.9)
    }
}

#Preview {
    ResolutionPickerView()
}
