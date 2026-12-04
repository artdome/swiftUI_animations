//
//  TreeLightsView.swift
//  A Christmas tree with a garland that has 4 light modes. Tap to switch.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • 6 draped garland strands, about 80 glowing bulbs, a star on top and gifts underneath.
//  • Tap anywhere to switch the mode. The new mode runs down the tree from the star like a wave.
//      1. cozy: warm white, soft twinkle
//      2. classic: red, green, blue, yellow, two groups fading in turns
//      3. chase: colours running up the strands
//      4. rainbow party: rainbow wave with random sparkles
//  • The floor under the tree picks up the colour of the lights.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { TreeLightsView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct TreeLightsView: View {
    @State private var mode = 0
    @State private var previousMode = 0
    @State private var switchedAt = Date.distantPast
    @State private var taps = 0

    static let modeCount = 4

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
            previousMode = mode
            mode = (mode + 1) % Self.modeCount
            switchedAt = Date()
            taps += 1
        }
        .sensoryFeedback(.selection, trigger: taps)
    }

    // MARK: - Light modes

    private struct Light { var color: Color; var r, g, b: Double; var level: Double }

    private static func light(mode: Int, bulb: Bulb, t: Double) -> Light {
        switch mode {
        case 0: // cozy
            let level = 0.72 + 0.28 * sin(t * 2.1 + bulb.phase * 6)
            return Light(color: .init(red: 1, green: 0.78, blue: 0.45), r: 1, g: 0.78, b: 0.45, level: level)
        case 1: // classic
            let c = Self.classic[bulb.index % 4]
            let level = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2.4 + Double(bulb.index % 2) * .pi))
            return Light(color: Color(red: c.0, green: c.1, blue: c.2), r: c.0, g: c.1, b: c.2, level: level)
        case 2: // chase
            let c = Self.party[bulb.index % 5]
            let wave = 0.5 + 0.5 * sin(Double(bulb.order) * 0.55 - t * 9)
            let level = 0.25 + 0.75 * wave * wave * wave
            return Light(color: Color(red: c.0, green: c.1, blue: c.2), r: c.0, g: c.1, b: c.2, level: level)
        default: // rainbow party
            var hue = (bulb.u * 1.3 + bulb.x * 0.4 - t * 0.7).truncatingRemainder(dividingBy: 1)
            if hue < 0 { hue += 1 }
            let (r, g, b) = Self.hsv(hue, 0.85, 1)
            let sparkle = sin(t * 13 + bulb.phase * 40) > 0.85 ? 0.3 : 0
            return Light(color: Color(red: r, green: g, blue: b), r: r, g: g, b: b, level: 0.65 + sparkle)
        }
    }

    private static let classic: [(Double, Double, Double)] = [(1, 0.15, 0.15), (0.15, 0.9, 0.3), (0.25, 0.45, 1), (1, 0.8, 0.15)]
    private static let party: [(Double, Double, Double)] = [(1, 0.2, 0.3), (1, 0.75, 0.1), (0.2, 1, 0.45), (0.2, 0.7, 1), (0.85, 0.3, 1)]

    private static func hsv(_ h: Double, _ s: Double, _ v: Double) -> (Double, Double, Double) {
        let i = Int(h * 6) % 6, f = h * 6 - Double(Int(h * 6))
        let p = v * (1 - s), q = v * (1 - f * s), tt = v * (1 - (1 - f) * s)
        switch i {
        case 0: return (v, tt, p)
        case 1: return (q, v, p)
        case 2: return (p, v, tt)
        case 3: return (p, q, v)
        case 4: return (tt, p, v)
        default: return (v, p, q)
        }
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        let sinceSwitch = now.timeIntervalSince(switchedAt)

        let top = h * 0.21, height = h * 0.58
        let unit = min(w, height * 0.8)
        func pt(_ x: Double, _ u: Double) -> CGPoint { CGPoint(x: w / 2 + x * unit, y: top + u * height) }

        // Work out every bulb's light first (also used for the floor glow)
        var lights: [Light] = []
        lights.reserveCapacity(Self.bulbs.count)
        var avg = (0.0, 0.0, 0.0)
        for bulb in Self.bulbs {
            let reach = bulb.u * 0.55                       // the wave reaches lower bulbs later
            let useNew = sinceSwitch >= reach
            var l = Self.light(mode: useNew ? mode : previousMode, bulb: bulb, t: t)
            let flash = sinceSwitch - reach
            if flash >= 0 && flash < 0.4 { l.level += 0.45 * exp(-flash * 10) }
            lights.append(l)
            avg.0 += l.r * l.level; avg.1 += l.g * l.level; avg.2 += l.b * l.level
        }
        let n = Double(max(1, lights.count))
        avg = (avg.0 / n, avg.1 / n, avg.2 / n)

        // Room
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: [Color(red: 0.03, green: 0.04, blue: 0.09), Color(red: 0.06, green: 0.05, blue: 0.08)]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
        // Floor glow in the colour of the lights
        let floorY = top + height * 1.04
        context.fill(Path(ellipseIn: CGRect(x: w / 2 - unit * 0.75, y: floorY - unit * 0.12, width: unit * 1.5, height: unit * 0.3)),
                     with: .radialGradient(Gradient(colors: [Color(red: avg.0, green: avg.1, blue: avg.2).opacity(0.45), .clear]),
                                           center: CGPoint(x: w / 2, y: floorY + unit * 0.03), startRadius: 0, endRadius: unit * 0.75))

        // Trunk and tree
        context.fill(Path(CGRect(x: w / 2 - unit * 0.05, y: top + height * 0.9, width: unit * 0.1, height: height * 0.12)),
                     with: .color(Color(red: 0.25, green: 0.14, blue: 0.07)))
        for tier in Self.tiers {
            var p = Path()
            p.move(to: pt(0, tier.top))
            let hw = Self.halfWidth(tier.bottom) + 0.03
            p.addLine(to: pt(hw, tier.bottom))
            let scallops = 5
            for k in 0..<scallops {
                let x0 = hw - 2 * hw * Double(k) / Double(scallops)
                let x1 = hw - 2 * hw * Double(k + 1) / Double(scallops)
                p.addQuadCurve(to: pt(x1, tier.bottom), control: pt((x0 + x1) / 2, tier.bottom + 0.035))
            }
            p.closeSubpath()
            context.fill(p, with: .linearGradient(Gradient(colors: [Color(red: 0.05, green: 0.3, blue: 0.16), Color(red: 0.02, green: 0.16, blue: 0.09)]),
                                                  startPoint: pt(-hw, 0), endPoint: pt(hw, 0)))
        }

        // Gifts
        for g in Self.gifts {
            let r = CGRect(x: w / 2 + g.x * unit, y: floorY - g.h * unit, width: g.w * unit, height: g.h * unit)
            context.fill(Path(roundedRect: r, cornerRadius: 3), with: .color(g.color))
            context.fill(Path(CGRect(x: r.midX - unit * 0.012, y: r.minY, width: unit * 0.024, height: r.height)), with: .color(g.ribbon))
            let bow = unit * 0.03
            context.fill(Path(ellipseIn: CGRect(x: r.midX - bow * 1.6, y: r.minY - bow * 0.8, width: bow * 1.6, height: bow)), with: .color(g.ribbon))
            context.fill(Path(ellipseIn: CGRect(x: r.midX, y: r.minY - bow * 0.8, width: bow * 1.6, height: bow)), with: .color(g.ribbon))
        }

        // Wires
        for strand in Self.strands {
            var wire = Path()
            for (k, b) in strand.enumerated() {
                if k == 0 { wire.move(to: pt(b.x, b.u)) } else { wire.addLine(to: pt(b.x, b.u)) }
            }
            context.stroke(wire, with: .color(.black.opacity(0.55)), lineWidth: 1.2)
        }

        // Glow (additive) then bulbs
        context.drawLayer { glow in
            glow.blendMode = .plusLighter
            glow.addFilter(.blur(radius: unit * 0.025))
            for (bulb, l) in zip(Self.bulbs, lights) {
                let c = pt(bulb.x, bulb.u), r = unit * 0.035 * min(1.6, l.level)
                glow.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                          with: .color(l.color.opacity(min(1, 0.75 * l.level))))
            }
        }
        for (bulb, l) in zip(Self.bulbs, lights) {
            let c = pt(bulb.x, bulb.u), r = unit * 0.011
            let k = min(1, l.level)
            context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 1.2, width: 2 * r, height: 2.4 * r)),
                         with: .color(Color(red: 0.25 + 0.75 * l.r * k + 0.3 * k, green: 0.25 + 0.75 * l.g * k + 0.3 * k, blue: 0.25 + 0.75 * l.b * k + 0.3 * k)))
        }

        // Star
        let starC = pt(0, -0.02)
        let pulse = 0.8 + 0.2 * sin(t * 3)
        context.drawLayer { glow in
            glow.blendMode = .plusLighter
            glow.addFilter(.blur(radius: unit * 0.05))
            glow.fill(Path(ellipseIn: CGRect(x: starC.x - unit * 0.1, y: starC.y - unit * 0.1, width: unit * 0.2, height: unit * 0.2)),
                      with: .color(Color(red: 1, green: 0.8, blue: 0.3).opacity(0.7 * pulse)))
        }
        var star = Path()
        for k in 0..<10 {
            let a = -Double.pi / 2 + Double(k) * .pi / 5
            let rr = unit * (k % 2 == 0 ? 0.065 : 0.027)
            let p = CGPoint(x: starC.x + cos(a) * rr, y: starC.y + sin(a) * rr)
            if k == 0 { star.move(to: p) } else { star.addLine(to: p) }
        }
        star.closeSubpath()
        context.fill(star, with: .color(Color(red: 1, green: 0.85, blue: 0.4)))
    }

    // MARK: - Fixed geometry (tree units: x = across, u = 0 at the top … 1 at the bottom)

    private struct Bulb { let x, u, phase: Double; let index, order: Int }
    private struct Tier { let top, bottom: Double }
    private struct Gift { let x, w, h: Double; let color, ribbon: Color }

    private static func halfWidth(_ u: Double) -> Double { 0.04 + 0.36 * u }

    private static let tiers = [Tier(top: 0, bottom: 0.32), Tier(top: 0.16, bottom: 0.55), Tier(top: 0.36, bottom: 0.76), Tier(top: 0.55, bottom: 0.95)]

    /// 6 strands draped across the tree, sagging between the ends.
    private static let strands: [[Bulb]] = {
        var rng = TreeRNG(seed: 5)
        var out: [[Bulb]] = []
        var index = 0
        for s in 0..<6 {
            let u0 = 0.14 + Double(s) * 0.135
            let leftToRight = s % 2 == 0
            let count = 8 + s * 2
            var strand: [Bulb] = []
            for k in 0..<count {
                let f = (Double(k) + 0.5) / Double(count)
                let uLine = u0 + (leftToRight ? f : 1 - f) * 0.08
                let u = uLine + 0.05 * sin(f * .pi)                       // the sag
                let hw = halfWidth(u) * 0.92
                let x = -hw + 2 * hw * f
                strand.append(Bulb(x: x, u: u, phase: .random(in: 0...1, using: &rng), index: index, order: 0))
                index += 1
            }
            out.append(strand)
        }
        // order = position along the whole garland, from the bottom up (for the chase)
        var order = 0
        var result = out
        for s in stride(from: out.count - 1, through: 0, by: -1) {
            for k in 0..<out[s].count {
                let b = out[s][k]
                result[s][k] = Bulb(x: b.x, u: b.u, phase: b.phase, index: b.index, order: order)
                order += 1
            }
        }
        return result
    }()

    private static let bulbs: [Bulb] = strands.flatMap { $0 }

    private static let gifts = [
        Gift(x: -0.42, w: 0.2, h: 0.14, color: Color(red: 0.75, green: 0.12, blue: 0.15), ribbon: Color(red: 1, green: 0.85, blue: 0.4)),
        Gift(x: -0.2, w: 0.14, h: 0.1, color: Color(red: 0.15, green: 0.3, blue: 0.7), ribbon: Color(red: 1, green: 0.85, blue: 0.4)),
        Gift(x: 0.18, w: 0.22, h: 0.12, color: Color(red: 0.95, green: 0.75, blue: 0.25), ribbon: Color(red: 0.8, green: 0.1, blue: 0.15))
    ]
}

// MARK: - Deterministic random generator

private struct TreeRNG: RandomNumberGenerator {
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
    TreeLightsView()
}
