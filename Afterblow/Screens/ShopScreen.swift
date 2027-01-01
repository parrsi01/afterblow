import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowStore
import SwiftUI

/// What helps against the computer, and things to wear, tried on by whoever the player likes before
/// anything is paid.
struct ShopScreen: View {
    let back: Screen
    @EnvironmentObject private var model: AppModel
    @State private var product: ProductID
    @State private var fighter = FighterID.juno
    @State private var echo = EchoStyle.ember

    /// `product` is on show when the shop opens.
    init(product: ProductID?, back: Screen) {
        self.back = back
        _product = State(initialValue: product ?? .gymBag)
        if let first = product.map(Self.styles(of:))?.first { _echo = State(initialValue: first) }
    }

    private var store: StoreModel { model.store }

    /// How the screen is shared out. On the narrowest phones the words get the whole width of
    /// the offer, with the buttons below instead of beside them.
    private struct Plan {
        let isNarrow: Bool
        let shelf: CGFloat, room: CGFloat
        /// The offer: its height, how wide its words can be, and its buttons.
        let offer: CGFloat, words: CGFloat, button: CGFloat
        /// What the bar, the offer and the last line leave for the fitting room.
        let window: CGFloat

        init(_ size: CGSize) {
            isNarrow = size.width < 640
            shelf = isNarrow ? 200 : min(264, max(204, (size.width - 28) * 0.34)).rounded()
            room = size.width - 40 - shelf
            button = 152
            words = isNarrow ? room - 20 : room - 30 - button
            offer = isNarrow ? 118 : 86
            window = max(84, size.height - 102 - offer)
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let plan = Plan(proxy.size)
            ZStack {
                Backdrop(stage: .fair, dim: 0.72)
                VStack(alignment: .leading, spacing: 7) {
                    MenuBar(title: "Shop", back: leave) { extras }
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 7) {
                            fittingRoom(CGSize(width: plan.room, height: plan.window))
                            offer(plan)
                        }
                        shelves(width: plan.shelf, height: plan.window + plan.offer + 7)
                    }
                    PixelText(footnote(isShort: plan.isNarrow), scale: 1.5, outline: Theme.night)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
            }
        }
        .onAppear {
            fighter = model.shownFighter
            choose()
        }
        .onDisappear { store.notice = nil }
        .onChange(of: store.notice) { notice in celebrate(notice) }
        .onChange(of: store.availability) { _ in choose() }
    }

    /// Says no more than what is true of what is on show.
    private func footnote(isShort: Bool) -> String {
        if product.isUpgrade {
            return isShort ? "You pay once. Upgrades stay out of the Daily Bout."
                : "You pay once and keep it. The Daily Bout and two players are the same for everybody."
        }
        return isShort ? "You pay once. It only changes looks." : "You pay once and keep it. This one only changes looks."
    }

    private var onShelf: [ProductID] { ProductID.allCases.filter(store.isOnShelf) }

    /// Something that is not on sale cannot be what is on show.
    private func choose() {
        if !store.isOnShelf(product), let first = onShelf.first { show(first) }
    }

    private func show(_ next: ProductID) {
        product = next
        if let first = Self.styles(of: next).first { echo = first }
    }

    private static func styles(of product: ProductID) -> [EchoStyle] { EchoStyle.allCases.filter(product.contents.echoes.contains) }

    private func leave() { model.go(back, .back) }

    /// A purchase should feel like one.
    private func celebrate(_ notice: StoreModel.Notice?) {
        switch notice {
        case .purchased, .arrived, .restored:
            model.sound.play(.victory, volume: 0.8)
            model.haptics.play(.success)
        case .failed:
            model.sound.play(.denied)
        default:
            break
        }
    }

    // MARK: What is in the bar

    private var extras: some View {
        HStack(spacing: 6) {
            if store.takesCodes {
                small("Redeem a code") { Task { await store.redeemCode() } }
            }
            small(store.activity == .restoring ? "Restoring…" : "Restore purchases") { Task { await store.restore() } }
        }
        .disabled(store.activity != nil)
    }

    private func small(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            model.click()
            action()
        } label: {
            PixelText(title, scale: 1.5).padding(.horizontal, 8).padding(.vertical, 6)
        }
        .buttonStyle(PixelButtonStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier(title)
    }

    // MARK: The shelves

    private func shelves(width: CGFloat, height: CGFloat) -> some View {
        let all = onShelf
        let gap: CGFloat = 5
        let row = min(56, max(38, ((height - gap * CGFloat(all.count - 1)) / CGFloat(max(1, all.count))).rounded(.down)))
        let upgrades = all.filter(\.isUpgrade), looks = all.filter { !$0.isUpgrade }
        return ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: gap) {
                if !upgrades.isEmpty { PixelText("Upgrades", scale: 1.5, color: Theme.cyan, outline: Theme.night) }
                ForEach(upgrades, id: \.self) { id in card(id, width: width, height: row) }
                if !looks.isEmpty { PixelText("Looks", scale: 1.5, color: Theme.cyan, outline: Theme.night).padding(.top, 3) }
                ForEach(looks, id: \.self) { id in card(id, width: width, height: row) }
            }
        }
        .frame(width: width, height: height)
    }

    private func card(_ id: ProductID, width: CGFloat, height: CGFloat) -> some View {
        let isOn = id == product
        let colors = isOn ? Theme.night : Theme.ink
        return Button {
            model.click()
            show(id)
            store.notice = nil
        } label: {
            HStack(spacing: 8) {
                icon(id, size: min(34, height - 8))
                VStack(alignment: .leading, spacing: 2) {
                    PixelText(id.name, scale: 1.5, color: colors, shadow: isOn ? nil : Theme.shadow)
                    state(of: id, isOn: isOn)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .frame(width: width, height: height)
        }
        .buttonStyle(PixelButtonStyle(fill: isOn ? Theme.gold : Theme.raised))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(id.name), \(spoken(id))")
        .accessibilityIdentifier(id.name)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private func icon(_ id: ProductID, size: CGFloat) -> some View {
        switch id {
        case .gymBag, .lunchBox, .nightKit, .supporter:
            if let extra = id.contents.extras.first { ThingPicture(thing: .extra(extra), size: size) }
        case .emberPrism, .staticVoid:
            Swatch(fighter: fighter, echo: Self.styles(of: id).first, size: size)
        case .midnight, .ink, .candy, .phosphor:
            Swatch(fighter: fighter, colors: id.contents.colors.first ?? .first, size: size)
        }
    }

    @ViewBuilder
    private func state(of id: ProductID, isOn: Bool) -> some View {
        let ink = isOn ? Theme.night : Theme.gold, quiet = isOn ? Theme.night : Theme.muted
        if store.entitlements.has(id) {
            PixelText("Yours", scale: 1.5, color: isOn ? Theme.night : Theme.leaf, shadow: nil)
        } else if store.waiting.contains(id) {
            PixelText("Waiting for approval", scale: 1.5, color: quiet, shadow: nil)
        } else if let price = store.price(of: id) {
            PriceText(price: price, scale: 1.5, color: ink, shadow: nil)
        } else {
            PixelText(store.availability == .loading ? "…" : "—", scale: 1.5, color: quiet, shadow: nil)
        }
    }

    private func spoken(_ id: ProductID) -> String {
        if store.entitlements.has(id) { return "yours" }
        if store.waiting.contains(id) { return "waiting for approval" }
        return store.price(of: id) ?? "no price"
    }

    // MARK: Trying things on

    private var sets: [ColorSet] { ColorSet.allCases.filter(product.contents.colors.contains) }
    private var echoes: [EchoStyle] { Self.styles(of: product) }

    /// The fighter in what is on show, and in their own things otherwise.
    private var look: Look {
        let own = model.look(of: fighter)
        return Look(colors: sets.first ?? own.colors, echo: echoes.isEmpty ? own.echo : echo)
    }

    @ViewBuilder
    private func fittingRoom(_ size: CGSize) -> some View {
        if product.isUpgrade { counter(size) } else { mirror(size) }
    }

    /// What is in an upgrade, laid out on the counter.
    private func counter(_ size: CGSize) -> some View {
        let isWordy = size.width >= 430 && size.height >= 150
        return ZStack {
            StageWindow(stage: product == .nightKit ? .clock : .mill, size: size) { EmptyView() }
            Theme.night.color.opacity(0.74)
            switch product {
            case .gymBag:
                tiles(Perk.allCases.map { Tile(thing: .perk($0), title: $0.title, note: $0.note) }, across: isWordy ? 3 : 6, isWordy: isWordy, in: size)
            case .lunchBox:
                tiles(PickupKind.allCases.map { Tile(thing: .pickup($0), title: $0.title) }, across: 6, isWordy: isWordy, in: size)
            default:
                HStack(spacing: 14) {
                    ThingPicture(thing: .extra(.nightKit), size: min(120, size.height - 20))
                    VStack(alignment: .leading, spacing: isWordy ? 12 : 5) {
                        ForEach(["A gift before the first bout", "Four gifts to pick from, not three", "One more try every night"], id: \.self) { line in
                            PixelText("★ \(line)", scale: 1.5, width: size.width - min(120, size.height - 20) - 44)
                        }
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(PixelCorners())
        .overlay(PixelCorners().stroke(Theme.edge.color, lineWidth: 2))
    }

    private struct Tile: Hashable {
        let thing: Pictures.Thing
        let title: String
        var note: String?
    }

    /// Pictures in rows. Where there is room they say what they are.
    private func tiles(_ all: [Tile], across: Int, isWordy: Bool, in size: CGSize) -> some View {
        let rows = (all.count + across - 1) / across, gap: CGFloat = 6
        let cell = CGSize(width: ((size.width - 16 - gap * CGFloat(across - 1)) / CGFloat(across)).rounded(.down),
                          height: ((size.height - 14 - gap * CGFloat(rows - 1)) / CGFloat(rows)).rounded(.down))
        return VStack(spacing: gap) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(all[(row * across)..<min(all.count, (row + 1) * across)], id: \.self) { tile in
                        Group {
                            if !isWordy {
                                ThingPicture(thing: tile.thing, size: min(48, cell.width, cell.height))
                            } else if let note = tile.note {
                                HStack(spacing: 6) {
                                    ThingPicture(thing: tile.thing, size: min(52, cell.height - 8))
                                    VStack(alignment: .leading, spacing: 3) {
                                        PixelText(tile.title, scale: 1.5, color: Theme.gold)
                                        PixelText(note, scale: 1.5, width: cell.width - min(52, cell.height - 8) - 10)
                                    }
                                }
                                .frame(width: cell.width, alignment: .leading)
                            } else {
                                VStack(spacing: 2) {
                                    ThingPicture(thing: tile.thing, size: min(48, cell.height - 34))
                                    PixelText(tile.title, scale: 1.5, width: cell.width, alignment: .center)
                                }
                            }
                        }
                        .frame(width: cell.width, height: cell.height)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(tile.note.map { "\(tile.title). \($0)" } ?? tile.title)
                    }
                }
            }
        }
    }

    private func mirror(_ size: CGSize) -> some View {
        // The faces take the right side, five in a row. Too small to tap, they are left out.
        let gap: CGFloat = 3
        let tile = min(((size.height - 14 - gap * 3) / 4).rounded(.down), ((size.width * 0.52 - gap * 4) / 5).rounded(.down), 40)
        let hasFaces = tile >= 20
        let faces = hasFaces ? tile * 5 + gap * 4 : 0
        let scale: CGFloat = size.height > 170 ? 1.75 : size.height > 130 ? 1.5 : 1
        return StageWindow(stage: .clock, size: size, scale: scale) {
            let routine = Routine(fighter, [
                .stand(56), .move(.light1), .move(.light2), .move(.light3), .stand(40), .move(.signature), .stand(40), .move(.special), .stand(56),
            ])
            ZStack(alignment: .bottom) {
                FighterSpriteView(
                    routine: routine, colors: look.colors, echo: look.echo, scale: scale, start: Date(timeIntervalSinceReferenceDate: 0.55)
                )
                .opacity(0.9)
                .offset(x: -34 * scale)
                StandingFighter(routine: routine, colors: look.colors, scale: scale)
            }
            .offset(x: -(faces + 8) / 2 + 12 * scale)
        }
        .overlay(alignment: .trailing) {
            if hasFaces { everybody(tile: tile, gap: gap).padding(.trailing, 8) }
        }
        .overlay(alignment: .topLeading) { styles.padding(7) }
    }

    /// All twenty in it. A tap calls one of them into the light.
    private func everybody(tile: CGFloat, gap: CGFloat) -> some View {
        VStack(spacing: gap) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(0..<5, id: \.self) { column in
                        let id = FighterID.allCases[row * 5 + column]
                        let isHidden = !model.availableFighters.contains(id)
                        Button {
                            guard !isHidden else { return model.click(.denied) }
                            model.click()
                            fighter = id
                            model.shownFighter = id
                        } label: {
                            if isHidden {
                                PixelText("?", scale: 2, color: Theme.muted)
                                    .frame(width: tile, height: tile)
                                    .background(Theme.night.color)
                                    .overlay(PixelCorners(step: 2).stroke(Theme.edge.color, lineWidth: 1.5))
                            } else {
                                Swatch(
                                    fighter: id, colors: sets.first ?? model.look(of: id).colors,
                                    size: tile, isShown: id == fighter)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isHidden ? "Locked fighter" : "Try it on \(id.spec.name)")
                        .accessibilityAddTraits(id == fighter ? .isSelected : [])
                    }
                }
            }
        }
        .padding(5)
        .pixelPanel(Theme.night, opacity: 0.62)
    }

    /// The echoes to choose from, where that is what is sold.
    @ViewBuilder
    private var styles: some View {
        if echoes.count > 1 {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(echoes, id: \.self) { style in
                    Button {
                        model.click()
                        echo = style
                    } label: {
                        PixelText(style.title, scale: 1.5, color: style == echo ? Theme.night : Theme.ink, shadow: style == echo ? nil : Theme.shadow)
                            .frame(width: 58)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(PixelButtonStyle(fill: style == echo ? style.tint : Theme.raised))
                    .accessibilityLabel(style.title)
                    .accessibilityAddTraits(style == echo ? .isSelected : [])
                }
            }
        }
    }

    // MARK: The offer

    private func offer(_ plan: Plan) -> some View {
        Group {
            if plan.isNarrow {
                VStack(alignment: .leading, spacing: 4) {
                    pitch(width: plan.words)
                    Spacer(minLength: 0)
                    HStack(spacing: 6) { actions(plan.button) }
                }
                .padding(.vertical, 8)
            } else {
                HStack(alignment: .center, spacing: 10) {
                    pitch(width: plan.words)
                    Spacer(minLength: 0)
                    VStack(spacing: 5) { actions(plan.button) }
                }
            }
        }
        .padding(.horizontal, 10)
        .frame(width: plan.room, height: plan.offer, alignment: .leading)
        .pixelPanel(opacity: 0.9)
    }

    private func pitch(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let notice = store.notice {
                PixelText(words(for: notice), scale: 1.5, color: tone(of: notice), width: width)
            } else {
                PixelText(product.name, scale: 2, color: Theme.gold)
                PixelText(product.pitch, scale: 1.5, width: width)
            }
        }
    }

    /// One or two buttons, or a word about why there is none.
    @ViewBuilder
    private func actions(_ width: CGFloat) -> some View {
        if store.entitlements.has(product) {
            wearing(width)
        } else if store.waiting.contains(product) {
            PixelText("Waiting for approval", scale: 1.5, color: Theme.muted, width: width, alignment: .center)
        } else if !store.entitlements.canBuy(product) {
            PixelText("You have everything in it.", scale: 1.5, color: Theme.leaf, width: width, alignment: .center)
        } else if let price = store.price(of: product) {
            buy(price, width: width)
            if model.hasBorrowed(product) {
                borrowed(width)
            } else if model.canBorrow(product) {
                borrow(width)
            }
        } else if store.availability == .loading {
            PixelText("Asking the App Store…", scale: 1.5, color: Theme.muted, width: width, alignment: .center)
        } else {
            PixelText("No answer from the App Store", scale: 1.5, color: Theme.muted, width: width, alignment: .center)
            MenuButton(title: "Try again", centered: true, width: width, height: 30, scale: 1.5) {
                model.click()
                Task { await store.loadProducts() }
            }
        }
    }

    private func buy(_ price: String, width: CGFloat) -> some View {
        let isBuying = store.activity == .purchasing(product)
        return Button {
            model.click(.confirm)
            Task { await store.purchase(product) }
        } label: {
            HStack(spacing: 8) {
                if isBuying {
                    PixelText("One moment…", scale: 2, color: Theme.night, shadow: nil)
                } else {
                    PixelText("Buy", scale: 2, color: Theme.night, shadow: nil)
                    PriceText(price: price, scale: 2, color: Theme.night, shadow: nil)
                }
            }
            .frame(width: width, height: 36)
        }
        .buttonStyle(PixelButtonStyle(fill: Theme.gold))
        .disabled(store.activity != nil)
        .accessibilityLabel(isBuying ? "Buying" : "Buy \(product.name) for \(price)")
        .accessibilityIdentifier("Buy")
    }

    // MARK: For a day

    private func borrow(_ width: CGFloat) -> some View {
        Button {
            Task { await model.borrow(product) }
        } label: {
            VStack(spacing: 2) {
                PixelText(product.isUpgrade ? "Try it today" : "Wear it today", scale: 1.5)
                PixelText("Watch an ad", scale: 1, color: Theme.gold)
            }
            .frame(width: width, height: 34)
        }
        .buttonStyle(PixelButtonStyle())
        .accessibilityLabel("Watch an ad to \(product.isUpgrade ? "try" : "wear") \(product.name) today")
        .accessibilityIdentifier("Borrow")
    }

    /// Theirs until midnight, and used like anything else.
    @ViewBuilder
    private func borrowed(_ width: CGFloat) -> some View {
        if product.isUpgrade { unpack(width, detail: "Yours until midnight") } else { worn(width) }
    }

    /// Off to where an upgrade is of use.
    private func unpack(_ width: CGFloat, detail: String? = nil) -> some View {
        Button {
            model.go(product == .nightKit ? .night : .locker, .confirm)
        } label: {
            VStack(spacing: 2) {
                PixelText(product == .nightKit ? "Long Night ▶" : "Locker ▶", scale: detail == nil ? 2 : 1.5, color: detail == nil ? Theme.night : Theme.ink,
                          shadow: detail == nil ? nil : Theme.shadow)
                if let detail { PixelText(detail, scale: 1, color: Theme.leaf) }
            }
            .frame(width: width, height: 34)
        }
        .buttonStyle(PixelButtonStyle(fill: detail == nil ? Theme.gold : Theme.raised))
        .accessibilityLabel(product == .nightKit ? "To the Long Night" : "Open the locker")
        .accessibilityIdentifier("Unpack")
    }

    private func worn(_ width: CGFloat) -> some View {
        let set = sets.first
        let isOn = set.map { model.look(of: fighter).colors == $0 } ?? (model.profile.wardrobe.echoStyle == echo)
        return Button {
            model.click(.confirm)
            if let set { model.wear(set, on: [fighter]) } else { model.wear(echo) }
        } label: {
            VStack(spacing: 2) {
                PixelText(isOn ? "Yours until midnight" : set == nil ? "Use \(echo.title)" : "Wear on \(fighter.spec.short)", scale: 1.5)
                if !isOn { PixelText("Yours until midnight", scale: 1, color: Theme.leaf) }
            }
            .frame(width: width, height: 34)
        }
        .buttonStyle(PixelButtonStyle())
        .disabled(isOn)
        .accessibilityLabel(isOn ? "Yours until midnight" : set == nil ? "Use \(echo.title)" : "Wear on \(fighter.spec.short)")
        .accessibilityIdentifier("Wear for today")
    }

    /// What is theirs can be put on right here.
    @ViewBuilder
    private func wearing(_ width: CGFloat) -> some View {
        if product.isUpgrade {
            unpack(width)
        } else if !echoes.isEmpty {
            let isOn = model.profile.wardrobe.echoStyle == echo
            MenuButton(title: isOn ? "In use" : "Use \(echo.title)", primary: !isOn, centered: true, width: width, height: 34, scale: 1.5) {
                model.click(.confirm)
                model.wear(echo)
            }
            .disabled(isOn)
            if product == .supporter {
                MenuButton(title: "Second colors ▶", centered: true, width: width, height: 32, scale: 1.5) {
                    model.shownFighter = fighter
                    model.go(.fighters, .confirm)
                }
            }
        } else if let set = sets.first {
            let everybody = FighterID.allCases
            let mine = model.look(of: fighter).colors == set, all = everybody.allSatisfy { model.look(of: $0).colors == set }
            MenuButton(title: mine ? "\(fighter.spec.short) wears it" : "Wear on \(fighter.spec.short)", primary: !mine, centered: true,
                       width: width, height: 32, scale: 1.5) {
                model.click(.confirm)
                model.wear(set, on: [fighter])
            }
            .disabled(mine)
            .accessibilityIdentifier("Wear")
            MenuButton(title: all ? "All wear it" : "On everybody", centered: true, width: width, height: 32, scale: 1.5) {
                model.click(.confirm)
                model.wear(set, on: everybody)
            }
            .disabled(all)
            .accessibilityIdentifier("Wear everywhere")
        }
    }

    // MARK: News

    private func words(for notice: StoreModel.Notice) -> String {
        switch notice {
        case .purchased(let id): "Thank you! \(id.name) \(id.isUpgrade || id == .supporter ? "is" : "are") yours."
        case .pending: "Somebody has to approve this first. It appears here as soon as they do."
        case .arrived(let products):
            "Just arrived: " + ProductID.allCases.filter(products.contains).map(\.name).joined(separator: ", ") + "."
        case .restored: "Everything you bought is back."
        case .nothingToRestore: "This Apple Account has not bought anything here yet."
        case .failed(.offline): "The App Store does not answer. Check the connection and try again."
        case .failed(.notAllowed): "Purchases are switched off on this device."
        case .failed(.productMissing): "This is not on sale right now."
        // Nothing went wrong, so the store does not even report it.
        case .failed(.cancelled): ""
        case .failed(.unverified): "Apple could not confirm this purchase. Restore purchases may help."
        case .failed(.unknown): "That did not work. If you were charged, use Restore purchases."
        }
    }

    private func tone(of notice: StoreModel.Notice) -> Tint {
        switch notice {
        case .purchased, .arrived, .restored: Theme.leaf
        case .pending, .nothingToRestore: Theme.cyan
        case .failed: Theme.rose
        }
    }
}
