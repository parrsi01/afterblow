import AfterblowEngine
import Foundation
#if canImport(Compression)
import Compression
#endif

/// A file of pictures rendered in Blender and packed by `Tools/Blender/pack.py`.
///
/// Pictures are stored as numbers in a palette. Fighters have two palettes for the same
/// numbers, one for each of the colour sets that were rendered; `Dye` makes the others.
public struct ArtFile: Sendable {
    public struct Picture: Sendable {
        public let width: Int
        public let height: Int
        /// Where the top left corner goes, from the point the file measures from.
        public let x: Int
        public let y: Int
        let palette: Int
        let offset: Int
    }

    public enum Problem: Error, Equatable {
        case missing(String), damaged(String)
    }

    private struct Header: Decodable {
        let palettes: [[[UInt32]]]
        let pictures: [[Int]]
        let actions: [String: [Int]]?
        let stage: StageArt.Plan?
    }

    public let pictures: [Picture]
    /// First picture and number of pictures of everything that has a name.
    let actions: [String: [Int]]
    let stage: StageArt.Plan?
    /// By palette, colour set and number: R, G, B, A in memory order, not premultiplied.
    private var palettes: [[[UInt32]]]
    private let body: [UInt8]
    private let start: Int

    /// Reads one of the files that come with the game, by its name without the ending.
    init(named name: String) throws {
        guard let url = Bundle.module.url(forResource: name, withExtension: "art", subdirectory: "Renders"),
              let data = try? Data(contentsOf: url)
        else { throw Problem.missing(name) }
        do { try self.init([UInt8](data)) } catch { throw Problem.damaged(name) }
    }

    init(_ bytes: [UInt8]) throws {
        guard bytes.count > 8, bytes[0..<4].elementsEqual("AFB1".utf8) else { throw Problem.damaged("start") }
        let size = Self.number(bytes, at: 4)
        guard let body = Self.unpacked(bytes, from: 8, size: size), body.count == size, size > 4 else {
            throw Problem.damaged("contents")
        }
        let length = Self.number(body, at: 0)
        guard length > 0, 4 + length <= size else { throw Problem.damaged("header") }
        let header = try JSONDecoder().decode(Header.self, from: Data(body[4..<(4 + length)]))
        pictures = try header.pictures.map { entry in
            guard entry.count == 6, entry[0] > 0, entry[1] > 0, header.palettes.indices.contains(entry[4]),
                  entry[5] >= 0, 4 + length + entry[5] + entry[0] * entry[1] <= size
            else { throw Problem.damaged("picture") }
            return Picture(width: entry[0], height: entry[1], x: entry[2], y: entry[3], palette: entry[4], offset: entry[5])
        }
        // A full table for each palette, so that no number can point past its end.
        palettes = header.palettes.map { sets in
            sets.map { $0 + Array(repeating: 0, count: max(0, 256 - $0.count)) }
        }
        actions = header.actions ?? [:]
        stage = header.stage
        self.body = body
        start = 4 + length
    }

    /// The same pictures of a fighter in every colour set, in the order of `ColorSet.allCases`.
    func dyed(for id: FighterID) -> ArtFile {
        var file = self
        file.palettes = palettes.map { sets in
            sets.count < 2 ? sets : Dye.palettes(first: sets[0], second: sets[1], for: id)
        }
        return file
    }

    private static func number(_ bytes: [UInt8], at index: Int) -> Int {
        Int(bytes[index]) | Int(bytes[index + 1]) << 8 | Int(bytes[index + 2]) << 16 | Int(bytes[index + 3]) << 24
    }

    private static func unpacked(_ bytes: [UInt8], from: Int, size: Int) -> [UInt8]? {
        #if canImport(Compression)
        return [UInt8](unsafeUninitializedCapacity: size) { output, count in
            count = bytes.withUnsafeBufferPointer { input in
                compression_decode_buffer(
                    output.baseAddress!, size, input.baseAddress! + from, input.count - from, nil, COMPRESSION_ZLIB)
            }
        }
        #else
        return Inflate.unpack(bytes, from: from, size: size)
        #endif
    }

    // MARK: Pictures

    private func colors(of picture: Picture, set: Int) -> [UInt32] {
        let sets = palettes[picture.palette]
        return sets[min(max(0, set), sets.count - 1)]
    }

    public func image(_ index: Int, set: Int = 0) -> PixelImage {
        let picture = pictures[index]
        let colors = colors(of: picture, set: set)
        let from = start + picture.offset
        let pixels = [UInt32](unsafeUninitializedCapacity: picture.width * picture.height) { output, count in
            count = picture.width * picture.height
            for i in 0..<count { output[i] = colors[Int(body[from + i])] }
        }
        return PixelImage(width: picture.width, height: picture.height, pixels: pixels)
    }

    /// Many pictures on one sheet, for a single texture. Bytes are premultiplied RGBA.
    public struct Page: Sendable {
        public let width: Int
        public let height: Int
        public let bytes: [UInt8]
        /// Column and row of each picture's top left corner, in the order they were asked for.
        public let places: [(x: Int, y: Int)]
    }

    public func page(_ indices: [Int], set: Int = 0, width: Int = 2048) -> Page {
        // Shelves of similar height, tallest first, with a gap so that no neighbour shows.
        let order = indices.indices.sorted { pictures[indices[$0]].height > pictures[indices[$1]].height }
        var places = [(x: Int, y: Int)](repeating: (0, 0), count: indices.count)
        var x = 1, y = 1, shelf = 0
        var known: [Int: (x: Int, y: Int)] = [:]
        for slot in order {
            let picture = pictures[indices[slot]]
            // The same drawing used twice is kept once.
            if let place = known[picture.offset] {
                places[slot] = place
                continue
            }
            if x + picture.width + 1 > width {
                x = 1
                y += shelf + 1
                shelf = 0
            }
            places[slot] = (x, y)
            known[picture.offset] = (x, y)
            x += picture.width + 1
            shelf = max(shelf, picture.height)
        }
        let height = y + shelf + 1
        var multiplied: [Int: [UInt32]] = [:]
        for index in indices where multiplied[pictures[index].palette] == nil {
            multiplied[pictures[index].palette] = colors(of: pictures[index], set: set).map(PixelImage.premultiplied)
        }
        let bytes = [UInt8](unsafeUninitializedCapacity: width * height * 4) { output, count in
            count = width * height * 4
            output.initialize(repeating: 0)
            output.withMemoryRebound(to: UInt32.self) { pixels in
                for (slot, index) in indices.enumerated() {
                    let picture = pictures[index], place = places[slot]
                    let colors = multiplied[picture.palette]!
                    for row in 0..<picture.height {
                        let to = (place.y + row) * width + place.x, from = start + picture.offset + row * picture.width
                        for column in 0..<picture.width { pixels[to + column] = colors[Int(body[from + column])] }
                    }
                }
            }
        }
        return Page(width: width, height: height, bytes: bytes, places: places)
    }
}
