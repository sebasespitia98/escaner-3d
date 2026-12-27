import SwiftUI

/// Botón ancho con respuesta inmediata al toque.
struct BotonAncho: ButtonStyle {
    var principal = true
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(principal ? AnyShapeStyle(Color(.systemBackground)) : AnyShapeStyle(.primary))
            .background(
                principal ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary),
                in: .rect(cornerRadius: 14)
            )
            .opacity(activo ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
