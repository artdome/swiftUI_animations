//
//  AdventCalendarView.swift
//  24-door advent calendar. Tap a door, it swings open and a random surprise pops out.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Wooden frame, twinkling garland on top, snow falling behind.
//  • 24 doors in red, green and gold with shuffled numbers, like a real calendar.
//  • In December, today's door gently glows so you know which one is yours.
//  • Tap a door: it swings open on its hinge, a warm light comes on inside, one of
//    8 surprises pops out (star, gift, candy cane, snowman, tree, bauble, bell,
//    gingerbread man) and sparkles fly. Everything is drawn with code.
//  • When all 24 are open, the next tap closes them all again.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { AdventCalendarView() }
//    then Cmd+R and tap a door.
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct AdventCalendarView: View {
    /// Which door glows. By default today's date in December, nothing otherwise.
    var highlightedDay: Int? = {
        let c = Calendar.current.dateComponents([.month, .day], from: Date())
        return c.month == 12 && (c.day ?? 0) <= 24 ? c.day : nil
    }()

    private static let cols = 4, rows = 6
    private static let surpriseCount = 8

    private struct Opened {
        let start: Date
        let surprise: Int
    }

    @State private var opened: [Int: Opened] = [:]          // door index → when it opened
    @State private var pops = 0

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    draw(context, size: size, now: timeline.date)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { location in
                tap(at: location, size: geo.size)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .medium), trigger: pops)
    }

    // MARK: - Tap

    private func tap(at point: CGPoint, size: CGSize) {
        if opened.count == Self.cols * Self.rows {
            opened.removeAll()                                    // start over
            return
        }
        for i in 0..<(Self.cols * Self.rows) where Self.doorRect(i, size: size).insetBy(dx: -4, dy: -4).contains(point) {
            guard opened[i] == nil else { return }
            opened[i] = Opened(start: Date(), surprise: Int.random(in: 0..<Self.surpriseCount))
            pops += 1
            return
        }
    }

    // MARK: - Layout

    private static func card(_ size: CGSize) -> CGRect {
        CGRect(x: size.width * 0.05, y: size.height * 0.2, width: size.width * 0.9, height: size.height * 0.7)
    }

    private static func doorRect(_ i: Int, size: CGSize) -> CGRect {
        let c = card(size)
        let grid = CGRect(x: c.minX + 14, y: c.minY + c.height * 0.12, width: c.width - 28, height: c.height * 0.86)
        let cw = grid.width / CGFloat(cols), ch = grid.height / CGFloat(rows)
        return CGRect(x: grid.minX + CGFloat(i % cols) * cw + 5, y: grid.minY + CGFloat(i / cols) * ch + 5,
                      width: cw - 10, height: ch - 10)
    }

    /// Door numbers 1…24, shuffled once (the same every launch).
    private static let numbers: [Int] = {
        var rng = AdventRNG(seed: 24)
        return Array(1...24).shuffled(using: &rng)
    }()

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)

        // Background and snow
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.03, green: 0.12, blue: 0.08), Color(red: 0.06, green: 0.2, blue: 0.13)]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        var snow = Path()
        for s in Self.snow {
            let y = (s.y * (h + 20) + t * s.speed).truncatingRemainder(dividingBy: h + 20) - 10
            let x = s.x * w + sin(t * 0.7 + s.phase) * 12
            snow.addEllipse(in: CGRect(x: x - s.size, y: y - s.size, width: 2 * s.size, height: 2 * s.size))
        }
        context.fill(snow, with: .color(.white.opacity(0.6)))

        // Frame
        let c = Self.card(size)
        context.fill(Path(roundedRect: c.insetBy(dx: -8, dy: -8), cornerRadius: 22), with: .color(Color(red: 0.85, green: 0.65, blue: 0.25)))
        context.fill(Path(roundedRect: c, cornerRadius: 16),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.45, green: 0.16, blue: 0.08), Color(red: 0.3, green: 0.1, blue: 0.05)]),
                                           startPoint: CGPoint(x: c.minX, y: c.minY), endPoint: CGPoint(x: c.maxX, y: c.maxY)))

        // Garland
        var wire = Path()
        let wireY = Double(c.minY) + Double(c.height) * 0.05
        wire.move(to: CGPoint(x: c.minX + 10, y: wireY))
        for i in 1...4 {
            let x0 = Double(c.minX) + 10 + (Double(c.width) - 20) * Double(i - 1) / 4
            let x1 = Double(c.minX) + 10 + (Double(c.width) - 20) * Double(i) / 4
            wire.addQuadCurve(to: CGPoint(x: x1, y: wireY), control: CGPoint(x: (x0 + x1) / 2, y: wireY + 26))
        }
        context.stroke(wire, with: .color(Color(red: 0.1, green: 0.25, blue: 0.12)), lineWidth: 2.5)
        let bulbColors = [Color(red: 1, green: 0.25, blue: 0.25), Color(red: 1, green: 0.8, blue: 0.25),
                          Color(red: 0.3, green: 0.9, blue: 0.4), Color(red: 0.35, green: 0.6, blue: 1)]
        for i in 0..<16 {
            let seg = i / 4, f = (Double(i % 4) + 0.5) / 4
            let x0 = Double(c.minX) + 10 + (Double(c.width) - 20) * Double(seg) / 4
            let x1 = Double(c.minX) + 10 + (Double(c.width) - 20) * Double(seg + 1) / 4
            let x = x0 + (x1 - x0) * f
            let y = wireY + 2 * f * (1 - f) * 26 + 6
            let on = sin(t * 3 + Double(i) * 1.7) > -0.3
            let color = bulbColors[i % 4]
            if on {
                context.fill(Path(ellipseIn: CGRect(x: x - 12, y: y - 12, width: 24, height: 24)),
                             with: .radialGradient(Gradient(colors: [color.opacity(0.6), .clear]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 12))
            }
            context.fill(Path(ellipseIn: CGRect(x: x - 4, y: y - 5, width: 8, height: 10)), with: .color(on ? color : color.opacity(0.35)))
        }

        // Doors
        for i in 0..<(Self.cols * Self.rows) {
            drawDoor(i, in: context, rect: Self.doorRect(i, size: size), now: now, t: t)
        }
    }

    private func drawDoor(_ i: Int, in context: GraphicsContext, rect r: CGRect, now: Date, t: Double) {
        let number = Self.numbers[i]
        let palette: [(Color, Color)] = [
            (Color(red: 0.78, green: 0.12, blue: 0.14), Color(red: 0.55, green: 0.06, blue: 0.08)),
            (Color(red: 0.1, green: 0.5, blue: 0.25), Color(red: 0.05, green: 0.32, blue: 0.15)),
            (Color(red: 0.9, green: 0.68, blue: 0.2), Color(red: 0.7, green: 0.48, blue: 0.1)),
        ]
        let (face, edge) = palette[(i + i / Self.cols) % 3]

        // Niche behind the door
        context.fill(Path(roundedRect: r, cornerRadius: 6), with: .color(Color(red: 0.12, green: 0.05, blue: 0.03)))

        var angle = 0.0
        var age = 0.0
        if let o = opened[i] {
            age = now.timeIntervalSince(o.start)
            let p = min(1, age / 0.45)
            angle = 1.85 * (1 + 1.3 * pow(p - 1, 3) + 0.3 * pow(p - 1, 2))      // swings open with a small overshoot
            // Warm light inside and the surprise
            let glow = min(1, age / 0.3)
            context.fill(Path(roundedRect: r, cornerRadius: 6), with: .radialGradient(
                Gradient(colors: [Color(red: 1, green: 0.85, blue: 0.5).opacity(0.9 * glow), Color(red: 0.6, green: 0.25, blue: 0.05).opacity(0.6 * glow)]),
                center: CGPoint(x: r.midX, y: r.midY), startRadius: 0, endRadius: r.width * 0.7))
            let pop = min(1, max(0, (age - 0.15) / 0.35))
            let q = pop - 1
            let scale = pop <= 0 ? 0 : 1 + 2.2 * q * q * q + 1.2 * q * q
            if scale > 0.01 {
                var inside = context
                inside.clip(to: Path(roundedRect: r, cornerRadius: 6))
                inside.translateBy(x: r.midX, y: r.midY + sin(age * 2.5) * 2)
                inside.scaleBy(x: scale, y: scale)
                drawSurprise(inside, o.surprise, size: min(Double(r.width), Double(r.height)) * 0.72)
            }

            // Sparkles fly out
            if age < 0.9 {
                for k in 0..<10 {
                    let a = Double(k) / 10 * 2 * .pi + Double(i)
                    let d = 10 + age * 110
                    let sx = Double(r.midX) + cos(a) * d, sy = Double(r.midY) + sin(a) * d
                    let s = 3 * (1 - age / 0.9)
                    context.fill(starPath(center: CGPoint(x: sx, y: sy), outer: s * 1.8, inner: s * 0.6, points: 4),
                                 with: .color(Color(red: 1, green: 0.95, blue: 0.6).opacity(1 - age / 0.9)))
                }
            }
        }

        // The door, swinging on its left hinge (it gets a little taller on the side coming towards you)
        let width = Double(r.width) * cos(angle)
        let lift = sin(angle) * Double(r.height) * 0.08
        let hingeX = Double(r.minX)
        var door = Path()
        door.move(to: CGPoint(x: hingeX, y: r.minY))
        door.addLine(to: CGPoint(x: hingeX + width, y: Double(r.minY) - lift))
        door.addLine(to: CGPoint(x: hingeX + width, y: Double(r.maxY) + lift))
        door.addLine(to: CGPoint(x: hingeX, y: r.maxY))
        door.closeSubpath()
        if width >= 0 {
            context.fill(door, with: .linearGradient(Gradient(colors: [face, edge]),
                                                     startPoint: CGPoint(x: hingeX, y: r.minY), endPoint: CGPoint(x: hingeX + max(1, width), y: r.maxY)))
            context.stroke(door, with: .color(Color(red: 1, green: 0.9, blue: 0.6).opacity(0.35)), lineWidth: 1.5)
            if width > Double(r.width) * 0.25 {
                // Number, squashed with the door as it turns
                var label = context
                label.translateBy(x: hingeX + width / 2, y: r.midY)
                label.scaleBy(x: max(0.05, width / Double(r.width)), y: 1)
                label.draw(Text("\(number)").font(.system(size: r.height * 0.42, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(red: 1, green: 0.95, blue: 0.85)), at: .zero)
            }
        } else {
            // Back of the door, sticking out to the left
            context.fill(door, with: .color(Color(red: 0.93, green: 0.88, blue: 0.78)))
            context.stroke(door, with: .color(.black.opacity(0.2)), lineWidth: 1)
        }

        // Today's door glows until it is opened
        if opened[i] == nil, number == highlightedDay {
            let pulse = 0.5 + 0.5 * sin(t * 4)
            context.stroke(Path(roundedRect: r.insetBy(dx: -3, dy: -3), cornerRadius: 8),
                           with: .color(Color(red: 1, green: 0.9, blue: 0.5).opacity(0.5 + 0.5 * pulse)), lineWidth: 3 + 2 * pulse)
        }
    }

    // MARK: - Surprises (all drawn around 0,0)

    private func starPath(center c: CGPoint, outer: Double, inner: Double, points: Int) -> Path {
        var p = Path()
        for k in 0..<(points * 2) {
            let a = -Double.pi / 2 + Double(k) * .pi / Double(points)
            let r = k % 2 == 0 ? outer : inner
            let pt = CGPoint(x: Double(c.x) + cos(a) * r, y: Double(c.y) + sin(a) * r)
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private func drawSurprise(_ ctx: GraphicsContext, _ kind: Int, size s: Double) {
        func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> Path {
            Path(ellipseIn: CGRect(x: (x - rx) * s, y: (y - ry) * s, width: 2 * rx * s, height: 2 * ry * s))
        }
        func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 0) -> Path {
            Path(roundedRect: CGRect(x: x * s, y: y * s, width: w * s, height: h * s), cornerRadius: r * s)
        }
        let gold = Color(red: 1, green: 0.8, blue: 0.2)
        switch kind {
        case 0: // Star
            ctx.fill(starPath(center: .zero, outer: s * 0.48, inner: s * 0.2, points: 5), with: .color(gold))
            ctx.stroke(starPath(center: .zero, outer: s * 0.48, inner: s * 0.2, points: 5), with: .color(Color(red: 0.85, green: 0.5, blue: 0.05)), lineWidth: 1.5)
        case 1: // Gift
            ctx.fill(rect(-0.35, -0.2, 0.7, 0.55, 0.05), with: .color(Color(red: 0.85, green: 0.15, blue: 0.2)))
            ctx.fill(rect(-0.4, -0.3, 0.8, 0.14, 0.03), with: .color(Color(red: 0.95, green: 0.2, blue: 0.25)))
            ctx.fill(rect(-0.06, -0.3, 0.12, 0.65), with: .color(gold))
            ctx.fill(ellipse(-0.12, -0.36, 0.12, 0.07), with: .color(gold))
            ctx.fill(ellipse(0.12, -0.36, 0.12, 0.07), with: .color(gold))
        case 2: // Candy cane
            var cane = Path()
            cane.move(to: CGPoint(x: 0.08 * s, y: 0.42 * s))
            cane.addLine(to: CGPoint(x: 0.08 * s, y: -0.15 * s))
            for k in 1...12 {                                   // the hook, over the top
                let a = -Double.pi * Double(k) / 12
                cane.addLine(to: CGPoint(x: (-0.08 + cos(a) * 0.16) * s, y: (-0.15 + sin(a) * 0.16) * s))
            }
            cane.addLine(to: CGPoint(x: -0.24 * s, y: -0.02 * s))
            ctx.stroke(cane, with: .color(.white), style: StrokeStyle(lineWidth: s * 0.13, lineCap: .round))
            ctx.stroke(cane, with: .color(Color(red: 0.9, green: 0.1, blue: 0.15)), style: StrokeStyle(lineWidth: s * 0.13, lineCap: .butt, dash: [s * 0.07, s * 0.07]))
        case 3: // Snowman
            ctx.fill(ellipse(0, 0.18, 0.26, 0.24), with: .color(.white))
            ctx.fill(ellipse(0, -0.2, 0.18, 0.17), with: .color(.white))
            ctx.fill(rect(-0.2, -0.06, 0.4, 0.07, 0.03), with: .color(Color(red: 0.85, green: 0.15, blue: 0.2)))
            ctx.fill(ellipse(-0.06, -0.24, 0.025, 0.025), with: .color(.black))
            ctx.fill(ellipse(0.06, -0.24, 0.025, 0.025), with: .color(.black))
            var nose = Path()
            nose.move(to: CGPoint(x: 0, y: -0.2 * s)); nose.addLine(to: CGPoint(x: 0.16 * s, y: -0.17 * s)); nose.addLine(to: CGPoint(x: 0, y: -0.15 * s))
            nose.closeSubpath()
            ctx.fill(nose, with: .color(Color(red: 1, green: 0.55, blue: 0.1)))
            for y in [0.08, 0.2, 0.32] { ctx.fill(ellipse(0, y, 0.025, 0.025), with: .color(.black)) }
        case 4: // Tree
            let green = Color(red: 0.1, green: 0.6, blue: 0.3)
            for (k, top) in [-0.38, -0.2, -0.02].enumerated() {
                let half = 0.16 + Double(k) * 0.08
                var tri = Path()
                tri.move(to: CGPoint(x: 0, y: top * s)); tri.addLine(to: CGPoint(x: half * s, y: (top + 0.26) * s)); tri.addLine(to: CGPoint(x: -half * s, y: (top + 0.26) * s))
                tri.closeSubpath()
                ctx.fill(tri, with: .color(green))
            }
            ctx.fill(rect(-0.06, 0.24, 0.12, 0.14), with: .color(Color(red: 0.45, green: 0.28, blue: 0.12)))
            ctx.fill(starPath(center: CGPoint(x: 0, y: -0.38 * s), outer: s * 0.1, inner: s * 0.04, points: 5), with: .color(gold))
            for (x, y, col) in [(-0.08, -0.12, Color.red), (0.1, 0.02, Color.yellow), (-0.14, 0.14, Color.blue), (0.15, 0.17, Color.red)] {
                ctx.fill(ellipse(x, y, 0.03, 0.03), with: .color(col))
            }
        case 5: // Bauble
            ctx.fill(rect(-0.07, -0.42, 0.14, 0.1, 0.02), with: .color(gold))
            ctx.fill(ellipse(0, 0.05, 0.34, 0.34), with: .color(Color(red: 0.8, green: 0.1, blue: 0.2)))
            ctx.stroke(ellipse(0, 0.05, 0.34, 0.1), with: .color(gold.opacity(0.8)), lineWidth: 2)
            ctx.fill(ellipse(-0.12, -0.08, 0.08, 0.06), with: .color(.white.opacity(0.6)))
        case 6: // Bell
            var bell = Path()
            bell.move(to: CGPoint(x: -0.32 * s, y: 0.22 * s))
            bell.addQuadCurve(to: CGPoint(x: -0.18 * s, y: -0.1 * s), control: CGPoint(x: -0.2 * s, y: 0.15 * s))
            bell.addQuadCurve(to: CGPoint(x: 0.18 * s, y: -0.1 * s), control: CGPoint(x: 0, y: -0.45 * s))
            bell.addQuadCurve(to: CGPoint(x: 0.32 * s, y: 0.22 * s), control: CGPoint(x: 0.2 * s, y: 0.15 * s))
            bell.closeSubpath()
            ctx.fill(bell, with: .color(gold))
            ctx.fill(ellipse(0, 0.27, 0.06, 0.06), with: .color(Color(red: 0.8, green: 0.55, blue: 0.1)))
            ctx.fill(rect(-0.34, 0.18, 0.68, 0.06, 0.03), with: .color(Color(red: 0.85, green: 0.6, blue: 0.12)))
            ctx.fill(ellipse(-0.1, -0.05, 0.05, 0.08), with: .color(.white.opacity(0.5)))
        default: // Gingerbread man
            let brown = Color(red: 0.7, green: 0.4, blue: 0.15)
            ctx.fill(ellipse(0, -0.24, 0.15, 0.15), with: .color(brown))
            ctx.fill(rect(-0.16, -0.12, 0.32, 0.36, 0.12), with: .color(brown))
            ctx.fill(ellipse(-0.24, -0.02, 0.12, 0.06), with: .color(brown))
            ctx.fill(ellipse(0.24, -0.02, 0.12, 0.06), with: .color(brown))
            ctx.fill(ellipse(-0.1, 0.3, 0.07, 0.13), with: .color(brown))
            ctx.fill(ellipse(0.1, 0.3, 0.07, 0.13), with: .color(brown))
            for (x, y) in [(-0.05, -0.27), (0.05, -0.27), (0.0, -0.02), (0.0, 0.1)] {
                ctx.fill(ellipse(x, y, 0.022, 0.022), with: .color(.white))
            }
            var smile = Path()
            smile.move(to: CGPoint(x: -0.06 * s, y: -0.2 * s))
            smile.addQuadCurve(to: CGPoint(x: 0.06 * s, y: -0.2 * s), control: CGPoint(x: 0, y: -0.14 * s))
            ctx.stroke(smile, with: .color(.white), lineWidth: 1.5)
        }
    }

    // MARK: - Snow (fixed, generated once)

    private struct Flake { let x, y, size, speed, phase: Double }

    private static let snow: [Flake] = {
        var rng = AdventRNG(seed: 3)
        return (0..<90).map { _ in
            Flake(x: .random(in: 0..<1, using: &rng), y: .random(in: 0..<1, using: &rng), size: .random(in: 0.8...2.2, using: &rng),
                  speed: .random(in: 15...45, using: &rng), phase: .random(in: 0...6, using: &rng))
        }
    }()
}

// MARK: - Deterministic random generator

private struct AdventRNG: RandomNumberGenerator {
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
    AdventCalendarView()
}
