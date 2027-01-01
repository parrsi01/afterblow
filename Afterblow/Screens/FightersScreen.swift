import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowStore
import SwiftUI

/// Everyone who fights, who they are, what they can do and what they wear.
struct FightersScreen: View {
    @EnvironmentObject private var model: AppModel
    @State private var selected = FighterID.juno
    /// Colours or an echo somebody is only looking at, because they are not theirs yet.
    @State private var tried: Look?
    /// A move somebody asked to see, and when.
    @State private var shown: (slot: MoveSlot, since: Date)?

    var body: some View {
        GeometryReader { proxy in
            let tile = min(64, max(42, ((proxy.size.height - 92) / 5).rounded(.down)))
            let room = proxy.size.width - 28 - (tile * 4 + 12) - 12 - 20
            ZStack {
                Backdrop(stage: .frost, dim: 0.7)
                VStack(alignment: .leading, spacing: 8) {
                    MenuBar(title: "Fighters", back: { model.go(.title, .back) })
                    HStack(alignment: .top, spacing: 12) {
                        grid(tile: tile)
                        detail(width: room)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
        }
        .onAppear { selected = model.shownFighter }
    }

    private func grid(tile: CGFloat) -> some View {
        VStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { column in
                        cell(FighterID.allCases[row * 4 + column], tile: tile)
                    }
                }
            }
        }
    }

