import SwiftUI

struct InicioView: View {
    private enum Apertura: Identifiable {
        case nuevo
        case pendiente(Escaneo)

        var id: String {
            switch self {
            case .nuevo: "nuevo"
            case .pendiente(let escaneo): escaneo.id.uuidString
            }
        }

        var escaneo: Escaneo? {
            if case .pendiente(let escaneo) = self { escaneo } else { nil }
        }
    }

    @Environment(Almacen.self) private var almacen
    @State private var apertura: Apertura?
    @State private var ruta: [Escaneo] = []
    @State private var porEliminar: Escaneo?

    var body: some View {
        NavigationStack(path: $ruta) {
            contenido
                .navigationTitle("Escáner 3D")
                .navigationDestination(for: Escaneo.self) { DetalleView(escaneo: $0) }
                .safeAreaInset(edge: .bottom) { barraInferior }
        }
        .fullScreenCover(item: $apertura) { apertura in
            EscaneoView(almacen: almacen, pendiente: apertura.escaneo) { terminado in
                self.apertura = nil
                if let terminado { ruta = [terminado] }
            }
        }
        .confirmationDialog(
            "¿Eliminar este escaneo?",
            isPresented: Binding(get: { porEliminar != nil }, set: { if !$0 { porEliminar = nil } }),
            titleVisibility: .visible,
            presenting: porEliminar
        ) { escaneo in
            Button("Eliminar fotos y modelo", role: .destructive) { almacen.eliminar(escaneo) }
        } message: { _ in
            Text("No se puede deshacer.")
        }
    }

    @ViewBuilder
    private var contenido: some View {
        if almacen.escaneos.isEmpty {
            ContentUnavailableView(
                "Aún no hay escaneos",
                systemImage: "cube.transparent",
                description: Text("Pon el objeto en una superficie despejada, con buena luz y espacio para caminar a su alrededor.")
            )
        } else {
            List(almacen.escaneos) { escaneo in
                fila(escaneo)
                    .swipeActions {
                        Button("Eliminar", systemImage: "trash") { porEliminar = escaneo }
                            .tint(.red)
                    }
            }
        }
    }

    @ViewBuilder
    private func fila(_ escaneo: Escaneo) -> some View {
        if escaneo.tieneModelo {
            NavigationLink(value: escaneo) {
                etiqueta(escaneo, icono: "cube.fill", detalle: "Modelo listo")
            }
        } else {
            Button { apertura = .pendiente(escaneo) } label: {
                etiqueta(escaneo, icono: "photo.stack", detalle: "Sin procesar. Toca para crear el modelo")
            }
            .foregroundStyle(.primary)
            .disabled(!SesionEscaneo.compatible)
        }
    }

    private func etiqueta(_ escaneo: Escaneo, icono: String, detalle: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(escaneo.fecha, format: .dateTime.day().month(.wide).hour().minute())
                Text(detalle).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: icono).foregroundStyle(.tint)
        }
        .padding(.vertical, 4)
    }

    private var barraInferior: some View {
        VStack(spacing: 8) {
            if !SesionEscaneo.compatible {
                Text("Este dispositivo no permite escanear: hace falta un iPhone Pro con LiDAR.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Button("Nuevo escaneo") { apertura = .nuevo }
                .buttonStyle(BotonAncho())
                .disabled(!SesionEscaneo.compatible)
        }
        .padding()
        .background(.bar)
    }
}
