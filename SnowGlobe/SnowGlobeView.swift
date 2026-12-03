//
//  SnowGlobeView.swift
//  A snow globe you can shake. Shake the phone (or tap) and the snow swirls up, then settles.
//  SwiftUI Canvas + CoreMotion, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • A glass globe on a wooden base, a tiny snowy village inside: a cabin with warm windows,
//    pine trees and a snowman. Cosy blurred lights in the background.
//  • Shake your iPhone (CoreMotion) or tap the screen: the globe wobbles, 260 snowflakes
//    swirl up and then drift down slowly and settle on the ground again.
//  • The simulator has no motion sensor, so there a tap does the shake.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { SnowGlobeView() }
//    then run on an iPhone and shake it, or tap in the simulator.
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI
import CoreMotion

struct SnowGlobeView: View {
    @State private var sim = GlobeSimulation()
    @State private var shakes = 0

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                if sim.step(now: timeline.date) { /* a real shake was detected this frame */ }
                draw(context, size: size, now: timeline.date)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture {
            sim.shake(now: Date())
            shakes += 1
        }
        .onAppear { sim.startMotion { shakes += 1 } }
        .onDisappear { sim.stopMotion() }
        .sensoryFeedback(.impact(weight: .medium), trigger: shakes)
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)

        // Cosy room: dark warm background with blurred lights
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .radialGradient(Gradient(colors: [Color(red: 0.2, green: 0.1, blue: 0.08), Color(red: 0.05, green: 0.03, blue: 0.04)]),
                                           center: CGPoint(x: w / 2, y: h * 0.45), startRadius: 0, endRadius: h * 0.7))
        context.drawLayer { bokeh in
            bokeh.addFilter(.blur(radius: 14))
            for b in Self.bokeh {
                let pulse = 0.6 + 0.4 * sin(t * 0.8 + b.phase)
                let r = b.r
                bokeh.fill(Path(ellipseIn: CGRect(x: b.x * w - r, y: b.y * h - r, width: 2 * r, height: 2 * r)),
                           with: .color(b.color.opacity(0.35 * pulse)))
            }
        }

        let R = min(w * 0.4, h * 0.25)
        let center = CGPoint(x: w / 2, y: h * 0.47)
        let tilt = sim.wobble(now: now)

        // Wooden base (does not wobble)
        let baseTop = Double(center.y) + R * 0.78
        var base = Path()
        base.move(to: CGPoint(x: w / 2 - R * 0.78, y: baseTop))
        base.addLine(to: CGPoint(x: w / 2 + R * 0.78, y: baseTop))
        base.addLine(to: CGPoint(x: w / 2 + R * 0.95, y: baseTop + R * 0.42))
        base.addLine(to: CGPoint(x: w / 2 - R * 0.95, y: baseTop + R * 0.42))
        base.closeSubpath()
        context.fill(Path(ellipseIn: CGRect(x: w / 2 - R * 1.1, y: baseTop + R * 0.32, width: R * 2.2, height: R * 0.25)),
                     with: .color(.black.opacity(0.45)))
        context.fill(base, with: .linearGradient(Gradient(colors: [Color(red: 0.45, green: 0.24, blue: 0.1), Color(red: 0.25, green: 0.12, blue: 0.05)]),
                                                 startPoint: CGPoint(x: w / 2 - R, y: 0), endPoint: CGPoint(x: w / 2 + R, y: 0)))
        context.fill(Path(CGRect(x: w / 2 - R * 0.84, y: baseTop + R * 0.12, width: R * 1.68, height: R * 0.07)),
                     with: .color(Color(red: 0.9, green: 0.7, blue: 0.3)))

        // Globe, rotated by the wobble around the point where it sits on the base
        var g = context
        g.translateBy(x: center.x, y: baseTop)
        g.rotate(by: .radians(tilt))
        g.translateBy(x: -center.x, y: -baseTop)

        let globe = Path(ellipseIn: CGRect(x: center.x - R, y: center.y - R, width: 2 * R, height: 2 * R))
        var inside = g
        inside.clip(to: globe)
        inside.fill(globe, with: .radialGradient(Gradient(colors: [Color(red: 0.25, green: 0.35, blue: 0.55), Color(red: 0.08, green: 0.12, blue: 0.25)]),
                                                 center: CGPoint(x: center.x, y: center.y - R * 0.3), startRadius: 0, endRadius: R * 1.2))
        drawVillage(inside, center: center, R: R, t: t)

        // Snow
        var settled = Path(), flying = Path()
        for p in sim.particles {
            let x = Double(center.x) + p.x * R, y = Double(center.y) + p.y * R
            let s = p.size * R / 140
            let rect = CGRect(x: x - s, y: y - s, width: 2 * s, height: 2 * s)
            if p.resting { settled.addEllipse(in: rect) } else { flying.addEllipse(in: rect) }
        }
        inside.fill(settled, with: .color(.white.opacity(0.9)))
        inside.fill(flying, with: .color(.white.opacity(0.95)))

        // Glass: rim and reflections
        g.stroke(globe, with: .color(.white.opacity(0.25)), lineWidth: 2)
        var shine = Path()
        shine.addArc(center: center, radius: R * 0.86, startAngle: .degrees(200), endAngle: .degrees(250), clockwise: false)
        g.stroke(shine, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: R * 0.06, lineCap: .round))
        g.fill(Path(ellipseIn: CGRect(x: center.x + R * 0.42, y: center.y - R * 0.55, width: R * 0.12, height: R * 0.2)),
               with: .color(.white.opacity(0.25)))
    }

    /// The tiny scene inside the globe, in globe units (R = radius).
    private func drawVillage(_ ctx: GraphicsContext, center c: CGPoint, R: Double, t: Double) {
        let cx = Double(c.x), cy = Double(c.y)
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: cx + x * R, y: cy + y * R) }

        // Snowy ground (matches GlobeSimulation.groundY)
        var ground = Path()
        ground.move(to: pt(-1, 1))
        for i in 0...40 {
            let x = -1 + 2 * Double(i) / 40
            ground.addLine(to: pt(x, GlobeSimulation.groundY(x)))
        }
        ground.addLine(to: pt(1, 1))
        ground.closeSubpath()

        // Pine trees
        for (x, s) in [(-0.55, 0.32), (-0.35, 0.24), (0.6, 0.28)] {
            let base = GlobeSimulation.groundY(x)
            var tree = Path()
            for k in 0..<3 {
                let top = base - s * (1 - Double(k) * 0.28)
                let half = s * (0.22 + Double(k) * 0.08)
                tree.move(to: pt(x, top))
                tree.addLine(to: pt(x + half, top + s * 0.4))
                tree.addLine(to: pt(x - half, top + s * 0.4))
                tree.closeSubpath()
            }
            ctx.fill(tree, with: .color(Color(red: 0.08, green: 0.35, blue: 0.2)))
        }

        // Cabin with glowing windows
        let hx = 0.08, hb = GlobeSimulation.groundY(hx)
        ctx.fill(Path(CGRect(x: cx + (hx - 0.2) * R, y: cy + (hb - 0.26) * R, width: 0.4 * R, height: 0.26 * R)),
                 with: .color(Color(red: 0.45, green: 0.22, blue: 0.12)))
        var roof = Path()
        roof.move(to: pt(hx - 0.26, hb - 0.24)); roof.addLine(to: pt(hx, hb - 0.44)); roof.addLine(to: pt(hx + 0.26, hb - 0.24)); roof.closeSubpath()
        ctx.fill(roof, with: .color(.white))
        let flicker = 0.85 + 0.15 * sin(t * 7) * sin(t * 2.3)
        for wx in [hx - 0.12, hx + 0.05] {
            let r = CGRect(x: cx + wx * R, y: cy + (hb - 0.18) * R, width: 0.07 * R, height: 0.07 * R)
            ctx.fill(Path(ellipseIn: r.insetBy(dx: -0.05 * R, dy: -0.05 * R)),
                     with: .radialGradient(Gradient(colors: [Color(red: 1, green: 0.75, blue: 0.3).opacity(0.6 * flicker), .clear]),
                                           center: CGPoint(x: r.midX, y: r.midY), startRadius: 0, endRadius: 0.09 * R))
            ctx.fill(Path(r), with: .color(Color(red: 1, green: 0.8, blue: 0.35).opacity(flicker)))
        }

        // Snowman
        let sx = 0.4, sb = GlobeSimulation.groundY(sx)
        ctx.fill(Path(ellipseIn: CGRect(x: cx + (sx - 0.07) * R, y: cy + (sb - 0.13) * R, width: 0.14 * R, height: 0.13 * R)), with: .color(.white))
        ctx.fill(Path(ellipseIn: CGRect(x: cx + (sx - 0.05) * R, y: cy + (sb - 0.22) * R, width: 0.1 * R, height: 0.1 * R)), with: .color(.white))
        ctx.fill(Path(CGRect(x: cx + (sx - 0.055) * R, y: cy + (sb - 0.14) * R, width: 0.11 * R, height: 0.02 * R)), with: .color(Color(red: 0.85, green: 0.15, blue: 0.2)))

        ctx.fill(ground, with: .linearGradient(Gradient(colors: [.white, Color(red: 0.8, green: 0.86, blue: 0.95)]),
                                               startPoint: pt(0, 0.5), endPoint: pt(0, 1)))
    }

    // MARK: - Background lights (fixed)

    private struct Bokeh { let x, y, r, phase: Double; let color: Color }

    private static let bokeh: [Bokeh] = {
        var rng = GlobeRNG(seed: 12)
        let colors = [Color(red: 1, green: 0.7, blue: 0.3), Color(red: 1, green: 0.45, blue: 0.3), Color(red: 1, green: 0.85, blue: 0.5)]
        return (0..<14).map { i in
            Bokeh(x: .random(in: 0..<1, using: &rng), y: .random(in: 0..<1, using: &rng), r: .random(in: 18...45, using: &rng),
                  phase: .random(in: 0...6, using: &rng), color: colors[i % 3])
        }
    }()
}

