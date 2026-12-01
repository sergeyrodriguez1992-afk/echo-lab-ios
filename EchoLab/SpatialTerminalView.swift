import SwiftUI
import ARKit
import SceneKit
import UIKit
import simd

struct SpatialTerminalView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var command = 0
    @State private var status = "MOVE PHONE SLOWLY"

    var body: some View {
        ZStack {
            TerminalARView(command: command, status: $status)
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
                Button("PLACE / RESET PANEL") { command += 1 }
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(Color.cyan)
                    .foregroundColor(.black)
                    .cornerRadius(8)
            }
            .font(.system(.headline, design: .monospaced))
            .foregroundColor(.cyan)
            .padding(24)
        }
    }
}

struct TerminalARView: UIViewRepresentable {
    let command: Int
    @Binding var status: String

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> ARSCNView {
        let view = ARSCNView(frame: .zero)
        view.scene = SCNScene()
        view.session.delegate = context.coordinator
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
        guard let frame = view.session.currentFrame,
              case .normal = frame.camera.trackingState else {
            DispatchQueue.main.async { status = "TRACKING NOT READY - TRY AGAIN" }
            return
        }
        c.panel?.removeFromParentNode()
        let panel = SCNNode(geometry: Self.panelGeometry())
        var offset = matrix_identity_float4x4
        offset.columns.3.z = -1
        panel.simdTransform = simd_mul(frame.camera.transform, offset)
        view.scene.rootNode.addChildNode(panel)
        c.panel = panel
        DispatchQueue.main.async { status = "PANEL PLACED // WORLD LOCK" }
    }

    static func dismantleUIView(_ view: ARSCNView, coordinator: Coordinator) {
        view.session.pause()
        view.session.delegate = nil
    }

    static func panelGeometry() -> SCNPlane {
        let plane = SCNPlane(width: 0.52, height: 0.30)
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1040, height: 600)).image { ctx in
            let rect = CGRect(x: 0, y: 0, width: 1040, height: 600)
            UIColor(red: 0.025, green: 0.08, blue: 0.11, alpha: 1).setFill()
            ctx.fill(rect)
            UIColor.cyan.setStroke()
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
            draw("SYSTEM ONLINE", 44, 180, 68, .green)
            draw("SPATIAL TERMINAL", 44, 290, 44, .white)
            draw("WORLD TRACKING // ACTIVE", 44, 450, 38, .cyan)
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
        init(_ parent: TerminalARView) { self.parent = parent }
        func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
            let message: String
            switch camera.trackingState {
            case .normal: message = "TRACKING READY"
            case .limited: message = "LIMITED TRACKING - MOVE SLOWLY"
            case .notAvailable: message = "TRACKING UNAVAILABLE"
            }
            DispatchQueue.main.async {
                self.parent.status = self.panel != nil && message == "TRACKING READY" ? "PANEL PLACED // WORLD LOCK" : message
            }
        }
        func session(_ session: ARSession, didFailWithError error: Error) {
            DispatchQueue.main.async { self.parent.status = error.localizedDescription }
        }
    }
}
