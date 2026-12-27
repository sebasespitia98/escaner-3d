import AVFoundation
import Observation
import RealityKit
import SwiftUI

/// Lleva un escaneo desde la cámara hasta el modelo terminado.
@MainActor
@Observable
final class SesionEscaneo {
    enum Fase {
        case preparando
        case capturando(ObjectCaptureSession)
        case procesando
        case listo(Escaneo)
        case fallo(String)
    }

    /// Con menos fotos la reconstrucción suele fallar.
    static let minimoFotos = 20

    static var compatible: Bool {
        ObjectCaptureSession.isSupported && PhotogrammetrySession.isSupported
    }

    private(set) var fase: Fase = .preparando
    private(set) var estado: ObjectCaptureSession.CaptureState = .initializing
    private(set) var avisos: Set<ObjectCaptureSession.Feedback> = []
    private(set) var vueltaCompleta = false
    private(set) var vueltas = 1
    private(set) var progreso = 0.0
    private(set) var encuadreFallido = false

    private let almacen: Almacen
    private var escaneo: Escaneo?
    private var fotogrametria: PhotogrammetrySession?
    private var tareas: [Task<Void, Never>] = []

    /// Pasa un escaneo pendiente para procesar sus fotos sin volver a capturar.
    init(almacen: Almacen, pendiente: Escaneo? = nil) {
        self.almacen = almacen
        self.escaneo = pendiente
    }

    var puedeReintentar: Bool { escaneo != nil }

    func iniciar() async {
        guard case .preparando = fase else { return }
        if escaneo != nil {
            await procesar()
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            fase = .fallo("Falta el permiso de la cámara. Actívalo en Ajustes, dentro de Escáner 3D.")
            return
        }
        do {
            let nuevo = try almacen.crear()
            escaneo = nuevo
            var configuracion = ObjectCaptureSession.Configuration()
            configuracion.checkpointDirectory = nuevo.puntos

            let captura = ObjectCaptureSession()
            captura.start(imagesDirectory: nuevo.imagenes, configuration: configuracion)
            escuchar(captura)
            fase = .capturando(captura)
        } catch {
            fase = .fallo("No se pudo crear la carpeta del escaneo: \(error.localizedDescription)")
        }
    }

    // MARK: Acciones durante la captura

    func encuadrar(_ captura: ObjectCaptureSession) {
        encuadreFallido = !captura.startDetecting()
    }

    func nuevaVuelta(_ captura: ObjectCaptureSession, volteando: Bool) {
        vueltaCompleta = false
        vueltas += 1
        if volteando {
            captura.beginNewScanPassAfterFlip()
        } else {
            captura.beginNewScanPass()
        }
    }

    func descartar() {
        detenerEscucha()
        if case .capturando(let captura) = fase { captura.cancel() }
        fotogrametria?.cancel()
        fotogrametria = nil
        if let escaneo, !escaneo.tieneModelo { almacen.eliminar(escaneo) }
        escaneo = nil
    }

    /// Cierra sin borrar: las fotos quedan guardadas para procesarlas después.
    func dejarPendiente() {
        detenerEscucha()
        fotogrametria?.cancel()
        fotogrametria = nil
        almacen.recargar()
    }

    // MARK: Reconstrucción

    func procesar() async {
        guard let escaneo else { return }
        progreso = 0
        fase = .procesando

        do {
            var configuracion = PhotogrammetrySession.Configuration()
            configuracion.checkpointDirectory = escaneo.puntos
            let sesion = try PhotogrammetrySession(input: escaneo.imagenes, configuration: configuracion)
            fotogrametria = sesion
            try sesion.process(requests: [.modelFile(url: escaneo.modelo)])

            // La secuencia no termina sola: se sale al completar, fallar o cancelar.
            salidas: for try await salida in sesion.outputs {
                switch salida {
                case .requestProgress(_, let fraccion):
                    progreso = max(progreso, fraccion)
                case .requestError(_, let error):
                    throw error
                case .processingComplete:
                    break salidas
                case .processingCancelled:
                    fotogrametria = nil
                    return
                default:
                    break
                }
            }
            fotogrametria = nil

            guard escaneo.tieneModelo else {
                fase = .fallo("El iPhone terminó, pero no generó el modelo. Prueba con más fotos y mejor luz.")
                return
            }
            try? FileManager.default.removeItem(at: escaneo.puntos)
            almacen.recargar()
            fase = .listo(escaneo)
        } catch {
            fotogrametria = nil
            almacen.recargar()
            fase = .fallo("No se pudo crear el modelo: \(error.localizedDescription)")
        }
    }

    // MARK: Eventos de la captura

    private func escuchar(_ captura: ObjectCaptureSession) {
        tareas.append(Task { [weak self] in
            for await nuevo in captura.stateUpdates { self?.cambio(a: nuevo) }
        })
        tareas.append(Task { [weak self] in
            for await nuevos in captura.feedbackUpdates { self?.avisos = nuevos }
        })
        tareas.append(Task { [weak self] in
            for await completa in captura.userCompletedScanPassUpdates where completa {
                self?.vueltaCompleta = true
            }
        })
    }

    private func detenerEscucha() {
        tareas.forEach { $0.cancel() }
        tareas.removeAll()
    }

    private func cambio(a nuevo: ObjectCaptureSession.CaptureState) {
        estado = nuevo
        switch nuevo {
        case .completed:
            detenerEscucha()
            // Cambiar de fase suelta la cámara y su memoria antes de reconstruir.
            Task { await procesar() }
        case .failed(let error):
            detenerEscucha()
            fase = .fallo("La captura se detuvo: \(error.localizedDescription)")
        default:
            break
        }
    }
}
