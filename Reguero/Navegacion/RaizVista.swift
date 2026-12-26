import SwiftUI

/// Raíz de la app: inicio sin informes o las tres pestañas.
struct RaizVista: View {
    @Environment(AlmacenInformes.self) private var almacen

    var body: some View {
        // La importación es una capa y no una `fullScreenCover`: si se lanza desde una hoja que se
        // está cerrando (Informes) y acaba enseguida, la presentación llega tarde y se quedaba
        // una pantalla en blanco para siempre.
        ZStack {
            contenido
                .accessibilityHidden(almacen.importacion != nil)
            if almacen.importacion != nil {
                ImportandoVista()
            }
        }
        .background(Color(.systemGroupedBackground))
        .task {
            await almacen.arrancar()
            #if DEBUG
            almacen.importarFicheroDePrueba()
            #endif
        }
        .onOpenURL { direccion in
            // «Abrir en Reguero» desde la hoja de compartir o desde Archivos.
            almacen.importar(direccion)
        }
        .sensoryFeedback(.success, trigger: almacen.importacionesBien)
        .sensoryFeedback(.error, trigger: almacen.importacionesMal)
    }

    @ViewBuilder
    private var contenido: some View {
        switch almacen.fase {
        case .arrancando:
            Color(.systemGroupedBackground).ignoresSafeArea()
        case .lista:
            if let informe = almacen.activo {
                PestanasVista(informe: informe)
            } else {
                NavigationStack {
                    InicioVacioVista()
                }
            }
        }
    }
}

struct PestanasVista: View {
    let informe: InformeVista
    @State private var navegacion = Navegacion()

    var body: some View {
        TabView(selection: $navegacion.pestana) {
            NavigationStack { ResumenVista(informe: informe).destinos(informe) }
                .tabItem { Label(L("pestana.resumen"), systemImage: "chart.bar.fill") }
                .tag(Pestana.resumen)
            NavigationStack { AppsVista(informe: informe).destinos(informe) }
                .tabItem { Label(L("pestana.apps"), systemImage: "square.grid.2x2.fill") }
                .tag(Pestana.apps)
            NavigationStack { DominiosVista(informe: informe).destinos(informe) }
                .tabItem { Label(L("pestana.dominios"), systemImage: "globe") }
                .tag(Pestana.dominios)
        }
        .environment(navegacion)
        .id(informe.id)
    }
}
