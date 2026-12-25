import Foundation

/// Texto localizado por clave simbólica del catálogo `Localizable.xcstrings`.
/// Los argumentos se pasan ya formateados (cifras con su separador local) y se insertan con `%@`.
func L(_ clave: String, _ argumentos: String...) -> String {
    let formato = NSLocalizedString(clave, comment: "")
    guard !argumentos.isEmpty else { return formato }
    return String(format: formato, arguments: argumentos.map { $0 as CVarArg })
}

/// Texto con singular y plural: usa `clave.uno` si la cantidad es 1 y `clave.otros` si no.
/// La cantidad formateada es siempre el primer argumento.
func Ln(_ clave: String, _ cantidad: Int, _ resto: String...) -> String {
    let formato = NSLocalizedString(cantidad == 1 ? clave + ".uno" : clave + ".otros", comment: "")
    let argumentos: [CVarArg] = [cantidad.formatted() as CVarArg] + resto.map { $0 as CVarArg }
    return String(format: formato, arguments: argumentos)
}
