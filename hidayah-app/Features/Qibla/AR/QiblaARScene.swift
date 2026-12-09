//
//  QiblaARScene.swift
//  hidayah-app
//

import ARKit
import RealityKit
import SwiftUI
import UIKit

enum QiblaARFailure: Equatable {
    case cameraDenied
    case unsupported
    case failed
}

/// The camera view with a prayer mat laid on the floor facing the Qibla,
/// chevrons leading away from it and a Kaaba marker in the distance.
///
/// The session runs with `.gravityAndHeading`, so the world's `-z` is true
/// north and the scene can be built straight from the Qibla bearing.
struct QiblaARScene: UIViewRepresentable {
    let bearing: Double
    /// Bump to restart tracking, for when the compass was off at the start.
    let resetToken: Int
    var onHeading: (Double?) -> Void
    var onPlaced: (Bool) -> Void
    var onFailure: (QiblaARFailure) -> Void

    func makeCoordinator() -> QiblaARCoordinator {
        QiblaARCoordinator(bearing: bearing)
    }

    func makeUIView(context: Context) -> ARView {
        let coordinator = context.coordinator
        coordinator.onHeading = onHeading
        coordinator.onPlaced = onPlaced
        coordinator.onFailure = onFailure
        coordinator.resetToken = resetToken

        #if targetEnvironment(simulator)
        // No camera here; show the scene from a fixed viewpoint so the
        // layout can still be checked while developing.
        let arView = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        coordinator.attachPreview(to: arView)
        #else
        let arView = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        coordinator.attach(to: arView)
        #endif
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onHeading = onHeading
        coordinator.onPlaced = onPlaced
        coordinator.onFailure = onFailure
        if coordinator.resetToken != resetToken {
            coordinator.resetToken = resetToken
            coordinator.restart()
        }
    }

    static func dismantleUIView(_ uiView: ARView, coordinator: QiblaARCoordinator) {
        uiView.session.pause()
        coordinator.detach()
    }
}

@MainActor
final class QiblaARCoordinator: NSObject {
    /// How far ahead of the user the centre of the mat is laid.
    private static let matDistance: Float = 0.9
    /// A floor must be at least this far below the camera to count.
    private static let minimumFloorDrop: Float = 0.4

    var onHeading: (Double?) -> Void = { _ in }
    var onPlaced: (Bool) -> Void = { _ in }
    var onFailure: (QiblaARFailure) -> Void = { _ in }
    var resetToken = 0

    private let bearing: Double
    private weak var arView: ARView?
    private let worldAnchor = AnchorEntity(world: .zero)
    private let qiblaGroup: Entity
    private var cameraTransform: simd_float4x4?
    private var lastReportedHeading: Int?
    private var isPlaced = false

    init(bearing: Double) {
        self.bearing = bearing
        self.qiblaGroup = QiblaAREntities.makeGroup()
        super.init()
        qiblaGroup.orientation = QiblaARGeometry.orientation(bearing: bearing)
        qiblaGroup.isEnabled = false
        worldAnchor.addChild(qiblaGroup)
    }

    // MARK: Lifecycle

    func attach(to arView: ARView) {
        self.arView = arView
        arView.renderOptions.insert(.disableMotionBlur)
        arView.environment.sceneUnderstanding.options = []
        arView.scene.addAnchor(worldAnchor)
        arView.session.delegate = self

        let coaching = ARCoachingOverlayView()
        coaching.session = arView.session
        coaching.goal = .horizontalPlane
        coaching.activatesAutomatically = true
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        coaching.frame = arView.bounds
        arView.addSubview(coaching)

        arView.addGestureRecognizer(
            UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        )

        guard ARWorldTrackingConfiguration.isSupported else {
            onFailure(.unsupported)
            return
        }
        run(reset: false)
    }

    func attachPreview(to arView: ARView) {
        self.arView = arView
        arView.environment.background = .color(.black)
        arView.scene.addAnchor(worldAnchor)

        let direction = QiblaARGeometry.direction(bearing: bearing)
        place(at: direction * Self.matDistance)

        // Stand where the user would, looking down toward the Qibla.
        let camera = PerspectiveCamera()
        let eye = SIMD3<Float>(0, 1.6, 0) - direction * 0.6
        camera.look(at: direction * 2, from: eye, relativeTo: nil)
        let cameraAnchor = AnchorEntity(world: .zero)
        cameraAnchor.addChild(camera)
        arView.scene.addAnchor(cameraAnchor)
        report(heading: bearing)
    }

