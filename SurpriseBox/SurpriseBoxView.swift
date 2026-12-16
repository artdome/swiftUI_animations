//
//  SurpriseBoxView.swift
//  A gift box that shakes harder with every tap and bursts open on the third one.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Tap 1 and 2: the box wobbles and hops, a bit harder each time.
//  • Tap 3: the lid flies off, confetti bursts out and the gift rises up in a glow
//    (spoiler: it is socks).
//  • Tap again: the lid drops back on and you can start over.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { SurpriseBoxView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct SurpriseBoxView: View {
    static let tapsToOpen = 3

    @State private var taps = 0
    @State private var lastTap = Date.distantPast
    @State private var openedAt: Date?
    @State private var closedAt = Date.distantPast

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context, size: size, now: timeline.date)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture {
            let now = Date()
            if openedAt != nil {
                openedAt = nil; taps = 0; closedAt = now
                return
            }
            taps += 1
            lastTap = now
            if taps >= Self.tapsToOpen { openedAt = now }
        }
        .sensoryFeedback(trigger: taps) { _, new in
            new >= Self.tapsToOpen ? SensoryFeedback.success : SensoryFeedback.impact(weight: new == 1 ? .light : .heavy)
        }
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)

        // Cosy background with soft lights
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .radialGradient(Gradient(colors: [Color(red: 0.16, green: 0.2, blue: 0.32), Color(red: 0.04, green: 0.05, blue: 0.1)]),
                                           center: CGPoint(x: w / 2, y: h * 0.5), startRadius: 0, endRadius: h * 0.7))
        context.drawLayer { b in
            b.addFilter(.blur(radius: 16))
            for (i, l) in Self.lights.enumerated() {
                let pulse = 0.6 + 0.4 * sin(t * 1.3 + Double(i))
                b.fill(Path(ellipseIn: CGRect(x: l.x * w - l.r, y: l.y * h - l.r, width: 2 * l.r, height: 2 * l.r)),
                       with: .color(l.color.opacity(0.3 * pulse)))
            }
        }

        let bw = w * 0.5, bh = bw * 0.72
        let floorY = h * 0.68
        let open = openedAt.map { now.timeIntervalSince($0) }

        // Shake: wobble and hop after each tap (stronger each time)
        var tilt = 0.0, hop = 0.0
        let a = now.timeIntervalSince(lastTap)
        if a >= 0 && a < 1.2 {
            let k = Double(min(taps, Self.tapsToOpen))
            tilt = (0.05 + 0.05 * k) * sin(a * 22) * exp(-a * 5)
            if a < 0.35 { hop = (12 + 14 * k) * sin(a / 0.35 * .pi) * w / 393 }
        }
        // Lid dropping back on after closing
        let c = now.timeIntervalSince(closedAt)
        let dropping = c >= 0 && c < 0.45
        if dropping, c > 0.35 { tilt = 0.04 * sin((c - 0.35) * 40) }

        // Floor shadow
        context.fill(Path(ellipseIn: CGRect(x: w / 2 - bw * 0.62, y: floorY - bh * 0.06, width: bw * 1.24, height: bh * 0.18)),
                     with: .color(.black.opacity(0.4 - min(0.2, hop / 200))))

        var box = context
        box.translateBy(x: w / 2, y: floorY - hop)
        box.rotate(by: .radians(tilt))

        // Glow and the gift rising out of the open box
        if let o = open {
            let rise = min(1, max(0, (o - 0.2) / 0.8))
            let e = 1 - pow(1 - rise, 3)
            box.drawLayer { rays in
                rays.opacity = e
                rays.blendMode = .plusLighter
                rays.addFilter(.blur(radius: 6))
                let center = CGPoint(x: 0, y: -bh - bw * 0.55 * e)
                for k in 0..<12 {
                    let ang = Double(k) / 12 * 2 * .pi + t * 0.4
                    var ray = Path()
                    ray.move(to: center)
                    ray.addLine(to: CGPoint(x: center.x + cos(ang - 0.08) * w, y: center.y + sin(ang - 0.08) * w))
                    ray.addLine(to: CGPoint(x: center.x + cos(ang + 0.08) * w, y: center.y + sin(ang + 0.08) * w))
                    ray.closeSubpath()
                    rays.fill(ray, with: .color(Color(red: 1, green: 0.85, blue: 0.45).opacity(0.18)))
                }
            }
            var gift = box
            gift.clip(to: Path(CGRect(x: -w, y: -h * 2, width: 2 * w, height: h * 2 - bh * 0.02)))   // hidden inside the box at first
            gift.translateBy(x: 0, y: -bh * 0.3 - bw * 1.05 * e + sin(t * 2.2) * 4 * e)
            gift.rotate(by: .radians(0.08 * sin(t * 1.7) * e))
            drawSocks(gift, s: bw * 0.0062)
        }

        // Box body
        let body = CGRect(x: -bw / 2, y: -bh, width: bw, height: bh)
        box.fill(Path(body), with: .linearGradient(Gradient(colors: [Color(red: 0.85, green: 0.12, blue: 0.16), Color(red: 0.6, green: 0.06, blue: 0.1)]),
                                                   startPoint: CGPoint(x: -bw / 2, y: 0), endPoint: CGPoint(x: bw / 2, y: 0)))
        let gold = Color(red: 0.96, green: 0.78, blue: 0.32)
        box.fill(Path(CGRect(x: -bw * 0.07, y: -bh, width: bw * 0.14, height: bh)), with: .color(gold))

        // Lid: on the box, flying off when opened, or dropping back on
        var lid = box
        if let o = open {
            let y = -o * h * 1.6                                  // straight up and away
            lid.translateBy(x: o * w * 0.25, y: y)
            lid.rotate(by: .radians(o * 3))
        } else if dropping {
            let k = min(1, c / 0.35)
            lid.translateBy(x: 0, y: -(1 - k * k) * h * 0.8)
        }
        let lidRect = CGRect(x: -bw * 0.56, y: -bh - bh * 0.24, width: bw * 1.12, height: bh * 0.26)
        lid.fill(Path(roundedRect: lidRect, cornerRadius: 6), with: .color(Color(red: 0.9, green: 0.16, blue: 0.2)))
        lid.fill(Path(CGRect(x: -bw * 0.075, y: lidRect.minY, width: bw * 0.15, height: lidRect.height)), with: .color(gold))
        // Bow
        for side in [-1.0, 1.0] {
            var loop = Path()
            loop.move(to: CGPoint(x: 0, y: lidRect.minY))
            loop.addCurve(to: CGPoint(x: 0, y: lidRect.minY),
                          control1: CGPoint(x: side * bw * 0.32, y: lidRect.minY - bh * 0.55),
                          control2: CGPoint(x: side * bw * 0.4, y: lidRect.minY + bh * 0.05))
            lid.fill(loop, with: .color(gold))
            lid.stroke(loop, with: .color(Color(red: 0.75, green: 0.55, blue: 0.15)), lineWidth: 2)
        }
        lid.fill(Path(ellipseIn: CGRect(x: -bw * 0.06, y: lidRect.minY - bw * 0.06, width: bw * 0.12, height: bw * 0.1)), with: .color(gold))

        // Confetti
        if let o = open, o < 3 {
            let origin = CGPoint(x: w / 2, y: floorY - bh)
            for p in Self.confetti {
                let x = origin.x + p.vx * w * o
                let y = origin.y + p.vy * h * o + 0.5 * 1.1 * h * o * o
                guard y < h + 20 else { continue }
                var piece = context
                piece.translateBy(x: x, y: y)
                piece.rotate(by: .radians(p.spin * o))
                piece.scaleBy(x: cos(o * p.flutter), y: 1)
                piece.fill(Path(CGRect(x: -5, y: -3, width: 10, height: 6)), with: .color(p.color.opacity(max(0, 1 - o / 3))))
            }
        }
    }

    /// A pair of striped socks, drawn around (0, 0). `s` scales the drawing.
    private func drawSocks(_ ctx: GraphicsContext, s: Double) {
        let red = Color(red: 0.85, green: 0.12, blue: 0.16), cream = Color(red: 0.98, green: 0.95, blue: 0.88), green = Color(red: 0.1, green: 0.5, blue: 0.3)
        for (dx, ang) in [(-18.0, -0.18), (22.0, 0.14)] {
            var sock = ctx
            sock.translateBy(x: dx * s, y: 0)
            sock.rotate(by: .radians(ang))
            var shape = Path()
            shape.move(to: CGPoint(x: -18 * s, y: -60 * s))
            shape.addLine(to: CGPoint(x: 18 * s, y: -60 * s))
            shape.addLine(to: CGPoint(x: 18 * s, y: 20 * s))
            shape.addQuadCurve(to: CGPoint(x: 55 * s, y: 45 * s), control: CGPoint(x: 58 * s, y: 18 * s))
            shape.addQuadCurve(to: CGPoint(x: -18 * s, y: 45 * s), control: CGPoint(x: 20 * s, y: 68 * s))
            shape.closeSubpath()
            sock.fill(shape, with: .color(cream))
            var stripes = sock
            stripes.clip(to: shape)
            for k in 0..<5 {
                stripes.fill(Path(CGRect(x: -30 * s, y: Double(-60 + k * 18) * s, width: 100 * s, height: 8 * s)), with: .color(red))
            }
            stripes.fill(Path(ellipseIn: CGRect(x: 30 * s, y: 26 * s, width: 30 * s, height: 26 * s)), with: .color(green))
            stripes.fill(Path(ellipseIn: CGRect(x: -26 * s, y: 26 * s, width: 26 * s, height: 26 * s)), with: .color(green))
            sock.fill(Path(CGRect(x: -20 * s, y: -66 * s, width: 40 * s, height: 10 * s)), with: .color(green))
            sock.stroke(shape, with: .color(.black.opacity(0.15)), lineWidth: 1.5)
        }
    }

    // MARK: - Fixed decoration

    private struct Light { let x, y, r: Double; let color: Color }
    private struct Piece { let vx, vy, spin, flutter: Double; let color: Color }

    private static let lights: [Light] = {
        var rng = BoxRNG(seed: 2)
        let colors: [Color] = [Color(red: 1, green: 0.7, blue: 0.3), Color(red: 1, green: 0.4, blue: 0.4), Color(red: 0.5, green: 0.8, blue: 1)]
        return (0..<12).map { i in
            Light(x: .random(in: 0...1, using: &rng), y: .random(in: 0...0.55, using: &rng), r: .random(in: 20...50, using: &rng), color: colors[i % 3])
        }
    }()

    private static let confetti: [Piece] = {
        var rng = BoxRNG(seed: 6)
        let colors: [Color] = [.red, .yellow, .green, .blue, .orange, .pink, .white]
        return (0..<90).map { i in
            let ang = Double.random(in: -2.6 ... -0.55, using: &rng)
            let speed = Double.random(in: 0.5...1.2, using: &rng)
            return Piece(vx: cos(ang) * speed * 0.9, vy: sin(ang) * speed, spin: .random(in: -12...12, using: &rng),
                         flutter: .random(in: 6...14, using: &rng), color: colors[i % colors.count])
        }
    }()
}

// MARK: - Deterministic random generator

private struct BoxRNG: RandomNumberGenerator {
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
    SurpriseBoxView()
}
