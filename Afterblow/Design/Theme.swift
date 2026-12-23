import AfterblowArt
import SwiftUI

/// The colours of Tollhaven at night. Everything on screen uses these.
enum Theme {
    static let night = Tint(0x0E0B1C)
    static let panel = Tint(0x1D1833)
    static let raised = Tint(0x2D2650)
    static let edge = Tint(0x6C619C)
    static let ink = Tint(0xF4F1FF)
    static let muted = Tint(0xA9A2C9)
    static let faint = Tint(0x6E678C)
    static let shadow = Tint(0x0A0814, alpha: 220)
    static let gold = Tint(0xF2C14E)
    static let ember = Tint(0xFF7A45)
    static let cyan = Tint(0x7FE8FF)
    static let rose = Tint(0xFF5A76)
    static let leaf = Tint(0x7CE38B)

    /// Echoes of the left fighter are cyan, of the right one rose.
    static func echo(side: Int) -> Tint { side == 0 ? cyan : Tint(0xFF8AD8) }
}

extension Tint {
    var color: Color {
        Color(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

/// A rectangle with its corners stepped, the way a pixel artist rounds one.
struct PixelCorners: Shape {
    var step: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let s = min(step, rect.width / 3, rect.height / 3)
        path.move(to: CGPoint(x: rect.minX + s, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - s, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - s, y: rect.minY + s))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + s))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - s))
        path.addLine(to: CGPoint(x: rect.maxX - s, y: rect.maxY - s))
        path.addLine(to: CGPoint(x: rect.maxX - s, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + s, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + s, y: rect.maxY - s))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - s))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + s))
        path.addLine(to: CGPoint(x: rect.minX + s, y: rect.minY + s))
        path.closeSubpath()
        return path
    }
}

extension View {
    /// The standard box behind a group of things. Gold is for what stands out, so nothing
    /// shines through it.
    func pixelPanel(_ fill: Tint = Theme.panel, border: Tint = Theme.edge, opacity: Double = 0.94) -> some View {
        background(PixelCorners().fill(fill.color.opacity(fill == Theme.gold ? 1 : opacity)))
            .overlay(PixelCorners().stroke(border.color, lineWidth: 2))
    }
}

/// A button that goes down when pressed.
struct PixelButtonStyle: ButtonStyle {
    var fill = Theme.raised
    var border = Theme.edge

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .pixelPanel(configuration.isPressed ? Theme.edge : fill, border: configuration.isPressed ? Theme.gold : border)
            .offset(y: configuration.isPressed ? 2 : 0)
            .contentShape(Rectangle())
    }
}