// MARK: - Snow physics and shake detection

final class GlobeSimulation {
    struct Particle {
        var x, y, vx, vy: Double            // in globe units: the globe is the unit circle
        var size: Double
        var resting: Bool
    }

    private(set) var particles: [Particle] = []
    private var last: Date?
    private var lastShake = Date.distantPast
    private let motion = CMMotionManager()
    private var onShake: (() -> Void)?

    init() {
        var rng = GlobeRNG(seed: 99)
        particles = (0..<260).map { _ in
            let x = Double.random(in: -0.9...0.9, using: &rng)
            return Particle(x: x, y: GlobeSimulation.groundY(x) - Double.random(in: 0...0.02, using: &rng),
                            vx: 0, vy: 0, size: .random(in: 1.4...3, using: &rng), resting: true)
        }
    }

    /// Height of the snowy ground inside the globe at x (globe units).
    static func groundY(_ x: Double) -> Double {
        0.5 + 0.06 * cos(x * 2.2) + 0.03 * sin(x * 5 + 1)
    }

    func startMotion(onShake: @escaping () -> Void) {
        self.onShake = onShake
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60
        motion.startDeviceMotionUpdates()
    }

    func stopMotion() { motion.stopDeviceMotionUpdates() }

    func shake(now: Date) {
        lastShake = now
        for i in particles.indices {
            let p = particles[i]
            // Swirl around the centre plus a kick upwards
            particles[i].vx = -p.y * Double.random(in: 1...2.2) + Double.random(in: -2.2...2.2)
            particles[i].vy = p.x * Double.random(in: 1...2.2) - Double.random(in: 1.5...3.4)
            particles[i].resting = false
        }
    }

