import SwiftUI

@main
struct RegueroApp: App {
    @State private var almacen: AlmacenInformes

    init() {
        Barras.configurar()
        _almacen = State(initialValue: AlmacenInformes(motor: FabricaMotor.crear()))
    }

    var body: some Scene {
        WindowGroup {
            RaizVista()
                .environment(almacen)
                .tint(Color.tinte)
        }
    }
}
