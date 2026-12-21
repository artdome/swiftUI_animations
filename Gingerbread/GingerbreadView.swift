//
//  GingerbreadView.swift
//  Building a gingerbread house: the Pinterest version vs mine. Tap to switch and rebuild.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • The walls fold up, the roof drops on, icing pipes along the edges, gumdrops pop on
//    and powdered sugar settles on the roof.
//  • Pinterest: neat scalloped icing, candy in perfect rows, sparkles.
//  • Mine: blobs of icing, one gumdrop rolls off, a heap of sugar, the roof slides,
//    the walls lean and the whole thing collapses. Then someone takes a few bites.
//  • Tap to switch between the two.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { GingerbreadView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct GingerbreadView: View {
    @State private var mine = false
    @State private var start = Date()

    private let ww = 150.0, wh = 90.0, peak = 55.0, overhang = 18.0
    private let ginger = Color(red: 0.74, green: 0.46, blue: 0.24), gingerDark = Color(red: 0.6, green: 0.35, blue: 0.17)
    private let candy: [Color] = [Color(red: 0.9, green: 0.15, blue: 0.2), Color(red: 0.2, green: 0.7, blue: 0.35), Color(red: 0.98, green: 0.8, blue: 0.25),
                                  Color(red: 0.35, green: 0.55, blue: 0.95), Color(red: 0.95, green: 0.5, blue: 0.75)]
    private static let wob: [Double] = (0..<40).map { i in sin(Double(i) * 12.9898) * 0.9 }

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(start)
                let w = size.width, h = size.height
                let tableY = h * 0.68
                context.fill(Path(CGRect(origin: .zero, size: size)),
                             with: .linearGradient(Gradient(colors: mine ? [Color(red: 0.36, green: 0.32, blue: 0.26), Color(red: 0.26, green: 0.22, blue: 0.18)] : [Color(red: 0.98, green: 0.9, blue: 0.9), Color(red: 0.94, green: 0.82, blue: 0.84)]),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: tableY)))
                context.fill(Path(CGRect(x: 0, y: tableY, width: w, height: h - tableY)), with: .color(mine ? Color(red: 0.5, green: 0.34, blue: 0.2) : Color(red: 0.96, green: 0.96, blue: 0.98)))
                var c = context
                c.translateBy(x: w / 2, y: tableY + 2)
                c.scaleBy(x: w / 393 * 1.6, y: w / 393 * 1.6)
                c.fill(Path(ellipseIn: CGRect(x: -110, y: -6, width: 220, height: 14)), with: .color(.black.opacity(0.18)))
                drawHouse(c, t: t)
                if mine { drawMess(c, t: t) } else if t > 8 { drawSparkles(c, t: t) }
                context.draw(Text(mine ? "mine" : "pinterest").font(.system(size: 15, weight: .bold)).foregroundStyle(.white),
                             at: CGPoint(x: 24, y: 60), anchor: .leading)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture { mine.toggle(); start = Date() }
        .sensoryFeedback(.selection, trigger: mine)
    }

    private func ease(_ u: Double) -> Double { let x = min(1, max(0, u)); return x * x * (3 - 2 * x) }
    private func back(_ u: Double) -> Double { let x = min(1, max(0, u)); let q = x - 1; return 1 + 2.7 * q * q * q + 1.7 * q * q }

    private func drawHouse(_ c: GraphicsContext, t: Double) {
        let up = ease(t / 1.4)
        var lean = 0.0, flat = 0.0
        if mine {
            if t > 10.3 { lean = 0.25 * ease((t - 10.3) / 0.9) }
            if t > 11.4 { flat = ease((t - 11.4) / 0.35) }
        }
        // Walls
        var wc = c
        wc.scaleBy(x: 1, y: max(0.12, up * (1 - flat * 0.88)))
        wc.concatenate(CGAffineTransform(a: 1, b: 0, c: -lean, d: 1, tx: 0, ty: 0))
        var wall = Path()
        wall.move(to: CGPoint(x: -ww / 2, y: 0)); wall.addLine(to: CGPoint(x: -ww / 2, y: -wh)); wall.addLine(to: CGPoint(x: 0, y: -wh - peak))
        wall.addLine(to: CGPoint(x: ww / 2, y: -wh)); wall.addLine(to: CGPoint(x: ww / 2, y: 0)); wall.closeSubpath()
        wc.fill(wall, with: .color(ginger))
        wc.fill(Path(roundedRect: CGRect(x: -16, y: -46, width: 32, height: 46), cornerRadius: 14), with: .color(gingerDark))
        for wx in [-52.0, 30] {
            wc.fill(Path(CGRect(x: wx, y: -70, width: 22, height: 22)), with: .color(!mine || t < 11.4 ? Color(red: 1, green: 0.85, blue: 0.45) : gingerDark))
        }
        let ic = ease((t - 2.5) / 2.0)
        if ic > 0 {
            if !mine {
                var scallops = Path()
                for k in 0..<Int(16 * ic) {
                    let x0 = -ww / 2 + ww * Double(k) / 16
                    scallops.addArc(center: CGPoint(x: x0 + ww / 32, y: -2), radius: ww / 32, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
                }
                wc.stroke(scallops, with: .color(.white), lineWidth: 3.2)
                let f = min(1, ic * 1.3)
                for wx in [-52.0, 30] { wc.stroke(Path(CGRect(x: wx, y: -70, width: 22 * f, height: 22 * f)), with: .color(.white), lineWidth: 2.4) }
            } else {
                for k in 0..<Int(14 * ic) {
                    let x0 = -ww / 2 + ww * Double(k) / 13, r = 5 + 4 * abs(Self.wob[k])
                    wc.fill(Path(ellipseIn: CGRect(x: x0 - r, y: -3 + Self.wob[k + 10] * 4 - r, width: 2 * r, height: 2 * r)), with: .color(.white))
                    if Self.wob[k] > 0.4 { wc.fill(Path(CGRect(x: x0 - 2, y: -3, width: 4, height: 14 * Self.wob[k])), with: .color(.white)) }
                }
            }
        }
        // Roof
        guard t > 1.4 else { return }
        let u = (t - 1.4) / 0.7
        var ry = u < 1 ? -160 * pow(1 - u, 2) : -abs(6 * sin((u - 1) * 18) * exp(-(u - 1) * 6))
        var slide = 0.0, rot = 0.0
        if mine && t > 8.0 { let k = ease((t - 8.0) / 1.6); slide = 60 * k; rot = 0.3 * k }
        if mine && t > 11.4 { let f = ease((t - 11.4) / 0.35); ry = ry * (1 - f) + (wh + peak - 10) * f; rot *= (1 - f) }
        for side in [-1.0, 1.0] {
            var rc = c
            rc.translateBy(x: slide, y: ry); rc.rotate(by: .radians(rot))
            if mine && t > 11.4 { rc.translateBy(x: side * 50 * ease((t - 11.4) / 0.35), y: 0) }
            let p0 = CGPoint(x: 0, y: -wh - peak - 6), p1 = CGPoint(x: side * (ww / 2 + overhang), y: -wh + 8)
            var panel = Path()
            panel.move(to: p0); panel.addLine(to: p1); panel.addLine(to: CGPoint(x: p1.x, y: p1.y + 14)); panel.addLine(to: CGPoint(x: 0, y: p0.y + 14)); panel.closeSubpath()
            rc.fill(panel, with: .color(gingerDark))
            let sugar = ease((t - 6.5) / 1.0)
            if sugar > 0 {
                if !mine {
                    var line = Path(); line.move(to: CGPoint(x: p0.x, y: p0.y - 2)); line.addLine(to: CGPoint(x: p1.x, y: p1.y - 2))
                    rc.stroke(line, with: .color(.white.opacity(0.95)), lineWidth: 5 * sugar)
                } else {
                    var heap = Path(); heap.addArc(center: CGPoint(x: side * 40, y: -wh - peak * 0.55 - 6), radius: 22 * sugar, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                    rc.fill(heap, with: .color(.white.opacity(0.95)))
                }
            }
            let ri = ease((t - 3.2) / 1.6)
            if ri > 0 {
                if !mine {
                    var sc = Path()
                    for k in 0..<Int(9 * ri) {
                        let a = Double(k) / 9
                        let x = p0.x + (p1.x - p0.x) * a + (p1.x - p0.x) / 18, y = p0.y + (p1.y - p0.y) * a + 2 + (p1.y - p0.y) / 18
                        sc.addArc(center: CGPoint(x: x, y: y), radius: 5, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
                    }
                    rc.stroke(sc, with: .color(.white), lineWidth: 3)
                } else {
                    for k in 0..<Int(7 * ri) {
                        let a = Double(k) / 7, r = 6 + 4 * abs(Self.wob[k + 20])
                        rc.fill(Path(ellipseIn: CGRect(x: p0.x + (p1.x - p0.x) * a - r, y: p0.y + (p1.y - p0.y) * a - r, width: 2 * r, height: 2 * r)), with: .color(.white))
                    }
                }
            }
            for k in 0..<5 {
                let tk = 4.5 + Double(k) * 0.3 + (side > 0 ? 0.15 : 0)
                guard t >= tk else { continue }
                let pop = back((t - tk) / 0.25)
                let a = (Double(k) + 0.5) / 5
                var x = p0.x + (p1.x - p0.x) * a, y = p0.y + (p1.y - p0.y) * a - 4
                var r = 7.0
                if mine {
                    r = 7 * (0.6 + abs(Self.wob[k + 30]) * 0.9)
                    if k == 3 && side > 0 && t > 6.0 { let f = t - 6.0; x += 40 * f; y += 260 * f * f }
                }
                var drop = Path(); drop.addArc(center: CGPoint(x: x, y: y), radius: r * pop, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                rc.fill(drop, with: .color(candy[(k + (side > 0 ? 1 : 0)) % 5]))
            }
        }
    }

    private func drawMess(_ c: GraphicsContext, t: Double) {
        if t > 11.4 && t < 12.6 {
            let k = (t - 11.4) / 1.2
            for i in 0..<18 {
                let a = Double(i) / 18 * .pi, d = 30 + 90 * (1 - pow(1 - k, 3)), r = 10 + 14 * k
                c.fill(Path(ellipseIn: CGRect(x: cos(a) * d * 1.4 / 1.35 - r, y: -12 - sin(a) * d * 0.7 / 1.35 - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.8 * (1 - k))))
            }
        }
        for (k, tb) in [13.3, 14.1, 14.9].enumerated() where t > tb {
            for j in 0..<3 {
                let x = (-75 + Double(k) * 52 + Double(j) * 12) / 1.35
                c.fill(Path(ellipseIn: CGRect(x: x - 9, y: -13 - 9, width: 18, height: 18)), with: .color(Color(red: 0.5, green: 0.34, blue: 0.2)))
            }
        }
    }

    private func drawSparkles(_ c: GraphicsContext, t: Double) {
        for i in 0..<6 {
            let a = 0.5 + 0.5 * sin(t * 3 + Double(i) * 1.7)
            let x = -90 + Double((i * 41) % 180), y = -150 + Double((i * 29) % 60)
            var s = Path()
            s.move(to: CGPoint(x: x, y: y - 6)); s.addLine(to: CGPoint(x: x + 1.5, y: y - 1.5)); s.addLine(to: CGPoint(x: x + 6, y: y)); s.addLine(to: CGPoint(x: x + 1.5, y: y + 1.5))
            s.addLine(to: CGPoint(x: x, y: y + 6)); s.addLine(to: CGPoint(x: x - 1.5, y: y + 1.5)); s.addLine(to: CGPoint(x: x - 6, y: y)); s.addLine(to: CGPoint(x: x - 1.5, y: y - 1.5)); s.closeSubpath()
            c.fill(s, with: .color(Color(red: 1, green: 0.95, blue: 0.7).opacity(a)))
        }
    }
}

#Preview {
    GingerbreadView()
}
