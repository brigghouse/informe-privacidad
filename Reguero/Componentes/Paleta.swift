import SwiftUI

/// Las 17 fichas de color de `DISENO.md` (sección 5.1). Cada una es un colorset del catálogo,
/// con variante clara, oscura y, donde la regla 6 lo pide, de contraste aumentado.
extension Color {
    static let fondo = Color("fondo")
    static let superficie = Color("superficie")
    static let hundido = Color("hundido")
    static let tinta = Color("tinta")
    static let tinta2 = Color("tinta2")
    static let tinta3 = Color("tinta3")
    static let linea = Color("linea")
    static let lineaSuave = Color("lineaSuave")
    static let tinte = Color("tinte")
    static let tinteRelleno = Color("tinteRelleno")
    static let tinteMarca = Color("tinteMarca")
    static let tinteVelo = Color("tinteVelo")
    static let agua = Color("agua")
    static let aguaMarca = Color("aguaMarca")
    static let aguaVelo = Color("aguaVelo")
    static let oxido = Color("oxido")
    static let oxidoVelo = Color("oxidoVelo")
}

/// Medidas de la sección 6: rejilla de 4 pt, margen lateral 20, radios 6 y 8.
enum Medida {
    static let margen: CGFloat = 20
    static let radioPozo: CGFloat = 6
    static let radioBoton: CGFloat = 8
    static let tactil: CGFloat = 44
    static let filaMinima: CGFloat = 64
}

/// Curva única de la sección 11. Con «Reducir movimiento» se usa un fundido corto.
enum Movimiento {
    static func curva(reducido: Bool) -> Animation {
        reducido ? .easeInOut(duration: 0.15) : .spring(response: 0.35, dampingFraction: 0.85)
    }
}
