//
//  SparklerView.swift
//  Write with a sparkler. Drag your finger and it leaves a glowing trail, like a long-exposure photo.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • A night sky, blurry town lights and dark pines.
//  • Drag to write: a warm glowing line follows the burning tip, which throws off sparks.
//  • The writing stays for a few seconds after you lift your finger, then fades out.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { SparklerView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct SparklerView: View {
    struct Stroke { var points: [CGPoint]; var endedAt: Date? }

    @State private var strokes: [Stroke] = []
    @State private var tip = CGPoint(x: 300, y: 520)
    @State private var drawing = false
    @State private var started = 0

    static let hold = 3.0, fade = 0.8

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
                .onChanged { v in
                    if !drawing {
                        strokes.removeAll { s in s.endedAt.map { Date().timeIntervalSince($0) > Self.hold + Self.fade } ?? false }
                        strokes.append(Stroke(points: [v.location], endedAt: nil)); drawing = true; started += 1 }
                    else { strokes[strokes.count - 1].points.append(v.location) }
                    tip = v.location
                }
                .onEnded { _ in
                    if !strokes.isEmpty { strokes[strokes.count - 1].endedAt = Date() }
                    drawing = false
                }
        )
        .sensoryFeedback(.impact(weight: .light), trigger: started)
    }

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = size.width, h = size.height
        let t = now.timeIntervalSinceReferenceDate
        // Night
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.02, green: 0.02, blue: 0.06), Color(red: 0.06, green: 0.05, blue: 0.1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        var stars = Path()
        for s in Self.stars { stars.addEllipse(in: CGRect(x: s.x * w, y: s.y * h * 0.57, width: s.r, height: s.r)) }
        context.fill(stars, with: .color(.white.opacity(0.5)))
        context.drawLayer { l in
            l.addFilter(.blur(radius: 6))
            for (i, s) in Self.stars.prefix(18).enumerated() {
                let colors: [Color] = [Color(red: 1, green: 0.7, blue: 0.35), Color(red: 1, green: 0.85, blue: 0.6), Color(red: 0.6, green: 0.75, blue: 1)]
                l.fill(Path(ellipseIn: CGRect(x: s.x * w - 8, y: h * (0.69 + s.y * 0.08) - 8, width: 16, height: 16)), with: .color(colors[i % 3].opacity(0.4)))
            }
        }
        var pines = Path()
        pines.move(to: CGPoint(x: 0, y: h * 0.8))
        for i in 0..<14 {
            let x = Double(i) / 14 * w
            pines.addLine(to: CGPoint(x: x + w / 28, y: h * 0.8 - (40 + Double((i * 37) % 50)) * w / 393))
            pines.addLine(to: CGPoint(x: x + w / 14, y: h * 0.8))
        }
        pines.addLine(to: CGPoint(x: w, y: h)); pines.addLine(to: CGPoint(x: 0, y: h)); pines.closeSubpath()
        context.fill(pines, with: .color(Color(red: 0.01, green: 0.01, blue: 0.03)))

        // Light trails
        var visible: [(Path, Double)] = []
        for s in strokes {
            var alpha = 1.0
            if let e = s.endedAt {
                let age = now.timeIntervalSince(e) - Self.hold
                if age > 0 { alpha = max(0, 1 - age / Self.fade) }
            }
            guard alpha > 0, s.points.count > 1 else { continue }
            var p = Path(); p.addLines(s.points)
            visible.append((p, alpha))
        }
        context.drawLayer { glow in
            glow.blendMode = .plusLighter
            glow.addFilter(.blur(radius: 8))
            for (p, a) in visible { glow.stroke(p, with: .color(Color(red: 1, green: 0.55, blue: 0.15).opacity(0.6 * a)), style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round)) }
        }
        for (p, a) in visible { context.stroke(p, with: .color(Color(red: 1, green: 0.93, blue: 0.75).opacity(0.95 * a)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round)) }

        // The sparkler
        var stick = Path(); stick.move(to: tip); stick.addLine(to: CGPoint(x: tip.x + 70 * w / 393, y: tip.y + 190 * w / 393))
        context.stroke(stick, with: .color(Color(red: 0.45, green: 0.45, blue: 0.5)), lineWidth: 2.2)
        context.drawLayer { sparks in
            sparks.blendMode = .plusLighter
            var lines = Path()
            var rng = SparkRNG(seed: UInt64(t * 1000))
            for _ in 0..<70 {
                let age = Double.random(in: 0..<0.28, using: &rng), a = Double.random(in: 0..<(2 * .pi), using: &rng), v = Double.random(in: 60...200, using: &rng)
                let x = tip.x + cos(a) * v * age, y = tip.y + sin(a) * v * age + 60 * age * age
                let len = 6 + v * 0.03
                lines.move(to: CGPoint(x: x, y: y)); lines.addLine(to: CGPoint(x: x - cos(a) * len, y: y - sin(a) * len))
            }
            sparks.stroke(lines, with: .color(Color(red: 1, green: 0.85, blue: 0.5).opacity(0.8)), lineWidth: 1.3)
            sparks.fill(Path(ellipseIn: CGRect(x: tip.x - 40, y: tip.y - 40, width: 80, height: 80)),
                        with: .radialGradient(Gradient(stops: [.init(color: Color(red: 1, green: 0.95, blue: 0.8), location: 0), .init(color: Color(red: 1, green: 0.7, blue: 0.3).opacity(0.6), location: 0.25), .init(color: .clear, location: 1)]),
                                              center: tip, startRadius: 0, endRadius: 40))
        }
        if strokes.isEmpty {
            context.draw(Text("drag to write").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white.opacity(0.7)), at: CGPoint(x: w / 2, y: h * 0.4))
        }
    }

    private struct Star { let x, y, r: Double }
    private static let stars: [Star] = (0..<60).map { i in
        Star(x: Double((i * 7919) % 1000) / 1000, y: Double((i * 104_729) % 1000) / 1000, r: 0.6 + Double(i % 3) * 0.5)
    }
}

private struct SparkRNG: RandomNumberGenerator {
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
    SparklerView()
}
