import SwiftUI

/// El reguero: una hilera de puntos, uno por dominio con el que habló una app. El tamaño son las
/// veces y el color dice si el dominio tiene señales de rastreo (tinte) o no (agua).
/// Es el dato, no un adorno; VoiceOver lo salta porque la fila ya lo dice con palabras.
struct HileraReguero: View {
    let puntos: [PuntoReguero]
    /// Veces del dominio más contactado del informe: fija la escala de los radios.
    let vecesMaximas: Int
    var escala: CGFloat = 1

    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.accessibilityDifferentiateWithoutColor) private var sinColor
    @State private var aparecido = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            hilera(maximo: 14)
            hilera(maximo: 10)
            hilera(maximo: 7)
            hilera(maximo: 4)
        }
        .frame(height: 24 * escala)
        .onAppear { aparecido = true }
        .accessibilityHidden(true)
    }

    private func radio(_ punto: PuntoReguero) -> CGFloat {
        let proporcion = Double(max(punto.veces, 0)) / Double(max(vecesMaximas, 1))
        return (3 + 9 * CGFloat(min(proporcion, 1).squareRoot())) * escala
    }

    private func hilera(maximo: Int) -> some View {
        let visibles = Array(puntos.prefix(maximo))
        let resto = puntos.count - visibles.count
        return HStack(alignment: .center, spacing: 4) {
            ForEach(Array(visibles.enumerated()), id: \.offset) { indice, punto in
                marca(punto)
                    .frame(width: radio(punto) * 2, height: radio(punto) * 2)
                    .scaleEffect(aparecido || reducirMovimiento ? 1 : 0.4)
                    .opacity(aparecido ? 1 : 0)
                    .animation(
                        reducirMovimiento
                            ? Animation.easeInOut(duration: 0.15)
                            : Animation.spring(response: 0.35, dampingFraction: 0.85).delay(min(Double(indice) * 0.03, 0.4)),
                        value: aparecido
                    )
            }
            if resto > 0 {
                Text(verbatim: "+\(resto)")
                    .font(Tipo.pie.fuente)
                    .foregroundStyle(Color.tinta3)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.leading, 2)
            }
        }
    }

    @ViewBuilder
    private func marca(_ punto: PuntoReguero) -> some View {
        if punto.esRastreo {
            Circle().fill(Color.tinteMarca)
        } else if sinColor {
            Circle().strokeBorder(Color.aguaMarca, lineWidth: 2)
        } else {
            Circle().fill(Color.aguaMarca)
        }
    }
}
