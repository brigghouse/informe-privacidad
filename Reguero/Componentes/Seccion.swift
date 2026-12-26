import SwiftUI

/// Sección de un parte de laboratorio: regla de 2 pt en tinta, rótulo en mayúsculas y contenido.
/// No hay tarjetas ni sombras (sección 3 del diseño).
struct Seccion<Contenido: View>: View {
    private let rotulo: String
    private let simbolo: String?
    private let id: String
    private let contenido: Contenido

    init(_ rotulo: String, simbolo: String? = nil, id: String = "", @ViewBuilder contenido: () -> Contenido) {
        self.rotulo = rotulo
        self.id = id
        self.simbolo = simbolo
        self.contenido = contenido()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(Color.tinta)
                .frame(height: 2)
                .accessibilityHidden(true)
            HStack(spacing: 6) {
                if let simbolo {
                    Image(systemName: simbolo)
                        .font(Tipo.rotulo.fuente)
                        .accessibilityHidden(true)
                }
                Text(rotulo).comoRotulo()
            }
            .foregroundStyle(Color.tinta2)
            .padding(.top, 10)
            .padding(.bottom, 12)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(id)
            contenido
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 32)
    }
}

/// Separador de fila: 1 pt en `lineaSuave`.
struct Separador: View {
    var body: some View {
        Rectangle()
            .fill(Color.lineaSuave)
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// Contenedor de gráfico: fondo hundido, radio 6, relleno 12.
struct Pozo<Contenido: View>: View {
    private let contenido: Contenido

    init(@ViewBuilder contenido: () -> Contenido) {
        self.contenido = contenido()
    }

    var body: some View {
        contenido
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.hundido, in: RoundedRectangle(cornerRadius: Medida.radioPozo, style: .continuous))
    }
}

/// Lienzo común de las pantallas: fondo, desplazamiento vertical y margen lateral de 20.
struct Lienzo<Contenido: View>: View {
    private let contenido: Contenido

    init(@ViewBuilder contenido: () -> Contenido) {
        self.contenido = contenido()
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                contenido
            }
            .padding(.horizontal, Medida.margen)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.fondo)
    }
}

/// Fila navegable: contenido, galón a la derecha y separador debajo. Alto mínimo 64.
struct FilaNavegable<Contenido: View>: View {
    private let contenido: Contenido
    private let altoMinimo: CGFloat

    init(altoMinimo: CGFloat = Medida.filaMinima, @ViewBuilder contenido: () -> Contenido) {
        self.altoMinimo = altoMinimo
        self.contenido = contenido()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                contenido
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.tinta3)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 12)
            .frame(minHeight: altoMinimo)
            Separador()
        }
        .contentShape(Rectangle())
    }
}
