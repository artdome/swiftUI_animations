//
//  MikolajkiWindowView.swift
//  Mikołajki (6 December, St Nicholas Day in Poland). A frozen window you can draw on,
//  a clean boot on the windowsill, and Mikołaj fills it once you have wiped enough frost.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Behind the glass: a snowy street at night with warm windows, a street lamp,
//    string lights and falling snow.
//  • The glass is frosted: a blurred copy of the street, a white haze and tiny ice crystals.
//  • Drag your finger to wipe the frost away and see the street clearly.
//  • After a moment the frost creeps back and covers your drawing again.
//  • Mikołaj's footprints are hidden in the snow outside. Wipe enough of the window and
//    gifts pop into the boot: a candy cane, a tangerine and a chocolate bar.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { MikolajkiWindowView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct MikolajkiWindowView: View {
    @State private var wipes: [Wipe] = []
    @State private var strokes = 0
    @State private var wiped = 0
    @State private var giftsAt: Date?
    @State private var gifts = 0

    /// How much wiping it takes before Mikołaj comes.
    static let wipesForGifts = 300

    /// Seconds until a wiped spot is fully frosted again.
    static let regrow: Double = 3.5

    struct Wipe { let point: CGPoint; let time: Date }

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context, size: size, now: timeline.date)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let now = Date()
                    if value.translation == .zero { strokes += 1 }
                    // Fill the gap between the last point and this one so fast strokes stay solid
                    if let last = wipes.last, now.timeIntervalSince(last.time) < 0.1 {
                        let dx = value.location.x - last.point.x, dy = value.location.y - last.point.y
                        let steps = Int((dx * dx + dy * dy).squareRoot() / 6)
                        if steps > 1 {
                            for k in 1..<steps {
                                let f = CGFloat(k) / CGFloat(steps)
                                wipes.append(Wipe(point: CGPoint(x: last.point.x + dx * f, y: last.point.y + dy * f), time: now))
                            }
                        }
                    }
                    wipes.append(Wipe(point: value.location, time: now))
                    wiped += 1
                    if giftsAt == nil && wiped >= Self.wipesForGifts {
                        giftsAt = now
                        gifts += 1
                    }
                    wipes.removeAll { now.timeIntervalSince($0.time) > Self.regrow }
                }
        )
        .sensoryFeedback(.selection, trigger: strokes)
        .sensoryFeedback(.success, trigger: gifts)
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)

        // 1. The street, sharp
        drawStreet(context, size: size, t: t)

        // 2. The frost on the glass, with the wiped spots cut out of it
        context.drawLayer { frost in
            frost.drawLayer { blurred in
                blurred.addFilter(.blur(radius: 22))
                drawStreet(blurred, size: size, t: t)
            }
            frost.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.85, green: 0.92, blue: 1).opacity(0.32)))
            var crystals = Path()
            for c in Self.crystals {
                let p = CGPoint(x: c.x * size.width, y: c.y * size.height)
                for k in 0..<3 {
                    let a = c.angle + Double(k) * .pi / 3
                    crystals.move(to: CGPoint(x: p.x - cos(a) * c.r, y: p.y - sin(a) * c.r))
                    crystals.addLine(to: CGPoint(x: p.x + cos(a) * c.r, y: p.y + sin(a) * c.r))
                }
            }
            frost.stroke(crystals, with: .color(.white.opacity(0.28)), lineWidth: 0.8)

            frost.blendMode = .destinationOut
            let radius = 22.0
            for wipe in wipes {
                let age = now.timeIntervalSince(wipe.time)
                guard age < Self.regrow else { continue }
                // Stays clear for a moment, then the frost creeps back in
                let k = max(0, min(1, (age - 0.8) / (Self.regrow - 0.8)))
                let strength = 1 - k * k * (3 - 2 * k)
                let rect = CGRect(x: wipe.point.x - radius, y: wipe.point.y - radius, width: 2 * radius, height: 2 * radius)
                frost.fill(Path(ellipseIn: rect),
                           with: .radialGradient(Gradient(colors: [.black.opacity(strength), .black.opacity(strength * 0.8), .clear]),
                                                 center: wipe.point, startRadius: 0, endRadius: radius))
            }
        }

        // 3. Window frame on top
        let w = size.width, h = size.height
        let frame = Color(red: 0.93, green: 0.92, blue: 0.88)
        let bar = w * 0.035
        context.fill(Path(CGRect(x: w / 2 - bar / 2, y: 0, width: bar, height: h)), with: .color(frame))
        context.fill(Path(CGRect(x: 0, y: h * 0.42 - bar / 2, width: w, height: bar)), with: .color(frame))
        var border = Path(CGRect(origin: .zero, size: size))
        border.addRect(CGRect(x: bar, y: bar, width: w - 2 * bar, height: h - 2 * bar))
        context.fill(border, with: .color(frame), style: FillStyle(eoFill: true))
        // a soft shadow along the inner edge
        context.stroke(Path(CGRect(x: bar, y: bar, width: w - 2 * bar, height: h - 2 * bar)), with: .color(.black.opacity(0.25)), lineWidth: 3)

        // 4. The boot on the windowsill
        drawBoot(context, size: size, now: now)
    }

    private func drawBoot(_ ctx: GraphicsContext, size: CGSize, now: Date) {
        let s = Double(size.width) / 393 * 1.6                    // boot scale
        let bx = Double(size.width) * 0.69, by = Double(size.height) * 0.985
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: bx + x * s, y: by + y * s) }
        let red = Color(red: 0.85, green: 0.1, blue: 0.15), cream = Color(red: 0.95, green: 0.95, blue: 0.95)

        // Gifts, popping in with a little overshoot
        if let giftsAt {
            let k = now.timeIntervalSince(giftsAt)
            let q = min(1, k / 0.35) - 1
            let pop = 1 + 2.7 * q * q * q + 1.7 * q * q
            // candy cane
            let caneTop = -70 - 60 * pop
            var stick = Path()
            stick.move(to: p(-30, -70)); stick.addLine(to: p(-30, caneTop))
            stick.addArc(center: p(-20, caneTop), radius: 10 * s, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            ctx.stroke(stick, with: .color(cream), style: StrokeStyle(lineWidth: 9 * s, lineCap: .round))
            var stripes = Path()
            var y = -74.0
            while y > caneTop {
                stripes.move(to: p(-35, y + 4)); stripes.addLine(to: p(-25, y - 4))
                y -= 12 * pop
            }
            ctx.stroke(stripes, with: .color(red), lineWidth: 4 * s)
            // chocolate bar in gold foil
            let top = -70 - 42 * pop
            var bar = Path()
            bar.move(to: p(-2, -70)); bar.addLine(to: p(4, top)); bar.addLine(to: p(24, top + 3)); bar.addLine(to: p(18, -68)); bar.closeSubpath()
            ctx.fill(bar, with: .color(Color(red: 0.95, green: 0.75, blue: 0.25)))
            // tangerine
            let r = 13 * pop
            let oc = p(10, -74 - r * 0.4)
            ctx.fill(Path(ellipseIn: CGRect(x: oc.x - r * s, y: oc.y - r * s, width: 2 * r * s, height: 2 * r * s)), with: .color(Color(red: 1, green: 0.55, blue: 0.1)))
            ctx.fill(Path(ellipseIn: CGRect(x: oc.x - 3 * s, y: oc.y - (r + 2) * s, width: 7 * s, height: 6 * s)), with: .color(Color(red: 0.2, green: 0.55, blue: 0.2)))
            // sparkles
            if k < 1 {
                var sparks = Path()
                for j in 0..<14 {
                    let a = Double(j) / 14 * 2 * .pi, d = 20 + k * 90
                    let c = p(cos(a) * d, -90 + sin(a) * d * 0.8)
                    let l = 12 * (1 - k)
                    sparks.move(to: CGPoint(x: c.x - l, y: c.y)); sparks.addLine(to: CGPoint(x: c.x + l, y: c.y))
                    sparks.move(to: CGPoint(x: c.x, y: c.y - l)); sparks.addLine(to: CGPoint(x: c.x, y: c.y + l))
                }
                ctx.stroke(sparks, with: .color(Color(red: 1, green: 0.92, blue: 0.6).opacity(1 - k)), lineWidth: 2)
            }
        }

        // The boot, black and freshly polished
        var boot = Path()
        boot.move(to: p(-40, -72)); boot.addLine(to: p(18, -72)); boot.addLine(to: p(16, -22))
        boot.addLine(to: p(62, -12)); boot.addLine(to: p(66, 0)); boot.addLine(to: p(-42, 0)); boot.closeSubpath()
        ctx.fill(boot, with: .color(Color(red: 0.08, green: 0.08, blue: 0.1)))
        ctx.fill(Path(CGRect(x: p(-44, -76).x, y: p(-44, -76).y, width: 66 * s, height: 10 * s)), with: .color(cream))
        ctx.fill(Path(CGRect(x: p(-42, -2).x, y: p(-42, -2).y, width: 108 * s, height: 6 * s)), with: .color(Color(red: 0.3, green: 0.2, blue: 0.15)))
        var shine = Path()
        shine.move(to: p(-30, -60)); shine.addLine(to: p(-30, -20))
        ctx.stroke(shine, with: .color(.white.opacity(0.25)), lineWidth: 4 * s)
    }

    /// The night street behind the glass.
    private func drawStreet(_ ctx: GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        ctx.fill(Path(CGRect(origin: .zero, size: size)),
                 with: .linearGradient(Gradient(colors: [Color(red: 0.04, green: 0.06, blue: 0.16), Color(red: 0.12, green: 0.14, blue: 0.28)]),
                                       startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))

        // Houses
        for house in Self.houses {
            let x = house.x * w, hw = house.w * w, top = h * house.top, ground = h * 0.8
            ctx.fill(Path(CGRect(x: x, y: top, width: hw, height: ground - top)), with: .color(house.color))
            var roof = Path()
            roof.move(to: CGPoint(x: x - hw * 0.06, y: top))
            roof.addLine(to: CGPoint(x: x + hw / 2, y: top - hw * 0.4))
            roof.addLine(to: CGPoint(x: x + hw * 1.06, y: top))
            roof.closeSubpath()
            ctx.fill(roof, with: .color(Color(red: 0.92, green: 0.95, blue: 1)))
            for wi in house.windows {
                let r = CGRect(x: x + wi.x * hw, y: top + wi.y * (ground - top), width: hw * 0.2, height: hw * 0.22)
                ctx.fill(Path(r.insetBy(dx: -6, dy: -6)), with: .color(Color(red: 1, green: 0.7, blue: 0.3).opacity(0.25)))
                ctx.fill(Path(r), with: .color(Color(red: 1, green: 0.78, blue: 0.4)))
            }
        }
        // Snowy ground
        ctx.fill(Path(CGRect(x: 0, y: h * 0.8, width: w, height: h * 0.2)),
                 with: .linearGradient(Gradient(colors: [Color(red: 0.85, green: 0.88, blue: 0.98), Color(red: 0.55, green: 0.6, blue: 0.78)]),
                                       startPoint: CGPoint(x: 0, y: h * 0.8), endPoint: CGPoint(x: 0, y: h)))
        // Mikołaj's footprints in the snow
        var steps = Path()
        for i in 0..<16 {
            let u = Double(i) / 15
            let fx = w * (0.05 + u * 0.87), fy = h * 0.86 + sin(u * 3) * h * 0.026 + (i % 2 == 0 ? -6 : 6)
            steps.addEllipse(in: CGRect(x: fx - 5, y: fy - 3, width: 10, height: 6))
        }
        ctx.fill(steps, with: .color(Color(red: 0.62, green: 0.66, blue: 0.82)))
        // Street lamp
        let lx = w * 0.72, ly = h * 0.55
        ctx.fill(Path(CGRect(x: lx - 3, y: ly, width: 6, height: h * 0.8 - ly)), with: .color(Color(red: 0.1, green: 0.1, blue: 0.14)))
        ctx.fill(Path(ellipseIn: CGRect(x: lx - 90, y: ly - 90, width: 180, height: 180)),
                 with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.85, blue: 0.55).opacity(0.55), .clear]),
                                       center: CGPoint(x: lx, y: ly), startRadius: 0, endRadius: 90))
        ctx.fill(Path(ellipseIn: CGRect(x: lx - 9, y: ly - 9, width: 18, height: 18)), with: .color(Color(red: 1, green: 0.93, blue: 0.75)))
        // String lights across the top
        let colors: [Color] = [.red, .yellow, .green, .blue, .orange]
        for i in 0..<14 {
            let f = Double(i) / 13
            let x = w * f, y = h * 0.1 + sin(f * .pi) * h * 0.05
            let on = 0.6 + 0.4 * sin(t * 2 + Double(i) * 1.3)
            ctx.fill(Path(ellipseIn: CGRect(x: x - 14, y: y - 14, width: 28, height: 28)),
                     with: .radialGradient(Gradient(colors: [colors[i % 5].opacity(0.6 * on), .clear]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 14))
            ctx.fill(Path(ellipseIn: CGRect(x: x - 4, y: y - 4, width: 8, height: 8)), with: .color(colors[i % 5].opacity(on)))
        }
        // Falling snow
        var snow = Path()
        for f in Self.flakes {
            let x = (f.x * w + sin(t * f.sway + f.x * 20) * 12).truncatingRemainder(dividingBy: w)
            let y = (f.y * h + t * f.speed).truncatingRemainder(dividingBy: h + 10) - 5
            snow.addEllipse(in: CGRect(x: x - f.r, y: y - f.r, width: 2 * f.r, height: 2 * f.r))
        }
        ctx.fill(snow, with: .color(.white.opacity(0.85)))
    }

    // MARK: - Fixed scenery

    private struct House { let x, w, top: Double; let color: Color; let windows: [(x: Double, y: Double)] }
    private struct Crystal { let x, y, r, angle: Double }
    private struct Flake { let x, y, r, speed, sway: Double }

    private static let houses: [House] = [
        House(x: -0.05, w: 0.38, top: 0.5, color: Color(red: 0.32, green: 0.16, blue: 0.14), windows: [(0.2, 0.2), (0.6, 0.2), (0.2, 0.6)]),
        House(x: 0.36, w: 0.3, top: 0.6, color: Color(red: 0.18, green: 0.22, blue: 0.35), windows: [(0.4, 0.3)]),
        House(x: 0.8, w: 0.32, top: 0.46, color: Color(red: 0.28, green: 0.2, blue: 0.3), windows: [(0.15, 0.25), (0.55, 0.25), (0.35, 0.6)])
    ]

    private static let crystals: [Crystal] = {
        var rng = MikolajkiRNG(seed: 21)
        return (0..<260).map { _ in
            Crystal(x: .random(in: 0...1, using: &rng), y: .random(in: 0...1, using: &rng),
                    r: .random(in: 2...7, using: &rng), angle: .random(in: 0...1, using: &rng))
        }
    }()

    private static let flakes: [Flake] = {
        var rng = MikolajkiRNG(seed: 4)
        return (0..<90).map { _ in
            Flake(x: .random(in: 0...1, using: &rng), y: .random(in: 0...1, using: &rng), r: .random(in: 1.2...3, using: &rng),
                  speed: .random(in: 25...60, using: &rng), sway: .random(in: 0.5...1.5, using: &rng))
        }
    }()
}

// MARK: - Deterministic random generator

private struct MikolajkiRNG: RandomNumberGenerator {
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
    MikolajkiWindowView()
}
