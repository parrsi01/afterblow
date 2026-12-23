import AfterblowArt
import AfterblowData
import AfterblowEngine
import AfterblowStore
import SwiftUI

/// Things to wear, tried on by whoever the player likes before anything is paid.
struct ShopScreen: View {
    let back: Screen
    @EnvironmentObject private var model: AppModel
    @State private var product: ProductID
    @State private var fighter = FighterID.juno
    @State private var echo = EchoStyle.ember

    /// `product` is on show when the shop opens.
    init(product: ProductID?, back: Screen) {
        self.back = back
        _product = State(initialValue: product ?? .premium)
        if let first = product?.contents.echoes.sorted(by: { $0.rawValue < $1.rawValue }).first {
            _echo = State(initialValue: first)
        }
    }

    private var store: StoreModel { model.store }

    var body: some View {
        GeometryReader { proxy in
            let shelf = min(264, max(204, (proxy.size.width - 28) * 0.34)).rounded()
            let room = proxy.size.width - 28 - shelf - 12
            ZStack {
                Backdrop(stage: .fair, dim: 0.72)
                VStack(alignment: .leading, spacing: 7) {
                    MenuBar(title: "Shop", back: leave) { extras }
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 7) {
                            // What the bar, the offer and the last line leave.
                            fittingRoom(CGSize(width: room, height: max(96, proxy.size.height - 184)))
                            offer(width: room)
                        }
                        shelves(width: shelf, height: proxy.size.height - 72)
                    }
                    PixelText("Paid once, yours for good. Only looks: nothing here makes a fighter stronger.", scale: 1.5,
                              color: Theme.muted, width: proxy.size.width - 28)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
            }
        }
        .onAppear { fighter = model.shownFighter }
        .onDisappear { store.notice = nil }
        .onChange(of: store.notice) { notice in celebrate(notice) }
    }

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
        let all = ProductID.allCases
        let gap: CGFloat = 5
        let row = max(40, ((height - gap * CGFloat(all.count - 1)) / CGFloat(all.count)).rounded(.down))
        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: gap) {
                ForEach(all, id: \.self) { id in card(id, width: width, height: row) }
            }
        }
        .frame(width: width, height: height)
    }

    private func card(_ id: ProductID, width: CGFloat, height: CGFloat) -> some View {
        let isOn = id == product
        let colors = isOn ? Theme.night : Theme.ink
        return Button {
            model.click()
            product = id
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
        case .premium:
            PixelText("★", scale: 3, color: Theme.gold, outline: Theme.night)
                .frame(width: size, height: size)
                .background(Theme.night.color)
                .overlay(PixelCorners(step: 2).stroke(Theme.edge.color, lineWidth: 1.5))
        case .echoes:
            Swatch(fighter: fighter, echo: .prism, size: size)
        default:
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
    private var echoes: [EchoStyle] { EchoStyle.allCases.filter(product.contents.echoes.contains) }

    /// Which of several things is on show. Premium goes through all it has.
    private func shown(at date: Date) -> Look {
        let turn = model.profile.settings.reducedMotion ? 0 : Int(date.timeIntervalSinceReferenceDate / Self.turn)
        let own = model.look(of: fighter)
        return Look(
            colors: sets.isEmpty ? own.colors : sets[turn % sets.count],
            echo: product == .echoes ? echo : echoes.isEmpty ? own.echo : echoes[turn % echoes.count])
    }

    private static let turn = 2.6

    private func fittingRoom(_ size: CGSize) -> some View {
        // The faces take the right side, five in a row.
        let gap: CGFloat = 3
        let tile = min(((size.height - 14 - gap * 3) / 4).rounded(.down), ((size.width * 0.52 - gap * 4) / 5).rounded(.down), 40)
        let faces = tile * 5 + gap * 4
        let scale: CGFloat = size.height > 170 ? 1.75 : size.height > 130 ? 1.5 : 1
        return StageWindow(stage: .clock, size: size, scale: scale) {
            TimelineView(.periodic(from: Date(timeIntervalSinceReferenceDate: 0), by: Self.turn)) { timeline in
                let look = shown(at: timeline.date)
                let routine = Routine(fighter, [
                    .stand(56), .move(.light1), .move(.light2), .move(.light3), .stand(40), .move(.heavy), .stand(40), .move(.special), .stand(56),
                ])
                ZStack(alignment: .bottom) {
                    FighterSpriteView(
                        routine: routine, colors: look.colors, echo: look.echo, scale: scale, start: Date(timeIntervalSinceReferenceDate: 0.55)
                    )
                    .opacity(0.9)
                    .offset(x: -34 * scale)
                    StandingFighter(routine: routine, colors: look.colors, scale: scale)
                }
            }
            .offset(x: -(faces + 8) / 2 + 12 * scale)
        }
        .overlay(alignment: .trailing) { everybody(tile: tile, gap: gap).padding(.trailing, 8) }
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
                                    fighter: id, colors: sets.isEmpty ? model.look(of: id).colors : sets[column % sets.count],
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
        if product == .echoes {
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

    private func offer(width: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                PixelText(product.name, scale: 2, color: Theme.gold)
                if let notice = store.notice {
                    PixelText(words(for: notice), scale: 1.5, color: tone(of: notice), width: width - 206)
                } else {
                    PixelText(product.pitch, scale: 1.5, width: width - 206)
                }
            }
            Spacer(minLength: 0)
            actions.frame(width: 172)
        }
        .padding(.horizontal, 10)
        .frame(width: width, height: 82)
        .pixelPanel(opacity: 0.9)
    }

    @ViewBuilder
    private var actions: some View {
        if store.entitlements.has(product) {
            wearing
        } else if store.waiting.contains(product) {
            PixelText("Waiting for approval", scale: 1.5, color: Theme.muted, width: 160, alignment: .center)
        } else if !store.entitlements.canBuy(product) {
            PixelText("You have everything in it.", scale: 1.5, color: Theme.leaf, width: 160, alignment: .center)
        } else if let price = store.price(of: product) {
            VStack(spacing: 4) {
                buy(price)
                if model.hasBorrowed(product) {
                    borrowed
                } else if model.canBorrow(product) {
                    borrow
                }
            }
        } else if store.availability == .loading {
            PixelText("Asking the App Store…", scale: 1.5, color: Theme.muted, width: 160, alignment: .center)
        } else {
            VStack(spacing: 5) {
                PixelText("No answer from the App Store", scale: 1, color: Theme.muted)
                MenuButton(title: "Try again", centered: true, width: 160, height: 32) {
                    model.click()
                    Task { await store.loadProducts() }
                }
            }
        }
    }

    private func buy(_ price: String) -> some View {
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
            .frame(width: 168, height: 42)
        }
        .buttonStyle(PixelButtonStyle(fill: Theme.gold))
        .disabled(store.activity != nil)
        .accessibilityLabel(isBuying ? "Buying" : "Buy \(product.name) for \(price)")
        .accessibilityIdentifier("Buy")
    }

    // MARK: For a day

    private var borrow: some View {
        Button {
            Task { await model.borrow(product) }
        } label: {
            VStack(spacing: 2) {
                PixelText("Wear it today", scale: 1.5)
                PixelText("Watch an ad", scale: 1, color: Theme.gold)
            }
            .frame(width: 168, height: 32)
        }
        .buttonStyle(PixelButtonStyle())
        .accessibilityLabel("Watch an ad to wear \(product.name) today")
        .accessibilityIdentifier("Borrow")
    }

    /// Theirs until midnight, and put on like anything else.
    private var borrowed: some View {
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
            .frame(width: 168, height: 32)
        }
        .buttonStyle(PixelButtonStyle())
        .disabled(isOn)
        .accessibilityLabel(isOn ? "Yours until midnight" : set == nil ? "Use \(echo.title)" : "Wear on \(fighter.spec.short)")
        .accessibilityIdentifier("Wear for today")
    }

    /// What is theirs can be put on right here.
    @ViewBuilder
    private var wearing: some View {
        if product == .echoes {
            let isOn = model.profile.wardrobe.echoStyle == echo
            MenuButton(title: isOn ? "In use" : "Use \(echo.title)", primary: !isOn, centered: true, width: 168, height: 38) {
                model.click(.confirm)
                model.wear(echo)
            }
            .disabled(isOn)
        } else if product == .premium {
            MenuButton(title: "Pick and wear", primary: true, centered: true, width: 168, height: 38) {
                model.shownFighter = fighter
                model.go(.fighters, .confirm)
            }
        } else if let set = sets.first {
            let everybody = FighterID.allCases
            let mine = model.look(of: fighter).colors == set, all = everybody.allSatisfy { model.look(of: $0).colors == set }
            VStack(spacing: 5) {
                MenuButton(title: mine ? "\(fighter.spec.short) wears it" : "Wear on \(fighter.spec.short)", primary: !mine, centered: true,
                           width: 168, height: 32) {
                    model.click(.confirm)
                    model.wear(set, on: [fighter])
                }
                .disabled(mine)
                .accessibilityIdentifier("Wear")
                MenuButton(title: all ? "All wear it" : "On everybody", centered: true, width: 168, height: 32) {
                    model.click(.confirm)
                    model.wear(set, on: everybody)
                }
                .disabled(all)
                .accessibilityIdentifier("Wear everywhere")
            }
        }
    }

    // MARK: News

    private func words(for notice: StoreModel.Notice) -> String {
        switch notice {
        case .purchased(let id): "Thank you! \(id.name) \(id == .premium ? "is" : "are") yours."
        case .pending: "Somebody has to approve this first. It appears here as soon as they do."
        case .arrived(let products):
            "Just arrived: " + ProductID.allCases.filter(products.contains).map(\.name).joined(separator: ", ") + "."
        case .restored: "Everything you bought is back."
        case .nothingToRestore: "This Apple Account has not bought anything here yet."
        case .failed(.offline): "The App Store does not answer. Check the connection and try again."
        case .failed(.notAllowed): "Purchases are switched off on this device."
        case .failed(.productMissing): "This is not on sale right now."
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
