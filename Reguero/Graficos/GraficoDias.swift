import Charts
import SwiftUI

/// Accesos por día. La cifra de arriba es el total del periodo y, al tocar o arrastrar sobre el
/// gráfico, la del día elegido.
struct GraficoDias: View {
    struct Dia: Identifiable {
        let dia: Date
        let accesos: Int
        var id: Date { dia }
    }

    let titulo: String
    let periodo: String
    let total: Int
    let datos: [Dia]
    let id: String
    @State private var seleccion: Date?
    @Environment(\.dynamicTypeSize) private var tamanoTipo

    /// Con `categoria`, solo los accesos de ese sensor.
    init(titulo: String, informe: InformeVista, categoria: CategoriaVista? = nil, id: String) {
        var cuenta: [Date: Int] = [:]
        for (sensor, dias) in informe.accesosPorDia where categoria == nil || sensor == categoria {
            cuenta.merge(dias, uniquingKeysWith: +)
        }
        self.titulo = titulo
        self.periodo = Formato.periodo(informe.desde, informe.hasta)
        self.total = cuenta.values.reduce(0, +)
        self.datos = informe.dias.map { Dia(dia: $0, accesos: cuenta[$0] ?? 0) }
        self.id = id
    }

    private var elegido: Dia? {
        guard let seleccion else { return nil }
        let dia = Formato.inicioDelDia(seleccion)
        return datos.first { $0.dia == dia }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text(titulo)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text((elegido?.accesos ?? total).formatted())
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(elegido.map { Formato.diaConMes($0.dia) } ?? periodo)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(titulo + ", " + periodo)
            .accessibilityValue(total.formatted())
            .accessibilityIdentifier(id + ".total")
            grafico
        }
        .padding(.vertical, 8)
        .sensoryFeedback(.selection, trigger: elegido?.dia)
    }

    private var grafico: some View {
        Chart(datos) { dato in
            BarMark(
                x: .value(L("eje.dia"), dato.dia, unit: .day),
                y: .value(L("eje.accesos"), dato.accesos),
                width: .ratio(0.6)
            )
            .cornerRadius(4)
            .foregroundStyle(Color.tinte)
            .opacity(elegido == nil || elegido?.dia == dato.dia ? 1 : 0.3)
            .accessibilityLabel(Formato.diaConMes(dato.dia))
            .accessibilityValue(Ln("accesos", dato.accesos))
        }
        .chartXSelection(value: $seleccion)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: Formato.pasoDeEje(datos.count))) { valor in
                AxisValueLabel(centered: true) {
                    if let dia = valor.as(Date.self) {
                        Text(Formato.diaDeEje(dia, semana: datos.count <= 7, corto: tamanoTipo.isAccessibilitySize))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4))
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .frame(height: 160)
        .accessibilityIdentifier(id)
    }
}
