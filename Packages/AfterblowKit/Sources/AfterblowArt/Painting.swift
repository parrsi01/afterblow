import AfterblowEngine

/// Brushes for backgrounds. Coordinates are pixels, x to the right and y downwards.
extension PixelImage {
    private static let bayer: [Double] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map { ($0 + 0.5) / 16 }

    /// A sky in bands, the joins softened with a checker pattern instead of blending.
    mutating func gradient(rows: Range<Int>, _ colors: [UInt32]) {
        let tints = colors.map { Tint($0) }
        let span = Double(max(1, rows.count - 1))
        for y in rows where y >= 0 && y < height {
            let position = Double(y - rows.lowerBound) / span * Double(tints.count - 1)
            let index = min(tints.count - 2, Int(position))
            let part = position - Double(index)
            // Keep most of each band flat; dither only near the joins.
            let edge = min(1, max(0, (part - 0.3) / 0.4))
            for x in 0..<width {
                self[x, y] = edge > Self.bayer[(y & 3) * 4 + (x & 3)] ? tints[index + 1] : tints[index]
            }
        }
    }

    mutating func disc(_ cx: Int, _ cy: Int, _ r: Int, _ tint: Tint) {
        EffectArt.disc(&self, Double(cx) + 0.5, Double(cy) + 0.5, Double(r) + 0.3, tint)
    }

    mutating func ellipse(_ cx: Int, _ cy: Int, _ rx: Int, _ ry: Int, _ tint: Tint) {
        guard rx > 0, ry > 0 else { return }
        for y in (cy - ry)...(cy + ry) {
            for x in (cx - rx)...(cx + rx) {
                let dx = Double(x - cx) / (Double(rx) + 0.3), dy = Double(y - cy) / (Double(ry) + 0.3)
                if dx * dx + dy * dy <= 1 { blend(x, y, tint) }
            }
        }
    }

    mutating func line(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ tint: Tint) {
        EffectArt.line(&self, Double(x0), Double(y0), Double(x1), Double(y1), tint)
    }

    mutating func thickLine(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ thickness: Int, _ tint: Tint) {
        let steps = max(1, max(abs(x1 - x0), abs(y1 - y0)))
        for s in 0...steps {
            let t = Double(s) / Double(steps)
            let x = Double(x0) + Double(x1 - x0) * t, y = Double(y0) + Double(y1 - y0) * t
            disc(Int(x.rounded()), Int(y.rounded()), thickness / 2, tint)
        }
    }

    mutating func polygon(_ points: [(Int, Int)], _ tint: Tint) {
        guard points.count > 2 else { return }
        let top = max(0, points.map(\.1).min() ?? 0), bottom = min(height - 1, points.map(\.1).max() ?? 0)
        guard top <= bottom else { return }
        for y in top...bottom {
            let middle = Double(y) + 0.5
            var crossings: [Double] = []
            for i in 0..<points.count {
                let a = points[i], b = points[(i + 1) % points.count]
                let ay = Double(a.1), by = Double(b.1)
                if (ay <= middle && by > middle) || (by <= middle && ay > middle) {
                    crossings.append(Double(a.0) + (middle - ay) / (by - ay) * Double(b.0 - a.0))
                }
            }
            crossings.sort()
            var i = 0
            while i + 1 < crossings.count {
                let from = Int((crossings[i]).rounded()), to = Int((crossings[i + 1]).rounded())
                for x in from..<max(from, to) { blend(x, y, tint) }
                i += 2
            }
        }
    }

