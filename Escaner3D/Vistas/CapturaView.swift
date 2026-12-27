import RealityKit
import SwiftUI

struct CapturaView: View {
    let sesion: SesionEscaneo
    let captura: ObjectCaptureSession
    let alSalir: () -> Void

    var body: some View {
        ZStack {
            ObjectCaptureView(session: captura)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                barraSuperior
                Spacer()
                controles
            }
            .padding()
        }
        .environment(\.colorScheme, .dark)
        .animation(.easeOut(duration: 0.2), value: sesion.vueltaCompleta)
        .sensoryFeedback(.success, trigger: sesion.vueltaCompleta) { _, completa in completa }
    }

    private var barraSuperior: some View {
        HStack {
            Button(action: alSalir) {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: .circle)
            }
            .accessibilityLabel("Salir del escaneo")
            Spacer()
            if capturando {
                Text("\(captura.numberOfShotsTaken) fotos, vuelta \(sesion.vueltas)")
                    .font(.subheadline.weight(.medium))
                    .monospacedDigit()
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(.ultraThinMaterial, in: .capsule)
            }
        }
        .foregroundStyle(.white)
    }

    @ViewBuilder
    private var controles: some View {
        if sesion.vueltaCompleta && capturando {
            panelVuelta
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            VStack(spacing: 12) {
                Text(mensaje)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: .rect(cornerRadius: 14))
                    .foregroundStyle(.white)
                botones
            }
        }
    }

    @ViewBuilder
    private var botones: some View {
        switch sesion.estado {
        case .ready:
            Button("Encuadrar objeto") { sesion.encuadrar(captura) }
                .buttonStyle(BotonAncho())
        case .detecting:
            HStack(spacing: 12) {
                Button("Repetir") { captura.resetDetection() }
                    .buttonStyle(BotonAncho(principal: false))
                    .foregroundStyle(.white)
                Button("Capturar") { captura.startCapturing() }
                    .buttonStyle(BotonAncho())
            }
        case .capturing where captura.numberOfShotsTaken >= SesionEscaneo.minimoFotos:
            Button("Terminar aquí") { captura.finish() }
                .buttonStyle(BotonAncho(principal: false))
                .foregroundStyle(.white)
        case .finishing:
            ProgressView()
        default:
            EmptyView()
        }
    }

    private var panelVuelta: some View {
        VStack(spacing: 12) {
            Text(sesion.vueltas < 3 ? "Vuelta completa. Otra a distinta altura mejora el modelo." : "Ya tienes suficientes vueltas.")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
            Button("Crear modelo") { captura.finish() }
                .buttonStyle(BotonAncho())
            HStack(spacing: 12) {
                Button("Otra altura") { sesion.nuevaVuelta(captura, volteando: false) }
                    .buttonStyle(BotonAncho(principal: false))
                if !sesion.avisos.contains(.objectNotFlippable) {
                    Button("Voltear objeto") { sesion.nuevaVuelta(captura, volteando: true) }
                        .buttonStyle(BotonAncho(principal: false))
                }
            }
            .foregroundStyle(.white)
        }
        .padding(16)
        .background(.regularMaterial, in: .rect(cornerRadius: 24))
    }

    private var capturando: Bool {
        if case .capturing = sesion.estado { true } else { false }
    }

    private var mensaje: String {
        if let aviso = mensajeAviso { return aviso }
        switch sesion.estado {
        case .initializing: return "Preparando la cámara"
        case .ready:
            return sesion.encuadreFallido
                ? "No encontré el objeto. Acércate y céntralo otra vez"
                : "Pon el objeto en el centro de la pantalla"
        case .detecting: return "Ajusta la caja para que cubra todo el objeto"
        case .capturing: return "Camina despacio alrededor del objeto"
        case .finishing: return "Guardando las fotos"
        default: return "Un momento"
        }
    }

    /// Solo el aviso más urgente, para no saturar la pantalla.
    private var mensajeAviso: String? {
        let avisos = sesion.avisos
        if avisos.contains(.environmentTooDark) { return "Está muy oscuro. Enciende más luz" }
        if avisos.contains(.movingTooFast) { return "Muévete más despacio" }
        if avisos.contains(.outOfFieldOfView) { return "Vuelve a apuntar al objeto" }
        if avisos.contains(.objectTooClose) { return "Aléjate un poco" }
        if avisos.contains(.objectTooFar) { return "Acércate un poco" }
        if avisos.contains(.environmentLowLight) { return "Con más luz saldrá mejor" }
        return nil
    }
}
