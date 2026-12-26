import SwiftUI

extension Color {
    /// El único color propio. Marca lo que se puede tocar y, en los datos, lo que se mide.
    static let tinte = Color("AccentColor")
}

extension View {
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
