import SwiftUI

extension Color {
    /// El único color propio. Marca lo que se puede tocar y, en los datos, lo que se mide.
    static let tinte = Color("AccentColor")
}

extension View {
    /// Los botones de las barras van en el color del texto, como el de volver que pone el sistema.
    func botonDeBarra() -> some View { tint(Color.primary) }

    /// Botón principal: cristal del sistema en iOS 26 y relleno en los anteriores.
    @ViewBuilder
    func botonPrincipal() -> some View {
        if #available(iOS 26.0, *) {
            buttonStyle(.glassProminent).controlSize(.large)
        } else {
            buttonStyle(.borderedProminent).controlSize(.large)
        }
    }

    @ViewBuilder
    func botonSecundario() -> some View {
        if #available(iOS 26.0, *) {
            buttonStyle(.glass).controlSize(.large)
        } else {
            buttonStyle(.bordered).controlSize(.large)
        }
    }
}

/// Rótulo de los botones a todo el ancho.
struct RotuloBoton: View {
    let titulo: String
    /// Sobre el tinte: blanco en claro y negro en oscuro, donde el tinte es claro.
    var sobreTinte = false

    init(_ titulo: String, sobreTinte: Bool = false) {
        self.titulo = titulo
        self.sobreTinte = sobreTinte
    }

    var body: some View {
        Text(titulo)
            .fontWeight(.semibold)
            .multilineTextAlignment(.center)
            .foregroundStyle(sobreTinte ? Color(.systemBackground) : Color.primary)
            .frame(maxWidth: .infinity)
    }
}

/// Texto de un botón sin fondo. El alto va dentro: puesto por fuera del botón solo reserva hueco y no responde al dedo.
struct RotuloEnlace: View {
    let titulo: String

    init(_ titulo: String) { self.titulo = titulo }

    var body: some View {
        Text(titulo)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
    }
}

/// Símbolo a la izquierda y texto a la derecha. Con letra de accesibilidad, el símbolo va encima:
/// al lado dejaría el texto en una columna de dos palabras.
struct FilaSimbolo<Contenido: View>: View {
    let simbolo: String
    var tenido = true
    @ViewBuilder let contenido: Contenido
    @Environment(\.dynamicTypeSize) private var tamanoTipo
    @ScaledMetric(relativeTo: .body) private var ancho = 28.0

    var body: some View {
        let grande = tamanoTipo.isAccessibilitySize
        let disposicion = grande
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
        disposicion {
            Image(systemName: simbolo)
                .foregroundStyle(tenido ? AnyShapeStyle(Color.tinte) : AnyShapeStyle(.secondary))
                .frame(width: grande ? nil : ancho)
                .accessibilityHidden(true)
            contenido
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Fila con un título y una línea de apoyo.
struct FilaTexto: View {
    let titulo: String
    let detalle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titulo)
                .font(.headline)
            Text(detalle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
