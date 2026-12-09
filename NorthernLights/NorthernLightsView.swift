//
//  NorthernLightsView.swift
//  Northern lights over a frozen lake. Drag your finger across the sky to change their colour.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Three aurora curtains made of hundreds of thin glowing rays that wave and flicker.
//  • Twinkling stars, mountains, a frozen lake with a soft reflection, pines and a cabin.
//  • Drag left / right: the colour moves from green to pink and violet,
//    and the sky flares up while your finger is down.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { NorthernLightsView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct NorthernLightsView: View {
    @State private var aurora = AuroraState()
    @State private var touches = 0

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    aurora.step(now: timeline.date)
                    draw(context, size: size, now: timeline.date)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !aurora.touching { touches += 1 }
                        aurora.touching = true
                        aurora.targetHue = Double(value.location.x / max(1, geo.size.width))
                    }
                    .onEnded { _ in aurora.touching = false }
            )
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .light), trigger: touches)
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        let horizon = h * 0.62, shore = h * 0.8

        // Sky
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.01, green: 0.02, blue: 0.06), Color(red: 0.03, green: 0.07, blue: 0.14)]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon)))
        // Stars
        var stars = Path()
        for s in Self.stars {
            let tw = 0.5 + 0.5 * sin(t * s.speed + s.phase)
            let r = s.r * (0.6 + 0.4 * tw)
            stars.addEllipse(in: CGRect(x: s.x * w - r, y: s.y * horizon - r, width: 2 * r, height: 2 * r))
        }
        context.fill(stars, with: .color(.white.opacity(0.8)))

        // Aurora + its reflection in the lake
        drawAurora(context, w: w, h: h, t: t, flip: false)
        var lake = context
        lake.clip(to: Path(CGRect(x: 0, y: horizon, width: w, height: shore - horizon)))
        lake.fill(Path(CGRect(x: 0, y: horizon, width: w, height: shore - horizon)),
                  with: .linearGradient(Gradient(colors: [Color(red: 0.04, green: 0.08, blue: 0.14), Color(red: 0.08, green: 0.12, blue: 0.2)]),
                                        startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: shore)))
        lake.opacity = 0.35
        drawAurora(lake, w: w, h: h, t: t, flip: true)

        // Mountains
        for (k, layer) in Self.mountains.enumerated() {
            var m = Path()
            m.move(to: CGPoint(x: 0, y: horizon))
            for (i, y) in layer.enumerated() {
                m.addLine(to: CGPoint(x: w * Double(i) / Double(layer.count - 1), y: horizon - y * h))
            }
            m.addLine(to: CGPoint(x: w, y: horizon))
            m.closeSubpath()
            context.fill(m, with: .color(k == 0 ? Color(red: 0.06, green: 0.08, blue: 0.13) : Color(red: 0.03, green: 0.04, blue: 0.08)))
        }

        // Snowy shore
        var ground = Path()
        ground.move(to: CGPoint(x: 0, y: shore))
        for i in 0...30 {
            let x = w * Double(i) / 30
            ground.addLine(to: CGPoint(x: x, y: shore - sin(Double(i) * 0.7) * 6 - sin(Double(i) * 0.23) * 10))
        }
        ground.addLine(to: CGPoint(x: w, y: h)); ground.addLine(to: CGPoint(x: 0, y: h)); ground.closeSubpath()
        let (gr, gg, gb) = aurora.bottomColor
        context.fill(ground, with: .linearGradient(Gradient(colors: [Color(red: 0.55 + 0.15 * gr, green: 0.6 + 0.15 * gg, blue: 0.7 + 0.15 * gb), Color(red: 0.2, green: 0.24, blue: 0.32)]),
                                                   startPoint: CGPoint(x: 0, y: shore), endPoint: CGPoint(x: 0, y: h)))
        // Pines
        for p in Self.pines {
            let bx = p.x * w, by = shore + p.y * h, s = p.s * h
            var tree = Path()
            for k in 0..<4 {
                let top = by - s * (1 - Double(k) * 0.22)
                let half = s * (0.12 + Double(k) * 0.06)
                tree.move(to: CGPoint(x: bx, y: top))
                tree.addLine(to: CGPoint(x: bx + half, y: top + s * 0.32))
                tree.addLine(to: CGPoint(x: bx - half, y: top + s * 0.32))
                tree.closeSubpath()
            }
            context.fill(tree, with: .color(Color(red: 0.02, green: 0.04, blue: 0.06)))
        }
        // Cabin with a warm window
        let cx = w * 0.62, cy = shore + h * 0.06, cw = w * 0.16
        context.fill(Path(CGRect(x: cx, y: cy - cw * 0.5, width: cw, height: cw * 0.5)), with: .color(Color(red: 0.05, green: 0.04, blue: 0.05)))
        var roof = Path()
        roof.move(to: CGPoint(x: cx - cw * 0.1, y: cy - cw * 0.5)); roof.addLine(to: CGPoint(x: cx + cw / 2, y: cy - cw * 0.85)); roof.addLine(to: CGPoint(x: cx + cw * 1.1, y: cy - cw * 0.5)); roof.closeSubpath()
        context.fill(roof, with: .color(Color(red: 0.85, green: 0.88, blue: 0.95)))
        let win = CGRect(x: cx + cw * 0.38, y: cy - cw * 0.36, width: cw * 0.22, height: cw * 0.18)
        context.fill(Path(ellipseIn: win.insetBy(dx: -cw * 0.3, dy: -cw * 0.3)),
                     with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.7, blue: 0.3).opacity(0.35), .clear]),
                                           center: CGPoint(x: win.midX, y: win.midY), startRadius: 0, endRadius: cw * 0.4))
        context.fill(Path(win), with: .color(Color(red: 1, green: 0.78, blue: 0.4)))
    }

    /// The curtains: thin vertical rays along a waving line, additive glow.
    private func drawAurora(_ ctx: GraphicsContext, w: Double, h: Double, t: Double, flip: Bool) {
        let horizon = h * 0.62
        let (br, bg, bb) = aurora.bottomColor, (tr, tg, tb) = aurora.topColor
        let bright = aurora.brightness
        let rays = 110

        for (blur, strength) in [(28.0, 0.5), (5.0, 1.0)] {
            ctx.drawLayer { layer in
                layer.blendMode = .plusLighter
                layer.addFilter(.blur(radius: blur))
                if flip {
                    layer.translateBy(x: 0, y: horizon)
                    layer.scaleBy(x: 1, y: -1)
                    layer.translateBy(x: 0, y: -horizon)
                }
                for j in 0..<3 {
                    let jj = Double(j)
                    let ribbon = (1 - jj * 0.25) * bright * strength
                    for i in 0..<rays {
                        let x = Double(i) / Double(rays - 1)
                        let y = (0.4 + 0.065 * jj + 0.06 * sin(x * 3.1 + t * 0.25 * (1 + jj * 0.3) + jj)
                                 + 0.025 * sin(x * 7.3 - t * 0.4 + jj * 2)) * h
                        let len = (0.16 + 0.07 * sin(x * 5 + t * 0.3 + jj)) * h
                        let flicker = pow(0.5 + 0.5 * sin(x * 40 + t * 1.5 + sin(x * 13 + t) * 2 + jj * 5), 2)
                        let edge = min(1, min(x, 1 - x) * 6)
                        let a = ribbon * (0.25 + 0.75 * flicker) * edge
                        guard a > 0.01 else { continue }
                        let rw = w / Double(rays) * 1.6
                        let rect = CGRect(x: x * w - rw / 2, y: y - len, width: rw, height: len)
                        layer.fill(Path(rect), with: .linearGradient(
                            Gradient(stops: [
                                .init(color: Color(red: br, green: bg, blue: bb).opacity(a), location: 0),
                                .init(color: Color(red: tr, green: tg, blue: tb).opacity(a * 0.35), location: 0.5),
                                .init(color: .clear, location: 1)
                            ]),
                            startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: y - len)))
                    }
                }
            }
        }
    }

    // MARK: - Fixed scenery

    private struct Star { let x, y, r, speed, phase: Double }
    private struct Pine { let x, y, s: Double }

    private static let stars: [Star] = {
        var rng = AuroraRNG(seed: 9)
        return (0..<140).map { _ in
            Star(x: .random(in: 0...1, using: &rng), y: .random(in: 0...0.95, using: &rng), r: .random(in: 0.5...1.6, using: &rng),
                 speed: .random(in: 1...4, using: &rng), phase: .random(in: 0...6, using: &rng))
        }
    }()

    /// Two mountain ridges, heights as a fraction of the screen height.
    private static let mountains: [[Double]] = [
        [0.03, 0.07, 0.1, 0.06, 0.09, 0.13, 0.08, 0.05, 0.08, 0.11, 0.06, 0.04],
        [0.02, 0.03, 0.05, 0.03, 0.02, 0.04, 0.06, 0.03, 0.02, 0.05, 0.04, 0.02]
    ]

    private static let pines: [Pine] = [
        Pine(x: 0.06, y: 0.12, s: 0.16), Pine(x: 0.16, y: 0.08, s: 0.11), Pine(x: 0.26, y: 0.13, s: 0.14),
        Pine(x: 0.86, y: 0.1, s: 0.15), Pine(x: 0.95, y: 0.13, s: 0.12)
    ]
}

