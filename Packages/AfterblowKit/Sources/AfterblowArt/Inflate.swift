#if !canImport(Compression)

/// Unpacks a DEFLATE stream (RFC 1951) where Apple's Compression framework does not exist,
/// so that the art can be tested on any machine.
enum Inflate {
    private struct Table {
        var counts = [Int](repeating: 0, count: 16)
        var symbols: [Int] = []

        init(_ lengths: ArraySlice<Int>) {
            for length in lengths { counts[length] += 1 }
            counts[0] = 0
            for length in 1...15 {
                for (symbol, own) in lengths.enumerated() where own == length { symbols.append(symbol) }
            }
        }
    }

    static func unpack(_ input: [UInt8], from: Int, size: Int) -> [UInt8]? {
        var output: [UInt8] = []
        output.reserveCapacity(size)
        var position = from, held = 0, available = 0

        func bits(_ count: Int) -> Int? {
            while available < count {
                guard position < input.count else { return nil }
                held |= Int(input[position]) << available
                position += 1
                available += 8
            }
            let value = held & ((1 << count) - 1)
            held >>= count
            available -= count
            return value
        }

        func symbol(_ table: Table) -> Int? {
            var code = 0, first = 0, index = 0
            for length in 1...15 {
                guard let bit = bits(1) else { return nil }
                code |= bit
                let count = table.counts[length]
                if code - count < first { return table.symbols[index + (code - first)] }
                index += count
                first = (first + count) << 1
                code <<= 1
            }
            return nil
        }

        let lengthBase = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
        let lengthExtra = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
        let distanceBase = [
            1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193,
            12289, 16385, 24577,
        ]
        let distanceExtra = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
        let order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]

        while true {
            guard let last = bits(1), let kind = bits(2) else { return nil }
            var literals: Table, distances: Table
            switch kind {
            case 0:
                held = 0
                available = 0
                guard position + 4 <= input.count else { return nil }
                let length = Int(input[position]) | Int(input[position + 1]) << 8
                position += 4
                guard position + length <= input.count else { return nil }
                output.append(contentsOf: input[position..<(position + length)])
                position += length
                if last == 1 { return output }
                continue
            case 1:
                literals = Table((0..<288).map { $0 < 144 ? 8 : $0 < 256 ? 9 : $0 < 280 ? 7 : 8 }[...])
                distances = Table([Int](repeating: 5, count: 30)[...])
            case 2:
                guard let a = bits(5), let b = bits(5), let c = bits(4) else { return nil }
                var lengths = [Int](repeating: 0, count: 19)
                for index in 0..<(c + 4) {
                    guard let length = bits(3) else { return nil }
                    lengths[order[index]] = length
                }
                let codes = Table(lengths[...])
                lengths = []
                while lengths.count < a + 257 + b + 1 {
                    guard let code = symbol(codes) else { return nil }
                    switch code {
                    case 0..<16: lengths.append(code)
                    case 16:
                        guard let previous = lengths.last, let more = bits(2) else { return nil }
                        lengths.append(contentsOf: repeatElement(previous, count: more + 3))
                    case 17:
                        guard let more = bits(3) else { return nil }
                        lengths.append(contentsOf: repeatElement(0, count: more + 3))
                    default:
                        guard let more = bits(7) else { return nil }
                        lengths.append(contentsOf: repeatElement(0, count: more + 11))
                    }
                }
                literals = Table(lengths[0..<(a + 257)])
                distances = Table(Array(lengths[(a + 257)..<(a + 257 + b + 1)])[...])
            default:
                return nil
            }
            while true {
                guard let code = symbol(literals) else { return nil }
                if code < 256 {
                    output.append(UInt8(code))
                } else if code == 256 {
                    break
                } else {
                    guard code <= 285, let more = bits(lengthExtra[code - 257]), let far = symbol(distances), far < 30,
                          let beyond = bits(distanceExtra[far])
                    else { return nil }
                    let distance = distanceBase[far] + beyond
                    guard distance <= output.count else { return nil }
                    for _ in 0..<(lengthBase[code - 257] + more) { output.append(output[output.count - distance]) }
                }
            }
            if last == 1 { return output }
        }
    }
}

#endif
