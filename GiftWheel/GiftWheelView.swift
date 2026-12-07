//
//  GiftWheelView.swift
//  Can't decide on a gift? Spin the wheel. Tap or flick to spin, it ticks past every peg
//  and slows down until it picks one. SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • 8 festive segments with gift ideas, pegs around the rim and a gold hub with a bow.
//  • Tap (or flick) to spin. The wheel eases out over a few seconds, the pointer flaps
//    every time a peg passes and you feel a tick on each one.
//  • When it stops, the picked gift pops up under the wheel.
//  • Change the list in `GiftWheelView.gifts` to make it your own.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { GiftWheelView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct GiftWheelView: View {
    static let gifts = ["socks", "candle", "a book", "mug", "pajamas", "puzzle", "chocolate", "a hug"]

    @State private var spin = Spin(start: .distantPast, from: 0, to: 0, duration: 1)
    @State private var ticks = 0
    @State private var lastPeg = 0
    @State private var picks = 0

    struct Spin {
        var start: Date
        var from, to: Double          // radians, clockwise
        var duration: Double

        func angle(at now: Date) -> Double {
            let u = min(1, max(0, now.timeIntervalSince(start) / duration))
            let e = 1 - pow(1 - u, 3)  // ease out
            return from + (to - from) * e
        }
        func speed(at now: Date) -> Double {
            let u = min(1, max(0, now.timeIntervalSince(start) / duration))
            return 3 * pow(1 - u, 2) * (to - from) / duration
        }
        func isDone(at now: Date) -> Bool { now.timeIntervalSince(start) >= duration }
    }

    private var segment: Double { 2 * .pi / Double(Self.gifts.count) }
    private static let pegsPerSegment = 2

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context, size: size, now: timeline.date)
            }
            .onChange(of: timeline.date) { _, now in
                let pegs = Int(floor(spin.angle(at: now) / (segment / Double(Self.pegsPerSegment))))
                if pegs != lastPeg { lastPeg = pegs; ticks += 1 }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture { startSpin() }
        .sensoryFeedback(.selection, trigger: ticks)
        .sensoryFeedback(.success, trigger: picks)
    }

    private func startSpin() {
        let now = Date()
        guard spin.isDone(at: now) else { return }
        let current = spin.angle(at: now)
        let pick = Int.random(in: 0..<Self.gifts.count)
        // Land in the middle area of the picked segment (under the pointer at the top)
        let landing = -(Double(pick) + Double.random(in: 0.25...0.75)) * segment
        var target = landing
        while target < current + 2 * .pi * 4 { target += 2 * .pi }
        target += 2 * .pi * Double(Int.random(in: 0...1))
        let duration = Double.random(in: 3.6...4.4)
        spin = Spin(start: now, from: current, to: target, duration: duration)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { picks += 1 }
    }

    private func picked(at angle: Double) -> Int {
        var a = (-angle).truncatingRemainder(dividingBy: 2 * .pi)
        if a < 0 { a += 2 * .pi }
        return Int(a / segment) % Self.gifts.count
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        let center = CGPoint(x: w / 2, y: h * 0.47)
        let R = min(w * 0.43, h * 0.3)
        let angle = spin.angle(at: now)

        // Background: deep green with slow snow
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .radialGradient(Gradient(colors: [Color(red: 0.08, green: 0.32, blue: 0.2), Color(red: 0.02, green: 0.12, blue: 0.08)]),
                                           center: center, startRadius: 0, endRadius: h * 0.7))
        var snow = Path()
        for i in 0..<60 {
            let fx = Double((i * 7919) % 1000) / 1000, fy = Double((i * 104_729) % 1000) / 1000
            let r = 1.5 + Double(i % 3)
            let x = (fx * w + sin(t * 0.7 + Double(i)) * 10)
            let y = (fy * h + t * (18 + Double(i % 5) * 6)).truncatingRemainder(dividingBy: h)
            snow.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        }
        context.fill(snow, with: .color(.white.opacity(0.35)))

        // Shadow and rim
        context.fill(Path(ellipseIn: CGRect(x: center.x - R * 1.08, y: center.y - R * 1.04, width: R * 2.16, height: R * 2.16)),
                     with: .color(.black.opacity(0.35)))
        context.fill(Path(ellipseIn: CGRect(x: center.x - R * 1.06, y: center.y - R * 1.06, width: R * 2.12, height: R * 2.12)),
                     with: .color(Color(red: 0.95, green: 0.75, blue: 0.3)))

        // The wheel
        var wheel = context
        wheel.translateBy(x: center.x, y: center.y)
        wheel.rotate(by: .radians(angle))
        for (i, gift) in Self.gifts.enumerated() {
            let a0 = -Double.pi / 2 + Double(i) * segment, a1 = a0 + segment
            var slice = Path()
            slice.move(to: .zero)
            slice.addLine(to: CGPoint(x: cos(a0) * R, y: sin(a0) * R))
            for k in 1...16 {
                let a = a0 + (a1 - a0) * Double(k) / 16
                slice.addLine(to: CGPoint(x: cos(a) * R, y: sin(a) * R))
            }
            slice.closeSubpath()
            let style = Self.styles[i % Self.styles.count]
            wheel.fill(slice, with: .color(style.fill))
            wheel.stroke(slice, with: .color(.white.opacity(0.5)), lineWidth: 2)

            var label = wheel
            label.rotate(by: .radians(a0 + segment / 2))
            label.draw(Text(gift).font(.system(size: R * 0.12, weight: .heavy, design: .rounded)).foregroundStyle(style.text),
                       at: CGPoint(x: R * 0.62, y: 0), anchor: .center)
        }
        // Pegs
        let pegCount = Self.gifts.count * Self.pegsPerSegment
        for k in 0..<pegCount {
            let a = -Double.pi / 2 + Double(k) * 2 * .pi / Double(pegCount)
            let p = CGPoint(x: cos(a) * R * 0.95, y: sin(a) * R * 0.95)
            wheel.fill(Path(ellipseIn: CGRect(x: p.x - R * 0.025, y: p.y - R * 0.025, width: R * 0.05, height: R * 0.05)),
                       with: .color(Color(red: 1, green: 0.88, blue: 0.5)))
        }

        // Hub with a bow
        let hub = R * 0.16
        context.fill(Path(ellipseIn: CGRect(x: center.x - hub, y: center.y - hub, width: 2 * hub, height: 2 * hub)),
                     with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.9, blue: 0.55), Color(red: 0.85, green: 0.6, blue: 0.2)]),
                                           center: CGPoint(x: center.x - hub * 0.3, y: center.y - hub * 0.3), startRadius: 0, endRadius: hub * 1.4))
        let bowColor = Color(red: 0.85, green: 0.1, blue: 0.15)
        for side in [-1.0, 1.0] {
            var loop = Path()
            loop.move(to: center)
            loop.addQuadCurve(to: CGPoint(x: center.x + side * hub * 0.9, y: center.y + hub * 0.35), control: CGPoint(x: center.x + side * hub * 1.1, y: center.y - hub * 0.9))
            loop.closeSubpath()
            context.fill(loop, with: .color(bowColor))
        }
        context.fill(Path(ellipseIn: CGRect(x: center.x - hub * 0.2, y: center.y - hub * 0.2, width: hub * 0.4, height: hub * 0.4)), with: .color(bowColor))

        // Pointer at the top: flaps back when a peg passes
        let pegAngle = 2 * .pi / Double(pegCount)
        var f = (angle / pegAngle).truncatingRemainder(dividingBy: 1)
        if f < 0 { f += 1 }
        let speed = min(1, spin.speed(at: now) / 6)
        let flap = -0.45 * exp(-f * 6) * speed
        var pointer = context
        let pivot = CGPoint(x: center.x, y: center.y - R * 1.13)
        pointer.translateBy(x: pivot.x, y: pivot.y)
        pointer.rotate(by: .radians(flap))
        var tri = Path()
        tri.move(to: CGPoint(x: -R * 0.08, y: 0))
        tri.addLine(to: CGPoint(x: R * 0.08, y: 0))
        tri.addLine(to: CGPoint(x: 0, y: R * 0.2))
        tri.closeSubpath()
        pointer.fill(tri, with: .color(Color(red: 0.85, green: 0.1, blue: 0.15)))
        pointer.stroke(tri, with: .color(.white), lineWidth: 2.5)
        context.fill(Path(ellipseIn: CGRect(x: pivot.x - R * 0.04, y: pivot.y - R * 0.04, width: R * 0.08, height: R * 0.08)), with: .color(.white))

        // Result pops up when the wheel stops
        if spin.isDone(at: now) && spin.to != spin.from {
            let since = now.timeIntervalSince(spin.start) - spin.duration
            let q = min(1, since / 0.35) - 1
            let pop = max(0.01, 1 + 2.7 * q * q * q + 1.7 * q * q)
            let gift = Self.gifts[picked(at: angle)]
            var label = context
            let at = CGPoint(x: w / 2, y: center.y + R * 1.38)
            label.translateBy(x: at.x, y: at.y)
            label.scaleBy(x: pop, y: pop)
            label.draw(Text(gift).font(.system(size: R * 0.24, weight: .black, design: .rounded)).foregroundStyle(.white),
                       at: .zero, anchor: .center)
        } else if spin.to == spin.from {
            context.draw(Text("tap to spin").font(.system(size: R * 0.11, weight: .semibold, design: .rounded)).foregroundStyle(.white.opacity(0.7)),
                         at: CGPoint(x: w / 2, y: center.y + R * 1.38), anchor: .center)
        }
    }

    private struct SegmentStyle { let fill: Color; let text: Color }
    private static let styles = [
        SegmentStyle(fill: Color(red: 0.8, green: 0.1, blue: 0.15), text: .white),
        SegmentStyle(fill: Color(red: 0.98, green: 0.95, blue: 0.88), text: Color(red: 0.7, green: 0.1, blue: 0.15)),
        SegmentStyle(fill: Color(red: 0.1, green: 0.45, blue: 0.25), text: .white),
        SegmentStyle(fill: Color(red: 0.95, green: 0.75, blue: 0.3), text: Color(red: 0.35, green: 0.15, blue: 0.05))
    ]
}

#Preview {
    GiftWheelView()
}
