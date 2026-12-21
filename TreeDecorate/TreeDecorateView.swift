//
//  TreeDecorateView.swift
//  Decorate a Christmas tree by tapping. Baubles drop, land on a branch and swing.
//  Press and hold to shake the tree and everything falls off. SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Tap anywhere: a bauble falls from the top at that x, lands on the tree and swings on its hook.
//    The tree wobbles a little every time.
//  • Every 8 baubles a gold bead garland runs across the tree; at 24 the star drops on top
//    (a bit crooked, of course).
//  • Press and hold: the tree shakes and everything falls off. Start again.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { TreeDecorateView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct TreeDecorateView: View {
    @State private var tree = DecoratedTree()
    @State private var landed = 0

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    var c = context
                    c.scaleBy(x: size.width / 393, y: size.width / 393)          // draw in iPhone points
                    let n = tree.draw(c, now: timeline.date, height: size.height * 393 / size.width)
                    if n != landed { DispatchQueue.main.async { landed = n } }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { location in tree.drop(atX: location.x * 393 / geo.size.width, now: Date()) }
            .onLongPressGesture(minimumDuration: 0.5) { tree.shake(now: Date()) }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .light), trigger: landed)
    }
}

final class DecoratedTree {
    struct Bauble { let x, y, dropAt, phase: Double; let color: Color }

    private(set) var baubles: [Bauble] = []
    private var shakeAt: Date?
    private var rng = SystemRandomNumberGenerator()

    // Geometry in points
    let cx = 196.0, top = 175.0, bottom = 560.0, floor = 600.0, gravity = 1800.0
    private func halfWidth(_ y: Double) -> Double { (y - top) / (bottom - top) * 150 + 8 }
    private let colors: [Color] = [Color(red: 0.86, green: 0.12, blue: 0.16), Color(red: 0.96, green: 0.76, blue: 0.25), Color(red: 0.2, green: 0.45, blue: 0.95),
                                   Color(red: 0.85, green: 0.87, blue: 0.9), Color(red: 0.95, green: 0.45, blue: 0.7), Color(red: 0.2, green: 0.7, blue: 0.45)]

    func drop(atX x: Double, now: Date) {
        if shakeAt != nil { baubles.removeAll(); shakeAt = nil }
        // Find a spot on the tree near that x, not too close to other baubles
        var best: (Double, Double)?
        for _ in 0..<40 {
            let y = Double.random(in: (top + 55)...(bottom - 25), using: &rng)
            let w = halfWidth(y) * 0.85
            let px = min(cx + w, max(cx - w, x + Double.random(in: -20...20, using: &rng)))
            if baubles.allSatisfy({ hypot($0.x - px, $0.y - y) > 30 }) { best = (px, y); break }
        }
        guard let spot = best else { return }
        let (px, py) = spot
        baubles.append(Bauble(x: px, y: py, dropAt: now.timeIntervalSinceReferenceDate, phase: .random(in: -1...1, using: &rng), color: colors[baubles.count % colors.count]))
    }

    func shake(now: Date) { if shakeAt == nil && !baubles.isEmpty { shakeAt = now } }

    private func landTime(_ b: Bauble) -> Double { b.dropAt + sqrt(2 * (b.y + 40) / gravity) }

