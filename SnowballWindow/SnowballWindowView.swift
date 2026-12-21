//
//  SnowballWindowView.swift
//  Your little brother outside, throwing snowballs at your window. Tap where it should hit.
//  Double-tap for the big one. SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • A snowy yard behind a window: pines, a snowman, falling snow, and a kid hiding behind the snowman.
//  • Tap the glass: the kid pops up and throws, the snowball flies in with perspective and splats
//    on the glass, then slowly slides down leaving a smear.
//  • Double-tap: he throws a giant one, the screen goes white and the window is clean again.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { SnowballWindowView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct SnowballWindowView: View {
    struct Throw { let at: Double; let target: CGPoint; let shape: [Double] }

    @State private var throwsList: [Throw] = []
    @State private var bigAt: Double?
    @State private var hits = 0

    private let flight = 0.8, kid = CGPoint(x: 300, y: 470)

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    var c = context
                    c.scaleBy(x: size.width / 393, y: size.width / 393)
                    draw(c, t: timeline.date.timeIntervalSinceReferenceDate, height: size.height * 393 / size.width)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(count: 2) {
                guard bigAt == nil else { return }
                bigAt = Date().timeIntervalSinceReferenceDate + 1.0
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { hits += 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { throwsList.removeAll(); bigAt = nil }
            }
            .onTapGesture { p in
                let scale = 393 / geo.size.width
                let shape = (0..<14).map { _ in Double.random(in: 0.75...1.25) }
                throwsList.append(Throw(at: Date().timeIntervalSinceReferenceDate + 0.45, target: CGPoint(x: p.x * scale, y: p.y * scale), shape: shape))
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45 + flight) { hits += 1 }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .heavy), trigger: hits)
    }

    private func ease(_ u: Double) -> Double { let x = min(1, max(0, u)); return x * x * (3 - 2 * x) }

    private func draw(_ c: GraphicsContext, t: Double, height: Double) {
        let local = t.truncatingRemainder(dividingBy: 10_000)
        drawOutside(c, t: local, height: height)
        drawKid(c, t: t)

        // Snowballs in flight
        for th in throwsList {
            let u = (t - th.at) / flight
            guard u >= 0, u < 1 else { continue }
            let x = kid.x + (th.target.x - kid.x) * u
            let y = kid.y - 30 + (th.target.y - kid.y + 30) * u - 90 * sin(.pi * u)
            ball(c, CGPoint(x: x, y: y), r: 4 + 40 * u * u)
        }
        if let b = bigAt, t > b {
            let u = min(1, (t - b) / 1.0)
            ball(c, CGPoint(x: 262 + (196 - 262) * u, y: 438 + (350 - 438) * u - 60 * sin(.pi * u)), r: 30 + 500 * u * u * u)
        }
        // Splats on the glass
        for th in throwsList {
            let age = t - th.at - flight
            if age >= 0 { splat(c, at: th.target, shape: th.shape, age: age) }
        }
        drawFrame(c, height: height)
        if let b = bigAt, t > b + 0.95 {
            let a = 1 - ease((t - b - 1.0) / 0.7)
            c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: height)), with: .color(Color(red: 0.97, green: 0.98, blue: 1).opacity(a)))
        }
    }

    private func ball(_ c: GraphicsContext, _ p: CGPoint, r: Double) {
        c.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)),
               with: .radialGradient(Gradient(colors: [.white, Color(red: 0.8, green: 0.85, blue: 0.93)]), center: CGPoint(x: p.x - r * 0.3, y: p.y - r * 0.3), startRadius: r * 0.1, endRadius: r))
    }

    private func splat(_ c: GraphicsContext, at p: CGPoint, shape: [Double], age: Double) {
        let slide = 18 * (1 - exp(-age * 0.5))
        c.fill(Path(CGRect(x: p.x - 10, y: p.y, width: 20, height: slide)), with: .color(.white.opacity(0.35)))
        var g = c
        let s = max(0.02, min(1, age / 0.08))
        g.translateBy(x: p.x, y: p.y + slide); g.scaleBy(x: s, y: s)
        var blob = Path()
        let n = shape.count
        blob.move(to: CGPoint(x: 46 * shape[0], y: 0))
        for i in 1...n {
            let a0 = (Double(i) - 0.5) / Double(n) * 2 * .pi, a1 = Double(i) / Double(n) * 2 * .pi, r1 = 46 * shape[i % n]
            blob.addCurve(to: CGPoint(x: cos(a1) * r1, y: sin(a1) * r1), control1: CGPoint(x: cos(a0) * 60, y: sin(a0) * 60), control2: CGPoint(x: cos(a0) * 34, y: sin(a0) * 34))
        }
        blob.closeSubpath()
        g.fill(blob, with: .radialGradient(Gradient(colors: [.white.opacity(0.97), Color(red: 0.86, green: 0.9, blue: 0.97).opacity(0.92)]), center: CGPoint(x: -8, y: -8), startRadius: 4, endRadius: 60))
        g.stroke(blob, with: .color(Color(red: 0.5, green: 0.58, blue: 0.72).opacity(0.45)), lineWidth: 1.6)
        for k in 0..<7 {
            let a = shape[k] * 5, d = 1.2 + shape[k + 7] * 0.6, r = 3 + shape[(k + 3) % n] * 4
            g.fill(Path(ellipseIn: CGRect(x: cos(a) * 46 * d - r, y: sin(a) * 46 * d - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.9)))
        }
    }

    private func drawKid(_ c: GraphicsContext, t: Double) {
        var up = 0.0, arm = 0.0
        for th in throwsList {
            let a = t - (th.at - 0.45)
            if a >= 0 && a < 0.9 { up = max(up, sin(min(1, a / 0.9) * .pi)); arm = max(arm, ease(a / 0.45)) }
        }
        var holding = false
        if let b = bigAt, t > b - 1.0, t < b + 0.3 { up = 1; arm = t < b - 0.1 ? 0 : 1; holding = t < b }
        guard up > 0.01 else { return }
        let x = 262.0, y = 470 - 34 * up
        let coat = Color(red: 0.15, green: 0.35, blue: 0.75)
        c.fill(Path(roundedRect: CGRect(x: x - 13, y: y, width: 26, height: 40), cornerRadius: 8), with: .color(coat))
        c.fill(Path(ellipseIn: CGRect(x: x - 11, y: y - 21, width: 22, height: 22)), with: .color(Color(red: 1, green: 0.85, blue: 0.72)))
        var hat = Path(); hat.addArc(center: CGPoint(x: x, y: y - 14), radius: 11.5, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false); hat.closeSubpath()
        c.fill(hat, with: .color(Color(red: 0.85, green: 0.12, blue: 0.15)))
        c.fill(Path(ellipseIn: CGRect(x: x - 4, y: y - 31, width: 8, height: 8)), with: .color(.white))
        c.fill(Path(ellipseIn: CGRect(x: x - 5.4, y: y - 11.4, width: 2.8, height: 2.8)), with: .color(.black))
        c.fill(Path(ellipseIn: CGRect(x: x + 2.6, y: y - 11.4, width: 2.8, height: 2.8)), with: .color(.black))
        let ang = -2.4 + 2.2 * arm
        var a = Path(); a.move(to: CGPoint(x: x + 10, y: y + 8)); a.addLine(to: CGPoint(x: x + 10 + cos(ang) * 22, y: y + 8 + sin(ang) * 22))
        c.stroke(a, with: .color(coat), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        if holding { ball(c, CGPoint(x: x, y: y - 32), r: 30) }
    }

    private func drawOutside(_ c: GraphicsContext, t: Double, height: Double) {
        c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: 430)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.38, green: 0.52, blue: 0.74), Color(red: 0.7, green: 0.78, blue: 0.9)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 430)))
        for (x, h) in [(30.0, 120.0), (90, 90), (360, 140), (330, 100), (150, 70)] {
            var p = Path(); p.move(to: CGPoint(x: x, y: 430 - h)); p.addLine(to: CGPoint(x: x + h * 0.3, y: 430)); p.addLine(to: CGPoint(x: x - h * 0.3, y: 430)); p.closeSubpath()
            c.fill(p, with: .color(Color(red: 0.45, green: 0.55, blue: 0.62)))
        }
        var ground = Path()
        ground.move(to: CGPoint(x: 0, y: 430)); ground.addCurve(to: CGPoint(x: 393, y: 420), control1: CGPoint(x: 120, y: 405), control2: CGPoint(x: 260, y: 445))
        ground.addLine(to: CGPoint(x: 393, y: height)); ground.addLine(to: CGPoint(x: 0, y: height)); ground.closeSubpath()
        c.fill(ground, with: .linearGradient(Gradient(colors: [Color(red: 0.93, green: 0.95, blue: 1), Color(red: 0.78, green: 0.83, blue: 0.92)]), startPoint: CGPoint(x: 0, y: 410), endPoint: CGPoint(x: 0, y: height)))
        for (y, r) in [(520.0, 46.0), (462, 33), (418, 24)] {
            c.fill(Path(ellipseIn: CGRect(x: 215 - r, y: y - r, width: 2 * r, height: 2 * r)),
                   with: .radialGradient(Gradient(colors: [.white, Color(red: 0.82, green: 0.86, blue: 0.93)]), center: CGPoint(x: 215 - r * 0.3, y: y - r * 0.3), startRadius: r * 0.2, endRadius: r))
        }
        var dots = Path()
        for (dx, dy) in [(-8.0, 412.0), (8, 412), (0, 452), (0, 466), (0, 480)] { dots.addEllipse(in: CGRect(x: 215 + dx - 2.6, y: dy - 2.6, width: 5.2, height: 5.2)) }
        c.fill(dots, with: .color(Color(red: 0.1, green: 0.1, blue: 0.12)))
        var nose = Path(); nose.move(to: CGPoint(x: 215, y: 418)); nose.addLine(to: CGPoint(x: 236, y: 421)); nose.addLine(to: CGPoint(x: 215, y: 423)); nose.closeSubpath()
        c.fill(nose, with: .color(Color(red: 1, green: 0.5, blue: 0.1)))
        c.fill(Path(CGRect(x: 194, y: 434, width: 42, height: 9)), with: .color(Color(red: 0.8, green: 0.1, blue: 0.15)))
        c.fill(Path(CGRect(x: 222, y: 434, width: 9, height: 26)), with: .color(Color(red: 0.8, green: 0.1, blue: 0.15)))
        c.fill(Path(CGRect(x: 198, y: 382, width: 34, height: 16)), with: .color(Color(red: 0.15, green: 0.1, blue: 0.1)))
        c.fill(Path(CGRect(x: 192, y: 396, width: 46, height: 5)), with: .color(Color(red: 0.15, green: 0.1, blue: 0.1)))
        var snow = Path()
        for f in Self.flakes {
            let x = (f.x + 10 * sin(t + f.y) + 393).truncatingRemainder(dividingBy: 393)
            let y = (f.y + t * f.speed).truncatingRemainder(dividingBy: height)
            snow.addEllipse(in: CGRect(x: x - f.r, y: y - f.r, width: 2 * f.r, height: 2 * f.r))
        }
        c.fill(snow, with: .color(.white.opacity(0.8)))
    }

    private func drawFrame(_ c: GraphicsContext, height: Double) {
        let wood = Color(red: 0.93, green: 0.92, blue: 0.88), bar = 14.0
        var f = Path()
        f.addRect(CGRect(x: 196.5 - bar / 2, y: 0, width: bar, height: height)); f.addRect(CGRect(x: 0, y: 300 - bar / 2, width: 393, height: bar))
        f.addRect(CGRect(x: 0, y: 0, width: 393, height: bar)); f.addRect(CGRect(x: 0, y: height - bar, width: 393, height: bar))
        f.addRect(CGRect(x: 0, y: 0, width: bar, height: height)); f.addRect(CGRect(x: 393 - bar, y: 0, width: bar, height: height))
        c.fill(f, with: .color(wood))
        c.stroke(Path(CGRect(x: bar, y: bar, width: 393 - 2 * bar, height: height - 2 * bar)), with: .color(.black.opacity(0.2)), lineWidth: 3)
    }

    private struct Flake { let x, y, r, speed: Double }
    private static let flakes: [Flake] = (0..<70).map { i in
        let a = Double((i * 7919) % 1000) / 1000, b = Double((i * 104_729) % 1000) / 1000
        return Flake(x: a * 393, y: b * 698, r: 0.8 + Double(i % 4) * 0.45, speed: 20 + Double(i % 6) * 5)
    }
}

#Preview {
    SnowballWindowView()
}
