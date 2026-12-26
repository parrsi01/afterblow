/// The round buttons under the right thumb, and what is drawn on them.
public enum ControlArt {
    public enum Icon: CaseIterable, Sendable {
        case light, heavy, special, echo, surge, block
    }

    /// A button: a bright ring, a glassy middle and a fill that rises with `level` of 16.
    public static func disc(radius: Int, fill: Tint, edge: Tint, level: Int = 0) -> PixelImage {
        let size = radius * 2 + 1
        var image = PixelImage(width: size, height: size)
        let surface = size - size * level / 16
        for y in 0..<size {
            for x in 0..<size {
                let dx = Double(x - radius), dy = Double(y - radius)
                let distance = (dx * dx + dy * dy).squareRoot()
                guard distance <= Double(radius) + 0.3 else { continue }
                let share = Double(y) / Double(size)
                if distance > Double(radius) - 1.2 {
                    image[x, y] = Tint(0x0A0618, alpha: 220)
                } else if distance > Double(radius) - 4.4 {
                    image[x, y] = edge.mixed(with: share < 0.5 ? Tint(0xFFFFFF) : Tint(0x140A28), abs(0.5 - share) * 0.9)
                } else {
                    var color = level > 0 && y >= surface
                        ? edge.mixed(with: Tint(0xFFFFFF), y < surface + 2 ? 0.6 : 0.12 * (1 - share)) : fill.mixed(with: Tint(0xFFFFFF), max(0, 0.22 - share * 0.5))
                    color.a = level > 0 && y >= surface ? 178 : fill.a
                    image[x, y] = color
                }
            }
        }
        return image
    }

    /// How large a dot of the drawing can be for the picture to sit well inside a button.
    public static func dot(for icon: Icon, radius: Int) -> Int {
        let rows = drawing(icon), longest = max(rows.count, rows.map(\.count).max() ?? 0) + 2
        return max(1, min(3, Int(Double(radius) * 1.36) / longest))
    }

    /// The picture on a button, with a dark outline so that it stands out from any fill.
    /// Every dot of the drawing is `dot` pixels wide.
    public static func icon(_ icon: Icon, color: Tint, dot: Int = 2) -> PixelImage {
        let rows = drawing(icon), width = rows.map(\.count).max() ?? 0
        var image = PixelImage(width: (width + 2) * dot, height: (rows.count + 2) * dot)
        let night = Tint(0x0E0B1C)
        func mark(_ x: Int, _ y: Int, _ tint: Tint) { image.fill(x: (x + 1) * dot, y: (y + 1) * dot, width: dot, height: dot, tint) }
        for (y, row) in rows.enumerated() {
            for (x, dot) in row.enumerated() where dot != "." {
                for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] { mark(x + dx, y + dy, night) }
            }
        }
        for (y, row) in rows.enumerated() {
            for (x, dot) in row.enumerated() {
                switch dot {
                case "#": mark(x, y, color)
                // Lit from above, like everything else in Tollhaven.
                case "+": mark(x, y, color.mixed(with: Tint(0xFFFFFF), 0.6))
                case "-": mark(x, y, color.mixed(with: Tint(0x140A28), 0.45))
                default: break
                }
            }
        }
        return image
    }

    private static func drawing(_ icon: Icon) -> [String] {
        switch icon {
        // A fist, with the wind behind it.
        case .light: [
            "....+++.+++.+++.",
            "...+##-+##-+##-+",
            "-..+##-+##-+##-#",
            "...+##-+##-+##-#",
            "--.+##-+##-+##-#",
            "...+##-##--##-##",
            "-..+-----####-##",
            "...++++++####-#-",
            "--.+########-##-",
            "....+#########-.",
            "-....+#######-..",
            ".....--------...",
        ]
        // A blow landing.
        case .heavy: [
            ".....#.........",
            ".....##...#....",
            ".....##..##....",
            ".###.######....",
            "..#####+######.",
            "...##+++++####.",
            "...##+++++###..",
            ".-###+++++#-...",
            ".-###+++++###-.",
            "...-#+++++-----",
            "...-###+###....",
            "...#--##-##-...",
            "..-...##..--...",
            "......--...-...",
        ]
        case .special: [
            "......+......",
            "......+......",
            ".....+#+.....",
            ".....+##.....",
            "++++++##+++++",
            ".+#########-.",
            "..+#######-..",
            "...+#####-...",
            "..+###-###-..",
            "..+##-.-##-..",
            ".+#-.....-#-.",
        ]
        // Three seconds back.
        case .echo: [
            ".....+.........",
            "....++++++.....",
            "...+++++++++...",
            "....++...++++..",
            ".....+.....+++.",
            "............++.",
            "......+++...###",
            "##......+....##",
            "##.....++....##",
            "##......+....##",
            "###...+++...###",
            ".##.........##.",
            ".---.......---.",
            "..----...----..",
            "...---------...",
            ".....-----.....",
        ]
        // Everything at once.
        case .surge: [
            "......++#..",
            ".....+##...",
            "....+##....",
            "...+##-....",
            "..+######+.",
            ".+######-..",
            "....-##-...",
            "....##-....",
            "...##-.....",
            "..##-......",
            "..-........",
        ]
        case .block: [
            ".+++++++++.",
            "+###+#####-",
            "+##+######-",
            "+##+######-",
            "+##+######-",
            "+#########-",
            ".+#######-.",
            ".+#######-.",
            "..+#####-..",
            "...+###-...",
            ".....-.....",
        ]
        }
    }
}
