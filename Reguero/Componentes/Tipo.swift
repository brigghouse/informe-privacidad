import SwiftUI
import UIKit

/// Escala tipográfica de `DISENO.md` (sección 4). Atkinson Hyperlegible Next para el texto y
/// Mono para dominios e identificadores. Nunca `.bold()` ni `.fontWeight()` sobre estas fuentes:
/// se elige el estilo.
enum Tipo: CaseIterable {
    case cifra, cifraMenor, titulo, titulo2, titular, cuerpo, cuerpoFuerte, nota, notaFuerte, pie
    case rotulo, dominio, dominioFuerte, dominioPie

    static let nextRegular = "AtkinsonHyperlegibleNext-Regular"
    static let nextSemiBold = "AtkinsonHyperlegibleNext-SemiBold"
    static let nextExtraBold = "AtkinsonHyperlegibleNext-ExtraBold"
    static let monoRegular = "AtkinsonHyperlegibleMono-Regular"
    static let monoBold = "AtkinsonHyperlegibleMono-Bold"

    /// Nombres PostScript de las cinco fuentes empaquetadas (los comprueba una prueba unitaria).
    static let nombresPostScript = [nextRegular, nextSemiBold, nextExtraBold, monoRegular, monoBold]

    var nombre: String {
        switch self {
        case .cifra, .cifraMenor, .titulo: return Tipo.nextExtraBold
        case .titulo2, .titular, .cuerpoFuerte, .notaFuerte, .rotulo: return Tipo.nextSemiBold
        case .cuerpo, .nota, .pie: return Tipo.nextRegular
        case .dominio, .dominioPie: return Tipo.monoRegular
        case .dominioFuerte: return Tipo.monoBold
        }
    }

    var tamano: CGFloat {
        switch self {
        case .cifra: return 44
        case .cifraMenor: return 28
        case .titulo: return 30
        case .titulo2: return 22
        case .titular: return 18
        case .cuerpo, .cuerpoFuerte: return 17
        case .nota, .notaFuerte, .dominio: return 15
        case .pie, .dominioPie: return 13
        case .rotulo: return 12
        case .dominioFuerte: return 19
        }
    }

    var relativoA: Font.TextStyle {
        switch self {
        case .cifra: return .largeTitle
        case .cifraMenor, .titulo: return .title
        case .titulo2: return .title2
        case .titular: return .headline
        case .cuerpo, .cuerpoFuerte: return .body
        case .nota, .notaFuerte, .dominio: return .subheadline
        case .pie, .dominioPie: return .footnote
        case .rotulo: return .caption
        case .dominioFuerte: return .title3
        }
    }

    var interlinea: CGFloat {
        switch self {
        case .cifra, .cifraMenor, .rotulo: return 0
        case .titulo, .titulo2, .titular, .pie, .dominio, .dominioFuerte, .dominioPie: return 2
        case .cuerpo, .cuerpoFuerte: return 4
        case .nota, .notaFuerte: return 3
        }
    }

    var fuente: Font {
        Font.custom(nombre, size: tamano, relativeTo: relativoA)
    }
}

extension View {
    /// Aplica un estilo de la escala: fuente con tipo dinámico e interlínea.
    func tipo(_ estilo: Tipo) -> some View {
        font(estilo.fuente).lineSpacing(estilo.interlinea)
    }

    /// Rótulo de sección: mayúsculas y espaciado de 1,2.
    func comoRotulo() -> some View {
        font(Tipo.rotulo.fuente).tracking(1.2).textCase(.uppercase)
    }
}

enum Barras {
    /// Tipografía de las barras de navegación (sección 4). No se toca el fondo ni el color:
    /// en iOS 26 son de cristal del sistema.
    @MainActor
    static func configurar() {
        let apariencia = UINavigationBar.appearance()
        if let grande = UIFont(name: Tipo.nextExtraBold, size: 32) {
            apariencia.largeTitleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: grande)
            ]
        }
        if let enLinea = UIFont(name: Tipo.nextSemiBold, size: 17) {
            apariencia.titleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: enLinea)
            ]
        }
    }
}
