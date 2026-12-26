import Charts
import SwiftUI

/// Gráfico 7.3: cuándo y cuánto rato. Una fila por día; el eje X es la hora del día (0 a 24).
/// La franja de 0 a 6 h marca la madrugada.
struct FranjaSesiones: View {
    enum Clase {
        case intervalo, instante, sinCierre
    }

    struct Tramo: Identifiable {
        let id: Int
        let dia: String
        let inicio: Double
        let fin: Double
        let clase: Clase
        /// Se escribe al dibujar: formatear miles de fechas bloquearía el hilo principal.
        let descripcion: () -> String
    }

    let dias: [Date]
    let sesiones: [SesionVista]

    private var etiquetas: [String] { dias.map { Formato.diaEje($0) } }

    /// Parte cada sesión por la medianoche y la coloca en su día.
    private var tramos: [Tramo] {
        let calendario = Formato.calendario
        var resultado: [Tramo] = []
        var numero = 0
        func anadir(_ dia: Date, _ inicio: Double, _ fin: Double, _ clase: Clase, _ texto: @escaping () -> String) {
            let inicioDia = calendario.startOfDay(for: dia)
            guard dias.contains(inicioDia) else { return }
            numero += 1
            resultado.append(
                Tramo(id: numero, dia: Formato.diaEje(inicioDia), inicio: inicio, fin: fin, clase: clase, descripcion: texto)
            )
        }
        for sesion in sesiones {
            if !sesion.esInstante, let inicio = sesion.inicio, let fin = sesion.fin, fin > inicio {
                let texto = {
                    L(
                        "sesion.accesible", Formato.diaLargo(inicio), Formato.hora(inicio), Formato.hora(fin),
                        Formato.duracion(fin.timeIntervalSince(inicio))
                    )
                }
                var cursor = inicio
                var vueltas = 0
                while cursor < fin && vueltas < 8 {
                    vueltas += 1
                    let diaCursor = calendario.startOfDay(for: cursor)
                    let siguiente = calendario.date(byAdding: .day, value: 1, to: diaCursor) ?? fin
                    let corte = min(fin, siguiente)
                    let h0 = Formato.horaDecimal(cursor)
                    let h1 = corte >= siguiente ? 24 : Formato.horaDecimal(corte)
                    // Ancho mínimo visible: unos 3 pt, que a 24 h por ancho de pantalla son 0,25 h.
                    anadir(diaCursor, min(h0, 23.75), max(h1, min(h0, 23.75) + 0.25), .intervalo, texto)
                    cursor = corte
                }
            } else if sesion.sinCierre, let inicio = sesion.inicio {
                let texto = { L("sesion.accesible.sincierre", Formato.diaLargo(inicio), Formato.hora(inicio)) }
                anadir(inicio, Formato.horaDecimal(inicio), Formato.horaDecimal(inicio), .sinCierre, texto)
            } else {
                let momento = sesion.momento
                let texto = { L("sesion.accesible.instante", Formato.diaLargo(momento), Formato.hora(momento)) }
                anadir(momento, Formato.horaDecimal(momento), Formato.horaDecimal(momento), .instante, texto)
            }
        }
        return FranjaSesiones.condensar(resultado)
    }

    /// Con miles de sesiones Swift Charts se atasca. Se unen los tramos que a esta escala ya se
    /// tocan (menos de 3 minutos) y los puntos que caen en el mismo cuarto de hora: el dibujo casi
    /// no cambia y la lista de debajo sigue enseñando cada sesión.
    static func condensar(_ tramos: [Tramo]) -> [Tramo] {
        guard tramos.count > 300 else { return tramos }
        struct Punto: Hashable {
            let dia: String
            let cuarto: Int
            let cerrado: Bool
        }
        var vistos = Set<Punto>()
        var resultado = tramos.filter {
            $0.clase != .intervalo
                && vistos.insert(Punto(dia: $0.dia, cuarto: Int($0.inicio * 4), cerrado: $0.clase == .instante)).inserted
        }
        for (dia, suyos) in Dictionary(grouping: tramos.filter { $0.clase == .intervalo }, by: \.dia) {
            var actual: Tramo?
            for tramo in suyos.sorted(by: { $0.inicio < $1.inicio }) {
                guard let previo = actual else {
                    actual = tramo
                    continue
                }
                if tramo.inicio <= previo.fin + 0.05 {
                    let inicio = previo.inicio, fin = max(previo.fin, tramo.fin)
                    actual = Tramo(
                        id: previo.id, dia: dia, inicio: inicio, fin: fin, clase: .intervalo,
                        descripcion: {
                            L(
                                "sesion.accesible.varias", dia, L("eje.hora.valor", Int(inicio).formatted()),
                                L("eje.hora.valor", Int(fin.rounded(.up)).formatted())
                            )
                        }
                    )
                } else {
                    resultado.append(previo)
                    actual = tramo
                }
            }
            if let actual { resultado.append(actual) }
        }
        return resultado.sorted { $0.id < $1.id }
    }

