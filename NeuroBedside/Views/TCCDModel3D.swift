import SwiftUI
import SceneKit
import simd
import NeuroCore

// MARK: - Model file

/// Anatomy from BodyParts3D (The Database Center for Life Science, CC BY 4.0), prepared by the scripts in tools/tccd.
/// Millimetres; x to the patient's left, y up, z forward; origin on the midline at the level of the circle of Willis.
struct TCCDModel: Sendable {
    struct Mesh: Sendable {
        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        /// Arteries only: index in `sites` and direction of the flow for each vertex.
        var site: [UInt8] = []
        var flow: [SIMD3<Float>] = []
    }
    var sites: [TCCD.Vessel?] = []
    /// Centre lines of the arteries studied with Doppler, right side, along the flow.
    var lines: [TCCD.Vessel: [[SIMD3<Float>]]] = [:]
    var meshes: [String: Mesh] = [:]

    private struct File: Decodable {
        struct Mesh: Decodable { let v: Data; let i: Data; let w: Int; let s: Data?; let t: Data? }
        let sites: [String]
        let line: [String: [[[Float]]]]
        let mesh: [String: Mesh]
    }

    static func load() async -> TCCDModel? {
        await Task.detached(priority: .userInitiated) { () -> TCCDModel? in
            guard let url = Bundle.main.url(forResource: "TCCDModel", withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let file = try? JSONDecoder().decode(File.self, from: data) else { return nil }
            return TCCDModel(file)
        }.value
    }

    private init(_ file: File) {
        sites = file.sites.map { TCCD.Vessel(rawValue: $0) }
        for (name, branches) in file.line {
            guard let v = TCCD.Vessel(rawValue: name) else { continue }
            lines[v] = branches.map { $0.map { SIMD3($0[0], $0[1], $0[2]) } }
        }
        meshes = file.mesh.mapValues(Self.mesh)
    }

    private static func mesh(_ m: File.Mesh) -> Mesh {
        var out = Mesh()
        let n = m.v.count / 6
        out.positions.reserveCapacity(n)
        m.v.withUnsafeBytes { raw in
            func c(_ i: Int) -> Float { Float(raw.loadUnaligned(fromByteOffset: i * 2, as: Int16.self)) / 100 }
            for i in 0..<n { out.positions.append(SIMD3(c(i * 3), c(i * 3 + 1), c(i * 3 + 2))) }
        }
        let count = m.i.count / m.w
        out.indices.reserveCapacity(count)
        m.i.withUnsafeBytes { raw in
            for i in 0..<count {
                out.indices.append(m.w == 2 ? UInt32(raw.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self))
                                            : raw.loadUnaligned(fromByteOffset: i * 4, as: UInt32.self))
            }
        }
        var normals = [SIMD3<Float>](repeating: .zero, count: n)
        for t in stride(from: 0, to: count - 2, by: 3) {
            let a = Int(out.indices[t]), b = Int(out.indices[t + 1]), c = Int(out.indices[t + 2])
            let f = simd_cross(out.positions[b] - out.positions[a], out.positions[c] - out.positions[a])
            normals[a] += f; normals[b] += f; normals[c] += f
        }
        out.normals = normals.map { simd_length($0) > 0 ? simd_normalize($0) : SIMD3(0, 1, 0) }
        if let s = m.s { out.site = [UInt8](s) }
        if let t = m.t {
            let b = [UInt8](t).map { Float(Int8(bitPattern: $0)) / 127 }
            out.flow = stride(from: 0, to: b.count - 2, by: 3).map { SIMD3(b[$0], b[$0 + 1], b[$0 + 2]) }
        }
        return out
    }
}

// MARK: - SwiftUI

struct TCCDLayers: Equatable {
    var head = true, skull = false, brain = false, branches = false, names = true
}

