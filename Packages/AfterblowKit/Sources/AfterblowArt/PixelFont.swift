/// The game's own lettering: seven pixels tall with two more for tails.
public enum PixelFont {
    public static let ascent = 7
    public static let lineHeight = 11
    static let spacing = 1
    static let spaceWidth = 3

    /// A padlock. It has no place among the ordinary characters.
    public static let lock: Character = "\u{E001}"

    /// Rows from the top, separated by spaces. `#` is ink.
    private static let shapes: [Character: String] = [
        "A": ".###. #...# #...# ##### #...# #...# #...#",
        "B": "####. #...# #...# ####. #...# #...# ####.",
        "C": ".###. #...# #.... #.... #.... #...# .###.",
        "D": "####. #...# #...# #...# #...# #...# ####.",
        "E": "##### #.... #.... ####. #.... #.... #####",
        "F": "##### #.... #.... ####. #.... #.... #....",
        "G": ".###. #...# #.... #.### #...# #...# .####",
        "H": "#...# #...# #...# ##### #...# #...# #...#",
        "I": "### .#. .#. .#. .#. .#. ###",
        "J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
        "K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
        "L": "#.... #.... #.... #.... #.... #.... #####",
        "M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
        "N": "#...# ##..# ##..# #.#.# #..## #..## #...#",
        "O": ".###. #...# #...# #...# #...# #...# .###.",
        "P": "####. #...# #...# ####. #.... #.... #....",
        "Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
        "R": "####. #...# #...# ####. #.#.. #..#. #...#",
        "S": ".#### #.... #.... .###. ....# ....# ####.",
        "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
        "U": "#...# #...# #...# #...# #...# #...# .###.",
        "V": "#...# #...# #...# #...# #...# .#.#. ..#..",
        "W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
        "X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
        "Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
        "Z": "##### ....# ...#. ..#.. .#... #.... #####",
        "a": "..... ..... .###. ....# .#### #...# .####",
        "b": "#.... #.... ####. #...# #...# #...# ####.",
        "c": "..... ..... .###. #.... #.... #.... .###.",
        "d": "....# ....# .#### #...# #...# #...# .####",
        "e": "..... ..... .###. #...# ##### #.... .###.",
        "f": "..## .#.. #### .#.. .#.. .#.. .#..",
        "g": "..... ..... .#### #...# #...# #...# .#### ....# .###.",
        "h": "#.... #.... ####. #...# #...# #...# #...#",
        "i": "# . # # # # #",
        "j": "..# ... ..# ..# ..# ..# ..# #.# .#.",
        "k": "#... #... #..# #.#. ##.. #.#. #..#",
        "l": "#. #. #. #. #. #. .#",
        "m": "..... ..... ##.#. #.#.# #.#.# #.#.# #.#.#",
        "n": "..... ..... ####. #...# #...# #...# #...#",
        "o": "..... ..... .###. #...# #...# #...# .###.",
        "p": "..... ..... ####. #...# #...# #...# ####. #.... #....",
        "q": "..... ..... .#### #...# #...# #...# .#### ....# ....#",
        "r": ".... .... #.## ##.. #... #... #...",
        "s": "..... ..... .#### #.... .###. ....# ####.",
        "t": ".#.. .#.. #### .#.. .#.. .#.. ..##",
        "u": "..... ..... #...# #...# #...# #..## .##.#",
        "v": "..... ..... #...# #...# #...# .#.#. ..#..",
        "w": "..... ..... #...# #.#.# #.#.# #.#.# .#.#.",
        "x": "..... ..... #...# .#.#. ..#.. .#.#. #...#",
        "y": "..... ..... #...# #...# #...# #...# .#### ....# .###.",
        "z": "..... ..... ##### ...#. ..#.. .#... #####",
        "0": ".###. #...# #..## #.#.# ##..# #...# .###.",
        "1": ".#. ##. .#. .#. .#. .#. ###",
        "2": ".###. #...# ....# ...#. ..#.. .#... #####",
        "3": "####. ....# ....# .###. ....# ....# ####.",
        "4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
        "5": "##### #.... ####. ....# ....# #...# .###.",
        "6": ".###. #.... #.... ####. #...# #...# .###.",
        "7": "##### ....# ...#. ..#.. .#... .#... .#...",
        "8": ".###. #...# #...# .###. #...# #...# .###.",
        "9": ".###. #...# #...# .#### ....# ....# .###.",
        ".": ". . . . . . #",
        ",": ".. .. .. .. .. .# .# #.",
        "!": "# # # # # . #",
        "?": ".###. #...# ....# ...#. ..#.. ..... ..#..",
        ":": ". . # . . # .",
        ";": ".. .. .# .. .. .# .# #.",
        "'": "# # . . . . .",
        "’": "# # . . . . .",
        "\"": "#.# #.# ... ... ... ... ...",
        "“": "#.# #.# ... ... ... ... ...",
        "”": "#.# #.# ... ... ... ... ...",
        "-": "... ... ... ### ... ... ...",
        "–": "... ... ... ### ... ... ...",
        "—": "..... ..... ..... ##### ..... ..... .....",
        "+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
        "/": "....# ...#. ...#. ..#.. .#... .#... #....",
        "(": ".# #. #. #. #. #. .#",
        ")": "#. .# .# .# .# .# #.",
        "%": "##..# ##.#. ...#. ..#.. .#... .#.## #..##",
        "&": ".##.. #..#. .##.. .##.# #..#. #..#. .##.#",
        "#": ".#.#. .#.#. ##### .#.#. ##### .#.#. .#.#.",
        "*": "..... ..#.. #.#.# .###. #.#.# ..#.. .....",
        "<": "... ..# .#. #.. .#. ..# ...",
        ">": "... #.. .#. ..# .#. #.. ...",
        "=": "... ... ### ... ### ... ...",
        "…": "..... ..... ..... ..... ..... ..... #.#.#",
        "·": ". . . # . . .",
        "×": "... ... #.# .#. #.# ... ...",
        "★": "..#.. ..#.. ##### .###. .#.#. #...# .....",
        // Money, for prices as the App Store writes them.
        "$": "..#.. .#### #.#.. .###. ..#.# ####. ..#..",
        "€": "..### .#..# ####. .#... ####. .#..# ..###",
        "£": "..##. .#..# .#... ####. .#... .#... #####",
        "¥": "#...# .#.#. ##### ..#.. ##### ..#.. ..#..",
        "₩": "#.#.# #.#.# ##### #.#.# ##### .#.#. .#.#.",
        "ł": ".#. .#. .## ##. .#. .#. .##",
        "č": ".#.#. ..#.. .###. #.... #.... #.... .###.",
        lock: ".###. #...# #...# ##### ##.## ##.## #####",
        "◀": "...# ..## .### #### .### ..## ...#",
        "▶": "#... ##.. ###. #### ###. ##.. #...",
    ]

