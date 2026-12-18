//
//  LEDCountdownView.swift
//  An LED dot-matrix board counting the days to Christmas. Tap to switch screens.
//  SwiftUI Canvas, iOS 17+
//
//  Copyright (c) 2026 Arturs (https://github.com/artdome)
//  SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
//  Free for non-commercial use. Commercial use is not allowed. See LICENSE.md.
//
//  • A 36 × 52 board of glowing LEDs with a 5×7 pixel font, chase lights around the edge
//    and a scrolling line of text.
//  • Screen 1 counts the real days left until 25 December (it says MERRY XMAS on the day).
//  • Tap to go to the next screen: a gift tracker, then PANIC MODE. Each change sweeps
//    across the board with a bright edge.
//  • Change the texts in `screens` to make your own boards.
//
//  How to run:
//  • Make it the root view in your App file:
//        WindowGroup { LEDCountdownView() }
//  • Xcode preview: switch the preview to LIVE mode (▶︎), not "Selectable".
//

import SwiftUI

struct LEDCountdownView: View {
    @State private var screen = 0
    @State private var previous = 0
    @State private var switchedAt = Date.distantPast

    static let cols = 36, rows = 52
    static let screenCount = 3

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
            previous = screen
            screen = (screen + 1) % Self.screenCount
            switchedAt = Date()
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: screen)
    }

    // MARK: - What the board shows

    /// Colour of each LED (nil = off) for one screen at time t.
    static func board(screen: Int, t: Double, since: Double, daysLeft: Int) -> [[(Double, Double, Double)?]] {
        var b = Array(repeating: Array<(Double, Double, Double)?>(repeating: nil, count: cols), count: rows)
        let red = (1.0, 0.15, 0.12), green = (0.15, 1.0, 0.35), gold = (1.0, 0.75, 0.15), white = (1.0, 0.95, 0.85)

        // Chase lights around the edge
        let perimeter = 2 * (cols + rows) - 4
        for k in 0..<perimeter {
            let (r, c) = edge(k)
            let on = (k + Int(t * 12)) % 4 < 2
            if on { b[r][c] = k % 8 < 4 ? red : green }
        }

        switch screen {
        case 0:
            let number = String(daysLeft)
            if daysLeft == 0 {
                stamp(&b, "MERRY", row: 12, scale: 1, color: red)
                stamp(&b, "XMAS", row: 22, scale: 1, color: green)
            } else {
                let scale = number.count == 1 ? 4 : 3
                stamp(&b, number, row: 7, scale: scale, color: gold)
                stamp(&b, daysLeft == 1 ? "DAY" : "DAYS", row: 37, scale: 1, color: white)
            }
            marquee(&b, "TILL CHRISTMAS * ", row: 44, t: since, speed: 14, scale: 1, color: green)
            // twinkling snow pixels
            for k in 0..<10 {
                let r = 2 + (k * 7) % 4, c = 2 + (k * 11) % (cols - 4)
                if sin(t * 3 + Double(k) * 1.7) > 0.4 { b[r][c] = white }
            }
        case 1:
            stamp(&b, "GIFTS", row: 6, scale: 1, color: white)
            if Int(t * 3) % 2 == 0 { stamp(&b, "0", row: 16, scale: 4, color: red) }
            marquee(&b, "BOUGHT SO FAR  ", row: 44, t: since, speed: 14, scale: 1, color: gold)
        default:
            // Panic: random flicker everywhere and a blinking warning
            for r in 2..<(rows - 2) {
                for c in 2..<(cols - 2) where hash(r, c, Int(t * 15)) < 0.04 { b[r][c] = red }
            }
            let flash = Int(t * 5) % 2 == 0
            stamp(&b, "PANIC", row: 10, scale: 1, color: flash ? white : gold)
            stamp(&b, "MODE", row: 20, scale: 1, color: flash ? gold : white)
            stamp(&b, "!!!", row: 31, scale: 2, color: flash ? red : white)
        }
        return b
    }

    private static func edge(_ k: Int) -> (Int, Int) {
        if k < cols { return (0, k) }
        if k < cols + rows - 1 { return (k - cols + 1, cols - 1) }
        if k < 2 * cols + rows - 2 { return (rows - 1, cols - 1 - (k - cols - rows + 2)) }
        return (rows - 1 - (k - 2 * cols - rows + 3), 0)
    }

    private static func hash(_ a: Int, _ b: Int, _ c: Int) -> Double {
        var x = UInt64(truncatingIfNeeded: a &* 73_856_093 ^ b &* 19_349_663 ^ c &* 83_492_791)
        x ^= x >> 13; x &*= 0x5bd1e995; x ^= x >> 15
        return Double(x % 10_000) / 10_000
    }

    /// Centred text.
    private static func stamp(_ b: inout [[(Double, Double, Double)?]], _ text: String, row: Int, scale: Int, color: (Double, Double, Double)) {
        let width = text.count * 6 * scale - scale
        put(&b, text, row: row, col: (cols - width) / 2, scale: scale, color: color)
    }

    /// Text scrolling right to left, wrapping around.
    private static func marquee(_ b: inout [[(Double, Double, Double)?]], _ text: String, row: Int, t: Double, speed: Double, scale: Int, color: (Double, Double, Double)) {
        let width = text.count * 6 * scale
        let offset = Int(t * speed) % width
        put(&b, text, row: row, col: -offset, scale: scale, color: color)
        put(&b, text, row: row, col: -offset + width, scale: scale, color: color)
    }

    private static func put(_ b: inout [[(Double, Double, Double)?]], _ text: String, row: Int, col: Int, scale: Int, color: (Double, Double, Double)) {
        var x = col
        for ch in text {
            if let glyph = font[ch] {
                for (gy, line) in glyph.enumerated() {
                    for (gx, bit) in line.enumerated() where bit == "#" {
                        for sy in 0..<scale {
                            for sx in 0..<scale {
                                let r = row + gy * scale + sy, c = x + gx * scale + sx
                                if r > 0, r < rows - 1, c > 0, c < cols - 1 { b[r][c] = color }
                            }
                        }
                    }
                }
            }
            x += 6 * scale
        }
    }

    // MARK: - Drawing

    private func draw(_ context: GraphicsContext, size: CGSize, now: Date) {
        let w = Double(size.width), h = Double(size.height)
        let t = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        let cols = Self.cols, rows = Self.rows

        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(red: 0.05, green: 0.05, blue: 0.07)))
        let pitch = min(w * 0.92 / Double(cols), h * 0.8 / Double(rows))
        let bw = pitch * Double(cols), bh = pitch * Double(rows)
        let ox = (w - bw) / 2, oy = (h - bh) / 2 + h * 0.065
        // Housing
        context.fill(Path(roundedRect: CGRect(x: ox - pitch * 1.2, y: oy - pitch * 1.2, width: bw + pitch * 2.4, height: bh + pitch * 2.4), cornerRadius: pitch * 1.5),
                     with: .linearGradient(Gradient(colors: [Color(white: 0.22), Color(white: 0.08)]), startPoint: CGPoint(x: 0, y: oy), endPoint: CGPoint(x: 0, y: oy + bh)))
        context.fill(Path(CGRect(x: ox - pitch * 0.4, y: oy - pitch * 0.4, width: bw + pitch * 0.8, height: bh + pitch * 0.8)), with: .color(.black))

        let since = now.timeIntervalSince(switchedAt)
        let current = Self.board(screen: screen, t: t, since: since, daysLeft: daysLeft(now))
        let old = since < 0.4 ? Self.board(screen: previous, t: t, since: since + 100, daysLeft: daysLeft(now)) : nil
        let front = since / 0.35 * Double(cols)         // sweep position in columns

        func led(_ r: Int, _ c: Int) -> (Double, Double, Double)? {
            if let old, Double(c) > front { return old[r][c] }
            if old != nil, abs(Double(c) - front) < 1.5 { return (1, 1, 1) }
            return current[r][c]
        }

        let dot = pitch * 0.78
        var offDots = Path()
        var lit: [(CGRect, Color)] = []
        for r in 0..<rows {
            for c in 0..<cols {
                let rect = CGRect(x: ox + Double(c) * pitch + (pitch - dot) / 2, y: oy + Double(r) * pitch + (pitch - dot) / 2, width: dot, height: dot)
                if let col = led(r, c) {
                    lit.append((rect, Color(red: col.0, green: col.1, blue: col.2)))
                } else {
                    offDots.addEllipse(in: rect)
                }
            }
        }
        context.fill(offDots, with: .color(Color(white: 0.13)))
        context.drawLayer { glow in
            glow.blendMode = .plusLighter
            glow.addFilter(.blur(radius: pitch * 0.9))
            for (rect, color) in lit { glow.fill(Path(ellipseIn: rect.insetBy(dx: -pitch * 0.2, dy: -pitch * 0.2)), with: .color(color.opacity(0.7))) }
        }
        for (rect, color) in lit {
            context.fill(Path(ellipseIn: rect), with: .color(color))
            context.fill(Path(ellipseIn: rect.insetBy(dx: dot * 0.28, dy: dot * 0.28)), with: .color(.white.opacity(0.55)))
        }
    }

    private func daysLeft(_ now: Date) -> Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        var year = cal.component(.year, from: now)
        var xmas = cal.date(from: DateComponents(year: year, month: 12, day: 25))!
        if xmas < today { year += 1; xmas = cal.date(from: DateComponents(year: year, month: 12, day: 25))! }
        return cal.dateComponents([.day], from: today, to: xmas).day ?? 0
    }

    // MARK: - 5×7 font

    static let font: [Character: [String]] = [
        "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
        "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
        "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
        "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
        "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
        "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        "6": ["..##.", ".#...", "#....", "####.", "#...#", "#...#", ".###."],
        "7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
        "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
        "9": [".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.."],
        "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
        "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
        "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
        "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
        "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
        "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
        "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        "I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
        "J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
        "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
        "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
        "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
        "N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
        "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
        "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
        "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
        "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
        "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
        "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
        "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
        "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
        "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
        "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
        "!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
        "*": [".....", "..#..", "#.#.#", ".###.", "#.#.#", "..#..", "....."],
        ":": [".....", "..#..", "..#..", ".....", "..#..", "..#..", "....."],
        " ": [".....", ".....", ".....", ".....", ".....", ".....", "....."]
    ]
}

#Preview {
    LEDCountdownView()
}