struct TCCDMap3D: View {
    let window: TCCD.Window
    let probeSide: TCCD.Side
    @Binding var selected: TCCD.Site?
    /// The model turned as on the ultrasound screen, cut at the plane of the scan.
    @Binding var asScreen: Bool
    @State private var layers = TCCDLayers()
    @State private var model: TCCDModel?
    @State private var failed = false
    /// The fingers have changed the view; each step of `resets` brings back the initial one.
    @State private var moved = false
    @State private var resets = 0

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(white: 0.16), Color(white: 0.03)], center: .center, startRadius: 0, endRadius: 280)
            if let model {
                TCCDSceneView(model: model, window: window, probeSide: probeSide, selected: $selected, asScreen: $asScreen, moved: $moved, layers: layers, resets: resets)
            } else if failed {
                Text("The 3D model could not be loaded.").font(.callout).foregroundStyle(.secondary).padding()
            } else {
                ProgressView()
            }
        }
        .overlay(alignment: .topTrailing) {
            VStack(spacing: 8) {
                layersMenu
                if moved { resetButton }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(8)
            .animation(.snappy, value: moved)
        }
        .aspectRatio(160 / 150, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: Bedside.corner))
        .overlay(RoundedRectangle(cornerRadius: Bedside.corner).stroke(Color.secondary.opacity(0.4), lineWidth: 1))
        .environment(\.colorScheme, .dark)
        .task {
            guard model == nil else { return }
            model = await TCCDModel.load()
            failed = model == nil
        }
    }

    private var layersMenu: some View {
        Menu {
            Toggle("Head", isOn: $layers.head)
            Toggle("Skull", isOn: $layers.skull)
            Toggle("Brain", isOn: $layers.brain)
            Toggle("Small branches", isOn: $layers.branches)
            Toggle("Names", isOn: $layers.names)
        } label: { icon("square.3.layers.3d") }
        .menuActionDismissBehavior(.disabled)
        .accessibilityLabel(Text("Layers"))
    }

    private var resetButton: some View {
        Button { resets += 1 } label: { icon("arrow.counterclockwise") }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Initial view"))
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct TCCDSceneView: UIViewRepresentable {
    let model: TCCDModel
    let window: TCCD.Window
    let probeSide: TCCD.Side
    @Binding var selected: TCCD.Site?
    @Binding var asScreen: Bool
    @Binding var moved: Bool
    let layers: TCCDLayers
    let resets: Int

    func makeUIView(context: Context) -> TCCDStage { TCCDStage(model: model) }

    func updateUIView(_ stage: TCCDStage, context: Context) {
        stage.onSelect = { selected = $0 }
        stage.onLeaveScreen = { asScreen = false }
        stage.onMoved = { moved = $0 }
        stage.show(window: window, probeSide: probeSide, selected: selected, asScreen: asScreen, layers: layers, resets: resets)
    }

    static func dismantleUIView(_ stage: TCCDStage, coordinator: ()) { stage.stop() }
}

// MARK: - Stage

/// The model turns under the finger, the camera stays still.
final class TCCDStage: UIView, UIGestureRecognizerDelegate {
    var onSelect: (TCCD.Site?) -> Void = { _ in }
    var onLeaveScreen: () -> Void = {}
    var onMoved: (Bool) -> Void = { _ in }

    private struct Scan {
        /// Skin and target of the beam for the right side, and the direction on the right of the screen.
        let probe, target, right: SIMD3<Float>
        let half, length: Float
        /// Free view: where the viewer stands, what is in the middle, height shown in mm.
        let viewer, centre: SIMD3<Float>
        let height: Float
    }

    private static func scan(_ w: TCCD.Window) -> Scan {
        switch w {
        case .temporal:
            return Scan(probe: [-70.5, 4, 9], target: [70, 1, 2], right: [0, -0.2, -1], half: 0.76, length: 142,
                        viewer: [-0.62, 0.5, 0.62], centre: [-8, -2, 2], height: 165)
        case .orbital:
            return Scan(probe: [-31, -15, 68], target: [-13, -5, 6], right: [1, 0, 0], half: 0.56, length: 80,
                        viewer: [-0.75, 0.35, 0.6], centre: [-16, -8, 30], height: 130)
        case .suboccipital:
            return Scan(probe: [0, -76, -86], target: [0, -6, -6], right: [1, 0, 0], half: 0.74, length: 128,
                        viewer: [-0.7, 0.12, -0.7], centre: [0, -36, -32], height: 170)
        case .submandibular:
            return Scan(probe: [-55, -110, -6], target: [-26, -54, 3], right: [1, 0, 0], half: 0.56, length: 80,
                        viewer: [-0.72, 0.05, 0.7], centre: [-22, -52, 4], height: 190)
        }
    }

    private struct Pose { var turn = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1); var centre = SIMD3<Float>.zero; var distance: Float = 500 }
    private struct Run { let points: [SIMD3<Float>]; let at: [Float]; let dots: [SCNNode] }

    private final class Tag: UILabel {
        var site: TCCD.Site?
        /// The artery, and the points of it where the line of the name can end, best first.
        var artery: [SIMD3<Float>] = []
        var anchors: [SIMD3<Float>] = []
        /// Index of the spot in use: kept while it is good enough, so that the names don't jump.
        var place = 0
        var activate: () -> Void = {}
        var tint = UIColor.white { didSet { style() } }
        var isShown = true { didSet { if isShown != oldValue { style() } } }
        private func style() {
            textColor = isShown ? tint : .clear
            layer.shadowOpacity = isShown ? 1 : 0
        }
        override func accessibilityActivate() -> Bool { activate(); return true }
    }

    private let model: TCCDModel
    private let view = SCNView()
    private let world = SCNNode(), camera = SCNNode(), probeNode = SCNNode(), dotsNode = SCNNode(), halo = SCNNode()
    private var groups: [String: SCNNode] = [:]
    private var arteries: [(mesh: String, side: TCCD.Side?, node: SCNNode)] = []
    /// Materials cut at the plane of the scan, with the distance in front of it that stays visible.
    private var cutMaterials: [(material: SCNMaterial, offset: Float)] = []
    private let vesselMaterial = SCNMaterial(), dotMaterial = SCNMaterial(), haloMaterial = SCNMaterial()

    private var window3D: TCCD.Window?
    private var probeSide = TCCD.Side.right
    private var selected: TCCD.Site?
    private var asScreen = false
    private var layers = TCCDLayers()
    private var pose = Pose(), goal = Pose()
    private var moving = false, dirty = true, placed = false
    /// The view was changed by the fingers, and how many times the initial one was asked for.
    private var moved = false, resets = 0
    private var laidOut = CGSize.zero
    private let turn = UIPanGestureRecognizer()
    private var runs: [Run] = []
    private var tags: [Tag] = []
    /// Thin lines from the names to the arteries.
    private let leaders = CAShapeLayer()
    private var link: CADisplayLink?
    private var lastTime: CFTimeInterval = 0, clock: Float = 0
    private static let halfField: Float = 13 * .pi / 180

    init(model: TCCDModel) {
        self.model = model
        super.init(frame: .zero)
        backgroundColor = .clear
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        view.isUserInteractionEnabled = false
        addSubview(view)
        leaders.strokeColor = UIColor(white: 1, alpha: 0.85).cgColor
        leaders.fillColor = UIColor.white.cgColor
        leaders.lineWidth = 1
        leaders.shadowColor = UIColor.black.cgColor
        leaders.shadowOpacity = 0.9; leaders.shadowRadius = 1; leaders.shadowOffset = .zero
        layer.addSublayer(leaders)
        build()
        addGestures()
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        view.frame = bounds
        // Only a new size: any other layout pass would undo what the fingers did.
        if bounds.height > 0 && window3D != nil && bounds.size != laidOut { laidOut = bounds.size; aim(animated: placed); placed = true }
        dirty = true
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { start() } else { stop() }
    }

    private func start() {
        guard link == nil else { return }
        lastTime = 0
        let l = CADisplayLink(target: Ticker(self), selector: #selector(Ticker.tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }
    func stop() { link?.invalidate(); link = nil }

    /// The display link keeps its target alive: this one does not keep the view alive.
    @MainActor private final class Ticker: NSObject {
        weak var stage: TCCDStage?
        init(_ s: TCCDStage) { stage = s }
        @objc func tick(_ l: CADisplayLink) { stage?.tick(l.timestamp) }
    }

    // MARK: State from SwiftUI

    func show(window w: TCCD.Window, probeSide side: TCCD.Side, selected site: TCCD.Site?, asScreen screen: Bool, layers l: TCCDLayers, resets n: Int) {
        let newScan = w != window3D || side != probeSide
        let newView = newScan || screen != asScreen || n != resets
        window3D = w; probeSide = side; asScreen = screen; resets = n
        if newScan { paint(); drawProbe(); drawDots(); makeTags() }
        if newScan || site != selected { selected = site; drawHalo(); markTags() }
        if l != layers || newScan { layers = l; applyLayers() }
        if newView && bounds.height > 0 { aim(animated: placed) }
        dirty = true
    }

    private func applyLayers() {
        groups["skin"]?.isHidden = !layers.head
        groups["skull"]?.isHidden = !layers.skull
        groups["brain"]?.isHidden = !layers.brain
        groups["branches"]?.isHidden = !layers.branches
        dirty = true
    }

    // MARK: Scene

    private func build() {
        let scene = SCNScene()
        let cam = SCNCamera()
        cam.fieldOfView = 26; cam.projectionDirection = .vertical; cam.zNear = 10; cam.zFar = 3000
        camera.camera = cam
        scene.rootNode.addChildNode(camera)
        let ambient = SCNNode(); ambient.light = SCNLight(); ambient.light?.type = .ambient; ambient.light?.intensity = 420
        let key = SCNNode(); key.light = SCNLight(); key.light?.type = .directional; key.light?.intensity = 820
        key.simdEulerAngles = [-0.62, -0.38, 0]
        scene.rootNode.addChildNode(ambient); scene.rootNode.addChildNode(key)
        scene.rootNode.addChildNode(world)
        [probeNode, dotsNode, halo].forEach(world.addChildNode)

        add("stem", solid(UIColor(red: 0.85, green: 0.73, blue: 0.54, alpha: 1), cut: 0))
        let cerebellum = solid(UIColor(red: 0.73, green: 0.56, blue: 0.5, alpha: 1), cut: 0)
        cerebellum.transparency = 0.3; cerebellum.writesToDepthBuffer = false
        add("cereb", cerebellum, order: 1)
        add("optic", solid(UIColor(red: 0.91, green: 0.82, blue: 0.48, alpha: 1), cut: 0))
        add("eye", solid(UIColor(red: 0.89, green: 0.93, blue: 0.95, alpha: 1), cut: nil), bothSides: true)
        add("branches", solid(UIColor(red: 0.54, green: 0.42, blue: 0.41, alpha: 1), cut: 4), bothSides: true)
        add("acom", solid(UIColor(red: 0.56, green: 0.5, blue: 0.5, alpha: 1), cut: nil))
        add("brain", ghost("float3(1.0, 0.55, 0.46)", 0.42, 1.6), bothSides: true, order: 3)
        add("skull", ghost("float3(1.0, 0.88, 0.68)", 0.62, 1.7), order: 4)
        add("skin", ghost("float3(0.48, 0.6, 0.8)", 0.5, 2.6), order: 5)

        vesselMaterial.lightingModel = .blinn
        vesselMaterial.diffuse.contents = UIColor.white
        vesselMaterial.specular.contents = UIColor(white: 0.35, alpha: 1)
        vesselMaterial.shininess = 0.4
        for (mesh, side) in [("main", TCCD.Side.right), ("main", .left), ("mid", nil)] as [(String, TCCD.Side?)] {
            let n = SCNNode()
            world.addChildNode(n)
            arteries.append((mesh, side, n))
        }
        dotMaterial.lightingModel = .constant
        dotMaterial.diffuse.contents = UIColor.white
        dotMaterial.readsFromDepthBuffer = false
        haloMaterial.lightingModel = .constant
        haloMaterial.diffuse.contents = UIColor(red: 1, green: 0.84, blue: 0.04, alpha: 1)
        haloMaterial.transparency = 0.45
        haloMaterial.writesToDepthBuffer = false
        view.scene = scene
        view.pointOfView = camera
        applyLayers()
    }

    private func add(_ name: String, _ material: SCNMaterial, bothSides: Bool = false, order: Int = 0) {
        guard let mesh = model.meshes[name] else { return }
        let node = SCNNode()
        for mirrored in bothSides ? [false, true] : [false] {
            let g = Self.geometry(mesh, mirrored: mirrored)
            g.firstMaterial = material
            let n = SCNNode(geometry: g)
            n.renderingOrder = order
            node.addChildNode(n)
        }
        world.addChildNode(node)
        groups[name] = node
    }

    private static func geometry(_ m: TCCDModel.Mesh, mirrored: Bool, colors: [SIMD4<Float>]? = nil) -> SCNGeometry {
        let flip = SIMD3<Float>(mirrored ? -1 : 1, 1, 1)
        func source<V>(_ a: [V], _ semantic: SCNGeometrySource.Semantic, _ components: Int) -> SCNGeometrySource {
            SCNGeometrySource(data: a.withUnsafeBytes { Data($0) }, semantic: semantic, vectorCount: a.count, usesFloatComponents: true,
                              componentsPerVector: components, bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<V>.stride)
        }
        var sources = [source(m.positions.map { $0 * flip }, .vertex, 3), source(m.normals.map { $0 * flip }, .normal, 3)]
        if let colors { sources.append(source(colors, .color, 4)) }
        var index = m.indices
        if mirrored { for t in stride(from: 0, to: index.count - 2, by: 3) { index.swapAt(t + 1, t + 2) } }
        let element = SCNGeometryElement(data: index.withUnsafeBytes { Data($0) }, primitiveType: .triangles,
                                         primitiveCount: index.count / 3, bytesPerIndex: 4)
        return SCNGeometry(sources: sources, elements: [element])
    }

    private static let cutArguments = "#pragma arguments\nfloat cutZ;\n#pragma body\nif (cutZ < 0.0 && _surface.position.z > cutZ) { discard_fragment(); }\n"

    private func solid(_ color: UIColor, cut: Float?) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .blinn
        m.diffuse.contents = color
        m.specular.contents = UIColor(white: 0.12, alpha: 1)
        m.isDoubleSided = true
        if let cut {
            m.shaderModifiers = [.fragment: Self.cutArguments]
            m.setValue(NSNumber(value: Float(0)), forKey: "cutZ")
            cutMaterials.append((m, cut))
        }
        return m
    }

    /// See-through surface, visible at its edges.
    private func ghost(_ color: String, _ alpha: Float, _ power: Float) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.isDoubleSided = true
        m.writesToDepthBuffer = false
        m.shaderModifiers = [.fragment: "#pragma transparent\n" + Self.cutArguments + """
        float edge = 1.0 - abs(dot(normalize(_surface.normal), normalize(_surface.view)));
        float seen = \(alpha) * (0.1 + pow(edge, \(power)));
        _output.color = float4(\(color) * seen, seen);
        """]
        m.setValue(NSNumber(value: Float(0)), forKey: "cutZ")
        cutMaterials.append((m, 4))
        return m
    }

    // MARK: Colours

    private static func linear(_ r: Float, _ g: Float, _ b: Float) -> SIMD4<Float> { [pow(r, 2.2), pow(g, 2.2), pow(b, 2.2), 1] }
    private static let red = linear(1, 0.27, 0.227), blue = linear(0.04, 0.5, 1), grey = linear(0.56, 0.5, 0.5)

    private func flow(_ v: TCCD.Vessel, _ side: TCCD.Side?) -> TCCD.Flow? {
        window3D.flatMap { TCCD.expectedFlow(v, side: side, window: $0, probeSide: probeSide) }
    }

    /// Same colours as the 2D map. In the segments with both colours the change is where the vessel turns across the beam.
    private func paint() {
        guard let w = window3D else { return }
        let probe = Self.scan(w).probe
        for a in arteries {
            guard let mesh = model.meshes[a.mesh] else { continue }
            let flows = model.sites.map { v in v.flatMap { flow($0, a.side) } }
            let inverted = w.hasSide && a.side != nil && a.side != probeSide
            var colors = [SIMD4<Float>](repeating: Self.grey, count: mesh.positions.count)
            for i in mesh.positions.indices {
                switch flows[Int(mesh.site[i])] {
                case .toward?: colors[i] = Self.red
                case .away?: colors[i] = Self.blue
                case .both?:
                    var q = simd_dot(mesh.flow[i], simd_normalize(probe - mesh.positions[i])) / 0.22
                    q = max(-1, min(1, inverted ? -q : q))
                    var c = (q > 0 ? Self.red : Self.blue) * (0.15 + 0.85 * abs(q))
                    c.w = 1
                    colors[i] = c
                case nil: break
                }
            }
            let g = Self.geometry(mesh, mirrored: a.side == .left, colors: colors)
            g.firstMaterial = vesselMaterial
            a.node.geometry = g
        }
    }

    // MARK: Probe, flow, selection

    /// Position of the probe and axes of the screen: right, up (towards the probe), out of the screen.
    private func scanFrame() -> (probe: SIMD3<Float>, right: SIMD3<Float>, up: SIMD3<Float>, out: SIMD3<Float>, scan: Scan) {
        let w = window3D ?? .temporal, s = Self.scan(w)
        let flip: SIMD3<Float> = w.hasSide && probeSide == .left ? [-1, 1, 1] : [1, 1, 1]
        let p = s.probe * flip, up = simd_normalize(p - s.target * flip)
        let right = simd_normalize(s.right - simd_dot(s.right, up) * up)
        return (p, right, up, simd_cross(right, up), s)
    }

    private func drawProbe() {
        probeNode.childNodes.forEach { $0.removeFromParentNode() }
        let f = scanFrame(), n = 40
        var p: [SCNVector3] = [SCNVector3(0, 0, 0)], fan: [Int32] = [], edge: [Int32] = [0, 1]
        for i in 0...n {
            let a = -f.scan.half + 2 * f.scan.half * Float(i) / Float(n)
            p.append(SCNVector3(sin(a) * f.scan.length, -cos(a) * f.scan.length, 0))
            if i < n { fan += [0, Int32(i + 1), Int32(i + 2)]; edge += [Int32(i + 1), Int32(i + 2)] }
        }
        edge += [Int32(n + 1), 0]
        let points = SCNGeometrySource(vertices: p)
        func part(_ index: [Int32], _ type: SCNGeometryPrimitiveType, _ alpha: CGFloat) {
            let g = SCNGeometry(sources: [points], elements: [SCNGeometryElement(indices: index, primitiveType: type)])
            let m = SCNMaterial()
            m.lightingModel = .constant; m.isDoubleSided = true; m.writesToDepthBuffer = false
            m.diffuse.contents = UIColor(red: 0.75, green: 0.83, blue: 1, alpha: 1); m.transparency = alpha
            g.firstMaterial = m
            let node = SCNNode(geometry: g); node.renderingOrder = 2
            probeNode.addChildNode(node)
        }
        part(fan, .triangles, 0.11)
        part(edge, .line, 0.45)
        func body(_ g: SCNGeometry, _ c: UIColor, _ y: Float) {
            let m = SCNMaterial(); m.lightingModel = .blinn; m.diffuse.contents = c; m.specular.contents = UIColor(white: 0.3, alpha: 1)
            g.materials = [m]
            let node = SCNNode(geometry: g)
            node.simdPosition = [0, y, 0]; node.simdScale = [1, 1, 0.55]
            probeNode.addChildNode(node)
        }
        body(SCNCone(topRadius: 7, bottomRadius: 10, height: 30), UIColor(white: 0.95, alpha: 1), 19)
        body(SCNCylinder(radius: 10, height: 4), UIColor(white: 0.32, alpha: 1), 2)
        probeNode.simdPosition = f.probe
        probeNode.simdOrientation = simd_quatf(simd_float3x3(columns: (f.right, f.up, f.out)))
    }

    /// Arteries coloured in this window, on each side.
    private func activeSites() -> [TCCD.Site] {
        TCCD.Site.all.filter { flow($0.vessel, $0.side) != nil }
    }
    private func lines(_ s: TCCD.Site) -> [[SIMD3<Float>]] {
        let l = model.lines[s.vessel] ?? []
        return s.side == .left ? l.map { $0.map { $0 * [-1, 1, 1] } } : l
    }

    /// White dots that move along the flow.
    private func drawDots() {
        dotsNode.childNodes.forEach { $0.removeFromParentNode() }
        let sphere = SCNSphere(radius: 0.75)
        sphere.segmentCount = 10
        sphere.firstMaterial = dotMaterial
        runs = activeSites().flatMap(lines).map { l in
            var at: [Float] = [0]
            for (a, b) in zip(l, l.dropFirst()) { at.append(at[at.count - 1] + simd_distance(a, b)) }
            let dots = (0..<max(1, Int((at[at.count - 1] / 10).rounded()))).map { _ -> SCNNode in
                let n = SCNNode(geometry: sphere)
                n.renderingOrder = 9
                dotsNode.addChildNode(n)
                return n
            }
            return Run(points: l, at: at, dots: dots)
        }
        moveDots()
    }

    private func moveDots() {
        for r in runs {
            guard let total = r.at.last, total > 0 else { continue }
            for (i, dot) in r.dots.enumerated() {
                let s = (Float(i) / Float(r.dots.count) * total + clock * 13).truncatingRemainder(dividingBy: total)
                let j = max(1, r.at.firstIndex { $0 >= s } ?? r.at.count - 1)
                let t = (s - r.at[j - 1]) / max(0.001, r.at[j] - r.at[j - 1])
                dot.simdPosition = simd_mix(r.points[j - 1], r.points[j], SIMD3(repeating: t))
            }
        }
    }

    private func drawHalo() {
        halo.childNodes.forEach { $0.removeFromParentNode() }
        guard let selected, flow(selected.vessel, selected.side) != nil else { return }
        for l in lines(selected) {
            let g = Self.geometry(Self.tube(l, radius: 2.7), mirrored: false)
            g.firstMaterial = haloMaterial
            let n = SCNNode(geometry: g)
            n.renderingOrder = 6
            halo.addChildNode(n)
        }
    }

    private static func tube(_ line: [SIMD3<Float>], radius: Float) -> TCCDModel.Mesh {
        var m = TCCDModel.Mesh()
        let k = 14
        var side = SIMD3<Float>(0.31, 0.93, 0.2)
        for (i, p) in line.enumerated() {
            let d = simd_normalize(line[min(i + 1, line.count - 1)] - line[max(i - 1, 0)])
            side -= simd_dot(side, d) * d
            side = simd_length(side) > 0.001 ? simd_normalize(side) : simd_normalize(simd_cross(d, [1, 0, 0]))
            let other = simd_cross(d, side)
            for j in 0..<k {
                let a = Float(j) / Float(k) * 2 * .pi, n = cos(a) * side + sin(a) * other
                m.positions.append(p + radius * n); m.normals.append(n)
            }
            guard i > 0 else { continue }
            for j in 0..<k {
                let a = UInt32((i - 1) * k + j), b = UInt32((i - 1) * k + (j + 1) % k), n = UInt32(k)
                m.indices += [a, b, a + n, b, b + n, a + n]
            }
        }
        return m
    }

    // MARK: Names

    private static func label(_ v: TCCD.Vessel) -> String {
        switch v {
        case .mca: return "M1"
        case .mcaM2: return "M2"
        case .aca: return "A1"
        case .acaA2: return "A2"
        case .pcaP1: return "P1"
        case .pcaP2: return "P2"
        case .vaV3: return "V3"
        case .vaV4: return "V4"
        case .icaTerminal: return String(localized: "ICA")
        case .icaSiphon: return String(localized: "ICA siphon")
        case .icaNeck: return String(localized: "ICA neck")
        case .ophthalmic: return String(localized: "OA")
        case .basilar: return String(localized: "BA")
        }
    }

    private func makeTags() {
        tags.forEach { $0.removeFromSuperview() }
        tags = activeSites().compactMap { site in
            guard let l = lines(site).first, !l.isEmpty else { return nil }
            let t = Tag()
            t.site = site
            t.artery = lines(site).flatMap { $0 }
            t.anchors = [l[l.count / 2], l[l.count / 4], l[l.count * 3 / 4]]
            t.text = Self.label(site.vessel)
            t.font = .systemFont(ofSize: 13, weight: .bold)
            t.layer.shadowColor = UIColor.black.cgColor
            t.layer.shadowRadius = 2; t.layer.shadowOffset = .zero
            t.sizeToFit()
            t.isAccessibilityElement = true
            t.accessibilityLabel = [site.vessel.title, site.side?.title].compactMap { $0 }.joined(separator: ", ")
            t.accessibilityValue = flow(site.vessel, site.side)?.title
            t.activate = { [weak self] in self?.choose(site) }
            addSubview(t)
            return t
        }
        markTags()
    }

    private func markTags() {
        for t in tags {
            let on = t.site == selected
            t.tint = on ? .systemYellow : isOpposite(t) ? UIColor(white: 0.82, alpha: 1) : .white
            t.accessibilityTraits = on ? [.button, .selected] : .button
        }
        dirty = true
    }

    private func onScreen(_ p: SIMD3<Float>) -> CGPoint? {
        let c = pose.turn.act(p - pose.centre), depth = pose.distance - c.z
        guard depth > 1 else { return nil }
        let k = Float(bounds.height) / 2 / tan(Self.halfField) / depth
        return CGPoint(x: bounds.midX + CGFloat(c.x * k), y: bounds.midY - CGFloat(c.y * k))
    }

    /// Seen through the opposite temporal window: names in grey.
    private func isOpposite(_ t: Tag) -> Bool { window3D?.hasSide == true && t.site?.side != nil && t.site?.side != probeSide }

    /// A place for a name: 3 points of the artery × 4 distances × 8 directions.
    private struct Spot { let place: Int; let frame: CGRect; let anchor, end: CGPoint; let score: CGFloat }
    private static let directions: [CGVector] = [.init(dx: 1, dy: 0), .init(dx: -1, dy: 0), .init(dx: 0, dy: -1), .init(dx: 0, dy: 1),
                                                 .init(dx: 0.75, dy: -0.7), .init(dx: -0.75, dy: -0.7), .init(dx: 0.75, dy: 0.7), .init(dx: -0.75, dy: 0.7)]
    private static let preference: [CGFloat] = [0, 1, 2, 2, 3, 3, 3, 3]
    private static let distances: [CGFloat] = [9, 20, 34, 50]

    /// Puts each name close to its artery and off the others: first the selected artery, then the side of the probe,
    /// where A1 and the terminal ICA come first because they have the least room.
    private func placeTags() {
        let arteries = tags.map { $0.artery.compactMap(onScreen) }
        var used = [CGRect(x: bounds.width - 60, y: 0, width: 60, height: moved ? 112 : 60)]        // layers and initial view
        let path = CGMutablePath()
        var lines: [(from: CGPoint, to: CGPoint)] = []
        func rank(_ t: Tag) -> Int {
            if t.site == selected { return 0 }
            if isOpposite(t) { return 4 }
            return t.site?.vessel == .aca ? 1 : t.site?.vessel == .icaTerminal ? 2 : 3
        }
        let order = tags.indices.sorted { (rank(tags[$0]), $0) < (rank(tags[$1]), $1) }
        for i in order {
            let t = tags[i], anchors = t.anchors.map(onScreen)
            var best: Spot?, current: Spot?
            for place in 0..<(anchors.count * Self.distances.count * Self.directions.count) {
                let limit = place == t.place ? CGFloat.infinity : best?.score ?? .infinity
                guard let s = spot(place, tag: i, anchors: anchors, arteries: arteries, used: used, lines: lines, below: limit) else { continue }
                if place == t.place { current = s }
                if s.score < best?.score ?? .infinity { best = s }
            }
            if let c = current, let b = best, !moving, c.score < b.score + 16 { best = c }
            if let s = best {
                t.place = s.place
                t.frame = s.frame
                if layers.names {
                    used.append(s.frame)
                    lines.append((s.anchor, s.end))
                    path.move(to: s.anchor)
                    path.addLine(to: s.end)
                    path.addEllipse(in: CGRect(x: s.anchor.x - 1.5, y: s.anchor.y - 1.5, width: 3, height: 3))
                }
            } else if let p = anchors[0] {
                t.center = p
            }
            // Transparent and not hidden, so that VoiceOver still finds the artery.
            t.isShown = layers.names && best != nil
            t.isHidden = best == nil && !(anchors[0].map { bounds.contains($0) } ?? false)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        leaders.path = path
        CATransaction.commit()
    }

    /// nil when the place is outside the view, on another name, or worse than `below`.
    private func spot(_ place: Int, tag: Int, anchors: [CGPoint?], arteries: [[CGPoint]], used: [CGRect],
                      lines: [(from: CGPoint, to: CGPoint)], below: CGFloat) -> Spot? {
        let way = place % Self.directions.count, rest = place / Self.directions.count
        let step = rest % Self.distances.count, which = rest / Self.distances.count
        let d = Self.distances[step]
        var score: CGFloat = (d - Self.distances[0]) * 0.8 + Self.preference[way]
        if which > 0 { score += 4 }
        guard score < below, let a = anchors[which], bounds.contains(a) else { return nil }
        let v = Self.directions[way], size = tags[tag].bounds.size
        var centre = CGPoint(x: a.x + v.dx * d, y: a.y + v.dy * d)
        if v.dx != 0 { centre.x += v.dx > 0 ? size.width / 2 : -size.width / 2 }
        if v.dy != 0 { centre.y += v.dy > 0 ? size.height / 2 : -size.height / 2 }
        let r = CGRect(x: centre.x - size.width / 2, y: centre.y - size.height / 2, width: size.width, height: size.height)
        guard bounds.insetBy(dx: 2, dy: 2).contains(r), !used.contains(where: { $0.intersects(r.insetBy(dx: -4, dy: -1)) }) else { return nil }
        let end = CGPoint(x: min(max(a.x, r.minX), r.maxX), y: min(max(a.y, r.minY), r.maxY))
        let wide = r.insetBy(dx: -4, dy: -3), near = r.insetBy(dx: -2, dy: -1)
        func along(_ from: CGPoint, _ to: CGPoint, _ steps: [CGFloat]) -> [CGPoint] {
            steps.map { CGPoint(x: from.x + (to.x - from.x) * $0, y: from.y + (to.y - from.y) * $0) }
        }
        // Lines that cross, a line over another name (`used` starts with the button), a name over a line.
        let whole = along(a, end, [0, 0.2, 0.4, 0.6, 0.8, 1])
        for l in lines {
            if Self.cross(a, end, l.from, l.to) { score += 25 }
            if along(l.from, l.to, [0, 0.25, 0.5, 0.75, 1]).contains(where: { near.contains($0) }) { score += 25 }
        }
        for u in used.dropFirst() {
            let name = u.insetBy(dx: -2, dy: -1)
            if whole.contains(where: { name.contains($0) }) { score += 25 }
        }
        guard score < below else { return nil }
        let line = along(a, end, [0.35, 0.65, 1])
        var touching = false
        var covered = 0, own = 0, crossed = [false, false, false]
        for (j, points) in arteries.enumerated() {
            for p in points {
                if wide.contains(p) { if j == tag { own += 1 } else { covered += 1 } }
                guard j != tag else { continue }
                if hypot(a.x - p.x, a.y - p.y) < 6 { touching = true }
                if crossed.contains(false) { for k in 0..<3 where hypot(line[k].x - p.x, line[k].y - p.y) < 5 { crossed[k] = true } }
            }
        }
        score += CGFloat(12 * min(4, covered) + 4 * min(4, own) + 14 * crossed.filter { $0 }.count)
        if touching { score += 10 }
        return score < below ? Spot(place: place, frame: r, anchor: a, end: end, score: score) : nil
    }

    private static func cross(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> Bool {
        func turn(_ p: CGPoint, _ q: CGPoint, _ r: CGPoint) -> CGFloat { (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x) }
        return turn(a, b, c) * turn(a, b, d) < 0 && turn(c, d, a) * turn(c, d, b) < 0
    }

    private func choose(_ s: TCCD.Site?) { onSelect(s == selected ? nil : s) }

    // MARK: Camera

    private func fit(_ height: Float) -> Float {
        let aspect = Float(bounds.width / max(1, bounds.height))
        return height / 2 / tan(Self.halfField) / min(1, aspect * 0.92)
    }

    private func aim(animated: Bool) {
        let f = scanFrame()
        if asScreen {
            goal.turn = simd_quatf(simd_float3x3(columns: (f.right, f.up, f.out))).inverse
            goal.centre = f.probe - f.up * f.scan.length * 0.5
            goal.distance = fit(f.scan.length * 1.12)
        } else {
            let flip: SIMD3<Float> = probeSide == .left && (window3D?.hasSide ?? false) ? [-1, 1, 1] : [1, 1, 1]
            let out = simd_normalize(f.scan.viewer * flip), right = simd_normalize(simd_cross([0, 1, 0], out))
            goal.turn = simd_quatf(simd_float3x3(columns: (right, simd_cross(out, right), out))).inverse
            goal.centre = f.scan.centre * flip
            goal.distance = fit(f.scan.height)
        }
        if animated && !UIAccessibility.isReduceMotionEnabled { moving = true } else { pose = goal; moving = false }
        dirty = true
        // Not at once: this runs while SwiftUI is updating.
        if moved { moved = false; DispatchQueue.main.async { [weak self] in self?.onMoved(false) } }
    }

    private func tick(_ time: CFTimeInterval) {
        let dt = lastTime == 0 ? 0 : Float(min(0.05, time - lastTime))
        lastTime = time
        guard window3D != nil, bounds.height > 0 else { return }
        if moving {
            let k = 1 - exp(-dt * 7)
            pose.turn = simd_slerp(pose.turn, goal.turn, k)
            pose.centre += (goal.centre - pose.centre) * k
            pose.distance += (goal.distance - pose.distance) * k
            let left = abs(1 - abs(simd_dot(pose.turn.vector, goal.turn.vector)))
            if left < 0.000_01 && simd_distance(pose.centre, goal.centre) < 0.05 && abs(pose.distance - goal.distance) < 0.2 { pose = goal; moving = false }
            dirty = true
        }
        if !UIAccessibility.isReduceMotionEnabled { clock += dt; moveDots() }
        guard dirty else { return }
        dirty = false
        world.simdOrientation = pose.turn
        world.simdPosition = -pose.turn.act(pose.centre)
        camera.simdPosition = [0, 0, pose.distance]
        for c in cutMaterials { c.material.setValue(NSNumber(value: asScreen ? c.offset - pose.distance : 0), forKey: "cutZ") }
        placeTags()
    }

    // MARK: Fingers

    /// One finger turns the model. Two fingers hold it: they move it, zoom it and tilt it at the same time.
    private func addGestures() {
        turn.addTarget(self, action: #selector(turned(_:)))
        turn.maximumNumberOfTouches = 1
        let slide = UIPanGestureRecognizer(target: self, action: #selector(slid(_:)))
        slide.minimumNumberOfTouches = 2; slide.maximumNumberOfTouches = 2
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))
        let tilt = UIRotationGestureRecognizer(target: self, action: #selector(tilted(_:)))
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
        for g in [turn, slide, pinch, tilt, tap] { g.delegate = self; addGestureRecognizer(g) }
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        // Also while the first finger is turning: the second one can still land.
        g.view === self && other.view === self && !(g is UITapGestureRecognizer) && !(other is UITapGestureRecognizer)
    }
    /// A finger on the model turns it instead of scrolling the page.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        g is UIPanGestureRecognizer && other is UIPanGestureRecognizer && other.view is UIScrollView
    }

    /// The fingers take over from the animation. With the second finger down, the first one no longer turns the model.
    private func hold(_ g: UIGestureRecognizer, twoFingers: Bool) -> Bool {
        if twoFingers && g.state == .began && (turn.state == .began || turn.state == .changed) { turn.isEnabled = false; turn.isEnabled = true }
        guard g.state == .began || g.state == .changed else { return false }
        moving = false; dirty = true
        if !moved { moved = true; onMoved(true) }
        return true
    }

    /// From the centre of the view to a point of the screen, in mm on the plane through the centre of the model.
    private func offset(_ at: CGPoint) -> SIMD3<Float> {
        let mm = 2 * pose.distance * tan(Self.halfField) / Float(max(1, bounds.height))
        return [Float(at.x - bounds.midX) * mm, Float(bounds.midY - at.y) * mm, 0]
    }

    /// Changes the pose, with the point of the model under the fingers still under them at the end.
    private func change(from: CGPoint, to: CGPoint, _ edit: () -> Void) {
        let held = pose.centre + pose.turn.inverse.act(offset(from))
        edit()
        let centre = held - pose.turn.inverse.act(offset(to))
        // The model cannot be moved out of the picture.
        let away = centre - goal.centre, far = simd_length(away), limit: Float = 110
        pose.centre = far > limit ? goal.centre + away * (limit / far) : centre
    }

    @objc private func turned(_ g: UIPanGestureRecognizer) {
        guard hold(g, twoFingers: false) else { return }
        let t = g.translation(in: self)
        g.setTranslation(.zero, in: self)
        let s: Float = 0.0075
        pose.turn = simd_normalize(simd_quatf(angle: Float(t.x) * s, axis: [0, 1, 0]) * simd_quatf(angle: Float(t.y) * s, axis: [1, 0, 0]) * pose.turn)
        if asScreen { asScreen = false; onLeaveScreen() }       // keeps the pose: only the cut goes away
    }

    @objc private func slid(_ g: UIPanGestureRecognizer) {
        guard hold(g, twoFingers: true) else { return }
        let t = g.translation(in: self), at = g.location(in: self)
        g.setTranslation(.zero, in: self)
        if g.state == .began { return }         // the way made by the first finger alone is not a movement of the two
        change(from: CGPoint(x: at.x - t.x, y: at.y - t.y), to: at) {}
    }

    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
        guard hold(g, twoFingers: true), g.numberOfTouches == 2 else { return }
        let at = g.location(in: self), scale = Float(max(0.1, g.scale))
        g.scale = 1
        change(from: at, to: at) { pose.distance = max(90, min(1400, pose.distance / scale)) }
    }

    @objc private func tilted(_ g: UIRotationGestureRecognizer) {
        // On the plane of the scan the orientation is the one of the screen.
        guard !asScreen, hold(g, twoFingers: true), g.numberOfTouches == 2 else { return }
        let at = g.location(in: self), angle = -Float(g.rotation)
        g.rotation = 0
        change(from: at, to: at) { pose.turn = simd_normalize(simd_quatf(angle: angle, axis: [0, 0, 1]) * pose.turn) }
    }

    @objc private func tapped(_ g: UITapGestureRecognizer) {
        let at = g.location(in: self)
        var best: CGFloat = 30, hit: TCCD.Site?
        for s in activeSites() {
            for l in lines(s) {
                for p in l {
                    guard let q = onScreen(p) else { continue }
                    let d = hypot(q.x - at.x, q.y - at.y)
                    if d < best { best = d; hit = s }
                }
            }
        }
        if hit == nil { onSelect(nil) } else { choose(hit) }
    }
}
