//
//  GiftWrapView.swift
//  Wrapping a gift: how it goes in my head vs how it goes in real life. Tap to switch.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • "In my head": the paper slides up, the sides fold in, the ribbon runs round and a bow pops on
//    with a burst of sparkles.
//  • "Real life": the paper is too short and crumpled, tape goes everywhere, a patch of different
//    paper covers the gap, and the bow slides off onto the table.
//  • Tap to switch between the two and play it again.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { GiftWrapView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct GiftWrapView: View {
    @State private var realLife = false
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(start)
                var c = context
                c.scaleBy(x: size.width / 393, y: size.width / 393)       // draw in iPhone points
                background(c, t: timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000), height: size.height * 393 / size.width)
                if realLife { real(c, u: t) } else { perfect(c, t: t) }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture {
            realLife.toggle()
            start = Date()
        }
        .sensoryFeedback(.selection, trigger: realLife)
    }

    // Box and table, in points
    private let x0 = 71.0, y0 = 315.0, bw = 250.0, bh = 190.0, table = 505.0

    private func ease(_ u: Double) -> Double { let x = min(1, max(0, u)); return x * x * (3 - 2 * x) }
    private func back(_ u: Double) -> Double { let x = min(1, max(0, u)); let q = x - 1; return 1 + 2.7 * q * q * q + 1.7 * q * q }

    // MARK: - Scenery

    private func background(_ c: GraphicsContext, t: Double, height: Double) {
        c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: table)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.2, green: 0.12, blue: 0.14), Color(red: 0.34, green: 0.2, blue: 0.18)]),
                                     startPoint: .zero, endPoint: CGPoint(x: 0, y: table)))
        let colors: [Color] = [Color(red: 1, green: 0.3, blue: 0.3), Color(red: 1, green: 0.8, blue: 0.3), Color(red: 0.4, green: 1, blue: 0.5), Color(red: 0.4, green: 0.7, blue: 1)]
        for i in 0..<20 {
            let x = (Double(i) + 0.5) * 393 / 20, y = 74 + 16 * pow(sin(x / 393 * .pi * 2), 2)
            let on = 0.6 + 0.4 * sin(t * 2.5 + Double(i) * 1.3)
            c.fill(Path(ellipseIn: CGRect(x: x - 16, y: y - 16, width: 32, height: 32)),
                   with: .radialGradient(Gradient(colors: [colors[i % 4].opacity(0.45 * on), .clear]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 16))
            c.fill(Path(ellipseIn: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7)), with: .color(colors[i % 4].opacity(on)))
        }
        c.fill(Path(CGRect(x: 0, y: table, width: 393, height: max(200, height - table))),
               with: .linearGradient(Gradient(colors: [Color(red: 0.5, green: 0.32, blue: 0.18), Color(red: 0.3, green: 0.18, blue: 0.1)]),
                                     startPoint: CGPoint(x: 0, y: table), endPoint: CGPoint(x: 0, y: table + 200)))
    }

    private func box(_ c: GraphicsContext) {
        c.fill(Path(ellipseIn: CGRect(x: x0 + bw / 2 - bw * 0.62, y: table - 2, width: bw * 1.24, height: 14)), with: .color(.black.opacity(0.35)))
        c.fill(Path(CGRect(x: x0, y: y0, width: bw, height: bh)), with: .color(Color(red: 0.78, green: 0.6, blue: 0.4)))
        c.fill(Path(CGRect(x: x0, y: y0, width: bw, height: 12)), with: .color(Color(red: 0.68, green: 0.5, blue: 0.32)))
        c.fill(Path(CGRect(x: x0 + bw / 2 - 14, y: y0, width: 28, height: 40)), with: .color(Color(red: 0.95, green: 0.9, blue: 0.75).opacity(0.7)))
    }

    /// Wrapping paper: a colour with a grid of dots, clipped by the caller.
    private func paper(_ c: GraphicsContext, base: Color, dot: Color) {
        c.fill(Path(CGRect(x: -50, y: 250, width: 500, height: 450)), with: .color(base))
        var dots = Path()
        for i in -2..<24 {
            for j in -2..<40 {
                let x = Double(i) * 22 + Double(j % 2) * 11, y = 300 + Double(j) * 14
                dots.addEllipse(in: CGRect(x: x - 2.4, y: y - 2.4, width: 4.8, height: 4.8))
            }
        }
        c.fill(dots, with: .color(dot))
    }

    private func bow(_ c: GraphicsContext, at p: CGPoint, scale s: Double, rotation: Double = 0) {
        var g = c
        g.translateBy(x: p.x, y: p.y); g.rotate(by: .radians(rotation)); g.scaleBy(x: s * 1.3, y: s * 1.3)
        let gold = Color(red: 0.95, green: 0.78, blue: 0.3)
        for side in [-1.0, 1.0] {
            var loop = g
            loop.rotate(by: .radians(side * 0.45)); loop.scaleBy(x: 1, y: 0.55)
            loop.fill(Path(ellipseIn: CGRect(x: side * 22 - 22, y: -32, width: 44, height: 44)), with: .color(gold))
            var tail = Path()
            tail.move(to: CGPoint(x: side * 4, y: 0)); tail.addLine(to: CGPoint(x: side * 20, y: 26)); tail.addLine(to: CGPoint(x: side * 10, y: 28)); tail.closeSubpath()
            g.fill(tail, with: .color(gold))
        }
        g.fill(Path(ellipseIn: CGRect(x: -8, y: -12, width: 16, height: 16)), with: .color(Color(red: 0.8, green: 0.6, blue: 0.2)))
    }

    private let red = Color(red: 0.82, green: 0.1, blue: 0.14), goldDot = Color(red: 0.98, green: 0.8, blue: 0.35)

    // MARK: - In my head

    private func perfect(_ c: GraphicsContext, t: Double) {
        var c = c
        if t > 5 { c.translateBy(x: 0, y: sin(t * 2) * 2 * ease(t - 5)) }
        box(c)
        let rise = ease((t + 0.3) / 2.1), fold = ease((t - 1.8) / 0.8)
        if rise > 0 {
            let flap = 30 * (1 - fold), top = y0 + bh * (1 - rise)
            var p = c
            p.clip(to: Path(CGRect(x: x0 - flap, y: top, width: bw + 2 * flap, height: table - top)))
            paper(p, base: red, dot: goldDot)
            if fold > 0 && fold < 1 {
                p.fill(Path(CGRect(x: x0 - flap, y: top, width: flap, height: table)), with: .color(.black.opacity(0.25 * (1 - fold))))
                p.fill(Path(CGRect(x: x0 + bw, y: top, width: flap, height: table)), with: .color(.black.opacity(0.25 * (1 - fold))))
            }
            if rise < 1 { c.fill(Path(CGRect(x: x0 - flap, y: top, width: bw + 2 * flap, height: 3)), with: .color(.white.opacity(0.5))) }
        }
        let gold = Color(red: 0.95, green: 0.78, blue: 0.3)
        let rv = ease((t - 2.8) / 1.0), rh = ease((t - 3.8) / 0.8)
        if rv > 0 { c.fill(Path(CGRect(x: x0 + bw / 2 - 9, y: y0, width: 18, height: bh * rv)), with: .color(gold)) }
        if rh > 0 { c.fill(Path(CGRect(x: x0, y: y0 + bh / 2 - 9, width: bw * rh, height: 18)), with: .color(gold)) }
        if t > 4.8 { bow(c, at: CGPoint(x: x0 + bw / 2, y: y0 - 4), scale: max(0.01, back((t - 4.8) / 0.45))) }
        if t > 4.8 && t < 6.3 {
            let k = (t - 4.8) / 1.5
            for i in 0..<14 {
                let a = Double(i) / 14 * 2 * .pi, d = 30 + 110 * (1 - pow(1 - k, 3))
                c.fill(sparkle(CGPoint(x: x0 + bw / 2 + cos(a) * d, y: y0 - 4 + sin(a) * d * 0.8), r: 7 * (1 - k * 0.6)),
                       with: .color(Color(red: 1, green: 0.92, blue: 0.6).opacity(1 - k)))
            }
        }
    }

    // MARK: - Real life

    private func real(_ c: GraphicsContext, u: Double) {
        box(c)
        var rise = ease((u - 0.2) / 1.4) * 0.75
        if u > 1.6 { rise += 0.04 * sin((u - 1.6) * 14) * exp(-(u - 1.6) * 5) }
        if rise > 0 {
            let top = y0 + bh * (1 - rise)
            var edge = Path()
            edge.move(to: CGPoint(x: x0 - 14, y: table))
            for (i, j) in Self.jag.enumerated() {
                edge.addLine(to: CGPoint(x: x0 - 14 + (bw + 30) * Double(i) / Double(Self.jag.count - 1), y: top + j * 7 * min(1, rise * 2)))
            }
            edge.addLine(to: CGPoint(x: x0 + bw + 16, y: table)); edge.closeSubpath()
            var p = c
            p.clip(to: edge)
            paper(p, base: red, dot: goldDot)
            var wrinkles = Path()
            for i in 0..<7 {
                let x = x0 + 15 + Double(i) * 34
                wrinkles.move(to: CGPoint(x: x, y: top + 10))
                wrinkles.addLine(to: CGPoint(x: x + Self.jag[i] * 18, y: top + 40 + abs(Self.jag[i + 5]) * 50))
                wrinkles.addLine(to: CGPoint(x: x - Self.jag[i + 3] * 12, y: table - 8))
            }
            p.stroke(wrinkles, with: .color(.black.opacity(0.22)), lineWidth: 1.4)
        }
        if u > 3.4 {   // a patch of different paper over the gap
            let s = 1 + 0.3 * max(0, 1 - (u - 3.4) / 0.12)
            var g = c
            g.translateBy(x: x0 + 95, y: y0 + 22); g.rotate(by: .radians(0.22)); g.scaleBy(x: s * 1.25, y: s * 1.25)
            var patch = Path()
            patch.move(to: CGPoint(x: -60, y: -24)); patch.addLine(to: CGPoint(x: 55, y: -30)); patch.addLine(to: CGPoint(x: 62, y: 20)); patch.addLine(to: CGPoint(x: -52, y: 28)); patch.closeSubpath()
            g.clip(to: patch)
            paper(g, base: Color(red: 0.1, green: 0.5, blue: 0.3), dot: .white)
        }
        for tape in Self.tapes where u > tape.time {
            let s = 1 + 0.35 * max(0, 1 - (u - tape.time) / 0.1)
            var g = c
            g.translateBy(x: x0 + tape.x * bw, y: y0 + tape.y * bh); g.rotate(by: .radians(tape.angle)); g.scaleBy(x: s, y: s)
            g.fill(Path(CGRect(x: -tape.length / 2, y: -7, width: tape.length, height: 14)), with: .color(Color(red: 0.95, green: 0.95, blue: 0.9).opacity(0.55)))
            g.fill(Path(CGRect(x: -tape.length / 2, y: -7, width: tape.length, height: 2)), with: .color(.white.opacity(0.7)))
        }
        if u > 4.2 {   // the bow sits for a moment, then slides off
            if u < 5.0 {
                bow(c, at: CGPoint(x: x0 + bw * 0.7, y: y0 - 2), scale: max(0.01, back((u - 4.2) / 0.4)), rotation: 0.15)
            } else {
                let k = min(1, (u - 5.0) / 0.6)
                bow(c, at: CGPoint(x: x0 + bw * 0.7 + 80 * k, y: y0 - 2 + (table - 22 - y0 + 2) * k * k), scale: 1, rotation: 0.15 + 1.9 * k)
            }
        }
    }

    private func sparkle(_ p: CGPoint, r: Double) -> Path {
        var s = Path()
        s.move(to: CGPoint(x: p.x, y: p.y - r)); s.addLine(to: CGPoint(x: p.x + r * 0.25, y: p.y - r * 0.25))
        s.addLine(to: CGPoint(x: p.x + r, y: p.y)); s.addLine(to: CGPoint(x: p.x + r * 0.25, y: p.y + r * 0.25))
        s.addLine(to: CGPoint(x: p.x, y: p.y + r)); s.addLine(to: CGPoint(x: p.x - r * 0.25, y: p.y + r * 0.25))
        s.addLine(to: CGPoint(x: p.x - r, y: p.y)); s.addLine(to: CGPoint(x: p.x - r * 0.25, y: p.y - r * 0.25)); s.closeSubpath()
        return s
    }

    // MARK: - Fixed randomness

    private struct Tape { let time, x, y, angle, length: Double }
    private static let jag: [Double] = {
        var rng = WrapRNG(seed: 7)
        return (0..<23).map { _ in Double.random(in: -1...1, using: &rng) }
    }()
    private static let tapes: [Tape] = {
        var rng = WrapRNG(seed: 8)
        return (0..<6).map { i in
            Tape(time: 1.8 + Double(i) * 0.23, x: .random(in: -0.04...1.04, using: &rng), y: .random(in: 0.1...0.95, using: &rng),
                 angle: .random(in: -0.9...0.9, using: &rng), length: .random(in: 40...70, using: &rng))
        }
    }()
}

private struct WrapRNG: RandomNumberGenerator {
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
    GiftWrapView()
}
