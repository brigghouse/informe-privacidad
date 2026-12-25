import SwiftUI

/// P5: lista de apps con búsqueda y tres órdenes.
struct AppsVista: View {
    enum Orden: String, CaseIterable, Identifiable {
        case rastreo, accesos, nombre
        var id: String { rawValue }
    }

    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen
    @State private var busqueda = ""
    @State private var orden: Orden = .rastreo

    private var vecesMaximas: Int { informe.dominios.map(\.veces).max() ?? 1 }

    private var visibles: [AppVista] {
        let texto = busqueda.trimmingCharacters(in: .whitespaces)
        let filtradas = informe.apps.filter { app in
            texto.isEmpty
                || almacen.nombre(de: app).localizedCaseInsensitiveContains(texto)
                || app.id.localizedCaseInsensitiveContains(texto)
        }
        switch orden {
        case .rastreo:
            return filtradas.sorted {
                $0.dominiosRastreo != $1.dominiosRastreo
                    ? $0.dominiosRastreo > $1.dominiosRastreo
                    : almacen.nombre(de: $0).localizedCompare(almacen.nombre(de: $1)) == .orderedAscending
            }
        case .accesos:
            return filtradas.sorted {
                $0.accesos != $1.accesos
                    ? $0.accesos > $1.accesos
                    : almacen.nombre(de: $0).localizedCompare(almacen.nombre(de: $1)) == .orderedAscending
            }
        case .nombre:
            return filtradas.sorted {
                almacen.nombre(de: $0).localizedCompare(almacen.nombre(de: $1)) == .orderedAscending
            }
        }
    }

    var body: some View {
        let lista = visibles
        return Lienzo {
            Picker(L("apps.orden"), selection: $orden) {
                ForEach(Orden.allCases) { opcion in
                    Text(L("apps.orden." + opcion.rawValue)).tag(opcion)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("apps.orden")
            .padding(.bottom, 12)

            if lista.isEmpty {
                EstadoVacio(
                    titulo: L("apps.vacio.titulo", busqueda),
                    texto: L("apps.vacio.texto"),
                    id: "apps.vacio"
                )
            } else {
                Text(Ln("apps.cuenta", lista.count))
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta3)
                    .padding(.bottom, 4)
                ForEach(lista) { app in
                    FilaApp(app: app, vecesMaximas: vecesMaximas)
                }
            }
        }
        .navigationTitle(L("pestana.apps"))
        .searchable(text: $busqueda, prompt: L("apps.buscar"))
        .sensoryFeedback(.selection, trigger: orden)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("apps")
    }
}
