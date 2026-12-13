//
//  FireplaceView.swift
//  A cosy fireplace and a marshmallow on a stick. Hold it over the fire to toast it.
//  Too long and it catches fire. SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Fire made of 140 glowing particles (additive blending), embers flying up, logs, a brick fireplace
//    and warm light flickering over the room.
//  • Drag to move the marshmallow. The closer to the fire, the faster it toasts:
//    white → golden → brown → black. Keep going and it bursts into flames.
//  • Tap to get a fresh marshmallow.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { FireplaceView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct FireplaceView: View {
    @State private var roast = Roast()
    @State private var position: CGPoint?
    @State private var ignitions = 0
    @State private var fresh = 0

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let m = position ?? CGPoint(x: size.width * 0.72, y: size.height * 0.36)
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    if roast.step(now: timeline.date, marshmallow: m, size: size) { ignitions += 1 }
                    draw(context, size: size, now: timeline.date, marshmallow: m)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { value in position = value.location }
            )
            .onTapGesture {
                roast.reset()
                fresh += 1
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .heavy), trigger: ignitions)
        .sensoryFeedback(.selection, trigger: fresh)
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date, marshmallow m: CGPoint) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        let flicker = 0.85 + 0.1 * sin(t * 7.3) + 0.05 * sin(t * 17.1)
        let fireBase = CGPoint(x: w / 2, y: h * 0.74)

        // Room with warm light from the fire
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.06, green: 0.03, blue: 0.03)))
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.45, blue: 0.15).opacity(0.35 * flicker), .clear]),
                                           center: CGPoint(x: w / 2, y: h * 0.62), startRadius: 0, endRadius: h * 0.6))

        // Brick fireplace
        let fx = w * 0.08, fw = w * 0.84, fy = h * 0.36, fh = h * 0.52
        context.fill(Path(CGRect(x: fx, y: fy, width: fw, height: fh)), with: .color(Color(red: 0.42, green: 0.17, blue: 0.12)))
        var mortar = Path()
        let brickH = h * 0.03, brickW = w * 0.12
        var row = 0
        var y = fy
        while y < fy + fh {
            mortar.move(to: CGPoint(x: fx, y: y)); mortar.addLine(to: CGPoint(x: fx + fw, y: y))
            var x = fx + (row % 2 == 0 ? 0 : brickW / 2)
            while x < fx + fw {
                mortar.move(to: CGPoint(x: x, y: y)); mortar.addLine(to: CGPoint(x: x, y: min(fy + fh, y + brickH)))
                x += brickW
            }
            y += brickH; row += 1
        }
        context.stroke(mortar, with: .color(Color(red: 0.2, green: 0.08, blue: 0.06)), lineWidth: 2)
        context.fill(Path(CGRect(x: fx - w * 0.04, y: fy - h * 0.025, width: fw + w * 0.08, height: h * 0.03)),
                     with: .color(Color(red: 0.3, green: 0.18, blue: 0.1)))          // mantel

        // Opening (arched)
        let ox = w * 0.2, ow = w * 0.6, oy = h * 0.5, ob = h * 0.8
        var opening = Path()
        opening.move(to: CGPoint(x: ox, y: ob))
        opening.addLine(to: CGPoint(x: ox, y: oy + ow * 0.2))
        opening.addQuadCurve(to: CGPoint(x: ox + ow, y: oy + ow * 0.2), control: CGPoint(x: ox + ow / 2, y: oy - ow * 0.2))
        opening.addLine(to: CGPoint(x: ox + ow, y: ob))
        opening.closeSubpath()
        context.fill(opening, with: .linearGradient(Gradient(colors: [Color(red: 0.03, green: 0.01, blue: 0.01), Color(red: 0.2, green: 0.06, blue: 0.02)]),
                                                    startPoint: CGPoint(x: 0, y: oy), endPoint: CGPoint(x: 0, y: ob)))

        // Logs
        for (dx, a) in [(-0.09, 0.18), (0.09, -0.18)] {
            var log = context
            log.translateBy(x: fireBase.x + w * dx, y: fireBase.y + h * 0.015)
            log.rotate(by: .radians(a))
            log.fill(Path(roundedRect: CGRect(x: -w * 0.15, y: -h * 0.016, width: w * 0.3, height: h * 0.032), cornerRadius: h * 0.016),
                     with: .color(Color(red: 0.3, green: 0.16, blue: 0.08)))
            log.fill(Path(ellipseIn: CGRect(x: w * 0.12, y: -h * 0.016, width: w * 0.05, height: h * 0.032)), with: .color(Color(red: 0.6, green: 0.38, blue: 0.2)))
        }

        // Fire
        var fire = context
        fire.clip(to: opening)
        fire.drawLayer { layer in
            layer.blendMode = .plusLighter
            layer.addFilter(.blur(radius: w * 0.02))
            for p in Self.flames {
                let age = (t / p.life + p.phase).truncatingRemainder(dividingBy: 1)
                let x = fireBase.x + (p.dx * (1 - age * 0.7) + sin(t * 3 + p.phase * 20) * 0.03 * age) * w
                let y = fireBase.y - age * p.rise * h
                let r = p.size * w * (1 - age * 0.75)
                let (cr, cg, cb) = Self.flameColor(age)
                layer.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 1.4, width: 2 * r, height: 2.8 * r)),
                           with: .color(Color(red: cr, green: cg, blue: cb).opacity((1 - age) * 0.38)))
            }
        }
        // Embers
        var embers = Path()
        for e in Self.embers {
            let age = (t / e.life + e.phase).truncatingRemainder(dividingBy: 1)
            let x = fireBase.x + (e.dx + sin(t * 2 + e.phase * 9) * 0.04 * age) * w
            let y = fireBase.y - age * h * 0.42
            embers.addEllipse(in: CGRect(x: x - 1.6, y: y - 1.6, width: 3.2, height: 3.2))
        }
        context.fill(embers, with: .color(Color(red: 1, green: 0.6, blue: 0.2).opacity(0.8)))

        // Marshmallow on a stick
        let stickEnd = CGPoint(x: m.x + w * 0.7, y: m.y + h * 0.3)
        var stick = Path()
        stick.move(to: m); stick.addLine(to: stickEnd)
        context.stroke(stick, with: .color(Color(red: 0.45, green: 0.3, blue: 0.18)), style: StrokeStyle(lineWidth: w * 0.018, lineCap: .round))
        let mw = w * 0.15, mh = w * 0.18
        let body = CGRect(x: m.x - mw / 2, y: m.y - mh / 2, width: mw, height: mh)
        let (r, g, b) = Self.toastColor(roast.toast)
        context.fill(Path(roundedRect: body, cornerRadius: mw * 0.35), with: .color(Color(red: r, green: g, blue: b)))
        context.fill(Path(roundedRect: CGRect(x: body.minX + mw * 0.15, y: body.minY + mh * 0.1, width: mw * 0.25, height: mh * 0.5), cornerRadius: mw * 0.1),
                     with: .color(.white.opacity(0.35 * max(0, 1 - roast.toast))))
        // Burning marshmallow
        if roast.burning > 0 {
            context.drawLayer { layer in
                layer.blendMode = .plusLighter
                layer.addFilter(.blur(radius: w * 0.012))
                for p in Self.flames.prefix(40) {
                    let age = (t * 1.6 / p.life + p.phase).truncatingRemainder(dividingBy: 1)
                    let x = m.x + (p.dx * 0.35 * (1 - age * 0.6)) * w
                    let y = m.y - mh * 0.3 - age * p.rise * h * 0.55 * roast.burning
                    let rr = p.size * w * 0.8 * (1 - age * 0.7) * roast.burning
                    let (cr, cg, cb) = Self.flameColor(age)
                    layer.fill(Path(ellipseIn: CGRect(x: x - rr, y: y - rr * 1.4, width: 2 * rr, height: 2.8 * rr)),
                               with: .color(Color(red: cr, green: cg, blue: cb).opacity((1 - age) * 0.6)))
                }
            }
        }
    }

    // MARK: - Colours

    static func flameColor(_ age: Double) -> (Double, Double, Double) {
        if age < 0.25 { let k = age / 0.25; return (1, 0.95 - 0.25 * k, 0.7 - 0.5 * k) }
        if age < 0.6 { let k = (age - 0.25) / 0.35; return (1, 0.7 - 0.35 * k, 0.2 - 0.15 * k) }
        let k = (age - 0.6) / 0.4; return (1 - 0.4 * k, 0.35 - 0.3 * k, 0.05)
    }

    /// 0 white, 0.5 golden, 0.8 brown, 1+ black.
    static func toastColor(_ toast: Double) -> (Double, Double, Double) {
        let stops: [(Double, (Double, Double, Double))] = [(0, (0.98, 0.96, 0.92)), (0.5, (0.93, 0.68, 0.3)), (0.8, (0.55, 0.3, 0.12)), (1.05, (0.1, 0.07, 0.06))]
        let x = min(1.05, max(0, toast))
        for k in 1..<stops.count where x <= stops[k].0 {
            let (a0, c0) = stops[k - 1], (a1, c1) = stops[k]
            let u = (x - a0) / (a1 - a0)
            return (c0.0 + (c1.0 - c0.0) * u, c0.1 + (c1.1 - c0.1) * u, c0.2 + (c1.2 - c0.2) * u)
        }
        return stops.last!.1
    }

    // MARK: - Particles (fixed, animated by time only)

    private struct Flame { let dx, life, phase, rise, size: Double }
    private struct Ember { let dx, life, phase: Double }

    private static let flames: [Flame] = {
        var rng = FireRNG(seed: 3)
        return (0..<140).map { _ in
            let dx = Double.random(in: -0.16...0.16, using: &rng)
            return Flame(dx: dx, life: .random(in: 0.7...1.3, using: &rng), phase: .random(in: 0...1, using: &rng),
                         rise: .random(in: 0.12...0.26, using: &rng) * (1 - abs(dx) * 2.5), size: .random(in: 0.025...0.05, using: &rng))
        }
    }()

    private static let embers: [Ember] = {
        var rng = FireRNG(seed: 8)
        return (0..<18).map { _ in
            Ember(dx: .random(in: -0.12...0.12, using: &rng), life: .random(in: 1.5...3, using: &rng), phase: .random(in: 0...1, using: &rng))
        }
    }()
}

// MARK: - Toasting

final class Roast {
    private(set) var toast = 0.0        // 0 … 1.05 (black)
    private(set) var burning = 0.0      // 0 … 1, flames on the marshmallow
    private var last: Date?

    func reset() { toast = 0; burning = 0 }

    /// Returns true on the frame the marshmallow catches fire.
    func step(now: Date, marshmallow m: CGPoint, size: CGSize) -> Bool {
        let dt = last.map { min(0.1, now.timeIntervalSince($0)) } ?? 0
        last = now
        let heatCenter = CGPoint(x: size.width / 2, y: size.height * 0.6)
        let d = hypot(m.x - heatCenter.x, m.y - heatCenter.y) / size.width
        let heat = pow(max(0, 1 - d / 0.38), 2)
        let wasBurning = burning > 0
        toast += heat * dt * 0.5
        if toast > 1.15 { burning = min(1, burning + dt * 2) }
        return !wasBurning && burning > 0
    }
}

// MARK: - Deterministic random generator

private struct FireRNG: RandomNumberGenerator {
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
    FireplaceView()
}
