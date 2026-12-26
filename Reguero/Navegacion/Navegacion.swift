import SwiftUI
import UniformTypeIdentifiers

enum Pestana: Hashable {
    case resumen, apps, dominios
}

/// Pestaña elegida; la comparten las pantallas que saltan de una a otra («Ver todas las apps»).
@MainActor
@Observable
final class Navegacion {
    var pestana: Pestana = .resumen
}

extension View {
    /// Destinos comunes a las tres pestañas.
    func destinos(_ informe: InformeVista) -> some View {
        navigationDestination(for: RutaApp.self) { ruta in
            FichaAppVista(informe: informe, idApp: ruta.id).environment(\.nivel, ruta.nivel + 1)
        }
        .navigationDestination(for: RutaDominio.self) { ruta in
            FichaDominioVista(informe: informe, registrable: ruta.registrable).environment(\.nivel, ruta.nivel + 1)
        }
        .navigationDestination(for: RutaSensor.self) { ruta in
            SensorVista(informe: informe, categoria: ruta.categoria)
        }
        .navigationDestination(for: RutaSesiones.self) { ruta in
            SesionesVista(informe: informe, idApp: ruta.app, categoria: ruta.categoria, conEnlace: !ruta.desdeLaApp)
        }
    }

    /// Selector de Archivos para el informe exportado por iOS.
    func importadorDeInformes(mostrar: Binding<Bool>, alElegir: @escaping (URL) -> Void) -> some View {
        fileImporter(
            isPresented: mostrar,
            allowedContentTypes: TiposInforme.admitidos,
            allowsMultipleSelection: false
        ) { resultado in
            if case .success(let direcciones) = resultado, let primera = direcciones.first {
                alElegir(primera)
            }
        }
    }
}

enum TiposInforme {
    /// El tipo propio `.ndjson` y los genéricos con los que Archivos puede presentar el fichero.
    static var admitidos: [UTType] {
        var tipos: [UTType] = [.json, .plainText, .data]
        if let propio = UTType("com.brighouse.reguero.ndjson") {
            tipos.insert(propio, at: 0)
        }
        return tipos
    }
}
