import SwiftUI

/// P7: dominios agrupados por dominio registrable, con filtros en cápsulas y búsqueda.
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
        return Lienzo {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Filtro.allCases) { opcion in
                        capsula(opcion)
                    }
                }
                .padding(.horizontal, Medida.margen)
            }
            .padding(.horizontal, -Medida.margen)
            .padding(.bottom, 12)

            Text(
                Ln("dominios.cuenta", lista.count)
                    + " · " + L("dominios.cuenta.rastreo", lista.filter(\.esRastreo).count.formatted())
            )
            .tipo(.pie)
            .foregroundStyle(Color.tinta3)
            .padding(.bottom, 4)
            .accessibilityIdentifier("dominios.cuenta")

            if lista.isEmpty {
                EstadoVacio(
                    titulo: L("dominios.vacio.titulo"),
                    texto: L("dominios.vacio.texto"),
                    id: "dominios.vacio"
                )
            } else {
                ForEach(lista) { dominio in
                    FilaDominio(dominio: dominio)
                }
            }
        }
        .navigationTitle(L("pestana.dominios"))
        .searchable(text: $busqueda, prompt: L("dominios.buscar"))
        .sensoryFeedback(.selection, trigger: filtro)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dominios")
    }

    private func capsula(_ opcion: Filtro) -> some View {
        let activa = opcion == filtro
        return Button {
            filtro = opcion
        } label: {
            Text(L("dominios.filtro." + opcion.rawValue))
                .font(Tipo.nota.fuente)
                .foregroundStyle(activa ? Color.fondo : Color.tinta)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(activa ? Color.tinta : Color.clear, in: Capsule())
                .overlay(Capsule().strokeBorder(activa ? Color.clear : Color.linea, lineWidth: 1))
                .frame(minHeight: Medida.tactil)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activa ? [.isSelected] : [])
        .accessibilityIdentifier("dominios.filtro." + opcion.rawValue)
    }
}
