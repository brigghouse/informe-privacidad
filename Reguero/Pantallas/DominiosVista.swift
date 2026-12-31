import SwiftUI

/// Dominios agrupados por dominio registrable, con filtro y búsqueda.
struct DominiosVista: View {
    enum Filtro: String, CaseIterable, Identifiable {
        case todos, rastreo, apple, sinSenales, webs
        var id: String { rawValue }
    }

    let informe: InformeVista
    @State private var busqueda = ""
    @State private var filtro: Filtro = .todos

    private var visibles: [DominioVista] {
        let texto = busqueda.trimmingCharacters(in: .whitespaces)
        return informe.dominios.filter { dominio in
            let pasa: Bool
            switch filtro {
            case .todos: pasa = true
            case .rastreo: pasa = dominio.esRastreo
            case .apple: pasa = dominio.senaladoPorApple
            case .sinSenales: pasa = dominio.senales.isEmpty
            case .webs: pasa = !dominio.contextos.isEmpty
            }
            guard pasa else { return false }
            if texto.isEmpty { return true }
            return dominio.registrable.localizedCaseInsensitiveContains(texto)
                || (dominio.quien ?? "").localizedCaseInsensitiveContains(texto)
                || dominio.subdominios.contains { $0.localizedCaseInsensitiveContains(texto) }
        }
    }

    var body: some View {
        let lista = visibles
        return List {
            if !lista.isEmpty {
                Section {
                    ForEach(lista) { dominio in
                        FilaDominio(dominio: dominio)
                    }
                } header: {
                    HStack {
                        Text(filtro == .todos ? Ln("dominios.cuenta", lista.count) : L("dominios.filtro." + filtro.rawValue))
                            .accessibilityIdentifier("dominios.cuenta")
                        Spacer()
                        Text(L("dominios.veces"))
                    }
                } footer: {
                    Text(L("dominios.leyenda") + (informe.esEjemplo ? "\n" + L("ejemplo.pie") : ""))
                }
            }
        }
        .overlay {
            if lista.isEmpty {
                if busqueda.isEmpty {
                    ContentUnavailableView {
                        Label(L("dominios.vacio.titulo"), systemImage: "globe")
                    } actions: {
                        Button { filtro = .todos } label: { RotuloEnlace(L("dominios.vacio.todos")) }
                    }
                } else {
                    ContentUnavailableView.search(text: busqueda)
                }
            }
        }
        .navigationTitle(L("pestana.dominios"))
        .searchable(text: $busqueda, prompt: L("dominios.buscar"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(Filtro.allCases) { opcion in
                        Toggle(
                            L("dominios.filtro." + opcion.rawValue),
                            isOn: Binding(get: { filtro == opcion }, set: { _ in filtro = opcion })
                        )
                        .accessibilityIdentifier("dominios.filtro." + opcion.rawValue)
                    }
                } label: {
                    Label(L("dominios.filtro"), systemImage: "line.3.horizontal.decrease")
                        .symbolVariant(filtro == .todos ? .none : .circle.fill)
                }
                .accessibilityValue(L("dominios.filtro." + filtro.rawValue))
                .botonDeBarra()
                .accessibilityIdentifier("dominios.filtro")
            }
        }
    }
}
