import RealityKit
import UIKit

/// The cardboard box shown before a goal is chosen. It's built in code from a few thin
/// boards instead of a model file, so it adds nothing to the app's size and each flap
/// can open on its own hinge.
@MainActor
final class CardboardBox {
    let entity = Entity()

    private struct Flap {
        let hinge: Entity
        let openRotation: simd_quatf
        /// The long flaps lie on top of the side flaps, so they open first and close last.
        let isTopLayer: Bool
    }

    private var flaps: [Flap] = []
    private(set) var isOpen = false

    // Sizes in meters. The stage resizes whatever it shows, so only the proportions matter.
    private let width: Float = 0.8
    private let depth: Float = 0.6
    private let height: Float = 0.5
    private let thickness: Float = 0.018

    init() {
        let outside = Self.material(hex: 0xC8955C)
        let flapTop = Self.material(hex: 0xD2A169)
        let inside = Self.material(hex: 0x8F6339)
        let tape = Self.material(hex: 0xEAD9B0, roughness: 0.35)

        let w = width, d = depth, h = height, t = thickness

        // The floor, a darker inside floor (so the open box looks hollow), and four walls.
        add(slab([w, t, d], outside), at: [0, t / 2, 0])
        add(slab([w - 2 * t, 0.002, d - 2 * t], inside), at: [0, t + 0.001, 0])
        add(slab([w, h, t], outside), at: [0, h / 2, d / 2 - t / 2])
        add(slab([w, h, t], outside), at: [0, h / 2, -(d / 2 - t / 2)])
        add(slab([t, h, d - 2 * t], outside), at: [w / 2 - t / 2, h / 2, 0])
        add(slab([t, h, d - 2 * t], outside), at: [-(w / 2 - t / 2), h / 2, 0])

        // Side flaps, underneath, hinged on the left and right walls.
        let sideLength = w * 0.36
        for side: Float in [-1, 1] {
            let hinge = Entity()
            hinge.position = [side * (w / 2 - t / 2), h, 0]
            let flap = slab([sideLength, t, d - 2 * t], flapTop)
            flap.position = [-side * sideLength / 2, t / 2, 0]
            hinge.addChild(flap)
            entity.addChild(hinge)
            flaps.append(Flap(hinge: hinge, openRotation: simd_quatf(angle: side * -2.75, axis: [0, 0, 1]), isTopLayer: false))
        }

        // Long flaps, on top, hinged on the front and back walls and meeting in the middle.
        // Each one carries half of the tape, so the tape splits when the box opens.
        let longLength = d / 2 - t / 2
        for side: Float in [-1, 1] {
            let hinge = Entity()
            hinge.position = [0, h + t, side * (d / 2 - t / 2)]
            let flap = slab([w, t, longLength], flapTop)
            flap.position = [0, t / 2, -side * longLength / 2]
            let tapeHalf = slab([w * 0.985, 0.002, 0.05], tape)
            tapeHalf.position = [0, t / 2 + 0.001, -side * (longLength / 2 - 0.025)]
            flap.addChild(tapeHalf)
            hinge.addChild(flap)
            entity.addChild(hinge)
            flaps.append(Flap(hinge: hinge, openRotation: simd_quatf(angle: side * 2.75, axis: [1, 0, 0]), isTopLayer: true))
        }

        // Tape running down the two short sides, like a real sealed box.
        for side: Float in [-1, 1] {
            add(slab([0.002, 0.12, 0.1], tape), at: [side * (w / 2 + 0.001), h - 0.06 + t, 0])
        }

        // A big question mark on the front: "what's inside is up to you".
        let font = UIFont.systemFont(ofSize: 0.24, weight: .black)
        let mark = ModelEntity(
            mesh: .generateText("?", extrusionDepth: 0.004, font: font),
            materials: [Self.material(hex: 0x0A6CF5, roughness: 0.5)]
        )
        let bounds = mark.visualBounds(relativeTo: nil)
        mark.position = [-bounds.center.x, h * 0.5 - bounds.center.y, d / 2 - bounds.min.z + 0.0005]
        entity.addChild(mark)
    }

    func setOpen(_ open: Bool, animated: Bool) {
        guard open != isOpen else { return }
        isOpen = open

        // Opening: top flaps first, then the side flaps. Closing: the other way round.
        let first = flaps.filter { $0.isTopLayer == open }
        let second = flaps.filter { $0.isTopLayer != open }

        guard animated else {
            for flap in flaps { flap.hinge.orientation = open ? flap.openRotation : simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) }
            return
        }

        swing(first, open: open)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            guard self.isOpen == open else { return }
            self.swing(second, open: open)
        }
    }

    private func swing(_ group: [Flap], open: Bool) {
        for flap in group {
            var target = flap.hinge.transform
            target.rotation = open ? flap.openRotation : simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
            flap.hinge.move(to: target, relativeTo: flap.hinge.parent, duration: open ? 0.45 : 0.3, timingFunction: .easeOut)
        }
    }

    private func add(_ child: Entity, at position: SIMD3<Float>) {
        child.position = position
        entity.addChild(child)
    }

    private func slab(_ size: SIMD3<Float>, _ material: RealityKit.Material) -> ModelEntity {
        ModelEntity(
            mesh: .generateBox(width: size.x, height: size.y, depth: size.z, cornerRadius: min(0.004, min(size.x, size.y, size.z) / 2)),
            materials: [material]
        )
    }

    private static func material(hex: UInt32, roughness: Float = 0.9) -> RealityKit.Material {
        let color = UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
        return SimpleMaterial(color: color, roughness: .float(roughness), isMetallic: false)
    }
}
