import SwiftUI
import UIKit

/// Casilla de cifra: etiqueta arriba, cifra abajo. Un solo elemento para VoiceOver: «212 dominios».
struct Casilla: View {
    let cifra: Int
    let etiqueta: String
    var conGlifo = false
    let id: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if conGlifo {
                    Circle()
                        .fill(Color.tinteMarca)
                        .frame(width: 10, height: 10)
                }
                Text(etiqueta)
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta2)
            }
            Text(cifra.formatted())
                .font(Tipo.cifraMenor.fuente)
                .monospacedDigit()
                .foregroundStyle(Color.tinta)
                .contentTransition(.numericText())
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .background(Color.superficie, in: RoundedRectangle(cornerRadius: Medida.radioPozo, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(etiqueta)
        .accessibilityValue(cifra.formatted())
        .accessibilityIdentifier(id)
    }
}

/// Insignia de una app: «9 de rastreo» sobre velo rosa, o «Sin señales» con raya gris.
/// Nunca hay verde ni visto bueno (regla 4 de color).
struct Insignia: View {
    /// Número de dominios con señales de rastreo; 0 muestra «Sin señales».
    let rastreo: Int
    @Environment(\.colorSchemeContrast) private var contraste

    var body: some View {
        HStack(spacing: 6) {
            if rastreo > 0 {
                Circle()
                    .fill(Color.tinteMarca)
                    .frame(width: 10, height: 10)
                Text(L("insignia.rastreo", rastreo.formatted()))
                    .font(Tipo.notaFuerte.fuente)
                    .foregroundStyle(Color.tinta)
            } else {
                Capsule()
                    .fill(Color.tinta3)
                    .frame(width: 12, height: 2.5)
                Text(L("insignia.sin"))
                    .font(Tipo.nota.fuente)
                    .foregroundStyle(Color.tinta2)
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 10)
        .frame(minHeight: 28)
        .background(rastreo > 0 ? Color.tinteVelo : Color.clear, in: Capsule())
        .overlay(
            Capsule().strokeBorder(
                rastreo > 0 ? (contraste == .increased ? Color.tinta : Color.clear) : Color.linea,
                lineWidth: 1
            )
        )
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }
}

enum TipoAviso {
    case informativo, error
}

/// Aviso sobre velo azul u óxido. El texto va en tinta; el color lo lleva el icono (regla 2).
struct Aviso: View {
    let tipo: TipoAviso
    let texto: String
    var alCerrar: (() -> Void)?
    @Environment(\.colorSchemeContrast) private var contraste

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: tipo == .informativo ? "info.circle" : "exclamationmark.triangle")
                .font(.system(size: 17))
                .foregroundStyle(tipo == .informativo ? Color.agua : Color.oxido)
                .accessibilityHidden(true)
            Text(texto)
                .tipo(.nota)
                .foregroundStyle(Color.tinta)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let alCerrar {
                Button(action: alCerrar) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.tinta2)
                        .frame(width: Medida.tactil, height: Medida.tactil)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("comun.cerrar"))
                .padding(.top, -12)
                .padding(.trailing, -12)
                .padding(.bottom, -12)
            }
        }
        .padding(12)
        .background(
            tipo == .informativo ? Color.aguaVelo : Color.oxidoVelo,
            in: RoundedRectangle(cornerRadius: Medida.radioPozo, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Medida.radioPozo, style: .continuous)
                .strokeBorder(contraste == .increased ? Color.tinta : Color.clear, lineWidth: 1)
        )
    }
}

/// Banda fija que marca el informe de ejemplo en todas las pestañas.
struct BandaEjemplo: View {
    var body: some View {
        Text(L("banda.ejemplo"))
            .comoRotulo()
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.fondo)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 32)
            // Sin invadir la barra de estado: la hora se dibuja en negro y no se leería.
            .background(Color.tinta, ignoresSafeAreaEdges: [])
            .accessibilityIdentifier("banda.ejemplo")
    }
}

/// Reguero gris de cinco puntos que encabeza los estados vacíos.
struct RegueroQuieto: View {
    var color: Color = .linea
    var escala: CGFloat = 1

    var body: some View {
        HStack(alignment: .center, spacing: 6 * escala) {
            ForEach([14, 10, 7, 5, 3], id: \.self) { radio in
                Circle()
                    .fill(color)
                    .frame(width: CGFloat(radio) * 2 * escala, height: CGFloat(radio) * 2 * escala)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Estado vacío: reguero gris, título, texto y un botón opcional.
struct EstadoVacio: View {
    let titulo: String
    let texto: String
    var id: String = "vacio"
    var accion: (titulo: String, hacer: () -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RegueroQuieto()
                .padding(.bottom, 4)
            Text(titulo)
                .tipo(.titulo2)
                .foregroundStyle(Color.tinta)
                .accessibilityAddTraits(.isHeader)
            Text(texto)
                .tipo(.nota)
                .foregroundStyle(Color.tinta2)
            if let accion {
                BotonSecundario(titulo: accion.titulo, id: id + ".accion", accion: accion.hacer)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 32)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(id)
    }
}

/// Texto de dominio o identificador en monoespaciada. En listas, dos líneas y corte por el medio.
struct TextoDominio: View {
    let texto: String
    var estilo: Tipo = .dominio
    var color: Color = .tinta
    var enLista = true

    var body: some View {
        if enLista {
            base
                .lineLimit(2)
                .truncationMode(.middle)
        } else {
            base
                .textSelection(.enabled)
                .accessibilityAction(named: Text(L("comun.copiar"))) {
                    UIPasteboard.general.string = texto
                }
        }
    }

    private var base: some View {
        Text(verbatim: texto)
            .tipo(estilo)
            .foregroundStyle(color)
            .accessibilityLabel(Text(verbatim: texto))
    }
}