// MARK: - Colour and brightness, smoothed over time

final class AuroraState {
    var touching = false
    var targetHue = 0.0              // 0 = green … 1 = pink / violet
    private(set) var hue = 0.0
    private(set) var flare = 0.0
    private var last: Date?

    var brightness: Double { 0.65 + 0.45 * flare }

    var bottomColor: (Double, Double, Double) {
        mix((0.2, 1, 0.5), (1, 0.3, 0.65), hue)
    }
    var topColor: (Double, Double, Double) {
        mix((0.45, 0.2, 0.9), (0.35, 0.3, 1), hue)
    }

    func step(now: Date) {
        let dt = last.map { min(0.1, now.timeIntervalSince($0)) } ?? 0
        last = now
        hue += (min(1, max(0, targetHue)) - hue) * min(1, dt * 2.5)
        flare += ((touching ? 1 : 0) - flare) * min(1, dt * (touching ? 4 : 1.2))
    }

    private func mix(_ a: (Double, Double, Double), _ b: (Double, Double, Double), _ k: Double) -> (Double, Double, Double) {
        (a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k, a.2 + (b.2 - a.2) * k)
    }
}

// MARK: - Deterministic random generator

private struct AuroraRNG: RandomNumberGenerator {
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
    NorthernLightsView()
}
