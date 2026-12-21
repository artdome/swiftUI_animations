//
//  FireworksView.swift
//  New Year fireworks over a city. Tap to launch one, and watch the real countdown to midnight.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Tap the sky: a rocket rises from the city to that point and bursts. Three kinds of burst:
//    a peony, a ring and a crackling one that twinkles.
//  • Sparks slow down with air drag, fall with gravity and fade, with an additive glow.
//  • The time left until 1 January is shown at the top; in the last 10 seconds big digits count
//    down, and at midnight the sky fills with fireworks and the new year appears.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { FireworksView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct FireworksView: View {
    struct Rocket { let launch: Double; let from, to: CGPoint; let rise: Double; let color: Color; let count: Int; let speed: Double; let kind: Int; let seed: UInt64 }

    @State private var rockets: [Rocket] = []
    @State private var finaleDone = false
    @State private var booms = 0

    private let palette: [Color] = [Color(red: 1, green: 0.35, blue: 0.3), Color(red: 1, green: 0.8, blue: 0.3), Color(red: 0.4, green: 0.8, blue: 1),
                                    Color(red: 0.6, green: 1, blue: 0.5), Color(red: 1, green: 0.5, blue: 0.9), .white, Color(red: 0.75, green: 0.5, blue: 1)]

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    draw(context, size: size, now: timeline.date)
                }
                .onChange(of: timeline.date) { _, now in checkMidnight(now, size: geo.size) }
            }
            .contentShape(Rectangle())
            .onTapGesture { p in launch(to: p, size: geo.size, at: Date().timeIntervalSinceReferenceDate, big: false) }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .heavy), trigger: booms)
    }

    private func launch(to p: CGPoint, size: CGSize, at t: Double, big: Bool) {
        let s = size.width / 393
        let from = CGPoint(x: p.x + Double.random(in: -40...40) * s, y: size.height - 70 * s)
        let r = Rocket(launch: t, from: from, to: CGPoint(x: p.x, y: min(p.y, size.height - 200 * s)), rise: Double.random(in: 0.9...1.3),
                       color: palette.randomElement()!, count: Int(Double.random(in: 50...80) * (big ? 1.4 : 1)),
                       speed: Double.random(in: 160...230) * (big ? 1.25 : 1) * s, kind: Int.random(in: 0...2), seed: UInt64.random(in: 1...UInt64.max))
        rockets.append(r)
        rockets.removeAll { t - $0.launch > 5 }
        DispatchQueue.main.asyncAfter(deadline: .now() + r.rise) { booms += 1 }
    }

    private var nextNewYear: Date {
        let cal = Calendar.current
        let year = cal.component(.year, from: Date())
        return cal.date(from: DateComponents(year: year + 1, month: 1, day: 1))!
    }

    private func checkMidnight(_ now: Date, size: CGSize) {
        let left = nextNewYear.timeIntervalSince(now)
        if left < 0.8 && !finaleDone {
            finaleDone = true
            for k in 0..<9 {
                launch(to: CGPoint(x: Double.random(in: 0.1...0.9) * size.width, y: Double.random(in: 0.2...0.4) * size.height),
                       size: size, at: now.timeIntervalSinceReferenceDate + Double(k) * 0.03, big: true)
            }
        }
    }

    private func draw(_ c: GraphicsContext, size: CGSize, now: Date) {
        let w = size.width, h = size.height, s = w / 393
        let t = now.timeIntervalSinceReferenceDate
        c.fill(Path(CGRect(origin: .zero, size: size)),
               with: .linearGradient(Gradient(stops: [.init(color: Color(red: 0.01, green: 0.01, blue: 0.05), location: 0), .init(color: Color(red: 0.05, green: 0.04, blue: 0.14), location: 0.8), .init(color: Color(red: 0.1, green: 0.06, blue: 0.16), location: 1)]),
                                     startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))

        // Fireworks (glow layer + sharp sparks)
        for (blur, width, boost) in [(8.0, 7.0, 0.8), (0.0, 2.2, 1.0)] {
            c.drawLayer { l in
                l.blendMode = .plusLighter
                if blur > 0 { l.addFilter(.blur(radius: blur * s)) }
                for r in rockets { drawRocket(l, r, t: t, lineWidth: width * s, alpha: boost) }
            }
        }

        // Countdown / new year text
        let left = nextNewYear.timeIntervalSince(now)
        let newYear = Calendar.current.component(.year, from: nextNewYear)
        if left > 0 && left <= 10 {
            let n = Int(ceil(left)), k = 1 - left.truncatingRemainder(dividingBy: 1)
            let pop = k < 0.25 ? 1 + 0.25 * (1 - k / 0.25) : 1
            var g = c; g.translateBy(x: w / 2, y: h * 0.54); g.scaleBy(x: pop, y: pop)
            g.draw(Text("\(n)").font(.system(size: 170 * s, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.95, blue: 0.8)), at: .zero)
        } else if let jan1 = Calendar.current.date(from: DateComponents(year: Calendar.current.component(.year, from: now), month: 1, day: 1)),
                  now.timeIntervalSince(jan1) < 6 {
            // the first seconds of the new year
            c.draw(Text(String(Calendar.current.component(.year, from: now))).font(.system(size: 120 * s, weight: .bold))
                    .foregroundStyle(Color(red: 1, green: 0.95, blue: 0.8)), at: CGPoint(x: w / 2, y: h * 0.54))
        } else {
            let d = Int(left) / 86_400, hh = (Int(left) % 86_400) / 3600, mm = (Int(left) % 3600) / 60, ss = Int(left) % 60
            let text = d > 0 ? "\(d)d \(hh)h \(mm)m to \(newYear)" : String(format: "%02d:%02d:%02d to %d", hh, mm, ss, newYear)
            c.draw(Text(text).font(.system(size: 18 * s, weight: .semibold).monospacedDigit()).foregroundStyle(.white.opacity(0.8)), at: CGPoint(x: w / 2, y: h * 0.12))
            if rockets.isEmpty { c.draw(Text("tap the sky").font(.system(size: 17 * s, weight: .semibold)).foregroundStyle(.white.opacity(0.6)), at: CGPoint(x: w / 2, y: h * 0.45)) }
        }

        // City
        for b in Self.buildings {
            let x = b.x * s, top = h - (70 + b.h) * s, bw = b.w * s
            c.fill(Path(CGRect(x: x, y: top, width: bw, height: h - top)), with: .color(Color(red: 0.02, green: 0.02, blue: 0.05)))
            var windows = Path()
            var wy = top + 10 * s
            while wy < h - 8 * s {
                var wx = x + 5 * s
                while wx < x + bw - 6 * s {
                    if (Int(wx * 7 / s + wy * 3 / s) % 7) < 2 { windows.addRect(CGRect(x: wx, y: wy, width: 4 * s, height: 6 * s)) }
                    wx += 9 * s
                }
                wy += 12 * s
            }
            c.fill(windows, with: .color(Color(red: 1, green: 0.8, blue: 0.45).opacity(0.7)))
        }
    }

    private func drawRocket(_ c: GraphicsContext, _ r: Rocket, t: Double, lineWidth: Double, alpha: Double) {
        let a = t - r.launch
        guard a >= 0 else { return }
        if a < r.rise {
            let u = a / r.rise, e = 1 - (1 - u) * (1 - u)
            let p = CGPoint(x: r.from.x + (r.to.x - r.from.x) * e, y: r.from.y + (r.to.y - r.from.y) * e)
            c.fill(Path(ellipseIn: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4)), with: .color(Color(red: 1, green: 0.9, blue: 0.7).opacity(alpha)))
            return
        }
        let b = a - r.rise
        guard b < 2.6 else { return }
        let fade = pow(max(0, 1 - b / 2.5), 0.9) * alpha
        var rng = FireRNG2(seed: r.seed)
        var lines = Path()
        func pos(_ ang: Double, _ sp: Double, _ bb: Double) -> CGPoint {
            let d = (1 - exp(-1.6 * bb)) / 1.6
            return CGPoint(x: r.to.x + cos(ang) * r.speed * sp * d, y: r.to.y + sin(ang) * r.speed * sp * d + 0.5 * 90 * (r.speed / 190) * bb * bb)
        }
        for _ in 0..<r.count {
            let ang = Double.random(in: 0..<(2 * .pi), using: &rng)
            var sp = Double.random(in: 0.55...1.0, using: &rng)
            let tw = Double.random(in: 0...1, using: &rng)
            if r.kind == 1 { sp = 0.95 }
            if r.kind == 2 && b > 1.0 && sin(t * 40 + tw * 20) < 0 { continue }
            lines.move(to: pos(ang, sp, max(0, b - 0.09))); lines.addLine(to: pos(ang, sp, b))
        }
        c.stroke(lines, with: .color((b < 0.12 ? .white : r.color).opacity(fade)), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
    }

    private struct Building { let x, h, w: Double }
    private static let buildings: [Building] = stride(from: -10.0, to: 400, by: 38).enumerated().map { i, x in
        Building(x: x, h: 40 + Double((i * 37) % 100), w: 30 + Double((i * 13) % 25))
    }
}

private struct FireRNG2: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

#Preview {
    FireworksView()
}