    var body: some View {
        let lista = tramos
        return GraficoConTabla(id: "sesiones.grafico") {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "moon.stars")
                    Text(L("madrugada.rotulo"))
                }
                .font(Tipo.pie.fuente)
                .foregroundStyle(Color.tinta3)
                .accessibilityHidden(true)
                grafico(lista)
            }
        } tabla: {
            tabla
        }
    }

    private func grafico(_ lista: [Tramo]) -> some View {
        Chart {
            RectangleMark(
                xStart: .value(L("eje.hora"), 0.0),
                xEnd: .value(L("eje.hora"), 6.0)
            )
            .foregroundStyle(Color.tinta.opacity(0.08))
            .accessibilityHidden(true)
            ForEach(lista) { tramo in
                if tramo.clase == .intervalo {
                    BarMark(
                        xStart: .value(L("eje.hora"), tramo.inicio),
                        xEnd: .value(L("eje.hora"), tramo.fin),
                        y: .value(L("eje.dia"), tramo.dia),
                        height: .fixed(10)
                    )
                    .cornerRadius(5)
                    .foregroundStyle(Color.aguaMarca)
                    .accessibilityLabel(tramo.descripcion())
                } else if tramo.clase == .sinCierre {
                    PointMark(
                        x: .value(L("eje.hora"), tramo.inicio),
                        y: .value(L("eje.dia"), tramo.dia)
                    )
                    .symbol {
                        Circle()
                            .strokeBorder(Color.aguaMarca, lineWidth: 2)
                            .frame(width: 9, height: 9)
                    }
                    .accessibilityLabel(tramo.descripcion())
                } else {
                    PointMark(
                        x: .value(L("eje.hora"), tramo.inicio),
                        y: .value(L("eje.dia"), tramo.dia)
                    )
                    .symbolSize(36)
                    .foregroundStyle(Color.aguaMarca)
                    .accessibilityLabel(tramo.descripcion())
                }
            }
        }
        .chartLegend(.hidden)
        .chartXScale(domain: 0.0...24.0)
        .chartYScale(domain: etiquetas)
        .chartXAxis {
            AxisMarks(values: [0.0, 6.0, 12.0, 18.0, 24.0]) { valor in
                AxisValueLabel {
                    if let hora = valor.as(Double.self) {
                        Text(L("eje.hora.valor", Int(hora).formatted()))
                            .font(Tipo.pie.fuente)
                            .foregroundStyle(Color.tinta3)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { valor in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                    .foregroundStyle(Color.lineaSuave)
                AxisValueLabel {
                    if let dia = valor.as(String.self) {
                        Text(dia)
                            .font(Tipo.pie.fuente)
                            .foregroundStyle(Color.tinta3)
                    }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .frame(height: CGFloat(24 + 28 * max(dias.count, 1)))
        .accessibilityIdentifier("sesiones.grafico")
    }

    private var tabla: some View {
        let ordenadas = sesiones.sorted { $0.momento < $1.momento }.prefix(40)
        return VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(ordenadas)) { sesion in
                Text(TextoSesion.linea(sesion))
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta)
            }
        }
    }
}

/// Frases de una sesión, compartidas por la tabla y las listas.
enum TextoSesion {
    static func linea(_ sesion: SesionVista) -> String {
        if let inicio = sesion.inicio, let fin = sesion.fin, let duracion = sesion.duracion {
            return L("sesion.linea", Formato.fechaYHora(inicio), Formato.hora(fin), Formato.duracion(duracion))
        }
        if sesion.sinCierre, let inicio = sesion.inicio {
            return L("sesion.linea.sincierre", Formato.fechaYHora(inicio))
        }
        return Formato.fechaYHora(sesion.momento)
    }
}