    func detach() {
        arView?.session.delegate = nil
        arView = nil
    }

    func restart() {
        isPlaced = false
        qiblaGroup.isEnabled = false
        onPlaced(false)
        run(reset: true)
    }

    private func run(reset: Bool) {
        guard let arView else { return }
        let configuration = ARWorldTrackingConfiguration()
        configuration.worldAlignment = .gravityAndHeading
        configuration.planeDetection = [.horizontal]
        configuration.environmentTexturing = .automatic
        let options: ARSession.RunOptions = reset ? [.resetTracking, .removeExistingAnchors] : []
        arView.session.run(configuration, options: options)
    }

    // MARK: Placement

    @objc private func handleTap(_ recognizer: UITapGestureRecognizer) {
        guard let arView, isPlaced else { return }
        let point = recognizer.location(in: arView)
        guard let hit = arView.raycast(from: point, allowing: .estimatedPlane, alignment: .horizontal).first else {
            return
        }
        let position = SIMD3(hit.worldTransform.columns.3.x, hit.worldTransform.columns.3.y, hit.worldTransform.columns.3.z)
        place(at: position)
        AppHaptics.impact(intensity: 0.5)
    }

    fileprivate func floorFound(atHeight floorY: Float) {
        guard !isPlaced, let cameraTransform else { return }
        let camera = cameraTransform.columns.3
        guard camera.y - floorY >= Self.minimumFloorDrop else { return }

        let ahead = QiblaARGeometry.direction(bearing: bearing) * Self.matDistance
        place(at: SIMD3(camera.x + ahead.x, floorY, camera.z + ahead.z))
    }

    private func place(at position: SIMD3<Float>) {
        qiblaGroup.position = position
        qiblaGroup.isEnabled = true
        if !isPlaced {
            isPlaced = true
            onPlaced(true)
        }
    }

    // MARK: Heading

    fileprivate func cameraMoved(_ transform: simd_float4x4) {
        cameraTransform = transform
        report(heading: QiblaARGeometry.heading(cameraTransform: transform))
    }

    private func report(heading: Double?) {
        // Frames arrive at 60 Hz; only wake SwiftUI when the degree changes.
        let rounded = heading.map { Int($0.rounded()) % 360 }
        guard rounded != lastReportedHeading else { return }
        lastReportedHeading = rounded
        onHeading(heading)
    }
}

extension QiblaARCoordinator: ARSessionDelegate {
    // ARKit calls back on the main queue when no delegate queue is set.

    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        let transform = frame.camera.transform
        MainActor.assumeIsolated {
            cameraMoved(transform)
        }
    }

    nonisolated func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        let floors = anchors
            .compactMap { $0 as? ARPlaneAnchor }
            .filter { $0.alignment == .horizontal }
            .map { $0.transform.columns.3.y }
        guard let lowest = floors.min() else { return }
        MainActor.assumeIsolated {
            floorFound(atHeight: lowest)
        }
    }

    nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
        let code = (error as? ARError)?.code
        MainActor.assumeIsolated {
            switch code {
            case .cameraUnauthorized:
                onFailure(.cameraDenied)
            case .unsupportedConfiguration:
                onFailure(.unsupported)
            default:
                onFailure(.failed)
            }
        }
    }
}

/// Builds the entities laid out toward the Qibla. Everything sits in one
/// group whose `-z` faces the Qibla and whose origin is the mat's centre
/// on the floor.
@MainActor
enum QiblaAREntities {
    static let matLength: Float = 1.1
    static var matWidth: Float { matLength * Float(PrayerMatTexture.aspectRatio) }
    /// How far from the mat the Kaaba marker stands.
    static let kaabaDistance: Float = 6

    private static let gold = UIColor(red: 0.85, green: 0.69, blue: 0.30, alpha: 1)

    static func makeGroup() -> Entity {
        let group = Entity()
        group.addChild(makeMat())

        for (index, distance) in [0.85, 1.35, 1.85, 2.35].enumerated() {
            let chevron = makeChevron()
            chevron.position = SIMD3(0, 0.005, -Float(distance))
            chevron.scale = SIMD3(repeating: 1 + Float(index) * 0.15)
            group.addChild(chevron)
        }

        let kaaba = makeKaaba()
        kaaba.position = SIMD3(0, 0, -kaabaDistance)
        group.addChild(kaaba)
        return group
    }