    mutating func stars(_ count: Int, below: Int, dice: inout Dice) {
        for i in 0..<count {
            let x = dice.int(0...width - 1), y = dice.int(0...max(1, below))
            let bright = 0.35 + dice.unit() * 0.65
            blend(x, y, Tint(0xFFF6E0).opacity(bright))
            if i % 17 == 0 {
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] { blend(x + dx, y + dy, Tint(0xFFF6E0).opacity(bright * 0.45)) }
            }
        }
    }

    mutating func moon(x: Int, y: Int, radius: Int) {
        disc(x, y, radius + 9, Tint(0xE8E0FF).opacity(0.10))
        disc(x, y, radius + 4, Tint(0xE8E0FF).opacity(0.16))
        disc(x, y, radius, Tint(0xF4EFDC))
        disc(x - radius / 3, y - radius / 4, radius / 4, Tint(0xDCD3C0))
        disc(x + radius / 4, y + radius / 3, radius / 5, Tint(0xDCD3C0))
        disc(x + radius / 3, y - radius / 3, radius / 7, Tint(0xDCD3C0))
    }

    mutating func cloudBank(y: Int, color: Tint, dice: inout Dice) {
        var x = -20
        while x < width {
            let length = dice.int(60...150)
            let top = y + dice.int(-14...14)
            for i in 0..<6 {
                let cx = x + i * length / 6 + dice.int(-6...6)
                ellipse(cx, top + dice.int(-3...3), dice.int(14...30), dice.int(4...9), color)
            }
            fill(x: x, y: top + 3, width: length, height: 4, color)
            x += length + dice.int(30...110)
        }
    }

    mutating func skyline(
        base: Int, heights: ClosedRange<Int>, color: Tint, lit: Tint, chance: Double, dice: inout Dice, upTo: Int? = nil
    ) {
        var x = -8
        let end = upTo ?? width
        while x < end {
            let w = dice.int(20...46), h = dice.int(heights)
            fill(x: x, y: base - h, width: w, height: h + height - base, color)
            switch dice.int(0...4) {
            case 0: polygon([(x, base - h), (x + w / 2, base - h - dice.int(8...18)), (x + w, base - h)], color)
            case 1: fill(x: x + w / 3, y: base - h - 7, width: w / 3, height: 7, color)
            case 2: fill(x: x + w / 2, y: base - h - 14, width: 1, height: 14, color)
            default: break
            }
            for wy in stride(from: base - h + 5, to: base - 4, by: 9) {
                for wx in stride(from: x + 4, to: x + w - 4, by: 7) where dice.chance(chance) {
                    fill(x: wx, y: wy, width: 3, height: 4, lit.opacity(0.5 + dice.unit() * 0.5))
                }
            }
            x += w + dice.int(0...3)
        }
    }

    mutating func arch(x: Int, y: Int, width w: Int, height h: Int, _ tint: Tint) {
        let r = w / 2
        fill(x: x, y: y + r, width: w, height: h - r, tint)
        for row in 0..<r {
            let dy = Double(r - row) - 0.5
            let half = Int((Double(r * r) - dy * dy).squareRoot().rounded())
            fill(x: x + r - half, y: y + row, width: half * 2, height: 1, tint)
        }
    }

    /// A clock that stopped three seconds short of midnight.
    mutating func clockFace(x: Int, y: Int, radius: Int) {
        let gold = Ramp(0xE0A93E)
        disc(x, y, radius + 4, gold[0])
        disc(x, y, radius + 2, gold[2])
        disc(x, y, radius - 2, gold[3])
        disc(x, y, radius - 4, Tint(0xF7F0DC))
        for hour in 0..<12 {
            let a = Double(hour) / 12 * 2 * Double.pi
            let inner = Double(radius) * (hour % 3 == 0 ? 0.66 : 0.74), outer = Double(radius) * 0.84
            line(x + Int((sine(a) * inner).rounded()), y - Int((cosine(a) * inner).rounded()),
                 x + Int((sine(a) * outer).rounded()), y - Int((cosine(a) * outer).rounded()), Tint(0x3A2A48))
        }
        func hand(_ turns: Double, _ length: Double, _ thickness: Int, _ tint: Tint) {
            let a = turns * 2 * Double.pi
            thickLine(x, y, x + Int((sine(a) * Double(radius) * length).rounded()),
                      y - Int((cosine(a) * Double(radius) * length).rounded()), thickness, tint)
        }
        hand(0.9999, 0.45, max(1, radius / 10), Tint(0x241A2C))
        hand(0.999, 0.68, max(1, radius / 14), Tint(0x241A2C))
        hand(57.0 / 60, 0.76, 1, Tint(0xC9364F))
        disc(x, y, max(1, radius / 12), gold[1])
    }

    mutating func tiles(top: Int, base: Ramp, rowHeight: Int, tileWidth: Int, dice: inout Dice) {
        fill(x: 0, y: top, width: width, height: height - top, base[0])
        var row = 0
        var y = top
        while y < height {
            var x = -(row % 2) * tileWidth / 2
            while x < width {
                let shade = dice.chance(0.2) ? 3 : (dice.chance(0.25) ? 1 : 2)
                fill(x: x + 1, y: y + 1, width: tileWidth - 1, height: rowHeight - 1, base[shade])
                fill(x: x + 1, y: y + 1, width: tileWidth - 1, height: 1, base[min(4, shade + 1)])
                x += tileWidth
            }
            y += rowHeight
            row += 1
        }
    }

    mutating func bricks(x: Int, y: Int, width w: Int, height h: Int, ramp: Ramp) {
        fill(x: x, y: y, width: w, height: h, ramp[0])
        var row = 0
        for by in stride(from: y, to: y + h, by: 6) {
            for bx in stride(from: x - (row % 2) * 6, to: x + w, by: 12) {
                let left = max(x, bx + 1), right = min(x + w, bx + 12)
                if right > left {
                    fill(x: left, y: by + 1, width: right - left, height: min(5, y + h - by - 1), ramp[(bx / 12 + row) % 3 == 0 ? 1 : 2])
                }
            }
            row += 1
        }
    }

    mutating func cobbles(top: Int, base: Ramp, dice: inout Dice) {
        fill(x: 0, y: top, width: width, height: height - top, base[0])
        var y = top + 4
        var row = 0
        while y < height + 4 {
            var x = -(row % 2) * 7
            while x < width {
                let rx = dice.int(6...9)
                ellipse(x + rx, y, rx - 1, 3, base[2])
                ellipse(x + rx - 1, y - 1, max(1, rx - 4), 1, base[dice.chance(0.3) ? 4 : 3])
                x += rx * 2
            }
            y += 8
            row += 1
        }
    }

    mutating func planks(top: Int, base: Ramp, dice: inout Dice) {
        fill(x: 0, y: top, width: width, height: height - top, base[0])
        var y = top
        while y < height {
            var x = -dice.int(0...40)
            while x < width {
                let length = dice.int(60...130)
                fill(x: x + 1, y: y + 1, width: length - 1, height: 9, base[2])
                fill(x: x + 1, y: y + 1, width: length - 1, height: 1, base[3])
                for _ in 0..<(length / 18) {
                    fill(x: x + dice.int(3...max(4, length - 12)), y: y + dice.int(3...8), width: dice.int(3...9), height: 1, base[1])
                }
                fill(x: x + 3, y: y + 4, width: 2, height: 2, base[0])
                fill(x: x + length - 4, y: y + 4, width: 2, height: 2, base[0])
                x += length
            }
            y += 11
        }
    }

    mutating func hills(base: Int, height rise: Int, color: Tint, snow: Tint, dice: inout Dice) {
        let phase = dice.unit() * 6
        var previous = 0
        for x in 0..<width {
            let t = Double(x)
            let ridge = 0.55 + 0.3 * sine(t / 71 + phase) + 0.15 * sine(t / 29 + phase * 2)
            let top = base - Int(Double(rise) * ridge)
            fill(x: x, y: top, width: 1, height: height - top, color)
            let cap = 3 + Int(2 + 2 * sine(t / 7)) + (top < previous ? 2 : 0)
            if ridge > 0.6 { fill(x: x, y: top, width: 1, height: cap, snow) }
            previous = top
        }
    }

    mutating func pine(x: Int, y: Int, height h: Int, color: Tint, snow: Tint) {
        for tier in 0..<3 {
            let top = y - h + tier * h / 4
            let half = h / 6 + tier * h / 12
            polygon([(x, top), (x + half + 1, top + h / 2), (x - half, top + h / 2)], color)
            polygon([(x, top), (x + half / 2 + 1, top + h / 6), (x - half / 2, top + h / 6)], snow)
        }
        fill(x: x - 1, y: y - h / 5, width: 3, height: h / 5, color)
    }

    mutating func gear(x: Int, y: Int, radius: Int, teeth: Int, ramp: Ramp) {
        let r = Double(radius)
        for i in 0..<teeth {
            let a = Double(i) / Double(teeth) * 2 * Double.pi
            let half = Double.pi / Double(teeth) * 0.55
            func point(_ angle: Double, _ d: Double) -> (Int, Int) {
                (x + Int((cosine(angle) * d).rounded()), y + Int((sine(angle) * d).rounded()))
            }
            polygon([point(a - half, r - 2), point(a - half * 0.6, r + max(4, r * 0.14)), point(a + half * 0.6, r + max(4, r * 0.14)),
                     point(a + half, r - 2)], ramp[2])
        }
        disc(x, y, radius, ramp[2])
        disc(x - 1, y - 1, radius - 3, ramp[3])
        disc(x, y, radius - 6, ramp[1])
        for i in 0..<5 {
            let a = Double(i) / 5 * 2 * Double.pi + 0.3
            disc(x + Int(cosine(a) * r * 0.48), y + Int(sine(a) * r * 0.48), max(2, radius / 6), ramp[0])
        }
        disc(x, y, max(3, radius / 5), ramp[3])
        disc(x, y, max(1, radius / 10), ramp[0])
    }

    // MARK: Shaded surfaces

    /// A fade with every step dithered, for skies and water.
    mutating func fade(rows: Range<Int>, _ colors: [UInt32]) {
        let tints = colors.map { Tint($0) }
        let span = Double(max(1, rows.count - 1))
        for y in rows where y >= 0 && y < height {
            let position = Double(y - rows.lowerBound) / span * Double(tints.count - 1)
            let index = min(tints.count - 2, Int(position))
            let part = position - Double(index)
            // Quarter steps between neighbouring colours keep the dither fine.
            let steps = (part * 4).rounded(.down)
            let a = tints[index].mixed(with: tints[index + 1], steps / 4)
            let b = tints[index].mixed(with: tints[index + 1], min(1, (steps + 1) / 4))
            let rest = part * 4 - steps
            for x in 0..<width {
                self[x, y] = rest > Self.bayer[(y & 3) * 4 + (x & 3)] ? b : a
            }
        }
    }

    /// A dithered fade through one material's seven shades, top to bottom. 3 is the colour
    /// itself, 0 the deepest shadow and 6 the brightest light.
    mutating func wash(x: Int, y: Int, width w: Int, height h: Int, _ ramp: Ramp, from top: Double, to bottom: Double) {
        guard w > 0, h > 0 else { return }
        for py in max(0, y)..<max(max(0, y), min(height, y + h)) {
            let level = top + (bottom - top) * Double(py - y) / Double(max(1, h - 1))
            let low = Int(level.rounded(.down))
            let part = level - Double(low)
            for px in max(0, x)..<max(max(0, x), min(width, x + w)) {
                let step = part > Self.bayer[(py & 3) * 4 + (px & 3)] ? low + 1 : low
                self[px, py] = ramp.tones[max(0, min(6, step))]
            }
        }
    }

    /// A raised block: lit on top and to the right, shaded below and to the left.
    mutating func bevel(x: Int, y: Int, width w: Int, height h: Int, _ ramp: Ramp, tone: Int = 3) {
        guard w > 1, h > 1 else { return }
        func shade(_ step: Int) -> Tint { ramp.tones[max(0, min(6, step))] }
        fill(x: x, y: y, width: w, height: h, shade(tone))
        fill(x: x, y: y, width: 1, height: h, shade(tone - 1))
        fill(x: x, y: y + h - 1, width: w, height: 1, shade(tone - 2))
        fill(x: x + w - 1, y: y, width: 1, height: h, shade(tone + 1))
        fill(x: x, y: y, width: w, height: 1, shade(tone + 2))
    }

    /// Courses of raised blocks with dark joints.
    mutating func masonry(
        x: Int, y: Int, width w: Int, height h: Int, _ ramp: Ramp, block: Int, course: Int, tone: Int = 3,
        dice: inout Dice
    ) {
        fill(x: x, y: y, width: w, height: h, ramp.tones[max(0, tone - 3)])
        var row = 0
        var by = y
        while by < y + h {
            var bx = x - (row % 2) * block / 2
            while bx < x + w {
                let left = max(x, bx), right = min(x + w, bx + block)
                let rows = min(course, y + h - by)
                if right - left > 2 && rows > 2 {
                    let step = dice.chance(0.22) ? tone - 1 : (dice.chance(0.15) ? tone + 1 : tone)
                    bevel(x: left, y: by, width: right - left - 1, height: rows - 1, ramp, tone: step)
                }
                bx += block
            }
            by += course
            row += 1
        }
    }

    /// Adds light, as a lamp does on screen.
    mutating func glow(x: Int, y: Int, radius: Int, color: Tint) {
        for dy in -radius...radius {
            for dx in -radius...radius {
                let px = x + dx, py = y + dy
                guard contains(px, py) else { continue }
                let near = 1 - Double(dx * dx + dy * dy).squareRoot() / Double(max(1, radius))
                guard near > 0 else { continue }
                let step = (near * 5).rounded(.up) / 5
                let strength = step * step * 120 / 255 * Double(color.a) / 255
                var under = self[px, py]
                under.r = UInt8(min(255, Double(under.r) + Double(color.r) * strength))
                under.g = UInt8(min(255, Double(under.g) + Double(color.g) * strength))
                under.b = UInt8(min(255, Double(under.b) + Double(color.b) * strength))
                self[px, py] = under
            }
        }
    }

    /// Every visible pixel moved part of the way to the colour of the air in front of it.
    func fogged(_ air: Tint, _ amount: Double) -> PixelImage {
        var result = self
        for y in 0..<height {
            for x in 0..<width where isOpaque(x, y) {
                let old = self[x, y]
                var new = old.mixed(with: air, amount)
                new.a = old.a
                result[x, y] = new
            }
        }
        return result
    }
}
