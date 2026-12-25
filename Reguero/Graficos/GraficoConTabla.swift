import SwiftUI

/// Envuelve un gráfico en su pozo y ofrece debajo «Ver como tabla», que lo cambia por una rejilla
/// con los mismos datos (sección 7: todo gráfico tiene su tabla).
struct GraficoConTabla<Grafico: View, Tabla: View>: View {
    let id: String
    private let grafico: Grafico
    private let tabla: Tabla
    @State private var comoTabla = false

    init(id: String, @ViewBuilder grafico: () -> Grafico, @ViewBuilder tabla: () -> Tabla) {
        self.id = id
        self.grafico = grafico()
        self.tabla = tabla()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Pozo {
                if comoTabla {
                    tabla
                } else {
                    grafico
                }
            }
            Enlace(
                titulo: comoTabla ? L("grafico.ver.grafico") : L("grafico.ver.tabla"),
                id: id + ".tabla"
            ) {
                comoTabla.toggle()
            }
        }
    }
}

/// Celda de las tablas alternativas.
struct CeldaTabla: View {
    let texto: String
    var cabecera = false

    var body: some View {
        Text(texto)
            .font(cabecera ? Tipo.rotulo.fuente : Tipo.pie.fuente)
            .foregroundStyle(cabecera ? Color.tinta2 : Color.tinta)
            .monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
