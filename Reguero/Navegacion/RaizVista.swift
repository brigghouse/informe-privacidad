import SwiftUI

/// Raíz de la app: bienvenida la primera vez, inicio sin informes, o las cuatro pestañas.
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
        .background(Color.fondo)
        .task {
            await almacen.arrancar()
            #if DEBUG
            almacen.importarFicheroDePrueba()
            #endif
        }
        .onOpenURL { direccion in
            // «Abrir en Reguero» desde la hoja de compartir o desde Archivos.
            almacen.marcarBienvenida(vista: true)
            almacen.importar(direccion)
        }
        .sensoryFeedback(.success, trigger: almacen.importacionesBien)
        .sensoryFeedback(.error, trigger: almacen.importacionesMal)
    }

    @ViewBuilder
    private var contenido: some View {
        switch almacen.fase {
        case .arrancando:
            Color.fondo.ignoresSafeArea()
        case .lista:
            if !almacen.bienvenidaVista {
                BienvenidaVista {
                    almacen.marcarBienvenida(vista: true)
                }
            } else if let informe = almacen.activo {
                PestanasVista(informe: informe)
            } else {
                NavigationStack {
                    InicioVacioVista()
                }
            }
        }
    }
}

/// Las cuatro pestañas del plan, con la banda de ejemplo fija encima si el informe lo es.
struct PestanasVista: View {
    let informe: InformeVista
    @State private var navegacion = Navegacion()

    var body: some View {
        VStack(spacing: 0) {
            if informe.esEjemplo {
                BandaEjemplo()
            }
            TabView(selection: $navegacion.pestana) {
                NavigationStack {
                    ResumenVista(informe: informe)
                        .destinos(informe)
                }
                .tabItem { Label(L("pestana.resumen"), systemImage: "chart.dots.scatter") }
                .tag(Pestana.resumen)

                NavigationStack {
                    AppsVista(informe: informe)
                        .destinos(informe)
                }
                .tabItem { Label(L("pestana.apps"), systemImage: "square.grid.2x2") }
                .tag(Pestana.apps)

                NavigationStack {
                    DominiosVista(informe: informe)
                        .destinos(informe)
                }
                .tabItem { Label(L("pestana.dominios"), systemImage: "network") }
                .tag(Pestana.dominios)

                NavigationStack {
                    SensoresVista(informe: informe)
                        .destinos(informe)
                }
                .tabItem { Label(L("pestana.sensores"), systemImage: "dot.radiowaves.left.and.right") }
                .tag(Pestana.sensores)
            }
        }
        .background(Color.fondo)
        .environment(navegacion)
        .id(informe.id)
    }
}
