import AfterblowArt
import AfterblowEngine
import SpriteKit
import SwiftUI

/// A stage behind a menu with everything on it moving. It starts as the still picture and
/// comes to life as soon as the stage has been unpacked.
struct LiveBackdrop: View {
    let stage: StageID
    var dim = 0.45

    @EnvironmentObject private var model: AppModel
    @State private var scene: BackdropScene?

    var body: some View {
        ZStack {
            Backdrop(stage: stage, dim: 0)
            if let scene, scene.id == stage, !model.profile.settings.reducedMotion {
                BackdropView(scene: scene)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
            Theme.night.color.opacity(dim).ignoresSafeArea()
        }
        .accessibilityHidden(true)
        .task(id: stage) {
            guard !model.profile.settings.reducedMotion else { return }
            let loaded = await Textures.loadStage(stage)
            if Task.isCancelled { return }
            let made = BackdropScene(loaded, textures: model.textures)
            withAnimation(.easeOut(duration: 0.4)) { scene = made }
        }
    }
}

private struct BackdropView: UIViewRepresentable {
    let scene: BackdropScene

    func makeUIView(context: Context) -> BackdropSKView { BackdropSKView(scene) }
    func updateUIView(_ view: BackdropSKView, context: Context) {}
    static func dismantleUIView(_ view: BackdropSKView, coordinator: ()) { view.presentScene(nil) }
}

private final class BackdropSKView: SKView {
    private let backdrop: BackdropScene

    init(_ scene: BackdropScene) {
        backdrop = scene
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        ignoresSiblingOrder = true
        // Plenty for scenery, and easy on the battery while somebody reads a menu.
        preferredFramesPerSecond = 30
        presentScene(scene)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 1, bounds.height > 1 else { return }
        backdrop.arrange(in: bounds.size, scale: contentScaleFactor)
    }
}

/// The scenery by itself, with a camera that strolls from side to side.
final class BackdropScene: SKScene {
    let id: StageID
    private let scenery: StageNode
    private var start: TimeInterval?

    init(_ stage: Textures.Stage, textures: Textures) {
        id = stage.scene.id
        scenery = StageNode(stage, textures: textures)
        super.init(size: CGSize(width: 852, height: 393))
        scaleMode = .aspectFill
        anchorPoint = .zero
        backgroundColor = scenery.sky
        addChild(scenery)
        scenery.flicker(true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard.") }

    /// The same size and place as the still picture in `Backdrop`.
    func arrange(in view: CGSize, scale: CGFloat) {
        let painted = Pictures.backdropSize
        let k = max(1, (max(view.width / painted.width, view.height / painted.height) * scale).rounded(.up))
        size = CGSize(width: view.width * scale / k, height: view.height * scale / k)
        place(0)
    }

    override func update(_ currentTime: TimeInterval) {
        let start = start ?? currentTime
        self.start = start
        place(currentTime - start)
    }

    private func place(_ seconds: TimeInterval) {
        // From the middle to one side and back over to the other, slowly.
        let hidden: Double = Double(StageArt.width) - Double(size.width)
        let reach = max(0, hidden / (2 * ArtScale.density))
        scenery.arrange(
            camera: min(60, reach) * sin(seconds * 0.12), tick: Int(seconds * 60), cheering: false, width: size.width,
            floor: CGFloat(StageArt.bottomRow - StageArt.floorRow))
    }
}
