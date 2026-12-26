import SwiftUI

/// La idea propia de la app: una barra por app. El largo son los dominios con los que habló y la
/// parte teñida, los que tienen señales de rastreo. Con la misma escala en toda la lista, se
/// comparan de un vistazo. VoiceOver la salta: la frase de la fila ya lo dice.
struct BarraDominios: View {
    let total: Int
    let rastreo: Int
    /// Dominios de la app que más tiene: ocupa todo el ancho.
    let maximo: Int
    var alto: CGFloat = 6

    var body: some View {
        GeometryReader { geometria in
            let ancho = geometria.size.width * CGFloat(total) / CGFloat(max(maximo, 1))
            let tenido = ancho * CGFloat(rastreo) / CGFloat(max(total, 1))
            HStack(spacing: rastreo > 0 && rastreo < total ? 2 : 0) {
                if rastreo > 0 {
                    Rectangle()
                        .fill(Color.tinte)
                        .frame(width: rastreo < total ? max(tenido - 2, 2) : tenido)
                }
                if rastreo < total {
                    Rectangle()
                        .fill(Color(.systemGray3))
                }
            }
            .frame(width: max(ancho, alto), alignment: .leading)
            .clipShape(Capsule())
        }
        .frame(height: total > 0 ? alto : 0)
        .accessibilityHidden(true)
    }
}
