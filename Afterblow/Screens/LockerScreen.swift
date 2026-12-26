import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowStore
import SwiftUI

/// What goes along into fights against the computer: perks in the gym bag, and one power-up in
/// the lunch box.
struct LockerScreen: View {
    @EnvironmentObject private var model: AppModel
    /// The perk the words below are about.
    @State private var shown: Perk?

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size, hasLunch = model.has(.lunchBox) || model.store.isEnabled
            let side: CGFloat = hasLunch ? min(276, max(196, (size.width * 0.33).rounded())) : 0
            let room = size.width - 28 - (hasLunch ? side + 12 : 0), height = size.height - 98
            ZStack {
                Backdrop(stage: .mill, dim: 0.72)
                VStack(alignment: .leading, spacing: 8) {
                    MenuBar(title: "Locker", back: { model.go(.title, .back) })
                    HStack(alignment: .top, spacing: 12) {
                        bag(width: room, height: height)
                        if hasLunch { lunch(width: side, height: height) }
                    }
                    PixelText(size.width < 640 ? "Only against the computer, and not in the Daily Bout."
                                : "Only against the computer. The Daily Bout and two players are the same for everybody.",
                              scale: 1.5, outline: Theme.night)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
        .onAppear { shown = model.bag.first ?? Perk.allCases.first(where: model.owns) ?? .mouthguard }
    }

    // MARK: The bag

    private func bag(width: CGFloat, height: CGFloat) -> some View {
        let inner = width - 20, gap: CGFloat = 6
        let cell = CGSize(width: ((inner - gap * 2) / 3).rounded(.down), height: min(96, ((height - 20 - 26 - 62 - gap) / 2).rounded(.down)))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                PixelText("Gym bag", scale: 2, color: Theme.gold)
                Spacer(minLength: 0)
                PixelText(model.room == 1 ? "Pick one" : "Pick two", scale: 1.5, color: Theme.muted)
            }
            VStack(spacing: gap) {
                ForEach(0..<2, id: \.self) { row in
                    HStack(spacing: gap) {
                        ForEach(0..<3, id: \.self) { column in card(Perk.allCases[row * 3 + column], size: cell) }
                    }
                }
            }
            if let shown { words(about: shown, width: inner) }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(width: width, height: height, alignment: .topLeading)
        .pixelPanel(opacity: 0.88)
    }

    private func card(_ perk: Perk, size: CGSize) -> some View {
        let isOwned = model.owns(perk), isPacked = model.bag.contains(perk)
        let picture = min(52, size.height - 24)
        return Button {
            shown = perk
            if isOwned { model.toggle(perk) } else { model.click() }
        } label: {
            VStack(spacing: 2) {
                ThingPicture(thing: .perk(perk), size: picture, isOwned: isOwned)
                PixelText(perk.title, scale: 1.5, color: isPacked ? Theme.night : isOwned ? Theme.ink : Theme.muted, shadow: isPacked ? nil : Theme.shadow)
            }
            .frame(width: size.width, height: size.height)
        }
        .buttonStyle(PixelButtonStyle(fill: isPacked ? Theme.gold : Theme.raised))
        .overlay(PixelCorners().stroke((shown == perk ? Theme.cyan : .clear).color, lineWidth: 2))
        .accessibilityLabel("\(perk.title). \(perk.note)\(isOwned ? "" : " Locked.")")
        .accessibilityIdentifier(perk.title)
        .accessibilityAddTraits(isPacked ? .isSelected : [])
    }

    /// What it does, and how to get it.
    private func words(about perk: Perk, width: CGFloat) -> some View {
        let isOwned = model.owns(perk), hasShop = !isOwned && model.store.isEnabled
        return HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                PixelText("\(perk.title): \(perk.note)", scale: 1.5, width: width - (hasShop ? 122 : 0))
                if !isOwned { PixelText(way(to: perk), scale: 1.5, color: Theme.gold, width: width - (hasShop ? 122 : 0)) }
            }
            if hasShop {
                Spacer(minLength: 0)
                MenuButton(title: "All six ▶", centered: true, width: 112, height: 32, scale: 1.5) { model.openShop(.gymBag) }
            }
        }
    }

    private func way(to perk: Perk) -> String {
        let (now, goal) = Unlocks.progress(perk.origin, as: .juno, in: model.profile)
        let task = switch perk.origin {
        case .victories: "Win \(goal) fights."
        case .knockouts: "Knock out \(goal) rivals."
        case .surges: "Use \(goal) surges."
        case .combo: "Land \(goal) hits in one combo."
        case .echoHits: "Land \(goal) hits with your afterblow."
        case .dailyBouts: "Play the Daily Bout on \(goal) days."
        case .always, .wins, .story, .sold: ""
        }
        if case .combo = perk.origin { return "\(task) Your best is \(now)." }
        return "\(task) \(now) so far."
    }

    // MARK: The lunch box

    private func lunch(width: CGFloat, height: CGFloat) -> some View {
        let inner = width - 20
        return VStack(alignment: .leading, spacing: 8) {
            PixelText("Lunch box", scale: 2, color: Theme.gold)
            if model.has(.lunchBox) { menu(width: inner, height: height - 20) } else { offer(width: inner, height: height - 20) }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(width: width, height: height, alignment: .topLeading)
        .pixelPanel(opacity: 0.88)
    }

    private func menu(width: CGFloat, height: CGFloat) -> some View {
        let gap: CGFloat = 5, choice = model.profile.locker.lunch
        let tile = min(48, ((width - gap * 3) / 4).rounded(.down), ((height - 26 - 52 - gap * 2) / 3).rounded(.down))
        return VStack(alignment: .leading, spacing: 8) {
            VStack(spacing: gap) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: gap) {
                        ForEach(0..<4, id: \.self) { column in
                            let kind = PickupKind.allCases[row * 4 + column]
                            Button {
                                model.click(.confirm)
                                model.update { $0.locker.lunch = kind }
                            } label: {
                                ThingPicture(thing: .pickup(kind), size: tile - 6).frame(width: tile, height: tile)
                            }
                            .buttonStyle(PixelButtonStyle(fill: kind == choice ? Theme.gold : Theme.raised))
                            .accessibilityLabel("\(kind.title). \(kind.summary)")
                            .accessibilityIdentifier(kind.title)
                            .accessibilityAddTraits(kind == choice ? .isSelected : [])
                        }
                    }
                }
            }
            PixelText("\(choice.title): \(choice.summary).", scale: 1.5, width: width)
        }
    }

    private func offer(width: CGFloat, height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if height > 170 {
                ThingPicture(thing: .extra(.lunchBox), size: min(84, height - 132)).frame(maxWidth: .infinity)
            }
            PixelText(ProductID.lunchBox.pitch, scale: 1.5, width: width)
            MenuButton(title: "Lunch Box ▶", centered: true, width: width, height: 32, scale: 1.5) { model.openShop(.lunchBox) }
        }
    }
}
