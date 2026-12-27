import SceneKit
import SwiftUI

/// Visor para girar y acercar el modelo con los dedos.
struct VisorModelo: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> SCNView {
        let vista = SCNView()
        vista.backgroundColor = .secondarySystemBackground
        vista.allowsCameraControl = true
        vista.autoenablesDefaultLighting = true
        vista.antialiasingMode = .multisampling4X
        vista.scene = try? SCNScene(url: url)
        return vista
    }

    func updateUIView(_ vista: SCNView, context: Context) {}
}
