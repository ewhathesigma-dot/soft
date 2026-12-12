import SwiftUI
import SceneKit

struct CarView: UIViewRepresentable {
    let model: CarModel

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = model.scene
        view.allowsCameraControl = true
        view.backgroundColor = .black
        view.delegate = model
        view.isPlaying = true
        view.preferredFramesPerSecond = 60
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}

final class CarModel: NSObject, ObservableObject, SCNSceneRendererDelegate {
    let scene = SCNScene()
    private let beamNode = SCNNode()
    private var solver: CarSolver!
    private var lastTime: TimeInterval = 0
    private let gridMap = GridMapLoader()
    @Published var status = "Loading…"

    /// Resource names (without .json) for each car the app can show.
    static let cars: [(label: String, resource: String)] = [
        ("G16", "car_data"),
        ("M4", "car_data_m4"),
    ]
    @Published var selectedLabel = "G16"

    override init() {
        super.init()
        scene.rootNode.addChildNode(beamNode)
        addGround()
        addCamera()
        gridMap.loadPhysicalGridMap(into: scene)
        load(resource: "car_data")
    }

    /// Switch to another car by its resource name.
    func load(resource: String) {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let car = try? JSONDecoder().decode(CarData.self, from: data) else {
            status = "\(resource).json missing or unreadable"
            return
        }
        solver = CarSolver(data: car)
        solver.obstacles = propBoxes()
        lastTime = 0
        selectedLabel = CarModel.cars.first { $0.resource == resource }?.label ?? resource
        status = "\(selectedLabel): \(car.nodes.count) nodes, \(car.beams.count) beams, \(car.substeps) substeps"
    }

    func reset() {
        solver?.reset()
        lastTime = 0
    }

    /// One oriented box per geometry node in the GridMap props, in world space.
    private func propBoxes() -> [OBB] {
        var boxes: [OBB] = []
        func collect(_ node: SCNNode) {
            if node.geometry != nil {
                let t = node.simdWorldTransform
                let c0 = SIMD3<Float>(t.columns.0.x, t.columns.0.y, t.columns.0.z)
                let c1 = SIMD3<Float>(t.columns.1.x, t.columns.1.y, t.columns.1.z)
                let c2 = SIMD3<Float>(t.columns.2.x, t.columns.2.y, t.columns.2.z)
                let s0 = simd_length(c0), s1 = simd_length(c1), s2 = simd_length(c2)
                if s0 > 0 && s1 > 0 && s2 > 0 {
                    let (mn, mx) = node.boundingBox
                    let lc = SIMD3<Float>(Float(mn.x + mx.x) / 2, Float(mn.y + mx.y) / 2, Float(mn.z + mx.z) / 2)
                    let lh = SIMD3<Float>(Float(mx.x - mn.x) / 2, Float(mx.y - mn.y) / 2, Float(mx.z - mn.z) / 2)
                    let origin = SIMD3<Float>(t.columns.3.x, t.columns.3.y, t.columns.3.z)
                    let center = origin + c0 * lc.x + c1 * lc.y + c2 * lc.z
                    boxes.append(OBB(center: center,
                                     axes: [c0 / s0, c1 / s1, c2 / s2],
                                     half: lh * SIMD3<Float>(s0, s1, s2)))
                }
            }
            for child in node.childNodes { collect(child) }
        }
        for obj in gridMap.objects { collect(obj.node) }
        return boxes
    }

    private func addGround() {
        let plane = SCNFloor()
        plane.reflectivity = 0.1
        plane.firstMaterial?.diffuse.contents = UIColor.darkGray
        scene.rootNode.addChildNode(SCNNode(geometry: plane))
    }

    private func addCamera() {
        let cam = SCNCamera()
        cam.zFar = 500
        let node = SCNNode()
        node.camera = cam
        node.position = SCNVector3(0, 2.5, 8)
        node.look(at: SCNVector3(0, 0.8, 0))
        scene.rootNode.addChildNode(node)
    }

    // Called by SceneKit every frame.
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard let solver = solver else { return }
        let dt: Float = lastTime == 0 ? 1.0 / 60.0 : Float(min(time - lastTime, 1.0 / 30.0))
        lastTime = time
        solver.step(dt: dt)
        drawBeams(solver)
    }

    private func drawBeams(_ solver: CarSolver) {
        let pts = solver.pos
        let idx = solver.livingBeamIndices()
        let vertices = pts.map { SCNVector3($0.x, $0.y, $0.z) }
        let source = SCNGeometrySource(vertices: vertices)
        let element = SCNGeometryElement(indices: idx, primitiveType: .line)
        beamNode.geometry = SCNGeometry(sources: [source], elements: [element])
        beamNode.geometry?.firstMaterial?.diffuse.contents = UIColor.systemTeal
    }
}
