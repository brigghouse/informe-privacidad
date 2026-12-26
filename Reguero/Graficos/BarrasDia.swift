import Charts
import SwiftUI

/// Gráfico 7.4: accesos por día de una categoría. Solo el día máximo lleva su valor encima.
struct BarrasDia: View {
    struct Dia: Identifiable {
        let dia: Date
        let accesos: Int
        var id: Date { dia }
    }

    let categoria: CategoriaVista
    let datos: [Dia]
    @Environment(\.dynamicTypeSize) private var tamanoTipo

    init(categoria: CategoriaVista, dias: [Date], sesiones: [SesionVista]) {
        var cuenta: [Date: Int] = [:]
        var cache = Formato.CacheDeDias()
        for sesion in sesiones {
            cuenta[cache.inicio(de: sesion.momento), default: 0] += 1
        }
        self.categoria = categoria
        self.datos = dias.map { Dia(dia: $0, accesos: cuenta[$0] ?? 0) }
    }

    private var maximo: Int { datos.map(\.accesos).max() ?? 0 }
    private var diaMaximo: Date? { datos.first { $0.accesos == maximo && maximo > 0 }?.dia }

    var body: some View {
        GraficoConTabla(id: "sensores.dia." + categoria.clave) {
            Chart(datos) { dato in
                BarMark(
                    x: .value(L("eje.dia"), dato.dia, unit: .day),
                    y: .value(L("eje.accesos"), dato.accesos),
                    width: .ratio(0.6)
                )
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                .foregroundStyle(Color.aguaMarca)
                .annotation(position: .top, spacing: 2) {
                    if dato.dia == diaMaximo {
                        Text(dato.accesos.formatted())
                            .font(Tipo.pie.fuente)
                            .foregroundStyle(Color.tinta)
                    }
                }
                .accessibilityLabel(Formato.diaLargo(dato.dia))
                .accessibilityValue(Ln("matriz.total", dato.accesos))
            }
            .chartLegend(.hidden)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: Formato.pasoDeEje(datos.count))) { valor in
                    AxisValueLabel(centered: true) {
                        if let dia = valor.as(Date.self) {
                            Text(Formato.diaEje(dia, corto: tamanoTipo.isAccessibilitySize))
                                .font(Tipo.pie.fuente)
                                .foregroundStyle(Color.tinta3)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { valor in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(Color.lineaSuave)
                    AxisValueLabel {
                        if let numero = valor.as(Int.self) {
                            Text(numero.formatted())
                                .font(Tipo.pie.fuente)
                                .foregroundStyle(Color.tinta3)
                        }
                    }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .frame(height: 140)
            .accessibilityIdentifier("sensores.dia." + categoria.clave)
        } tabla: {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                ForEach(datos) { dato in
                    GridRow {
                        CeldaTabla(texto: Formato.diaLargo(dato.dia))
                        CeldaTabla(texto: Ln("matriz.total", dato.accesos))
                    }
                }
            }
        }
    }
}
