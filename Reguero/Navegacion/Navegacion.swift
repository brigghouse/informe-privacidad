import SwiftUI
import UniformTypeIdentifiers

enum Pestana: Hashable {
    case resumen, apps, dominios, sensores
}

/// Pestaña elegida; la comparten las pantallas que saltan de una a otra («Ver todas las apps»).
@MainActor
@Observable
final class Navegacion {
    var pestana: Pestana = .resumen
}

extension View {
    /// Destinos comunes a las cuatro pestañas: ficha de app y ficha de dominio.
    func destinos(_ informe: InformeVista) -> some View {
        navigationDestination(for: RutaApp.self) { ruta in
            FichaAppVista(informe: informe, idApp: ruta.id)
        }
        .navigationDestination(for: RutaDominio.self) { ruta in
            FichaDominioVista(informe: informe, registrable: ruta.registrable)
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