    /// Thickness of the mat's pile.
    private static let matThickness: Float = 0.008

    /// A woven mat with real thickness, knotted fringes at both ends and a
    /// soft contact shadow, so it sits on the floor rather than floating.
    private static func makeMat() -> Entity {
        let mat = Entity()
        let maps = PrayerMatTexture.makeMaps()

        if let shadow = makeShadow() {
            mat.addChild(shadow)
        }

        // The body of the mat, so its edge shows from a low angle.
        var edge = PhysicallyBasedMaterial()
        edge.baseColor = .init(tint: UIColor(red: 0.04, green: 0.19, blue: 0.14, alpha: 1))
        edge.roughness = 1.0
        edge.sheen = .init(tint: UIColor(white: 0.25, alpha: 1))
        let body = ModelEntity(
            mesh: .generateBox(width: matWidth, height: matThickness, depth: matLength, cornerRadius: 0.003),
            materials: [edge]
        )
        body.position.y = matThickness / 2
        mat.addChild(body)

        mat.addChild(makeMatTop(maps: maps))

        if let fringe = makeFringe() {
            mat.addChild(fringe)
        }
        return mat
    }

    /// The top face, built by hand so the head of the texture is sure to sit
    /// at `-z`, toward the Qibla.
    private static func makeMatTop(maps: PrayerMatTexture.Maps?) -> Entity {
        let halfWidth = matWidth / 2
        let halfLength = matLength / 2
        let y = matThickness + 0.0005

        var descriptor = MeshDescriptor(name: "prayerMat")
        descriptor.positions = MeshBuffer([
            SIMD3(-halfWidth, y, -halfLength), // head left
            SIMD3(halfWidth, y, -halfLength),  // head right
            SIMD3(halfWidth, y, halfLength),   // foot right
            SIMD3(-halfWidth, y, halfLength)   // foot left
        ])
        descriptor.normals = MeshBuffer(Array(repeating: SIMD3<Float>(0, 1, 0), count: 4))
        // Tangents along +x (the texture's u) so the normal map lights correctly.
        descriptor.tangents = MeshBuffer(Array(repeating: SIMD3<Float>(1, 0, 0), count: 4))
        // RealityKit samples with v = 1 at the top of the image.
        descriptor.textureCoordinates = MeshBuffer([
            SIMD2<Float>(0, 1),
            SIMD2<Float>(1, 1),
            SIMD2<Float>(1, 0),
            SIMD2<Float>(0, 0)
        ])
        descriptor.primitives = .triangles([0, 3, 2, 0, 2, 1])

        var material = PhysicallyBasedMaterial()
        material.roughness = 0.9
        material.metallic = 0.0
        // A faint sheen, as light catches the tips of the pile.
        material.sheen = .init(tint: UIColor(white: 0.3, alpha: 1))
        if let maps,
           let color = texture(maps.color, semantic: .color),
           let normal = texture(maps.normal, semantic: .normal),
           let roughness = texture(maps.roughness, semantic: .raw),
           let metallic = texture(maps.metallic, semantic: .raw) {
            material.baseColor = .init(texture: .init(color))
            material.normal = .init(texture: .init(normal))
            material.roughness = .init(scale: 1, texture: .init(roughness))
            material.metallic = .init(scale: 1, texture: .init(metallic))
        } else {
            material.baseColor = .init(tint: UIColor(red: 0.08, green: 0.35, blue: 0.27, alpha: 1))
        }

        guard let mesh = try? MeshResource.generate(from: [descriptor]) else {
            let plane = ModelEntity(
                mesh: .generatePlane(width: matWidth, depth: matLength),
                materials: [material]
            )
            plane.position.y = y
            return plane
        }
        return ModelEntity(mesh: mesh, materials: [material])
    }

