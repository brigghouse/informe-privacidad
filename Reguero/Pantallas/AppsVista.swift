import SwiftUI

/// Todas las apps del informe, con búsqueda y tres órdenes.
struct AppsVista: View {
    enum Orden: String, CaseIterable, Identifiable {
        case rastreo, accesos, nombre
        var id: String { rawValue }
    }

    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen
    @State private var busqueda = ""
    @State private var orden: Orden = .rastreo

    private var visibles: [AppVista] {
        let texto = busqueda.trimmingCharacters(in: .whitespaces)
        func antes(_ a: AppVista, _ b: AppVista) -> Bool {
            almacen.nombre(de: a).localizedCompare(almacen.nombre(de: b)) == .orderedAscending
        }
        return informe.apps
            .filter { app in
                texto.isEmpty
                    || almacen.nombre(de: app).localizedCaseInsensitiveContains(texto)
                    || app.id.localizedCaseInsensitiveContains(texto)
            }
            .sorted { a, b in
                switch orden {
                case .rastreo:
                    return a.dominiosRastreo != b.dominiosRastreo ? a.dominiosRastreo > b.dominiosRastreo : antes(a, b)
                case .accesos:
                    return a.accesos != b.accesos ? a.accesos > b.accesos : antes(a, b)
                case .nombre:
                    return antes(a, b)
                }
            }
    }

    var body: some View {
        let lista = visibles
        let maximo = informe.apps.map(\.dominios.count).max() ?? 1
        return List {
            if !lista.isEmpty {
                Section {
                    ForEach(lista) { app in
                        FilaApp(app: app, maximo: maximo)
                    }
                } header: {
                    HStack {
                        Text(Ln("apps.cuenta", lista.count))
                        Spacer()
                        Text(L("apps.cabecera"))
                    }
                } footer: {
                    Text(L("apps.leyenda") + (informe.esEjemplo ? "\n" + L("ejemplo.pie") : ""))
                }
            }
        }
        .overlay {
            if lista.isEmpty { ContentUnavailableView.search(text: busqueda) }
        }
        .navigationTitle(L("pestana.apps"))
        .searchable(text: $busqueda, prompt: L("apps.buscar"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker(L("apps.orden"), selection: $orden) {
                        ForEach(Orden.allCases) { opcion in
                            Text(L("apps.orden." + opcion.rawValue)).tag(opcion)
                        }
                    }
                } label: {
                    Label(L("apps.orden"), systemImage: "arrow.up.arrow.down")
                }
                .botonDeBarra()
                .accessibilityIdentifier("apps.orden")
            }
        }
    }
}
