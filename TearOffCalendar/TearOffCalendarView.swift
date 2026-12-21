//
//  TearOffCalendarView.swift
//  A tear-off wall calendar. Tap to tear off a day, hold to watch the year fly by.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • Each page shows the month in its own colour, the big day number and the weekday.
//  • Tap: the top page tears off and tumbles away.
//  • Press and hold: the pages fly off faster and faster, and the wall clock spins with them.
//    Let go and it stops on whatever day you got to. Starts on 1 January of this year.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { TearOffCalendarView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct TearOffCalendarView: View {
    @State private var cal = CalendarPad()
    @State private var tears = 0

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                var c = context
                c.scaleBy(x: size.width / 393, y: size.width / 393)
                if cal.step(now: timeline.date) { DispatchQueue.main.async { tears += 1 } }
                cal.draw(c, now: timeline.date, height: size.height * 393 / size.width)
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .contentShape(Rectangle())
        .onTapGesture { cal.tear(now: Date()) }
        .onLongPressGesture(minimumDuration: 0.3, perform: {}, onPressingChanged: { pressing in cal.holding = pressing; cal.holdStart = Date() })
        .sensoryFeedback(.selection, trigger: tears)
    }
}

final class CalendarPad {
    struct Torn { let day: Int; let at: Date }
    var holding = false
    var holdStart = Date()
    private(set) var day = 0                       // days since 1 January
    private var torn: [Torn] = []
    private var clockHours = 10.0
    private var last: Date?
    private var carry = 0.0
    private let start: Date = Calendar.current.date(from: DateComponents(year: Calendar.current.component(.year, from: Date()), month: 1, day: 1))!

    private let monthColors: [Color] = [
        Color(red: 0.25, green: 0.45, blue: 0.85), Color(red: 0.85, green: 0.35, blue: 0.55), Color(red: 0.3, green: 0.7, blue: 0.45), Color(red: 0.55, green: 0.75, blue: 0.3),
        Color(red: 0.95, green: 0.6, blue: 0.2), Color(red: 0.95, green: 0.8, blue: 0.25), Color(red: 0.95, green: 0.45, blue: 0.25), Color(red: 0.85, green: 0.3, blue: 0.3),
        Color(red: 0.6, green: 0.4, blue: 0.75), Color(red: 0.85, green: 0.5, blue: 0.2), Color(red: 0.55, green: 0.35, blue: 0.25), Color(red: 0.8, green: 0.15, blue: 0.2)]

    func tear(now: Date) {
        torn.append(Torn(day: day, at: now))
        day += 1
        clockHours += 2
    }

    /// Advances the fast-forward while holding. Returns true if a page was torn this frame.
    func step(now: Date) -> Bool {
        let dt = last.map { min(0.1, now.timeIntervalSince($0)) } ?? 0
        last = now
        torn.removeAll { now.timeIntervalSince($0.at) > 0.9 }
        guard holding else { carry = 0; return false }
        let held = now.timeIntervalSince(holdStart)
        let rate = min(60, 2 + held * held * 6)     // pages per second, speeding up
        carry += rate * dt
        var any = false
        while carry >= 1 { carry -= 1; tear(now: now); any = true }
        clockHours += min(1.4, rate * dt * 2)
        return any
    }

