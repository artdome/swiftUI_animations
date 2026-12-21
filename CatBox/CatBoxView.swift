//
//  CatBoxView.swift
//  You bought the cat a fancy bed. The cat chose the box. SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • A cosy room with a sparkly new cat bed (price tag still on) and an empty cardboard box.
//  • Tap the bed: the cat walks in, sniffs the bed, walks off and jumps into the box.
//  • Tap the box: the cat peeks out with its paws on the edge, blinks, and hearts float up.
//    Tap again and it ducks back down.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { CatBoxView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct CatBoxView: View {
    @State private var storyAt: Double?            // when the walk-in started
    @State private var peekAt: Double?              // when the cat popped up
    @State private var duckAt: Double?              // when it ducked down
    @State private var meows = 0

    private let floor = 520.0
    private let box = CGRect(x: 70, y: 410, width: 115, height: 100)
    private let bed = CGRect(x: 215, y: 458, width: 118, height: 58)
    private let orange = Color(red: 0.95, green: 0.58, blue: 0.22), dark = Color(red: 0.78, green: 0.38, blue: 0.12)

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    var c = context
                    c.scaleBy(x: size.width / 393, y: size.width / 393)
                    c.translateBy(x: 205, y: 500); c.scaleBy(x: 1.25, y: 1.25); c.translateBy(x: -205, y: -500)   // camera
                    draw(c, t: timeline.date.timeIntervalSinceReferenceDate, height: size.height * 393 / size.width)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { p in
                let now = Date().timeIntervalSinceReferenceDate
                // screen point -> scene point (undo the camera)
                let sx = p.x * 393 / geo.size.width, sy = p.y * 393 / geo.size.width
                let x = 205 + (sx - 205) / 1.25
                let inBox = storyAt.map { now - $0 > 3.6 } ?? false
                if x < 200, inBox {
                    if let peek = peekAt, duckAt == nil, now - peek > 0.5 { duckAt = now }
                    else if peekAt == nil || duckAt != nil { peekAt = now; duckAt = nil; meows += 1 }
                } else if x >= 200, storyAt == nil || inBox {
                    storyAt = now; peekAt = nil; duckAt = nil
                }
                _ = sy
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .sensoryFeedback(.impact(weight: .light), trigger: meows)
    }

    private func ease(_ u: Double) -> Double { let x = min(1, max(0, u)); return x * x * (3 - 2 * x) }
    private func back(_ u: Double) -> Double { let x = min(1, max(0, u)); let q = x - 1; return 1 + 2.7 * q * q * q + 1.7 * q * q }

    private func draw(_ c: GraphicsContext, t: Double, height: Double) {
        drawRoom(c, t: t)
        drawBed(c, t: t)
        let s = storyAt.map { t - $0 } ?? -1           // story time: 0 = cat walks in
        var wob = 0.0
        let landing = s - 3.6
        if landing >= 0 && landing < 1.2 { wob = 0.06 * sin(landing * 16) * exp(-landing * 4) }

        var bc = c
        bc.translateBy(x: box.midX, y: box.maxY); bc.rotate(by: .radians(wob)); bc.translateBy(x: -box.midX, y: -box.maxY)
        drawBoxBack(bc)

        // Walk in, sniff, walk to the box, jump in
        if s >= 0 && s < 3.6 {
            if s < 1.0 { drawCatSide(c, x: 450 - s * 150, y: floor + 30, t: t, walking: true, dip: 0) }
            else if s < 2.2 { drawCatSide(c, x: 300, y: floor + 30, t: t, walking: false, dip: max(0, sin((s - 1.0) / 1.2 * .pi * 2)) * 0.6) }
            else if s < 3.0 { drawCatSide(c, x: 300 - (s - 2.2) / 0.8 * 105, y: floor + 30, t: t, walking: true, dip: 0) }
            else {
                let u = (s - 3.0) / 0.6
                var jc = c
                if u > 0.6 { jc.clip(to: Path(CGRect(x: -100, y: -100, width: 600, height: box.minY + 110))) }
                drawCatSide(jc, x: 195 - 60 * u, y: floor + 30 - 120 * sin(.pi * u) + 40 * u * u, t: t, walking: false, dip: 0)
            }
        }
        // Peeking
        var rise = 0.0
        if let p = peekAt {
            rise = back((t - p) / 0.45)
            if let d = duckAt { rise = min(rise, 1 - ease((t - d) / 0.4)) }
        }
        if rise > 0.001 {
            var pc = bc
            pc.clip(to: Path(CGRect(x: -100, y: -100, width: 600, height: box.minY + 102)))
            drawCatPeek(pc, cx: box.midX + 6, base: box.minY - 46, rise: rise, t: t)
        }
        drawBoxFront(bc)
        if rise > 0.3 {
            for side in [-1.0, 1.0] {
                bc.fill(Path(ellipseIn: CGRect(x: box.midX + 6 + side * 16 - 9, y: box.minY + 2 - 5.4, width: 18, height: 10.8)), with: .color(orange))
            }
            for k in 0..<4 {
                let a = ((t - (peekAt ?? t)) * 0.5 + Double(k) / 4).truncatingRemainder(dividingBy: 1)
                drawHeart(c, x: box.midX + 30 * sin(Double(k) * 2 + a * 4), y: box.minY - 60 - a * 90, s: 0.8 + 0.4 * a, alpha: sin(a * .pi) * rise)
            }
        }
    }

    // MARK: - Pieces

    private func drawRoom(_ c: GraphicsContext, t: Double) {
        c.fill(Path(CGRect(x: -200, y: -200, width: 800, height: floor + 200)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.86, green: 0.8, blue: 0.72), Color(red: 0.76, green: 0.68, blue: 0.6)]), startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: floor)))
        c.fill(Path(CGRect(x: -200, y: floor - 10, width: 800, height: 10)), with: .color(Color(red: 0.6, green: 0.48, blue: 0.38)))
        c.fill(Path(CGRect(x: -200, y: floor, width: 800, height: 400)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.62, green: 0.42, blue: 0.26), Color(red: 0.42, green: 0.27, blue: 0.16)]), startPoint: CGPoint(x: 0, y: floor), endPoint: CGPoint(x: 0, y: floor + 200)))
        var light = Path(); light.move(to: CGPoint(x: 120, y: 60)); light.addLine(to: CGPoint(x: 250, y: 60)); light.addLine(to: CGPoint(x: 300, y: 300)); light.addLine(to: CGPoint(x: 80, y: 300)); light.closeSubpath()
        c.fill(light, with: .color(Color(red: 1, green: 0.95, blue: 0.8).opacity(0.25)))
        c.fill(Path(CGRect(x: 115, y: 50, width: 140, height: 110)), with: .color(Color(red: 0.95, green: 0.92, blue: 0.85)))
        c.fill(Path(CGRect(x: 122, y: 57, width: 126, height: 96)), with: .linearGradient(Gradient(colors: [Color(red: 0.55, green: 0.7, blue: 0.9), Color(red: 0.8, green: 0.88, blue: 0.96)]), startPoint: CGPoint(x: 0, y: 55), endPoint: CGPoint(x: 0, y: 155)))
        c.fill(Path(CGRect(x: 183, y: 57, width: 4, height: 96)), with: .color(Color(red: 0.95, green: 0.92, blue: 0.85)))
    }

    private func drawBed(_ c: GraphicsContext, t: Double) {
        c.fill(Path(ellipseIn: CGRect(x: bed.midX - bed.width * 0.55, y: bed.maxY - 5, width: bed.width * 1.1, height: 10)), with: .color(.black.opacity(0.25)))
        c.fill(Path(ellipseIn: CGRect(x: bed.minX, y: bed.midY - bed.width * 0.225, width: bed.width, height: bed.width * 0.45)),
               with: .radialGradient(Gradient(colors: [Color(red: 0.82, green: 0.6, blue: 0.9), Color(red: 0.55, green: 0.32, blue: 0.68)]), center: CGPoint(x: bed.midX, y: bed.midY - 9), startRadius: 4, endRadius: bed.width / 2))
        c.fill(Path(ellipseIn: CGRect(x: bed.minX + 18, y: bed.midY - (bed.width / 2 - 18) * 0.45 + 2, width: bed.width - 36, height: (bed.width - 36) * 0.45)), with: .color(Color(red: 0.95, green: 0.88, blue: 0.98)))
        var tag = Path()
        tag.move(to: CGPoint(x: bed.maxX - 12, y: bed.minY + 8)); tag.addLine(to: CGPoint(x: bed.maxX + 18, y: bed.minY - 4)); tag.addLine(to: CGPoint(x: bed.maxX + 22, y: bed.minY + 14)); tag.addLine(to: CGPoint(x: bed.maxX - 6, y: bed.minY + 24)); tag.closeSubpath()
        c.fill(tag, with: .color(Color(red: 0.98, green: 0.96, blue: 0.9)))
        var label = c
        label.translateBy(x: bed.maxX + 6, y: bed.minY + 10); label.rotate(by: .radians(-0.4))
        label.draw(Text("60€").font(.system(size: 9, weight: .bold)).foregroundStyle(Color(white: 0.2)), at: .zero)
    }

    private func drawBoxBack(_ c: GraphicsContext) {
        let x = box.minX, y = box.minY, w = box.width
        var inside = Path(); inside.move(to: CGPoint(x: x, y: y)); inside.addLine(to: CGPoint(x: x + 14, y: y - 16)); inside.addLine(to: CGPoint(x: x + w + 14, y: y - 16)); inside.addLine(to: CGPoint(x: x + w, y: y)); inside.closeSubpath()
        c.fill(inside, with: .color(Color(red: 0.55, green: 0.4, blue: 0.26)))
        var flap = Path(); flap.move(to: CGPoint(x: x + 14, y: y - 16)); flap.addLine(to: CGPoint(x: x + 4, y: y - 56)); flap.addLine(to: CGPoint(x: x + w + 4, y: y - 58)); flap.addLine(to: CGPoint(x: x + w + 14, y: y - 16)); flap.closeSubpath()
        c.fill(flap, with: .color(Color(red: 0.72, green: 0.55, blue: 0.36)))
    }

    private func drawBoxFront(_ c: GraphicsContext) {
        let x = box.minX, y = box.minY, w = box.width, h = box.height
        c.fill(Path(box), with: .color(Color(red: 0.78, green: 0.6, blue: 0.4)))
        var side = Path(); side.move(to: CGPoint(x: x + w, y: y)); side.addLine(to: CGPoint(x: x + w + 14, y: y - 16)); side.addLine(to: CGPoint(x: x + w + 14, y: y + h - 16)); side.addLine(to: CGPoint(x: x + w, y: y + h)); side.closeSubpath()
        c.fill(side, with: .color(Color(red: 0.7, green: 0.52, blue: 0.34)))
        var flaps = Path()
        flaps.move(to: CGPoint(x: x, y: y)); flaps.addLine(to: CGPoint(x: x - 34, y: y + 20)); flaps.addLine(to: CGPoint(x: x - 30, y: y + 26)); flaps.addLine(to: CGPoint(x: x + 2, y: y + 8)); flaps.closeSubpath()
        flaps.move(to: CGPoint(x: x + w, y: y)); flaps.addLine(to: CGPoint(x: x + w + 30, y: y - 30)); flaps.addLine(to: CGPoint(x: x + w + 36, y: y - 24)); flaps.addLine(to: CGPoint(x: x + w + 6, y: y + 6)); flaps.closeSubpath()
        c.fill(flaps, with: .color(Color(red: 0.82, green: 0.65, blue: 0.44)))
        c.fill(Path(CGRect(x: x + w / 2 - 12, y: y, width: 24, height: 36)), with: .color(Color(red: 0.95, green: 0.9, blue: 0.75).opacity(0.6)))
    }

    /// Side view, facing left.
    private func drawCatSide(_ c: GraphicsContext, x: Double, y: Double, t: Double, walking: Bool, dip: Double) {
        var g = c
        g.translateBy(x: x, y: y); g.scaleBy(x: -1, y: 1)
        let ph = walking ? t * 10 : 0
        var tail = Path()
        let wag = 0.6 * sin(t * 3)
        tail.move(to: CGPoint(x: -28, y: -30)); tail.addCurve(to: CGPoint(x: -40 + wag * 10, y: -78), control1: CGPoint(x: -48, y: -40), control2: CGPoint(x: -52, y: -70 + wag * 8))
        g.stroke(tail, with: .color(dark), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        for (lx, o) in [(-18.0, 0.0), (-10, Double.pi), (14, .pi), (22, 0)] {
            let a = walking ? 0.45 * sin(ph + o) : 0
            var leg = Path(); leg.move(to: CGPoint(x: lx, y: -22)); leg.addLine(to: CGPoint(x: lx + sin(a) * 20, y: -22 + cos(a) * 20))
            g.stroke(leg, with: .color(o == 0 ? orange : dark), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        }
        g.fill(Path(ellipseIn: CGRect(x: -32, y: -49.6, width: 64, height: 35.2)), with: .color(orange))
        var stripes = Path()
        for sx in [-14.0, -4, 6] { stripes.move(to: CGPoint(x: sx, y: -48)); stripes.addLine(to: CGPoint(x: sx + 4, y: -38)) }
        g.stroke(stripes, with: .color(dark), lineWidth: 3)
        let hx = 34.0, hy = -50 + dip * 22 + (walking ? sin(ph * 2) * 1.5 : 0)
        g.fill(Path(ellipseIn: CGRect(x: hx - 16, y: hy - 16, width: 32, height: 32)), with: .color(orange))
        var ears = Path()
        for ex in [-8.0, 6] { ears.move(to: CGPoint(x: hx + ex - 5, y: hy - 10)); ears.addLine(to: CGPoint(x: hx + ex, y: hy - 26)); ears.addLine(to: CGPoint(x: hx + ex + 6, y: hy - 11)); ears.closeSubpath() }
        g.fill(ears, with: .color(orange))
        g.fill(Path(ellipseIn: CGRect(x: hx + 5.6, y: hy - 5.4, width: 4.8, height: 4.8)), with: .color(Color(white: 0.1)))
        g.fill(Path(ellipseIn: CGRect(x: hx + 13, y: hy + 1, width: 4, height: 4)), with: .color(Color(red: 0.95, green: 0.5, blue: 0.55)))
    }

    private func drawCatPeek(_ c: GraphicsContext, cx: Double, base: Double, rise: Double, t: Double) {
        let y = base + 46 * (1 - rise)
        c.fill(Path(ellipseIn: CGRect(x: cx - 26, y: y - 26, width: 52, height: 52)), with: .color(orange))
        var ears = Path(), inner = Path()
        for side in [-1.0, 1.0] {
            ears.move(to: CGPoint(x: cx + side * 10, y: y - 20)); ears.addLine(to: CGPoint(x: cx + side * 24, y: y - 40)); ears.addLine(to: CGPoint(x: cx + side * 26, y: y - 10)); ears.closeSubpath()
            inner.move(to: CGPoint(x: cx + side * 14, y: y - 18)); inner.addLine(to: CGPoint(x: cx + side * 21, y: y - 31)); inner.addLine(to: CGPoint(x: cx + side * 22, y: y - 15)); inner.closeSubpath()
        }
        c.fill(ears, with: .color(orange)); c.fill(inner, with: .color(Color(red: 0.98, green: 0.7, blue: 0.72)))
        var stripes = Path()
        for dx in [-6.0, 0, 6] { stripes.move(to: CGPoint(x: cx + dx, y: y - 24)); stripes.addLine(to: CGPoint(x: cx + dx, y: y - 16)) }
        c.stroke(stripes, with: .color(dark), lineWidth: 3)
        let blink = sin(t * 0.9) > 0.97
        for side in [-1.0, 1.0] {
            if blink {
                var l = Path(); l.move(to: CGPoint(x: cx + side * 9 - 4, y: y - 2)); l.addLine(to: CGPoint(x: cx + side * 9 + 4, y: y - 2))
                c.stroke(l, with: .color(Color(white: 0.1)), lineWidth: 2.4)
            } else {
                c.fill(Path(ellipseIn: CGRect(x: cx + side * 9 - 4, y: y - 7.2, width: 8, height: 10.4)), with: .color(Color(white: 0.1)))
            }
        }
        var nose = Path(); nose.move(to: CGPoint(x: cx - 3, y: y + 6)); nose.addLine(to: CGPoint(x: cx + 3, y: y + 6)); nose.addLine(to: CGPoint(x: cx, y: y + 9)); nose.closeSubpath()
        c.fill(nose, with: .color(Color(red: 0.95, green: 0.5, blue: 0.55)))
        var whiskers = Path()
        for side in [-1.0, 1.0] { for k in [-1.0, 0, 1] { whiskers.move(to: CGPoint(x: cx + side * 10, y: y + 8 + k * 2)); whiskers.addLine(to: CGPoint(x: cx + side * 34, y: y + 6 + k * 6)) } }
        c.stroke(whiskers, with: .color(.white.opacity(0.8)), lineWidth: 1)
    }

    private func drawHeart(_ c: GraphicsContext, x: Double, y: Double, s: Double, alpha: Double) {
        var g = c
        g.translateBy(x: x, y: y); g.scaleBy(x: s, y: s)
        var h = Path()
        h.move(to: CGPoint(x: 0, y: 6)); h.addCurve(to: CGPoint(x: 0, y: -6), control1: CGPoint(x: -14, y: -4), control2: CGPoint(x: -6, y: -14))
        h.addCurve(to: CGPoint(x: 0, y: 6), control1: CGPoint(x: 6, y: -14), control2: CGPoint(x: 14, y: -4))
        g.fill(h, with: .color(Color(red: 0.95, green: 0.3, blue: 0.4).opacity(alpha)))
    }
}

#Preview {
    CatBoxView()
}
