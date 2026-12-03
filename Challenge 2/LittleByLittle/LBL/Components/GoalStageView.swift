import SwiftUI
import RealityKit

/// What the 3D stage shows: the cardboard box (no goal chosen yet, or a "Something else"
/// goal) or one of the catalog items.
enum StageSubject: Equatable {
    case box
    case item(GoalItem)

    init(_ item: GoalItem?) {
        self = item.map { .item($0) } ?? .box
    }
}

/// A small 3D stage: one RealityView with a fixed camera, two lights and a turntable.
/// The object sways gently on its own and can be spun with a drag. Switching subjects
/// swaps the model inside the same view, so a screen only ever pays for one 3D view.
struct GoalStageView: View {
    var subject: StageSubject
    /// Only meaningful for `.box`: opens or closes the flaps.
    var isOpen: Bool = false
    var accessibilityLabel: String = ""
    /// Set false while something covers the stage (e.g. a sheet). RealityKit redraws every
    /// frame while its view exists, so a hidden stage swaps to a still thumbnail instead of
    /// burning battery. Being pushed under another screen is detected automatically.
    var isActive: Bool = true
    var onTap: (() -> Void)?

    @State private var scene = StageScene()
    @State private var dragStartYaw: Float?
    @State private var isOnScreen = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Soft contact shadow, drawn in SwiftUI so the 3D scene needs no floor or shadow pass.
            GeometryReader { geometry in
                Ellipse()
                    .fill(Color.black.opacity(0.14))
                    .frame(width: geometry.size.width * 0.46, height: geometry.size.height * 0.07)
                    .blur(radius: 12)
                    .position(x: geometry.size.width / 2, y: geometry.size.height * 0.77)
            }

            if isActive && isOnScreen {
                RealityView { content in
                    content.camera = .virtual
                    content.add(scene.root)
                    if !reduceMotion { scene.startIdleMotion() }
                }
            } else {
                stillImage
            }
        }
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .task(id: subject) {
            await scene.show(subject, animated: scene.hasContent && !reduceMotion)
            scene.setBoxOpen(isOpen, animated: false)
        }
        .onChange(of: isOpen) { _, open in
            scene.setBoxOpen(open, animated: !reduceMotion)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 6)
                .onChanged { value in
                    let start = dragStartYaw ?? scene.yaw
                    dragStartYaw = start
                    scene.yaw = start + Float(value.translation.width) * 0.012
                }
                .onEnded { _ in dragStartYaw = nil }
        )
        .onTapGesture { onTap?() }
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(onTap == nil ? .isImage : .isButton)
    }

    /// What a covered stage shows: the same object as a pre-rendered thumbnail.
    @ViewBuilder
    private var stillImage: some View {
        switch subject {
        case .item(let item):
            GoalArtwork(item: item).padding(32)
        case .box:
            GoalArtwork(item: nil).padding(70)
        }
    }
}

/// The RealityKit side of GoalStageView. Kept in a class so the entity tree is built once
/// and survives SwiftUI redraws.
@MainActor
final class StageScene {
    let root = Entity()
    private let turntable = Entity()
    private let sway = Entity()
    private var current: Entity?
    private var currentSubject: StageSubject?
    private var box: CardboardBox?

    /// Loaded models, normalized once and cloned for reuse.
    private static var modelCache: [String: Entity] = [:]

    var hasContent: Bool { current != nil }

    /// The drag angle. Starts at a three-quarter view, which reads as 3D far better than
    /// a straight-on front.
    var yaw: Float = -0.55 {
        didSet { turntable.orientation = simd_quatf(angle: yaw, axis: [0, 1, 0]) }
    }

    init() {
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 30
        camera.look(at: [0, 0.36, 0], from: [0, 1.05, 2.7], relativeTo: nil)
        root.addChild(camera)

        let key = DirectionalLight()
        key.light.intensity = 3200
        key.look(at: .zero, from: [1.4, 2.6, 2.2], relativeTo: nil)
        root.addChild(key)

        let fill = DirectionalLight()
        fill.light.intensity = 1100
        fill.look(at: .zero, from: [-2.2, 0.8, 1.2], relativeTo: nil)
        root.addChild(fill)

        root.addChild(turntable)
        turntable.addChild(sway)
        turntable.orientation = simd_quatf(angle: yaw, axis: [0, 1, 0])
    }

