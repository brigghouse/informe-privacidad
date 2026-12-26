import Charts
import SwiftUI

/// Gráfico 7.1: qué sensor se usó y qué día. Filas = categorías, columnas = días; el tamaño del
/// punto son los accesos. Una sola tinta (agua): los sensores no son rastreo.
struct MatrizSensores: View {
    struct Celda: Identifiable, Hashable {
        let dia: Date
        let categoria: CategoriaVista
        let accesos: Int
        var id: String { categoria.clave + "|" + String(dia.timeIntervalSince1970) }
    }

    let dias: [Date]
    /// Categorías presentes, de más a menos accesos.
    let categorias: [CategoriaVista]
    let celdas: [Celda]

    @State private var seleccion: Date?
    @State private var crecido = false
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.dynamicTypeSize) private var tamanoTipo
    @AppStorage("matriz.explicada") private var explicada = false

    init(informe: InformeVista) {
        var cache = Formato.CacheDeDias()
        var cuenta: [CategoriaVista: [Date: Int]] = [:]
        var totales: [CategoriaVista: Int] = [:]
        for sesion in informe.sesiones {
            let dia = cache.inicio(de: sesion.momento)
            cuenta[sesion.categoria, default: [:]][dia, default: 0] += 1
            totales[sesion.categoria, default: 0] += 1
        }
        let orden = totales.sorted { ($0.value, $1.key.clave) > ($1.value, $0.key.clave) }.map(\.key)
        var lista: [Celda] = []
        for categoria in orden {
            for (dia, accesos) in cuenta[categoria] ?? [:] {
                lista.append(Celda(dia: dia, categoria: categoria, accesos: accesos))
            }
        }
        self.dias = informe.dias
        self.categorias = orden
        self.celdas = lista.sorted { $0.id < $1.id }
    }

    private var total: Int { celdas.reduce(0) { $0 + $1.accesos } }
    private var maximo: Int { celdas.map(\.accesos).max() ?? 1 }

    private var diaElegido: Date? {
        guard let seleccion else { return nil }
        return Formato.inicioDelDia(seleccion)
    }

    private var frase: String {
        if let dia = diaElegido {
            let delDia = celdas.filter { $0.dia == dia }
            let suma = delDia.reduce(0) { $0 + $1.accesos }
            if let mayor = delDia.max(by: { $0.accesos < $1.accesos }), suma > 0 {
                return L(
                    "matriz.frase.dia", Formato.diaLargo(dia), Ln("matriz.total", suma),
                    mayor.accesos.formatted(), mayor.categoria.nombreEnFrase
                )
            }
            return L("matriz.frase.dia.nada", Formato.diaLargo(dia))
        }
        guard let primera = categorias.first else { return "" }
        let veces = celdas.filter { $0.categoria == primera }.reduce(0) { $0 + $1.accesos }
        if total == 1 { return L("matriz.frase.unico", primera.nombreEnFrase) }
        return Ln("matriz.frase", veces, primera.nombreEnFrase)
    }

    var body: some View {
        if celdas.isEmpty {
            EstadoVacio(titulo: L("sensores.vacio.titulo"), texto: L("sensores.vacio.texto"), id: "resumen.grafico.vacio")
        } else {
            VStack(alignment: .leading, spacing: 12) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        cifra
                        Text(frase)
                            .tipo(.cuerpo)
                            .foregroundStyle(Color.tinta2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        cifra
                        Text(frase)
                            .tipo(.cuerpo)
                            .foregroundStyle(Color.tinta2)
                    }
                }
                .accessibilityElement(children: .combine)
                GraficoConTabla(id: "resumen.grafico") {
                    grafico
                } tabla: {
                    tabla
                }
                if !explicada {
                    Text(L("matriz.leyenda"))
                        .tipo(.pie)
                        .foregroundStyle(Color.tinta3)
                        .onDisappear { explicada = true }
                }
            }
        }
    }

    private var cifra: some View {
        Text(total.formatted())
            .font(Tipo.cifra.fuente)
            .monospacedDigit()
            .foregroundStyle(Color.tinta)
            .contentTransition(.numericText())
            .accessibilityLabel(Ln("matriz.total", total))
    }

    private func area(_ accesos: Int) -> CGFloat {
        let proporcion = CGFloat(accesos) / CGFloat(max(maximo, 1))
        return (20 + 600 * proporcion) * (crecido ? 1 : 0.02)
    }

    private var grafico: some View {
        Chart(celdas) { celda in
            PointMark(
                x: .value(L("eje.dia"), celda.dia, unit: .day),
                y: .value(L("eje.categoria"), celda.categoria.nombre)
            )
            .symbolSize(area(celda.accesos))
            .foregroundStyle(Color.aguaMarca)
            .opacity(diaElegido == nil || diaElegido == celda.dia ? 1 : 0.35)
            .accessibilityLabel(celda.categoria.nombre + ", " + Formato.diaLargo(celda.dia))
            .accessibilityValue(Ln("matriz.total", celda.accesos))
        }
        .chartLegend(.hidden)
        .chartYScale(domain: categorias.map(\.nombre))
        .chartXScale(domain: dominioX)
        .chartXAxis {
            AxisMarks(position: .top, values: .stride(by: .day, count: Formato.pasoDeEje(dias.count))) { valor in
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
            AxisMarks(position: .leading) { valor in
                AxisValueLabel {
                    if let nombre = valor.as(String.self) {
                        HStack(spacing: 6) {
                            Image(systemName: simbolo(de: nombre))
                                .font(.system(size: 15))
                                .foregroundStyle(Color.tinta2)
                            Text(nombre)
                                .font(Tipo.nota.fuente)
                                .foregroundStyle(Color.tinta)
                        }
                        .padding(.trailing, 4)
                        .fixedSize()
                    }
                }
            }
        }
        .chartXSelection(value: $seleccion)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // 56 por fila y no 44: el rótulo va encima de los puntos y el mayor lo pisaba.
        .frame(height: CGFloat(28 + (tamanoTipo.isAccessibilitySize ? 76 : 56) * categorias.count))
        .accessibilityLabel(L("matriz.accesible", total.formatted()))
        .accessibilityIdentifier("resumen.grafico")
        .onAppear {
            if reducirMovimiento {
                crecido = true
            } else {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { crecido = true }
            }
        }
    }

    private var dominioX: ClosedRange<Date> {
        let inicio = dias.first ?? Date()
        let ultimo = dias.last ?? inicio
        let fin = Formato.calendario.date(byAdding: .day, value: 1, to: ultimo) ?? ultimo
        return inicio...fin
    }

    private func simbolo(de nombre: String) -> String {
        categorias.first { $0.nombre == nombre }?.simbolo ?? "questionmark.circle"
    }

    private func accesos(_ categoria: CategoriaVista, _ dia: Date) -> Int {
        celdas.first { $0.categoria == categoria && $0.dia == dia }?.accesos ?? 0
    }

    private var tabla: some View {
        Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 8) {
            GridRow {
                CeldaTabla(texto: L("eje.categoria"), cabecera: true)
                    .gridColumnAlignment(.leading)
                ForEach(dias, id: \.self) { dia in
                    CeldaTabla(texto: Formato.diaEje(dia), cabecera: true)
                }
            }
            ForEach(categorias, id: \.self) { categoria in
                GridRow {
                    CeldaTabla(texto: categoria.nombre)
                    ForEach(dias, id: \.self) { dia in
                        CeldaTabla(texto: accesos(categoria, dia).formatted())
                            .accessibilityLabel(
                                Formato.diaLargo(dia) + ": " + Ln("matriz.total", accesos(categoria, dia))
                            )
                    }
                }
            }
        }
    }
}
