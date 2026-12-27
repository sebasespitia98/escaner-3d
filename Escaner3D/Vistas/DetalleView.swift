import QuickLook
import SwiftUI

struct DetalleView: View {
    let escaneo: Escaneo
    @State private var enAR: URL?

    var body: some View {
        VisorModelo(url: escaneo.modelo)
            .ignoresSafeArea(edges: .horizontal)
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    Button("Ver en AR") { enAR = escaneo.modelo }
                        .buttonStyle(BotonAncho(principal: false))
                    ShareLink(item: escaneo.modelo) { Text("Exportar") }
                        .buttonStyle(BotonAncho())
                }
                .padding()
                .background(.bar)
            }
            .navigationTitle(Text(escaneo.fecha, format: .dateTime.day().month().hour().minute()))
            .navigationBarTitleDisplayMode(.inline)
            .quickLookPreview($enAR)
    }
}
