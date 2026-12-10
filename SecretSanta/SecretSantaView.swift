//
//  SecretSantaView.swift
//  Secret Santa name draw. The envelopes spin like a carousel, get dealt onto the table
//  and flip one by one to show who gives a gift to whom. Nobody ever gets themselves.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Red envelopes with a gold ribbon and a wax seal.
//  • Phases: carousel shuffle → deal into a grid → flip one by one → your card last, with a glow.
//  • Tap to draw again: the cards flip back, gather and a new draw starts.
//  • The draw is a single cycle (Sattolo's shuffle), so nobody gets their own name.
//  • Put your own people in `SecretSantaView.names`. The first name is "you".
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { SecretSantaView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct SecretSantaView: View {
    static let names = ["Me", "Anna", "Max", "Mom", "Kate", "Dad"]

    @State private var start = Date()
    @State private var hadDraw = false
    @State private var gives: [Int] = SecretSantaView.draw()
    @State private var flips = 0

    // Timeline of one draw, in seconds since the tap
    static let gather = 0.8, shuffleEnd = 4.0, dealEnd = 5.2, firstFlip = 5.6, flipGap = 0.55
    static let ringSpeed = 2.094   // rad/s

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                draw(context, size: size, now: timeline.date)
            }
            .onChange(of: timeline.date) { _, now in
                // one haptic per flipped card
                let s = now.timeIntervalSince(start)
                let flipped = (0..<Self.names.count).filter { s >= Self.flipTime(order: $0) }.count
                if flipped != flips { flips = flipped }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture {
            hadDraw = true
            gives = Self.draw()
            start = Date()
            flips = 0
        }
        .sensoryFeedback(.impact(weight: .light), trigger: flips)
        .onAppear { start = Date().addingTimeInterval(-Self.gather) }   // first run skips the gather
    }

    /// Sattolo's algorithm: a random single cycle, so nobody draws themselves.
    static func draw() -> [Int] {
        var p = Array(0..<names.count)
        for i in stride(from: p.count - 1, to: 0, by: -1) {
            p.swapAt(i, Int.random(in: 0..<i))
        }
        return p
    }

    /// Cards flip in grid order, but "Me" (index 0) always goes last.
    static func flipTime(order card: Int) -> Double {
        let n = names.count
        let rank = card == 0 ? n - 1 : card - 1
        return firstFlip + Double(rank) * flipGap
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let s = now.timeIntervalSince(start)
        let n = Self.names.count

        // Table: warm dark red with soft light in the middle
        context.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .radialGradient(Gradient(colors: [Color(red: 0.35, green: 0.08, blue: 0.1), Color(red: 0.1, green: 0.02, blue: 0.04)]),
                                           center: CGPoint(x: w / 2, y: h * 0.48), startRadius: 0, endRadius: h * 0.65))

        let cardW = w * 0.27, cardH = cardW * 1.32
        let cols = 3, rows = (n + cols - 1) / cols
        func gridPoint(_ card: Int) -> CGPoint {
            let slot = (card + n - 1) % n           // "Me" takes the last slot
            let c = slot % cols, r = slot / cols
            let gx = w / 2 + (Double(c) - Double(cols - 1) / 2) * (cardW + w * 0.04)
            let gy = h * 0.5 + (Double(r) - Double(rows - 1) / 2) * (cardH + w * 0.05)
            return CGPoint(x: gx, y: gy)
        }
        func ring(_ i: Int) -> (CGPoint, Double, Double) {
            let a = Double(i) / Double(n) * 2 * .pi + Self.ringSpeed * s
            let depth = sin(a)
            return (CGPoint(x: w / 2 + cos(a) * w * 0.3, y: h * 0.5 + depth * h * 0.06 - h * 0.02), 0.82 + 0.22 * depth, depth)
        }

        struct Placed { let i: Int; let p: CGPoint; let scale: Double; let z: Double; let flip: Double; let glow: Double }
        var placed: [Placed] = []
        for i in 0..<n {
            var p: CGPoint, scale: Double, z: Double
            let (rp, rs, rz) = ring(i)
            let deal0 = Self.shuffleEnd + Double(i) * 0.12
            if s < Self.gather && hadDraw {
                // flip back and fly from the grid into the ring
                let k = ease(s / Self.gather)
                let g = gridPoint(i)
                p = CGPoint(x: g.x + (rp.x - g.x) * k, y: g.y + (rp.y - g.y) * k)
                scale = 1 + (rs - 1) * k; z = rz * k
            } else if s < deal0 {
                p = rp; scale = rs; z = rz
            } else {
                let k = ease(min(1, (s - deal0) / 0.6))
                let g = gridPoint(i)
                // freeze the ring position at the moment this card was dealt
                let a = Double(i) / Double(n) * 2 * .pi + Self.ringSpeed * deal0
                let from = CGPoint(x: w / 2 + cos(a) * w * 0.3, y: h * 0.5 + sin(a) * h * 0.06 - h * 0.02)
                p = CGPoint(x: from.x + (g.x - from.x) * k, y: from.y + (g.y - from.y) * k - sin(k * .pi) * h * 0.04)
                scale = (0.82 + 0.22 * sin(a)) * (1 - k) + k; z = 2 + Double(i)
            }
            // flip: 0 = back, 1 = front
            var flip = 0.0
            if s < Self.gather && hadDraw {
                flip = 1 - min(1, s / 0.3)
            } else if s >= Self.flipTime(order: i) {
                flip = min(1, (s - Self.flipTime(order: i)) / 0.35)
            }
            var glow = 0.0
            if i == 0 && flip > 0 { glow = min(1, (s - Self.flipTime(order: 0)) / 0.5); scale *= 1 + 0.12 * glow }
            placed.append(Placed(i: i, p: p, scale: scale, z: z + (i == 0 ? glow * 10 : 0), flip: flip, glow: glow))
        }

        for c in placed.sorted(by: { $0.z < $1.z }) {
            var g = context
            g.translateBy(x: c.p.x, y: c.p.y)
            let showFront = c.flip > 0.5
            let squash = abs(cos(c.flip * .pi))
            g.scaleBy(x: c.scale * max(0.02, squash), y: c.scale)
            let rect = CGRect(x: -cardW / 2, y: -cardH / 2, width: cardW, height: cardH)
            if c.glow > 0 {
                g.fill(Path(roundedRect: rect.insetBy(dx: -14, dy: -14), cornerRadius: 22),
                       with: .color(Color(red: 1, green: 0.85, blue: 0.4).opacity(0.35 * c.glow)))
            }
            g.fill(Path(roundedRect: rect.offsetBy(dx: 0, dy: 6), cornerRadius: 14), with: .color(.black.opacity(0.35)))
            if showFront {
                drawFront(g, rect: rect, giver: c.i, receiver: gives[c.i], cardW: cardW)
            } else {
                drawBack(g, rect: rect, cardW: cardW)
            }
        }
    }

    private func drawBack(_ g: GraphicsContext, rect: CGRect, cardW: Double) {
        g.fill(Path(roundedRect: rect, cornerRadius: 14),
               with: .linearGradient(Gradient(colors: [Color(red: 0.85, green: 0.12, blue: 0.15), Color(red: 0.6, green: 0.05, blue: 0.1)]),
                                     startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
        let gold = Color(red: 0.95, green: 0.78, blue: 0.35)
        g.fill(Path(CGRect(x: -cardW * 0.05, y: rect.minY, width: cardW * 0.1, height: rect.height)), with: .color(gold))
        g.fill(Path(CGRect(x: rect.minX, y: -cardW * 0.05, width: rect.width, height: cardW * 0.1)), with: .color(gold))
        let seal = cardW * 0.14
        g.fill(Path(ellipseIn: CGRect(x: -seal, y: -seal, width: 2 * seal, height: 2 * seal)), with: .color(Color(red: 0.55, green: 0.05, blue: 0.08)))
        g.stroke(Path(ellipseIn: CGRect(x: -seal * 0.7, y: -seal * 0.7, width: 1.4 * seal, height: 1.4 * seal)), with: .color(gold.opacity(0.7)), lineWidth: 2)
    }

    private func drawFront(_ g: GraphicsContext, rect: CGRect, giver: Int, receiver: Int, cardW: Double) {
        g.fill(Path(roundedRect: rect, cornerRadius: 14), with: .color(Color(red: 0.99, green: 0.96, blue: 0.9)))
        g.stroke(Path(roundedRect: rect.insetBy(dx: 6, dy: 6), cornerRadius: 10), with: .color(Color(red: 0.85, green: 0.12, blue: 0.15).opacity(0.6)), lineWidth: 2)
        g.draw(Text("\(Self.names[giver]) →").font(.system(size: cardW * 0.12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(red: 0.45, green: 0.35, blue: 0.3)),
               at: CGPoint(x: 0, y: -rect.height * 0.22), anchor: .center)
        g.draw(Text(Self.names[receiver]).font(.system(size: cardW * 0.22, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.75, green: 0.08, blue: 0.12)),
               at: CGPoint(x: 0, y: rect.height * 0.06), anchor: .center)
        g.fill(Path(ellipseIn: CGRect(x: -cardW * 0.06, y: rect.height * 0.28, width: cardW * 0.12, height: cardW * 0.12)),
               with: .color(Color(red: 0.1, green: 0.45, blue: 0.25)))
    }

    private func ease(_ x: Double) -> Double { let u = min(1, max(0, x)); return u * u * (3 - 2 * u) }
}

#Preview {
    SecretSantaView()
}