    private func cell(_ id: FighterID, tile: CGFloat) -> some View {
        let locked = !model.availableFighters.contains(id)
        return Button {
            model.click()
            selected = id
            if !locked { model.shownFighter = id }
            tried = nil
            shown = nil
        } label: {
            PortraitFrame(fighter: id, scale: tile / 64, selected: selected == id, locked: locked, colors: model.look(of: id).colors)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(locked ? "Locked fighter" : id.spec.name)
        .accessibilityAddTraits(selected == id ? .isSelected : [])
    }

    @ViewBuilder
    private func detail(width: CGFloat) -> some View {
        if model.availableFighters.contains(selected) {
            ScrollViewReader { scroll in
                ScrollView(.vertical, showsIndicators: false) {
                    profile(width: width) { slot in
                        model.click()
                        shown = (slot, Date())
                        // Up to where the fighter is, in case the list was scrolled down.
                        withAnimation(.easeOut(duration: 0.2)) { scroll.scrollTo("fighter", anchor: .top) }
                    }
                }
            }
        } else {
            VStack(spacing: 10) {
                PixelText("?", scale: 8, color: Theme.muted)
                PixelText("Finish the story to meet them.", scale: 2, color: Theme.muted, width: 260, alignment: .center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .pixelPanel(opacity: 0.85)
        }
    }

    private func profile(width: CGFloat, show: @escaping (MoveSlot) -> Void) -> some View {
        let spec = selected.spec
        return VStack(alignment: .leading, spacing: 7) {
            portrait(width: width, look: tried ?? model.look(of: selected))
                .id("fighter")
            wardrobe(width: width)
            PixelText(spec.bio, scale: 1.5, width: width)
            PixelText("Would change: \(spec.regret)", scale: 1.5, color: Theme.cyan, width: width)
            MoveList(fighter: selected, width: width, show: show)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelPanel(opacity: 0.85)
    }

    // MARK: Wardrobe

    /// What there is to choose from. Things that can only be bought are left out while there
    /// is no shop, unless they are the player's already.
    private var sets: [ColorSet] {
        ColorSet.allCases.filter { $0.origin != .sold || model.store.isEnabled || model.owns($0, for: selected) }
    }

    private var echoes: [EchoStyle] {
        EchoStyle.wearable.filter { $0.origin != .sold || model.store.isEnabled || model.owns($0) }
    }

    private func wardrobe(width: CGFloat) -> some View {
        let worn = model.look(of: selected), shown = tried ?? worn
        let count = CGFloat(max(sets.count, echoes.count)), gap: CGFloat = 4
        // The longer of the two words takes 72 points. Where that leaves too little for a finger, the
        // words go above the swatches.
        let isNarrow = width < 340
        let size = min(36, ((width - (isNarrow ? 0 : 76) - gap * (count - 1)) / count).rounded(.down))
        return VStack(alignment: .leading, spacing: 5) {
            row("Colors", isNarrow: isNarrow) {
                ForEach(sets, id: \.self) { set in
                    let isOwned = model.owns(set, for: selected)
                    swatch(set.title, "colors", isWorn: set == worn.colors, isOwned: isOwned) {
                        if isOwned {
                            model.wear(set, on: [selected])
                            tried = nil
                        } else {
                            tried = Look(colors: set, echo: worn.echo)
                        }
                    } label: {
                        Swatch(fighter: selected, colors: set, size: size, isWorn: set == worn.colors,
                               isShown: tried != nil && set == shown.colors && set != worn.colors, isOwned: isOwned)
                    }
                }
            }
            row("Afterblow", isNarrow: isNarrow) {
                ForEach(echoes, id: \.self) { style in
                    let isOwned = model.owns(style)
                    swatch(style.title, "afterblow", isWorn: style == worn.echo, isOwned: isOwned) {
                        if isOwned {
                            model.wear(style)
                            tried = nil
                        } else {
                            tried = Look(colors: worn.colors, echo: style)
                        }
                    } label: {
                        Swatch(fighter: selected, echo: style, size: size, isWorn: style == worn.echo,
                               isShown: tried != nil && style == shown.echo && style != worn.echo, isOwned: isOwned)
                    }
                }
            }
            note(worn: worn, width: width)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func row<Swatches: View>(_ title: String, isNarrow: Bool, @ViewBuilder swatches: () -> Swatches) -> some View {
        if isNarrow {
            VStack(alignment: .leading, spacing: 2) {
                PixelText(title, scale: 1.5, color: Theme.muted)
                HStack(spacing: 4) { swatches() }
            }
        } else {
            HStack(spacing: 4) {
                PixelText(title, scale: 1.5, color: Theme.muted).frame(width: 72, alignment: .leading)
                swatches()
            }
        }
    }

    private func swatch<Label: View>(
        _ title: String, _ kind: String, isWorn: Bool, isOwned: Bool, action: @escaping () -> Void, @ViewBuilder label: () -> Label
    ) -> some View {
        Button {
            model.click(isOwned ? .confirm : .select)
            action()
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) \(kind)\(isOwned ? "" : ", locked")")
        .accessibilityIdentifier("\(title) \(kind)")
        .accessibilityAddTraits(isWorn ? .isSelected : [])
    }

    /// What is worn, or how to get what is only being looked at.
    @ViewBuilder
    private func note(worn: Look, width: CGFloat) -> some View {
        if let tried {
            let isColors = tried.colors != worn.colors
            let title = isColors ? tried.colors.title + " colors" : tried.echo.title + " afterblow"
            let origin = isColors ? tried.colors.origin : tried.echo.origin
            HStack(spacing: 8) {
                PixelText("\(title): \(way(to: origin))", scale: 1.5, color: Theme.gold, width: width - (origin == .sold ? 96 : 0))
                if origin == .sold, let product = isColors ? ProductID(selling: tried.colors) : ProductID(selling: tried.echo) {
                    Spacer(minLength: 0)
                    MenuButton(title: "Shop ▶", primary: true, centered: true, width: 84, height: 28) { model.openShop(product) }
                }
            }
        } else {
            PixelText("\(selected.spec.short): \(worn.colors.title) colors, \(worn.echo.title) afterblow.", scale: 1.5, color: Theme.muted, width: width)
        }
    }

    private func way(to origin: Origin) -> String {
        let (now, goal) = Unlocks.progress(origin, as: selected, in: model.profile)
        return switch origin {
        case .always: "yours."
        case .wins: "win \(goal) fights as \(selected.spec.short). \(now) so far."
        case .story: "finish the story. \(now) of \(goal) chapters so far."
        case .echoHits: "land \(goal) hits with your afterblow. \(now) so far."
        case .dailyBouts: "play the Daily Bout on \(goal) days. \(now) so far."
        case .sold: "in the shop, for everybody at once."
        // Those are for perks.
        case .victories, .knockouts, .surges, .combo: "\(now) of \(goal) so far."
        }
    }

    // MARK: On stage

    /// At home, going through every move or the one that was asked for, with an echo behind.
    private func portrait(width: CGFloat, look: Look) -> some View {
        let spec = selected.spec
        let record = model.profile.record(of: selected)
        let words: CGFloat = 158
        let routine = shown.map { Routine(selected, [.stand(6), .move($0.slot), .stand(50)]) } ?? .everything(selected)
        let start = shown?.since ?? Date(timeIntervalSinceReferenceDate: 0)
        return StageWindow(stage: Story.home(of: selected), size: CGSize(width: width, height: 196), scale: 1.5) {
            ZStack(alignment: .bottom) {
                // Only while somebody is choosing one: it would be in the way of the moves.
                if let tried, tried.colors == model.look(of: selected).colors {
                    FighterSpriteView(routine: routine, colors: look.colors, echo: look.echo, scale: 1.5, start: start.addingTimeInterval(0.5))
                        .opacity(0.9)
                        .offset(x: -44)
                }
                StandingFighter(routine: routine, colors: look.colors, scale: 1.5, start: start)
            }
            .offset(x: -(words + 6) / 2)
        }
        .overlay(alignment: .trailing) {
            VStack(alignment: .leading, spacing: 5) {
                PixelText(spec.name, scale: 2, width: words - 16)
                PixelText(spec.title, scale: 1.5, color: Tint(FighterArt.accent(selected, colors: look.colors)), width: words - 16)
                Spacer(minLength: 0)
                StatBar(label: "Health", value: spec.health, low: 910, high: 1180)
                StatBar(label: "Speed", value: spec.walk, low: 1.4, high: 2.5)
                StatBar(label: "Jump", value: spec.jump, low: 6.4, high: 8.0)
                PixelText("\(record.wins) won of \(record.matches)", scale: 1.5, color: Theme.muted)
            }
            .padding(8)
            .frame(width: words, height: 184, alignment: .topLeading)
            .pixelPanel(Theme.night, opacity: 0.72)
            .padding(.trailing, 6)
        }
    }
}