    func draw(_ c: GraphicsContext, now: Date, height: Double) {
        c.fill(Path(CGRect(x: 0, y: 0, width: 393, height: height)),
               with: .linearGradient(Gradient(colors: [Color(red: 0.2, green: 0.24, blue: 0.3), Color(red: 0.13, green: 0.15, blue: 0.2)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: height)))
        var stripes = Path()
        for i in 0..<14 { stripes.addRect(CGRect(x: Double(i) * 30, y: 0, width: 14, height: height)) }
        c.fill(stripes, with: .color(.white.opacity(0.03)))
        drawClock(c)

        let cx = 196.0, cy = 330.0, pw = 230.0, ph = 270.0
        var string = Path()
        string.move(to: CGPoint(x: cx - 40, y: cy - ph / 2)); string.addLine(to: CGPoint(x: cx, y: cy - ph / 2 - 26)); string.addLine(to: CGPoint(x: cx + 40, y: cy - ph / 2))
        c.stroke(string, with: .color(Color(red: 0.25, green: 0.2, blue: 0.18)), lineWidth: 2)
        c.fill(Path(ellipseIn: CGRect(x: cx - 5, y: cy - ph / 2 - 31, width: 10, height: 10)), with: .color(Color(white: 0.6)))
        c.fill(Path(roundedRect: CGRect(x: cx - pw / 2 + 4, y: cy - ph / 2 + 8, width: pw, height: ph), cornerRadius: 8), with: .color(.black.opacity(0.3)))
        for depth in stride(from: 3, to: 0, by: -1) {
            let g = 0.88 - Double(depth) * 0.03
            c.fill(Path(roundedRect: CGRect(x: cx - pw / 2, y: cy - ph / 2 + Double(depth) * 3, width: pw, height: ph), cornerRadius: 8), with: .color(Color(red: g, green: g - 0.02, blue: g - 0.05)))
        }
        drawPage(c, day: day, at: CGPoint(x: cx, y: cy), rotation: 0, alpha: 1, size: CGSize(width: pw, height: ph))
        for t in torn {
            let a = now.timeIntervalSince(t.at), side: Double = t.day % 2 == 0 ? -1 : 1
            drawPage(c, day: t.day, at: CGPoint(x: cx + side * 80 * a + 30 * a, y: cy + 300 * a * a - 40 * a), rotation: side * 1.6 * a,
                     alpha: max(0, 1 - a / 0.9), size: CGSize(width: pw, height: ph))
        }
    }

    private func drawPage(_ c: GraphicsContext, day: Int, at p: CGPoint, rotation: Double, alpha: Double, size: CGSize) {
        let cal = Calendar.current
        let date = cal.date(byAdding: .day, value: day, to: start)!
        let month = cal.component(.month, from: date), dom = cal.component(.day, from: date)
        let f = DateFormatter()
        f.dateFormat = "MMMM"; let monthName = f.string(from: date).uppercased()
        f.dateFormat = "EEEE"; let weekday = f.string(from: date).lowercased()
        let color = monthColors[month - 1]
        var g = c
        g.opacity = alpha
        g.translateBy(x: p.x, y: p.y); g.rotate(by: .radians(rotation))
        let w = size.width, h = size.height
        g.fill(Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: 8), with: .color(Color(red: 0.99, green: 0.98, blue: 0.95)))
        g.fill(Path(CGRect(x: -w / 2, y: -h / 2 + 14, width: w, height: 56)), with: .color(color))
        g.draw(Text(monthName).font(.system(size: 22, weight: .bold)).foregroundStyle(.white), at: CGPoint(x: 0, y: -h / 2 + 42))
        g.draw(Text("\(dom)").font(.system(size: 110, weight: .bold)).foregroundStyle(Color(red: 0.15, green: 0.12, blue: 0.12)), at: CGPoint(x: 0, y: 14))
        g.draw(Text(weekday).font(.system(size: 18, weight: .bold)).foregroundStyle(color), at: CGPoint(x: 0, y: h / 2 - 34))
        var holes = Path()
        for i in 0..<16 { holes.addEllipse(in: CGRect(x: -w / 2 + 10 + Double(i) * (w - 20) / 15 - 2, y: -h / 2 + 5, width: 4, height: 4)) }
        g.fill(holes, with: .color(.black.opacity(0.15)))
    }

    private func drawClock(_ c: GraphicsContext) {
        let x = 196.0, y = 585.0, r = 52.0
        let rim = CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)
        c.fill(Path(ellipseIn: rim), with: .color(Color(red: 0.95, green: 0.93, blue: 0.88)))
        c.stroke(Path(ellipseIn: rim), with: .color(Color(red: 0.3, green: 0.25, blue: 0.22)), lineWidth: 4)
        var marks = Path()
        for i in 0..<12 {
            let a = Double(i) / 12 * 2 * .pi
            marks.move(to: CGPoint(x: x + cos(a) * r * 0.8, y: y + sin(a) * r * 0.8)); marks.addLine(to: CGPoint(x: x + cos(a) * r * 0.9, y: y + sin(a) * r * 0.9))
        }
        c.stroke(marks, with: .color(Color(red: 0.3, green: 0.25, blue: 0.22)), lineWidth: 4)
        for (len, width, a) in [(r * 0.5, 4.0, clockHours / 12 * 2 * .pi), (r * 0.75, 2.5, clockHours * 2 * .pi)] {
            var hand = Path(); hand.move(to: CGPoint(x: x, y: y)); hand.addLine(to: CGPoint(x: x + sin(a) * len, y: y - cos(a) * len))
            c.stroke(hand, with: .color(Color(red: 0.3, green: 0.25, blue: 0.22)), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
    }
}

#Preview {
    TearOffCalendarView()
}