    struct Glyph {
        let width: Int
        /// Lit pixels as (x, y) from the top left.
        let pixels: [(Int, Int)]
    }

    private static let glyphs: [Character: Glyph] = shapes.mapValues { text in
        var pixels: [(Int, Int)] = []
        var width = 0
        for (y, row) in text.split(separator: " ").enumerated() {
            width = max(width, row.count)
            for (x, mark) in row.enumerated() where mark == "#" { pixels.append((x, y)) }
        }
        return Glyph(width: width, pixels: pixels)
    }

    static func glyph(_ character: Character) -> Glyph? {
        if isSpace(character) { return Glyph(width: spaceWidth, pixels: []) }
        return glyphs[character] ?? glyphs["?"]
    }

    public static func supports(_ character: Character) -> Bool {
        isSpace(character) || character == "\n" || glyphs[character] != nil
    }

    /// Prices come with spaces that must not break: a normal one or a narrow one.
    private static func isSpace(_ character: Character) -> Bool {
        character == " " || character == "\u{00A0}" || character == "\u{202F}"
    }

    /// Width in pixels of one line.
    public static func width(of text: String) -> Int {
        var total = 0
        for character in text { total += (glyph(character)?.width ?? 0) + spacing }
        return max(0, total - spacing)
    }

    /// Breaks text into lines no wider than `limit`, at spaces where it can.
    public static func wrap(_ text: String, width limit: Int) -> [String] {
        var lines: [String] = []
        for paragraph in text.split(separator: "\n", omittingEmptySubsequences: false) {
            var line = ""
            for word in paragraph.split(separator: " ") {
                let candidate = line.isEmpty ? String(word) : line + " " + word
                if width(of: candidate) <= limit || line.isEmpty {
                    line = candidate
                } else {
                    lines.append(line)
                    line = String(word)
                }
            }
            lines.append(line)
        }
        return lines
    }