    private var idleMotion: AnimationPlaybackController?

    func startIdleMotion() {
        // Called each time a RealityView is (re)created; never stack two sways.
        idleMotion?.stop()
        let swing: Float = 0.2
        let animation = FromToByAnimation<Transform>(
            from: Transform(rotation: simd_quatf(angle: -swing, axis: [0, 1, 0])),
            to: Transform(rotation: simd_quatf(angle: swing, axis: [0, 1, 0])),
            duration: 3.4,
            timing: .easeInOut,
            bindTarget: .transform,
            repeatMode: .autoReverse
        )
        if let resource = try? AnimationResource.generate(with: animation) {
            idleMotion = sway.playAnimation(resource)
        }
    }

    func setBoxOpen(_ open: Bool, animated: Bool) {
        guard currentSubject == .box else { return }
        box?.setOpen(open, animated: animated)
        if open && animated, let current {
            // A small hop as the flaps pop open.
            var up = current.transform
            up.translation.y += 0.06
            current.move(to: up, relativeTo: current.parent, duration: 0.16, timingFunction: .easeOut)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(170))
                var down = up
                down.translation.y -= 0.06
                current.move(to: down, relativeTo: current.parent, duration: 0.22, timingFunction: .easeIn)
            }
        }
    }

    func show(_ subject: StageSubject, animated: Bool) async {
        guard subject != currentSubject else { return }
        currentSubject = subject

        let model: Entity
        switch subject {
        case .box:
            let cardboardBox = box ?? CardboardBox()
            box = cardboardBox
            model = cardboardBox.entity
        case .item(let item):
            guard let loaded = await Self.model(for: item) else { return }
            // A newer request may have arrived while this one was loading.
            guard currentSubject == subject else { return }
            model = loaded
        }

        let holder = Entity()
        holder.addChild(model)
        Self.fit(model, size: subject == .box ? 0.78 : 1.05)

        if let old = current {
            if animated {
                var shrink = old.transform
                shrink.scale = SIMD3(repeating: 0.001)
                old.move(to: shrink, relativeTo: old.parent, duration: 0.16, timingFunction: .easeIn)
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(170))
                    old.removeFromParent()
                }
            } else {
                old.removeFromParent()
            }
        }

        current = holder
        sway.addChild(holder)
        if animated {
            holder.scale = SIMD3(repeating: 0.6)
            var grow = holder.transform
            grow.scale = .one
            holder.move(to: grow, relativeTo: holder.parent, duration: 0.32, timingFunction: .easeOut)
        }
    }

    private static func model(for item: GoalItem) async -> Entity? {
        if let cached = modelCache[item.id] { return cached.clone(recursive: true) }
        guard let url = item.modelURL, let entity = try? await Entity(contentsOf: url) else { return nil }
        modelCache[item.id] = entity
        return entity.clone(recursive: true)
    }

    /// Scales a model so its largest side is `size`, centers it, and rests it on y = 0,
    /// so every item sits in the same spot regardless of how its file was authored.
    private static func fit(_ entity: Entity, size: Float) {
        entity.transform = .identity
        let bounds = entity.visualBounds(relativeTo: entity.parent)
        let largest = max(bounds.extents.x, bounds.extents.y, bounds.extents.z)
        guard largest > 0 else { return }
        entity.scale = SIMD3(repeating: size / largest)
        let scaled = entity.visualBounds(relativeTo: entity.parent)
        entity.position = [-scaled.center.x, -scaled.min.y, -scaled.center.z]
    }
}

#Preview("Box") {
    @Previewable @State var open = false
    VStack {
        GoalStageView(subject: .box, isOpen: open) { open.toggle() }
            .frame(height: 340)
        Text("Tap the box")
    }
    .background(DesignSystem.Colors.background)
}

#Preview("Item") {
    GoalStageView(subject: StageSubject(GoalItem.catalog.first))
        .frame(height: 340)
        .background(DesignSystem.Colors.background)
}
