import SwiftUI

/// Raíz de la app: bienvenida la primera vez, inicio sin informes, o las cuatro pestañas.
struct RaizVista: View {
    @Environment(AlmacenInformes.self) private var almacen

    private var importando: Binding<Bool> {
        Binding(
            get: { almacen.importacion != nil },
            set: { mostrar in
                if !mostrar { almacen.cancelarImportacion() }
            }
        )
    }

    var body: some View {
        Group {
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
        .background(Color.fondo)
        .task {
            await almacen.arrancar()
        }
        .onOpenURL { direccion in
            // «Abrir en Reguero» desde la hoja de compartir o desde Archivos.
            almacen.marcarBienvenida(vista: true)
            almacen.importar(direccion)
        }
        .fullScreenCover(isPresented: importando) {
            ImportandoVista()
                .environment(almacen)
        }
        .sensoryFeedback(.success, trigger: almacen.importacionesBien)
        .sensoryFeedback(.error, trigger: almacen.importacionesMal)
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
