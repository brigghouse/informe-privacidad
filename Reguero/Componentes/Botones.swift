import SwiftUI

/// Botón principal: alto 52, radio 8, fondo `tinteRelleno`, texto blanco.
struct EstiloPrincipal: ButtonStyle {
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .tipo(.cuerpoFuerte)
            .multilineTextAlignment(.center)
            .foregroundStyle(activo ? Color.white : Color.tinta3)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                activo ? Color.tinteRelleno : Color.hundido,
                in: RoundedRectangle(cornerRadius: Medida.radioBoton, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .contentShape(Rectangle())
    }
}

/// Botón secundario: mismo tamaño, sin fondo, borde de 1,5 pt en tinta.
struct EstiloSecundario: ButtonStyle {
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .tipo(.cuerpoFuerte)
            .multilineTextAlignment(.center)
            .foregroundStyle(activo ? Color.tinta : Color.tinta3)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .overlay(
                RoundedRectangle(cornerRadius: Medida.radioBoton, style: .continuous)
                    .strokeBorder(activo ? Color.tinta : Color.linea, lineWidth: 1.5)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .contentShape(Rectangle())
    }
}

/// Enlace: texto subrayado en rosa (u óxido si es destructivo), área táctil de 44.
struct EstiloEnlace: ButtonStyle {
    var color: Color = .tinte

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .tipo(.cuerpoFuerte)
            .underline()
            .multilineTextAlignment(.leading)
            .foregroundStyle(color)
            .frame(minHeight: Medida.tactil, alignment: .leading)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
    }
}

struct BotonPrincipal: View {
    let titulo: String
    let id: String
    let accion: () -> Void

    var body: some View {
        Button(titulo, action: accion)
            .buttonStyle(EstiloPrincipal())
            .accessibilityIdentifier(id)
    }
}

struct BotonSecundario: View {
    let titulo: String
    let id: String
    let accion: () -> Void

    var body: some View {
        Button(titulo, action: accion)
            .buttonStyle(EstiloSecundario())
            .accessibilityIdentifier(id)
    }
}

struct Enlace: View {
    let titulo: String
    let id: String
    var color: Color = .tinte
    let accion: () -> Void

    var body: some View {
        Button(titulo, action: accion)
            .buttonStyle(EstiloEnlace(color: color))
            .accessibilityIdentifier(id)
    }
}
