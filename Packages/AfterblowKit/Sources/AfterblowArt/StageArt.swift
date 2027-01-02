import AfterblowEngine

/// The places fights happen in: scenery that slides at different speeds, a floor whose rows
/// slide one by one, and the people and machines on it that move. Rendered in Blender by
/// `Tools/Blender/places.py`; lengths here are pixels of those renders.
public enum StageArt {
    public enum Weather: String, Sendable, Equatable, CaseIterable, Decodable {
        case clear, petals, leaves, snow, sparks
    }

    /// What a stage's file says about its pictures.
    public struct Plan: Sendable, Decodable {
        public struct Layer: Sendable, Decodable {
            public let picture: Int
            /// 0 stays put behind everything, 1 moves with the fighters, more is nearer than they are.
            public let depth: Double
            /// Lower ones are drawn first, among layers and actors alike.
            public let order: Double
            /// Seen in perspective: every row has a depth of its own.
            public let floor: Bool
            /// In front of the fighters.
            public let over: Bool
        }

        /// Something that moves: an onlooker, a gull, a gear.
        public struct Actor: Sendable, Decodable {
            public let frames: [Int]
            /// Shown instead while the crowd cheers. Empty for things that do not care.
            public let cheers: [Int]
            public let depth: Double
            public let order: Double
            /// Ticks each picture lasts.
            public let pace: Int
            public let phase: Int
            /// Units per tick sideways, coming back round at the far side.
            public let drift: Double
            /// Units it bobs up and down, and how many ticks that takes.
            public let lift: Double
            public let beat: Int

            /// Which picture to show after `tick` sixtieths of a second.
            public func picture(tick: Int, cheering: Bool) -> Int {
                if cheering, !cheers.isEmpty { return cheers[(tick / max(5, pace / 3) + phase) % cheers.count] }
                return frames[(tick / max(1, pace) + phase) % frames.count]
            }

            /// Pixels to the side of and above where the picture was drawn.
            public func offset(tick: Int, left: Int, width: Int) -> (x: Double, y: Double) {
                let up = beat > 0 ? lift * ArtScale.density * sine(2 * Double.pi * Double(tick) / Double(beat)) : 0
                guard drift != 0 else { return (0, up) }
                // Far enough out on both sides that nobody sees it turn back.
                let margin = Double(width) + 160, span = Double(StageArt.width) + margin * 2
                var x = (Double(left) + margin + drift * ArtScale.density * Double(tick)).truncatingRemainder(dividingBy: span)
                if x < 0 { x += span }
                return (x - margin - Double(left), up)
            }
        }

        /// A glow that flickers.
        public struct Light: Sendable, Decodable {
            /// In stage units.
            public let x: Int
            public let y: Int
            public let radius: Int
            public let color: UInt32
            public let depth: Double
        }

        public let weather: Weather
        /// The light that falls on the fighters, and how much of it there is.
        public let tint: UInt32
        public let tintAmount: Double
        public let layers: [Layer]
        public let actors: [Actor]
        public let lights: [Light]
    }

    public static let width = 1152
    public static let height = 576
    /// The row that fighters stand on.
    public static let floorRow = 490
    /// Where the floor's lines would meet, far off.
    static let horizon = 302.4
    /// Nothing is painted below this row.
    public static let bottomRow = 568
    /// The floor is cut into strips this tall.
    public static let strip = 2

    /// How fast the strip of floor that starts at this row moves against the fighters.
    public static func depth(row: Int) -> Double { (Double(row) + 1 - horizon) / (Double(floorRow) - horizon) }

    public struct Scene: Sendable {
        public let id: StageID
        public let file: ArtFile
        public let plan: Plan

        /// How strong the shadows are: there is daylight on three stages, and night on the others.
        public var sun: Double {
            switch id {
            case .mill, .cove, .garden: 1
            case .frost: 0.75
            case .fair, .clock: 0.6
            }
        }

        public enum Part: Sendable {
            case all
            /// Without what stands in front of the fighters, and only that.
            case behind, front
        }

        /// The stage as one picture, for menus, share cards and previews. `camera` is how
        /// many units the view has moved from the middle.
        public func still(
            camera: Double = 0, tick: Int = 0, cheering: Bool = false, part: Part = .all
        ) -> PixelImage {
            var image = PixelImage(
                width: StageArt.width, height: StageArt.height, fill: part == .front ? .clear : Tint(0x0E0A1C))
            var steps: [(order: Double, draw: (inout PixelImage) -> Void)] = []
            let shift = camera * ArtScale.density
            for layer in plan.layers where part == .all || layer.over == (part == .front) {
                let picture = file.pictures[layer.picture], drawn = file.image(layer.picture)
                steps.append((layer.over ? 100 : layer.order, { image in
                    guard layer.floor else {
                        return image.draw(drawn, x: picture.x - Int((shift * layer.depth).rounded()), y: picture.y)
                    }
                    for row in stride(from: 0, to: drawn.height, by: StageArt.strip) {
                        let moved = Int((shift * StageArt.depth(row: picture.y + row)).rounded())
                        image.draw(drawn, rows: row..<min(drawn.height, row + StageArt.strip), x: picture.x - moved, y: picture.y)
                    }
                }))
            }
            for actor in plan.actors where part != .front {
                let index = actor.picture(tick: tick, cheering: cheering), picture = file.pictures[index]
                let offset = actor.offset(tick: tick, left: picture.x, width: picture.width)
                steps.append((actor.order, { image in
                    image.draw(file.image(index), x: picture.x + Int((offset.x - shift * actor.depth).rounded()),
                               y: picture.y - Int(offset.y.rounded()))
                }))
            }
            for step in steps.sorted(by: { $0.order < $1.order }) { step.draw(&image) }
            return image
        }
    }

    public static func scene(_ id: StageID) -> Scene {
        do {
            let file = try ArtFile(named: id.rawValue)
            guard let plan = file.stage, plan.isSound(for: file) else { throw ArtFile.Problem.damaged(id.rawValue) }
            return Scene(id: id, file: file, plan: plan)
        } catch { fatalError("The game's picture of \(id.title) cannot be read: \(error)") }
    }
}

extension StageArt.Plan {
    /// Every number in the plan points at something that exists.
    func isSound(for file: ArtFile) -> Bool {
        let known = file.pictures.indices
        return !layers.isEmpty && layers.allSatisfy { known.contains($0.picture) }
            && actors.allSatisfy { !$0.frames.isEmpty && ($0.frames + $0.cheers).allSatisfy(known.contains) && $0.phase >= 0 }
    }
}
