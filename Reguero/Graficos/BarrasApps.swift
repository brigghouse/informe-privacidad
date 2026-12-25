import SwiftUI

/// Gráfico 7.5: apps que contactaron un dominio, en barras horizontales ordenadas.
/// Una sola tinta: tinte si el dominio tiene señales de rastreo, agua si no.
struct BarrasApps: View {
    struct Barra: Identifiable {
        let id: String
        let nombre: String
        let veces: Int
    }

    let barras: [Barra]
    let esRastreo: Bool
    @State private var todas = false

    private var maximo: Int { barras.map(\.veces).max() ?? 1 }
    private var visibles: [Barra] { todas ? barras : Array(barras.prefix(8)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Pozo {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(visibles) { barra in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(barra.nombre)
                                    .tipo(.nota)
                                    .foregroundStyle(Color.tinta)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(barra.veces.formatted())
                                    .font(Tipo.nota.fuente)
                                    .monospacedDigit()
                                    .foregroundStyle(Color.tinta)
                            }
                            GeometryReader { geometria in
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(esRastreo ? Color.tinteMarca : Color.aguaMarca)
                                    .frame(
                                        width: max(4, geometria.size.width * CGFloat(barra.veces) / CGFloat(max(maximo, 1))),
                                        height: 12
                                    )
                            }
                            .frame(height: 12)
                            .accessibilityHidden(true)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(barra.nombre)
                        .accessibilityValue(Ln("veces", barra.veces))
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("dominio.apps")
            if barras.count > 8 && !todas {
                Enlace(titulo: L("dominio.apps.todas", barras.count.formatted()), id: "dominio.apps.todas") {
                    todas = true
                }
            }
        }
    }
}
