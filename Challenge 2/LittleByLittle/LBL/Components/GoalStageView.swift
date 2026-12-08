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

/// A small 3D stage: one 3D view with a fixed camera, two lights and a turntable. The
/// object sways gently and can be spun with a drag. Switching goals swaps the model
/// inside the same view instead of creating a new one. While the stage is covered it shows
/// a still picture, and it gets a fresh 3D scene for when it comes back.
struct GoalStageView: View {
    var subject: StageSubject
    /// Opens or closes the flaps (only used for the box).
    var isOpen: Bool = false
    var accessibilityLabel: String = ""
    /// Set to false while something covers the stage, like a sheet. A 3D view keeps
    /// redrawing even when nothing moves, so a hidden stage shows a still picture instead
    /// to save battery. Being covered by a pushed screen is detected automatically.
    var isActive: Bool = true
    var onTap: (() -> Void)?

    @State private var scene = StageScene()
    @State private var dragStartYaw: Float?
    @State private var isOnScreen = true
    /// False until the 3D model is ready. Until then the item's picture stands in, so the
    /// stage is never empty while a model loads (slowest on the Simulator).
    @State private var isLoaded = false
    /// Goes up each time the stage is hidden and its scene is replaced.
    @State private var sceneGeneration = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Soft shadow under the object, drawn in SwiftUI so the 3D scene stays simple.
            GeometryReader { geometry in
                Ellipse()
                    .fill(Color.black.opacity(0.14))
                    .frame(width: geometry.size.width * 0.46, height: geometry.size.height * 0.07)
                    .blur(radius: 12)
                    .position(x: geometry.size.width / 2, y: geometry.size.height * 0.77)
            }

            if isVisible {
                RealityView { content in
                    StageScene.markEngineReady()
                    content.camera = .virtual
                    content.add(scene.root)
                    if !reduceMotion { scene.startIdleMotion() }
                }
                .id(sceneGeneration)
                .opacity(isReady ? 1 : 0)
                if !isReady {
                    stillImage.transition(.opacity)
                }
            } else {
                stillImage
            }
        }
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .onChange(of: isVisible) { _, visible in
            guard !visible else { return }
            // Each 3D view gets a scene of its own. Reusing one scene in the 3D view that
            // comes back left the stage empty, because the old view, while being torn
            // down, took the shared objects with it. Models come from memory, so this is quick.
            scene = StageScene(yaw: scene.yaw)
            isLoaded = false
            sceneGeneration += 1
        }
        .task(id: LoadKey(subject: subject, generation: sceneGeneration)) {
            await scene.show(subject, animated: scene.hasContent && !reduceMotion)
            scene.setBoxOpen(isOpen, animated: false)
            if scene.hasContent && !isLoaded {
                withAnimation(.easeOut(duration: 0.25)) { isLoaded = true }
            }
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

    private var isVisible: Bool { isActive && isOnScreen }

    private struct LoadKey: Equatable {
        let subject: StageSubject
        let generation: Int
    }

    /// The cardboard box is built in code, so it's ready at once; items load from a file.
    private var isReady: Bool { isLoaded || subject == .box }

    /// What a covered stage shows instead: a picture of the same object.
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

/// The 3D part of GoalStageView. It's a class so the 3D objects are built once and
/// survive SwiftUI redraws.
@MainActor
final class StageScene {
    let root = Entity()
    private let turntable = Entity()
    private let sway = Entity()
    private var current: Entity?
    private var currentSubject: StageSubject?
    private var box: CardboardBox?

    /// Models already loaded, copied instead of loaded again. Loads in progress are shared,
    /// so a preload and a stage asking for the same model only read the file once.
    private static var modelCache: [String: Entity] = [:]
    private static var loading: [String: Task<Entity?, Never>] = [:]

    /// Loads models in the background before they're needed (e.g. the whole catalog while
    /// the goal picker is open), so they appear instantly. All nine are under 1 MB of files.
    static func preload(_ items: [GoalItem]) async {
        for item in items where modelCache[item.id] == nil {
            _ = await loadedModel(for: item)
        }
    }

    var hasContent: Bool { current != nil }

    /// How far the object is turned. It starts at an angle, which looks much more 3D than
    /// facing straight on.
    var yaw: Float {
        didSet { turntable.orientation = simd_quatf(angle: yaw, axis: [0, 1, 0]) }
    }

    init(yaw: Float = -0.55) {
        self.yaw = yaw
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
        // This runs each time the 3D view is recreated, so stop the old sway first.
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
            // Another goal may have been picked while this one was loading.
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
        await loadedModel(for: item)?.clone(recursive: true)
    }

    // RealityKit sets itself up the first time a 3D view is created. A crash report showed
    // RealityKit crashing while loading a model during that setup (when a goal was created,
    // the new home screen's 3D view and its model loads started together). So loads wait
    // for the first 3D view, and run one at a time.
    private static var isEngineReady = false
    private static var engineWaiters: [CheckedContinuation<Void, Never>] = []
    private static var lastLoad: Task<Void, Never>?

    /// Called by every 3D view as it's created; only the first call matters.
    static func markEngineReady() {
        guard !isEngineReady else { return }
        isEngineReady = true
        let waiters = engineWaiters
        engineWaiters = []
        waiters.forEach { $0.resume() }
    }

    private static func waitForEngine() async {
        guard !isEngineReady else { return }
        await withCheckedContinuation { engineWaiters.append($0) }
    }

    private static func loadedModel(for item: GoalItem) async -> Entity? {
        if let cached = modelCache[item.id] { return cached }
        if let inFlight = loading[item.id] { return await inFlight.value }
        guard let url = item.modelURL else { return nil }
        let previous = lastLoad
        let task = Task { @MainActor () -> Entity? in
            await previous?.value
            await waitForEngine()
            return try? await Entity(contentsOf: url)
        }
        lastLoad = Task { _ = await task.value }
        loading[item.id] = task
        let entity = await task.value
        loading[item.id] = nil
        if let entity { modelCache[item.id] = entity }
        return entity
    }

    /// Resizes a model so its biggest side is `size`, centers it and stands it on the floor,
    /// so every item sits in the same spot however its file was made.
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
