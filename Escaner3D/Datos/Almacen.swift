import Foundation
import Observation

/// Un escaneo guardado en su propia carpeta dentro de Documentos/Escaneos.
struct Escaneo: Identifiable, Codable, Hashable {
    let id: UUID
    let nombre: String
    let fecha: Date

    var carpeta: URL { Almacen.raiz.appending(path: id.uuidString, directoryHint: .isDirectory) }
    var imagenes: URL { carpeta.appending(path: "Imagenes", directoryHint: .isDirectory) }
    var puntos: URL { carpeta.appending(path: "Puntos", directoryHint: .isDirectory) }
    var modelo: URL { carpeta.appending(path: "\(nombre).usdz") }
    var tieneModelo: Bool { FileManager.default.fileExists(atPath: modelo.path) }
}

@MainActor
@Observable
final class Almacen {
    nonisolated static let raiz = URL.documentsDirectory.appending(path: "Escaneos", directoryHint: .isDirectory)

    private(set) var escaneos: [Escaneo] = []

    init() { recargar() }

    func recargar() {
        let carpetas = (try? FileManager.default.contentsOfDirectory(
            at: Self.raiz, includingPropertiesForKeys: nil)) ?? []
        escaneos = carpetas
            .compactMap { try? Data(contentsOf: $0.appending(path: "info.json")) }
            .compactMap { try? JSONDecoder().decode(Escaneo.self, from: $0) }
            .sorted { $0.fecha > $1.fecha }
    }

    func crear() throws -> Escaneo {
        let ahora = Date()
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "en_US_POSIX")
        formato.dateFormat = "yyyy-MM-dd HHmmss"
        let escaneo = Escaneo(id: UUID(), nombre: "Escaneo \(formato.string(from: ahora))", fecha: ahora)

        for carpeta in [escaneo.imagenes, escaneo.puntos] {
            try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        }
        try JSONEncoder().encode(escaneo).write(to: escaneo.carpeta.appending(path: "info.json"))
        recargar()
        return escaneo
    }

    func eliminar(_ escaneo: Escaneo) {
        try? FileManager.default.removeItem(at: escaneo.carpeta)
        recargar()
    }
}