    public enum Alignment: Sendable {
        case leading, center, trailing
    }

    /// Lines of text as a picture, with a drop shadow or a full outline for legibility.
    public static func render(
        _ lines: [String], color: Tint, shadow: Tint? = nil, outline: Tint? = nil, alignment: Alignment = .leading
    ) -> PixelImage {
        let widest = lines.map(width(of:)).max() ?? 0
        var image = PixelImage(width: max(1, widest + 2), height: max(1, lines.count * lineHeight + 1))
        for (row, line) in lines.enumerated() {
            var x = 1
            switch alignment {
            case .leading: break
            case .center: x += (widest - width(of: line)) / 2
            case .trailing: x += widest - width(of: line)
            }
            let y = 1 + row * lineHeight
            for character in line {
                guard let glyph = glyph(character) else { continue }
                if let outline {
                    for (px, py) in glyph.pixels {
                        for dy in -1...1 {
                            for dx in -1...1 { image[x + px + dx, y + py + dy] = outline }
                        }
                    }
                }
                x += glyph.width + spacing
            }
            x -= line.reduce(0) { $0 + (glyph($1)?.width ?? 0) + spacing }
            for character in line {
                guard let glyph = glyph(character) else { continue }
                if let shadow {
                    for (px, py) in glyph.pixels { image[x + px + 1, y + py + 1] = shadow }
                }
                for (px, py) in glyph.pixels { image[x + px, y + py] = color }
                x += glyph.width + spacing
            }
        }
        return image
    }

    public static func render(_ text: String, color: Tint, shadow: Tint? = nil, outline: Tint? = nil) -> PixelImage {
        render([text], color: color, shadow: shadow, outline: outline)
    }

    // MARK: Fine lettering

    /// How many pixels each one of the plain font's can become with its corners rounded off.
    public static let sizes = [2, 3, 4, 6, 8, 9, 12, 16, 18, 24, 27, 32, 36, 48]

    /// The size closest to `wanted`.
    public static func size(near wanted: Double) -> Int {
        sizes.min { abs(Double($0) - wanted) < abs(Double($1) - wanted) } ?? 2
    }

    /// The same letters at a higher resolution, to go with the rendered art. `size`, one of
    /// `sizes`, is how many pixels each of the plain font's becomes.
    public static func fine(
        _ lines: [String], size: Int = 2, color: Tint, shadow: Tint? = nil, outline: Tint? = nil,
        alignment: Alignment = .leading
    ) -> PixelImage {
        let ink = render(lines, color: Tint(0xFFFFFF), alignment: alignment).rounded(size)
        var image = PixelImage(width: ink.width, height: ink.height)
        if let outline {
            let reach = size < 4 ? size : size / 2 + 1
            var around: [(Int, Int)] = []
            for dy in -reach...reach {
                for dx in -reach...reach where dx * dx + dy * dy <= reach * reach + 1 { around.append((dx, dy)) }
            }
            for y in 0..<ink.height {
                for x in 0..<ink.width where ink.isOpaque(x, y) && !ink.isSurrounded(x, y) {
                    for (dx, dy) in around { image[x + dx, y + dy] = outline }
                }
            }
        }
        if let shadow {
            let fall = max(1, size / 2)
            for y in 0..<ink.height {
                for x in 0..<ink.width where ink.isOpaque(x, y) { image[x + fall, y + fall] = shadow }
            }
        }
        // Lighter towards the top, like enamel on a sign.
        let top = color.mixed(with: Tint(0xFFFFFF), 0.45), low = color.mixed(with: Tint(0x2A1040), 0.20)
        for y in 0..<ink.height {
            let row = Double(y % (lineHeight * size)) / Double(size) - 1
            let place = max(0, min(1, row / Double(ascent)))
            var tint = place < 0.42 ? top.mixed(with: color, place / 0.42) : color.mixed(with: low, (place - 0.42) / 0.58)
            tint.a = color.a
            for x in 0..<ink.width where ink.isOpaque(x, y) { image[x, y] = tint }
        }
        return image
    }

    public static func fine(
        _ text: String, size: Int = 2, color: Tint, shadow: Tint? = nil, outline: Tint? = nil
    ) -> PixelImage {
        fine([text], size: size, color: color, shadow: shadow, outline: outline)
    }
}