    /// Cream tassels knotted along both short ends, each a little different
    /// in length and angle, lying on the floor.
    private static func makeFringe() -> Entity? {
        var random = SystemRandomNumberGenerator()
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        let strandWidth: Float = 0.0035
        let strandsPerEnd = 46
        let margin: Float = 0.02
        let y: Float = 0.002

        for end: Float in [-1, 1] {
            let edgeZ = end * matLength / 2
            for strand in 0..<strandsPerEnd {
                let t = Float(strand) / Float(strandsPerEnd - 1)
                let x = -matWidth / 2 + margin + t * (matWidth - 2 * margin)
                let length = Float.random(in: 0.032...0.046, using: &random)
                let angle = Float.random(in: -0.16...0.16, using: &random)
                let direction = SIMD3<Float>(sin(angle), 0, end * cos(angle))
                let side = simd_normalize(simd_cross(direction, SIMD3<Float>(0, 1, 0))) * (strandWidth / 2)
                // Start under the mat so the knot hides beneath the edge.
                let base = SIMD3<Float>(x, y, edgeZ - end * 0.004)
                let tip = base + direction * length

                let first = UInt32(positions.count)
                positions += [base - side, base + side, tip + side, tip - side]
                // Wind each quad so it faces up.
                let normal = simd_cross(positions[Int(first) + 1] - positions[Int(first)], positions[Int(first) + 2] - positions[Int(first)])
                if normal.y > 0 {
                    indices += [first, first + 1, first + 2, first, first + 2, first + 3]
                } else {
                    indices += [first, first + 2, first + 1, first, first + 3, first + 2]
                }
            }
        }

        var descriptor = MeshDescriptor(name: "prayerMatFringe")
        descriptor.positions = MeshBuffer(positions)
        descriptor.normals = MeshBuffer(Array(repeating: SIMD3<Float>(0, 1, 0), count: positions.count))
        descriptor.primitives = .triangles(indices)
        guard let mesh = try? MeshResource.generate(from: [descriptor]) else { return nil }

        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: UIColor(red: 0.93, green: 0.88, blue: 0.76, alpha: 1))
        material.roughness = 1.0
        material.sheen = .init(tint: UIColor(white: 0.4, alpha: 1))
        return ModelEntity(mesh: mesh, materials: [material])
    }

    /// A blurred dark patch under the mat that grounds it on the floor.
    private static func makeShadow() -> Entity? {
        guard let image = PrayerMatTexture.shadowImage(),
              let shadowTexture = texture(image, semantic: .color) else { return nil }
        var material = UnlitMaterial()
        material.color = .init(tint: .white, texture: .init(shadowTexture))
        material.blending = .transparent(opacity: .init(floatLiteral: 1))
        let shadow = ModelEntity(
            mesh: .generatePlane(width: matWidth + 0.1, depth: matLength + 0.16),
            materials: [material]
        )
        shadow.position.y = 0.0008
        return shadow
    }

    private static func texture(_ image: CGImage, semantic: TextureResource.Semantic) -> TextureResource? {
        let options = TextureResource.CreateOptions(semantic: semantic)
        if #available(iOS 18.0, *) {
            return try? TextureResource(image: image, options: options)
        } else {
            return try? TextureResource.generate(from: image, options: options)
        }
    }

    /// A flat gold chevron on the floor pointing toward `-z`.
    private static func makeChevron() -> Entity {
        let chevron = Entity()
        let material = UnlitMaterial(color: gold)
        let arm = MeshResource.generateBox(width: 0.15, height: 0.006, depth: 0.035, cornerRadius: 0.003)

        for side: Float in [-1, 1] {
            let entity = ModelEntity(mesh: arm, materials: [material])
            entity.position = SIMD3(side * 0.05, 0, -0.03)
            entity.orientation = simd_quatf(angle: side * -.pi / 4, axis: SIMD3(0, 1, 0))
            chevron.addChild(entity)
        }
        return chevron
    }

    /// A black cube with a gold band standing on the floor.
    private static func makeKaaba() -> Entity {
        let kaaba = Entity()
        let side: Float = 1.0
        let height: Float = 1.2

        var cloth = PhysicallyBasedMaterial()
        cloth.baseColor = .init(tint: UIColor(white: 0.06, alpha: 1))
        cloth.roughness = 0.7
        let body = ModelEntity(
            mesh: .generateBox(width: side, height: height, depth: side),
            materials: [cloth]
        )
        body.position.y = height / 2
        kaaba.addChild(body)

        var bandMaterial = PhysicallyBasedMaterial()
        bandMaterial.baseColor = .init(tint: gold)
        bandMaterial.metallic = 0.8
        bandMaterial.roughness = 0.35
        let band = ModelEntity(
            mesh: .generateBox(width: side + 0.02, height: 0.1, depth: side + 0.02),
            materials: [bandMaterial]
        )
        band.position.y = height * 0.74
        kaaba.addChild(band)
        return kaaba
    }
}
