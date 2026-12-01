import SwiftUI
import ARKit
import SceneKit
import UIKit
import simd
import AudioToolbox

struct SpatialTerminalView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var command = 0
    @State private var action = "PLACE"
    @State private var held = false
    @State private var status = "MOVE PHONE SLOWLY"

    var body: some View {
        ZStack {
            TerminalARView(command: command, action: action, status: $status, held: $held)
                .ignoresSafeArea()
            VStack {
                HStack {
                    Button("EXIT") { dismiss() }
                    Spacer()
                    Text("ECHO LAB // AR")
                }
                Spacer()
                Text(status)
                    .font(.system(.caption, design: .monospaced))
                    .padding(10)
                    .background(.black.opacity(0.8))
                Button("PLACE / RESET PANEL") { action = "PLACE"; command += 1 }
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(Color.cyan)
                    .foregroundColor(.black)
                    .cornerRadius(8)
                Button { action = held ? "RELEASE" : "GRAB"; command += 1 } label: {
                    Text(held ? "RELEASE" : "GRAB")
                        .frame(maxWidth: .infinity)
                        .padding(16)
                        .background(Color.cyan)
                        .foregroundColor(.black)
                        .cornerRadius(8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                HStack {
                    Button("SAVE WORLD") { action = "SAVE"; command += 1 }
                    Button("RESTORE WORLD") { action = "RESTORE"; command += 1 }
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
            }
            .font(.system(.headline, design: .monospaced))
            .foregroundColor(.cyan)
            .padding(24)
        }
    }
}

struct TerminalARView: UIViewRepresentable {
    let command: Int
    let action: String
    @Binding var status: String
    @Binding var held: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> ARSCNView {
        let view = ARSCNView(frame: .zero)
        view.scene = SCNScene()
        view.session.delegate = context.coordinator
        context.coordinator.view = view
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap(_:))))
        if ARWorldTrackingConfiguration.isSupported {
            let config = ARWorldTrackingConfiguration()
            config.worldAlignment = .gravity
            view.session.run(config)
        } else {
            DispatchQueue.main.async { status = "AR NOT SUPPORTED" }
        }
        return view
    }

    func updateUIView(_ view: ARSCNView, context: Context) {
        let c = context.coordinator
        c.parent = self
        guard command != c.lastCommand else { return }
        c.lastCommand = command
        if action == "SAVE" { c.save(); return }
        if action == "RESTORE" { c.restore(); return }
        guard !c.restoring else { return }
        guard let frame = view.session.currentFrame,
              case .normal = frame.camera.trackingState else {
            DispatchQueue.main.async { status = "TRACKING NOT READY - TRY AGAIN" }
            return
        }
        if action == "GRAB" || action == "RELEASE" {
            guard let panel = c.panel, let camera = view.pointOfView else { return }
            panel.removeFromParentNode()
            if action == "GRAB" {
                camera.addChildNode(panel)
                panel.simdTransform = matrix_identity_float4x4
                panel.position = SCNVector3(0, 0, -1)
            } else {
                view.scene.rootNode.addChildNode(panel)
                panel.simdWorldTransform = Self.uprightTransform(camera: camera.simdWorldTransform)
            }
            DispatchQueue.main.async { held = action == "GRAB"; status = action == "GRAB" ? "FOLLOW MODE" : "WORLD LOCK" }
            return
        }
        c.panel?.removeFromParentNode()
        let panel = SCNNode(geometry: Self.panelGeometry(count: 0))
        panel.simdTransform = Self.uprightTransform(camera: frame.camera.transform)
        c.count = 0
        c.active = false
        view.scene.rootNode.addChildNode(panel)
        c.panel = panel
        DispatchQueue.main.async { held = false; status = "PANEL PLACED // WORLD LOCK" }
    }

    static func dismantleUIView(_ view: ARSCNView, coordinator: Coordinator) {
        view.session.pause()
        view.session.delegate = nil
    }

    static func uprightTransform(camera: simd_float4x4) -> simd_float4x4 {
        let z = camera.columns.2
        let flat = SIMD3<Float>(z.x, 0, z.z)
        let forward = simd_length(flat) > 0.001 ? simd_normalize(flat) : SIMD3<Float>(0, 0, 1)
        let up = SIMD3<Float>(0, 1, 0)
        let right = simd_cross(up, forward)
        let p = camera.columns.3 - SIMD4<Float>(z.x, z.y, z.z, 0)
        return simd_float4x4(columns: (SIMD4<Float>(right.x, right.y, right.z, 0), SIMD4<Float>(0, 1, 0, 0), SIMD4<Float>(forward.x, forward.y, forward.z, 0), p))
    }

    static func panelGeometry(count: Int, active: Bool = false) -> SCNPlane {
        let plane = SCNPlane(width: 0.52, height: 0.30)
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1040, height: 600)).image { ctx in
            let rect = CGRect(x: 0, y: 0, width: 1040, height: 600)
            UIColor(red: 0.025, green: 0.08, blue: 0.11, alpha: 1).setFill()
            ctx.fill(rect)
            (active ? UIColor.green : UIColor.cyan).setStroke()
            let border = UIBezierPath(rect: rect.insetBy(dx: 12, dy: 12))
            border.lineWidth = 5
            border.stroke()
            func draw(_ text: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UIColor) {
                (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: size, weight: .medium),
                    .foregroundColor: color
                ])
            }
            draw("ECHO POINT // EP-0001", 44, 48, 48, .cyan)
            draw(active ? "SYSTEM ACTIVE" : "SYSTEM STANDBY", 44, 150, 60, active ? .green : .white)
            draw("EVENTS // \(count)", 44, 265, 44, .white)
            for (i, label) in ["ACTIVATE", "SIGNAL", "RESET"].enumerated() {
                let x = CGFloat(44 + i * 324)
                (active && i == 0 ? UIColor.green : UIColor.cyan).setFill()
                UIBezierPath(roundedRect: CGRect(x: x, y: 400, width: 304, height: 145), cornerRadius: 16).fill()
                draw(label, x + 20, 450, 38, .black)
            }
        }
        let material = SCNMaterial()
        material.diffuse.contents = image
        material.lightingModel = .constant
        material.isDoubleSided = true
        plane.materials = [material]
        return plane
    }

    final class Coordinator: NSObject, ARSessionDelegate {
        var parent: TerminalARView
        var lastCommand = 0
        var panel: SCNNode?
        weak var view: ARSCNView?
        var count = 0
        var active = false
        var restoring = false
        var saving = false
        var pendingAnchor: ARAnchor?
        static let anchorName = "echo-terminal"
        struct SavedWorld: Codable {
            let map: Data
            let count: Int
            var active: Bool? = nil
        }
        var saveURL: URL {
            FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("echo-world.json")
        }
        func report(_ message: String) {
            DispatchQueue.main.async { self.parent.status = message }
        }
        func save() {
            guard !saving, !restoring, let view = view, let panel = panel, !parent.held,
                  let frame = view.session.currentFrame,
                  case .normal = frame.camera.trackingState else {
                report("PLACE / RELEASE PANEL FIRST"); return
            }
            guard frame.worldMappingStatus == .mapped || frame.worldMappingStatus == .extending else {
                report("SCAN ROOM MORE BEFORE SAVE"); return
            }
            saving = true
            let transform = panel.simdWorldTransform
            let savedCount = count
            let savedActive = active
            report("SAVING WORLD...")
            view.session.getCurrentWorldMap { map, error in
                DispatchQueue.main.async {
                    defer { self.saving = false }
                    guard let map = map else { self.report(error?.localizedDescription ?? "MAP SAVE FAILED"); return }
                    do {
                        map.anchors = map.anchors.filter { $0.name != Self.anchorName }
                        map.anchors.append(ARAnchor(name: Self.anchorName, transform: transform))
                        let data = try NSKeyedArchiver.archivedData(withRootObject: map, requiringSecureCoding: true)
                        let payload = try JSONEncoder().encode(SavedWorld(map: data, count: savedCount, active: savedActive))
                        try payload.write(to: self.saveURL, options: [.atomic, .completeFileProtection])
                        self.report("WORLD SAVED // SAFE TO EXIT")
                    } catch { self.report("SAVE FAILED: " + error.localizedDescription) }
                }
            }
        }
        func restore() {
            guard !saving, let view = view else { return }
            do {
                let payload = try JSONDecoder().decode(SavedWorld.self, from: Data(contentsOf: saveURL))
                guard let map = try NSKeyedUnarchiver.unarchivedObject(ofClass: ARWorldMap.self, from: payload.map),
                      let anchor = map.anchors.first(where: { $0.name == Self.anchorName }) else {
                    report("INVALID SAVED WORLD"); return
                }
                panel?.removeFromParentNode()
                panel = nil
                count = payload.count
                active = payload.active ?? false
                pendingAnchor = anchor
                restoring = true
                let config = ARWorldTrackingConfiguration()
                config.worldAlignment = .gravity
                config.initialWorldMap = map
                view.session.run(config, options: [.resetTracking, .removeExistingAnchors])
                DispatchQueue.main.async { self.parent.held = false; self.parent.status = "RELOCALIZING // SCAN ORIGINAL ROOM" }
            } catch { report("RESTORE FAILED: " + error.localizedDescription) }
        }
        @objc func tap(_ gesture: UITapGestureRecognizer) {
            guard let view = view, let panel = panel,
                  let hit = view.hitTest(gesture.location(in: view), options: nil).first(where: { $0.node === panel }) else { return }
            let uv = hit.textureCoordinates(withMappingChannel: 0)
            let x = uv.x * 1040
            let y = (1 - uv.y) * 600
            guard y >= 400, y <= 545 else { return }
            switch x {
            case 44...348:
                active = true
                count += 1
                report("TERMINAL ACTIVATED")
            case 368...672:
                count += 1
                AudioServicesPlaySystemSound(1057)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                report("SIGNAL SENT")
            case 692...996:
                active = false
                count = 0
                report("TERMINAL RESET")
            default: return
            }
            panel.geometry = TerminalARView.panelGeometry(count: count, active: active)
        }
        init(_ parent: TerminalARView) { self.parent = parent }
        func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
            let message: String
            switch camera.trackingState {
            case .normal: message = "TRACKING READY"
            case .limited: message = "LIMITED TRACKING - MOVE SLOWLY"
            case .notAvailable: message = "TRACKING UNAVAILABLE"
            }
            DispatchQueue.main.async {
                if self.restoring {
                    if message == "TRACKING READY", let anchor = self.pendingAnchor, let view = self.view {
                        let node = SCNNode(geometry: TerminalARView.panelGeometry(count: self.count, active: self.active))
                        node.simdTransform = anchor.transform
                        view.scene.rootNode.addChildNode(node)
                        self.panel = node
                        self.pendingAnchor = nil
                        self.restoring = false
                        self.parent.status = "WORLD RESTORED"
                    } else {
                        self.parent.status = "RELOCALIZING // SCAN ORIGINAL ROOM"
                    }
                    return
                }
                if self.saving { return }
                self.parent.status = self.panel != nil && message == "TRACKING READY" ? "PANEL PLACED // WORLD LOCK" : message
            }
        }
        func session(_ session: ARSession, didFailWithError error: Error) {
            DispatchQueue.main.async { self.parent.status = error.localizedDescription }
        }
    }
}
