import SwiftUI

/// Reguero de la bienvenida: un punto de tinta (la app) y cuatro puntos que salen de él.
/// En la segunda página dos se tiñen: son los dominios con señales de rastreo.
struct RegueroBienvenida: View {
    let pagina: Int
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @State private var salido = false

    private let radios: [CGFloat] = [30, 20, 14, 10]

    private func color(_ indice: Int) -> Color {
        pagina >= 1 && (indice == 0 || indice == 2) ? .tinteMarca : .aguaMarca
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Circle()
                .fill(Color.tinta)
                .frame(width: 88, height: 88)
            ForEach(Array(radios.enumerated()), id: \.offset) { indice, radio in
                Circle()
                    .fill(color(indice))
                    .frame(width: radio * 2, height: radio * 2)
                    .scaleEffect(salido || reducirMovimiento ? 1 : 0.4)
                    .opacity(salido ? 1 : 0)
                    .animation(
                        reducirMovimiento
                            ? Animation.easeInOut(duration: 0.15)
                            : Animation.spring(response: 0.35, dampingFraction: 0.85).delay(Double(indice) * 0.08),
                        value: salido
                    )
                    .animation(.easeInOut(duration: reducirMovimiento ? 0.15 : 0.6), value: pagina)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { salido = true }
        .accessibilityHidden(true)
    }
}

/// Dibujos de la guía (sección 8.3): propios, hechos de puntos y rectángulos. No imitan Ajustes.
struct DibujoGuia: View {
    enum Paso {
        case activar, esperar, exportar, abrir
    }

    let paso: Paso

    var body: some View {
        ZStack {
            switch paso {
            case .activar:
                ZStack(alignment: .trailing) {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(Color.tinta, lineWidth: 2)
                        .frame(width: 56, height: 30)
                    Circle()
                        .fill(Color.tinta)
                        .frame(width: 22, height: 22)
                        .padding(.trailing, 4)
                }
            case .esperar:
                VStack(spacing: 10) {
                    HStack(alignment: .center, spacing: 3) {
                        ForEach(0..<7, id: \.self) { indice in
                            Circle()
                                .fill(Color.aguaMarca)
                                .frame(width: CGFloat(6 + indice * 2), height: CGFloat(6 + indice * 2))
                        }
                    }
                    Text(L("guia.dibujo.dias"))
                        .font(Tipo.pie.fuente)
                        .foregroundStyle(Color.tinta2)
                }
            case .exportar:
                ZStack(alignment: .bottom) {
                    CajaAbierta()
                        .stroke(Color.tinta, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .frame(width: 44, height: 44)
                    VStack(spacing: 6) {
                        Circle().fill(Color.aguaMarca).frame(width: 8, height: 8)
                        Circle().fill(Color.aguaMarca).frame(width: 10, height: 10)
                        Circle().fill(Color.aguaMarca).frame(width: 12, height: 12)
                    }
                    .padding(.bottom, 14)
                }
                .frame(height: 80, alignment: .bottom)
            case .abrir:
                HStack(alignment: .center, spacing: 5) {
                    Circle().fill(Color.tinta).frame(width: 32, height: 32)
                    Circle().fill(Color.tinteMarca).frame(width: 20, height: 20)
                    Circle().fill(Color.tinteMarca).frame(width: 14, height: 14)
                    Circle().fill(Color.tinteMarca).frame(width: 10, height: 10)
                    Circle().fill(Color.tinteMarca).frame(width: 6, height: 6)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 96)
        .accessibilityHidden(true)
    }
}

/// Cuadrado de esquinas redondeadas abierto por arriba.
private struct CajaAbierta: Shape {
    func path(in rect: CGRect) -> Path {
        var trazo = Path()
        let radio: CGFloat = 6
        trazo.move(to: CGPoint(x: rect.minX, y: rect.minY))
        trazo.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - radio))
        trazo.addQuadCurve(
            to: CGPoint(x: rect.minX + radio, y: rect.maxY),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        trazo.addLine(to: CGPoint(x: rect.maxX - radio, y: rect.maxY))
        trazo.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY - radio),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        trazo.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return trazo
    }
}
