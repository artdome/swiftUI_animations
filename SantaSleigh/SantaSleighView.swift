//
//  SantaSleighView.swift
//  Santa's sleigh flies across a full moon over a snowy town. Tap and he comes down low,
//  drops gifts into the chimneys and the windows light up. SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Sleigh and four galloping reindeer as a silhouette with a warm rim light, a sparkle trail,
//    and Rudolph's glowing red nose in front.
//  • Twinkling stars, a glowing moon, falling snow, rooftops with chimney smoke.
//  • Tap: the sleigh does a low pass, drops three gifts down the chimneys and those houses light up.
//    A few seconds later everyone goes to sleep and the lights go out.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { SantaSleighView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct SantaSleighView: View {
    @State private var lowPassAt: Date?
    @State private var deliveries = 0

    private let moon = CGPoint(x: 270, y: 200), moonR = 95.0, gravity = 900.0
    private struct House { let x, width, roof: Double; let chimney: Double? }
    private let houses = [House(x: -10, width: 80, roof: 545, chimney: 48), House(x: 70, width: 90, roof: 520, chimney: nil),
                          House(x: 160, width: 85, roof: 540, chimney: 166), House(x: 245, width: 90, roof: 515, chimney: 283),
                          House(x: 335, width: 80, roof: 540, chimney: nil)]

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                var c = context
                c.scaleBy(x: size.width / 393, y: size.width / 393)
                draw(c, now: timeline.date, height: size.height * 393 / size.width)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture {
            if let l = lowPassAt, Date().timeIntervalSince(l) < 9 { return }
            lowPassAt = Date()
            for k in 0..<3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5 + Double(k) + 0.65) { deliveries += 1 }
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: deliveries)
    }

    // MARK: - Motion

    /// High pass across the moon, repeating every 9 s.
    private func highPass(_ t: Double) -> (Double, Double, Double, Double)? {
        let u = t.truncatingRemainder(dividingBy: 9)
        let x = -100 + u * 80
        guard x < 500 else { return nil }
        return (x, 260 - 0.183 * (x + 100) + 6 * sin(u * 3), 0.7, 1)
    }

    /// Low pass after a tap, right to left.
    private func lowPass(_ u: Double) -> (Double, Double, Double, Double)? {
        guard u >= 0, u < 5.5 else { return nil }
        return (500 - u * 118, 330 + 10 * sin(u * 2.6), 0.9, -1)
    }

    // MARK: - Drawing

    private func draw(_ c: GraphicsContext, now: Date, height: Double) {
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9000)
        let u = lowPassAt.map { now.timeIntervalSince($0) } ?? -1

        // Sky, stars, moon
        c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: height)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.02, green: 0.03, blue: 0.1), Color(red: 0.07, green: 0.09, blue: 0.22), Color(red: 0.12, green: 0.12, blue: 0.25)]),
                                     startPoint: .zero, endPoint: CGPoint(x: 0, y: height)))
        var stars = Path()
        for s in Self.stars where sin(t * 2 + s.phase) > -0.3 { stars.addEllipse(in: CGRect(x: s.x - s.r, y: s.y - s.r, width: 2 * s.r, height: 2 * s.r)) }
        c.fill(stars, with: .color(.white.opacity(0.8)))
        c.fill(Path(ellipseIn: CGRect(x: moon.x - moonR * 2.2, y: moon.y - moonR * 2.2, width: moonR * 4.4, height: moonR * 4.4)),
               with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.95, blue: 0.8).opacity(0.35), .clear]), center: moon, startRadius: moonR * 0.9, endRadius: moonR * 2.2))
        c.fill(Path(ellipseIn: CGRect(x: moon.x - moonR, y: moon.y - moonR, width: 2 * moonR, height: 2 * moonR)),
               with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.98, blue: 0.9), Color(red: 0.93, green: 0.9, blue: 0.8)]),
                                     center: CGPoint(x: moon.x - 25, y: moon.y - 25), startRadius: 10, endRadius: moonR))
        for (dx, dy, r) in [(-30.0, -20.0, 16.0), (25, 10, 22), (-10, 40, 11), (40, -35, 9)] {
            c.fill(Path(ellipseIn: CGRect(x: moon.x + dx - r, y: moon.y + dy - r, width: 2 * r, height: 2 * r)), with: .color(Color(red: 0.75, green: 0.72, blue: 0.65).opacity(0.35)))
        }

        // Sleigh (low pass wins over the high one)
        let pos: ((Double) -> (Double, Double, Double, Double)?) = { dt in lowPass(u - dt) ?? (u >= 0 && u < 5.5 ? nil : highPass(t - dt)) }
        if let p = pos(0) {
            for k in 1..<22 {
                guard let q = pos(Double(k) * 0.045) else { continue }
                let x = q.0 - 40 * q.2 * q.3 + 6 * sin(Double(k) * 2.3 + t * 9), y = q.1 + 8 * q.2 + 5 * cos(Double(k) * 1.7)
                let r = 1.6 * (1 - Double(k) / 30)
                c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(Color(red: 1, green: 0.9, blue: 0.55).opacity((1 - Double(k) / 22) * 0.8)))
            }
            var rim = c
            rim.opacity = 0.35
            for (ox, oy) in [(-1.2, 0.0), (1.2, 0), (0, -1.2), (0, 1.2)] {
                var r = rim; r.translateBy(x: ox, y: oy)
                drawSleigh(r, p, t: t, color: Color(red: 1, green: 0.85, blue: 0.55), nose: false)
            }
            drawSleigh(c, p, t: t, color: Color(red: 0.04, green: 0.05, blue: 0.12), nose: true)
        }

        // Gifts falling into chimneys (low pass only)
        let drops = [1.5, 2.5, 3.5]
        var lit = Set<Int>()
        for (k, td) in drops.enumerated() {
            guard let s = lowPass(td) else { continue }
            let tau = sqrt(2 * (520 - s.1) / gravity)
            let a = u - td
            if a >= 0 && a < tau {
                var g = c
                g.translateBy(x: s.0 - 60 * a, y: s.1 + 0.5 * gravity * a * a); g.rotate(by: .radians(a * 4))
                g.fill(Path(CGRect(x: -9, y: -9, width: 18, height: 18)), with: .color(Color(red: 0.85, green: 0.12, blue: 0.16)))
                g.fill(Path(CGRect(x: -2, y: -9, width: 4, height: 18)), with: .color(Color(red: 0.98, green: 0.8, blue: 0.3)))
                g.fill(Path(CGRect(x: -9, y: -2, width: 18, height: 4)), with: .color(Color(red: 0.98, green: 0.8, blue: 0.3)))
            }
            if a >= tau && u < 7.1 + Double(k) * 0.5 { lit.insert([3, 2, 0][k]) }
        }

        // Town
        for (i, h) in houses.enumerated() {
            c.fill(Path(CGRect(x: h.x, y: h.roof + 18, width: h.width, height: height)), with: .color(Color(red: 0.06, green: 0.06, blue: 0.12)))
            var roof = Path()
            roof.move(to: CGPoint(x: h.x - 6, y: h.roof + 22)); roof.addLine(to: CGPoint(x: h.x + h.width / 2, y: h.roof - 12)); roof.addLine(to: CGPoint(x: h.x + h.width + 6, y: h.roof + 22)); roof.closeSubpath()
            c.fill(roof, with: .color(Color(red: 0.85, green: 0.88, blue: 0.96)))
            if let cx = h.chimney {
                c.fill(Path(CGRect(x: cx - 9, y: h.roof - 14, width: 18, height: 30)), with: .color(Color(red: 0.2, green: 0.1, blue: 0.1)))
                c.fill(Path(CGRect(x: cx - 11, y: h.roof - 18, width: 22, height: 6)), with: .color(Color(red: 0.85, green: 0.88, blue: 0.96)))
                for k in 0..<4 {
                    let a = (t * 0.4 + Double(k) / 4).truncatingRemainder(dividingBy: 1), r = 5 + a * 9
                    c.fill(Path(ellipseIn: CGRect(x: cx + 10 * sin(a * 5 + Double(k)) - r, y: h.roof - 20 - a * 60 - r, width: 2 * r, height: 2 * r)),
                           with: .color(Color(red: 0.7, green: 0.7, blue: 0.8).opacity(0.25 * (1 - a))))
                }
            }
            let on = lit.contains(i)
            for wx in [h.x + h.width * 0.2, h.x + h.width * 0.58] {
                for wy in [h.roof + 40, h.roof + 85] {
                    if on {
                        c.fill(Path(ellipseIn: CGRect(x: wx + 8 - 26, y: wy + 9 - 26, width: 52, height: 52)),
                               with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.75, blue: 0.35).opacity(0.45), .clear]), center: CGPoint(x: wx + 8, y: wy + 9), startRadius: 0, endRadius: 26))
                    }
                    c.fill(Path(CGRect(x: wx, y: wy, width: 16, height: 18)), with: .color(on ? Color(red: 1, green: 0.8, blue: 0.42) : Color(red: 0.12, green: 0.13, blue: 0.22)))
                }
            }
        }

        // Snow
        var snow = Path()
        for f in Self.snow {
            let y = (f.y + t * f.speed).truncatingRemainder(dividingBy: height)
            let x = (f.x + 8 * sin(t + f.y) + 393).truncatingRemainder(dividingBy: 393)
            snow.addEllipse(in: CGRect(x: x - f.r, y: y - f.r, width: 2 * f.r, height: 2 * f.r))
        }
        c.fill(snow, with: .color(.white.opacity(0.7)))
    }

    private func drawSleigh(_ c: GraphicsContext, _ p: (Double, Double, Double, Double), t: Double, color: Color, nose: Bool) {
        var g = c
        g.translateBy(x: p.0, y: p.1); g.scaleBy(x: p.2 * p.3, y: p.2)
        let deer = (0..<4).map { k in CGPoint(x: 70 + Double(k) * 44, y: -8 + 4 * sin(t * 6 + Double(k))) }
        var reins = Path()
        for d in deer.prefix(3) { reins.move(to: CGPoint(x: 20, y: -18)); reins.addLine(to: CGPoint(x: d.x, y: d.y - 2)) }
        g.stroke(reins, with: .color(color), lineWidth: 1.2)
        for (k, d) in deer.enumerated() { drawReindeer(g, at: d, t: t, index: k, color: color, nose: nose && k == 3) }
        var body = Path()
        body.move(to: CGPoint(x: -40, y: 0)); body.addCurve(to: CGPoint(x: 0, y: -22), control1: CGPoint(x: -40, y: -30), control2: CGPoint(x: -10, y: -26))
        body.addLine(to: CGPoint(x: 25, y: -22)); body.addCurve(to: CGPoint(x: 15, y: 0), control1: CGPoint(x: 30, y: -10), control2: CGPoint(x: 25, y: 0)); body.closeSubpath()
        g.fill(body, with: .color(color))
        var runner = Path()
        runner.move(to: CGPoint(x: -48, y: 8)); runner.addLine(to: CGPoint(x: 28, y: 8)); runner.addCurve(to: CGPoint(x: 34, y: -4), control1: CGPoint(x: 36, y: 8), control2: CGPoint(x: 38, y: 0))
        runner.move(to: CGPoint(x: -30, y: 0)); runner.addLine(to: CGPoint(x: -30, y: 8)); runner.move(to: CGPoint(x: 10, y: 0)); runner.addLine(to: CGPoint(x: 10, y: 8))
        g.stroke(runner, with: .color(color), lineWidth: 2.4)
        g.fill(Path(ellipseIn: CGRect(x: -20, y: -44, width: 20, height: 20)), with: .color(color))          // Santa
        var hat = Path(); hat.move(to: CGPoint(x: -20, y: -40)); hat.addLine(to: CGPoint(x: -4, y: -58)); hat.addLine(to: CGPoint(x: 2, y: -38)); hat.closeSubpath()
        g.fill(hat, with: .color(color))
        g.fill(Path(ellipseIn: CGRect(x: -39, y: -41, width: 18, height: 18)), with: .color(color))          // sack
    }

    private func drawReindeer(_ c: GraphicsContext, at p: CGPoint, t: Double, index i: Int, color: Color, nose: Bool) {
        var g = c
        g.translateBy(x: p.x, y: p.y)
        g.fill(Path(ellipseIn: CGRect(x: -15, y: -6.3, width: 30, height: 12.6)), with: .color(color))
        var lines = Path()
        lines.move(to: CGPoint(x: 10, y: -3)); lines.addLine(to: CGPoint(x: 17, y: -13))
        g.stroke(lines, with: .color(color), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
        g.fill(Path(ellipseIn: CGRect(x: 14, y: -19, width: 12, height: 7.8)), with: .color(color))
        var antlers = Path()
        antlers.move(to: CGPoint(x: 17, y: -19)); antlers.addLine(to: CGPoint(x: 13, y: -29)); antlers.move(to: CGPoint(x: 15, y: -24)); antlers.addLine(to: CGPoint(x: 9, y: -27))
        antlers.move(to: CGPoint(x: 19, y: -19)); antlers.addLine(to: CGPoint(x: 21, y: -29)); antlers.move(to: CGPoint(x: 20, y: -25)); antlers.addLine(to: CGPoint(x: 25, y: -28))
        g.stroke(antlers, with: .color(color), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        var legs = Path()
        for (lx, ph) in [(-9.0, 0.0), (-6, 1), (7, 2), (10, 3)] {
            let a = 0.7 * sin(t * 12 + Double(i) + ph)
            legs.move(to: CGPoint(x: lx, y: 3)); legs.addLine(to: CGPoint(x: lx + sin(a) * 11, y: 3 + cos(a) * 11))
        }
        legs.move(to: CGPoint(x: -14, y: -2)); legs.addLine(to: CGPoint(x: -18, y: -7))
        g.stroke(legs, with: .color(color), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
        if nose {
            let blink = 0.75 + 0.25 * sin(t * 6)
            g.fill(Path(ellipseIn: CGRect(x: 12, y: -29, width: 28, height: 28)),
                   with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.15, blue: 0.1).opacity(0.9 * blink), .clear]), center: CGPoint(x: 26, y: -15), startRadius: 0, endRadius: 14))
            g.fill(Path(ellipseIn: CGRect(x: 22.8, y: -18.2, width: 6.4, height: 6.4)), with: .color(Color(red: 1, green: 0.25, blue: 0.2)))
        }
    }

    // MARK: - Fixed sky

    private struct Star { let x, y, r, phase: Double }
    private struct Flake { let x, y, r, speed: Double }
    private static let stars: [Star] = {
        var rng = SantaRNG(seed: 24)
        return (0..<120).map { _ in Star(x: .random(in: 0...393, using: &rng), y: .random(in: 0...450, using: &rng), r: .random(in: 0.4...1.4, using: &rng), phase: .random(in: 0...6, using: &rng)) }
    }()
    private static let snow: [Flake] = {
        var rng = SantaRNG(seed: 25)
        return (0..<60).map { _ in Flake(x: .random(in: 0...393, using: &rng), y: .random(in: 0...698, using: &rng), r: .random(in: 0.8...2, using: &rng), speed: .random(in: 15...35, using: &rng)) }
    }()
}

private struct SantaRNG: RandomNumberGenerator {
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
    SantaSleighView()
}