    /// How far the globe is tilted right now: a quick wobble that dies out.
    func wobble(now: Date) -> Double {
        let a = now.timeIntervalSince(lastShake)
        guard a >= 0, a < 1.5 else { return 0 }
        return 0.14 * sin(a * 16) * exp(-a * 3.5)
    }

    /// Moves the snow one frame. Returns true if a real shake was detected.
    @discardableResult
    func step(now: Date) -> Bool {
        let dt = last.map { min(1.0 / 30, max(0, now.timeIntervalSince($0))) } ?? 0
        last = now

        var shook = false
        if let a = motion.deviceMotion?.userAcceleration,
           (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot() > 1.3,
           now.timeIntervalSince(lastShake) > 0.4 {
            shake(now: now)
            onShake?()
            shook = true
        }

        let drag = exp(-dt * 2.2)
        for i in particles.indices where !particles[i].resting {
            var p = particles[i]
            p.vx *= drag
            p.vy = p.vy * drag + 0.6 * dt                       // gentle gravity in water
            p.vx += sin(p.y * 9 + p.size * 3) * 0.3 * dt        // a little flutter
            p.x += p.vx * dt
            p.y += p.vy * dt
            // Stay inside the glass
            let d = (p.x * p.x + p.y * p.y).squareRoot()
            if d > 0.95 {
                p.x *= 0.95 / d; p.y *= 0.95 / d
                let dot = (p.vx * p.x + p.vy * p.y) / 0.95
                p.vx -= 1.6 * dot * p.x / 0.95
                p.vy -= 1.6 * dot * p.y / 0.95
            }
            // Land on the snow
            if p.y >= Self.groundY(p.x) - 0.01 && p.vy > 0 {
                p.y = Self.groundY(p.x) - Double.random(in: 0...0.02)
                p.vx = 0; p.vy = 0
                p.resting = true
            }
            particles[i] = p
        }
        return shook
    }
}

// MARK: - Deterministic random generator

private struct GlobeRNG: RandomNumberGenerator {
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
    SnowGlobeView()
}
