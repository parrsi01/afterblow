/// The game's own lettering: seven pixels tall with two more for tails.
public enum PixelFont {
    public static let ascent = 7
    public static let lineHeight = 11
    static let spacing = 1
    static let spaceWidth = 3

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
        "+": "... ... .#. ### .#. ... ...",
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
        if character == " " { return Glyph(width: spaceWidth, pixels: []) }
        return glyphs[character] ?? glyphs["?"]
    }

    public static func supports(_ character: Character) -> Bool {
        character == " " || character == "\n" || glyphs[character] != nil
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
}
