import RealityKit
import SwiftUI

/// Pantalla completa que acompaña el escaneo de principio a fin.
struct EscaneoView: View {
    @State private var sesion: SesionEscaneo
    @State private var confirmarSalida = false
    private let alCerrar: (Escaneo?) -> Void

    init(almacen: Almacen, pendiente: Escaneo?, alCerrar: @escaping (Escaneo?) -> Void) {
        _sesion = State(initialValue: SesionEscaneo(almacen: almacen, pendiente: pendiente))
        self.alCerrar = alCerrar
    }

    var body: some View {
        Group {
            switch sesion.fase {
            case .preparando:
                ProgressView()
            case .capturando(let captura):
                CapturaView(sesion: sesion, captura: captura) { confirmarSalida = true }
            case .procesando:
                procesando
            case .listo(let escaneo):
                Color.clear.onAppear { alCerrar(escaneo) }
            case .fallo(let mensaje):
                fallo(mensaje)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await sesion.iniciar() }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .confirmationDialog("¿Descartar este escaneo?", isPresented: $confirmarSalida, titleVisibility: .visible) {
            Button("Descartar fotos", role: .destructive) {
                sesion.descartar()
                alCerrar(nil)
            }
            Button("Seguir escaneando", role: .cancel) {}
        }
    }

    private var procesando: some View {
        VStack(spacing: 20) {
            Spacer()
            Text(sesion.progreso, format: .percent.precision(.fractionLength(0)))
                .font(.system(size: 64, weight: .semibold))
                .monospacedDigit()
            ProgressView(value: sesion.progreso)
            Text("Creando el modelo")
                .font(.headline)
            Text("Tarda unos minutos. Deja la app abierta: si sales, el proceso puede detenerse.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button("Procesar después") {
                sesion.dejarPendiente()
                alCerrar(nil)
            }
            .buttonStyle(BotonAncho(principal: false))
        }
        .padding(24)
    }

    private func fallo(_ mensaje: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            ContentUnavailableView("Algo salió mal", systemImage: "exclamationmark.triangle", description: Text(mensaje))
            Spacer()
            if sesion.puedeReintentar {
                Button("Intentar crear el modelo") { Task { await sesion.procesar() } }
                    .buttonStyle(BotonAncho())
            }
            Button("Cerrar") {
                sesion.dejarPendiente()
                alCerrar(nil)
            }
            .buttonStyle(BotonAncho(principal: false))
        }
        .padding(24)
    }
}
