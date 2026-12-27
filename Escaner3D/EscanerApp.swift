import SwiftUI

@main
struct EscanerApp: App {
    @State private var almacen = Almacen()

    var body: some Scene {
        WindowGroup {
            InicioView()
                .environment(almacen)
        }
    }
}
