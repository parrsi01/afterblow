// Drawings must come out the same on every device, so sine and cosine are worked out here
// from a short series that is plenty precise for pictures.
func sine(_ angle: Double) -> Double {
    var a = angle.truncatingRemainder(dividingBy: 2 * Double.pi)
    if a > Double.pi { a -= 2 * Double.pi }
    if a < -Double.pi { a += 2 * Double.pi }
    if a > Double.pi / 2 { a = Double.pi - a }
    if a < -Double.pi / 2 { a = -Double.pi - a }
    let s = a * a
    return a * (1 - s / 6 * (1 - s / 20 * (1 - s / 42 * (1 - s / 72))))
}

func cosine(_ angle: Double) -> Double { sine(angle + Double.pi / 2) }