    /// Draws everything and returns how many baubles have landed (for haptics).
    func draw(_ c: GraphicsContext, now: Date, height: Double) -> Int {
        let t = now.timeIntervalSinceReferenceDate
        let shakeT = shakeAt.map { t - $0.timeIntervalSinceReferenceDate }
        let fallT = shakeT.map { $0 - 0.6 }

        // Room
        c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: floor)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.1, green: 0.1, blue: 0.2), Color(red: 0.22, green: 0.17, blue: 0.26)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: floor)))
        c.fill(Path(CGRect(x: 0, y: floor, width: 393, height: max(120, height - floor))), with: .color(Color(red: 0.3, green: 0.18, blue: 0.11)))

        // Wobble: a small kick for every landing, a big one while shaking
        var wobble = 0.0
        var landedCount = 0
        for b in baubles {
            let a = t - landTime(b)
            if a >= 0 { landedCount += 1 }
            if a >= 0 && a < 1.2 { wobble += 0.012 * sin(a * 14) * exp(-a * 6) }
        }
        if let s = shakeT { wobble += 0.07 * sin(s * 22) * min(1, s * 4) * exp(-max(0, s - 0.6) * 5) }

        var tc = c
        tc.translateBy(x: cx, y: floor); tc.rotate(by: .radians(wobble)); tc.translateBy(x: -cx, y: -floor)
        drawTree(tc)

        // Garland: one strand per 8 baubles
        let strands = shakeAt == nil ? min(3, landedCount / 8) : 0
        let lines: [(Double, Double)] = [(top + 120, top + 175), (top + 220, top + 280), (top + 310, top + 365)]
        var beads = Path()
        for k in 0..<strands {
            let (ya, yb) = lines[k]
            var xa = cx - halfWidth(ya) * 0.95, xb = cx + halfWidth(yb) * 0.95
            if k % 2 == 1 { swap(&xa, &xb) }
            for i in 0...26 {
                let s = Double(i) / 26
                let x = xa + (xb - xa) * s, y = ya + (yb - ya) * s + 16 * sin(s * .pi)
                beads.addEllipse(in: CGRect(x: x - 3.2, y: y - 3.2, width: 6.4, height: 6.4))
            }
        }
        tc.fill(beads, with: .color(Color(red: 1, green: 0.85, blue: 0.35)))

        // Baubles
        for (i, b) in baubles.enumerated() {
            let since = t - b.dropAt
            guard since >= 0 else { continue }
            let tl = landTime(b)
            if let f = fallT, f > 0 {
                let vx = Double((i * 37) % 320) - 160, vy = -80 - Double((i * 53) % 220)
                drawBauble(c, x: b.x + vx * f, y: b.y + 16 + vy * f + 0.5 * gravity * f * f, color: b.color, angle: 0, hook: false)
            } else if t < tl {
                drawBauble(c, x: b.x, y: -40 + 0.5 * gravity * since * since, color: b.color, angle: 0, hook: false)
            } else {
                let a = t - tl
                var ang = 0.5 * exp(-a * 3) * sin(a * 9 + b.phase) + 0.05 * sin(t * 2 + b.phase) + wobble * 3
                if let s = shakeT { ang += 0.6 * sin(s * 20 + b.phase) }
                drawBauble(tc, x: b.x, y: b.y, color: b.color, angle: ang, hook: true)
            }
        }

        // Star at 24 baubles
        if landedCount >= 24 {
            let starStart = landTime(baubles[23]) + 0.3
            let k = (t - starStart) / 0.5
            if let f = fallT, f > 0 {
                drawStar(c, x: cx + 60 * f, y: top - 4 - 200 * f + 0.5 * gravity * f * f, scale: 1, rotation: 0.35 + 5 * f)
            } else if k > 0 {
                let y = k < 1 ? -60 + (top - 4 + 60) * k * k : top - 4
                let landed = t - starStart - 0.5
                let rot = landed > 0 ? 0.35 * min(1, landed / 0.3) : 0
                let bounce = landed > 0 ? 1 + 0.15 * sin(landed * 18) * exp(-landed * 5) : 1
                drawStar(tc, x: cx, y: y, scale: bounce, rotation: rot)
            }
        }
        if let f = fallT, f > 1.5 { baubles.removeAll(); shakeAt = nil }
        return landedCount
    }

    private func drawTree(_ c: GraphicsContext) {
        c.fill(Path(ellipseIn: CGRect(x: cx - 170, y: floor - 15, width: 340, height: 34)), with: .color(.black.opacity(0.35)))
        c.fill(Path(CGRect(x: cx - 16, y: bottom - 10, width: 32, height: floor - bottom + 10)), with: .color(Color(red: 0.35, green: 0.2, blue: 0.1)))
        c.fill(Path(CGRect(x: cx - 34, y: floor - 30, width: 68, height: 32)), with: .color(Color(red: 0.55, green: 0.15, blue: 0.15)))
        let tiers = [(top, top + 150), (top + 80, top + 250), (top + 170, top + 340), (top + 250, bottom)]
        for (a, b) in tiers {
            let w = halfWidth(b) + 12
            var p = Path()
            p.move(to: CGPoint(x: cx, y: a))
            p.addLine(to: CGPoint(x: cx + w, y: b))
            for j in 0..<6 {
                let x0 = cx + w - 2 * w * Double(j) / 6, x1 = cx + w - 2 * w * Double(j + 1) / 6, xm = (x0 + x1) / 2
                p.addCurve(to: CGPoint(x: x1, y: b), control1: CGPoint(x: xm + w / 12, y: b + 14), control2: CGPoint(x: xm - w / 12, y: b + 14))
            }
            p.closeSubpath()
            c.fill(p, with: .linearGradient(Gradient(colors: [Color(red: 0.07, green: 0.38, blue: 0.2), Color(red: 0.03, green: 0.2, blue: 0.11)]),
                                            startPoint: CGPoint(x: cx - w, y: 0), endPoint: CGPoint(x: cx + w, y: 0)))
        }
    }

    private func drawBauble(_ c: GraphicsContext, x: Double, y: Double, color: Color, angle: Double, hook: Bool) {
        let bx = x + sin(angle) * 16, by = y + cos(angle) * 16
        if hook {
            var line = Path(); line.move(to: CGPoint(x: x, y: y)); line.addLine(to: CGPoint(x: bx, y: by - 10))
            c.stroke(line, with: .color(Color(red: 0.9, green: 0.85, blue: 0.6)), lineWidth: 1.2)
        }
        c.fill(Path(CGRect(x: bx - 3, y: by - 13, width: 6, height: 4)), with: .color(Color(red: 0.8, green: 0.7, blue: 0.4)))
        c.fill(Path(ellipseIn: CGRect(x: bx - 11, y: by - 11, width: 22, height: 22)),
               with: .radialGradient(Gradient(colors: [.white.opacity(0.9), color, color.opacity(0.6)]), center: CGPoint(x: bx - 4, y: by - 4), startRadius: 0, endRadius: 14))
    }

    private func drawStar(_ c: GraphicsContext, x: Double, y: Double, scale: Double, rotation: Double) {
        var g = c
        g.translateBy(x: x, y: y); g.rotate(by: .radians(rotation)); g.scaleBy(x: scale, y: scale)
        g.fill(Path(ellipseIn: CGRect(x: -46, y: -46, width: 92, height: 92)),
               with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.85, blue: 0.4).opacity(0.6), .clear]), center: .zero, startRadius: 0, endRadius: 46))
        var s = Path()
        for k in 0..<10 {
            let a = -Double.pi / 2 + Double(k) * .pi / 5, r = k % 2 == 0 ? 26.0 : 11.0
            let p = CGPoint(x: cos(a) * r, y: sin(a) * r)
            if k == 0 { s.move(to: p) } else { s.addLine(to: p) }
        }
        s.closeSubpath()
        g.fill(s, with: .color(Color(red: 1, green: 0.84, blue: 0.3)))
    }
}

#Preview {
    TreeDecorateView()
}
